import 'package:flutter/material.dart';
import 'tools.dart' show ToolPin;
import 'ambient.dart';
import 'data.dart';
import 'notify.dart';
import 'reminders.dart' show RemindersPage;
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
    final ls = x.leads.take(8).toList();
    for (var k = 0; k < ls.length; k++) {
      final day = occ.subtract(Duration(days: ls[k]));
      final when = DateTime(day.year, day.month, day.day, ls[k] == 0 ? 8 : 9, 0);
      if (when.isAfter(now)) {
        await Notifier.scheduleOnce(base + x.nid * 8 + k, _leadText(ls[k], x.title), when,
            title: x.group.isEmpty ? tx('Önemli gün') : x.group);
      }
    }
  }
}

Future<void> cancelImpDate(ImpDate x) async {
  for (var k = 0; k < 8; k++) {
    await Notifier.cancelOnce(910000000 + x.nid * 8 + k);
  }
}

Future<void> syncHolidays() async {
  store.migrate46((r) => Notifier.cancelReminder(r));
  await syncImpDates();
  const base = 900000000;
  final now = DateTime.now();
  final t0 = DateTime(now.year, now.month, now.day);
  // eski kayıtları temizle: 130 gün x 2
  for (var i = 0; i < 130; i++) {
    final k = base + (t0.add(Duration(days: i)).difference(DateTime(2024)).inDays) * 2;
    await Notifier.cancelOnce(k);
    await Notifier.cancelOnce(k + 1);
  }
  if (!store.pBool('hol_on', true)) return;
  for (final h in holidaysAhead(120)) {
    final key = base + h.date.difference(DateTime(2024)).inDays * 2;
    final name = tx(h.name);
    final eve = h.date.subtract(const Duration(days: 7));
    final w1 = DateTime(eve.year, eve.month, eve.day, 9, 0);
    if (w1.isAfter(now)) {
      await Notifier.scheduleOnce(key, tx('1 hafta sonra {0}', [name]), w1,
          title: tx('Önemli gün'));
    }
    final w2 = DateTime(h.date.year, h.date.month, h.date.day, 8, 0);
    if (w2.isAfter(now)) {
      await Notifier.scheduleOnce(key + 1, tx('Bugün {0}', [name]), w2,
          title: tx('Önemli gün'));
    }
  }
}

