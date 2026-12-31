import 'dart:async';
import 'dart:convert';
import 'net.dart' show HourW;
import 'holidays.dart' show holidayBanner;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'data.dart';
import 'dock.dart' show dockLaunch, dockLastTitle, favShort;
import 'main.dart' show navKey;
import 'media.dart';
import 'pip.dart';
import 'prayer.dart' show prayer, prayerDative, prayerNames, prayerNextText;
import 'tvpop.dart' show tvPop;
import 'tools.dart' show toolPageOf, slideFromRight;
import 'strings.dart';
import 'weather.dart';

// ---------------------------------------------------------------
// Ana ekran aracı (widget): hava durumu, radyo, TV ve rutinler.
//  - Uygulama bilgiyi buradan Android tarafına gönderir (kanal: gunluk/widget, "update").
//    Android tarafı kodu .github/workflows/build.yml içinde üretilir (GunlukWidget.kt).
//  - Araçtaki radyo düğmeleri çalan medyayı doğrudan denetler. Hiçbir şey çalmıyorsa uygulama açılır
//    ve son radyo çalınır. TV düğmesi uygulamayı açar ve TV'yi küçük pop-up olarak başlatır.
//  - Araçtan gelen istek (radyo / tv) "take" ile okunur: uygulama açılırken ve arka plandan dönerken.
// ---------------------------------------------------------------

String _hhmm(DateTime d) =>
    '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';

class WidgetSvc {
  static const _ch = MethodChannel('gunluk/widget');
  Timer? _t;
  String _last = '';
  bool _started = false;

  /// Dinleyicileri kurar (bir kez) ve ilk bilgiyi gönderir
  void init() {
    if (_started) return;
    _started = true;
    store.addListener(_soon);
    media.addListener(_soon);
    weather.addListener(_soon);
    prayer.addListener(_soon);
    prayer.ensure(); // namaz vakitleri (ana ekranda gösterilmese de araç için)
    // "İmsaka 6 sa 21 dk kaldı" dakikada bir tazelenir (metin değişmezse gönderilmez)
    Timer.periodic(const Duration(minutes: 1), (_) {
      prayer.ensure();
      _soon();
    });
    _soon();
  }

  /// Çok sık değişikliklerde yükü azaltmak için 1,5 sn bekleyip gönderir
  void _soon() {
    if (_pending != null) _tryPending();
    _t?.cancel();
    _t = Timer(const Duration(milliseconds: 1500), push);
  }

  String _wxEmoji(int? c, bool night) {
    if (c == null) return '';
    if (c == 0 || c == 1) return night ? '🌙' : '☀️';
    if (c == 2) return '⛅';
    if (c == 3) return '☁️';
    if (c == 45 || c == 48) return '🌫️';
    if ((c >= 51 && c <= 67) || (c >= 80 && c <= 82)) return '🌧️';
    if ((c >= 71 && c <= 77) || c == 85 || c == 86) return '❄️';
    if (c >= 95) return '⛈️';
    return '☁️';
  }

  String _wxLine() {
    final d = weather.data;
    if (!store.wxOn || d == null || d.nowTemp == null) return '';
    final hr = DateTime.now().hour;
    final code = d.nowCode;
    final desc = code == null ? '' : wxText(code);
    return '${_wxEmoji(code, hr < 6 || hr >= 20)} ${d.nowTemp!.round()}° $desc'.trim();
  }

  /// Bugünün rutinleri: (yapılan, toplam, yapılmayan ilk üç adı)
  (int, int, List<String>) _routines() {
    final now = DateTime.now();
    final date = dKey(now);
    var met = 0, total = 0;
    final open = <String>[];
    for (final c in store.cats) {
      for (final s in c.subs) {
        if (!s.scheduledOn(now)) continue;
        total++;
        final e = store.entryFor(s.id, date);
        final ok = e != null && goalMet(s, e.value);
        if (ok) {
          met++;
        } else if (open.length < 3) {
          open.add(s.name);
        }
      }
    }
    return (met, total, open);
  }

