import 'package:flutter/material.dart';
import 'tools.dart' show HomeRowButton, ToolsButton, ToolsDrawer;
import 'ambient.dart';
import 'data.dart';
import 'holidays.dart';
import 'notes.dart';
import 'strings.dart';
import 'theme.dart';
import 'ui.dart';
import 'voice.dart';

// ---------------------------------------------------------------
// GÜNLÜK TAKVİMİ (soldaki menüden): notu olan günler işaretlidir.
// Bir tarihe dokununca takvimin altında o günün notu görünür;
// "Düzenle" / "Not yaz" ile not yazılır ya da değiştirilir.
// ---------------------------------------------------------------
class DiaryCalendarPage extends StatefulWidget {
  const DiaryCalendarPage({super.key});

  @override
  State<DiaryCalendarPage> createState() => _DiaryCalendarPageState();
}

class _DiaryCalendarPageState extends State<DiaryCalendarPage> {
  late DateTime _month =
      DateTime(DateTime.now().year, DateTime.now().month, 1); // gösterilen ay
  DateTime _sel = dayOnly(DateTime.now()); // seçili gün

  void _moveMonth(int n) =>
      setState(() => _month = DateTime(_month.year, _month.month + n, 1));

  Future<void> _edit() async {
    await Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => NoteEditPage(
        date: dKey(_sel),
        title: '${dateLabel(_sel)} ${_sel.year}',
      ),
    ));
    if (mounted) setState(() {}); // dönünce işaretler güncellensin
  }

  /// 1.25.100: Seçili günün girilen verileri: alt kategori toplamları, yapılacaklar, serbest satırlar
  Widget _dayData(Pal p, String key) {
    final lines = <Widget>[];
    Widget head(String t) => Padding(
          padding: const EdgeInsets.only(top: 10, bottom: 4),
          child: Text(t,
              style: TextStyle(
                  fontSize: 12.5, fontWeight: FontWeight.w700, color: p.soft)),
        );
    Widget row(IconData ic, String l, String r, {Color? c}) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 3),
          child: Row(children: [
            Icon(ic, size: 18, color: c ?? p.soft),
            const SizedBox(width: 10),
            Expanded(child: Text(l, style: TextStyle(color: p.ink))),
            if (r.isNotEmpty)
              Text(r,
                  style: TextStyle(
                      color: p.ink, fontWeight: FontWeight.w700)),
          ]),
        );
    // kayıtlar: alt kategori başına gün toplamı
    final recs = <Widget>[];
    for (final c in store.cats) {
      for (final s in c.subs) {
        final es = store.entries.where((e) => e.date == key && e.sub == s.id).toList();
        if (es.isEmpty) continue;
        if (s.check) {
          recs.add(row(Icons.check_circle_rounded, s.name, '',
              c: const Color(0xFF2E9E5B)));
          continue;
        }
        final v = s.summable
            ? es.fold<double>(0, (a, e) => a + e.value)
            : es.last.value; // toplanmayanlarda (ör. kilo) o günün son değeri
        recs.add(row(Icons.edit_note_rounded, s.name,
            '${fmt(v)}${s.unit.isEmpty ? '' : ' ${s.unit}'}'));
      }
    }
    if (recs.isNotEmpty) {
      lines.add(head(tx('Kayıtlar')));
      lines.addAll(recs);
    }
    final todos = store.todosFor(key);
    if (todos.isNotEmpty) {
      lines.add(head(tx('Yapılacaklar')));
      for (final t in todos) {
        lines.add(row(
            t.done ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded,
            t.text,
            '',
            c: t.done ? const Color(0xFF2E9E5B) : null));
      }
    }
    final frees = store.freeRows.where((f) => f.date == key).toList();
    if (frees.isNotEmpty) {
      lines.add(head(tx('Diğer kayıtlar')));
      for (final f in frees) {
        lines.add(row(Icons.notes_rounded,
            f.title.isEmpty ? f.text : f.title, f.title.isEmpty ? '' : f.text));
      }
    }
    if (lines.isEmpty) return const SizedBox.shrink();
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
      decoration: BoxDecoration(
        color: p.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: p.line),
      ),
      child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(tx('O gün girilen veriler'),
                style: TextStyle(
                    fontSize: 16, fontWeight: FontWeight.w700, color: p.ink)),
            ...lines,
          ]),
    );
  }

  // Takvimdeki tek gün hücresi
  Widget _cell(Pal p, DateTime d, bool hasNote, bool isSel, bool isToday) {
    return InkWell(
      customBorder: const CircleBorder(),
      onTap: () => setState(() => _sel = d),
      child: Center(
        child: Container(
          width: 38,
          height: 38,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: isSel ? p.accent : null,
            border: (isToday && !isSel)
                ? Border.all(color: p.accent, width: 1.5)
                : null,
          ),
          child: Stack(
            alignment: Alignment.center,
            children: [
              Text(
                '${d.day}',
                style: TextStyle(
                  color: isSel ? p.onAccent : p.ink,
                  fontWeight: hasNote ? FontWeight.w700 : FontWeight.w400,
                ),
              ),
              // Önemli gün: sağ üstte küçük renkli nokta
              if (holidaysOn(d).isNotEmpty)
                Positioned(
                  top: 3,
                  right: 5,
                  child: Container(
                    width: 6,
                    height: 6,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: holidaysOn(d).any((h) => h.religious)
                          ? const Color(0xFF2E9E8F)
                          : const Color(0xFFD64545),
                    ),
                  ),
                ),
              // Notu olan günün altında küçük nokta
              if (hasNote)
                Positioned(
                  bottom: 4,
                  child: Container(
                    width: 5,
                    height: 5,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: isSel ? p.onAccent : p.accent,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final p = palOf(context);
        final today = dKey(DateTime.now());
        final selKey = dKey(_sel);
        final note = store.noteOf(selKey);

        // Ayın günleri: pazartesi başlangıçlı 7 sütunlu ızgara
        final daysInMonth = DateTime(_month.year, _month.month + 1, 0).day;
        final lead = _month.weekday - 1; // ilk günden önceki boş hücreler
        final cells = <Widget>[
          for (var i = 0; i < lead; i++) const SizedBox(),
          for (var d = 1; d <= daysInMonth; d++)
            () {
              final date = DateTime(_month.year, _month.month, d);
              final k = dKey(date);
              return _cell(
                  p,
                  date,
                  store.noteOf(k).isNotEmpty ||
                      store.voicesOf(k).isNotEmpty ||
                      store.entries.any((e) => e.date == k), // 1.25.100: verisi olan günler de işaretli
                  k == selKey,
                  k == today);
            }(),
        ];
        while (cells.length % 7 != 0) {
          cells.add(const SizedBox());
        }
        final rows = <Widget>[
          for (var r = 0; r < cells.length ~/ 7; r++)
            Row(
              children: [
                for (var c = 0; c < 7; c++)
                  Expanded(child: SizedBox(height: 46, child: cells[r * 7 + c])),
              ],
            ),
        ];

        return AmbScaffold(kind: 'diary', 
          endDrawer: const ToolsDrawer(replace: true),
          appBar: AppBar(
            backgroundColor: ambBg(p),
            elevation: 0,
            scrolledUnderElevation: 0,
            title: Text(tx('Günlük')),
            // 1.25.86: "Ana ekrana ekle" artık Rutinler'deki gibi üst çubukta ev düğmesi
            actions: const [HomeRowButton(id: 'note'), ToolsButton()],
          ),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 24),
            children: [
              // Ay başlığı ve önceki / sonraki ay
              Row(
                children: [
                  IconButton(
                    onPressed: () => _moveMonth(-1),
                    icon: const Icon(Icons.chevron_left_rounded),
                  ),
                  Expanded(
                    child: Center(
                      child: Text(
                        '${monName(_month.month)} ${_month.year}',
                        style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                            color: p.ink),
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () => _moveMonth(1),
                    icon: const Icon(Icons.chevron_right_rounded),
                  ),
                ],
              ),
              // Gün adları
              Row(
                children: [
                  for (var d = 1; d <= 7; d++)
                    Expanded(
                      child: Center(
                        child: Text(wdShort(d),
                            style: TextStyle(fontSize: 12, color: p.soft)),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 6),
              ...rows,
              for (final h in holidaysOn(_sel))
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Row(children: [
                    Icon(h.religious ? Icons.mosque_rounded : Icons.flag_rounded,
                        size: 18,
                        color: h.religious
                            ? const Color(0xFF2E9E8F)
                            : const Color(0xFFD64545)),
                    const SizedBox(width: 8),
                    Expanded(
                        child: Text(tx(h.name),
                            style: TextStyle(
                                color: p.ink, fontWeight: FontWeight.w600))),
                  ]),
                ),
              const SizedBox(height: 16),
              // 1.25.100: seçili günde girilen veriler (kayıtlar, yapılacaklar, serbest satırlar)
              _dayData(p, selKey),
              // Seçili günün notu
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: p.card,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: p.line),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('${dateLabel(_sel)} ${_sel.year}',
                        style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: p.ink)),
                    const SizedBox(height: 10),
                    if (note.isEmpty && store.voicesOf(selKey).isEmpty)
                      Text(tx('Bu gün için not yok'),
                          style: TextStyle(color: p.soft))
                    else if (note.isNotEmpty)
                      SelectableText(note,
                          style: TextStyle(color: p.ink, height: 1.4)),
                    if (store.voicesOf(selKey).isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 10),
                        child: Column(
                          children: [
                            for (final v in store.voicesOf(selKey))
                              VoiceTile(name: v),
                          ],
                        ),
                      ),
                    const SizedBox(height: 14),
                    Align(
                      alignment: Alignment.centerRight,
                      child: FilledButton.icon(
                        onPressed: _edit,
                        icon: Icon(note.isEmpty
                            ? Icons.add_rounded
                            : Icons.edit_rounded),
                        label: Text(note.isEmpty && store.voicesOf(selKey).isEmpty
                            ? tx('Not yaz')
                            : tx('Düzenle')),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
