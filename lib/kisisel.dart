import 'package:flutter/material.dart';
import 'tools.dart' show ToolsButton, ToolsDrawer;
import 'ambient.dart';
import 'data.dart';
import 'home.dart' show DayRow;
import 'manage.dart';
import 'notify.dart';
import 'rowedit.dart';
import 'strings.dart';
import 'todos.dart';
import 'ui.dart';

// ---------------------------------------------------------------
// Araçlar > Kişisel: Rutinler ve Yapılacaklar sayfaları.
// Ana ekrana bölüm olarak eklenip çıkarılabilir ("Ana ekrana ekle" anahtarı).
// ---------------------------------------------------------------

class RoutinesPage extends StatelessWidget {
  const RoutinesPage({super.key});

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
    if (res.goalSet) store.setGoal(sub.id, res.goal);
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

  @override
  Widget build(BuildContext context) {
    final p = palOf(context);
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final now = DateTime.now();
        final date = dKey(now);
        final rows = <(Category, SubCat, Entry?)>[];
        for (final c in store.cats) {
          for (final s in c.subs) {
            if (!s.scheduledOn(now) || !s.routine) continue;
            rows.add((c, s, store.entryFor(s.id, date)));
          }
        }
        // Ana ekrandaki Rutinler ile aynı sıra: kullanıcının ≡ sırası; hedefi tamamlananlar en alta iner
        bool isMet((Category, SubCat, Entry?) r) => r.$3 != null && goalMet(r.$2, r.$3!.value);
        var nat = 0;
        final order = <String, int>{for (final r in rows) r.$2.id: nat++};
        rows.sort((a, b) {
          final ma = isMet(a), mb = isMet(b);
          if (ma != mb) return ma ? 1 : -1;
          final c = store.rankOf(a.$2.id).compareTo(store.rankOf(b.$2.id));
          return c != 0 ? c : order[a.$2.id]!.compareTo(order[b.$2.id]!);
        });
        final met = rows.where(isMet).length;
        return AmbScaffold(
          kind: 'settings',
          backgroundColor: ambBg(p),
          endDrawer: const ToolsDrawer(replace: true),
          appBar: AppBar(
            backgroundColor: ambBg(p),
            elevation: 0,
            scrolledUnderElevation: 0,
            title: Text('${tx('Rutinler')} $met/${rows.length}'),
            actions: const [ToolsButton()],
          ),
          body: ListView(
            padding: const EdgeInsets.only(bottom: 40),
            children: [
              SwitchListTile(
                dense: true,
                secondary: const Icon(Icons.home_rounded),
                title: Text(tx('Ana ekrana ekle')),
                value: store.homeOn('routine'),
                onChanged: (v) => store.setHomeOn('routine', v),
              ),
              ListTile(
                leading: const Icon(Icons.tune_rounded),
                title: Text(tx('Rutinleri düzenle')),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => Navigator.of(context)
                    .push(MaterialPageRoute<void>(builder: (_) => const ManagePage())),
              ),
              const Divider(),
              if (rows.isEmpty)
                Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(tx('Bugün için rutin yok'), style: TextStyle(color: p.soft)),
                ),
              // ≡ tutamacıyla sürüklenir; sıra ana ekranla ortak (store.setHomeOrder)
              ReorderableListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                padding: EdgeInsets.zero,
                buildDefaultDragHandles: false,
                itemCount: rows.length,
                onReorder: (oldI, newI) {
                  if (newI > oldI) newI -= 1;
                  final ids = rows.map((r) => r.$2.id).toList();
                  final id = ids.removeAt(oldI);
                  ids.insert(newI, id);
                  store.setHomeOrder(ids);
                },
                itemBuilder: (_, i) => DayRow(
                  key: ValueKey('${rows[i].$2.id}|$date'),
                  index: i,
                  cat: rows[i].$1,
                  sub: rows[i].$2,
                  entry: rows[i].$3,
                  date: date,
                  onEdit: () => _edit(context, rows[i].$1, rows[i].$2, rows[i].$3, now),
                  onRemove: (full) => _remove(context, rows[i].$2, date, full),
                  onBell: () {},
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class TodosPage extends StatelessWidget {
  const TodosPage({super.key});

  @override
  Widget build(BuildContext context) {
    final p = palOf(context);
    final date = dKey(DateTime.now());
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) => AmbScaffold(
        kind: 'settings',
        backgroundColor: ambBg(p),
        appBar: AppBar(
          backgroundColor: ambBg(p),
          elevation: 0,
          scrolledUnderElevation: 0,
          title: Text(tx('Yapılacaklar')),
        ),
        floatingActionButton: FloatingActionButton(
          onPressed: () => showAddTodo(context, date),
          child: const Icon(Icons.add_rounded),
        ),
        body: ListView(
          padding: const EdgeInsets.only(bottom: 90),
          children: [
            SwitchListTile(
              dense: true,
              secondary: const Icon(Icons.home_rounded),
              title: Text(tx('Ana ekrana ekle')),
              value: store.homeOn('todo'),
              onChanged: (v) => store.setHomeOn('todo', v),
            ),
            TodosBody(date: date),
          ],
        ),
      ),
    );
  }
}
