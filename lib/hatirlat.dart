import 'package:flutter/material.dart';
import 'ambient.dart';
import 'data.dart';
import 'holidays.dart';
import 'strings.dart';
import 'theme.dart';
import 'ui.dart';

// ---------------------------------------------------------------
// HATIRLATICILAR (1.25.57): Notlar sayfasının içinde başlık kutuları.
//  - Her başlık (Doğum günü, Araba...) bir kutu; kayıtlar kutunun içinde
//  - Milli günler ve Dini günler hazır kutular (hatırlatma günleri ayarlanır)
//  - Her kayıtta en fazla 3 hatırlatma: kaç gün önce + saat
//  - Başlık simgesini kullanıcı seçer (Ayarlar'da 'impic_<başlık>')
// ---------------------------------------------------------------

/// Hazır semboller: ad, simge, ton
const kImpIcons = <(String, IconData, Color)>[
  ('Doğum günü', Icons.cake_rounded, Color(0xFFE0607E)),
  ('Araba', Icons.directions_car_rounded, Color(0xFF4A90D9)),
  ('Evlilik', Icons.favorite_rounded, Color(0xFFD64F7A)),
  ('Ev', Icons.home_rounded, Color(0xFF4CAF7A)),
  ('Sağlık', Icons.medical_services_rounded, Color(0xFF22B3B3)),
  ('İlaç', Icons.medication_rounded, Color(0xFF3FA36B)),
  ('Fatura', Icons.receipt_long_rounded, Color(0xFFE8913A)),
  ('Sigorta', Icons.verified_user_rounded, Color(0xFF5B7FD6)),
  ('Okul', Icons.school_rounded, Color(0xFF8E6BD8)),
  ('İş', Icons.work_rounded, Color(0xFF7F8FA6)),
  ('Seyahat', Icons.flight_rounded, Color(0xFF3C9CD6)),
  ('Evcil hayvan', Icons.pets_rounded, Color(0xFFC98A3A)),
  ('Hediye', Icons.card_giftcard_rounded, Color(0xFFD9548A)),
  ('Bakım', Icons.build_rounded, Color(0xFF7F8FA6)),
  ('Diğer', Icons.event_rounded, Color(0xFF7F8FA6)),
];

const _kMilliTone = Color(0xFFE8913A);
const _kDiniTone = Color(0xFF2E9E8F);

/// Başlıktaki kelimeye göre otomatik simge (kImpIcons sırasıyla)
/// Kısa kelimeler (ev, iş) yalnız tam kelime olarak eşleşir, uzunlar içerik olarak
const _kImpWords = <List<String>>[
  ['dogum', 'yas gunu', 'dogumgunu'],
  ['arac', 'araba', 'kasko', 'muayene', 'otomobil'],
  ['yildonum', 'nisan', 'evlilik', 'dugun'],
  ['kira', 'aidat', 'tapu', 'ev'],
  ['doktor', 'kontrol', 'asi', 'saglik', 'hastane', 'randevu'],
  ['ilac', 'vitamin'],
  ['fatura', 'abonelik', 'vergi'],
  ['sigorta', 'police'],
  ['okul', 'sinav', 'kurs', 'ders'],
  ['is', 'toplanti', 'mesai'],
  ['tatil', 'ucus', 'bilet', 'seyahat', 'otel'],
  ['kedi', 'kopek', 'veteriner'],
  ['hediye', 'kutlama'],
  ['bakim', 'tamir', 'servis'],
];

String _impNorm(String t) {
  var x = t.replaceAll('İ', 'i').replaceAll('I', 'ı').toLowerCase();
  const m = {'ç': 'c', 'ğ': 'g', 'ı': 'i', 'ö': 'o', 'ş': 's', 'ü': 'u'};
  m.forEach((k, v) => x = x.replaceAll(k, v));
  return x;
}

int _impAuto(String group) {
  final g = _impNorm(group);
  final words = g.split(RegExp(r'[^a-z0-9]+')).where((w) => w.isNotEmpty).toSet();
  for (var i = 0; i < _kImpWords.length; i++) {
    for (final k in _kImpWords[i]) {
      final hit = k.length <= 3 ? words.contains(k) : g.contains(k);
      if (hit) return i;
    }
  }
  return kImpIcons.length - 1;
}

