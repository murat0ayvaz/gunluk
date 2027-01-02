import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;
import 'dart:ui' show FontFeature;
import 'package:flutter/material.dart';
import 'data.dart';
import 'net.dart';
import 'notify.dart';
import 'prayer.dart';
import 'reminders.dart' show permissionMessage;
import 'strings.dart';
import 'theme.dart' show Pal;
import 'tools.dart' show ToolsButton, ToolsDrawer;
import 'ui.dart';

// ---------------------------------------------------------------
// 1.25.88: NAMAZ SAYFASI — Vakitler · İmsakiye · Takvim · Dinî günler
// Vakitler: gün yayı, sonraki vakte geri sayım, vakit listesi, ORTAK uyarı süresi.
// İmsakiye / Hicrî takvim / dinî günler: Aladhan'dan çekilir ve saklanır; internet yoksa
// uygulama içi hesapla (Diyanet takvimine göre ±1 gün fark olabilir).
// ---------------------------------------------------------------

const _hijriMonths = [
  'Muharrem', 'Safer', 'Rebiülevvel', 'Rebiülahir', 'Cemaziyelevvel',
  'Cemaziyelahir', 'Receb', 'Şaban', 'Ramazan', 'Şevval', 'Zilkade', 'Zilhicce'
];
const _monthsTr = [
  'Ocak', 'Şubat', 'Mart', 'Nisan', 'Mayıs', 'Haziran',
  'Temmuz', 'Ağustos', 'Eylül', 'Ekim', 'Kasım', 'Aralık'
];

DateTime _addDays(DateTime d, int n) => DateTime(d.year, d.month, d.day + n);
DateTime _dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

/// Uygulama içi Hicrî hesap (çevrimdışı yedek)
(int, int, int) _hijriLocal(DateTime d) {
  final a = (14 - d.month) ~/ 12;
  final y2 = d.year + 4800 - a;
  final m2 = d.month + 12 * a - 3;
  final jd = d.day + (153 * m2 + 2) ~/ 5 + 365 * y2 + y2 ~/ 4 - y2 ~/ 100 + y2 ~/ 400 - 32045;
  var l = jd - 1948440 + 10632;
  final n = (l - 1) ~/ 10631;
  l = l - 10631 * n + 354;
  final j = ((10985 - l) ~/ 5316) * ((50 * l) ~/ 17719) + (l ~/ 5670) * ((43 * l) ~/ 15238);
  l = l - ((30 - j) ~/ 15) * ((17719 * j) ~/ 50) - (j ~/ 16) * ((15238 * j) ~/ 43) + 29;
  final m = (24 * l) ~/ 709;
  final dd = l - (709 * m) ~/ 24;
  return (30 * n + j - 30, m, dd);
}

class DiniGun {
  final String name, note;
  final DateTime date;
  const DiniGun(this.name, this.note, this.date);
}

/// Hicrî tarih defteri: miladi yıl başına günlük [hy*10000 + hm*100 + hd] listesi
class HijriBook extends ChangeNotifier {
  final Map<int, List<int>> _y = {};
  final Set<int> _online = {};
  final Set<int> _busy = {};

  List<int> _localYear(int y) {
    final out = <int>[];
    var d = DateTime(y, 1, 1);
    while (d.year == y) {
      final h = _hijriLocal(d);
      out.add(h.$1 * 10000 + h.$2 * 100 + h.$3);
      d = _addDays(d, 1);
    }
    return out;
  }

  (int, int, int) of(DateTime d) {
    var t = _y[d.year];
    if (t == null) {
      // önce saklı veri, yoksa yerel hesap; arkada internetten düzeltilir
      try {
        final s = store.pStr('hcal${d.year}');
        if (s.isNotEmpty) {
          t = [for (final x in jsonDecode(s) as List) (x as num).toInt()];
          _online.add(d.year);
        }
      } catch (_) {}
      t ??= _localYear(d.year);
      _y[d.year] = t;
      if (!_online.contains(d.year)) Future.microtask(() => ensure(d.year));
    }
    final i = DateTime.utc(d.year, d.month, d.day)
        .difference(DateTime.utc(d.year, 1, 1))
        .inDays;
    final v = i < t.length ? t[i] : 0;
    return (v ~/ 10000, (v ~/ 100) % 100, v % 100);
  }

