import 'package:flutter/material.dart';
import 'ambient.dart';
import 'data.dart';
import 'notify.dart';
import 'strings.dart';
import 'theme.dart';
import 'ui.dart';

// ---------------------------------------------------------------
// ÖNEMLİ GÜNLER: milli günler + dini günler (bayram, kandil...).
// Bildirim: 1 hafta önce ("1 hafta sonra Cumhuriyet Bayramı") ve gününde ("Bugün Cumhuriyet Bayramı").
// Dini günler: 2026-2027 Diyanet takviminden; sonraki yıllar hicri takvim hesabıyla (tahmini, ±1 gün).
// Ayarlar (prof): 'hol_on' (bildirimler, varsayılan açık), 'hol_dini', 'hol_milli' (varsayılan açık).
// ---------------------------------------------------------------

class Holiday {
  final DateTime date; // yalnız tarih (saat 00:00)
  final String name; // Türkçe ad (tx ile çevrilir)
  final bool religious;
  final bool approx; // hesapla bulundu (Diyanet tablosunda yok)
  final bool custom; // kişisel önemli gün (kullanıcının girdiği; çevrilmez)
  const Holiday(this.date, this.name, this.religious, {this.approx = false, this.custom = false});
}

DateTime _d(int y, int m, int d) => DateTime(y, m, d);

// Diyanet 2026-2027 dinî günler (kaynak: Diyanet İşleri Başkanlığı takvimi)
final List<Holiday> _diyanet = [
  Holiday(_d(2026, 3, 19), 'Ramazan Bayramı Arifesi', true),
  Holiday(_d(2026, 3, 20), 'Ramazan Bayramı', true),
  Holiday(_d(2026, 5, 26), 'Kurban Bayramı Arifesi', true),
  Holiday(_d(2026, 5, 27), 'Kurban Bayramı', true),
  Holiday(_d(2026, 6, 16), 'Hicri Yılbaşı', true),
  Holiday(_d(2026, 6, 25), 'Aşure Günü', true),
  Holiday(_d(2026, 8, 24), 'Mevlid Kandili', true),
  Holiday(_d(2026, 12, 10), 'Regaip Kandili', true),
  Holiday(_d(2027, 1, 4), 'Miraç Kandili', true),
  Holiday(_d(2027, 1, 22), 'Berat Kandili', true),
  Holiday(_d(2027, 2, 8), 'Ramazan Başlangıcı', true),
  Holiday(_d(2027, 3, 5), 'Kadir Gecesi', true),
  Holiday(_d(2027, 3, 8), 'Ramazan Bayramı Arifesi', true),
  Holiday(_d(2027, 3, 9), 'Ramazan Bayramı', true),
  Holiday(_d(2027, 5, 15), 'Kurban Bayramı Arifesi', true),
  Holiday(_d(2027, 5, 16), 'Kurban Bayramı', true),
  Holiday(_d(2027, 6, 6), 'Hicri Yılbaşı', true),
  Holiday(_d(2027, 6, 15), 'Aşure Günü', true),
  Holiday(_d(2027, 8, 13), 'Mevlid Kandili', true),
  Holiday(_d(2027, 12, 2), 'Regaip Kandili', true),
  Holiday(_d(2027, 12, 24), 'Miraç Kandili', true),
];

/// Hicri (yıl, ay, gün) -> miladi (tablolu hesap; Diyanet'e göre 1 gün düzeltilir)
DateTime _hijri(int y, int m, int d) {
  final jd = d +
      (29.5 * (m - 1)).ceil() +
      (y - 1) * 354 +
      ((3 + 11 * y) ~/ 30) +
      1948439.5 -
      1;
  final days = (jd - 2440587.5).round() - 1;
  return DateTime(1970, 1, 1).add(Duration(days: days));
}

List<Holiday> _religiousCalc(int year) {
  final out = <Holiday>[];
  // o miladi yıla düşen hicri yılları tara
  final hy = ((year - 622) * 33 / 32).floor();
  for (var y = hy - 1; y <= hy + 2; y++) {
    void add(int m, int d, String n) {
      final t = _hijri(y, m, d);
      if (t.year == year) out.add(Holiday(t, n, true, approx: true));
    }

    add(1, 1, 'Hicri Yılbaşı');
    add(1, 10, 'Aşure Günü');
    add(3, 11, 'Mevlid Kandili');
    add(7, 1, 'Regaip Kandili');
    add(7, 26, 'Miraç Kandili');
    add(8, 14, 'Berat Kandili');
    add(9, 1, 'Ramazan Başlangıcı');
    add(9, 26, 'Kadir Gecesi');
    add(9, 30, 'Ramazan Bayramı Arifesi');
    add(10, 1, 'Ramazan Bayramı');
    add(12, 9, 'Kurban Bayramı Arifesi');
    add(12, 10, 'Kurban Bayramı');
  }
  return out;
}