  /// Rutinler + Yapılacaklar listesi (kaydırılabilir araç için): [tür, yazı, tamam]
  /// tür: "h" başlık, "r" rutin, "t" yapılacak
  /// Rutinler aracı: başlık ve bugünkü rutinler (uygulamadaki Rutinler ile aynı sıra, tamamlananlar altta)
  List<List<Object>> _routineItems() {
    final now = DateTime.now();
    final date = dKey(now);
    final out = <List<Object>>[];
    var met = 0, total = 0;
    final tmp = <(String, String, bool, int)>[];
    var nat = 0;
    for (final c in store.cats) {
      for (final sb in c.subs) {
        if (!sb.scheduledOn(now)) continue;
        total++;
        final e = store.entryFor(sb.id, date);
        final ok = e != null && goalMet(sb, e.value);
        if (ok) met++;
        tmp.add((sb.id, sb.name, ok, nat++));
      }
    }
    tmp.sort((a, b) {
      if (a.$3 != b.$3) return a.$3 ? 1 : -1;
      final c = store.rankOf(a.$1).compareTo(store.rankOf(b.$1));
      return c != 0 ? c : a.$4.compareTo(b.$4);
    });
    out.add(['h', '${tx('Rutinler')} $met/$total', false]);
    if (tmp.isEmpty) out.add(['r', tx('Bugün için rutin yok'), false]);
    for (final r in tmp.take(60)) {
      out.add(['r', r.$2, r.$3]);
    }
    return out;
  }

  /// Yapılacaklar aracı: Notlar içindeki yapılacak listelerinin tamamlanmamış maddeleri
  List<List<Object>> _todoItems() {
    final out = <List<Object>>[];
    final open = <String>[];
    for (final m in store.memosSorted()) {
      if (!m.isList) continue;
      for (final c in m.checks) {
        if (!c.d && c.t.trim().isNotEmpty) open.add(c.t.trim());
      }
    }
    out.add(['h', '${tx('Yapılacaklar')}${open.isNotEmpty ? ' ${open.length}' : ''}', false]);
    if (open.isEmpty) out.add(['t', tx('Yapılacak yok'), false]);
    for (final t in open.take(60)) {
      out.add(['t', t, false]);
    }
    return out;
  }

  String _mediaTitle(String kind) {
    final active = media.nowId != null;
    final isKind = active &&
        ((kind == 'radio' && media.isRadio) ||
            (kind == 'podcast' && media.isPod) ||
            (kind == 'music' && (media.isSong || media.isOnline)));
    if (isKind) return media.nowTitle;
    return dockLastTitle(kind);
  }

  /// Araçta hangi bölümler görünsün (Ayarlar > Ana ekran > Ana ekran aracı bölümleri)
  static const sections = <(String, String)>[
    ('radio', 'Radyo'),
    ('tv', 'TV'),
    ('rt', 'Rutinler'),
    ('todo', 'Yapılacaklar'),
    ('note', 'Günlük'),
    ('pray', 'Namaz vakti'),
    ('wx', 'Hava durumu'),
    ('date', 'Tarih ve sıcaklık'),
  ];

  bool _dark() {
    switch (store.themeMode) {
      case ThemeMode.dark:
        return true;
      case ThemeMode.light:
        return false;
      case ThemeMode.system:
        return WidgetsBinding.instance.platformDispatcher.platformBrightness ==
            Brightness.dark;
    }
  }

  bool _wetCode(int c) =>
      (c >= 51 && c <= 67) || (c >= 71 && c <= 77) || (c >= 80 && c <= 86) || c >= 95;

  String _cap(String t) {
    if (t.isEmpty) return t;
    final f = t[0];
    final up = f == 'i' ? 'İ' : (f == 'ı' ? 'I' : f.toUpperCase());
    return up + t.substring(1);
  }