/// Başlığın simge sırası: elle seçilmişse o; yoksa başlıktaki kelimeye göre; yoksa Diğer
int impIconIndex(String group) {
  final v = store.pInt('impic_$group', -1);
  if (v >= 0 && v < kImpIcons.length) return v;
  return _impAuto(group);
}

Future<void> pickImpIcon(BuildContext context, String group) async {
  final p = palOf(context);
  final i = await showModalBottomSheet<int>(
    context: context,
    backgroundColor: p.card,
    isScrollControlled: true,
    builder: (ctx) => SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Wrap(spacing: 10, runSpacing: 14, children: [
          for (var k = 0; k < kImpIcons.length; k++)
            GestureDetector(
              onTap: () => Navigator.pop(ctx, k),
              child: SizedBox(
                width: 76,
                child: Column(children: [
                  toneIcon(p, kImpIcons[k].$3, kImpIcons[k].$2, size: 46),
                  const SizedBox(height: 4),
                  Text(tx(kImpIcons[k].$1),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 11.5, color: p.soft)),
                ]),
              ),
            ),
        ]),
      ),
    ),
  );
  if (i != null) store.setProf('impic_$group', i);
}

String _two(int n) => n.toString().padLeft(2, '0');

String _leftText(DateTime? nx) {
  if (nx == null) return '';
  final now = DateTime.now();
  final left = nx.difference(DateTime(now.year, now.month, now.day)).inDays;
  return left <= 0 ? tx('Bugün') : tx('{0} gün', ['$left']);
}

/// Bir başlık kutusu: simge ve ad üstte, kayıtlar (en fazla 3) içinde
Widget _box(BuildContext context, Pal p,
    {required IconData ic,
    required Color tone,
    required String title,
    required List<(String, String)> rows,
    int more = 0,
    String? note,
    required VoidCallback onTap}) {
  return Container(
    decoration: toneCardDeco(p, tone),
    child: Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(14),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(children: [
                toneIcon(p, tone, ic, size: 32),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                          color: p.ink, fontSize: 15, fontWeight: FontWeight.w700)),
                ),
              ]),
              const SizedBox(height: 6),
              if (note != null)
                Text(note, style: TextStyle(color: p.soft, fontSize: 12.5)),
              for (final r in rows)
                Container(
                  margin: const EdgeInsets.only(top: 2),
                  padding: const EdgeInsets.only(top: 3),
                  decoration: BoxDecoration(
                      border: Border(top: BorderSide(color: p.tint(tone).withOpacity(0.25)))),
                  child: Row(children: [
                    Expanded(
                      child: Text(r.$1,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(color: p.ink, fontSize: 13)),
                    ),
                    const SizedBox(width: 6),
                    Text(r.$2, style: TextStyle(color: p.soft, fontSize: 12)),
                  ]),
                ),
              if (more > 0)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(tx('+ {0} tane daha', ['$more']),
                      style: TextStyle(color: p.soft, fontSize: 12)),
                ),
            ],
          ),
        ),
      ),
    ),
  );
}

/// Kaydedilmiş sıraya göre dizer; kayıtsız (yeni) öğeler en üstte kendi sırasıyla kalır
List<T> applyOrder<T>(List<T> items, String pref, String Function(T) idOf,
    {int Function(T)? group}) {
  final ord = store.pStr(pref).split('|').where((e) => e.isNotEmpty).toList();
  final idx = <String, int>{for (var i = 0; i < ord.length; i++) ord[i]: i};
  final dec = <(int, T)>[for (var i = 0; i < items.length; i++) (i, items[i])];
  dec.sort((x, y) {
    final gx = group?.call(x.$2) ?? 0, gy = group?.call(y.$2) ?? 0;
    if (gx != gy) return gx.compareTo(gy);
    final ix = idx[idOf(x.$2)] ?? -1, iy = idx[idOf(y.$2)] ?? -1;
    if (ix != iy) return ix.compareTo(iy);
    return x.$1.compareTo(y.$1);
  });
  return [for (final d in dec) d.$2];
}

