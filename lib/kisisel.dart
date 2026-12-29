import 'package:flutter/material.dart';
import 'tools.dart' show ToolPin, ToolsDrawer, ToolsLeading, HomeRowButton; // DÜZELTME: HomeRowButton import'a eklendi (const hatasının sebebi: sınıf bu dosyada görünmüyordu)
import 'ambient.dart';
import 'data.dart';
import 'add_sheet.dart';
import 'home.dart' show DayRow, FreeRowTile;
import 'manage.dart';
import 'notify.dart';
import 'reminders.dart' show permissionMessage;
import 'rowedit.dart';
import 'stats.dart' show StatsHubPage; // 1.25.106: rutin istatistik
import 'strings.dart';
import 'theme.dart';
import 'todos.dart';
import 'ui.dart';

// ---------------------------------------------------------------
// Araçlar > Ajanda: Rutinler ve Yapılacaklar sayfaları.
// Ana ekrana bölüm olarak eklenip çıkarılabilir ("Ana ekrana ekle" anahtarı).
// Her ikisinde de hafta şeridi + aylık takvimle gün seçilir (1.25.73).
// ---------------------------------------------------------------

// ---------------------------------------------------------------
// GÜN ŞERİDİ + TAKVİM
//  Hafta şeridi: Pzt..Paz, ‹ › ile hafta değişir; takvim simgesiyle ay görünümü açılır.
//  Her günün altında küçük bir nokta: hepsi tamam yeşil, kısmen turuncu, hiç gri, o gün işi yoksa boş.
// ---------------------------------------------------------------
DateTime _dayOnly(DateTime d) => DateTime(d.year, d.month, d.day);

class DayStrip extends StatefulWidget {
  final DateTime selected;
  final ValueChanged<DateTime> onPick;

  /// (tamamlanan, toplam) o gün için
  final (int, int) Function(DateTime d) stat;
  const DayStrip({super.key, required this.selected, required this.onPick, required this.stat});

  @override
  State<DayStrip> createState() => _DayStripState();
}

class _DayStripState extends State<DayStrip> {
  bool _month = false;
  late DateTime _shown; // ay görünümünde gösterilen ay (ayın 1'i)

  @override
  void initState() {
    super.initState();
    _shown = DateTime(widget.selected.year, widget.selected.month, 1);
  }

  void _shift(int dir) {
    if (_month) {
      setState(() => _shown = DateTime(_shown.year, _shown.month + dir, 1));
    } else {
      final n = DateTime(widget.selected.year, widget.selected.month, widget.selected.day + 7 * dir);
      widget.onPick(_dayOnly(n));
      setState(() => _shown = DateTime(n.year, n.month, 1));
    }
  }

  void _pick(DateTime d) {
    widget.onPick(_dayOnly(d));
    setState(() {
      _shown = DateTime(d.year, d.month, 1);
      _month = false;
    });
  }