  /// Gece mi: güneş doğmadan önce ya da akşam vaktinden sonra (vakit yoksa 06-20 arası gündüz)
  bool _isNight(DateTime now) {
    final t = prayer.times;
    if (t != null && t.length >= 5) {
      int? mins(String x) {
        final p = x.split(':');
        if (p.length < 2) return null;
        final h = int.tryParse(p[0]), m = int.tryParse(p[1]);
        return (h == null || m == null) ? null : h * 60 + m;
      }

      final sr = mins(t[1]), ss = mins(t[4]);
      if (sr != null && ss != null) {
        final cur = now.hour * 60 + now.minute;
        return cur < sr || cur >= ss;
      }
    }
    return now.hour < 6 || now.hour >= 20;
  }

  /// Arka plan sahnesi: ANLIK hava durumuna göre (clear, cloud, rain, snow, storm, fog; gece için _n)
  String _scene() {
    final d = weather.data;
    final now = DateTime.now();
    final night = _isNight(now);
    final c = (store.wxOn && d != null) ? d.nowCode : null;
    String base;
    if (c == null) {
      base = 'cloud';
    } else if (c == 0 || c == 1) {
      base = 'clear';
    } else if (c == 2 || c == 3) {
      base = 'cloud';
    } else if (c == 45 || c == 48) {
      return 'fog';
    } else if ((c >= 71 && c <= 77) || c == 85 || c == 86) {
      return 'snow';
    } else if (c >= 95) {
      return 'storm';
    } else {
      // Yağmurun şiddeti: şimdiki saatin yağış ihtimaline göre 3 kademe
      // (%40 altı hafif, %40-69 orta, %70 ve üstü sağanak); ihtimal yoksa hava koduna bakılır
      var pop = -1;
      final nowT = DateTime.now();
      for (final h in d?.hours[dKey(nowT)] ?? const <HourW>[]) {
        if (h.hour == nowT.hour) pop = h.rain;
      }
      if (pop < 0) pop = d?.days[dKey(nowT)]?.rain ?? -1;
      int lvl;
      if (pop >= 0) {
        lvl = pop >= 70 ? 3 : (pop >= 40 ? 2 : 1);
      } else if (c == 65 || c == 67 || c == 82 || c == 81) {
        lvl = 3;
      } else if (c == 63 || c == 55 || c == 57) {
        lvl = 2;
      } else {
        lvl = (c == 51 || c == 53 || c == 61 || c == 80) ? 1 : 2;
      }
      base = 'rain$lvl';
    }
    return night ? '${base}_n' : base;
  }

  String _city() {
    final sel = store.wxSel;
    if (sel >= 0 && sel < store.wxFavs.length) {
      return store.wxFavs[sel].name.split(',').first.trim();
    }
    return tx('Konum');
  }