/// [from] öğesini [to] öğesinin yerine taşır ve sırayı kaydeder ([full]: şu anki tam sıra)
void moveOrder(String pref, List<String> full, String from, String to) {
  final l = [...full];
  final a = l.indexOf(from), b = l.indexOf(to);
  if (a < 0 || b < 0 || a == b) return;
  l.removeAt(a);
  l.insert(b, from);
  store.setProf(pref, l.join('|'));
}

/// Uzun basıp sürükleyerek yer değiştirme; yalnız aynı [kind] arasında
class DragSlot extends StatelessWidget {
  /// Sürükleme sürerken true (ızgara kenarda kendiliğinden kayar)
  static final ValueNotifier<bool> active = ValueNotifier<bool>(false);
  final String id;
  final String kind;
  final Widget child;
  final void Function(String from, String to) onDrop;
  const DragSlot(
      {super.key,
      required this.id,
      required this.kind,
      required this.child,
      required this.onDrop});

  @override
  Widget build(BuildContext context) {
    final hi = Theme.of(context).colorScheme.primary;
    return LayoutBuilder(
      builder: (context, c) => DragTarget<(String, String)>(
        onWillAcceptWithDetails: (d) => d.data.$1 == kind && d.data.$2 != id,
        onAcceptWithDetails: (d) => onDrop(d.data.$2, id),
        builder: (context, cand, _) => LongPressDraggable<(String, String)>(
          data: (kind, id),
          onDragStarted: () => DragSlot.active.value = true,
          onDragEnd: (_) => DragSlot.active.value = false,
          feedback: Material(
            color: Colors.transparent,
            child: SizedBox(
                width: c.maxWidth, child: Opacity(opacity: 0.92, child: child)),
          ),
          childWhenDragging: Opacity(opacity: 0.25, child: child),
          child: Container(
            decoration: cand.isEmpty
                ? null
                : BoxDecoration(
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: hi, width: 2)),
            child: child,
          ),
        ),
      ),
    );
  }
}

/// Notlar ızgarasına eklenecek hatırlatıcı kutuları ([holidays] true ise Milli ve Dini günler de;
/// [hideOff] true ise kapalı olan Milli/Dini kutusu gizlenir). Uzun basıp sürükleyerek sıralanır.
List<Widget> impBoxes(BuildContext context, Pal p,
    {required bool holidays, bool hideOff = false}) {
  final now = DateTime.now();
  final keyed = <(String, Widget)>[];
  final groups = <String>[
    ...store.impGroups,
    if (store.impDates.any((x) => x.group.isEmpty)) '',
  ];
  final allKeys = <String>[];
  for (final g in groups) {
    final items = [for (final x in store.impDates) if (x.group == g) x];
    if (items.isEmpty) continue;
    allKeys.add('g:$g');
    items.sort((a, b) {
      final da = a.nextOn(now), db = b.nextOn(now);
      if (da == null && db == null) return 0;
      if (da == null) return 1;
      if (db == null) return -1;
      return da.compareTo(db);
    });
    final ic = kImpIcons[impIconIndex(g)];
    keyed.add((
      'g:$g',
      _box(context, p,
          ic: ic.$2,
          tone: ic.$3,
          title: g.isEmpty ? tx('Diğer') : g,
          rows: [for (final x in items.take(3)) (x.title, _leftText(x.nextOn(now)))],
          more: items.length > 3 ? items.length - 3 : 0,
          onTap: () => Navigator.of(context)
              .push(MaterialPageRoute<void>(builder: (_) => ImpGroupPage(group: g)))),
    ));
  }
  allKeys.addAll(['h:0', 'h:1']);
  if (holidays) {
    for (final rel in [false, true]) {
      final on = store.pBool(rel ? 'hol_dini' : 'hol_milli', true);
      if (hideOff && !on) continue;
      final t0 = DateTime(now.year, now.month, now.day);
      final list = on
          ? [
              for (final h in [...holidaysOfYear(t0.year), ...holidaysOfYear(t0.year + 1)])
                if (!h.date.isBefore(t0) && !h.custom && h.religious == rel) h
            ]
          : <Holiday>[];
      keyed.add((
        rel ? 'h:1' : 'h:0',
        _box(context, p,
            ic: rel ? Icons.mosque_rounded : Icons.flag_rounded,
            tone: rel ? _kDiniTone : _kMilliTone,
            title: rel ? tx('Dini günler') : tx('Milli günler'),
            note: on ? null : tx('Kapalı'),
            rows: [for (final h in list.take(2)) (tx(h.name), _leftText(h.date))],
            more: list.length > 2 ? list.length - 2 : 0,
            onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(
                builder: (_) => HolidayGroupPage(religious: rel)))),
      ));
    }
  }
  final full = applyOrder<String>(allKeys, 'boxord', (k) => k);
  final shown = applyOrder<(String, Widget)>(keyed, 'boxord', (k) => k.$1);
  return [
    for (final k in shown)
      DragSlot(
        key: ValueKey('box_${k.$1}'),
        id: k.$1,
        kind: 'box',
        onDrop: (f, t) => moveOrder('boxord', full, f, t),
        child: k.$2,
      ),
  ];
}

