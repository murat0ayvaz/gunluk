import 'dart:convert' show jsonEncode;
import 'dart:typed_data' show Int32List;
import 'package:flutter/foundation.dart' show ValueNotifier;
import 'package:flutter/services.dart' show MethodChannel;
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;
import 'data.dart';
import 'holidays.dart' show syncHolidays;
import 'strings.dart';
import 'prayer.dart' show prayerTimesNow;
import 'profile.dart' show entryRemSync;

// ---------------------------------------------------------------
// BİLDİRİMLER: hatırlatıcılar ve yapılacak maddesi hatırlatmaları.
// Zamanlar UTC olarak planlanır (saat dilimi eklentisi gerekmez).
// Bildirim numarası = nid*100 + sıra  (her kayıt en çok 99 bildirim)
// ---------------------------------------------------------------

class PermState {
  final bool notifications; // bildirim izni
  final bool exact; // tam zamanlı alarm izni
  const PermState(this.notifications, this.exact);
}

class Notifier {
  static final FlutterLocalNotificationsPlugin _p =
      FlutterLocalNotificationsPlugin();
  static bool _ready = false;

  static AndroidFlutterLocalNotificationsPlugin? get _android => _p
      .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();

  /// Bildirime dokunulunca gelen yük (ör. 'launch:<id>'); uygulama açıkken dinlenir
  static final ValueNotifier<String?> tapped = ValueNotifier<String?>(null);

  /// Uygulama kapalıyken bildirime dokunularak açıldıysa o bildirimin yükü
  static Future<String?> coldStartPayload() async {
    try {
      await init();
      final d = await _p.getNotificationAppLaunchDetails();
      if (d != null && d.didNotificationLaunchApp) {
        final pl = d.notificationResponse?.payload;
        if (pl != null && pl.isNotEmpty) return pl;
      }
    } catch (_) {}
    return null;
  }

  static Future<void> init() async {
    if (_ready) return;
    tzdata.initializeTimeZones();
    const settings = InitializationSettings(
      android: AndroidInitializationSettings('@mipmap/ic_launcher'),
    );
    await _p.initialize(
      settings,
      onDidReceiveNotificationResponse: (r) {
        final pl = r.payload;
        if (pl != null && pl.isNotEmpty) tapped.value = pl;
      },
    );
    _ready = true;
  }

  /// İzin durumu; request=true ise eksik izinleri ister
  static Future<PermState> permissions({bool request = false}) async {
    try {
      await init();
      final a = _android;
      if (a == null) return const PermState(true, true);
      var n = await a.areNotificationsEnabled() ?? false;
      var e = await a.canScheduleExactNotifications() ?? false;
      if (request) {
        if (!n) n = await a.requestNotificationsPermission() ?? false;
        if (!e) {
          await a.requestExactAlarmsPermission();
          e = await a.canScheduleExactNotifications() ?? false;
        }
      }
      return PermState(n, e);
    } catch (_) {
      return const PermState(false, false);
    }
  }

  static NotificationDetails get _details => NotificationDetails(
        android: AndroidNotificationDetails(
          'reminders',
          tx('Hatırlatıcılar'),
          channelDescription: tx('Hatırlatıcı bildirimleri'),
          importance: Importance.high,
          priority: Priority.high,
        ),
      );

  /// Alarm: alarm sesi akışında, kapatılana kadar tekrarlayan ses
  static NotificationDetails get _alarmDetails => NotificationDetails(
        android: AndroidNotificationDetails(
          'alarm',
          tx('Alarm'),
          channelDescription: tx('Alarm bildirimleri'),
          importance: Importance.max,
          priority: Priority.max,
          category: AndroidNotificationCategory.alarm,
          audioAttributesUsage: AudioAttributesUsage.alarm,
          additionalFlags: Int32List.fromList(<int>[4]), // FLAG_INSISTENT
        ),
      );