List<Holiday> _national(int y) => [
      Holiday(_d(y, 1, 1), 'Yılbaşı', false),
      Holiday(_d(y, 4, 23), 'Ulusal Egemenlik ve Çocuk Bayramı', false),
      Holiday(_d(y, 5, 1), 'Emek ve Dayanışma Günü', false),
      Holiday(_d(y, 5, 19), 'Atatürk\'ü Anma, Gençlik ve Spor Bayramı', false),
      Holiday(_d(y, 7, 15), 'Demokrasi ve Milli Birlik Günü', false),
      Holiday(_d(y, 8, 30), 'Zafer Bayramı', false),
      Holiday(_d(y, 10, 28), 'Cumhuriyet Bayramı Arifesi', false),
      Holiday(_d(y, 10, 29), 'Cumhuriyet Bayramı', false),
      Holiday(_d(y, 11, 10), 'Atatürk\'ü Anma Günü', false),
    ];

/// Bir yılın tüm önemli günleri (tarihe göre sıralı); ayarlardaki türlere göre süzülür
List<Holiday> holidaysOfYear(int y, {bool filter = true}) {
  final dini = !filter || store.pBool('hol_dini', true);
  final milli = !filter || store.pBool('hol_milli', true);
  final l = <Holiday>[];
  if (milli) l.addAll(_national(y));
  if (dini) {
    final fixed = _diyanet.where((h) => h.date.year == y).toList();
    if (fixed.isNotEmpty) {
      l.addAll(fixed);
    } else {
      l.addAll(_religiousCalc(y));
    }
  }
  // kişisel tarihler (doğum günü, kasko, muayene...): her zaman dahil
  for (final x in store.impDates) {
    var cur = x.nextOn(DateTime(y, 1, 1));
    var n = 0;
    while (cur != null && cur.year == y && n < 400) {
      l.add(Holiday(cur, x.title, false, custom: true));
      if (x.rep <= 0) break;
      cur = x.nextOn(cur.add(const Duration(days: 1)));
      n++;
    }
  }
  l.sort((a, b) => a.date.compareTo(b.date));
  return l;
}

/// Bir güne denk gelen önemli günler (takvimde işaret için)
List<Holiday> holidaysOn(DateTime d) => [
      for (final h in holidaysOfYear(d.year))
        if (h.date.year == d.year && h.date.month == d.month && h.date.day == d.day) h
    ];

/// Bugünden başlayarak [days] gün içindeki önemli günler
List<Holiday> holidaysAhead(int days) {
  final now = DateTime.now();
  final t0 = DateTime(now.year, now.month, now.day);
  final t1 = t0.add(Duration(days: days));
  return [
    for (final h in [...holidaysOfYear(t0.year), ...holidaysOfYear(t0.year + 1)])
      if (!h.date.isBefore(t0) && !h.date.isAfter(t1)) h
  ];
}

int _daysTo(DateTime d) {
  final now = DateTime.now();
  return d.difference(DateTime(now.year, now.month, now.day)).inDays;
}

String holidayWhen(Holiday h) {
  final n = _daysTo(h.date);
  final name = h.custom ? h.name : tx(h.name);
  if (n <= 0) return tx('Bugün {0}', [name]);
  if (n == 1) return tx('Yarın {0}', [name]);
  if (n == 7) return tx('1 hafta sonra {0}', [name]);
  return tx('{0} gün sonra {1}', ['$n', name]);
}

/// Ana ekranın alt bildirim alanı: 7 gün içinde önemli gün varsa tek satır
String holidayBanner() {
  if (!store.pBool('hol_on', true)) return '';
  final l = holidaysAhead(7);
  if (l.isEmpty) return '';
  return holidayWhen(l.first);
}

/// Bildirimleri yeniden kurar (uygulama açılışı, ayar değişimi, rescheduleAll): önümüzdeki 120 gün
String _leadText(int lead, String name) {
  if (lead <= 0) return tx('Bugün {0}', [name]);
  if (lead == 1) return tx('Yarın {0}', [name]);
  if (lead == 7) return tx('1 hafta sonra {0}', [name]);
  return tx('{0} gün sonra {1}', ['$lead', name]);
}