  Future<void> ensure(int year) async {
    if (_online.contains(year) || _busy.contains(year)) return;
    _busy.add(year);
    try {
      final res = await Future.wait([
        for (var m = 1; m <= 12; m++)
          httpGetJson(Uri.parse('https://api.aladhan.com/v1/gToHCalendar/$m/$year'))
      ]);
      final out = <int>[];
      for (final j in res) {
        for (final e in (j as Map)['data'] as List) {
          final h = (e as Map)['hijri'] as Map;
          out.add(int.parse('${h['year']}') * 10000 +
              int.parse('${(h['month'] as Map)['number']}') * 100 +
              int.parse('${h['day']}'));
        }
      }
      final n = DateTime(year, 12, 31).difference(DateTime(year, 1, 1)).inDays + 1;
      if (out.length == n) {
        _y[year] = out;
        _online.add(year);
        store.setProf('hcal$year', jsonEncode(out));
        notifyListeners();
      }
    } catch (_) {}
    _busy.remove(year);
  }

  /// Bir miladi yılın dinî günleri (tarih sıralı)
  List<DiniGun> events(int year) {
    const rules = <(int, int, String, String, int)>[
      (1, 1, 'Hicrî Yılbaşı', 'Hicrî takvimin ilk günüdür.', 0),
      (1, 10, 'Aşure Günü', 'Muharrem ayının 10. günüdür.', 0),
      (3, 11, 'Mevlid Kandili', 'Rebiülevvel ayının 12. gecesidir.', 0),
      (7, 1, 'Üç Aylar Başlangıcı', 'Recep ayının ilk günüdür.', 0),
      (7, 26, 'Miraç Kandili', 'Recep ayının 27. gecesidir.', 0),
      (8, 14, 'Berat Kandili', 'Şaban ayının 15. gecesidir.', 0),
      (9, 1, 'Ramazan Başlangıcı', 'Hicrî Ramazan ayının ilk günüdür; ilk oruç bu gün tutulur.', 0),
      (9, 26, 'Kadir Gecesi', 'Ramazan ayının 27. gecesidir.', 0),
      (10, 1, 'Ramazan Bayramı Arifesi', 'Ramazan ayının son günüdür.', -1),
      (10, 1, 'Ramazan Bayramı 1. Gün', 'Şevval ayının ilk günüdür.', 0),
      (10, 2, 'Ramazan Bayramı 2. Gün', 'Şevval ayının 2. günüdür.', 0),
      (10, 3, 'Ramazan Bayramı 3. Gün', 'Şevval ayının 3. günüdür.', 0),
      (12, 9, 'Kurban Bayramı Arifesi', 'Zilhicce ayının 9. günüdür.', 0),
      (12, 10, 'Kurban Bayramı 1. Gün', 'Zilhicce ayının 10. günüdür.', 0),
      (12, 11, 'Kurban Bayramı 2. Gün', 'Zilhicce ayının 11. günüdür.', 0),
      (12, 12, 'Kurban Bayramı 3. Gün', 'Zilhicce ayının 12. günüdür.', 0),
      (12, 13, 'Kurban Bayramı 4. Gün', 'Zilhicce ayının 13. günüdür.', 0),
    ];
    final out = <DiniGun>[];
    var d = DateTime(year, 1, 1);
    while (d.year == year) {
      final h = of(d);
      for (final r in rules) {
        if (h.$2 == r.$1 && h.$3 == r.$2) {
          out.add(DiniGun(tx(r.$3), tx(r.$4), _addDays(d, r.$5)));
        }
      }
      // Regaib: Recep'in ilk Cuma gecesi (perşembe akşamı)
      if (h.$2 == 7 && h.$3 <= 7 && d.weekday == DateTime.thursday) {
        out.add(DiniGun(tx('Regaib Kandili'), tx('Recep ayının ilk Cuma gecesidir.'), d));
      }
      d = _addDays(d, 1);
    }
    out.sort((a, b) => a.date.compareTo(b.date));
    return out;
  }
}

final hijri = HijriBook();

/// İmsakiye ayları: konum+ay → gün listesi (gün, 6 vakit)
class _Imsakiye {
  static final Map<String, List<(int, List<String>)>> _mem = {};

  static Future<List<(int, List<String>)>?> month(int y, int m) async {
    final c = await prayer.coords();
    if (c == null) return null;
    final key = '${c.$1.toStringAsFixed(2)},${c.$2.toStringAsFixed(2)}|$y-$m';
    if (_mem.containsKey(key)) return _mem[key];
    // saklı kopya
    try {
      final all = jsonDecode(store.pStr('pcalstore', '{}')) as Map;
      final s = all[key];
      if (s is List) {
        final r = [
          for (final e in s) ((e as List)[0] as int, [for (final t in e[1] as List) '$t'])
        ];
        _mem[key] = r;
        return r;
      }
    } catch (_) {}
    try {
      final j = await httpGetJson(Uri.parse(
          'https://api.aladhan.com/v1/calendar/$y/$m?latitude=${c.$1}&longitude=${c.$2}&method=13'));
      final out = <(int, List<String>)>[];
      var day = 1;
      for (final e in (j as Map)['data'] as List) {
        final t = (e as Map)['timings'] as Map;
        out.add((day++, [
          for (final k in ['Fajr', 'Sunrise', 'Dhuhr', 'Asr', 'Maghrib', 'Isha'])
            '${t[k]}'.trim().substring(0, 5)
        ]));
      }
      _mem[key] = out;
      try {
        final all = Map<String, dynamic>.from(
            jsonDecode(store.pStr('pcalstore', '{}')) as Map);
        all[key] = [for (final e in out) [e.$1, e.$2]];
        while (all.length > 6) {
          all.remove(all.keys.first);
        }
        store.setProf('pcalstore', jsonEncode(all));
      } catch (_) {}
      return out;
    } catch (_) {
      return null;
    }
  }
}