  static Future<void> _plan(int baseId, String body, List<DateTime> times,
      {String? payload, NotificationDetails? details}) async {
    final a = _android;
    final exact = a == null ? true : (await a.canScheduleExactNotifications() ?? false);
    final mode = exact
        ? AndroidScheduleMode.exactAllowWhileIdle
        : AndroidScheduleMode.inexactAllowWhileIdle;
    for (var i = 0; i < times.length && i < 99; i++) {
      final when = tz.TZDateTime.fromMillisecondsSinceEpoch(
          tz.UTC, times[i].millisecondsSinceEpoch);
      await _p.zonedSchedule(
        baseId * 100 + i,
        'Daily Routine',
        body,
        when,
        details ?? _details,
        androidScheduleMode: mode,
        payload: payload,
      );
    }
  }

  static Future<void> _cancelBase(int baseId) async {
    for (var i = 0; i < 99; i++) {
      await _p.cancel(baseId * 100 + i);
    }
  }

  static Future<void> syncReminder(Reminder r) async {
    try {
      await init();
      await _cancelBase(r.nid);
      if (!r.enabled) return;
      await _plan(r.nid, r.text, reminderTimes(r, DateTime.now()));
    } catch (_) {}
  }

  static Future<void> cancelReminder(Reminder r) async {
    try {
      await init();
      await _cancelBase(r.nid);
    } catch (_) {}
  }

  static Future<void> syncTodo(Todo t) async {
    if (t.nid == 0) return;
    try {
      await init();
      await _cancelBase(t.nid);
      if (t.done || t.remindMs <= 0) return;
      await _plan(t.nid, t.text, todoRemindTimes(t, DateTime.now()));
    } catch (_) {}
  }

  static Future<void> cancelTodo(Todo t) async {
    if (t.nid == 0) return;
    try {
      await init();
      await _cancelBase(t.nid);
    } catch (_) {}
  }

  static Future<void> syncFree(FreeRow f) async {
    if (f.nid == 0) return;
    try {
      await init();
      await _cancelBase(f.nid);
      if (f.remindMs <= 0) return;
      final when = DateTime.fromMillisecondsSinceEpoch(f.remindMs);
      if (!when.isAfter(DateTime.now())) return;
      final body = f.text.isEmpty ? f.title : '${f.title}: ${f.text}';
      await _plan(f.nid, body, [when]);
    } catch (_) {}
  }

  static Future<void> cancelFree(FreeRow f) async {
    if (f.nid == 0) return;
    try {
      await init();
      await _cancelBase(f.nid);
    } catch (_) {}
  }

  /// Rutin: seçili günlerde her gün belirli saatte (önümüzdeki 14 gün)
  static Future<void> syncSub(SubCat s) async {
    if (s.nid == 0) return;
    try {
      await init();
      await _cancelBase(s.nid);
      if (!s.routine || s.rh < 0) return;
      final now = DateTime.now();
      final times = <DateTime>[];
      for (var d = 0; d < 14; d++) {
        final day = DateTime(now.year, now.month, now.day + d);
        final t = DateTime(day.year, day.month, day.day, s.rh, s.rm);
        if (t.isAfter(now) && s.scheduledOn(day)) times.add(t);
      }
      await _plan(s.nid, s.name, times,
          payload: s.link.isEmpty ? null : 'sub:${s.id}');
    } catch (_) {}
  }

  static Future<void> cancelSub(SubCat s) async {
    if (s.nid == 0) return;
    try {
      await init();
      await _cancelBase(s.nid);
    } catch (_) {}
  }

  /// Haftalık çalışma programı: seçili günde başlangıç saatinde (önümüzdeki 8 hafta)
  static Future<void> syncPlan(StudyPlan r) async {
    if (r.nid == 0) return;
    try {
      await init();
      await _cancelBase(r.nid);
      if (!r.remind) return;
      final now = DateTime.now();
      final times = <DateTime>[];
      for (var d = 0; d < 56; d++) {
        final day = DateTime(now.year, now.month, now.day + d);
        if (day.weekday != r.day) continue;
        final t = DateTime(day.year, day.month, day.day, r.sh, r.sm);
        if (t.isAfter(now)) times.add(t);
      }
      final hm =
          '${r.sh.toString().padLeft(2, '0')}:${r.sm.toString().padLeft(2, '0')}';
      await _plan(r.nid, '${r.subj} • $hm', times);
    } catch (_) {}
  }