  /// Hava ve imsak aracının üst blokları: Anlık ve Günlük
  Map<String, String> _wxBlocks() {
    final d = weather.data;
    if (!store.wxOn || d == null || d.nowTemp == null) return const {};
    final now = DateTime.now();
    final night = _isNight(now);
    final code = d.nowCode;
    final day = d.days[dKey(now)];
    // Yağışlı havada açıklamanın yanına olasılık: "Yağmurlu %43" (şimdiki saatin ihtimali, yoksa günün)
    var nowPop = -1;
    for (final h in d.hours[dKey(now)] ?? const <HourW>[]) {
      if (h.hour == now.hour) nowPop = h.rain;
    }
    if (nowPop < 0 && day != null) nowPop = day.rain;
    final aDesc = code == null ? '' : _cap(wxText(code));
    final aTxt = (code != null && _wetCode(code) && nowPop >= 0) ? '$aDesc %$nowPop' : aDesc;
    final bDesc = day == null ? '' : _cap(wxText(day.code));
    final bTxt = (day != null && _wetCode(day.code) && day.rain >= 0) ? '$bDesc %${day.rain}' : bDesc;
    // Anlık altındaki satır: "18'de yağmur %58" (başındaki hava adı sıcaklığın yanında yazıldığı için atılır)
    final sum = wxSummaryNow();
    final dsc = code == null ? '' : wxText(code);
    var sub = sum;
    if (dsc.isNotEmpty && sum.startsWith('$dsc, ')) sub = sum.substring(dsc.length + 2);
    // "yağış yok. En yakın yağış ..." uzun olduğundan yalnız ilk cümle ("yağış yok") kalır
    final dot = sub.indexOf('. ');
    if (dot > 0) sub = sub.substring(0, dot);
    return {
      'wxa_sub': _cap(sub),
      // hava verisi uygulama kapalıyken yenilenmez: son alınma saati yazılır, eski veri belli olsun
      'wxa_lab': weather.updatedAt == null
          ? tx('Anlık')
          : '${tx('Anlık')} · ${_hhmm(weather.updatedAt!)}',
      'wxa_ico': _wxEmoji(code, night),
      'wxa_t': '${d.nowTemp!.round()}°',
      'wxa_d': aTxt,
      'wxb_lab': tx('Günlük'),
      'wxb_ico': day == null ? '' : _wxEmoji(day.code, false),
      'wxb_t': day == null ? '' : '${day.tmax.round()}° / ${day.tmin.round()}°',
      'wxb_d': bTxt,
    };
  }

  /// Saatlik şerit: önümüzdeki 48 saat. [ms, "HH:00", gün kısaltması, simge, sıcaklık, yağış %, yağışlı mı]
  List<List<Object>> _hourly() {
    final d = weather.data;
    if (!store.wxOn || d == null) return [];
    final now = DateTime.now();
    final out = <List<Object>>[];
    for (var k = 0; k < 3; k++) {
      final day = DateTime(now.year, now.month, now.day).add(Duration(days: k));
      final hs = d.hours[dKey(day)] ?? const <HourW>[];
      for (final h in hs) {
        final t = DateTime(day.year, day.month, day.day, h.hour);
        if (t.isBefore(DateTime(now.year, now.month, now.day, now.hour))) continue;
        if (t.difference(now).inHours >= 48) break;
        final pop = h.rain >= 0 ? h.rain : (h.mm > 0 ? 100 : 0);
        final wet = _wetCode(h.code) && (h.rain < 0 || h.rain >= 30);
        out.add([
          t.millisecondsSinceEpoch,
          '${h.hour.toString().padLeft(2, '0')}:00',
          wdShort(t.weekday),
          _wxEmoji(h.code, h.hour < 6 || h.hour >= 20),
          '${h.temp.round()}°',
          pop,
          wet,
        ]);
      }
    }
    return out;
  }

  /// Namaz vakitleri şeridi: bugünden başlayarak 7 gün (uygulama günlerce açılmasa da widget sıradaki vakti kendisi bulur).
  /// [ms, ad, "HH:mm", gün adı, yönelme hali ("Yatsıya")]
  List<List<Object>> _prayerStrip() {
    if (!store.prayOn) return [];
    final now = DateTime.now();
    final out = <List<Object>>[];
    for (var k = 0; k < 7; k++) {
      final day = DateTime(now.year, now.month, now.day).add(Duration(days: k));
      final t = k == 0 ? prayer.times : prayer.timesFor(day);
      if (t == null || t.length < 6) continue;
      for (var i = 0; i < 6; i++) {
        final p = t[i].split(':');
        if (p.length < 2) continue;
        final at = DateTime(day.year, day.month, day.day, int.tryParse(p[0]) ?? 0, int.tryParse(p[1]) ?? 0);
        out.add([
          at.millisecondsSinceEpoch,
          tx(prayerNames[i]),
          t[i],
          k == 0 ? '' : (k == 1 ? tx('Yarın') : wdShort(day.weekday)),
          prayerDative(i),
        ]);
      }
    }
    return out;
  }