/// Milli / dini günlerin "kaç gün önce" hatırlatmaları (en fazla 3): 'hl_m' (milli), 'hl_d' (dini), örn. "7,0"
List<int> holidayLeads(bool religious) {
  final raw = store.pStr(religious ? 'hl_d' : 'hl_m', '7,0');
  final l = <int>[];
  for (final e in raw.split(',')) {
    final n = int.tryParse(e.trim());
    if (n != null && n >= 0 && n < 400 && !l.contains(n)) l.add(n);
  }
  l.sort((a, b) => b.compareTo(a));
  return l.take(3).toList();
}

void setHolidayLeads(bool religious, List<int> l) {
  store.setProf(religious ? 'hl_d' : 'hl_m', l.join(','));
}

/// Kişisel tarihlerin bildirimleri: bir sonraki gerçekleşme için, seçilen "kaç gün önce" zamanlarında
Future<void> syncImpDates() async {
  const base = 910000000;
  final now = DateTime.now();
  for (final x in store.impDates) {
    if (x.nid == 0) continue;
    for (var k = 0; k < 8; k++) {
      await Notifier.cancelOnce(base + x.nid * 8 + k);
    }
    final occ = x.nextOn(now);
    if (occ == null) continue;
    final ls = x.leads.take(3).toList();
    for (var k = 0; k < ls.length; k++) {
      final day = occ.subtract(Duration(days: ls[k]));
      final tm = x.timeOf(k);
      final when = DateTime(day.year, day.month, day.day, tm ~/ 60, tm % 60);
      if (when.isAfter(now)) {
        await Notifier.scheduleOnce(base + x.nid * 8 + k, _leadText(ls[k], x.title), when,
            title: x.group.isEmpty ? tx('Hatırlatıcı') : x.group);
      }
    }
  }
}

Future<void> cancelImpDate(ImpDate x) async {
  for (var k = 0; k < 8; k++) {
    await Notifier.cancelOnce(910000000 + x.nid * 8 + k);
  }
}

/// Eski Hatırlatıcılar sistemini bir kez siler: kayıtlar ve kurulu bildirimleri (1.25.57)
Future<void> _wipeOldReminders() async {
  if (store.pBool('rem_wiped', false)) return;
  for (final r in List.of(store.reminders)) {
    try {
      await Notifier.cancelReminder(r);
    } catch (_) {}
  }
  store.reminders.clear();
  store.setProf('rem_wiped', true);
}

Future<void> syncHolidays() async {
  await _wipeOldReminders();
  store.migrate46((r) => Notifier.cancelReminder(r));
  await syncImpDates();
  const oldBase = 900000000;
  const base = 920000000;
  final now = DateTime.now();
  final t0 = DateTime(now.year, now.month, now.day);
  // eski kayıtları temizle: 130 gün (eski düzen x2, yeni düzen x4)
  for (var i = 0; i < 130; i++) {
    final dn = t0.add(Duration(days: i)).difference(DateTime(2024)).inDays;
    await Notifier.cancelOnce(oldBase + dn * 2);
    await Notifier.cancelOnce(oldBase + dn * 2 + 1);
    for (var k = 0; k < 4; k++) {
      await Notifier.cancelOnce(base + dn * 4 + k);
    }
  }
  if (!store.pBool('hol_on', true)) return;
  final leadsM = holidayLeads(false);
  final leadsD = holidayLeads(true);
  for (final h in holidaysAhead(120)) {
    if (h.custom) continue;
    final dn = h.date.difference(DateTime(2024)).inDays;
    final name = tx(h.name);
    final ls = h.religious ? leadsD : leadsM;
    for (var k = 0; k < ls.length; k++) {
      final day = h.date.subtract(Duration(days: ls[k]));
      final when = DateTime(day.year, day.month, day.day, ls[k] == 0 ? 8 : 9, 0);
      if (when.isAfter(now)) {
        await Notifier.scheduleOnce(base + dn * 4 + k, _leadText(ls[k], name), when,
            title: tx('Hatırlatıcı'));
      }
    }
  }
}

// ---------------------------------------------------------------
// SAYFA: kişisel tarihler (başlıklı) + yaklaşan milli / dini günler
// ---------------------------------------------------------------
String impRepText(ImpDate x) {
  if (x.rep <= 0) return tx('Bir kez');
  final n = x.rep;
  switch (x.unit) {
    case 'd':
      return n == 1 ? tx('Her gün') : tx('{0} günde bir', ['$n']);
    case 'w':
      return n == 1 ? tx('Her hafta') : tx('{0} haftada bir', ['$n']);
    case 'm':
      return n == 1 ? tx('Her ay') : tx('{0} ayda bir', ['$n']);
    default:
      return n == 1 ? tx('Her yıl') : tx('{0} yılda bir', ['$n']);
  }
}