/// Izgaranın sonundaki kesik çizgili "Yeni başlık" kutusu
Widget impNewBox(BuildContext context, Pal p) {
  return InkWell(
    borderRadius: BorderRadius.circular(14),
    onTap: () async {
      final n = await askText(context, tx('Yeni başlık'),
          label: tx('Başlık (Doğum günleri, Araç...)'));
      if (n == null || n.trim().isEmpty || !context.mounted) return;
      Navigator.of(context).push(MaterialPageRoute<void>(
          builder: (_) => ImpDateEditor(initialGroup: n.trim())));
    },
    child: Container(
      height: 64,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: p.line, width: 1.2),
      ),
      alignment: Alignment.center,
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(Icons.add_rounded, color: p.soft),
        const SizedBox(width: 6),
        Text(tx('Yeni başlık'), style: TextStyle(color: p.soft)),
      ]),
    ),
  );
}

/// Izgaradaki yükseklik tahmini (sütunları dengelemek için)
double impBoxHeight(Widget w) => 118;

// ---------------------------------------------------------------
// BAŞLIK SAYFASI: kutuya dokununca; kayıtlar listelenir, eklenir, düzenlenir, silinir
// ---------------------------------------------------------------
class ImpGroupPage extends StatelessWidget {
  final String group;
  const ImpGroupPage({super.key, required this.group});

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
        final items = [for (final x in store.impDates) if (x.group == group) x];
        items.sort((a, b) {
          final da = a.nextOn(now), db = b.nextOn(now);
          if (da == null && db == null) return 0;
          if (da == null) return 1;
          if (db == null) return -1;
          return da.compareTo(db);
        });
        final ic = kImpIcons[impIconIndex(group)];
        String dateText(DateTime d) => '${_two(d.day)} ${monName(d.month)} ${d.year}';
        return AmbScaffold(
          kind: 'settings',
          backgroundColor: ambBg(p),
          appBar: AppBar(
            backgroundColor: ambBg(p),
            elevation: 0,
            scrolledUnderElevation: 0,
            title: Row(children: [
              toneIcon(p, ic.$3, ic.$2, size: 32),
              const SizedBox(width: 10),
              Flexible(child: Text(group.isEmpty ? tx('Diğer') : group)),
            ]),
            actions: [
              IconButton(
                tooltip: tx('Simgeyi değiştir'),
                icon: const Icon(Icons.palette_outlined),
                onPressed: () => pickImpIcon(context, group),
              ),
            ],
          ),
          floatingActionButton: FloatingActionButton(
            onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(
                builder: (_) => ImpDateEditor(initialGroup: group))),
            child: const Icon(Icons.add_rounded),
          ),
          body: items.isEmpty
              ? Center(
                  child: Padding(
                  padding: const EdgeInsets.all(32),
                  child: Text(tx('Bu başlıkta kayıt yok. + ile ekle.'),
                      textAlign: TextAlign.center, style: TextStyle(color: p.soft)),
                ))
              : ListView(
                  padding: const EdgeInsets.fromLTRB(14, 6, 14, 100),
                  children: [
                    for (final x in items)
                      Dismissible(
                        key: ValueKey('imp_${x.id}'),
                        direction: DismissDirection.endToStart,
                        background: Container(
                          margin: const EdgeInsets.only(bottom: 8),
                          decoration: BoxDecoration(
                              color: p.delBg, borderRadius: BorderRadius.circular(14)),
                          alignment: Alignment.centerRight,
                          padding: const EdgeInsets.only(right: 20),
                          child: Icon(Icons.delete_outline_rounded, color: p.soft),
                        ),
                        onDismissed: (_) => _del(context, x),
                        child: Container(
                          margin: const EdgeInsets.only(bottom: 8),
                          decoration: toneCardDeco(p, ic.$3, light: true),
                          child: Material(
                            color: Colors.transparent,
                            borderRadius: BorderRadius.circular(14),
                            clipBehavior: Clip.antiAlias,
                            child: ListTile(
                              title: Text(x.title,
                                  style: TextStyle(
                                      color: p.ink, fontWeight: FontWeight.w600)),
                              subtitle: Text(() {
                                final nx = x.nextOn(now);
                                return '${nx == null ? tx('Geçti') : dateText(nx)} · ${impRepText(x)}';
                              }(), style: TextStyle(color: p.soft)),
                              trailing: Text(_leftText(x.nextOn(now)),
                                  style: TextStyle(
                                      color: p.soft, fontWeight: FontWeight.w600)),
                              onTap: () => Navigator.of(context).push(
                                  MaterialPageRoute<void>(
                                      builder: (_) => ImpDateEditor(item: x))),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
        );
      },
    );
  }
}

// ---------------------------------------------------------------
// MİLLİ / DİNİ GÜNLER SAYFASI: açma kapama + 1./2./3. hatırlatma günü + yaklaşan günler
// ---------------------------------------------------------------
class HolidayGroupPage extends StatefulWidget {
  final bool religious;
  const HolidayGroupPage({super.key, required this.religious});

  @override
  State<HolidayGroupPage> createState() => _HolidayGroupPageState();
}

class _HolidayGroupPageState extends State<HolidayGroupPage> {
  late final List<TextEditingController> _c = () {
    final l = holidayLeads(widget.religious);
    return [
      for (var k = 0; k < 3; k++) TextEditingController(text: k < l.length ? '${l[k]}' : '')
    ];
  }();

  @override
  void dispose() {
    for (final c in _c) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    final l = <int>[];
    for (final c in _c) {
      final n = int.tryParse(c.text.trim());
      if (n != null && n >= 0 && n < 400 && !l.contains(n)) l.add(n);
    }
    l.sort((a, b) => b.compareTo(a));
    setHolidayLeads(widget.religious, l);
    FocusManager.instance.primaryFocus?.unfocus();
    await syncHolidays();
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(tx('Kaydedildi'))));
  }