  static Future<void> cancelPlan(StudyPlan r) async {
    if (r.nid == 0) return;
    try {
      await init();
      await _cancelBase(r.nid);
    } catch (_) {}
  }

  /// Önümüzdeki 14 günde seçili günlerin belirli saatleri
  static List<DateTime> _dailyTimes(int h, int m, bool Function(int) onDay) {
    final now = DateTime.now();
    final out = <DateTime>[];
    for (var d = 0; d < 14; d++) {
      final day = DateTime(now.year, now.month, now.day + d);
      final t = DateTime(day.year, day.month, day.day, h, m);
      if (t.isAfter(now) && onDay(day.weekday)) out.add(t);
    }
    return out;
  }

  static String _hm(int h, int m) =>
      '${h.toString().padLeft(2, '0')}:${m.toString().padLeft(2, '0')}';

  static Future<void> syncAlarm(AlarmItem a) async {
    if (a.nid == 0) return;
    try {
      await init();
      await _cancelBase(a.nid);
      if (!a.on) return;
      final times = <DateTime>[];
      if (a.at > 0) {
        // tek seferlik alarm
        final t = DateTime.fromMillisecondsSinceEpoch(a.at);
        if (t.isAfter(DateTime.now())) times.add(t);
      } else {
        for (final s in a.slots()) {
          times.addAll(_dailyTimes(s.$1, s.$2, a.onDay));
        }
        times.sort();
      }
      final body = a.iv > 0
          ? (a.label.isEmpty ? tx('Aralıklı alarm') : a.label)
          : (a.label.isEmpty ? _hm(a.h, a.m) : '${a.label} • ${_hm(a.h, a.m)}');
      await _plan(a.nid, body, times,
          details: _alarmDetails, payload: 'alarm:${a.id}');
    } catch (_) {}
  }

  static Future<void> cancelAlarm(AlarmItem a) async {
    if (a.nid == 0) return;
    try {
      await init();
      await _cancelBase(a.nid);
    } catch (_) {}
  }

  static Future<void> syncLauncher(LaunchItem a) async {
    if (a.nid == 0) return;
    try {
      await init();
      await _cancelBase(a.nid);
      if (!a.on) return;
      await _plan(a.nid, '${a.label} • ${tx('başlatmak için dokun')}',
          _dailyTimes(a.h, a.m, a.onDay),
          payload: 'launch:${a.id}');
    } catch (_) {}
  }

  static Future<void> cancelLauncher(LaunchItem a) async {
    if (a.nid == 0) return;
    try {
      await init();
      await _cancelBase(a.nid);
    } catch (_) {}
  }

  /// Açılışta ve yedek yüklenince hepsini yeniden planlar
  static Future<void> rescheduleAll() async {
    try {
      await init();
      await _p.cancelAll();
      for (final r in store.reminders) {
        if (r.enabled) await _plan(r.nid, r.text, reminderTimes(r, DateTime.now()));
      }
      for (final f in store.freeRows) {
        if (f.nid != 0 && f.remindMs > 0) await syncFree(f);
      }
      for (final c in store.cats) {
        for (final s in c.subs) {
          if (s.nid != 0 && s.routine && s.rh >= 0) await syncSub(s);
        }
      }
      for (final t in store.todos) {
        if (t.nid != 0 && !t.done && t.remindMs > 0) {
          await _plan(t.nid, t.text, todoRemindTimes(t, DateTime.now()));
        }
      }
      for (final r in store.studyPlan) {
        if (r.remind && r.nid != 0) await syncPlan(r);
      }
      // zamanı geçmiş tek seferlik alarmları temizle
      final nowMs = DateTime.now().millisecondsSinceEpoch;
      for (final a in store.alarms.toList()) {
        if (a.at > 0 && a.at < nowMs - 60000) store.deleteAlarm(a.id);
      }
      for (final a in store.alarms) {
        if (a.on) await syncAlarm(a);
      }
      for (final a in store.launchers) {
        if (a.on) await syncLauncher(a);
      }
      for (final d in store.wdebts) {
        if (d.remind && !d.done) await syncDebt(d);
      }
      for (final m in store.memos) {
        if ((m.nid != 0 && m.remindMs > 0) || m.checks.any((c) => c.nid != 0)) await syncMemo(m);
      }
      await syncHolidays();
      await syncPrayer(prayerTimesNow());
      await entryRemSync(); // rutin giriş ve spor hatırlatmaları
    } catch (_) {}
  }