// ---------------------------------------------------------------
// SAYFA: kişisel tarihler (başlıklı) + yaklaşan milli / dini günler
// ---------------------------------------------------------------
String _repText(ImpDate x) {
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

class HolidaysPage extends StatelessWidget {
  const HolidaysPage({super.key});

  Future<void> _del(BuildContext context, ImpDate x) async {
    store.impDelete(x.id);
    await cancelImpDate(x);
    if (!context.mounted) return;
    showUndo(context, tx('Silindi'), () {
      store.impRestore(x);
      syncImpDates();
    });
  }

  @override
  Widget build(BuildContext context) {
    final p = palOf(context);
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final now = DateTime.now();
        final t0 = DateTime(now.year, now.month, now.day);
        final list = [
          for (final h in [...holidaysOfYear(t0.year), ...holidaysOfYear(t0.year + 1)])
            if (!h.date.isBefore(t0) && !h.custom) h
        ].take(30).toList();
        String two(int n) => n.toString().padLeft(2, '0');
        String dateText(DateTime d) => '${two(d.day)} ${monName(d.month)} ${d.year}';
        // kişisel tarihler başlıklara göre
        final groups = <String>[
          ...store.impGroups,
          if (store.impDates.any((x) => x.group.isEmpty)) '',
        ];
        Widget personal() {
          if (store.impDates.isEmpty) {
            return Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
              child: Text(
                  tx('Doğum günü, kasko, muayene, bakım gibi tarihlerini + ile ekle. Bildirim önceden ve gününde gelir.'),
                  style: TextStyle(color: p.soft, height: 1.35)),
            );
          }
          final out = <Widget>[];
          for (final g in groups) {
            final items = [for (final x in store.impDates) if (x.group == g) x];
            if (items.isEmpty) continue;
            items.sort((a, b) {
              final da = a.nextOn(now), db = b.nextOn(now);
              if (da == null && db == null) return 0;
              if (da == null) return 1;
              if (db == null) return -1;
              return da.compareTo(db);
            });
            out.add(Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 4),
              child: Text(g.isEmpty ? tx('Diğer') : g,
                  style: TextStyle(color: p.soft, fontWeight: FontWeight.w700, fontSize: 13)),
            ));
            for (final x in items) {
              final nx = x.nextOn(now);
              final left = nx == null ? null : nx.difference(t0).inDays;
              out.add(Dismissible(
                key: ValueKey('imp_${x.id}'),
                direction: DismissDirection.endToStart,
                background: Container(
                  color: p.editBg,
                  alignment: Alignment.centerRight,
                  padding: const EdgeInsets.only(right: 20),
                  child: Icon(Icons.delete_outline_rounded, color: p.soft),
                ),
                onDismissed: (_) => _del(context, x),
                child: ListTile(
                  leading: Icon(Icons.event_rounded, color: p.accent),
                  title: Text(x.title, style: TextStyle(color: p.ink)),
                  subtitle: Text(
                      '${nx == null ? tx('Geçti') : dateText(nx)} · ${_repText(x)}',
                      style: TextStyle(color: p.soft)),
                  trailing: Text(
                      left == null
                          ? ''
                          : (left == 0 ? tx('Bugün') : tx('{0} gün', ['$left'])),
                      style: TextStyle(
                          color: (left != null && left <= 7) ? p.accent : p.soft,
                          fontWeight: FontWeight.w600)),
                  onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(
                      builder: (_) => ImpDateEditor(item: x))),
                ),
              ));
            }
          }
          return Column(children: out);
        }

        return AmbScaffold(
          kind: 'settings',
          backgroundColor: ambBg(p),
          appBar: AppBar(
            backgroundColor: ambBg(p),
            elevation: 0,
            scrolledUnderElevation: 0,
            title: Text(tx('Önemli günler')),
            actions: [
              const ToolPin(),
              PopupMenuButton<int>(
                onSelected: (v) {
                  if (v == 0) {
                    Navigator.of(context).push(
                        MaterialPageRoute<void>(builder: (_) => const RemindersPage()));
                  }
                },
                itemBuilder: (_) => [
                  PopupMenuItem(value: 0, child: Text(tx('Eski hatırlatıcılar'))),
                ],
              ),
            ],
          ),
          floatingActionButton: FloatingActionButton(
            onPressed: () => Navigator.of(context)
                .push(MaterialPageRoute<void>(builder: (_) => const ImpDateEditor())),
            child: const Icon(Icons.add_rounded),
          ),
          body: ListView(
            padding: const EdgeInsets.only(bottom: 100),
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
                child: Text(tx('Kişisel'),
                    style: TextStyle(color: p.ink, fontWeight: FontWeight.w700, fontSize: 16)),
              ),
              personal(),
              const Divider(height: 28),
              SwitchListTile(
                secondary: const Icon(Icons.notifications_active_outlined),
                title: Text(tx('Bildirim')),
                subtitle: Text(tx('1 hafta önce ve gününde (sabah)')),
                value: store.pBool('hol_on', true),
                onChanged: (v) {
                  store.setProf('hol_on', v);
                  syncHolidays();
                },
              ),
              SwitchListTile(
                secondary: const Icon(Icons.flag_outlined),
                title: Text(tx('Milli günler')),
                value: store.pBool('hol_milli', true),
                onChanged: (v) {
                  store.setProf('hol_milli', v);
                  syncHolidays();
                },
              ),
              SwitchListTile(
                secondary: const Icon(Icons.mosque_rounded),
                title: Text(tx('Dini günler')),
                value: store.pBool('hol_dini', true),
                onChanged: (v) {
                  store.setProf('hol_dini', v);
                  syncHolidays();
                },
              ),
              const Divider(),
              for (final h in list)
                ListTile(
                  leading: Icon(
                      h.religious ? Icons.mosque_rounded : Icons.flag_rounded,
                      color: h.religious ? const Color(0xFF2E9E8F) : const Color(0xFFD64545)),
                  title: Text(tx(h.name), style: TextStyle(color: p.ink)),
                  subtitle: Text(
                      '${dateText(h.date)}${h.approx ? ' · ${tx('tahmini')}' : ''}',
                      style: TextStyle(color: p.soft)),
                  trailing: Text(() {
                    final n = _daysTo(h.date);
                    return n == 0 ? tx('Bugün') : tx('{0} gün', ['$n']);
                  }(), style: TextStyle(color: p.soft)),
                ),
            ],
          ),
        );
      },
    );
  }
}

// ---------------------------------------------------------------
// KİŞİSEL TARİH EKLE / DÜZENLE
// ---------------------------------------------------------------
class ImpDateEditor extends StatefulWidget {
  final ImpDate? item;
  const ImpDateEditor({super.key, this.item});

  @override
  State<ImpDateEditor> createState() => _ImpDateEditorState();
}

class _ImpDateEditorState extends State<ImpDateEditor> {
  late final TextEditingController _title =
      TextEditingController(text: widget.item?.title ?? '');
  late String _group = widget.item?.group ?? '';
  late DateTime _date = widget.item?.date ?? DateTime.now();
  late int _rep = widget.item?.rep ?? 1;
  late String _unit = widget.item?.unit ?? 'y';
  late Set<int> _leads = {...(widget.item?.leads ?? [7, 0])};