  /// Hava satırı tek metin: "☁️ 15° bulutlu, yağış yok. En yakın yağış yarın (Pazar): yağmur %95"
  String _wxFull() {
    final d = weather.data;
    if (!store.wxOn || d == null || d.nowTemp == null) return '';
    final hr = DateTime.now().hour;
    final sum = wxSummaryNow();
    final head = '${_wxEmoji(d.nowCode, hr < 6 || hr >= 20)} ${d.nowTemp!.round()}°';
    return sum.isEmpty ? _wxLine() : '$head $sum';
  }

  /// Tek satır bildirim: hava uyarısı, yoksa önemli gün
  String _oneNote() {
    final d = weather.data;
    if (store.wxOn && d != null) {
      final al = wxAlertLine(wxAlerts(d), 0);
      if (al.isNotEmpty) return al;
    }
    return holidayBanner();
  }

  List<List<String>> _favs(bool radio) {
    final out = <List<String>>[];
    if (radio) {
      for (final c in store.radCats) {
        for (final st in c.stations) {
          if (st.fav) out.add([st.id, favShort(st.name)]);
        }
      }
    } else {
      for (final c in store.tvChans) {
        if (c.fav) out.add([c.id, favShort(c.name)]);
      }
    }
    return out;
  }

  /// Aracın tüm verisi (JSON); arka plan hava yenilemesi de bunu kullanır
  String buildJson() {
      final active = media.nowId != null;
      final (artist, title) = media.nowSong;
      final song = title.isEmpty ? '' : (artist.isEmpty ? title : '$artist - $title');
      final (met, total, open) = _routines();
      final now = DateTime.now();
      final day = dKey(now);
      final todoN = store.todosFor(day).where((t) => !t.done).length;
      String two(int n) => n.toString().padLeft(2, '0');
      final wd = weather.data;
      return jsonEncode({
        'dark': _dark(),
        // 1.25.109: ana widget arka planı ('' = tema, 'wx' = hava durumu sahnesi)
        'wbg': store.pStr('wbgm', ''),
        'mkind': !active
            ? ''
            : (media.isRadio
                ? 'radio'
                : (media.isPod
                    ? 'podcast'
                    : ((media.isSong || media.isOnline) ? 'music' : ''))),
        'mplay': active && media.playing,
        'm_radio': _mediaTitle('radio'),
        'm_music': _mediaTitle('music'),
        'm_podcast': _mediaTitle('podcast'),
        'm_tv': dockLastTitle('tv'),
        'mt_radio': tx('Radyo'),
        'mt_tv': tx('TV'),
        'mt_podcast': tx('Podcast'),
        'mt_music': tx('Müzik'),
        'rl': _routineItems(),
        'tl': _todoItems(),
        'mt_now': tx('Çalıyor'),
        'mt_last': tx('Son çalan'),
        'wxsum': wxSummaryNow(),
        'wxl': _wxFull(),
        'hr': _hourly(),
        'wxs': _scene(),
        // 1.25.94: güneş doğuş / batış saati; Android tarafı gece-gündüz sahnesini yerinde buna göre seçer
        if (prayer.times != null && prayer.times!.length >= 5) ...{'sr': prayer.times![1], 'ss': prayer.times![4]},
        'wxnow': tx('Şimdi'),
        'wxcity': _city(),
        'wxtom': tx('Yarın'),
        ..._wxBlocks(),
        'prl': _prayerStrip(),
        'wnote': _oneNote(),
        'rfav': _favs(true),
        'tfav': _favs(false),
        'mid': active ? (media.nowId ?? '') : '',
        'tvid': tvPop.chan?.id ?? '',
        'wxhead': tx('Hava durumu'),
        for (final sc in sections) 's_${sc.$1}': store.pBool('wg_${sc.$1}', true),
        'pray': prayerNextText(),
        'pr_h': tx('kaldı'),
        'pr_m': tx('dk kaldı'),
        'tttodo': tx('Yapılacaklar'),
        'todon': todoN > 0 ? '$todoN' : '',
        'ttnote': tx('Günlük'),
        'noteb': store.noteOf(day).isNotEmpty ? '•' : '',
        'date': tx('Bugün') +
            ' ${two(now.day)}.${two(now.month)}.${now.year} ${wdName(now.weekday)}',
        'wtemp': (store.wxOn && wd != null && wd.nowTemp != null)
            ? '${wd.nowTemp!.round()}°'
            : '',
        'wx': _wxLine(),
        'rname': active ? media.nowTitle : dockLastTitle('radio'),
        'rsong': active ? song : '',
        'ractive': active,
        'rplaying': active && media.playing,
        'tv': dockLastTitle('tv'),
        'rtmet': met,
        'rttotal': total,
        'rt': open,
        'rthead': tx('Rutinler'),
        'rtnone': tx('Bugün için rutin yok'),
        'rtall': tx('Hepsi tamam'),
        'radiodef': tx('Radyo'),
        'tvdef': tx('TV'),
      });
  }