String _hm(int m) =>
    '${((m ~/ 60) % 24).toString().padLeft(2, '0')}:${(m % 60).toString().padLeft(2, '0')}';
int _min(String s) {
  final p = s.split(':');
  return (int.tryParse(p[0]) ?? 0) * 60 + (p.length > 1 ? int.tryParse(p[1]) ?? 0 : 0);
}

// ================= SAYFA =================
class NamazHub extends StatefulWidget {
  const NamazHub({super.key});

  @override
  State<NamazHub> createState() => _NamazHubState();
}

class _NamazHubState extends State<NamazHub> {
  int _tab = 0;

  @override
  void initState() {
    super.initState();
    prayer.ensure();
  }

  @override
  Widget build(BuildContext context) {
    final p = palOf(context);
    const tabs = [
      (Icons.mosque_outlined, 'Vakitler'),
      (Icons.wb_sunny_outlined, 'İmsakiye'),
      (Icons.calendar_month_outlined, 'Takvim'),
      (Icons.nightlight_outlined, 'Dinî günler'),
    ];
    return Scaffold(
      backgroundColor: p.bg,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        title: Text(tx('Namaz vakitleri')),
        actions: const [ToolsButton()],
      ),
      endDrawer: const ToolsDrawer(replace: true),
      body: SafeArea(
        child: Column(
          children: [
            Container(
              margin: const EdgeInsets.fromLTRB(14, 0, 14, 8),
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: p.card,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: p.line),
              ),
              child: Row(children: [
                for (var i = 0; i < tabs.length; i++)
                  Expanded(
                    child: GestureDetector(
                      onTap: () => setState(() => _tab = i),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        decoration: BoxDecoration(
                          color: _tab == i ? p.accent.withOpacity(0.18) : Colors.transparent,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Column(mainAxisSize: MainAxisSize.min, children: [
                          Icon(tabs[i].$1, size: 20, color: _tab == i ? p.accent : p.soft),
                          const SizedBox(height: 2),
                          Text(tx(tabs[i].$2),
                              style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: _tab == i ? FontWeight.w700 : FontWeight.w500,
                                  color: _tab == i ? p.accent : p.soft)),
                        ]),
                      ),
                    ),
                  ),
              ]),
            ),
            Expanded(
              child: IndexedStack(index: _tab, children: [
                const _TimesTab(),
                _tab == 1 ? const _ImsakiyeTab() : const SizedBox.shrink(),
                _tab == 2 ? const _CalTab() : const SizedBox.shrink(),
                _tab == 3 ? const _DiniTab() : const SizedBox.shrink(),
              ]),
            ),
          ],
        ),
      ),
    );
  }
}

// ================= VAKİTLER =================
class _TimesTab extends StatefulWidget {
  const _TimesTab();

  @override
  State<_TimesTab> createState() => _TimesTabState();
}

class _TimesTabState extends State<_TimesTab> {
  Timer? _t;

  @override
  void initState() {
    super.initState();
    _t = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _t?.cancel();
    super.dispose();
  }

  int get _common => int.tryParse(store.pStr('prayMin', '10')) ?? 10;