  Widget _cell(Pal p, DateTime d, {required bool showName, bool faded = false}) {
    final sel = _dayOnly(d) == _dayOnly(widget.selected);
    final now = _dayOnly(DateTime.now());
    final isToday = _dayOnly(d) == now;
    final st = widget.stat(d);
    final dot = st.$2 == 0
        ? Colors.transparent
        : (st.$1 >= st.$2
            ? const Color(0xFF2FB38A)
            : (st.$1 > 0 ? const Color(0xFFF0A23C) : p.soft.withOpacity(0.5)));
    final fg = sel ? Colors.white : (faded ? p.soft.withOpacity(0.5) : p.ink);
    return Expanded(
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () => _pick(d),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 1),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            if (showName)
              Text(wdShort(d.weekday), style: TextStyle(fontSize: 10.5, color: p.soft)),
            const SizedBox(height: 1),
            Container(
              width: 29,
              height: 29,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: sel ? p.accent : Colors.transparent,
                border: (isToday && !sel) ? Border.all(color: p.accent, width: 1.6) : null,
              ),
              child: Text('${d.day}',
                  style: TextStyle(
                      fontSize: 13,
                      fontWeight: sel || isToday ? FontWeight.w700 : FontWeight.w500,
                      color: fg)),
            ),
            const SizedBox(height: 2),
            Container(width: 5, height: 5, decoration: BoxDecoration(color: dot, shape: BoxShape.circle)),
          ]),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = palOf(context);
    final sel = _dayOnly(widget.selected);
    final today = _dayOnly(DateTime.now());
    final weekStart = DateTime(sel.year, sel.month, sel.day - (sel.weekday - 1));
    final label = _month
        ? '${monName(_shown.month)} ${_shown.year}'
        : '${dateLabel(sel)}${sel == today ? ' · ${tx('Bugün')}' : ''}';
    Widget body;
    if (!_month) {
      body = Row(children: [
        for (var i = 0; i < 7; i++) _cell(p, DateTime(weekStart.year, weekStart.month, weekStart.day + i), showName: true),
      ]);
    } else {
      final first = DateTime(_shown.year, _shown.month, 1);
      final start = DateTime(first.year, first.month, first.day - (first.weekday - 1));
      final weeks = <Widget>[
        Row(children: [
          for (var i = 1; i <= 7; i++)
            Expanded(
                child: Center(
                    child: Text(wdShort(i), style: TextStyle(fontSize: 10.5, color: p.soft)))),
        ]),
      ];
      for (var w = 0; w < 6; w++) {
        final days = [for (var i = 0; i < 7; i++) DateTime(start.year, start.month, start.day + w * 7 + i)];
        if (w >= 4 && days.first.month != _shown.month) break; // boş son hafta gösterilmez
        weeks.add(Row(children: [
          for (final d in days) _cell(p, d, showName: false, faded: d.month != _shown.month),
        ]));
      }
      body = Column(children: weeks);
    }
    return Container(
      margin: const EdgeInsets.fromLTRB(12, 4, 12, 6),
      padding: const EdgeInsets.fromLTRB(3, 2, 3, 3),
      decoration: BoxDecoration(
        color: Color.alphaBlend(p.accent.withOpacity(p.dark ? 0.10 : 0.07), p.card),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: p.accent.withOpacity(0.25)),
      ),
      child: Column(children: [
        Row(children: [
          IconButton(
            visualDensity: VisualDensity.compact,
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 34, minHeight: 30),
            iconSize: 22,
            onPressed: () => _shift(-1),
            icon: const Icon(Icons.chevron_left_rounded),
          ),
          Expanded(
            child: Center(
              child: Text(label,
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: p.ink)),
            ),
          ),
          if (sel != today)
            TextButton(
              style: TextButton.styleFrom(
                  visualDensity: VisualDensity.compact, padding: const EdgeInsets.symmetric(horizontal: 6)),
              onPressed: () => _pick(today),
              child: Text(tx('Bugün')),
            ),
          IconButton(
            visualDensity: VisualDensity.compact,
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 34, minHeight: 30),
            iconSize: 22,
            tooltip: tx('Takvim'),
            onPressed: () => setState(() {
              _month = !_month;
              _shown = DateTime(sel.year, sel.month, 1);
            }),
            icon: Icon(_month ? Icons.view_week_rounded : Icons.calendar_month_rounded),
          ),
          IconButton(
            visualDensity: VisualDensity.compact,
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 34, minHeight: 30),
            iconSize: 22,
            onPressed: () => _shift(1),
            icon: const Icon(Icons.chevron_right_rounded),
          ),
        ]),
        body,
      ]),
    );
  }
}