  @override
  Widget build(BuildContext context) {
    final p = palOf(context);
    final rel = widget.religious;
    final key = rel ? 'hol_dini' : 'hol_milli';
    final tone = rel ? _kDiniTone : _kMilliTone;
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final now = DateTime.now();
        final t0 = DateTime(now.year, now.month, now.day);
        final list = [
          for (final h in [...holidaysOfYear(t0.year), ...holidaysOfYear(t0.year + 1)])
            if (!h.date.isBefore(t0) && !h.custom && h.religious == rel) h
        ].take(30).toList();
        String dateText(DateTime d) => '${_two(d.day)} ${monName(d.month)} ${d.year}';
        return AmbScaffold(
          kind: 'settings',
          backgroundColor: ambBg(p),
          appBar: AppBar(
            backgroundColor: ambBg(p),
            elevation: 0,
            scrolledUnderElevation: 0,
            title: Row(children: [
              toneIcon(p, tone, rel ? Icons.mosque_rounded : Icons.flag_rounded, size: 32),
              const SizedBox(width: 10),
              Flexible(child: Text(rel ? tx('Dini günler') : tx('Milli günler'))),
            ]),
            actions: [TextButton(onPressed: _save, child: Text(tx('Kaydet')))],
          ),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 40),
            children: [
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(rel ? tx('Dini günleri göster') : tx('Milli günleri göster')),
                value: store.pBool(key, true),
                onChanged: (v) {
                  store.setProf(key, v);
                  syncHolidays();
                },
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(tx('Bildirim')),
                subtitle: Text(tx('Milli ve dini günlerin ikisi için de geçerli')),
                value: store.pBool('hol_on', true),
                onChanged: (v) {
                  store.setProf('hol_on', v);
                  syncHolidays();
                },
              ),
              const SizedBox(height: 8),
              Text(tx('Hatırlatma (kaç gün önce)'),
                  style: TextStyle(color: p.soft, fontSize: 13)),
              const SizedBox(height: 6),
              for (var k = 0; k < 3; k++)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Row(children: [
                    SizedBox(
                        width: 110,
                        child: Text(tx('{0}. Hatırlatma', ['${k + 1}']),
                            style: TextStyle(color: p.ink))),
                    SizedBox(
                      width: 80,
                      child: TextField(
                        controller: _c[k],
                        keyboardType: TextInputType.number,
                        textAlign: TextAlign.center,
                        decoration: InputDecoration(
                            isDense: true,
                            hintText: '-',
                            border: const OutlineInputBorder()),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(tx('gün önce'), style: TextStyle(color: p.soft)),
                  ]),
                ),
              Text(tx('0 = gününde. Boş bırakırsan o hatırlatma kapalı.'),
                  style: TextStyle(color: p.soft, fontSize: 12.5)),
              const Divider(height: 28),
              for (final h in list)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(rel ? Icons.mosque_rounded : Icons.flag_rounded,
                      color: p.tint(tone)),
                  title: Text(tx(h.name), style: TextStyle(color: p.ink)),
                  subtitle: Text(
                      '${dateText(h.date)}${h.approx ? ' · ${tx('tahmini')}' : ''}',
                      style: TextStyle(color: p.soft)),
                  trailing: Text(_leftText(h.date), style: TextStyle(color: p.soft)),
                ),
            ],
          ),
        );
      },
    );
  }
}