  Future<void> _toggle(int i) async {
    final on = store.prayAlert[i] >= 0;
    store.setPrayAlert(i, on ? -1 : _common);
    if (!on) {
      final msg = await permissionMessage();
      if (msg != null && mounted) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(msg)));
      }
    }
    await Notifier.syncPrayer(prayer.times);
    if (mounted) setState(() {});
  }

  /// Ortak süre: açık olan tüm vakitler aynı dakikayı kullanır
  Future<void> _setCommon(int v) async {
    v = v.clamp(0, 180);
    store.setProf('prayMin', '$v');
    for (var i = 0; i < 6; i++) {
      if (store.prayAlert[i] >= 0) store.setPrayAlert(i, v);
    }
    await Notifier.syncPrayer(prayer.times);
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final p = palOf(context);
    return ListenableBuilder(
      listenable: Listenable.merge([prayer, store]),
      builder: (context, _) {
        final t = prayer.times;
        if (t == null) {
          return Center(
            child: prayer.loading
                ? const CircularProgressIndicator()
                : TextButton.icon(
                    onPressed: () => prayer.ensure(force: true),
                    icon: const Icon(Icons.refresh_rounded),
                    label: Text(tx('Namaz vakitleri alınamadı. Dokun, yeniden dene.'))),
          );
        }
        final now = DateTime.now();
        final nowS = now.hour * 3600 + now.minute * 60 + now.second;
        final mins = [for (final s in t) _min(s)];
        var next = -1;
        for (var i = 0; i < 6; i++) {
          if (mins[i] * 60 > nowS) {
            next = i;
            break;
          }
        }
        int leftS;
        String nextName;
        String nextTime;
        if (next >= 0) {
          leftS = mins[next] * 60 - nowS;
          nextName = prayerNames[next];
          nextTime = t[next];
        } else {
          final tm = prayer.timesFor(_addDays(now, 1));
          final m0 = tm != null ? _min(tm[0]) : mins[0];
          leftS = 24 * 3600 - nowS + m0 * 60;
          nextName = prayerNames[0];
          nextTime = tm != null ? tm[0] : t[0];
        }
        final cur = next < 0 ? 5 : (next == 0 ? 5 : next - 1);
        final span = (mins[5] - mins[0]).clamp(1, 100000);
        final fr = [for (final m in mins) ((m - mins[0]) / span).clamp(0.0, 1.0)];
        final sunF = ((nowS / 60 - mins[0]) / span).clamp(0.0, 1.0);
        String cd = '${(leftS ~/ 3600).toString().padLeft(2, '0')}:'
            '${((leftS % 3600) ~/ 60).toString().padLeft(2, '0')}:'
            '${(leftS % 60).toString().padLeft(2, '0')}';
        return ListView(
          padding: const EdgeInsets.fromLTRB(14, 0, 14, 30),
          children: [
            Container(
              decoration: BoxDecoration(
                color: p.card,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: p.line),
              ),
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
              child: Column(children: [
                SizedBox(
                  height: 150,
                  width: double.infinity,
                  child: CustomPaint(painter: _ArcPainter(fr, sunF, p)),
                ),
                Row(children: [
                  Text('${tx('İmsak')} ${t[0]}', style: TextStyle(color: p.soft, fontSize: 12.5)),
                  const Spacer(),
                  Text('${tx('Yatsı')} ${t[5]}', style: TextStyle(color: p.soft, fontSize: 12.5)),
                ]),
                const SizedBox(height: 10),
                Row(children: [
                  Text(tx('SONRAKİ VAKİT'),
                      style: TextStyle(
                          color: p.accent, fontSize: 12, letterSpacing: 2, fontWeight: FontWeight.w700)),
                  const SizedBox(width: 10),
                  Expanded(child: Divider(color: p.line)),
                  const SizedBox(width: 10),
                  Text(nextTime,
                      style: TextStyle(color: p.accent, fontSize: 18, fontWeight: FontWeight.w700)),
                ]),
                const SizedBox(height: 4),
                Row(children: [
                  Text(tx(nextName),
                      style: TextStyle(color: p.ink, fontSize: 28, fontWeight: FontWeight.w800)),
                  const Spacer(),
                  Text(cd,
                      style: TextStyle(
                          color: p.ink,
                          fontSize: 34,
                          fontWeight: FontWeight.w400,
                          fontFeatures: const [FontFeature.tabularFigures()])),
                ]),
              ]),
            ),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.symmetric(vertical: 6),
              decoration: BoxDecoration(
                color: p.card,
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: p.line),
              ),
              child: Column(children: [
                for (var i = 0; i < 6; i++)
                  Container(
                    margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                    decoration: BoxDecoration(
                      color: i == cur ? p.accent.withOpacity(0.14) : Colors.transparent,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Row(children: [
                      Icon(_icons[i], color: i == cur ? p.accent : p.soft),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Text(tx(prayerNames[i]),
                            style: TextStyle(
                                fontSize: 17,
                                fontWeight: i == cur ? FontWeight.w700 : FontWeight.w500,
                                color: i == cur ? p.accent : p.ink)),
                      ),
                      Text(t[i],
                          style: TextStyle(
                              fontSize: 19,
                              fontWeight: i == cur ? FontWeight.w700 : FontWeight.w500,
                              color: i == cur ? p.accent : p.ink)),
                      IconButton(
                        tooltip: tx('Uyarı'),
                        visualDensity: VisualDensity.compact,
                        onPressed: () => _toggle(i),
                        icon: Icon(
                            store.prayAlert[i] >= 0
                                ? Icons.notifications_active_rounded
                                : Icons.notifications_off_outlined,
                            size: 22,
                            color: store.prayAlert[i] >= 0 ? p.accent : p.soft),
                      ),
                    ]),
                  ),
              ]),
            ),
            const SizedBox(height: 14),
            // ortak uyarı süresi
            Container(
              padding: const EdgeInsets.fromLTRB(14, 8, 8, 8),
              decoration: BoxDecoration(
                color: p.card,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: p.line),
              ),
              child: Column(children: [
                Row(children: [
                  Expanded(
                      child: Text(tx('Uyarı süresi (tüm vakitler için)'),
                          style: TextStyle(color: p.ink, fontWeight: FontWeight.w600))),
                  IconButton(
                      onPressed: _common > 0 ? () => _setCommon(_common - 1) : null,
                      icon: const Icon(Icons.remove_circle_outline_rounded)),
                  SizedBox(
                      width: 62,
                      child: Text(_common == 0 ? tx('Vaktinde') : tx('{0} dk', ['$_common']),
                          textAlign: TextAlign.center,
                          style: TextStyle(color: p.ink, fontWeight: FontWeight.w700))),
                  IconButton(
                      onPressed: () => _setCommon(_common + 1),
                      icon: const Icon(Icons.add_circle_outline_rounded)),
                ]),
              ]),
            ),
            const SizedBox(height: 12),
            // 1.25.112: "kıldın mı?" sorusu ayrı kart; açıklaması "?" arkasında
            Container(
              padding: const EdgeInsets.fromLTRB(14, 10, 14, 6),
              decoration: BoxDecoration(
                color: p.card,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: p.line),
              ),
              child: HelpNote(
                title: Text(tx('"Kıldın mı?" sorusu'),
                    style: TextStyle(color: p.ink, fontWeight: FontWeight.w600)),
                help: tx('Vakit çıkmadan 1 saat önce "Namazı kıldın mı?" diye bildirim gelir. Bildirim sen kapatana kadar durur.'),
                trailing: Switch(
                  value: store.pStr('prayAsk', '1') == '1',
                  onChanged: (v) async {
                    store.setProf('prayAsk', v ? '1' : '0');
                    await Notifier.syncPrayer(prayer.times);
                    if (mounted) setState(() {});
                  },
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  static const _icons = [
    Icons.nightlight_round_outlined,
    Icons.wb_twilight_rounded,
    Icons.wb_sunny_rounded,
    Icons.sunny_snowing,
    Icons.wb_cloudy_outlined,
    Icons.nights_stay_rounded,
  ];
}

/// Gün yayı: vakitler yay üzerinde nokta; güneş şu anki konumda; ortada cami silueti
class _ArcPainter extends CustomPainter {
  final List<double> fr;
  final double sunF;
  final Pal p;
  _ArcPainter(this.fr, this.sunF, this.p);

  Offset _at(Size s, double f) {
    final cx = s.width / 2;
    final base = s.height * 0.88;
    final rx = s.width * 0.42;
    final ry = s.height * 0.78;
    return Offset(cx - rx * math.cos(math.pi * f), base - ry * math.sin(math.pi * f));
  }

  @override
  void paint(Canvas c, Size s) {
    final base = s.height * 0.88;
    // cami
    final mp = Paint()..color = p.soft.withOpacity(0.22);
    final cx = s.width / 2;
    c.drawArc(Rect.fromCenter(center: Offset(cx, base - 8), width: 74, height: 90), math.pi, math.pi, true, mp);
    c.drawRect(Rect.fromLTWH(cx - 37, base - 8, 74, 14), mp);
    for (final dx in [-58.0, 58.0]) {
      c.drawRect(Rect.fromLTWH(cx + dx - 5, base - 62, 10, 68), mp);
      c.drawCircle(Offset(cx + dx, base - 66), 5, mp);
    }
    // yay
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..color = p.line;
    final prog = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.5
      ..strokeCap = StrokeCap.round
      ..color = p.accent;
    final path = Path()..moveTo(_at(s, 0).dx, _at(s, 0).dy);
    final pp = Path()..moveTo(_at(s, 0).dx, _at(s, 0).dy);
    for (var i = 1; i <= 60; i++) {
      final f = i / 60;
      final o = _at(s, f);
      path.lineTo(o.dx, o.dy);
      if (f <= sunF) pp.lineTo(o.dx, o.dy);
    }
    c.drawLine(Offset(12, base), Offset(s.width - 12, base), line..strokeWidth = 1.2);
    line.strokeWidth = 2;
    c.drawPath(path, line);
    c.drawPath(pp, prog);
    for (final f in fr) {
      final o = _at(s, f);
      final passed = f <= sunF;
      c.drawCircle(o, 5.5, Paint()..color = passed ? p.accent : p.card);
      c.drawCircle(
          o,
          5.5,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.6
            ..color = passed ? p.accent : p.soft);
    }
    final sun = _at(s, sunF);
    c.drawCircle(sun, 20, Paint()..color = const Color(0xFFFFC94D).withOpacity(0.28));
    c.drawCircle(sun, 11, Paint()..color = const Color(0xFFFFB300));
  }

  @override
  bool shouldRepaint(_ArcPainter o) => o.sunF != sunF;
}

// ================= İMSAKİYE =================
class _ImsakiyeTab extends StatefulWidget {
  const _ImsakiyeTab();

  @override
  State<_ImsakiyeTab> createState() => _ImsakiyeTabState();
}

class _ImsakiyeTabState extends State<_ImsakiyeTab> {
  DateTime _m = DateTime(DateTime.now().year, DateTime.now().month);
  List<(int, List<String>)>? _rows;
  bool _loading = true;
  int _req = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final id = ++_req;
    setState(() {
      _loading = true;
      _rows = null;
    });
    final r = await _Imsakiye.month(_m.year, _m.month);
    if (!mounted || id != _req) return;
    setState(() {
      _rows = r;
      _loading = false;
    });
  }

  void _go(int n) {
    _m = DateTime(_m.year, _m.month + n);
    _load();
  }

  @override
  Widget build(BuildContext context) {
    final p = palOf(context);
    final now = DateTime.now();
    const cw = 62.0;
    return Column(children: [
      Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        IconButton(onPressed: () => _go(-1), icon: const Icon(Icons.chevron_left_rounded)),
        Column(children: [
          Text('${tx(_monthsTr[_m.month - 1])} ${_m.year}',
              style: TextStyle(color: p.ink, fontSize: 22, fontWeight: FontWeight.w800)),
          GestureDetector(
            onTap: () {
              _m = DateTime(now.year, now.month);
              _load();
            },
            child: Text(tx('Bugüne dön'),
                style: TextStyle(color: p.accent, fontWeight: FontWeight.w600)),
          ),
        ]),
        IconButton(onPressed: () => _go(1), icon: const Icon(Icons.chevron_right_rounded)),
      ]),
      Expanded(
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : _rows == null
                ? Center(
                    child: TextButton.icon(
                        onPressed: _load,
                        icon: const Icon(Icons.refresh_rounded),
                        label: Text(tx('Alınamadı. Dokun, yeniden dene.'))))
                : SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(14, 6, 14, 30),
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Container(
                        decoration: BoxDecoration(
                          color: p.card,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(color: p.line),
                        ),
                        child: Table(
                          defaultColumnWidth: const FixedColumnWidth(cw),
                          columnWidths: const {0: FixedColumnWidth(58)},
                          defaultVerticalAlignment: TableCellVerticalAlignment.middle,
                          children: [
                            TableRow(
                              decoration: BoxDecoration(color: p.line.withOpacity(0.35)),
                              children: [
                                for (final h in [tx('Gün'), ...prayerNames.map(tx)])
                                  Padding(
                                    padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
                                    child: Text(h,
                                        style: TextStyle(
                                            color: p.accent, fontWeight: FontWeight.w700, fontSize: 13)),
                                  ),
                              ],
                            ),
                            for (final r in _rows!)
                              TableRow(
                                decoration: BoxDecoration(
                                  color: (_m.year == now.year && _m.month == now.month && r.$1 == now.day)
                                      ? p.accent.withOpacity(0.18)
                                      : (r.$1.isEven ? p.line.withOpacity(0.15) : null),
                                ),
                                children: [
                                  Padding(
                                    padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
                                    child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text('${r.$1}',
                                              style: TextStyle(
                                                  color: p.ink, fontWeight: FontWeight.w700, fontSize: 16)),
                                          Text(wdShort(DateTime(_m.year, _m.month, r.$1).weekday),
                                              style: TextStyle(color: p.soft, fontSize: 11)),
                                        ]),
                                  ),
                                  for (final tm in r.$2)
                                    Padding(
                                      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 4),
                                      child: Text(tm,
                                          style: TextStyle(color: p.ink, fontSize: 14.5)),
                                    ),
                                ],
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
      ),
    ]);
  }
}