  /// Cüzdan: borç / alacak vade günü sabah 09:00 bildirimi
  static Future<void> syncDebt(WalletDebt d) async {
    try {
      await init();
      await cancelOnce(d.nid * 100);
      if (!d.remind || d.nid == 0 || d.dueMs <= 0 || d.done) return;
      final day = DateTime.fromMillisecondsSinceEpoch(d.dueMs);
      final when = DateTime(day.year, day.month, day.day, 9);
      if (when.isBefore(DateTime.now())) return;
      final body = d.theirs
          ? tx('{0}: alacak vadesi bugün', [d.person])
          : tx('{0}: borç vadesi bugün', [d.person]);
      await scheduleOnce(d.nid * 100, body, when);
    } catch (_) {}
  }

  static Future<void> cancelDebt(WalletDebt d) async {
    try {
      await init();
      await cancelOnce(d.nid * 100);
    } catch (_) {}
  }

  /// Namaz vakti uyarıları: bugün ve sonraki 2 gün için kurulur (vakitler bugünün
  /// saatlerine göre; günlük birkaç dakikalık kayma olabilir, uygulama açıldıkça yenilenir)
  static const _prayBase = 770000;
  static const _prayNames = ['İmsak', 'Güneş', 'Öğle', 'İkindi', 'Akşam', 'Yatsı'];

  /// 1.25.94: özel (native) namaz bildirimlerini kurar; liste boşsa eskileri iptal eder.
  /// Dönüş true ise native taraf var ve kuruldu; false ise eski (eklenti) yoluna düşülür.
  static Future<bool> _nativeSet(List<Map<String, Object>> items) async {
    try {
      final r = await const MethodChannel('gunluk/widget')
          .invokeMethod<bool>('pnSet', {'json': jsonEncode(items)});
      return r == true;
    } catch (_) {
      return false;
    }
  }