/// Seçili güne rutin / yapılacak eklemek için alttan açılan panel
Future<void> _openAddSheet(BuildContext context, String date) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (ctx) => Padding(
      // klavye boşluğunu AddSheet kendisi ekler (iki kez düşülmesin); klavye açıkken pencere uzar
      padding: EdgeInsets.zero,
      child: SizedBox(
        height: MediaQuery.of(ctx).size.height *
            (MediaQuery.of(ctx).viewInsets.bottom > 0 ? 1.0 : 0.78),
        child: Column(children: [
          Container(
            margin: const EdgeInsets.only(top: 8, bottom: 2),
            width: 40,
            height: 4,
            decoration: BoxDecoration(color: palOf(ctx).line, borderRadius: BorderRadius.circular(2)),
          ),
          Expanded(child: AddSheet(date: date)),
        ]),
      ),
    ),
  );
}

class RoutinesPage extends StatefulWidget {
  const RoutinesPage({super.key});

  @override
  State<RoutinesPage> createState() => _RoutinesPageState();
}

typedef _Row = (Category?, SubCat?, Entry?, FreeRow?);

class _RoutinesPageState extends State<RoutinesPage> {
  DateTime _day = _dayOnly(DateTime.now());
  String? _cat;

  Future<void> _edit(BuildContext context, Category cat, SubCat sub, Entry? entry, DateTime day) async {
    if (sub.routine) {
      final b = await showRoutineBell(context, sub);
      if (b == null) return;
      if (b.$1 == -2) {
        if (!context.mounted) return;
        await editSubCategory(context, sub);
        return;
      }
      store.setRoutineOptions(sub.id, days: sub.days, rh: b.$1, rm: b.$2);
      await Notifier.syncSub(sub);
      return;
    }
    final res = await showRowEditDialog(context, sub: sub, entry: entry);
    if (res == null) return;
    if (res.openSub) {
      if (!context.mounted) return;
      await editSubCategory(context, sub);
      return;
    }
    if (res.deleteEntry && entry != null) {
      store.deleteEntry(entry.id);
    } else if (res.value != null) {
      store.setEntry(sub.id, dKey(day), res.value!);
    }
    if (res.goalSet) {
      if (res.check != sub.check) store.setCheck(sub.id, res.check); // 1.25.99: hedef yok
      if (!res.check) store.setGoal(sub.id, res.goal);
    }
  }

  void _remove(BuildContext context, SubCat sub, String date, bool full) {
    // sola kaydırma: bu güne özel gizler; uzun kaydırma ana ekrandaki gibi kalıcı kaldırma onayı ister
    if (full) {
      confirmDialog(
        context,
        tx('Rutin kaldırılsın mı?'),
        tx('“{0}” bugünden itibaren tüm günlerden kalkar ve hatırlatması silinir. Geçmiş veriler korunur. Tekrar eklemek için Ekle ekranında Rutin olsun anahtarını aç.', [sub.name]),
        okLabel: tx('Kaldır'),
      ).then((ok) async {
        if (!ok) return;
        await Notifier.cancelSub(sub);
        store.setRoutineOff(sub.id);
        if (!context.mounted) return;
        showUndo(context, tx('{0} rutini kaldırıldı', [sub.name]), () {
          store.setRoutineOn(sub.id);
          Notifier.syncSub(sub);
        });
      });
    } else {
      store.skipDay(sub.id, date);
      Notifier.syncSub(sub);
      showUndo(context, tx('{0} bu gün için kaldırıldı', [sub.name]), () {
        store.unskipDay(sub.id, date);
        Notifier.syncSub(sub);
      });
    }
  }