// ================= TAKVİM =================
class _CalTab extends StatefulWidget {
  const _CalTab();

  @override
  State<_CalTab> createState() => _CalTabState();
}

class _CalTabState extends State<_CalTab> {
  bool _hij = true;
  DateTime _anchor = _dateOnly(DateTime.now()); // gösterilen ayın içinden bir gün

  @override
  void initState() {
    super.initState();
    hijri.addListener(_u);
  }

  @override
  void dispose() {
    hijri.removeListener(_u);
    super.dispose();
  }

  void _u() {
    if (mounted) setState(() {});
  }

  DateTime _firstOfHijri(DateTime d) => _addDays(d, -(hijri.of(d).$3 - 1));

  void _go(int n) {
    if (_hij) {
      var f = _firstOfHijri(_anchor);
      if (n > 0) {
        final hm = hijri.of(f).$2;
        var d = f;
        while (hijri.of(d).$2 == hm) {
          d = _addDays(d, 1);
        }
        _anchor = d;
      } else {
        _anchor = _firstOfHijri(_addDays(f, -1));
      }
    } else {
      _anchor = DateTime(_anchor.year, _anchor.month + n, 1);
    }
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final p = palOf(context);
    final today = _dateOnly(DateTime.now());
    final dini = <DateTime>{
      ...hijri.events(_anchor.year).map((e) => e.date),
      ...hijri.events(_anchor.year + (_anchor.month == 12 ? 1 : 0)).map((e) => e.date),
      ...hijri.events(_anchor.year - (_anchor.month == 1 ? 1 : 0)).map((e) => e.date),
    };
    // gösterilen ayın günleri
    late final List<DateTime> days;
    late final String title;
    if (_hij) {
      final f = _firstOfHijri(_anchor);
      final h = hijri.of(f);
      days = [];
      var d = f;
      while (hijri.of(d).$2 == h.$2) {
        days.add(d);
        d = _addDays(d, 1);
      }
      title = '${tx(_hijriMonths[h.$2 - 1])} ${h.$1}';
    } else {
      final f = DateTime(_anchor.year, _anchor.month, 1);
      days = [for (var i = 0; DateTime(f.year, f.month, 1 + i).month == f.month; i++) DateTime(f.year, f.month, 1 + i)];
      title = '${tx(_monthsTr[f.month - 1])} ${f.year}';
    }
    final lead = days.first.weekday - 1;
    final th = hijri.of(today);
    return ListView(
      padding: const EdgeInsets.fromLTRB(14, 0, 14, 30),
      children: [
        Container(
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
              color: p.card,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: p.line)),
          child: Row(children: [
            for (final h in [true, false])
              Expanded(
                child: GestureDetector(
                  onTap: () => setState(() => _hij = h),
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: _hij == h ? p.accent.withOpacity(0.18) : null,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(h ? tx('Hicrî') : tx('Miladî'),
                        style: TextStyle(
                            fontWeight: FontWeight.w700, color: _hij == h ? p.accent : p.soft)),
                  ),
                ),
              ),
          ]),
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.fromLTRB(8, 10, 8, 14),
          decoration: BoxDecoration(
              color: p.card,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: p.line)),
          child: Column(children: [
            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              IconButton(onPressed: () => _go(-1), icon: const Icon(Icons.chevron_left_rounded)),
              Text(title, style: TextStyle(color: p.ink, fontSize: 22, fontWeight: FontWeight.w800)),
              IconButton(onPressed: () => _go(1), icon: const Icon(Icons.chevron_right_rounded)),
            ]),
            GestureDetector(
              onTap: () => setState(() => _anchor = today),
              child: Text(tx('Bugüne dön'),
                  style: TextStyle(color: p.accent, fontWeight: FontWeight.w600)),
            ),
            const SizedBox(height: 10),
            Row(children: [
              for (var d = 1; d <= 7; d++)
                Expanded(
                    child: Center(
                        child: Text(wdShort(d).substring(0, 2),
                            style: TextStyle(color: p.soft, fontWeight: FontWeight.w600)))),
            ]),
            const SizedBox(height: 6),
            for (var w = 0; w < ((lead + days.length + 6) ~/ 7); w++)
              Row(children: [
                for (var k = 0; k < 7; k++)
                  Expanded(child: () {
                    final i = w * 7 + k - lead;
                    if (i < 0 || i >= days.length) return const SizedBox(height: 56);
                    final d = days[i];
                    final h = hijri.of(d);
                    final isToday = d == today;
                    final big = _hij ? h.$3 : d.day;
                    final small = _hij ? '${d.day}/${d.month}' : '${h.$3}/${h.$2}';
                    return Container(
                      height: 56,
                      margin: const EdgeInsets.all(1.5),
                      decoration: BoxDecoration(
                        color: isToday ? p.accent : null,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                        Text('$big',
                            style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w700,
                                color: isToday ? Colors.white : p.ink)),
                        Text(small,
                            style: TextStyle(
                                fontSize: 10.5, color: isToday ? Colors.white70 : p.soft)),
                        if (dini.contains(d))
                          Container(
                              width: 5,
                              height: 5,
                              margin: const EdgeInsets.only(top: 1),
                              decoration: BoxDecoration(
                                  shape: BoxShape.circle, color: isToday ? Colors.white : p.accent)),
                      ]),
                    );
                  }()),
              ]),
            const SizedBox(height: 8),
            Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              Container(
                  width: 6,
                  height: 6,
                  decoration: BoxDecoration(shape: BoxShape.circle, color: p.accent)),
              const SizedBox(width: 6),
              Text(tx('Dinî gün veya gece'), style: TextStyle(color: p.soft)),
            ]),
          ]),
        ),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
              color: p.card,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: p.line)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(tx('BUGÜN'),
                style: TextStyle(
                    color: p.accent, letterSpacing: 2, fontWeight: FontWeight.w800, fontSize: 12)),
            const SizedBox(height: 6),
            Text('${today.day} ${tx(_monthsTr[today.month - 1])} ${today.year}, ${wdName(today.weekday)}',
                style: TextStyle(color: p.ink, fontSize: 18, fontWeight: FontWeight.w700)),
            Text('${th.$3} ${tx(_hijriMonths[th.$2 - 1])} ${th.$1}',
                style: TextStyle(color: p.soft, fontSize: 15)),
          ]),
        ),
      ],
    );
  }
}