  static Future<void> syncPrayer(List<String>? times) async {
    try {
      await init();
      // 1.25.105: bir defalık temizlik: eski sürümlerden kalan tüm eklenti bildirimleri/alarmları silinip
      // hatırlatıcılar yeniden kurulur (çift "Kalan süre" bildirimi için)
      if (store.pStr('pnmig', '') != '105') {
        store.setProf('pnmig', '105');
        await rescheduleAll();
      }
      for (var k = 0; k < 36; k++) {
        await _p.cancel(_prayBase + k);
      }
      // 1.25.102: eski sürümlerin kurduğu ve başka numarada bekleyen "Kalan süre" bildirimleri de iptal edilir
      // (ekranda iki bildirim çıkıyordu: eski standart + yeni özel). Yalnızca özel (native) bildirim kalır.
      try {
        final pend = await _p.pendingNotificationRequests();
        for (final r in pend) {
          final t = r.title ?? '';
          if ((r.id >= _prayBase && r.id < _prayBase + 100) ||
              t == tx('Kalan süre') ||
              t.contains('namazını kıldın mı')) {
            await _p.cancel(r.id);
          }
        }
      } catch (_) {}
      final useNative = await _nativeSet(const []); // eskileri iptal eder + native destek var mı yoklar
      final nat = <Map<String, Object>>[];
      if (times == null || times.length != 6 || !store.prayOn) return;
      final now = DateTime.now();
      for (var d = 0; d < 3; d++) {
        for (var i = 0; i < 6; i++) {
          final early = store.prayAlert[i];
          if (early < 0) continue;
          final hm = times[i].split(':');
          if (hm.length < 2) continue;
          final h = int.tryParse(hm[0]);
          final m = int.tryParse(hm[1]);
          if (h == null || m == null) continue;
          final when = DateTime(now.year, now.month, now.day + d, h, m)
              .subtract(Duration(minutes: early));
          if (!when.isAfter(now)) continue;
          final body = early == 0
              ? tx('{0} vakti girdi', [tx(_prayNames[i])])
              // 1.25.86: bildirimde sayaç (geri sayım) çalıştığı için metinde sabit dakika yazılmaz;
              // "5 dk kaldı" yazıp sayaç 2:10 gösterirse çelişir
              : tx('{0} vaktine kalan süre', [tx(_prayNames[i])]);
          // 1.25.85: "Akşama 5 dk var" bildirimi geriye doğru sayar (kronometre) ve vakit girince
          // kendiliğinden kaybolur: when = vaktin kendisi, timeoutAfter = erken uyarı süresi.
          final vakit = when.add(Duration(minutes: early));
          final det = early > 0
              ? NotificationDetails(
                  android: AndroidNotificationDetails(
                    'reminders',
                    tx('Hatırlatıcılar'),
                    channelDescription: tx('Hatırlatıcı bildirimleri'),
                    importance: Importance.high,
                    priority: Priority.high,
                    showWhen: true,
                    when: vakit.millisecondsSinceEpoch, // sayacın hedefi: vaktin girdiği an
                    usesChronometer: true, // bildirimde süre sayacı görünür
                    chronometerCountDown: true, // ileri değil GERİ sayar
                    timeoutAfter: early * 60 * 1000, // vakit girince bildirim otomatik kalkar
                    // 1.25.87: "kalan süre" yazısı bir punto büyük ve beyaz (sayaç sistemin kendi satırında)
                    styleInformation: BigTextStyleInformation(
                      '<big><font color="#FFFFFF">$body</font></big>',
                      htmlFormatBigText: true,
                      contentTitle:
                          '<big><big><b><font color="#FF3B30">${tx('Kalan süre')}</font></b></big></big>',
                      htmlFormatContentTitle: true,
                    ),
                  ),
                )
              : null;
          if (early > 0 && useNative) {
            // 1.25.94: özel tasarım: kırmızı büyük başlık + altta büyük geri sayım
            nat.add({
              'id': _prayBase + d * 6 + i,
              'at': when.millisecondsSinceEpoch,
              'end': vakit.millisecondsSinceEpoch,
              'title': tx('Kalan süre'),
              'line': body,
              'timeout': early * 60 * 1000,
            });
            continue;
          }
          await scheduleOnce(_prayBase + d * 6 + i, body, when,
              title: early > 0 ? tx('Kalan süre') : 'Daily Routine', details: det);
        }
      }
      // 1.25.87: bir sonraki vakte 1 saat kala "namazı kıldın mı?" sorusu; 5 dk geri sayar ve kalkar
      if (store.pStr('prayAsk', '1') != '1') {
        if (useNative) await _nativeSet(nat);
        return;
      }
      // (kılınacak vakit, bitiş vakti): sabah→güneş, öğle→ikindi, ikindi→akşam, akşam→yatsı, yatsı→ertesi imsak
      const pairs = [(0, 1), (2, 3), (3, 4), (4, 5), (5, 0)];
      const names = ['Sabah', '', 'Öğle', 'İkindi', 'Akşam', 'Yatsı'];
      for (var d = 0; d < 3; d++) {
        for (var k = 0; k < pairs.length; k++) {
          final (a, b) = pairs[k];
          final hm = times[b].split(':');
          final h = int.tryParse(hm[0]);
          final m = hm.length > 1 ? int.tryParse(hm[1]) : null;
          if (h == null || m == null) continue;
          // yatsının bitişi ertesi günün imsağı
          final end = DateTime(now.year, now.month, now.day + d + (b == 0 ? 1 : 0), h, m);
          final at = end.subtract(const Duration(hours: 1));
          if (!at.isAfter(now)) continue;
          final title = tx('{0} namazını kıldın mı?', [tx(names[a])]);
          final det = NotificationDetails(
            android: AndroidNotificationDetails(
              'reminders',
              tx('Hatırlatıcılar'),
              channelDescription: tx('Hatırlatıcı bildirimleri'),
              importance: Importance.high,
              priority: Priority.high,
              showWhen: true,
              when: at.add(const Duration(minutes: 5)).millisecondsSinceEpoch,
              usesChronometer: true,
              chronometerCountDown: true, // 5 dk geri sayar
              timeoutAfter: 5 * 60 * 1000, // 5 dk sonra kendiliğinden kalkar
            ),
          );
          if (useNative) {
            nat.add({
              'id': _prayBase + 18 + d * 6 + k,
              'at': at.millisecondsSinceEpoch,
              'end': at.add(const Duration(minutes: 5)).millisecondsSinceEpoch,
              'title': title,
              'line': title, // 1.25.105: tek satır: "İkindi namazını kıldın mı?" + sayaç
              'timeout': 5 * 60 * 1000,
            });
            continue;
          }
          await scheduleOnce(_prayBase + 18 + d * 6 + k,
              tx('{0} vaktinin çıkmasına 1 saat kaldı.', [tx(names[a])]), at,
              title: title, details: det);
        }
      }
      if (useNative) await _nativeSet(nat);
    } catch (_) {}
  }