// ---------------------------------------------------------------
// KİŞİSEL HATIRLATICI EKLE / DÜZENLE: ad, başlık, simge, tarih, tekrar, 1./2./3. hatırlatma
// ---------------------------------------------------------------
class ImpDateEditor extends StatefulWidget {
  final ImpDate? item;
  final String? initialGroup;
  const ImpDateEditor({super.key, this.item, this.initialGroup});

  @override
  State<ImpDateEditor> createState() => _ImpDateEditorState();
}

class _ImpDateEditorState extends State<ImpDateEditor> {
  late final TextEditingController _title =
      TextEditingController(text: widget.item?.title ?? '');
  late String _group = widget.item?.group ?? widget.initialGroup ?? '';
  late DateTime _date = widget.item?.date ?? DateTime.now();
  late bool _repeat = (widget.item?.rep ?? 1) > 0;
  late final TextEditingController _n = TextEditingController(
      text: '${(widget.item != null && widget.item!.rep > 0) ? widget.item!.rep : 1}');
  late String _unit = widget.item?.unit ?? 'y';
  late final List<TextEditingController> _ld = [];
  late final List<TextEditingController> _tm = [];

  @override
  void initState() {
    super.initState();
    final it = widget.item;
    final leads = it?.leads ?? <int>[7, 0];
    for (var k = 0; k < 3; k++) {
      if (k < leads.length) {
        _ld.add(TextEditingController(text: '${leads[k]}'));
        final m = it != null ? it.timeOf(k) : (leads[k] == 0 ? 480 : 540);
        _tm.add(TextEditingController(text: '${_two(m ~/ 60)}:${_two(m % 60)}'));
      } else {
        _ld.add(TextEditingController());
        _tm.add(TextEditingController());
      }
    }
  }

  @override
  void dispose() {
    _title.dispose();
    _n.dispose();
    for (final c in [..._ld, ..._tm]) {
      c.dispose();
    }
    super.dispose();
  }