// ================= DİNÎ GÜNLER =================
class _DiniTab extends StatefulWidget {
  const _DiniTab();

  @override
  State<_DiniTab> createState() => _DiniTabState();
}

class _DiniTabState extends State<_DiniTab> {
  int _year = DateTime.now().year;

  @override
  void initState() {
    super.initState();
    hijri.addListener(_u);
  }

  @override
  void dispose() {
    hijri.removeListener(_u);
    super.dispose();
  }

  void _u() {
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final p = palOf(context);
    final today = _dateOnly(DateTime.now());
    final list = hijri.events(_year);
    final all = [...hijri.events(today.year), ...hijri.events(today.year + 1)];
    final nxt = all.where((e) => !e.date.isBefore(today)).cast<DiniGun?>().firstWhere(
        (_) => true,
        orElse: () => null);
    String left(DateTime d) {
      final n = d.difference(today).inDays;
      return n == 0 ? tx('Bugün') : (n > 0 ? tx('{0} gün', ['$n']) : tx('Geçti'));
    }

    String dl(DateTime d) =>
        '${d.day} ${tx(_monthsTr[d.month - 1])} ${d.year} · ${wdName(d.weekday)}';
    return ListView(
      padding: const EdgeInsets.fromLTRB(14, 0, 14, 30),
      children: [
        if (nxt != null)
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
                color: p.card,
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: p.line)),
            child: Row(children: [
              CircleAvatar(
                  radius: 32,
                  backgroundColor: p.accent.withOpacity(0.15),
                  child: Icon(Icons.nightlight_outlined, color: p.accent, size: 32)),
              const SizedBox(width: 16),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(tx('SIRADAKİ'),
                      style: TextStyle(color: p.soft, letterSpacing: 2, fontSize: 12)),
                  Text(nxt.name,
                      style: TextStyle(color: p.ink, fontSize: 24, fontWeight: FontWeight.w800)),
                  Text(dl(nxt.date), style: TextStyle(color: p.soft, fontSize: 15)),
                ]),
              ),
            ]),
          ),
        const SizedBox(height: 12),
        SizedBox(
          height: 46,
          child: ListView(scrollDirection: Axis.horizontal, children: [
            for (var y = today.year; y <= today.year + 4; y++)
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ChoiceChip(
                  label: Text('$y', style: const TextStyle(fontSize: 16)),
                  selected: _year == y,
                  onSelected: (_) => setState(() => _year = y),
                ),
              ),
          ]),
        ),
        const SizedBox(height: 8),
        for (final e in list)
          Opacity(
            opacity: e.date.isBefore(today) ? 0.5 : 1,
            child: Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.fromLTRB(16, 14, 14, 14),
              decoration: BoxDecoration(
                color: p.card,
                borderRadius: BorderRadius.circular(18),
                border: Border(
                  left: BorderSide(
                      color: e.name.contains('Bayram') || e.name.contains('Ramazan')
                          ? const Color(0xFF8D6E24)
                          : p.accent,
                      width: 5),
                  top: BorderSide(color: p.line),
                  right: BorderSide(color: p.line),
                  bottom: BorderSide(color: p.line),
                ),
              ),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Expanded(
                      child: Text(e.name,
                          style: TextStyle(color: p.ink, fontSize: 19, fontWeight: FontWeight.w800))),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                    decoration: BoxDecoration(
                        color: p.accent.withOpacity(0.15), borderRadius: BorderRadius.circular(14)),
                    child: Text(left(e.date),
                        style: TextStyle(color: p.accent, fontWeight: FontWeight.w700)),
                  ),
                ]),
                const SizedBox(height: 4),
                Text(dl(e.date), style: TextStyle(color: p.ink, fontSize: 15)),
                Text(e.note, style: TextStyle(color: p.soft, fontSize: 13.5)),
              ]),
            ),
          ),
      ],
    );
  }
}