  Future<void> push() async {
    try {
      final json = buildJson();
      if (json == _last) return;
      _last = json;
      await _ch.invokeMethod('update', {'json': json});
    } catch (_) {
      // araç yoksa ya da kanal hazır değilse sessizce geçilir
    }
  }

  /// Telefonda widget kayıtlı mı: (kayıtlı sağlayıcı sayısı, ana ekrana konmuş sayısı); eski sürümde null
  Future<(int, int)?> status() async {
    try {
      final m = await _ch.invokeMapMethod<String, dynamic>('status');
      if (m == null) return null;
      return (((m['providers'] ?? 0) as num).toInt(), ((m['placed'] ?? 0) as num).toInt());
    } catch (_) {
      return null;
    }
  }

  /// 1.25.94: arka plan yenilemeyi hemen çalıştırır (test); sonuç ayarlardaki satıra yazılır
  Future<void> bgNow() async {
    try {
      await _ch.invokeMethod('wxnow');
    } catch (_) {}
  }

  /// 1.25.90: arka plan hava yenilemesinin son durumu (metin); eski sürümde boş
  Future<String> bgInfo() async {
    try {
      final m = await _ch.invokeMapMethod<String, dynamic>('status');
      if (m == null) return '';
      final at = ((m['bgAt'] ?? 0) as num).toInt();
      final res = (m['bgRes'] ?? '') as String;
      final exact = m['exact'] != false;
      final b = StringBuffer();
      if (at == 0) {
        b.write(res.isEmpty ? tx('Arka plan hava yenilemesi henüz hiç çalışmadı.') : res);
      } else {
        final d = DateTime.fromMillisecondsSinceEpoch(at);
        final ago = DateTime.now().difference(d).inMinutes;
        final hh = '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';
        b.write(tx('Son arka plan yenileme: {0} ({1} dk önce) – {2}', [hh, '$ago', res]));
      }
      if (!exact) {
        b.write('\n');
        b.write(tx('Kesin alarm izni kapalı: Ayarlar > Uygulamalar > Günlük > "Alarmlar ve hatırlatıcılar" açılmalı.'));
      }
      return b.toString();
    } catch (_) {
      return '';
    }
  }

  /// Ana ekrana widget eklemeyi ister (telefon onay penceresi gösterir); desteklenmiyorsa false
  Future<bool> pin([String kind = 'all']) async {
    try {
      return (await _ch.invokeMethod<bool>('pin', {'kind': kind})) ?? false;
    } catch (_) {
      return false;
    }
  }

  String? _pending; // araçtan gelen ama henüz işlenmemiş istek (uygulama açılırken kaybolmasın)
  Timer? _retry;