  /// Not hatırlatması: nid*100 numarasıyla tek bildirim
  /// Yapılacak maddelerinin alarmları (madde başına nid*100)
  static Future<void> syncMemoChecks(MemoItem m) async {
    try {
      final now = DateTime.now().millisecondsSinceEpoch;
      for (final c in m.checks) {
        if (c.nid == 0) continue;
        await cancelOnce(c.nid * 100);
        if (c.rm > now && !c.d && c.t.trim().isNotEmpty) {
          await scheduleOnce(c.nid * 100, c.t.trim(),
              DateTime.fromMillisecondsSinceEpoch(c.rm));
        }
      }
    } catch (_) {}
  }

  static Future<void> cancelMemoChecks(MemoItem m) async {
    for (final c in m.checks) {
      if (c.nid != 0) await cancelOnce(c.nid * 100);
    }
  }

  static Future<void> syncMemo(MemoItem m) async {
    await syncMemoChecks(m);
    try {
      await cancelOnce(m.nid * 100);
      if (m.nid == 0 || m.remindMs <= DateTime.now().millisecondsSinceEpoch) return;
      var body = m.title.trim();
      if (body.isEmpty) {
        for (final l in m.text.split('\n')) {
          if (l.trim().isNotEmpty) {
            body = l.trim();
            break;
          }
        }
      }
      if (body.isEmpty) body = tx('Not hatırlatması');
      await scheduleOnce(m.nid * 100, body,
          DateTime.fromMillisecondsSinceEpoch(m.remindMs));
    } catch (_) {}
  }

  /// Tek seferlik bildirim (sayaç / pomodoro bitişi için)
  static Future<void> scheduleOnce(int id, String body, DateTime when,
      {String title = 'Daily Routine', NotificationDetails? details}) async {
    try {
      await init();
      final a = _android;
      final exact =
          a == null ? true : (await a.canScheduleExactNotifications() ?? false);
      await _p.zonedSchedule(
        id,
        title,
        body,
        tz.TZDateTime.fromMillisecondsSinceEpoch(
            tz.UTC, when.millisecondsSinceEpoch),
        details ?? _details,
        androidScheduleMode: exact
            ? AndroidScheduleMode.exactAllowWhileIdle
            : AndroidScheduleMode.inexactAllowWhileIdle,
      );
    } catch (_) {}
  }

  static Future<void> cancelOnce(int id) async {
    try {
      await init();
      await _p.cancel(id);
    } catch (_) {}
  }

  static Future<void> sendTest() async {
    await init();
    await _p.show(
      999999,
      'Daily Routine',
      tx('Deneme bildirimi: çalışıyor!'),
      _details,
    );
  }
}