  static const _reps = <(String, int, String)>[
    ('Bir kez', 0, 'y'),
    ('Her yıl', 1, 'y'),
    ('2 yılda bir', 2, 'y'),
    ('6 ayda bir', 6, 'm'),
    ('3 ayda bir', 3, 'm'),
    ('Her ay', 1, 'm'),
    ('Her hafta', 1, 'w'),
  ];
  static const _leadOpts = <(String, int)>[
    ('Gününde', 0),
    ('1 gün önce', 1),
    ('3 gün önce', 3),
    ('1 hafta önce', 7),
    ('2 hafta önce', 14),
    ('1 ay önce', 30),
  ];

  @override
  void dispose() {
    _title.dispose();
    super.dispose();
  }

  Future<void> _pickGroup() async {
    final p = palOf(context);
    final pick = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: p.card,
      builder: (ctx) => SafeArea(
        child: ListView(shrinkWrap: true, children: [
          for (final g in store.impGroups)
            ListTile(
              leading: const Icon(Icons.folder_outlined),
              title: Text(g),
              trailing: _group == g ? const Icon(Icons.check_rounded) : null,
              onTap: () => Navigator.pop(ctx, g),
            ),
          ListTile(
            leading: const Icon(Icons.add_rounded),
            title: Text(tx('Yeni başlık')),
            onTap: () => Navigator.pop(ctx, '\u0000new'),
          ),
        ]),
      ),
    );
    if (pick == null) return;
    if (pick == '\u0000new') {
      if (!mounted) return;
      final n = await askText(context, tx('Yeni başlık'),
          label: tx('Başlık (Doğum günleri, Araç...)'));
      if (n == null) return;
      setState(() => _group = n);
    } else {
      setState(() => _group = pick);
    }
  }

  Future<void> _save() async {
    final t = _title.text.trim();
    if (t.isEmpty) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(tx('Bir ad yaz.'))));
      return;
    }
    final x = widget.item ?? ImpDate(store.newId(), dateMs: 0);
    x.title = t;
    x.group = _group;
    x.dateMs = DateTime(_date.year, _date.month, _date.day).millisecondsSinceEpoch;
    x.rep = _rep;
    x.unit = _unit;
    x.leads = (_leads.toList()..sort((a, b) => b.compareTo(a)));
    store.impSave(x);
    await syncImpDates();
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final p = palOf(context);
    String two(int n) => n.toString().padLeft(2, '0');
    return Scaffold(
      backgroundColor: p.bg,
      appBar: AppBar(
        backgroundColor: p.bg,
        elevation: 0,
        scrolledUnderElevation: 0,
        title: Text(widget.item == null ? tx('Yeni tarih') : tx('Tarihi düzenle')),
        actions: [
          TextButton(onPressed: _save, child: Text(tx('Kaydet'))),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(18, 0, 18, 40),
        children: [
          TextField(
            controller: _title,
            autofocus: widget.item == null,
            style: TextStyle(color: p.ink, fontSize: 18),
            decoration: InputDecoration(
                hintText: tx('Ad (Ayşe\'nin doğum günü, Kasko...)'),
                hintStyle: TextStyle(color: p.soft)),
          ),
          const SizedBox(height: 8),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.folder_outlined),
            title: Text(_group.isEmpty ? tx('Başlık seç') : _group),
            onTap: _pickGroup,
          ),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.event_rounded),
            title: Text('${two(_date.day)} ${monName(_date.month)} ${_date.year}'),
            onTap: () async {
              final d = await showDatePicker(
                context: context,
                initialDate: _date,
                firstDate: DateTime(1900),
                lastDate: DateTime(2100),
              );
              if (d != null) setState(() => _date = d);
            },
          ),
          const SizedBox(height: 8),
          Text(tx('Tekrar'), style: TextStyle(color: p.soft, fontSize: 13)),
          Wrap(spacing: 8, children: [
            for (final r in _reps)
              ChoiceChip(
                label: Text(tx(r.$1)),
                selected: _rep == r.$2 && (r.$2 == 0 || _unit == r.$3),
                onSelected: (_) => setState(() {
                  _rep = r.$2;
                  _unit = r.$3;
                }),
              ),
          ]),
          const SizedBox(height: 14),
          Text(tx('Ne zaman haber verilsin'), style: TextStyle(color: p.soft, fontSize: 13)),
          Wrap(spacing: 8, children: [
            for (final l in _leadOpts)
              FilterChip(
                label: Text(tx(l.$1)),
                selected: _leads.contains(l.$2),
                onSelected: (v) => setState(() {
                  if (v) {
                    _leads.add(l.$2);
                  } else if (_leads.length > 1) {
                    _leads.remove(l.$2);
                  }
                }),
              ),
          ]),
        ],
      ),
    );
  }
}