  /// Araçtan gelen istek: "radio" / "music" / "podcast" (hiçbir şey çalmıyordu) ya da "tv".
  /// Uygulama soğuk açılıyorsa ekran / kilit hazır olana kadar istek saklanır ve tekrar denenir.
  Future<void> takeAction() async {
    try {
      final a = await _ch.invokeMethod<String>('take');
      if (a != null && a.isNotEmpty) _pending = a;
    } catch (_) {}
    if (_pending == null) return;
    _tryPending();
    var n = 0;
    _retry?.cancel();
    _retry = Timer.periodic(const Duration(seconds: 1), (t) {
      n++;
      if (_pending == null || n > 60) {
        t.cancel();
        return;
      }
      _tryPending();
    });
  }

  void _tryPending() {
    final a = _pending;
    if (a == null) return;
    final ctx = navKey.currentContext;
    if (ctx == null || store.locked) return; // hazır değil: istek saklı kalır
    _pending = null;
    _retry?.cancel();
    _run(ctx, a);
  }

  Future<void> _run(BuildContext ctx, String a) async {
    // 1.25.85: "bg:" öneki = widget'ın oynat düğmesi; çalma başlar, uygulama ekranı açık kalmaz
    if (a.startsWith('bg:')) {
      await _run(ctx, a.substring(3));
      await Future<void>.delayed(const Duration(milliseconds: 700));
      try {
        await const MethodChannel('gunluk/widget').invokeMethod<bool>('toBack');
      } catch (_) {}
      return;
    }
    try {
      if (a == 'radio') {
        if (media.nowId == null || !media.isRadio) {
          await dockLaunch(ctx, 'radio');
        } else {
          media.toggle();
        }
      } else if (a.startsWith('radio:')) {
        final id = a.substring(6);
        for (final c in store.radCats) {
          for (final st in c.stations) {
            if (st.id == id) {
              tvPop.close();
              await media.playStation(st);
              return;
            }
          }
        }
      } else if (a.startsWith('tv:')) {
        final id = a.substring(3);
        for (final c in store.tvChans) {
          if (c.id == id) {
            tvPop.show(c);
            if (pip.enabled) {
              await Future.delayed(const Duration(milliseconds: 1200));
              if (tvPop.chan != null) pip.enter();
            }
            return;
          }
        }
      } else if (a.startsWith('page:')) {
        // Widget'tan doğrudan bir araç sayfası: Rutinler / Notlar
        final page = toolPageOf(a.substring(5));
        if (page != null) navKey.currentState?.push(slideFromRight(page));
      } else if (a == 'music' || a == 'podcast') {
        await dockLaunch(ctx, a);
      } else if (a == 'tv') {
        await dockLaunch(ctx, 'tv');
        // araçtan başlatılan TV: uygulama ekranı görünmeden hemen küçük pencereye geç
        if (pip.enabled && tvPop.chan != null) {
          await Future.delayed(const Duration(milliseconds: 1200));
          if (tvPop.chan != null) pip.enter();
        }
      }
    } catch (_) {}
  }
}

final widgetSvc = WidgetSvc();

/// Ayarlar > Ana ekran: araçta hangi bölümlerin görüneceği (açma / kapama anahtarları)
class WidgetSectionsTile extends StatelessWidget {
  const WidgetSectionsTile({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) => ExpansionTile(
        tilePadding: EdgeInsets.zero,
        leading: const Icon(Icons.dashboard_customize_outlined),
        title: Text(tx('Araçta görünecekler')),
        children: [
          for (final sc in WidgetSvc.sections)
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(tx(sc.$2)),
              value: store.pBool('wg_${sc.$1}', true),
              onChanged: (v) {
                store.setProf('wg_${sc.$1}', v);
                widgetSvc.push();
              },
            ),
        ],
      ),
    );
  }
}

/// Ayarlar > Ana ekran: widget durumu ve "Ana ekrana ekle" düğmesi
class WidgetSetupTile extends StatefulWidget {
  const WidgetSetupTile({super.key});