  /// "9", "9:30", "09.30" → gün başından dakika; geçersizse -1
  int _parseTime(String s) {
    final t = s.trim().replaceAll('.', ':');
    if (t.isEmpty) return -1;
    final parts = t.split(':');
    final h = int.tryParse(parts[0]);
    final m = parts.length > 1 ? int.tryParse(parts[1]) : 0;
    if (h == null || m == null || h < 0 || h > 23 || m < 0 || m > 59) return -1;
    return h * 60 + m;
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
              leading: Icon(kImpIcons[impIconIndex(g)].$2,
                  color: p.tint(kImpIcons[impIconIndex(g)].$3)),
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
      setState(() => _group = n.trim());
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
    if (_repeat) {
      final n = int.tryParse(_n.text.trim()) ?? 1;
      x.rep = n < 1 ? 1 : n;
      x.unit = _unit;
    } else {
      x.rep = 0;
    }
    final pairs = <int, int>{};
    for (var k = 0; k < 3; k++) {
      final d = int.tryParse(_ld[k].text.trim());
      if (d == null || d < 0 || d > 400) continue;
      final tm = _parseTime(_tm[k].text);
      pairs[d] = tm >= 0 ? tm : (d == 0 ? 480 : 540);
    }
    final keys = pairs.keys.toList()..sort((a, b) => b.compareTo(a));
    x.leads = keys;
    x.lt = [for (final k in keys) pairs[k]!];
    store.impSave(x);
    await syncImpDates();
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final p = palOf(context);
    final ic = kImpIcons[impIconIndex(_group)];
    const units = <(String, String)>[('d', 'gün'), ('w', 'hafta'), ('m', 'ay'), ('y', 'yıl')];
    return Scaffold(
      backgroundColor: p.bg,
      appBar: AppBar(
        backgroundColor: p.bg,
        elevation: 0,
        scrolledUnderElevation: 0,
        title: Text(widget.item == null ? tx('Yeni hatırlatıcı') : tx('Hatırlatıcıyı düzenle')),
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
            leading: toneIcon(p, ic.$3, ic.$2, size: 36),
            title: Text(_group.isEmpty ? tx('Başlık seç') : _group),
            onTap: _pickGroup,
          ),
          if (_group.isNotEmpty)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.palette_outlined),
              title: Text(tx('Simgeyi değiştir')),
              onTap: () async {
                await pickImpIcon(context, _group);
                if (mounted) setState(() {});
              },
            ),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.event_rounded),
            title: Text('${_two(_date.day)} ${monName(_date.month)} ${_date.year}'),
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
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(tx('Tekrarla')),
            value: _repeat,
            onChanged: (v) => setState(() => _repeat = v),
          ),
          if (_repeat)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Wrap(spacing: 8, runSpacing: 6, crossAxisAlignment: WrapCrossAlignment.center, children: [
                Text(tx('Her'), style: TextStyle(color: p.soft)),
                SizedBox(
                  width: 64,
                  child: TextField(
                    controller: _n,
                    keyboardType: TextInputType.number,
                    textAlign: TextAlign.center,
                    decoration: const InputDecoration(
                        isDense: true, border: OutlineInputBorder()),
                  ),
                ),
                for (final u in units)
                  ChoiceChip(
                    label: Text(tx(u.$2)),
                    selected: _unit == u.$1,
                    onSelected: (_) => setState(() => _unit = u.$1),
                  ),
              ]),
            ),
          const SizedBox(height: 10),
          Text(tx('Hatırlatma (kaç gün önce · saat)'),
              style: TextStyle(color: p.soft, fontSize: 13)),
          const SizedBox(height: 6),
          for (var k = 0; k < 3; k++)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(children: [
                SizedBox(
                    width: 104,
                    child: Text(tx('{0}. Hatırlatma', ['${k + 1}']),
                        style: TextStyle(color: p.ink))),
                SizedBox(
                  width: 56,
                  child: TextField(
                    controller: _ld[k],
                    keyboardType: TextInputType.number,
                    textAlign: TextAlign.center,
                    decoration: const InputDecoration(
                        isDense: true, hintText: '-', border: OutlineInputBorder()),
                  ),
                ),
                const SizedBox(width: 6),
                Text(tx('gün önce'), style: TextStyle(color: p.soft, fontSize: 13)),
                const SizedBox(width: 8),
                SizedBox(
                  width: 72,
                  child: TextField(
                    controller: _tm[k],
                    keyboardType: TextInputType.datetime,
                    textAlign: TextAlign.center,
                    decoration: const InputDecoration(
                        isDense: true, hintText: '09:00', border: OutlineInputBorder()),
                  ),
                ),
              ]),
            ),
          Text(tx('0 = gününde. Boş bırakırsan o hatırlatma kapalı. Saat boşsa 09:00 (gününde 08:00).'),
              style: TextStyle(color: p.soft, fontSize: 12.5)),
        ],
      ),
    );
  }
}