  Future<void> _editFree(FreeRow f) async {
    final r = await showFreeRowDialog(context,
        title: f.title, text: f.text, date: f.date, remindMs: f.remindMs, isNew: false);
    if (r == null) return;
    if (!mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    final n = store.updateFree(f.id, r.title, r.text, date: r.date, remindMs: r.remindMs);
    if (n == null) return;
    if (n.remindMs > 0) {
      final msg = await permissionMessage();
      if (msg != null) messenger.showSnackBar(SnackBar(content: Text(msg)));
    }
    await Notifier.syncFree(n);
  }

  void _deleteFree(FreeRow f) {
    store.deleteFree(f.id);
    Notifier.cancelFree(f);
    showUndo(context, tx('Satır silindi'), () {
      store.restoreFree(f);
      Notifier.syncFree(f);
    });
  }

  (int, int) _stat(DateTime d) {
    final k = dKey(d);
    var t = 0, m = 0;
    for (final c in store.cats) {
      for (final s in c.subs) {
        if (!s.scheduledOn(d)) continue;
        t++;
        final e = store.entryFor(s.id, k);
        if (e != null && goalMet(s, e.value)) m++;
      }
    }
    return (m, t);
  }

  @override
  Widget build(BuildContext context) {
    final p = palOf(context);
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final date = dKey(_day);
        final routines = <_Row>[];
        final others = <_Row>[];
        for (final c in store.cats) {
          for (final s in c.subs) {
            final e = store.entryFor(s.id, date);
            if (s.scheduledOn(_day)) {
              routines.add((c, s, e, null));
            } else if (e != null) {
              others.add((c, s, e, null)); // rutin günü olmayan ama verisi olan kayıt
            }
          }
        }
        for (final f in store.freeRows) {
          if (f.date == date) others.add((null, null, null, f));
        }
        bool isMet(_Row r) => r.$3 != null && r.$2 != null && goalMet(r.$2!, r.$3!.value);
        String idOf(_Row r) => r.$4?.id ?? r.$2!.id;
        // Ana ekrandakiyle aynı sıra: kullanıcının ≡ sırası; hedefi tamamlananlar en alta iner
        for (final l in [routines, others]) {
          var nat = 0;
          final order = <String, int>{for (final r in l) idOf(r): nat++};
          l.sort((a, b) {
            final ma = isMet(a), mb = isMet(b);
            if (ma != mb) return ma ? 1 : -1;
            final c = store.rankOf(idOf(a)).compareTo(store.rankOf(idOf(b)));
            return c != 0 ? c : order[idOf(a)]!.compareTo(order[idOf(b)]!);
          });
        }
        // Kategori süzgeci: o gün satırı olan kategoriler
        final catsToday = <Category>[
          for (final c in store.cats)
            if ([...routines, ...others].any((r) => r.$1?.id == c.id)) c
        ];
        final filterId = (_cat != null && catsToday.any((c) => c.id == _cat)) ? _cat : null;
        final met = routines.where(isMet).length;
        final total = routines.length;
        if (filterId != null) {
          routines.removeWhere((r) => r.$1?.id != filterId);
          others.removeWhere((r) => r.$1?.id != filterId);
        }

        Widget rowOf(_Row r, int i) {
          if (r.$4 != null) {
            return FreeRowTile(
              key: ValueKey('fr_${r.$4!.id}'),
              index: i,
              row: r.$4!,
              onEdit: () => _editFree(r.$4!),
              onDelete: () => _deleteFree(r.$4!),
            );
          }
          return DayRow(
            key: ValueKey('${r.$2!.id}|$date'),
            index: i,
            cat: r.$1!,
            sub: r.$2!,
            entry: r.$3,
            date: date,
            onEdit: () => _edit(context, r.$1!, r.$2!, r.$3, _day),
            onRemove: (full) => _remove(context, r.$2!, date, full),
            onBell: () {},
          );
        }

        Widget section(List<_Row> list) => ReorderableListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              padding: EdgeInsets.zero,
              buildDefaultDragHandles: false,
              itemCount: list.length,
              onReorder: (oldI, newI) {
                if (newI > oldI) newI -= 1;
                final ids = list.map(idOf).toList();
                final id = ids.removeAt(oldI);
                ids.insert(newI, id);
                store.setHomeOrder(ids);
              },
              itemBuilder: (_, i) => rowOf(list[i], i),
            );

        return AmbScaffold(
          kind: 'settings',
          backgroundColor: ambBg(p),
          endDrawer: const ToolsDrawer(replace: true),
          appBar: AppBar(
            backgroundColor: ambBg(p),
            elevation: 0,
            scrolledUnderElevation: 0,
            leadingWidth: 152,
            // 1.25.106: sol üstte geri + araçlar + istatistik simgesi (rutin istatistik sayfası)
            leading: Row(mainAxisSize: MainAxisSize.min, children: [
              const ToolsLeading(),
              IconButton(
                tooltip: tx('Rutin istatistik'),
                icon: const Icon(Icons.insights_rounded),
                onPressed: () => Navigator.of(context)
                    .push(MaterialPageRoute<void>(builder: (_) => const StatsHubPage())),
              ),
            ]),
            title: Text('${tx('Rutinler')} $met/$total'),
            actions: [
              const ToolPin(),
              const HomeRowButton(id: 'routine'),
              IconButton(
                tooltip: tx('Rutinleri düzenle'),
                icon: const Icon(Icons.tune_rounded),
                onPressed: () => Navigator.of(context)
                    .push(MaterialPageRoute<void>(builder: (_) => const ManagePage())),
              ),
            ],
          ),
          floatingActionButton: FloatingActionButton(
            tooltip: tx('Rutin ekle'),
            onPressed: () => _openAddSheet(context, date),
            child: const Icon(Icons.add_rounded),
          ),
          body: ListView(
            padding: const EdgeInsets.only(bottom: 90),
            children: [
              DayStrip(selected: _day, onPick: (d) => setState(() => _day = d), stat: _stat),
              if (catsToday.length > 1)
                SizedBox(
                  height: 44,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 6),
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          label: Text(tx('Tümü')),
                          selected: filterId == null,
                          onSelected: (_) => setState(() => _cat = null),
                        ),
                      ),
                      for (final c in catsToday)
                        Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: ChoiceChip(
                            label: Text(c.name),
                            selected: filterId == c.id,
                            onSelected: (_) => setState(() => _cat = c.id),
                          ),
                        ),
                    ],
                  ),
                ),
              if (routines.isEmpty)
                Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(tx('Bu gün için rutin yok'), style: TextStyle(color: p.soft)),
                ),
              section(routines),
              if (others.isNotEmpty) ...[
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 4),
                  child: Text(tx('Diğer kayıtlar'),
                      style: TextStyle(fontWeight: FontWeight.w700, color: p.soft)),
                ),
                section(others),
              ],
            ],
          ),
        );
      },
    );
  }
}