  @override
  State<WidgetSetupTile> createState() => _WidgetSetupTileState();
}

class _WidgetSetupTileState extends State<WidgetSetupTile> {
  String _st = '';
  String _bg = ''; // 1.25.90: arka plan yenileme durumu

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final r = await widgetSvc.status();
    final bg = await widgetSvc.bgInfo();
    if (!mounted) return;
    setState(() {
      _bg = bg;
      _st = r == null
          ? tx('Bu sürümde araç desteği yok (eski sürüm kurulu olabilir).')
          : r.$1 == 0
              ? tx('Telefonda kayıtlı değil (derleme eksik olabilir).')
              : r.$2 > 0
                  ? tx('Ana ekranda {0} adet var.', ['${r.$2}'])
                  : tx('Telefonda kayıtlı, henüz ana ekranda yok.');
    });
  }

  Future<void> _add(String kind) async {
    final m = ScaffoldMessenger.of(context);
    final ok = await widgetSvc.pin(kind);
    widgetSvc.push();
    m.clearSnackBars();
    m.showSnackBar(SnackBar(
        content: Text(ok
            ? tx('Telefon onay isterse "Ekle"ye dokun.')
            : tx('Telefon eklemeyi desteklemiyor ya da izin kapalı. Uygulama izinlerinde "Ana ekrana kısayol oluştur"u aç ya da ana ekranda boş yere uzun basıp Widget\'lar\'dan ekle.'))));
    _load();
  }

  @override
  Widget build(BuildContext context) {
    const kinds = <(String, String)>[
      ('media', 'Medya'),
      ('list', 'Rutinler'),
      ('todo', 'Yapılacaklar'),
      ('wx', 'Hava ve imsak'),
      ('weather', 'Hava durumu'),
      ('pray', 'İmsakiye'),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.widgets_outlined),
          title: Text(tx('Ana ekran araçları (widget)')),
          subtitle: Text(_bg.isEmpty ? _st : '$_st\n$_bg'),
        ),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            icon: const Icon(Icons.refresh_rounded, size: 18),
            label: Text(tx('Şimdi dene (arka plan hava yenileme)')),
            onPressed: () async {
              final m = ScaffoldMessenger.of(context);
              m.clearSnackBars();
              m.showSnackBar(SnackBar(content: Text(tx('Deneniyor… 30–60 sn sonra sonuç satırda görünür.'))));
              await widgetSvc.bgNow();
              for (var i = 0; i < 6 && mounted; i++) {
                await Future.delayed(const Duration(seconds: 10));
                if (mounted) await _load();
              }
            },
          ),
        ),
        // 1.25.109: ana widget arka planı — tema (açık/koyu) ya da hava durumu sahnesi (widget'ta sahne sabit görünür, hareketli değildir)
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
          child: Wrap(
            spacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(tx('Ana widget arka planı:')),
              ChoiceChip(
                label: Text(tx('Tema (açık/koyu)')),
                selected: store.pStr('wbgm', '') != 'wx',
                onSelected: (_) {
                  store.setProf('wbgm', '');
                  widgetSvc.push();
                  setState(() {});
                },
              ),
              ChoiceChip(
                label: Text(tx('Hava durumu sahnesi')),
                selected: store.pStr('wbgm', '') == 'wx',
                onSelected: (_) {
                  store.setProf('wbgm', 'wx');
                  widgetSvc.push();
                  setState(() {});
                },
              ),
            ],
          ),
        ),
        Wrap(
          spacing: 8,
          runSpacing: 0,
          children: [
            for (final k in kinds)
              ActionChip(
                avatar: const Icon(Icons.add_rounded, size: 18),
                label: Text(tx(k.$2)),
                onPressed: () => _add(k.$1),
              ),
          ],
        ),
        const SizedBox(height: 8),
      ],
    );
  }
}
