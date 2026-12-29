import 'dart:io';
import 'package:file_picker/file_picker.dart';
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
// 1.25.106: Günlük artık iki ayrı sayfa gibi çalışır:
//  - stats=false (Ajanda > Günlük): SADECE günlük yazma. Seçili güne metin, ses ve fotoğraf eklenir.
//    Üstteki istatistik simgesi günlük istatistiğini açar.
//  - stats=true (Sol menü > İstatistik > Günlük): verileri görme. Özet sayılar, takvim işaretleri,
//    o gün girilen veriler (kayıtlar, yapılacaklar) ve günlük yazısı (salt okunur).
class DiaryCalendarPage extends StatefulWidget {
  final bool stats;
  const DiaryCalendarPage({super.key, this.stats = false});

  @override
  State<DiaryCalendarPage> createState() => _DiaryCalendarPageState();
}

class _DiaryCalendarPageState extends State<DiaryCalendarPage> {
  late DateTime _month =
      DateTime(DateTime.now().year, DateTime.now().month, 1); // gösterilen ay
  DateTime _sel = dayOnly(DateTime.now()); // seçili gün
  String _dir = ''; // 1.25.106: fotoğrafların klasörü

  @override
  void initState() {
    super.initState();
    () async {
      try {
        final d = await store.voiceDir();
        if (mounted) setState(() => _dir = d.path);
      } catch (_) {}
    }();
  }

  /// 1.25.106: seçili güne ses kaydı ekle (kayıt penceresi hazır açılır; mikrofona dokununca başlar)
  Future<void> _addVoice() async {
    final f = await recordVoice(context);
    if (f != null) store.addVoice(dKey(_sel), f);
  }

  /// 1.25.106: seçili güne fotoğraf ekle (galeriden; birden çok seçilebilir)
  Future<void> _addPhoto() async {
    try {
      final r = await FilePicker.platform.pickFiles(type: FileType.image, allowMultiple: true, withData: true);
      if (r == null) return;
      for (final f in r.files) {
        final b = f.bytes;
        if (b == null) continue;
        final n = await store.memoSaveImage(b, f.extension ?? 'jpg');
        if (n != null) store.addPhoto(dKey(_sel), n);
      }
    } catch (_) {}
  }