class TodosPage extends StatefulWidget {
  const TodosPage({super.key});

  @override
  State<TodosPage> createState() => _TodosPageState();
}

class _TodosPageState extends State<TodosPage> {
  DateTime _day = _dayOnly(DateTime.now());

  @override
  Widget build(BuildContext context) {
    final p = palOf(context);
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final date = dKey(_day);
        final open = store.todosFor(date).where((t) => !t.done).length;
        return AmbScaffold(
          kind: 'settings',
          backgroundColor: ambBg(p),
          endDrawer: const ToolsDrawer(replace: true),
          appBar: AppBar(
            backgroundColor: ambBg(p),
            elevation: 0,
            scrolledUnderElevation: 0,
            leadingWidth: 104,
            leading: const ToolsLeading(),
            title: Text('${tx('Yapılacaklar')}${open > 0 ? ' $open' : ''}'),
            actions: const [ToolPin(), HomeRowButton(id: 'todo')],
          ),
          floatingActionButton: FloatingActionButton(
            onPressed: () => showAddTodo(context, date),
            child: const Icon(Icons.add_rounded),
          ),
          body: ListView(
            padding: const EdgeInsets.only(bottom: 90),
            children: [
              DayStrip(
                selected: _day,
                onPick: (d) => setState(() => _day = d),
                stat: (d) {
                  final l = store.todosFor(dKey(d));
                  return (l.where((t) => t.done).length, l.length);
                },
              ),
              TodosBody(key: ValueKey('tb_$date'), date: date),
            ],
          ),
        );
      },
    );
  }
}