  void _viewPhoto(String key, String name, {required bool canDelete}) {
    showDialog<void>(
      context: context,
      builder: (dc) => Dialog(
        insetPadding: const EdgeInsets.all(12),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Flexible(
            child: InteractiveViewer(
              child: Image.file(File('$_dir/$name'),
                  fit: BoxFit.contain, errorBuilder: (_, __, ___) => const SizedBox(height: 120)),
            ),
          ),
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            if (canDelete)
              TextButton.icon(
                onPressed: () async {
                  final ok = await confirmDialog(dc, tx('Fotoğraf silinsin mi?'), tx('Fotoğraf kalıcı olarak silinir.'));
                  if (ok) {
                    store.removePhoto(key, name);
                    if (dc.mounted) Navigator.pop(dc);
                  }
                },
                icon: const Icon(Icons.delete_outline_rounded),
                label: Text(tx('Sil')),
              )
            else
              const SizedBox(),
            TextButton(onPressed: () => Navigator.pop(dc), child: Text(tx('Kapat'))),
          ]),
        ]),
      ),
    );
  }

  /// 1.25.106: fotoğraf şeridi (küçük resimler; dokununca büyür)
  Widget _photoStrip(String key, {required bool canDelete}) {
    final ps = store.photosOf(key);
    if (ps.isEmpty || _dir.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Wrap(spacing: 8, runSpacing: 8, children: [
        for (final n in ps)
          GestureDetector(
            onTap: () => _viewPhoto(key, n, canDelete: canDelete),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: Image.file(File('$_dir/$n'),
                  width: 92,
                  height: 92,
                  fit: BoxFit.cover,
                  cacheWidth: 300,
                  errorBuilder: (_, __, ___) => const SizedBox(width: 92, height: 92)),
            ),
          ),
      ]),
    );
  }

  /// 1.25.106: günlük istatistik özeti (yalnızca istatistik sayfasında)
  Widget _summary(Pal p) {
    final noteDays = store.notes.entries.where((e) => e.value.trim().isNotEmpty).length;
    final voices = store.voices.values.fold<int>(0, (a, v) => a + v.length);
    final photos = store.photos.values.fold<int>(0, (a, v) => a + v.length);
    final mk = '${_month.year}-${_month.month.toString().padLeft(2, '0')}';
    final monthDays = store.notes.entries
        .where((e) => e.key.startsWith(mk) && e.value.trim().isNotEmpty)
        .length;
    Widget cell(IconData ic, String v, String l) => Expanded(
          child: Column(children: [
            Icon(ic, size: 22, color: p.accent),
            const SizedBox(height: 4),
            Text(v, style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: p.ink)),
            Text(l, textAlign: TextAlign.center, style: TextStyle(fontSize: 11.5, color: p.soft)),
          ]),
        );
    return Container(
      margin: const EdgeInsets.only(top: 8, bottom: 8),
      padding: const EdgeInsets.fromLTRB(8, 14, 8, 12),
      decoration: BoxDecoration(color: p.card, borderRadius: BorderRadius.circular(16), border: Border.all(color: p.line)),
      child: Row(children: [
        cell(Icons.edit_calendar_rounded, '$noteDays', tx('yazılan gün')),
        cell(Icons.event_note_rounded, '$monthDays', tx('bu ay')),
        cell(Icons.mic_rounded, '$voices', tx('ses kaydı')),
        cell(Icons.photo_library_outlined, '$photos', tx('fotoğraf')),
      ]),
    );
  }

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
                      store.photosOf(k).isNotEmpty ||
                      (widget.stats && store.entries.any((e) => e.date == k)), // 1.25.100: istatistikte verisi olan günler de işaretli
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
          endDrawer: widget.stats ? null : const ToolsDrawer(replace: true),
          appBar: AppBar(
            backgroundColor: ambBg(p),
            elevation: 0,
            scrolledUnderElevation: 0,
            title: Text(widget.stats ? tx('Günlük istatistik') : tx('Günlük')),
            // 1.25.86: "Ana ekrana ekle" artık Rutinler'deki gibi üst çubukta ev düğmesi
            // 1.25.106: yazma sayfasında istatistik simgesi; istatistik sayfasında üst düğme yok
            actions: widget.stats
                ? const []
                : [
                    IconButton(
                      tooltip: tx('Günlük istatistik'),
                      icon: const Icon(Icons.insights_rounded),
                      onPressed: () => Navigator.of(context)
                          .push(MaterialPageRoute<void>(builder: (_) => const DiaryCalendarPage(stats: true))),
                    ),
                    const HomeRowButton(id: 'note'),
                    const ToolsButton(),
                  ],
          ),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 24),
            children: [
              if (widget.stats) _summary(p),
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
              // 1.25.106: yalnızca istatistik sayfasında; yazma sayfası sadece günlüktür
              if (widget.stats) _dayData(p, selKey),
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
                    if (note.isEmpty && store.voicesOf(selKey).isEmpty && store.photosOf(selKey).isEmpty)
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
                    // 1.25.106: günün fotoğrafları (yazma sayfasında silinebilir)
                    _photoStrip(selKey, canDelete: !widget.stats),
                    const SizedBox(height: 14),
                    // 1.25.106: yazma sayfasında metin / ses / fotoğraf ekleme düğmeleri
                    if (!widget.stats)
                      Wrap(spacing: 8, runSpacing: 8, alignment: WrapAlignment.end, children: [
                        OutlinedButton.icon(
                          onPressed: _addPhoto,
                          icon: const Icon(Icons.add_photo_alternate_outlined),
                          label: Text(tx('Fotoğraf')),
                        ),
                        OutlinedButton.icon(
                          onPressed: _addVoice,
                          icon: const Icon(Icons.mic_rounded),
                          label: Text(tx('Ses')),
                        ),
                        FilledButton.icon(
                          onPressed: _edit,
                          icon: Icon(note.isEmpty ? Icons.add_rounded : Icons.edit_rounded),
                          label: Text(note.isEmpty ? tx('Not yaz') : tx('Düzenle')),
                        ),
                      ])
                    else
                      Align(
                        alignment: Alignment.centerRight,
                        child: TextButton.icon(
                          onPressed: () => Navigator.of(context).push(
                              MaterialPageRoute<void>(builder: (_) => const DiaryCalendarPage())),
                          icon: const Icon(Icons.edit_note_rounded),
                          label: Text(tx('Günlüğe git')),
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
