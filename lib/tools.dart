import 'buzz.dart';
import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' show FontFeature;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'ambient.dart';
import 'data.dart';
import 'diary.dart' show DiaryCalendarPage;
import 'holidays.dart';
import 'kisisel.dart';
import 'memo.dart';
import 'notify.dart';
import 'prayer.dart';
import 'qibla.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:file_picker/file_picker.dart';
import 'package:just_audio/just_audio.dart' show LoopMode;
import 'media.dart';
import 'online.dart';
import 'podcast.dart';
import 'reminders.dart' show dtLabel, permissionMessage;
import 'theme.dart' show Pal;
import 'namazpage.dart' show NamazHub;
import 'strings.dart';
import 'study.dart' show StudyPlanPage;
import 'timing.dart';
import 'wallet.dart';
import 'ui.dart';
import 'wxdetail.dart';

// ---------------------------------------------------------------
// ARAÇLAR (ana ekranın sağ üstündeki simgeden açılan sağ menü)
//  Kronometre, Sayaç (geri sayım), Pomodoro, Nefes, Zikirmatik,
//  Su sayacı, Uyku. Sonuçlar bir rutine (örn. Meditasyon, Su, Uyku)
//  bugünün değeri olarak EKLENİR; rutin yoksa "Diğer kayıtlar"a
//  serbest satır olarak yazılır. Her kayıtta "Geri al" çıkar.
// ---------------------------------------------------------------

class _ToolInfo {
  final String id;
  final IconData icon;
  final String name;
  final Color tone;
  final Widget Function() page;
  final String group; // grup kimliği: health | time | weather
  const _ToolInfo(this.id, this.icon, this.name, this.tone, this.page,
      {required this.group});
}

String _groupTitle(String g) {
  switch (g) {
    case 'health':
      return tx('Sağlık ve denge');
    case 'time':
      return tx('Zaman ve sayaçlar');
    case 'para':
      return tx('Para');
    case 'din':
      return tx('Dini');
    case 'kisisel':
      return tx('Ajanda');
    default:
      return tx('Konum');
  }
}

const _defaultGroupOrder = ['kisisel', 'health', 'time', 'weather', 'para', 'din'];

IconData _groupIcon(String g) {
  switch (g) {
    case 'health':
      return Icons.spa_rounded;
    case 'time':
      return Icons.timer_rounded;
    case 'para':
      return Icons.account_balance_wallet_rounded;
    case 'din':
      return Icons.mosque_rounded;
    case 'kisisel':
      return Icons.person_outline_rounded;
    default:
      return Icons.location_on_outlined;
  }
}

// Açık gruplar; çekmece kapanıp açılınca da hatırlanır
final Set<String> _openGroups = {}; // varsayılan: tüm başlıklar kapalı

/// Hazır sıra (varsayılan); kullanıcının sıralaması bunun üstüne uygulanır
List<_ToolInfo> _allTools() => [
      _ToolInfo('meditate', Icons.self_improvement_rounded, tx('Meditasyon ve nefes'),
          const Color(0xFF8E6CEF), () => const MeditatePage(),
          group: 'health'),
      _ToolInfo('water', Icons.water_drop_outlined, tx('Su sayacı'),
          const Color(0xFF3BA3E8), () => const WaterPage(),
          group: 'health'),
      _ToolInfo('timer', Icons.hourglass_bottom_rounded, tx('Sayaç'),
          const Color(0xFFE9A23B), () => const TimerPage(),
          group: 'time'),
      _ToolInfo('pomodoro', Icons.local_fire_department_outlined,
          tx('Pomodoro'), const Color(0xFFE8674A), () => const PomodoroPage(),
          group: 'time'),
      _ToolInfo('stopwatch', Icons.timer_outlined, tx('Kronometre'),
          const Color(0xFF4F8EF7), () => const StopwatchPage(),
          group: 'time'),
      _ToolInfo('zikir', Icons.touch_app_outlined, tx('Zikirmatik'),
          const Color(0xFF2FB38A), () => const ZikirPage(),
          group: 'din'),
      _ToolInfo('namaz', Icons.access_time_rounded, tx('Vakitler ve uyarılar'),
          const Color(0xFF2E9E8F), () => const NamazPage(),
          group: 'din'),
      _ToolInfo('kaza', Icons.event_repeat_rounded, tx('Kaza namazı'),
          const Color(0xFF5C7CFA), () => const KazaPage(),
          group: 'din'),
      _ToolInfo('zamanlama', Icons.alarm_rounded, tx('Zamanlama'),
          const Color(0xFF7E57C2), () => const ZamanlamaPage(),
          group: 'time'),
      _ToolInfo('wx', Icons.wb_sunny_outlined, tx('Hava durumu'),
          const Color(0xFF3E9FD6), () => const WxDetailPage(),
          group: 'weather'),
      _ToolInfo('qibla', Icons.explore_rounded, tx('Kıble'),
          const Color(0xFF1F8A70), () => const QiblaPage(),
          group: 'weather'),
      _ToolInfo('wallet', Icons.account_balance_wallet_rounded, tx('Cüzdan'),
          const Color(0xFF2E9E6B), () => const WalletPage(),
          group: 'kisisel'),
      _ToolInfo('routinetool', Icons.checklist_rounded, tx('Rutinler'),
          const Color(0xFF4F8EF7), () => const RoutinesPage(),
          group: 'kisisel'),
      _ToolInfo('todotool', Icons.task_alt_rounded, tx('Yapılacaklar'),
          const Color(0xFF2FB38A), () => const TodosPage(),
          group: 'kisisel'),
      _ToolInfo('memo', Icons.sticky_note_2_outlined, tx('Notlar'),
          const Color(0xFFE0B341), () => const MemoPage(),
          group: 'kisisel'),
      _ToolInfo('studyplan', Icons.calendar_view_week_rounded, tx('Ders programı'),
          const Color(0xFF4F8EF7), () => const StudyPlanPage(),
          group: 'kisisel'),
      _ToolInfo('diarytool', Icons.menu_book_rounded, tx('Günlük'),
          const Color(0xFF9A6BF0), () => const DiaryCalendarPage(),
          group: 'kisisel'),
    ];

/// Bir aracın sayfası (rutine bağlamak için); araç yoksa null
Widget? toolPageOf(String id) {
  if (id == 'breath') id = 'meditate'; // 1.25.85: Nefes aracı Meditasyon ile birleşti
  for (final t in _allTools()) {
    if (t.id == id) return ToolScope(id: t.id, child: t.page());
  }
  return null;
}

/// Ana ekran kısayolları: kullanıcının raptiyelediği araçlar (kimlik, ad, simge, renk)
List<(String, String, IconData, Color)> homeShortcutList() {
  final all = {for (final t in _allTools()) t.id: t};
  return [
    for (final id in store.homeShortcuts)
      if (all[id] != null &&
          !store.hiddenTools.contains(id) &&
          !(id == 'wallet' && store.appHidden('wallet')))
        (id, all[id]!.name, all[id]!.icon, all[id]!.tone)
  ];
}

/// Açılan araç sayfasının kimliğini aşağıya taşır (raptiye düğmesi buradan okur)
class ToolScope extends InheritedWidget {
  final String id;
  const ToolScope({super.key, required this.id, required super.child});
  static String? idOf(BuildContext c) =>
      c.dependOnInheritedWidgetOfExactType<ToolScope>()?.id;
  @override
  bool updateShouldNotify(ToolScope o) => o.id != id;
}

/// Araç sayfasının üst çubuğundaki raptiye: ana ekrana kısayol ekler / kaldırır
class ToolPin extends StatelessWidget {
  const ToolPin({super.key});
  @override
  Widget build(BuildContext context) {
    final id = ToolScope.idOf(context);
    if (id == null) return const SizedBox.shrink();
    return ListenableBuilder(
      listenable: store,
      builder: (ctx, _) {
        final on = store.shortcutOn(id);
        return IconButton(
          tooltip: tx('Ana ekrana kısayol'),
          icon: Icon(on ? Icons.push_pin_rounded : Icons.push_pin_outlined,
              color: on ? const Color(0xFF2FB38A) : null),
          onPressed: () {
            store.setShortcut(id, !on);
            final m = ScaffoldMessenger.of(ctx);
            m.hideCurrentSnackBar();
            m.showSnackBar(SnackBar(
              content: Text(on
                  ? tx('Ana ekrandan kısayol kaldırıldı')
                  : tx('Ana ekrana kısayol eklendi')),
              duration: const Duration(milliseconds: 1400),
            ));
          },
        );
      },
    );
  }
}

/// Ayarlar'daki araç seçimi için: (kimlik, ad, simge, renk)
List<(String, String, IconData, Color)> toolList() =>
    [for (final t in _allTools()) (t.id, t.name, t.icon, t.tone)];

/// Kullanıcının sıralamasına göre gruplar ve içindeki araçlar
/// (Ayarlar'da kapatılan araçlar ve boş kalan gruplar gizlenir)
List<(String, List<_ToolInfo>)> _grouped() {
  final all =
      _allTools()
          .where((t) =>
              !store.hiddenTools.contains(t.id) &&
              !(t.id == 'wallet' && store.appHidden('wallet')))
          .toList();
  final gOrder = [
    ...store.toolGroupOrder.where(_defaultGroupOrder.contains),
    ..._defaultGroupOrder.where((g) => !store.toolGroupOrder.contains(g)),
  ];
  int rank(_ToolInfo t) {
    final i = store.toolOrder.indexOf(t.id);
    return i < 0 ? 1000 + all.indexOf(t) : i;
  }

  return [
    for (final g in gOrder)
      if (all.any((t) => t.group == g))
        (
          g,
          (all.where((t) => t.group == g).toList()
            ..sort((a, b) => rank(a).compareTo(rank(b))))
        ),
  ];
}

/// Yumuşak geçişli sayfa (solarak + hafif yukarı kayarak)
Route<void> _route(Widget page) => PageRouteBuilder<void>(
      transitionDuration: const Duration(milliseconds: 320),
      reverseTransitionDuration: const Duration(milliseconds: 240),
      pageBuilder: (_, __, ___) => page,
      transitionsBuilder: (_, anim, __, child) {
        final c = CurvedAnimation(parent: anim, curve: Curves.easeOutCubic);
        return FadeTransition(
          opacity: c,
          child: SlideTransition(
            position:
                Tween<Offset>(begin: const Offset(0, 0.04), end: Offset.zero)
                    .animate(c),
            child: child,
          ),
        );
      },
    );

/// Araç sayfalarının sağ üstündeki Araçlar simgesi: menüyü açar
class ToolsButton extends StatelessWidget {
  const ToolsButton({super.key});

  @override
  Widget build(BuildContext context) => Builder(
        builder: (ctx) => Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const ToolPin(),
            IconButton(
              tooltip: tx('Araçlar'),
              onPressed: () => Scaffold.of(ctx).openEndDrawer(),
              icon: const Icon(Icons.handyman_outlined),
            ),
          ],
        ),
      );
}

/// Üst çubuğun solunda: geri oku + Araçlar (çekiç) düğmesi
class ToolsLeading extends StatelessWidget {
  const ToolsLeading({super.key});

  @override
  Widget build(BuildContext context) => Builder(
        builder: (ctx) => Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const BackButton(),
            IconButton(
              tooltip: tx('Araçlar'),
              onPressed: () => Scaffold.of(ctx).openEndDrawer(),
              icon: const Icon(Icons.handyman_outlined),
            ),
          ],
        ),
      );
}

/// Sayfanın satırını ana ekrana ekler / kaldırır (ev düğmesi); açıkken yeşil
class HomeRowButton extends StatelessWidget {
  final String id; // routine | todo ...
  const HomeRowButton({super.key, required this.id});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (ctx, _) {
        final on = store.homeOn(id);
        return IconButton(
          tooltip: tx('Ana ekrana ekle'),
          icon: Icon(on ? Icons.home_rounded : Icons.home_outlined,
              color: on ? const Color(0xFF2FB38A) : null),
          onPressed: () {
            store.setHomeOn(id, !on);
            final m = ScaffoldMessenger.of(ctx);
            m.hideCurrentSnackBar();
            m.showSnackBar(SnackBar(
              content: Text(on
                  ? tx('Ana ekrandan satır kaldırıldı')
                  : tx('Ana ekrana satır eklendi')),
              duration: const Duration(milliseconds: 1400),
            ));
          },
        );
      },
    );
  }
}

class ToolsDrawer extends StatefulWidget {
  /// replace: bir araç sayfasının içinden açıldı; seçilen araç bu sayfanın yerine geçer
  final bool replace;
  const ToolsDrawer({super.key, this.replace = false});

  @override
  State<ToolsDrawer> createState() => _ToolsDrawerState();
}

class _ToolsDrawerState extends State<ToolsDrawer> {
  bool _edit = false; // sıralama kipi

  void _open(_ToolInfo t) {
    final nav = Navigator.of(context);
    nav.pop(); // menüyü kapat
    if (widget.replace) {
      nav.pushReplacement(_route(ToolScope(id: t.id, child: t.page())));
    } else {
      nav.push(_route(ToolScope(id: t.id, child: t.page())));
    }
  }

  Widget _tile(Pal p, _ToolInfo t, {Widget? handle}) {
    return Padding(
      key: ValueKey('t_${t.id}'),
      padding: const EdgeInsets.fromLTRB(14, 5, 14, 5),
      child: Material(
        color: Color.alphaBlend(p.tint(t.tone).withOpacity(p.dark ? 0.22 : 0.14), p.card),
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: _edit ? null : () => _open(t),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [p.tint(t.tone), p.tint(t.tone).withOpacity(0.65)],
                    ),
                  ),
                  child: Icon(t.icon, color: Colors.white, size: 22),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Text(t.name,
                      style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: p.ink)),
                ),
                handle ?? Icon(Icons.chevron_right_rounded, color: p.tint(t.tone)),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _groupHeader(Pal p, String g, int i, int n) {
    // Hava durumu tek araç: başlıksız (yalnız sıralama kipinde görünür)
    if (g == 'para' && !_edit) return const SizedBox(height: 4);
    final closed = !_openGroups.contains(g) && !_edit;
    const black = Color(0xFF111111);
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 4),
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: _edit
              ? null
              : () => setState(() {
                    if (!_openGroups.remove(g)) _openGroups.add(g);
                  }),
          child: Container(
            padding: const EdgeInsets.fromLTRB(14, 8, 6, 8),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: p.line),
            ),
            child: Row(
              children: [
                Icon(_groupIcon(g), color: black, size: 26),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(_groupTitle(g),
                      style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                          color: black)),
                ),
                if (!_edit)
                  Padding(
                    padding: const EdgeInsets.all(8),
                    child: Icon(
                        closed
                            ? Icons.expand_more_rounded
                            : Icons.expand_less_rounded,
                        color: black),
                  ),
                if (_edit) ...[
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    tooltip: tx('Yukarı'),
                    onPressed: i == 0 ? null : () => _moveGroup(i, i - 1),
                    icon: const Icon(Icons.keyboard_arrow_up_rounded, color: black),
                  ),
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    tooltip: tx('Aşağı'),
                    onPressed: i >= n - 1 ? null : () => _moveGroup(i, i + 1),
                    icon: const Icon(Icons.keyboard_arrow_down_rounded, color: black),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _moveGroup(int from, int to) {
    final ids = [for (final g in _grouped()) g.$1];
    final x = ids.removeAt(from);
    ids.insert(to, x);
    store.setToolGroupOrder(ids);
  }

  void _moveTool(String group, int oldI, int newI) {
    final list = [for (final t in _grouped().firstWhere((g) => g.$1 == group).$2) t.id];
    if (newI > oldI) newI -= 1;
    final x = list.removeAt(oldI);
    list.insert(newI, x);
    // diğer gruplardaki sıra korunur; bu grubun sırası yenilenir
    final rest = [
      for (final g in _grouped())
        if (g.$1 != group)
          for (final t in g.$2) t.id
    ];
    store.setToolOrder([...rest, ...list]);
  }

  @override
  Widget build(BuildContext context) {
    final p = palOf(context);
    return Drawer(
      backgroundColor: p.bg,
      child: SafeArea(
        child: ListenableBuilder(
          listenable: store,
          builder: (context, _) {
            final groups = _grouped();
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 16, 8, 0),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(tx('Araçlar'),
                            style: TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.w700,
                                color: p.ink)),
                      ),
                      TextButton.icon(
                        onPressed: () => setState(() => _edit = !_edit),
                        icon: Icon(
                            _edit ? Icons.check_rounded : Icons.swap_vert_rounded,
                            size: 18),
                        label: Text(_edit ? tx('Tamam') : tx('Sırala')),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 4),
                  child: Text(
                      _edit
                          ? tx('Araçları tutup sürükle; grupları oklarla taşı.')
                          : tx('Süre ve sayıları tek dokunuşla rutinlerine ekle.'),
                      style: TextStyle(color: p.soft, fontSize: 13)),
                ),
                Expanded(
                  child: ListView(
                    padding: EdgeInsets.zero,
                    children: [
                      for (var gi = 0; gi < groups.length; gi++) ...[
                        _groupHeader(p, groups[gi].$1, gi, groups.length),
                        if (_edit)
                          ReorderableListView(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            buildDefaultDragHandles: false,
                            onReorder: (o, n) => _moveTool(groups[gi].$1, o, n),
                            children: [
                              for (var i = 0; i < groups[gi].$2.length; i++)
                                _tile(p, groups[gi].$2[i],
                                    handle: ReorderableDragStartListener(
                                        index: i,
                                        child: Icon(Icons.drag_handle_rounded,
                                            color: groups[gi].$2[i].tone))),
                            ],
                          )
                        else if (groups[gi].$1 == 'para' ||
                            _openGroups.contains(groups[gi].$1))
                          for (final t in groups[gi].$2) _tile(p, t),
                      ],
                      const SizedBox(height: 16),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------
// Rutine yazma (ortak)
// ---------------------------------------------------------------

/// kind: 'min' (dakika), 'hr' (saat), 'lt' (litre), 'cnt' (adet)
double _convert(String kind, double v, String unit) {
  final u = unit.toLowerCase().trim();
  final isMin = u == 'dk' || u == 'min';
  final isHr = u == 'saat' || u == 'hours' || u == 'hour';
  final isLt = u == 'lt' || u == 'l';
  double r = v;
  if (kind == 'min') {
    if (isHr) r = v / 60;
  } else if (kind == 'hr') {
    if (isMin) r = v * 60;
  } else if (kind == 'lt') {
    if (u == 'ml') r = v * 1000;
    if (isLt) r = v;
  }
  return double.parse(r.toStringAsFixed(2));
}

bool _fits(String kind, SubCat s) {
  final u = s.unit.toLowerCase().trim();
  switch (kind) {
    case 'min':
    case 'hr':
      return u == 'dk' || u == 'min' || u == 'saat' || u == 'hours';
    case 'lt':
      return u == 'lt' || u == 'l' || u == 'ml';
    default:
      return true;
  }
}

String _kindUnit(String kind) {
  switch (kind) {
    case 'min':
      return tx('dk');
    case 'hr':
      return tx('saat');
    case 'lt':
      return tx('lt');
    default:
      return '';
  }
}

const _presetKeys = <String, List<String>>{
  'breath': ['meditate'],
  'meditate': ['meditate'],
  'water': ['water'],
  'sleep': ['sleep'],
};

/// Aracın bağlı rutini: önce seçilen, yoksa hazır eşleşme
SubCat? defaultSubFor(String tool) {
  final l = store.toolLinks[tool];
  if (l != null) {
    final s = store.subById(l);
    if (s != null) return s;
  }
  final keys = _presetKeys[tool];
  if (keys == null) return null;
  for (final c in store.cats) {
    for (final s in c.subs) {
      if (s.key != null && keys.contains(s.key)) return s;
    }
  }
  return null;
}

class _Choice {
  final String? subId; // null = serbest satır
  final bool remember;
  _Choice(this.subId, this.remember);
}

class _SaveDialog extends StatefulWidget {
  final String tool;
  final String kind;
  final double value;
  const _SaveDialog(
      {required this.tool, required this.kind, required this.value});

  @override
  State<_SaveDialog> createState() => _SaveDialogState();
}

class _SaveDialogState extends State<_SaveDialog> {
  late String _sel;
  bool _remember = true;
  late final List<MapEntry<Category, SubCat>> _subs;

  @override
  void initState() {
    super.initState();
    final all = <MapEntry<Category, SubCat>>[
      for (final c in store.cats)
        for (final s in c.subs)
          if (s.summable) MapEntry(c, s),
    ];
    final fit = all.where((e) => _fits(widget.kind, e.value)).toList();
    _subs = fit.isEmpty ? all : fit;
    // İlk açılışta Serbest satır seçili; "Bu araç için hatırla" ile bir rutin
    // seçildiyse o rutin seçili gelir.
    final linkId = store.toolLinks[widget.tool];
    if (linkId != null && _subs.any((e) => e.value.id == linkId)) {
      _sel = linkId;
    } else {
      _sel = '__free__';
    }
  }

  @override
  Widget build(BuildContext context) {
    final unit = _kindUnit(widget.kind);
    return AlertDialog(
      title: Text(tx('Rutine kaydet')),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('${fmt(widget.value)} $unit'.trim(),
                style:
                    const TextStyle(fontSize: 22, fontWeight: FontWeight.w700)),
            const SizedBox(height: 12),
            DropdownButton<String>(
              isExpanded: true,
              value: _sel,
              items: [
                for (final e in _subs)
                  DropdownMenuItem<String>(
                      value: e.value.id,
                      child: Text(
                          '${e.key.name} • ${e.value.name}${e.value.unit.isEmpty ? '' : ' (${e.value.unit})'}',
                          overflow: TextOverflow.ellipsis)),
                DropdownMenuItem<String>(
                    value: '__free__',
                    child: Text(tx('Diğer kayıtlara (serbest satır)'))),
              ],
              onChanged: (v) {
                if (v != null) setState(() => _sel = v);
              },
            ),
            if (_sel != '__free__')
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                controlAffinity: ListTileControlAffinity.leading,
                value: _remember,
                onChanged: (v) => setState(() => _remember = v ?? true),
                title: Text(tx('Bu araç için hatırla')),
              ),
          ],
        ),
      ),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(tx('Vazgeç'))),
        FilledButton(
            onPressed: () => Navigator.pop(
                context,
                _Choice(_sel == '__free__' ? null : _sel,
                    _sel != '__free__' && _remember)),
            child: Text(tx('Kaydet'))),
      ],
    );
  }
}

/// Değeri bir rutine ekler (ya da serbest satır yazar). Eklendiyse true.
/// ask=false ve bağlı rutin varsa soru sormadan ekler (su sayacı gibi).
Future<bool> saveToRoutine(
  BuildContext context, {
  required String tool,
  required String title,
  required double value,
  required String kind,
  bool ask = true,
  bool quiet = false,
}) async {
  SubCat? sub = defaultSubFor(tool);
  bool free = false;
  if (sub == null || ask) {
    final c = await showDialog<_Choice>(
        context: context,
        builder: (_) => _SaveDialog(tool: tool, kind: kind, value: value));
    if (c == null) return false;
    if (c.subId == null) {
      free = true;
    } else {
      sub = store.subById(c.subId!);
      if (c.remember) store.setToolLink(tool, c.subId);
    }
  }
  if (!context.mounted) return false;
  final today = dKey(DateTime.now());
  if (free || sub == null) {
    final f = store.addFree(
        today, title, '${fmt(value)} ${_kindUnit(kind)}'.trim());
    if (!quiet) {
      showUndo(context, tx('Diğer kayıtlara eklendi.'),
          () => store.deleteFree(f.id));
    }
    return true;
  }
  final s = sub;
  final add = _convert(kind, value, s.unit);
  final prev = store.entryFor(s.id, today);
  final prevVal = prev?.value;
  store.setEntry(s.id, today, (prevVal ?? 0) + add);
  if (quiet) return true;
  showUndo(
      context,
      tx('{0}: {1} {2} eklendi.', [s.name, fmt(add), s.unit]).trim(),
      () {
    if (prevVal == null) {
      final e = store.entryFor(s.id, today);
      if (e != null) store.deleteEntry(e.id);
    } else {
      store.setEntry(s.id, today, prevVal);
    }
  });
  return true;
}

// ---------------------------------------------------------------
// Ortak görünüm yardımcıları
// ---------------------------------------------------------------
String _clock(int totalSec) {
  final h = totalSec ~/ 3600;
  final m = (totalSec % 3600) ~/ 60;
  final s = totalSec % 60;
  final mm = m.toString().padLeft(2, '0');
  final ss = s.toString().padLeft(2, '0');
  return h > 0 ? '$h:$mm:$ss' : '$mm:$ss';
}

Widget _bigBtn(String label, IconData icon, VoidCallback? onTap,
        {bool filled = true}) =>
    SizedBox(
      height: 52,
      child: filled
          ? FilledButton.icon(
              onPressed: onTap, icon: Icon(icon), label: Text(label))
          : OutlinedButton.icon(
              onPressed: onTap, icon: Icon(icon), label: Text(label)),
    );

Widget _page(BuildContext context, String title, Widget body,
    {Color? tone}) {
  final p = palOf(context);
  return AnimatedContainer(
    duration: const Duration(milliseconds: 700),
    curve: Curves.easeInOut,
    decoration: BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          tone == null
              ? p.bg
              : Color.alphaBlend(p.tint(tone).withOpacity(p.dark ? 0.30 : 0.22), p.bg),
          p.bg,
        ],
      ),
    ),
    child: Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        title: Text(title),
        actions: const [ToolsButton()],
      ),
      endDrawer: const ToolsDrawer(replace: true),
      body: SafeArea(child: body),
    ),
  );
}

// ---------------------------------------------------------------
// Geri sayım (Sayaç ve Pomodoro ortak kullanır)
// ---------------------------------------------------------------
class _Countdown extends ChangeNotifier {
  final int notifId;
  final String doneText;
  _Countdown(this.notifId, this.doneText);

  DateTime? _end;
  int total = 0; // saniye
  int _pausedLeft = 0;
  Timer? _t;
  VoidCallback? onFinish;

  bool get running => _end != null;
  int get left {
    final e = _end;
    if (e == null) return _pausedLeft;
    final d = e.difference(DateTime.now()).inSeconds + 1;
    return d < 0 ? 0 : d;
  }

  bool get idle => !running && _pausedLeft == total;

  void set(int sec) {
    stop();
    total = sec;
    _pausedLeft = sec;
    notifyListeners();
  }

  void start() {
    if (running || _pausedLeft <= 0) return;
    _end = DateTime.now().add(Duration(seconds: _pausedLeft));
    Notifier.scheduleOnce(notifId, doneText, _end!);
    _t?.cancel();
    _t = Timer.periodic(const Duration(milliseconds: 300), (_) {
      if (left <= 0) {
        _finish();
      } else {
        notifyListeners();
      }
    });
    notifyListeners();
  }

  void pause() {
    if (!running) return;
    _pausedLeft = left;
    _end = null;
    _t?.cancel();
    Notifier.cancelOnce(notifId);
    notifyListeners();
  }

  void stop() {
    _end = null;
    _t?.cancel();
    Notifier.cancelOnce(notifId);
  }

  void reset() {
    stop();
    _pausedLeft = total;
    notifyListeners();
  }

  void _finish() {
    _end = null;
    _t?.cancel();
    _pausedLeft = 0;
    SystemSound.play(SystemSoundType.alert);
    buzz(120, 255);
    notifyListeners();
    onFinish?.call();
  }
}

// ---------------------------------------------------------------
// 1) Kronometre
// ---------------------------------------------------------------
final Stopwatch _sw = Stopwatch();
final List<Duration> _laps = [];

class StopwatchPage extends StatefulWidget {
  const StopwatchPage({super.key});

  @override
  State<StopwatchPage> createState() => _StopwatchPageState();
}

class _StopwatchPageState extends State<StopwatchPage> {
  Timer? _t;

  @override
  void initState() {
    super.initState();
    _t = Timer.periodic(const Duration(milliseconds: 50), (_) {
      if (_sw.isRunning && mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _t?.cancel();
    _sw.stop(); // sayfadan çıkınca duraklar
    super.dispose();
  }

  String _fmtD(Duration d) {
    final cs = (d.inMilliseconds % 1000) ~/ 10;
    return '${_clock(d.inSeconds)}.${cs.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final p = palOf(context);
    final e = _sw.elapsed;
    final stopped = !_sw.isRunning && e.inMilliseconds > 0;
    return _page(
      context,
      tx('Kronometre'),
      Column(
        children: [
          const SizedBox(height: 32),
          Text(_fmtD(e),
              style: TextStyle(
                  fontSize: 54,
                  fontWeight: FontWeight.w300,
                  color: p.ink,
                  fontFeatures: const [FontFeature.tabularFigures()])),
          const SizedBox(height: 24),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            alignment: WrapAlignment.center,
            children: [
              _bigBtn(_sw.isRunning ? tx('Durdur') : tx('Başlat'),
                  _sw.isRunning ? Icons.pause_rounded : Icons.play_arrow_rounded,
                  () => setState(() {
                        _sw.isRunning ? _sw.stop() : _sw.start();
                      })),
              if (_sw.isRunning)
                _bigBtn(tx('Tur'), Icons.flag_outlined,
                    () => setState(() => _laps.insert(0, _sw.elapsed)),
                    filled: false),
              if (stopped)
                _bigBtn(tx('Sıfırla'), Icons.restart_alt_rounded, () {
                  setState(() {
                    _sw.reset();
                    _laps.clear();
                  });
                }, filled: false),
            ],
          ),
          if (stopped && e.inSeconds >= 1) ...[
            const SizedBox(height: 10),
            _bigBtn(tx('Rutine kaydet'), Icons.add_task_rounded, () async {
              final min = double.parse((e.inSeconds / 60).toStringAsFixed(1));
              final ok = await saveToRoutine(context,
                  tool: 'stopwatch',
                  title: tx('Kronometre'),
                  value: min,
                  kind: 'min');
              if (ok) {
                setState(() {
                  _sw.reset();
                  _laps.clear();
                });
              }
            }),
          ],
          const SizedBox(height: 16),
          Expanded(
            child: ListView.builder(
              itemCount: _laps.length,
              itemBuilder: (_, i) {
                final n = _laps.length - i;
                final prev = i + 1 < _laps.length ? _laps[i + 1] : Duration.zero;
                return ListTile(
                  dense: true,
                  leading: Text('$n', style: TextStyle(color: p.soft)),
                  title: Text(_fmtD(_laps[i] - prev)),
                  trailing: Text(_fmtD(_laps[i]),
                      style: TextStyle(color: p.soft)),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------
// 2) Sayaç (geri sayım)
// ---------------------------------------------------------------
final _Countdown _timerCtl = _Countdown(888801, tx('Sayaç bitti.'));

class TimerPage extends StatefulWidget {
  const TimerPage({super.key});

  @override
  State<TimerPage> createState() => _TimerPageState();
}

class _TimerPageState extends State<TimerPage> {
  @override
  void initState() {
    super.initState();
    _timerCtl.addListener(_u);
    _timerCtl.onFinish = _done;
    if (_timerCtl.total == 0) _timerCtl.set(5 * 60);
  }

  @override
  void dispose() {
    _timerCtl.removeListener(_u);
    _timerCtl.pause(); // sayfadan çıkınca duraklar, bildirimi iptal olur
    super.dispose();
  }

  void _u() {
    if (mounted) setState(() {});
  }

  void _done() {
    if (!mounted) return;
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(tx('Sayaç bitti.')),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx), child: Text(tx('Tamam'))),
        ],
      ),
    );
  }

  Future<void> _custom() async {
    final v = await askNumber(context,
        title: tx('Kaç dakika?'), unit: tx('dk'), initial: 10);
    if (v == null || v <= 0) return;
    _timerCtl.set((v * 60).round());
  }

  @override
  Widget build(BuildContext context) {
    final p = palOf(context);
    final c = _timerCtl;
    final frac = c.total == 0 ? 0.0 : c.left / c.total;
    final usedMin = double.parse(
        ((c.total - c.left) / 60).toStringAsFixed(1));
    return _page(
      context,
      tx('Sayaç'),
      SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            const SizedBox(height: 16),
            SizedBox(
              width: 220,
              height: 220,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  SizedBox(
                    width: 220,
                    height: 220,
                    child: CircularProgressIndicator(
                      value: frac,
                      strokeWidth: 10,
                      backgroundColor: p.line,
                    ),
                  ),
                  Text(_clock(c.left),
                      style: TextStyle(
                          fontSize: 46,
                          fontWeight: FontWeight.w300,
                          color: p.ink)),
                ],
              ),
            ),
            const SizedBox(height: 20),
            if (!c.running)
              DurField(
                key: const ValueKey('timer_dur'),
                seconds: c.total,
                onChanged: (s) => c.set(s),
              ),
            const SizedBox(height: 20),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              alignment: WrapAlignment.center,
              children: [
                _bigBtn(c.running ? tx('Duraklat') : tx('Başlat'),
                    c.running ? Icons.pause_rounded : Icons.play_arrow_rounded,
                    c.left <= 0 ? null : (c.running ? c.pause : c.start)),
                _bigBtn(tx('Sıfırla'), Icons.restart_alt_rounded, c.reset,
                    filled: false),
              ],
            ),
            if (!c.running && usedMin >= 0.5) ...[
              const SizedBox(height: 10),
              _bigBtn(tx('Rutine kaydet'), Icons.add_task_rounded, () async {
                final ok = await saveToRoutine(context,
                    tool: 'timer',
                    title: tx('Sayaç'),
                    value: usedMin,
                    kind: 'min');
                if (ok) c.reset();
              }),
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(tx('Geçen süre: {0} dk', [fmt(usedMin)]),
                    style: TextStyle(color: p.soft, fontSize: 12.5)),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------
// 3) Pomodoro: çalışma / mola
// ---------------------------------------------------------------
final _Countdown _pomoCtl = _Countdown(888802, tx('Pomodoro: süre doldu.'));
int _pomoRound = 1; // kaçıncı çalışma turu (1..4)
bool _pomoIsWork = true;
int _pomoFocusSec = 0; // tamamlanan çalışma süresi (saniye)
int _pomoStartLeft = 0; // bu çalışma turunun başındaki kalan (kısmi sayım için)

class PomodoroPage extends StatefulWidget {
  final bool autoStart;
  const PomodoroPage({super.key, this.autoStart = false});

  @override
  State<PomodoroPage> createState() => _PomodoroPageState();
}

class _PomodoroPageState extends State<PomodoroPage> {
  @override
  void initState() {
    super.initState();
    _pomoCtl.addListener(_u);
    _pomoCtl.onFinish = _next;
    if (_pomoCtl.total == 0) _prepare();
    if (widget.autoStart) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && !_pomoCtl.running) _pomoCtl.start();
      });
    }
  }

  @override
  void dispose() {
    _pomoCtl.removeListener(_u);
    _pomoCtl.pause();
    super.dispose();
  }

  void _u() {
    if (mounted) setState(() {});
  }

  void _prepare() {
    final m = _pomoIsWork
        ? store.pomoWork
        : (_pomoRound >= 4 ? store.pomoLong : store.pomoShort);
    _pomoCtl.set(m * 60);
    _pomoStartLeft = m * 60;
  }

  /// Süre dolunca: çalışma süresini topla, sıradaki aşamayı hazırla (duraklı)
  void _next() {
    // Süre bitti: çalışma bitişi derin gong, mola bitişi daha açık zil + titreşim
    if (store.pomoSound) {
      if (_pomoIsWork) {
        _snd.gong();
      } else {
        _snd.bell();
      }
    }
    if (store.pomoVibe) {
      buzz(120, 255);
      Future.delayed(const Duration(milliseconds: 350), () => buzz(120, 255));
      if (_pomoIsWork) {
        Future.delayed(const Duration(milliseconds: 700), () => buzz(120, 255));
      }
    }
    if (_pomoIsWork) {
      _pomoFocusSec += store.pomoWork * 60;
      _pomoIsWork = false;
    } else {
      _pomoIsWork = true;
      _pomoRound = _pomoRound >= 4 ? 1 : _pomoRound + 1;
    }
    _prepare();
    if (mounted) setState(() {});
  }

  /// Çalışma / kısa mola / uzun mola sürelerini (dakika) kendin belirle
  Future<void> _editTimes() async {
    final w = await askNumber(context,
        title: tx('Çalışma süresi'),
        unit: tx('dk'),
        initial: store.pomoWork.toDouble());
    if (w == null || !mounted) return;
    final sh = await askNumber(context,
        title: tx('Kısa mola'),
        unit: tx('dk'),
        initial: store.pomoShort.toDouble());
    if (sh == null || !mounted) return;
    final lg = await askNumber(context,
        title: tx('Uzun mola (4 turda bir)'),
        unit: tx('dk'),
        initial: store.pomoLong.toDouble());
    if (lg == null) return;
    setState(() {
      _preset(w.round(), sh.round(), lg.round());
      _savePomoCustom(w.round(), sh.round(), lg.round()); // 1.25.85: kendi süren listeye eklenir
    });
  }

  // 1.25.85: Hazır sürelerin (25/5, 50/10, 15/3) dışında kendi eklediğin süreler.
  // Profil anahtarı 'pomoPre': "çalışma/kısa/uzun;çalışma/kısa/uzun" (dakika).
  static const _pomoBuiltin = [
    [25, 5, 15],
    [50, 10, 30],
    [15, 3, 10]
  ];

  List<List<int>> _pomoCustom() {
    final out = <List<int>>[];
    for (final e in store.pStr('pomoPre').split(';')) {
      final a = e.split('/').map((x) => int.tryParse(x.trim())).toList();
      if (a.length == 3 && !a.contains(null)) {
        out.add([a[0]!, a[1]!, a[2]!]);
      }
    }
    return out;
  }

  void _savePomoCustom(int w, int s, int l) {
    final cur = [w, s, l].join('/');
    // hazır listede ya da özel listede zaten varsa tekrar ekleme
    if (_pomoBuiltin.any((b) => b.join('/') == cur)) return;
    final list = _pomoCustom().map((x) => x.join('/')).toList();
    if (list.contains(cur)) return;
    list.add(cur);
    store.setProf('pomoPre', list.join(';'));
  }

  void _delPomoCustom(List<int> t) {
    final list = _pomoCustom().map((x) => x.join('/')).toList()
      ..remove(t.join('/'));
    store.setProf('pomoPre', list.join(';'));
    setState(() {});
  }

  /// O ana kadar odaklanılan toplam süre (tamamlananlar + yarım tur)
  int get _focusNow {
    var s = _pomoFocusSec;
    if (_pomoIsWork) s += _pomoStartLeft - _pomoCtl.left;
    return s;
  }

  void _preset(int w, int s, int l) {
    store.setPomo(work: w, short: s, long: l);
    _pomoIsWork = true;
    _pomoRound = 1;
    _pomoFocusSec = 0;
    _prepare();
  }

  @override
  Widget build(BuildContext context) {
    final p = palOf(context);
    final c = _pomoCtl;
    final frac = c.total == 0 ? 0.0 : c.left / c.total;
    final focusMin = double.parse((_focusNow / 60).toStringAsFixed(1));
    final tone =
        _pomoIsWork ? const Color(0xFFE8674A) : const Color(0xFF3E9E6A);
    return _page(
      context,
      tx('Pomodoro'),
      tone: tone,
      SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 500),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              decoration: BoxDecoration(
                  color: tone.withOpacity(0.18),
                  borderRadius: BorderRadius.circular(20)),
              child: Text(
                  _pomoIsWork
                      ? tx('Çalışma • tur {0}/4', [_pomoRound])
                      : tx('Mola'),
                  style: TextStyle(
                      fontSize: 16, fontWeight: FontWeight.w700, color: p.ink)),
            ),
            const SizedBox(height: 18),
            AnimatedContainer(
              duration: const Duration(milliseconds: 500),
              width: 240,
              height: 240,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(colors: [
                  tone.withOpacity(c.running ? 0.30 : 0.16),
                  tone.withOpacity(0.04),
                ]),
                boxShadow: [
                  BoxShadow(
                      color: tone.withOpacity(c.running ? 0.35 : 0.12),
                      blurRadius: c.running ? 36 : 16,
                      spreadRadius: c.running ? 4 : 0),
                ],
              ),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  SizedBox(
                    width: 214,
                    height: 214,
                    child: TweenAnimationBuilder<double>(
                      tween: Tween<double>(begin: frac, end: frac),
                      duration: const Duration(milliseconds: 350),
                      builder: (_, v, __) => CircularProgressIndicator(
                        value: v,
                        strokeWidth: 12,
                        backgroundColor: tone.withOpacity(0.15),
                        color: tone,
                      ),
                    ),
                  ),
                  Text(_clock(c.left),
                      style: TextStyle(
                          fontSize: 48,
                          fontWeight: FontWeight.w300,
                          color: p.ink,
                          fontFeatures: const [FontFeature.tabularFigures()])),
                ],
              ),
            ),
            const SizedBox(height: 16),
            if (!c.running && _pomoFocusSec == 0 && c.idle)
              Wrap(
                spacing: 8,
                children: [
                  for (final t in const [
                    [25, 5, 15],
                    [50, 10, 30],
                    [15, 3, 10]
                  ])
                    ChoiceChip(
                      label: Text('${t[0]} / ${t[1]}'),
                      selected: store.pomoWork == t[0] &&
                          store.pomoShort == t[1] &&
                          store.pomoLong == t[2],
                      onSelected: (_) => setState(() => _preset(t[0], t[1], t[2])),
                    ),
                  // kendi eklediğin süreler: dokun = seç, x = listeden sil
                  for (final t in _pomoCustom())
                    InputChip(
                      label: Text('${t[0]} / ${t[1]} / ${t[2]}'),
                      selected: store.pomoWork == t[0] &&
                          store.pomoShort == t[1] &&
                          store.pomoLong == t[2],
                      onPressed: () => setState(() => _preset(t[0], t[1], t[2])),
                      onDeleted: () => _delPomoCustom(t),
                    ),
                  ActionChip(
                    avatar: const Icon(Icons.add_rounded, size: 16),
                    label: Text(tx('Süre ekle')),
                    onPressed: _editTimes,
                  ),
                ],
              ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              children: [
                FilterChip(
                  avatar: const Icon(Icons.notifications_active_outlined,
                      size: 18),
                  label: Text(tx('Gong')),
                  selected: store.pomoSound,
                  onSelected: (v) {
                    store.setPomoSound(v);
                    setState(() {});
                  },
                ),
                FilterChip(
                  avatar: const Icon(Icons.vibration_rounded, size: 18),
                  label: Text(tx('Titreşim')),
                  selected: store.pomoVibe,
                  onSelected: (v) {
                    store.setPomoVibe(v);
                    setState(() {});
                  },
                ),
              ],
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              alignment: WrapAlignment.center,
              children: [
                _bigBtn(c.running ? tx('Duraklat') : tx('Başlat'),
                    c.running ? Icons.pause_rounded : Icons.play_arrow_rounded,
                    c.running ? c.pause : c.start),
                _bigBtn(tx('Atla'), Icons.skip_next_rounded, () {
                  c.stop();
                  // Yarım kalan çalışma turunun geçen süresi de sayılsın
                  if (_pomoIsWork) {
                    _pomoFocusSec += _pomoStartLeft - c.left;
                  }
                  _pomoIsWork = !_pomoIsWork;
                  if (_pomoIsWork) {
                    _pomoRound = _pomoRound >= 4 ? 1 : _pomoRound + 1;
                  }
                  _prepare();
                  setState(() {});
                }, filled: false),
                _bigBtn(tx('Sıfırla'), Icons.restart_alt_rounded, () {
                  _preset(store.pomoWork, store.pomoShort, store.pomoLong);
                  setState(() {});
                }, filled: false),
              ],
            ),
            const SizedBox(height: 16),
            Text(tx('Odaklanılan süre: {0} dk', [fmt(focusMin)]),
                style: TextStyle(color: p.soft)),
            if (focusMin >= 0.5) ...[
              const SizedBox(height: 10),
              _bigBtn(tx('Rutine kaydet'), Icons.add_task_rounded, () async {
                final ok = await saveToRoutine(context,
                    tool: 'pomodoro',
                    title: tx('Pomodoro'),
                    value: focusMin,
                    kind: 'min');
                if (ok) {
                  _preset(store.pomoWork, store.pomoShort, store.pomoLong);
                  setState(() {});
                }
              }),
            ],
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------
// 4) Nefes egzersizi
// ---------------------------------------------------------------
class _Pattern {
  final String name;
  final int inh;
  final int hold1;
  final int exh;
  final int hold2;
  const _Pattern(this.name, this.inh, this.hold1, this.exh, this.hold2);
}

const _patterns = [
  _Pattern('4-7-8', 4, 7, 8, 0),
  _Pattern('Kutu 4-4-4-4', 4, 4, 4, 4),
  _Pattern('5-5', 5, 0, 5, 0),
  _Pattern('4-6', 4, 0, 6, 0),
];

/// 1.25.85: Nefes sayfası artık Meditasyon sayfasıyla BİRLEŞTİ (nefes al-tut-ver düzenleri,
/// süreler ve kendi eklediğin düzenler Meditasyon sayfasında). Eski kısayollar / zamanlama
/// kayıtları ('breath') bu sarmalayıcı sayesinde aynı sayfayı açar.
class BreathPage extends StatelessWidget {
  final bool autoStart;
  const BreathPage({super.key, this.autoStart = false});

  @override
  Widget build(BuildContext context) => MeditatePage(autoStart: autoStart);
}

// ---------------------------------------------------------------
// 5) Zikirmatik / sayaç
// ---------------------------------------------------------------
class ZikirPage extends StatefulWidget {
  const ZikirPage({super.key});

  @override
  State<ZikirPage> createState() => _ZikirPageState();
}

class _ZikirPageState extends State<ZikirPage> {
  Future<void> _customTarget() async {
    final v = await askNumber(context,
        title: tx('Hedef sayı'), initial: store.zikirTarget.toDouble());
    if (v == null || v < 1) return;
    setState(() => store.setZikir(store.zikirCount, target: v.round()));
  }

  @override
  Widget build(BuildContext context) {
    final p = palOf(context);
    final n = store.zikirCount;
    final tg = store.zikirTarget;
    return _page(
      context,
      tx('Zikirmatik'),
      Column(
        children: [
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            children: [
              for (final t in [33, 99, 100])
                ChoiceChip(
                  label: Text('$t'),
                  selected: tg == t,
                  onSelected: (_) =>
                      setState(() => store.setZikir(n, target: t)),
                ),
              ActionChip(
                  avatar: const Icon(Icons.edit_outlined, size: 16),
                  label: Text(tg == 33 || tg == 99 || tg == 100
                      ? tx('Özel')
                      : '$tg'),
                  onPressed: _customTarget),
            ],
          ),
          Expanded(
            child: Center(
              child: GestureDetector(
                onTap: () {
                  final c = store.zikirCount + 1;
                  setState(() => store.setZikir(c));
                  if (c % store.zikirTarget == 0) {
                    buzz(120, 255);
                  } else {
                    HapticFeedback.selectionClick();
                  }
                },
                child: Container(
                  width: 240,
                  height: 240,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: p.accent.withOpacity(0.2),
                    border: Border.all(color: p.accent, width: 4),
                  ),
                  alignment: Alignment.center,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text('$n',
                          style: TextStyle(
                              fontSize: 64,
                              fontWeight: FontWeight.w700,
                              color: p.ink)),
                      Text('/ $tg',
                          style: TextStyle(fontSize: 16, color: p.soft)),
                    ],
                  ),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: Wrap(
              spacing: 10,
              runSpacing: 10,
              alignment: WrapAlignment.center,
              children: [
                _bigBtn(tx('Geri al'), Icons.remove_rounded, n > 0
                    ? () => setState(() => store.setZikir(n - 1))
                    : null,
                    filled: false),
                _bigBtn(tx('Sıfırla'), Icons.restart_alt_rounded, n > 0
                    ? () => setState(() => store.setZikir(0))
                    : null,
                    filled: false),
                _bigBtn(tx('Rutine kaydet'), Icons.add_task_rounded, n > 0
                    ? () async {
                        final ok = await saveToRoutine(context,
                            tool: 'zikir',
                            title: tx('Zikirmatik'),
                            value: n.toDouble(),
                            kind: 'cnt');
                        if (ok) setState(() => store.setZikir(0));
                      }
                    : null),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------
// 6) Su sayacı: her dokunuş bir bardak ekler
// ---------------------------------------------------------------
class WaterPage extends StatefulWidget {
  const WaterPage({super.key});

  @override
  State<WaterPage> createState() => _WaterPageState();
}

class _WaterPageState extends State<WaterPage> {
  double _todayL(SubCat? s) {
    if (s == null) return 0;
    final e = store.entryFor(s.id, dKey(DateTime.now()));
    return e?.value ?? 0;
  }

  Future<void> _add(double liters) async {
    await saveToRoutine(context,
        tool: 'water',
        title: tx('Su'),
        value: liters,
        kind: 'lt',
        quiet: true,
        ask: defaultSubFor('water') == null);
    if (mounted) setState(() {});
  }

  /// Yuvarlağın doluluk oranı: hedef varsa hedefe göre, yoksa 2 litreye göre
  double _fill(double total, double? goal) {
    final g = (goal != null && goal > 0) ? goal : 2.0;
    return (total / g).clamp(0.0, 1.0);
  }

  Future<void> _sub(SubCat s, double liters) async {
    final today = dKey(DateTime.now());
    final e = store.entryFor(s.id, today);
    if (e == null) return;
    final add = _convert('lt', liters, s.unit);
    final v = e.value - add;
    if (v <= 0) {
      store.deleteEntry(e.id);
    } else {
      store.setEntry(s.id, today, v);
    }
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final p = palOf(context);
    final s = defaultSubFor('water');
    final glassL = store.glassMl / 1000;
    final total = _todayL(s);
    final goal = s?.goal;
    return _page(
      context,
      tx('Su sayacı'),
      Column(
        children: [
          const SizedBox(height: 12),
          // Miktar: tek alan, solda − sağda +, 25 ml adım; ortaya dokununca elle yazılır
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              IconButton.filledTonal(
                tooltip: '-25 ml',
                onPressed: store.glassMl > 25
                    ? () => setState(() => store.setGlassMl(store.glassMl - 25))
                    : null,
                icon: const Icon(Icons.remove_rounded),
              ),
              const SizedBox(width: 10),
              InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: () async {
                  final v = await askNumber(context,
                      title: tx('Miktar'),
                      unit: 'ml',
                      initial: store.glassMl.toDouble());
                  if (v != null && v >= 1) {
                    setState(() => store.setGlassMl(v.round().clamp(1, 5000)));
                  }
                },
                child: Container(
                  width: 130,
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  decoration: BoxDecoration(
                    color: p.card,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: p.line),
                  ),
                  alignment: Alignment.center,
                  child: Text('${store.glassMl} ml',
                      style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w600,
                          color: p.ink)),
                ),
              ),
              const SizedBox(width: 10),
              IconButton.filledTonal(
                tooltip: '+25 ml',
                onPressed: () => setState(
                    () => store.setGlassMl((store.glassMl + 25).clamp(1, 5000))),
                icon: const Icon(Icons.add_rounded),
              ),
            ],
          ),
          Expanded(
            child: Center(
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                        s == null
                            ? tx('Henüz bir su rutini seçilmedi')
                            : '${fmt(total)} ${s.unit}',
                        style: TextStyle(
                            fontSize: 44,
                            fontWeight: FontWeight.w300,
                            color: p.ink)),
                    if (s != null && goal != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: Text(
                            tx('Hedef: {0} {1}', [fmt(goal), s.unit]),
                            style: TextStyle(color: p.soft)),
                      ),
                    const SizedBox(height: 20),
                    // Yuvarlak gösterge: üst yarıya dokun = ekle (dolar),
                    // alt yarıya dokun = çıkar (boşalır). Doluluk hedefe göre.
                    SizedBox(
                      width: 210,
                      height: 210,
                      child: Stack(
                        children: [
                          Positioned.fill(
                            child: ClipOval(
                              child: DecoratedBox(
                                decoration: BoxDecoration(
                                  color: const Color(0xFF5E9BD6)
                                      .withOpacity(0.12),
                                ),
                                child: Align(
                                  alignment: Alignment.bottomCenter,
                                  child: TweenAnimationBuilder<double>(
                                    tween: Tween<double>(
                                        begin: 0,
                                        end: _fill(total, goal)),
                                    duration:
                                        const Duration(milliseconds: 600),
                                    curve: Curves.easeOutCubic,
                                    builder: (_, f, __) => FractionallySizedBox(
                                      heightFactor: f,
                                      widthFactor: 1,
                                      child: DecoratedBox(
                                        decoration: BoxDecoration(
                                          gradient: LinearGradient(
                                            begin: Alignment.topCenter,
                                            end: Alignment.bottomCenter,
                                            colors: [
                                              const Color(0xFF7DB8EC)
                                                  .withOpacity(0.75),
                                              const Color(0xFF3E7FC0)
                                                  .withOpacity(0.85),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                          Positioned.fill(
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: Border.all(
                                    color: const Color(0xFF5E9BD6), width: 4),
                              ),
                            ),
                          ),
                          Positioned.fill(
                            child: ClipOval(
                              child: Column(
                                children: [
                                  Expanded(
                                    child: InkWell(
                                      onTap: () {
                                        HapticFeedback.selectionClick();
                                        _add(glassL);
                                      },
                                      child: Center(
                                        child: Column(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            const Icon(Icons.add_rounded,
                                                size: 30, color: Colors.white),
                                            Text('${store.glassMl} ml',
                                                style: const TextStyle(
                                                    fontWeight:
                                                        FontWeight.w700,
                                                    color: Colors.white,
                                                    shadows: [
                                                      Shadow(
                                                          blurRadius: 6,
                                                          color:
                                                              Colors.black45)
                                                    ])),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                  Container(
                                      height: 2,
                                      color: Colors.white.withOpacity(0.55)),
                                  Expanded(
                                    child: InkWell(
                                      onTap: s != null && total > 0
                                          ? () {
                                              HapticFeedback.selectionClick();
                                              _sub(s, glassL);
                                            }
                                          : null,
                                      child: Center(
                                        child: Icon(Icons.remove_rounded,
                                            size: 30,
                                            color: p.ink.withOpacity(
                                                total > 0 ? 0.8 : 0.3)),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(tx('Üstü ekler, altı çıkarır'),
                        style: TextStyle(color: p.soft, fontSize: 12)),
                  ],
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: Wrap(
              spacing: 10,
              runSpacing: 10,
              alignment: WrapAlignment.center,
              children: [
                _bigBtn(tx('Rutin seç'), Icons.link_rounded, () async {
                  final subs = <MapEntry<Category, SubCat>>[
                    for (final c in store.cats)
                      for (final x in c.subs)
                        if (x.summable) MapEntry(c, x),
                  ];
                  final picked = await showDialog<String>(
                    context: context,
                    builder: (ctx) => SimpleDialog(
                      title: Text(tx('Su rutini')),
                      children: [
                        for (final e in subs.where((e) => _fits('lt', e.value)))
                          SimpleDialogOption(
                            onPressed: () => Navigator.pop(ctx, e.value.id),
                            child: Text(
                                '${e.key.name} • ${e.value.name} (${e.value.unit})'),
                          ),
                      ],
                    ),
                  );
                  if (picked != null) {
                    store.setToolLink('water', picked);
                    if (mounted) setState(() {});
                  }
                }, filled: false),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------
// 7) Uyku: Yattım / Kalktım
// ---------------------------------------------------------------
class SleepPage extends StatefulWidget {
  const SleepPage({super.key});

  @override
  State<SleepPage> createState() => _SleepPageState();
}

class _SleepPageState extends State<SleepPage> {
  Timer? _t;

  @override
  void initState() {
    super.initState();
    _t = Timer.periodic(const Duration(seconds: 1), (_) {
      if (store.sleepStart > 0 && mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _t?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = palOf(context);
    final start = store.sleepStart;
    final on = start > 0;
    final st = DateTime.fromMillisecondsSinceEpoch(start);
    final secs = on
        ? DateTime.now().difference(st).inSeconds.clamp(0, 86400 * 2).toInt()
        : 0;
    String two(int x) => x.toString().padLeft(2, '0');
    return _page(
      context,
      tx('Uyku'),
      Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(on ? Icons.bedtime_rounded : Icons.bedtime_outlined,
                  size: 72, color: p.accent),
              const SizedBox(height: 16),
              if (on) ...[
                Text(tx('Yattığın saat: {0}', ['${two(st.hour)}:${two(st.minute)}']),
                    style: TextStyle(color: p.soft)),
                const SizedBox(height: 8),
                Text(_clock(secs),
                    style: TextStyle(
                        fontSize: 48,
                        fontWeight: FontWeight.w300,
                        color: p.ink)),
              ] else
                Text(tx('Yatmadan önce "Yattım"a bas, kalkınca "Kalktım"a bas.'),
                    textAlign: TextAlign.center,
                    style: TextStyle(color: p.soft, height: 1.4)),
              const SizedBox(height: 24),
              if (!on)
                _bigBtn(tx('Yattım'), Icons.bedtime_rounded, () {
                  store.setSleepStart(DateTime.now().millisecondsSinceEpoch);
                  setState(() {});
                })
              else
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  alignment: WrapAlignment.center,
                  children: [
                    _bigBtn(tx('Kalktım'), Icons.wb_sunny_rounded, () async {
                      final hours = double.parse((secs / 3600).toStringAsFixed(1));
                      final ok = await saveToRoutine(context,
                          tool: 'sleep',
                          title: tx('Uyku'),
                          value: hours,
                          kind: 'hr');
                      if (ok) {
                        store.setSleepStart(0);
                        if (mounted) setState(() {});
                      }
                    }),
                    _bigBtn(tx('İptal'), Icons.close_rounded, () {
                      store.setSleepStart(0);
                      setState(() {});
                    }, filled: false),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------
// 8) Meditasyon: süre seç, yavaş nefes halkası, rehber cümleler,
//    nefes al/ver sesleri + başta/sonda gong (isteğe bağlı titreşim),
//    arka plan sesi (podcast, telefondan dosya ya da online müzik),
//    biten seanslar sayfadaki kayıt listesine yazılır (not eklenir, silinir).
// ---------------------------------------------------------------

/// Nefes havası sesi, gong ve zil. Müzik/podcast'in üstüne karışarak çalar.
/// Nefes sesi iki döngü çalardır (al: parlak hava, ver: alçak hava); ses seviyesi
/// nefes eğrisini izler: nefes alırken yükselir, verirken düşer, tutarken sessizdir.
class _Snd {
  final AudioPlayer _in = AudioPlayer();
  final AudioPlayer _gong = AudioPlayer();
  final AudioPlayer _bell = AudioPlayer();
  bool _ready = false;
  String? err; // son hata (ekranda gösterilir)

  Future<void> _init() async {
    if (_ready) return;
    _ready = true;
    try {
      // Ses odağı istenmez: çalan podcast/müzik duraklamasın
      final ctx = AudioContext(
        android: AudioContextAndroid(audioFocus: AndroidAudioFocus.none),
      );
      for (final p in [_in, _gong, _bell]) {
        await p.setAudioContext(ctx);
      }
    } catch (e) {
      err = '$e';
    }
  }

  Future<void> _once(AudioPlayer p, String asset, double vol) async {
    try {
      await _init();
      await p.setVolume(vol);
      await p.play(AssetSource(asset));
    } catch (e) {
      err = '$e';
    }
  }

  Future<void> gong() => _once(_gong, 'sounds/gong.wav', 0.7);
  Future<void> bell() => _once(_bell, 'sounds/bell.wav', 0.7);

  Future<void> _vol(AudioPlayer p, double v) async {
    try {
      await p.setVolume(v);
    } catch (_) {}
  }

  /// Nefes al/ver geçişinde çalan tını (en çok 3 sn)
  Future<void> tone() => _once(_in, 'sounds/tone.wav', 0.8);

  Future<void> breathStop() async {
    try {
      await _in.stop();
    } catch (_) {}
  }

  Future<void> stopAll() async {
    await breathStop();
    try {
      await _gong.stop();
      await _bell.stop();
    } catch (_) {}
  }

  /// Ses çalınamadıysa bir kez bildirir
  void report(BuildContext context) {
    final e = err;
    if (e == null) return;
    err = null;
    final short = e.length > 90 ? e.substring(0, 90) : e;
    ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(tx('Nefes sesi çalınamadı: {0}', [short]))));
  }
}

final _Snd _snd = _Snd();

/// Meditasyon frekans sesleri (assets/freq): binaural ritimler (kulaklık gerekir), saf frekanslar ve
/// gürültüler. Kesintisiz döngü olarak çalar; başlarken yükselir, bitince alçalıp durur.
/// Seçim: prof 'medfreq' (boş = kapalı), ses seviyesi: prof 'medfv'. Rahatlama amaçlıdır; sağlık iddiası yoktur.
const _freqList = <(String, String, String)>[
  // (dosya, başlık, açıklama). Gruplar dosya adının başına göre: bin_ / hz_ / noise_ / diğerleri
  ('bin_d1', 'Delta 1 Hz', 'çok derin dinlenme · kulaklık'),
  ('bin_delta', 'Delta 2 Hz', 'derin dinlenme · kulaklık'),
  ('bin_d3', 'Delta 3 Hz', 'derin uyku · kulaklık'),
  ('bin_t4', 'Theta 4 Hz', 'derin gevşeme · kulaklık'),
  ('bin_t5', 'Theta 5 Hz', 'hayal gücü · kulaklık'),
  ('bin_theta', 'Theta 6 Hz', 'meditasyon · kulaklık'),
  ('bin_t7', 'Theta 7 Hz', 'sakin farkındalık · kulaklık'),
  ('bin_schumann', 'Schumann 7,8 Hz', 'doğa ritmi · kulaklık'),
  ('bin_a8', 'Alfa 8 Hz', 'yumuşak odak · kulaklık'),
  ('bin_alpha', 'Alfa 10 Hz', 'sakin odak · kulaklık'),
  ('bin_a12', 'Alfa 12 Hz', 'rahat dikkat · kulaklık'),
  ('bin_b14', 'Beta 14 Hz', 'hafif uyanıklık · kulaklık'),
  ('bin_beta', 'Beta 18 Hz', 'uyanık odak · kulaklık'),
  ('bin_b25', 'Beta 25 Hz', 'yüksek tempo · kulaklık'),
  ('bin_gamma', 'Gama 40 Hz', 'dikkat · kulaklık'),
  ('hz_111', '111 Hz', 'saf frekans'),
  ('hz_136', 'Om 136,1 Hz', 'saf frekans'),
  ('hz_174', '174 Hz', 'saf frekans'),
  ('hz_285', '285 Hz', 'saf frekans'),
  ('hz_396', '396 Hz', 'saf frekans'),
  ('hz_417', '417 Hz', 'saf frekans'),
  ('hz_432', '432 Hz', 'saf frekans'),
  ('hz_480', '480 Hz', 'saf frekans'),
  ('hz_528', '528 Hz', 'saf frekans'),
  ('hz_639', '639 Hz', 'saf frekans'),
  ('hz_741', '741 Hz', 'saf frekans'),
  ('hz_852', '852 Hz', 'saf frekans'),
  ('hz_963', '963 Hz', 'saf frekans'),
  ('noise_pink', 'Pembe gürültü', 'odak ve uyku'),
  ('noise_brown', 'Kahverengi gürültü', 'derin, yumuşak'),
  ('noise_white', 'Beyaz gürültü', 'dış sesleri bastırır'),
  ('noise_blue', 'Mavi gürültü', 'ince, hafif tiz'),
  ('noise_violet', 'Mor gürültü', 'çok ince, tiz'),
  ('rain_light', 'Hafif yağmur', 'üretilmiş doğa sesi'),
  ('rain_heavy', 'Sağanak yağmur', 'üretilmiş doğa sesi'),
  ('ocean', 'Okyanus dalgaları', 'üretilmiş doğa sesi'),
  ('stream', 'Dere suyu', 'üretilmiş doğa sesi'),
  ('waterfall', 'Şelale', 'üretilmiş doğa sesi'),
  ('wind', 'Rüzgâr', 'üretilmiş doğa sesi'),
  ('library', 'Kütüphane', 'sessiz oda, sayfa hışırtısı'),
  ('fire', 'Şömine ateşi', 'çıtırdayan odun'),
  ('crickets', 'Gece ve cırcır böcekleri', 'üretilmiş doğa sesi'),
];

/// 1.25.85: Frekansların AMACI. (kısa amaç, ayrıntı). İçerik "yaygın inanış" niteliğindedir:
/// bu iddiaların çoğunun bilimsel kanıtı yoktur; ses yalnızca rahatlama / odak amaçlı kullanılır.
const _freqInfo = <String, (String, String)>{
  'bin_d1': ('Çok derin dinlenme, uyku', 'Delta dalgaları (0,5-4 Hz) derin uykuyla ilişkilendirilir. Uyumadan önce, kulaklıkla ve kısık sesle dinlenir; bedeni yavaşlatma ve yenilenme hissi için kullanılır.'),
  'bin_delta': ('Derin dinlenme, uyku', 'Delta aralığı: derin uyku ve bedensel yenilenme hissi. Yatmadan önce ya da dinlenirken kulaklıkla.'),
  'bin_d3': ('Derin uyku', 'Delta aralığının üst ucu; uykuya dalmadan önce gevşemek için.'),
  'bin_t4': ('Derin gevşeme', 'Theta dalgaları (4-7 Hz) uyku öncesi uyku-uyanıklık arası hâl ve derin meditasyonla ilişkilendirilir.'),
  'bin_t5': ('Hayal gücü, yaratıcılık', 'Theta aralığı; hayal kurma, yaratıcı düşünme ve içe dönük meditasyon için tercih edilir.'),
  'bin_theta': ('Meditasyon', 'Theta 6 Hz: en sık kullanılan meditasyon ritmi; zihni sakinleştirmek ve içe dönmek için.'),
  'bin_t7': ('Sakin farkındalık', 'Theta üst sınırı; dingin ama uyanık bir farkındalık için.'),
  'bin_schumann': ('Topraklanma, denge', 'Yerküre ile ionosfer arasındaki doğal elektromanyetik rezonans (yaklaşık 7,83 Hz). Doğayla uyum ve topraklanma hissi için kullanıldığı söylenir.'),
  'bin_a8': ('Yumuşak odak, rahatlama', 'Alfa dalgaları (8-12 Hz) gözler kapalı, rahat ama uyanık hâlle ilişkilendirilir.'),
  'bin_alpha': ('Sakin odak, stres azaltma', 'Alfa 10 Hz: rahatlamış dikkat; çalışmaya başlarken ya da stresli anlarda sakinleşmek için.'),
  'bin_a12': ('Rahat dikkat', 'Alfa üst sınırı; hafif uyanık, esnek bir dikkat için.'),
  'bin_b14': ('Hafif uyanıklık', 'Beta dalgaları (13-30 Hz) aktif düşünme ve uyanıklıkla ilişkilendirilir; 14 Hz hafif odaklanma için.'),
  'bin_beta': ('Uyanık odak, çalışma', 'Beta 18 Hz: ders çalışma, iş ve dikkat gerektiren işler için.'),
  'bin_b25': ('Yüksek tempo, enerji', 'Beta üst aralığı; kısa süreli canlanma için. Uzun süre dinlenirse gerginlik hissi yapabilir.'),
  'bin_gamma': ('Yoğun dikkat', 'Gama 40 Hz: yoğun dikkat ve bilgi işleme ile ilişkilendirilir; araştırmaları sürmektedir.'),
  'hz_111': ('Derin gevşeme', '111 Hz: gevşeme ve zihinsel sükunet için kullanıldığı söylenir; kesin bir bilimsel dayanağı yoktur.'),
  'hz_136': ('Huzur, topraklanma (Om)', '136,1 Hz "Om" tonu ya da "dünya yılı" frekansı olarak anılır; meditasyon, huzur ve topraklanma için kullanılır.'),
  'hz_174': ('Gerginlik ve ağrı hissini azaltma', 'Solfej frekanslarının en düşüğü; rahatlama, güven ve gerginliği bırakma hissiyle anılır.'),
  'hz_285': ('Yenilenme, onarım', '285 Hz: yaygın inanışa göre beden ve doku yenilenmesi, "enerji alanını toparlama" ile ilişkilendirilir. Kanıtı yoktur; yalnızca rahatlama için.'),
  'hz_396': ('Korku ve suçluluktan arınma', '396 Hz: yaygın inanışa göre korku, suçluluk ve kaygıdan özgürleşme hissi verir.'),
  'hz_417': ('Değişim, yeni başlangıç', '417 Hz: geçmişin yükünü bırakma ve değişime açılma temasıyla anılır.'),
  'hz_432': ('Endişe giderme, sakinleşme', '432 Hz ("doğa ayarı"): kaygıyı azalttığı, daha sıcak ve yumuşak hissettirdiği söylenir. 440 Hz ile kıyaslanır; üstünlüğünün kanıtı yoktur, ama pek çok kişi sakinleştirici bulur.'),
  'hz_480': ('Hafif canlanma, açıklık', '480 Hz: köklü bir geleneği yoktur; açık, yumuşak bir ton olarak hafif canlanma ve odak için denenir.'),
  'hz_528': ('Şifa, dönüşüm, huzur', '528 Hz "sevgi / dönüşüm frekansı" diye anılır. İnternette "DNA onarımı", "stres azaltma", "kilo verme / metabolizma" gibi iddialarla dolaşır; bunların bilimsel kanıtı yoktur, rahatlamak için dinlenir.'),
  'hz_639': ('İlişkiler, iletişim, uyum', '639 Hz: bağ kurma, anlayış, hoşgörü ve ilişkilerde uyum temasıyla anılır.'),
  'hz_741': ('Zihni arındırma, ifade gücü', '741 Hz: zihni toksik düşüncelerden "temizleme", sezgi ve kendini ifade etme ile anılır (detoks iddiasının kanıtı yoktur).'),
  'hz_852': ('Sezgi, içsel farkındalık', '852 Hz: sezgiyi güçlendirme, zihinsel berraklık ve içe dönme temasıyla anılır.'),
  'hz_963': ('Üst farkındalık, huzur', '963 Hz: bütünlük, derin huzur ve manevi bağ hissiyle anılır ("taç çakra").'),
  'noise_pink': ('Odak ve uyku', 'Pembe gürültü: düşük tonları daha güçlü, yumuşak bir "şelale" sesi. Odaklanma ve uykuda sık kullanılır; uyku derinliğiyle ilgili sınırlı araştırma vardır.'),
  'noise_brown': ('Derin rahatlama, dikkat dağınıklığını azaltma', 'Kahverengi gürültü: daha da derin, gürleyen yumuşak bir ses. Çalışırken çevre seslerini bastırmak ve dinlenmek için tercih edilir.'),
  'noise_white': ('Dış sesleri bastırma', 'Beyaz gürültü: tüm frekanslar eşit. Çevre seslerini maskeler; uyku, bebek uyutma ve odaklanmada kullanılır.'),
  'noise_blue': ('İnce ses, uyanıklık', 'Mavi gürültü: yüksek frekanslar baskın, ince ve hafif tiz. Uyanık kalma ve odak için; bazıları için rahatsız edici olabilir.'),
  'noise_violet': ('Tiz maskeleme', 'Mor gürültü: çok ince, tiz. Kulak çınlamasını (tinnitus) maskelemek için denenir; kısık sesle kullan.'),
  'rain_light': ('Uyku, rahatlama', 'Hafif yağmur sesi: sakinleştirir, uykuya dalmayı ve çalışırken odağı destekler.'),
  'rain_heavy': ('Güçlü maskeleme, uyku', 'Sağanak sesi: çevre seslerini iyi örter; derin uyku ve kapanıp kalmak için.'),
  'ocean': ('Nefesi yavaşlatma, sükunet', 'Dalga ritmi nefes tempoyla uyum sağlar; gevşeme ve uyku için.'),
  'stream': ('Sakinlik, odak', 'Dere suyu: akış sesi zihni toplamaya ve doğada olma hissine yardım eder.'),
  'waterfall': ('Dış sesleri bastırma', 'Şelale: geniş ve yoğun bir su sesi; gürültülü ortamda odaklanmak için.'),
  'wind': ('Ferahlık, açıklık', 'Rüzgâr sesi: ferah, açık hava hissi; meditasyon için.'),
  'library': ('Ders çalışma, sessiz odak', 'Kütüphane ortamı: hafif sayfa ve oda sesi; ders çalışmaya ve okumaya eşlik eder.'),
  'fire': ('Huzur, sıcaklık', 'Çıtırdayan şömine: sıcak, güvenli bir his; akşam dinlenmesi için.'),
  'crickets': ('Gece sakinliği, uyku', 'Cırcır böceği sesi: gece doğası; uyku öncesi gevşeme için.'),
};

String _freqPurpose(String id) => tx(_freqInfo[id]?.$1 ?? '');

/// Frekans amacı penceresi: kısa amaç + ayrıntı + uyarı
void _freqInfoDialog(BuildContext context, String id, String title) {
  final info = _freqInfo[id];
  if (info == null) return;
  showDialog<void>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(tx(title)),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(tx('Amaç'),
                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
            const SizedBox(height: 2),
            Text(tx(info.$1),
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
            const SizedBox(height: 10),
            Text(tx(info.$2), style: const TextStyle(height: 1.4)),
            const SizedBox(height: 12),
            Text(
                tx('Bunlar yaygın inanışlardır; bilimsel kanıtı sınırlıdır ya da yoktur. Ses yalnızca rahatlama ve odak içindir, tedavi yerine geçmez.'),
                style: const TextStyle(fontSize: 12, height: 1.35)),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: Text(tx('Tamam')))
      ],
    ),
  );
}

/// Seçim sayfasındaki grup başlığı
String _freqGroup(String id) {
  if (id.startsWith('bin_')) return 'Binaural ritimler';
  if (id.startsWith('hz_')) return 'Saf frekanslar';
  if (id.startsWith('noise_')) return 'Gürültüler';
  return 'Doğa ve ortam';
}

IconData _freqIcon(String id) {
  if (id.startsWith('bin_')) return Icons.headphones_rounded;
  if (id.startsWith('hz_')) return Icons.graphic_eq_rounded;
  if (id.startsWith('noise_')) return Icons.grain_rounded;
  switch (id) {
    case 'rain_light':
    case 'rain_heavy':
      return Icons.water_drop_outlined;
    case 'ocean':
    case 'stream':
    case 'waterfall':
      return Icons.waves_rounded;
    case 'wind':
      return Icons.air_rounded;
    case 'library':
      return Icons.local_library_outlined;
    case 'fire':
      return Icons.local_fire_department_outlined;
    default:
      return Icons.nightlight_round;
  }
}

class _Freq extends ChangeNotifier {
  final AudioPlayer _p = AudioPlayer();
  bool _ready = false;
  bool playing = false;
  Timer? _fade;
  int _gen = 0;

  String get sel => store.pStr('medfreq');
  double get vol => (double.tryParse(store.pStr('medfv', '0.35')) ?? 0.35).clamp(0.05, 1.0).toDouble();

  String label(String id) {
    for (final f in _freqList) {
      if (f.$1 == id) return tx(f.$2);
    }
    return '';
  }

  Future<void> _init() async {
    if (_ready) return;
    _ready = true;
    try {
      // Ses odağı istenmez: çalan podcast / müzik duraklamasın
      await _p.setAudioContext(AudioContext(
          android: AudioContextAndroid(audioFocus: AndroidAudioFocus.none)));
    } catch (_) {}
  }

  /// Kesintisiz döngü (SoundPool): ses baştan başlarken boşluk bırakmaz. Sorun olursa kapatılır.
  bool get gapless => store.pBool('medloopll', true);
  void setGapless(bool v) {
    store.setProf('medloopll', v);
    if (playing) play();
    notifyListeners();
  }

  void select(String id) {
    store.setProf('medfreq', id);
    if (playing) {
      if (id.isEmpty) {
        stop();
      } else {
        play();
      }
    }
    notifyListeners();
  }

  void setVol(double v) {
    store.setProf('medfv', v.toStringAsFixed(2));
    if (playing) {
      try {
        _p.setVolume(v);
      } catch (_) {}
    }
    notifyListeners();
  }

  void _ramp(double from, double to, int ms, {VoidCallback? done}) {
    _fade?.cancel();
    const step = 100;
    final n = (ms / step).ceil().clamp(1, 100);
    var i = 0;
    _fade = Timer.periodic(const Duration(milliseconds: step), (t) {
      i++;
      final v = from + (to - from) * (i / n);
      try {
        _p.setVolume(v.clamp(0.0, 1.0).toDouble());
      } catch (_) {}
      if (i >= n) {
        t.cancel();
        done?.call();
      }
    });
  }

  Future<void> play() async {
    final id = sel;
    if (id.isEmpty) return;
    final g = ++_gen;
    await _init();
    try {
      await _p.stop();
      await _p.setPlayerMode(gapless ? PlayerMode.lowLatency : PlayerMode.mediaPlayer);
      await _p.setReleaseMode(ReleaseMode.loop);
      await _p.setVolume(0);
      await _p.play(AssetSource('freq/$id.wav'));
      if (g != _gen) return;
      playing = true;
      _ramp(0, vol, 3000);
      notifyListeners();
    } catch (_) {
      playing = false;
      notifyListeners();
    }
  }

  Future<void> stop() async {
    if (!playing) return;
    final g = ++_gen;
    playing = false;
    notifyListeners();
    _ramp(vol, 0, 1200, done: () async {
      if (g != _gen) return;
      try {
        await _p.stop();
      } catch (_) {}
    });
  }
}

final _Freq _freq = _Freq();

/// Seans bitince (sayfa açık olmasa da): gong, arka plan sesini kapat, kayda yaz
void _medFinished() {
  buzzStop(); // nefes titreşim dalgası (sayfa açık olmasa da) durur
  _freq.stop();
  if (store.medSound) _snd.gong();
  _medEndSound();
  final min = double.parse((_medCtl.total / 60).toStringAsFixed(1));
  if (min > 0) store.addMed(min);
  _medLoggedSec = _medCtl.total;
  _medPageHook?.call();
}

VoidCallback? _medPageHook; // açık meditasyon sayfası bitişte bunu çağırır
int _medLoggedSec = 0; // şu ana kadar kayda yazılan süre (sn)

final _Countdown _medCtl = _Countdown(888803, tx('Meditasyon bitti.'))
  ..onFinish = _medFinished;
int _medMin = 10;

const _medGuides = [
  'Rahatça otur, gözlerini yavaşça kapat.',
  'Omuzlarını gevşet.',
  'Nefesini değiştirmeye çalışma, sadece izle.',
  'Aklına düşünceler gelirse onları fark et ve bırak.',
  'Karnının yükselip alçaldığını hisset.',
  'Çeneni ve yüzünü gevşet.',
  'Her nefes verişte biraz daha sakinleş.',
  'Şu an burada olmanın tadını çıkar.',
];

/// Meditasyon sırasındaki arka plan sesini (podcast/dosya/online) kapatır
Future<void> _medEndSound() async {
  try {
    await media.player.setLoopMode(LoopMode.off);
  } catch (_) {}
  if (media.nowId != null && (media.isPod || media.isVoice || media.isOnline)) {
    await media.stop();
  }
}

bool get _medHasSound =>
    media.nowId != null && (media.isPod || media.isVoice || media.isOnline);

class _EpPickPage extends StatelessWidget {
  final Podcast pd;
  const _EpPickPage(this.pd);

  @override
  Widget build(BuildContext context) {
    final p = palOf(context);
    return AmbScaffold(kind: 'tools', 
      backgroundColor: ambBg(p),
      appBar: AppBar(title: Text(pd.title, maxLines: 1)),
      body: SingleChildScrollView(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
              child: Text(tx('Bir bölüme dokun, çalmaya başlar.'),
                  style: TextStyle(color: p.soft)),
            ),
            EpisodesView(podcast: pd),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------
// NEFES DÜZENLERİ (Meditasyon ve nefes sayfası)
//  Hazır düzenler (_patterns) + kullanıcının eklediği düzenler. Her düzen 4 süredir (saniye):
//  nefes al, tut, nefes ver, tut (nefes boşken). Süresi 0 olan aşama atlanır.
//  Eklenenler profilde 'brPre' anahtarında: "al/tut/ver/tut;al/tut/ver/tut" biçiminde,
//  seçili düzen 'brSel' anahtarında (aynı biçim). Varsayılan: 5-5 (eski meditasyon nefesi).
// ---------------------------------------------------------------
String _patKey(_Pattern p) => '${p.inh}/${p.hold1}/${p.exh}/${p.hold2}';

/// Düzenin kısa adı: "4-7-8", "4-4-4-4", "5-5" (sıfır olan beklemeler yazılmaz)
String _patName(int a, int h1, int e, int h2) =>
    [a, if (h1 > 0) h1, e, if (h2 > 0) h2].join('-');

_Pattern? _patFromKey(String k) {
  final a = k.split('/').map((x) => int.tryParse(x.trim())).toList();
  if (a.length != 4 || a.contains(null)) return null;
  final inh = a[0]!.clamp(1, 30).toInt();
  final h1 = a[1]!.clamp(0, 30).toInt();
  final ex = a[2]!.clamp(1, 30).toInt();
  final h2 = a[3]!.clamp(0, 30).toInt();
  return _Pattern(_patName(inh, h1, ex, h2), inh, h1, ex, h2);
}

/// Kullanıcının eklediği düzenler
List<_Pattern> _customPats() {
  final out = <_Pattern>[];
  for (final e in store.pStr('brPre').split(';')) {
    final x = _patFromKey(e);
    if (x != null) out.add(x);
  }
  return out;
}

void _saveCustomPats(List<_Pattern> l) =>
    store.setProf('brPre', l.map(_patKey).join(';'));

/// Hazır + eklenen düzenler
List<_Pattern> _allPats() => [..._patterns, ..._customPats()];

/// Seçili düzen (kayıtlı yoksa ya da silinmişse 5-5)
_Pattern _selPat() {
  final k = store.pStr('brSel');
  for (final x in _allPats()) {
    if (_patKey(x) == k) return x;
  }
  return _patterns[2]; // 5-5
}

class MeditatePage extends StatefulWidget {
  final bool autoStart;
  const MeditatePage({super.key, this.autoStart = false});

  @override
  State<MeditatePage> createState() => _MeditatePageState();
}

class _MeditatePageState extends State<MeditatePage>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  // 1.25.85: Nefes düzeni seçilebilir (al / tut / ver / tut). Varsayılan 5-5 = eski 10 sn'lik döngü.
  // _br yalnız ekranı yeniden çizdirir; aşama ve ses/titreşim işaretleri _loopSw (kronometre) ve
  // bir Timer ile hesaplanır. Böylece ekran kapanıp animasyonlar durunca da işaretler şaşmaz.
  late final AnimationController _br = AnimationController(
      vsync: this, duration: const Duration(seconds: 10));
  late _Pattern _pat = _selPat();
  final Stopwatch _loopSw = Stopwatch(); // nefes döngüsünün başlangıcından beri süre
  Timer? _cueT; // ses işaretlerini üreten zamanlayıcı
  int _lastPhase = -1; // son işaretlenen aşama: 0 al, 1 tut, 2 ver, 3 tut
  Timer? _startDelay;

  late final TextEditingController _durCtl =
      TextEditingController(text: '$_medMin');

  /// Süreyi değiştirir (dk); 0 = süresiz. Alan elle yazılıyorsa metne dokunulmaz.
  void _setDur(int m, {bool fromField = false}) {
    _medMin = m.clamp(0, 600);
    _medCtl.set(_medSecs);
    _medLoggedSec = 0;
    if (!fromField) _durCtl.text = '$_medMin';
    if (mounted) setState(() {});
  }

  /// Seans süresi (sn): _medMin 0 ise "Süresiz" (en çok 10 saat)
  int get _medSecs => (_medMin == 0 ? 600 : _medMin) * 60;

  int get _cycleMs => (_pat.inh + _pat.hold1 + _pat.exh + _pat.hold2) * 1000;

  void _syncCycle() {
    _br.duration = Duration(milliseconds: _cycleMs < 1000 ? 1000 : _cycleMs);
  }

  /// Şu anki aşama ve aşama içindeki ilerleme (0..1)
  (int, double) _phaseNow() {
    final cyc = _cycleMs;
    if (cyc <= 0) return (0, 0.0);
    var t = _loopSw.elapsedMilliseconds % cyc;
    final d = [_pat.inh, _pat.hold1, _pat.exh, _pat.hold2];
    for (var i = 0; i < 4; i++) {
      final dm = d[i] * 1000;
      if (dm == 0) continue; // süresi 0 olan aşama atlanır
      if (t < dm) return (i, t / dm);
      t -= dm;
    }
    return (0, 0.0);
  }

  /// Daire büyüklüğü 0..1: nefes alırken büyür, tutarken dolu, verirken küçülür, boşken küçük
  double _scaleOf(int ph, double f) {
    switch (ph) {
      case 0:
        return Curves.easeInOut.transform(f);
      case 1:
        return 1;
      case 2:
        return 1 - Curves.easeInOut.transform(f);
      default:
        return 0;
    }
  }

  /// Düzenin titreşim dalgası: nefes al/ver başında güçlü, tutma başında hafif tık.
  /// Telefonun titreşim servisinde çalışır (ekran kapalıyken de sürer).
  /// 1.25.86: [offMs] döngünün neresinden başlanacağı. Dalga her zaman _loopSw ile AYNI
  /// noktadan üretilir; böylece animasyon, ses ve titreşim tek zaman kaynağından yürür
  /// (titreşimi seans ortasında açmak, uygulamaya geri dönmek vb. kaymaya yol açmaz).
  (List<int>, List<int>) _waveOf(_Pattern p, {int offMs = 0}) {
    final d = [p.inh, p.hold1, p.exh, p.hold2];
    final segs = <(int, int)>[]; // (süre ms, genlik; 0 = sessiz)
    for (var i = 0; i < 4; i++) {
      final dm = d[i] * 1000;
      if (dm == 0) continue;
      final strong = i == 0 || i == 2;
      final on = dm < 120 ? dm ~/ 2 : (strong ? 80 : 45);
      segs.add((on, strong ? 200 : 130));
      if (dm - on > 0) segs.add((dm - on, 0));
    }
    final cyc = segs.fold<int>(0, (a, x) => a + x.$1);
    var off = cyc > 0 ? offMs % cyc : 0;
    // döngüyü [off] noktasından başlayacak şekilde döndür
    final rot = <(int, int)>[];
    var acc = 0;
    var k = 0;
    for (; k < segs.length; k++) {
      if (off < acc + segs[k].$1) break;
      acc += segs[k].$1;
    }
    if (k < segs.length) {
      final rest = acc + segs[k].$1 - off;
      if (rest > 0) rot.add((rest, segs[k].$2));
      for (var q = k + 1; q < segs.length; q++) {
        rot.add(segs[q]);
      }
      for (var q = 0; q < k; q++) {
        rot.add(segs[q]);
      }
      final first = off - acc;
      if (first > 0) rot.add((first, segs[k].$2));
    }
    final t = <int>[];
    final a = <int>[];
    if (rot.isEmpty || rot.first.$2 != 0) {
      t.add(0); // Android: ilk eleman bekleme süresi, genliği 0 olmalı
      a.add(0);
    }
    for (final x in rot) {
      t.add(x.$1);
      a.add(x.$2);
    }
    return (t, a);
  }

  /// Titreşim dalgasını şu anki döngü konumundan yeniden kurar (başlat, devam, titreşimi aç,
  /// uygulamaya dönüş...). Dalga zaten çalışıyorsa önce durdurulur.
  void _rebuildWave() {
    buzzStop();
    if (!store.medVibe || _cueT == null || !_medCtl.running) return;
    final w = _waveOf(_pat, offMs: _loopSw.elapsedMilliseconds);
    buzzWave(w.$1, w.$2);
  }

  /// Nefes döngüsünü başlatır: animasyon + ses işaretleri + titreşim dalgası
  void _beginLoop() {
    _lastPhase = -1;
    _syncCycle();
    _loopSw
      ..reset()
      ..start();
    _br.repeat();
    _cueT?.cancel();
    _cueT = Timer.periodic(const Duration(milliseconds: 100), (_) => _cueTick());
    _rebuildWave();
  }

  /// Nefes döngüsünü durdurur (duraklatma, bitiş, sayfadan çıkış)
  void _endLoop() {
    _cueT?.cancel();
    _cueT = null;
    _loopSw
      ..stop()
      ..reset();
    _br.stop();
    buzzStop();
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _medCtl.addListener(_u);
    _medPageHook = _finishedUi;
    if (_medCtl.total == 0) _medCtl.set(_medSecs);
    if (_medCtl.running) _beginLoop();
    if (widget.autoStart) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && !_medCtl.running) _start();
      });
    }
  }

  /// Uygulamaya dönünce titreşim dalgası döngü konumuna yeniden hizalanır
  @override
  void didChangeAppLifecycleState(AppLifecycleState st) {
    if (st == AppLifecycleState.resumed && _cueT != null) _rebuildWave();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _durCtl.dispose();
    _startDelay?.cancel();
    _medCtl.removeListener(_u);
    if (_medPageHook == _finishedUi) _medPageHook = null;
    _cueT?.cancel();
    buzzStop(); // titreşim dalgası sayfadan çıkınca durur
    _br.dispose();
    // Sayfadan çıkınca seans duraklar (geri dönünce devam edilebilir)
    _medCtl.pause();
    _snd.stopAll();
    _freq.stop();
    if (_medHasSound) media.player.pause();
    super.dispose();
  }

  void _u() {
    if (mounted) setState(() {});
  }

  /// Aşama değişimini izler: nefes al / ver başında tını çalar. (Titreşim ayrı: _waveOf dalgası.)
  /// Zamanlayıcı ekran kapalıyken de çalışır; animasyonun aksine durmaz.
  void _cueTick() {
    if (!_medCtl.running) return;
    final (ph, _) = _phaseNow();
    if (ph != _lastPhase) {
      _lastPhase = ph;
      if (store.medSound && (ph == 0 || ph == 2)) _snd.tone();
    }
  }

  /// Seans bitti (kayıt zaten yazıldı): sayfa açıksa özet penceresi
  Future<void> _finishedUi() async {
    _endLoop();
    _startDelay?.cancel();
    if (!mounted) return;
    buzz(120, 255);
    final min = double.parse((_medCtl.total / 60).toStringAsFixed(1));
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(tx('Meditasyon bitti.')),
        content: Text(tx('Geçen süre: {0} dk', [fmt(min)])),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx), child: Text(tx('Tamam'))),
          FilledButton(
              onPressed: () {
                Navigator.pop(ctx);
                _save();
              },
              child: Text(tx('Rutine kaydet'))),
        ],
      ),
    );
  }

  double get _elapsedMin => double.parse(
      (((_medCtl.total - _medCtl.left) / 60)).toStringAsFixed(1));

  Future<void> _save() async {
    final v = _elapsedMin;
    if (v <= 0) return;
    final ok = await saveToRoutine(context,
        tool: 'meditate', title: tx('Meditasyon'), value: v, kind: 'min');
    if (ok) {
      _reset();
    }
  }

  void _reset() {
    _endLoop();
    _medCtl.set(_medSecs);
    _medLoggedSec = 0;
    _snd.stopAll();
    if (mounted) setState(() {});
  }

  /// Durdurulmuş seansı kayıt listesine ekler
  void _logNow() {
    final sec = _medCtl.total - _medCtl.left;
    final m = store.addMed(_elapsedMin);
    _medLoggedSec = sec;
    setState(() {});
    showUndo(context, tx('Kayda eklendi'), () {
      store.deleteMed(m.id);
      _medLoggedSec = 0;
      if (mounted) setState(() {});
    });
  }

  void _start() {
    buzz(45, 130);
    _medCtl.start();
    _lastPhase = -1;
    if (store.medSound) {
      // Başlangıç gongu; nefes döngüsü ve hava sesi gongdan biraz sonra başlar
      _snd.gong();
      _startDelay?.cancel();
      _startDelay = Timer(const Duration(milliseconds: 2500), () {
        if (mounted && _medCtl.running) _beginLoop();
        _snd.report(context);
      });
    } else {
      _beginLoop();
    }
    _freq.play(); // seçili frekans sesi (varsa)
    if (_medHasSound) media.player.play();
  }

  void _pause() {
    _startDelay?.cancel();
    _medCtl.pause();
    _endLoop();
    _snd.stopAll();
    _freq.stop();
    if (_medHasSound) media.player.pause();
  }

  // ----- Nefes düzeni seçimi / ekleme / düzenleme / silme -----
  void _selectPat(_Pattern x) {
    setState(() => _pat = x);
    store.setProf('brSel', _patKey(x));
    _syncCycle();
  }

  /// Seçili düzeni 4 süre ayarıyla (nefes al, tut, ver, tut) düzenler ya da yeni düzen ekler.
  /// [asNew]: true ise seçili düzen kaynak alınır ama yeni düzen olarak kaydedilir.
  Future<void> _editPat({required bool asNew}) async {
    final cur = _pat;
    final isCustom = _customPats().any((x) => _patKey(x) == _patKey(cur));
    final v = [cur.inh, cur.hold1, cur.exh, cur.hold2];
    final res = await showDialog<List<int>>(
      context: context,
      builder: (ctx) => StatefulBuilder(builder: (ctx, set) {
        Widget row(String label, int i, int min) => Row(children: [
              Expanded(child: Text(label)),
              IconButton(
                  visualDensity: VisualDensity.compact,
                  onPressed: v[i] > min ? () => set(() => v[i]--) : null,
                  icon: const Icon(Icons.remove_circle_outline_rounded)),
              SizedBox(
                  width: 44,
                  child: Text('${v[i]} ${tx('sn')}',
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontWeight: FontWeight.w700))),
              IconButton(
                  visualDensity: VisualDensity.compact,
                  onPressed: v[i] < 30 ? () => set(() => v[i]++) : null,
                  icon: const Icon(Icons.add_circle_outline_rounded)),
            ]);
        return AlertDialog(
          title: Text(asNew || !isCustom
              ? tx('Yeni nefes düzeni')
              : tx('Nefes düzenini değiştir')),
          content: Column(mainAxisSize: MainAxisSize.min, children: [
            row(tx('Nefes al'), 0, 1),
            row(tx('Tut'), 1, 0),
            row(tx('Nefes ver'), 2, 1),
            row(tx('Tut (nefes boşken)'), 3, 0),
            const SizedBox(height: 6),
            Text(_patName(v[0], v[1], v[2], v[3]),
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
          ]),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: Text(tx('Vazgeç'))),
            FilledButton(onPressed: () => Navigator.pop(ctx, v), child: Text(tx('Tamam'))),
          ],
        );
      }),
    );
    if (res == null || !mounted) return;
    final np = _patFromKey(res.join('/'));
    if (np == null) return;
    final list = _customPats();
    if (!asNew && isCustom) {
      // seçili eklenen düzeni yerinde değiştir
      final i = list.indexWhere((x) => _patKey(x) == _patKey(cur));
      if (i >= 0) list[i] = np;
    } else if (!_allPats().any((x) => _patKey(x) == _patKey(np))) {
      list.add(np); // hazır ya da eklenmiş bir düzenin aynısı tekrar eklenmez
    }
    _saveCustomPats(list);
    _selectPat(np);
  }

  void _deletePat(_Pattern x) {
    final list = _customPats()..removeWhere((y) => _patKey(y) == _patKey(x));
    _saveCustomPats(list);
    if (_patKey(_pat) == _patKey(x)) _selectPat(_patterns[2]);
    setState(() {});
  }

  /// 1.25.86: Nefes düzenleri tek menüde. Seçince ekran "Hazır" kalır; seans Başlat ile başlar.
  Future<void> _patMenu() async {
    final p = palOf(context);
    final custom = _customPats().map(_patKey).toSet();
    final r = await showModalBottomSheet<(String, _Pattern?)>(
      context: context,
      backgroundColor: p.card,
      isScrollControlled: true,
      builder: (ctx) => SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: MediaQuery.of(ctx).size.height * 0.75),
          child: ListView(
            shrinkWrap: true,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                child: Text(tx('Nefes düzeni'),
                    style: TextStyle(
                        color: p.ink, fontWeight: FontWeight.w800, fontSize: 16)),
              ),
              for (final x in _allPats())
                ListTile(
                  dense: true,
                  leading: Icon(
                      _patKey(_pat) == _patKey(x)
                          ? Icons.radio_button_checked_rounded
                          : Icons.radio_button_off_rounded,
                      color: _patKey(_pat) == _patKey(x) ? p.accent : p.soft),
                  title: Text(x.name),
                  trailing: custom.contains(_patKey(x))
                      ? Row(mainAxisSize: MainAxisSize.min, children: [
                          IconButton(
                              visualDensity: VisualDensity.compact,
                              icon: const Icon(Icons.edit_outlined, size: 20),
                              onPressed: () => Navigator.pop(ctx, ('edit', x))),
                          IconButton(
                              visualDensity: VisualDensity.compact,
                              icon: const Icon(Icons.delete_outline_rounded, size: 20),
                              onPressed: () => Navigator.pop(ctx, ('del', x))),
                        ])
                      : null,
                  onTap: () => Navigator.pop(ctx, ('sel', x)),
                ),
              const Divider(height: 1),
              ListTile(
                leading: const Icon(Icons.add_rounded),
                title: Text(tx('Nefes ekle')),
                onTap: () => Navigator.pop(ctx, ('new', null)),
              ),
            ],
          ),
        ),
      ),
    );
    if (r == null || !mounted) return;
    final x = r.$2;
    switch (r.$1) {
      case 'sel':
        _selectPat(x!);
      case 'edit':
        _selectPat(x!);
        await _editPat(asNew: false);
      case 'del':
        _deletePat(x!);
      case 'new':
        await _editPat(asNew: true);
    }
  }

  /// Nefes düzeni düğmesi (tek satır): dokununca menü açılır
  Widget _patButton(Pal p) {
    return OutlinedButton.icon(
      onPressed: _patMenu,
      icon: const Icon(Icons.air_rounded, size: 18),
      label: Row(mainAxisSize: MainAxisSize.min, children: [
        Flexible(child: Text('${tx('Nefes')}: ${_pat.name}', overflow: TextOverflow.ellipsis)),
        const Icon(Icons.arrow_drop_down_rounded),
      ]),
    );
  }

  Future<void> _custom() async {
    final v = await askNumber(context,
        title: tx('Kaç dakika?'), unit: tx('dk'), initial: _medMin.toDouble());
    if (v == null || v <= 0) return;
    _medMin = v.round().clamp(1, 600);
    _medCtl.set(_medSecs);
    _medLoggedSec = 0;
  }

  /// Frekans sesi seçimi: liste, ses seviyesi ve "Sadece dinle" (seans başlatmadan)
  Future<void> _freqMenu() async {
    final p = palOf(context);
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: p.card,
      builder: (ctx) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.8,
        maxChildSize: 0.95,
        builder: (ctx, sc) => ListenableBuilder(
          listenable: _freq,
          builder: (ctx, _) => Column(
            children: [
              Expanded(
                child: ListView(
                  controller: sc,
                  padding: const EdgeInsets.only(top: 8),
                  children: [
                    ListTile(
                      leading: const Icon(Icons.volume_off_rounded),
                      title: Text(tx('Frekans sesi yok')),
                      trailing: _freq.sel.isEmpty ? Icon(Icons.check_rounded, color: p.accent) : null,
                      onTap: () => _freq.select(''),
                    ),
                    for (var fi = 0; fi < _freqList.length; fi++) ...[
                      if (fi == 0 || _freqGroup(_freqList[fi].$1) != _freqGroup(_freqList[fi - 1].$1))
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 14, 16, 4),
                          child: Text(tx(_freqGroup(_freqList[fi].$1)),
                              style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w800,
                                  color: p.accent)),
                        ),
                      ListTile(
                        dense: true,
                        leading: Icon(_freqIcon(_freqList[fi].$1), color: p.soft),
                        title: Text(tx(_freqList[fi].$2)),
                        // 1.25.85: önce AMAÇ (ne işe yarar), altında eski kısa not
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (_freqPurpose(_freqList[fi].$1).isNotEmpty)
                              Text(_freqPurpose(_freqList[fi].$1),
                                  style: TextStyle(
                                      color: p.ink,
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w600)),
                            Text(tx(_freqList[fi].$3)),
                          ],
                        ),
                        isThreeLine: _freqPurpose(_freqList[fi].$1).isNotEmpty,
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (_freq.sel == _freqList[fi].$1)
                              Icon(Icons.check_rounded, color: p.accent),
                            IconButton(
                              visualDensity: VisualDensity.compact,
                              tooltip: tx('Amaç ve bilgi'),
                              icon: Icon(Icons.info_outline_rounded, color: p.soft),
                              onPressed: () => _freqInfoDialog(
                                  context, _freqList[fi].$1, _freqList[fi].$2),
                            ),
                          ],
                        ),
                        onTap: () => _freq.select(_freqList[fi].$1),
                      ),
                    ],
                  ],
                ),
              ),
              SwitchListTile(
                dense: true,
                contentPadding: const EdgeInsets.symmetric(horizontal: 16),
                title: Text(tx('Kesintisiz döngü')),
                subtitle: Text(tx('Ses baştan başlarken duraksamaz. Ses gelmezse ya da bozuksa kapat.')),
                value: _freq.gapless,
                onChanged: _freq.setGapless,
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
                child: Row(children: [
                  Icon(Icons.volume_down_rounded, color: p.soft),
                  Expanded(
                    child: Slider(
                      value: _freq.vol,
                      min: 0.05,
                      max: 1.0,
                      onChanged: _freq.setVol,
                    ),
                  ),
                  Icon(Icons.volume_up_rounded, color: p.soft),
                ]),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 4),
                child: Text(
                  tx('Rahatlama amaçlıdır; sağlık iddiası yoktur. Binaural ritimler için kulaklık kullan.'),
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 11.5, color: p.soft, height: 1.3),
                ),
              ),
              SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
                  child: SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: _freq.sel.isEmpty
                          ? null
                          : (_freq.playing ? _freq.stop : _freq.play),
                      icon: Icon(_freq.playing ? Icons.stop_rounded : Icons.play_arrow_rounded),
                      label: Text(_freq.playing ? tx('Durdur') : tx('Sadece frekans dinle')),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _soundMenu() async {
    final p = palOf(context);
    final pick = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: p.card,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.podcasts_rounded),
              title: Text(tx('Podcast\'lerimden')),
              onTap: () => Navigator.pop(ctx, 'pod'),
            ),
            ListTile(
              leading: const Icon(Icons.cloud_queue_rounded),
              title: Text(tx('Online müzik')),
              onTap: () => Navigator.pop(ctx, 'online'),
            ),
            ListTile(
              leading: const Icon(Icons.audio_file_outlined),
              title: Text(tx('Dosyadan seç')),
              onTap: () => Navigator.pop(ctx, 'file'),
            ),
            ListTile(
              leading: const Icon(Icons.volume_off_rounded),
              title: Text(tx('Sesi kapat')),
              onTap: () => Navigator.pop(ctx, 'off'),
            ),
          ],
        ),
      ),
    );
    if (pick == null || !mounted) return;
    if (pick == 'off') {
      await _medEndSound();
    } else if (pick == 'file') {
      await _pickFile();
    } else if (pick == 'online') {
      await _pickOnline();
    } else {
      await _pickPod();
    }
  }

  Future<void> _pickFile() async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      final res = await FilePicker.platform.pickFiles(type: FileType.audio);
      final f = res?.files.isEmpty ?? true ? null : res!.files.first;
      final path = f?.path;
      if (f == null || path == null) return;
      await media.playVoice(path, 'med_${f.name}', f.name);
      await media.player.setLoopMode(LoopMode.one);
    } catch (e) {
      messenger.showSnackBar(
          SnackBar(content: Text(tx('Ses seçilemedi: {0}', ['$e']))));
    }
  }

  Future<void> _pickOnline() async {
    final p = palOf(context);
    await Navigator.of(context).push(_route(AmbScaffold(kind: 'tools', 
      backgroundColor: ambBg(p),
      appBar: AppBar(title: Text(tx('Online müzik'))),
      body: const OnlineTab(),
    )));
    if (!mounted) return;
    // Sayaç çalışmıyorsa seçilen müzik bekletilsin
    if (!_medCtl.running && media.isOnline) media.player.pause();
  }

  Future<void> _pickPod() async {
    final pods = store.podcasts;
    if (pods.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(tx('Podcast listen boş.'))));
      return;
    }
    final p = palOf(context);
    final pd = await showModalBottomSheet<Podcast>(
      context: context,
      backgroundColor: p.card,
      isScrollControlled: true,
      builder: (ctx) => SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(
              maxHeight: MediaQuery.of(ctx).size.height * 0.7),
          child: ListView(
            shrinkWrap: true,
            children: [
              for (final x in pods)
                ListTile(
                  leading: const Icon(Icons.podcasts_rounded),
                  title: Text(x.title,
                      maxLines: 1, overflow: TextOverflow.ellipsis),
                  onTap: () => Navigator.pop(ctx, x),
                ),
            ],
          ),
        ),
      ),
    );
    if (pd == null || !mounted) return;
    await Navigator.of(context).push(_route(_EpPickPage(pd)));
    if (!mounted) return;
    // Sayaç çalışmıyorsa seçilen bölüm bekletilsin
    if (!_medCtl.running && media.nowId != null && media.isPod) {
      media.player.pause();
    }
  }

  /// Arka plan sesi çalarken görünen oynatıcı: ilerleme, 10 sn geri/ileri, oynat/duraklat
  Widget _playerCard(Pal p, Color tone) {
    return ListenableBuilder(
      listenable: media,
      builder: (context, _) {
        final has = _medHasSound;
        return Container(
          padding: const EdgeInsets.fromLTRB(14, 8, 6, 6),
          decoration: BoxDecoration(
              color: tone.withOpacity(0.12),
              borderRadius: BorderRadius.circular(18)),
          child: Column(
            children: [
              Row(
                children: [
                  Icon(Icons.music_note_rounded, color: tone),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(has ? media.nowTitle : tx('Ses yok'),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                            color: p.ink, fontWeight: FontWeight.w600)),
                  ),
                  if (has)
                    IconButton(
                        tooltip: tx('Sesi kapat'),
                        onPressed: _medEndSound,
                        icon: const Icon(Icons.close_rounded)),
                  TextButton(onPressed: _soundMenu, child: Text(tx('Ses'))),
                ],
              ),
              if (has) ...[
                StreamBuilder<Duration>(
                  stream: media.player.positionStream,
                  builder: (context, snap) {
                    final pos = snap.data ?? Duration.zero;
                    final dur = media.player.duration ?? Duration.zero;
                    final maxMs = dur.inMilliseconds.toDouble();
                    final v =
                        pos.inMilliseconds.clamp(0, dur.inMilliseconds).toDouble();
                    return Row(
                      children: [
                        Text(mmss(pos),
                            style: TextStyle(color: p.soft, fontSize: 12)),
                        Expanded(
                          child: Slider(
                            value: v,
                            max: maxMs > 0 ? maxMs : 1,
                            onChanged: maxMs > 0
                                ? (x) => media.player
                                    .seek(Duration(milliseconds: x.round()))
                                : null,
                          ),
                        ),
                        Text(mmss(dur),
                            style: TextStyle(color: p.soft, fontSize: 12)),
                      ],
                    );
                  },
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    IconButton(
                        tooltip: tx('10 sn geri'),
                        onPressed: () => media.skipBy(-10),
                        icon: const Icon(Icons.replay_10_rounded, size: 32)),
                    media.loading
                        ? const Padding(
                            padding: EdgeInsets.all(12),
                            child: SizedBox(
                                width: 28,
                                height: 28,
                                child:
                                    CircularProgressIndicator(strokeWidth: 3)),
                          )
                        : IconButton(
                            tooltip:
                                media.playing ? tx('Duraklat') : tx('Çal'),
                            onPressed: media.toggle,
                            icon: Icon(
                                media.playing
                                    ? Icons.pause_circle_filled_rounded
                                    : Icons.play_circle_fill_rounded,
                                size: 48)),
                    IconButton(
                        tooltip: tx('10 sn ileri'),
                        onPressed: () => media.skipBy(10),
                        icon: const Icon(Icons.forward_10_rounded, size: 32)),
                  ],
                ),
              ],
            ],
          ),
        );
      },
    );
  }

  Future<void> _editNote(MedSession m) async {
    final v = await askText(context, tx('Not'), initial: m.note);
    if (v != null) store.setMedNote(m.id, v);
  }

  void _deleteSession(MedSession m) {
    store.deleteMed(m.id);
    showUndo(context, tx('Kayıt silindi'), () => store.restoreMed(m));
  }

  @override
  Widget build(BuildContext context) {
    final p = palOf(context);
    final tone = _medCols[_medColorI];
    final c = _medCtl;
    final running = c.running;
    final idle = c.idle;
    final elapsedSec = c.total - c.left;
    final unlimited = _medMin == 0; // Süresiz: saat geriye değil ileri sayar
    final guide = _medGuides[(elapsedSec ~/ 12) % _medGuides.length];
    final canLog = !running && elapsedSec >= 30 && elapsedSec >= _medLoggedSec + 30;
    return _page(
      context,
      tx('Meditasyon ve nefes'),
      tone: tone,
      ListenableBuilder(
        listenable: store,
        builder: (context, _) {
          // nefes düzenine göre 0 → 1 → 0 (al: büyür, tut: dolu, ver: küçülür)
          final (ph, f) = running ? _phaseNow() : (0, 0.0);
          final v = running ? _scaleOf(ph, f) : 0.0;
          final timeStr = _clock(unlimited ? elapsedSec : c.left);

          // 1.25.88: seans sürerken tam ekran stil + ortada daire; süre ekranın altında
          if (running) {
            return GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: _pause,
              onLongPress: _resetHold,
              child: AnimatedBuilder(
                animation: _br,
                builder: (_, __) {
                  final (ph2, f2) = _phaseNow();
                  final v2 = _scaleOf(ph2, f2);
                  return Stack(
                    children: [
                      Positioned.fill(
                        child: CustomPaint(
                            painter: _WavePainter(
                                _medStyle, v2, tone, _loopSw.elapsedMilliseconds)),
                      ),
                      Center(child: _core(tone, v2, ph2, true)),
                      Positioned(
                        left: 0,
                        right: 0,
                        bottom: 28,
                        child: Center(
                          child: Text(timeStr,
                              style: const TextStyle(
                                  fontSize: 40,
                                  fontWeight: FontWeight.w300,
                                  color: Colors.white70,
                                  fontFeatures: [FontFeature.tabularFigures()])),
                        ),
                      ),
                    ],
                  );
                },
              ),
            );
          }

          // seçili olanlar (üst sembollerin altında sıralanır)
          final sel = <String>[
            '${tx('Nefes')}: ${_pat.name}',
            if (store.medSound) tx('Ses'),
            if (store.medVibe) tx('Titreşim'),
            if (_freq.sel.isNotEmpty) _freq.label(_freq.sel),
            if (_medHasSound) tx('Müzik'),
          ];
          Widget sym(IconData ic, bool on, VoidCallback f, String tip) => IconButton(
                tooltip: tip,
                onPressed: f,
                iconSize: 26,
                style: IconButton.styleFrom(
                    backgroundColor: on ? tone.withOpacity(0.22) : null),
                icon: Icon(ic, color: on ? tone : p.soft),
              );
          return LayoutBuilder(
            builder: (context, cs) => SingleChildScrollView(
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: cs.maxHeight),
                child: IntrinsicHeight(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                    child: Column(
                      children: [
                        // üst: zaman / süre
                        if (idle)
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              IconButton.filledTonal(
                                onPressed: _medMin > 0 ? () => _setDur(_medMin - 1) : null,
                                icon: const Icon(Icons.remove_rounded),
                              ),
                              SizedBox(
                                width: 96,
                                child: TextField(
                                  controller: _durCtl,
                                  textAlign: TextAlign.center,
                                  keyboardType: TextInputType.number,
                                  inputFormatters: [
                                    FilteringTextInputFormatter.digitsOnly,
                                    LengthLimitingTextInputFormatter(3),
                                  ],
                                  style: const TextStyle(
                                      fontSize: 30, fontWeight: FontWeight.w300),
                                  decoration: InputDecoration(
                                    isDense: true,
                                    suffixText: tx('dk'),
                                    helperText: _medMin == 0 ? tx('Süresiz') : null,
                                    border: InputBorder.none,
                                  ),
                                  onChanged: (t) {
                                    final n = int.tryParse(t);
                                    if (n != null) _setDur(n, fromField: true);
                                  },
                                ),
                              ),
                              IconButton.filledTonal(
                                onPressed: _medMin < 600 ? () => _setDur(_medMin + 1) : null,
                                icon: const Icon(Icons.add_rounded),
                              ),
                            ],
                          )
                        else
                          Text(timeStr,
                              style: TextStyle(
                                  fontSize: 40,
                                  fontWeight: FontWeight.w300,
                                  color: p.ink,
                                  fontFeatures: const [FontFeature.tabularFigures()])),
                        const SizedBox(height: 6),
                        // yalnız semboller; seçili olan renklenir
                        ListenableBuilder(
                          listenable: _freq,
                          builder: (context, _) => Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              sym(Icons.air_rounded, true, _patMenu, tx('Nefes')),
                              sym(Icons.volume_up_rounded, store.medSound,
                                  () => store.setMedSound(!store.medSound), tx('Ses')),
                              sym(Icons.vibration_rounded, store.medVibe,
                                  () => store.setMedVibe(!store.medVibe), tx('Titreşim')),
                              sym(Icons.graphic_eq_rounded, _freq.sel.isNotEmpty,
                                  _freqMenu, tx('Hz')),
                              sym(Icons.music_note_rounded, _medHasSound, _soundMenu,
                                  tx('Müzik')),
                            ],
                          ),
                        ),
                        // seçilenler hemen altında sıralanır
                        ListenableBuilder(
                          listenable: _freq,
                          builder: (context, _) => Wrap(
                            spacing: 12,
                            alignment: WrapAlignment.center,
                            children: [
                              for (final s in [
                                '${tx('Nefes')}: ${_pat.name}',
                                if (store.medSound) tx('Ses'),
                                if (store.medVibe) tx('Titreşim'),
                                if (_freq.sel.isNotEmpty) _freq.label(_freq.sel),
                                if (_medHasSound) tx('Müzik'),
                              ])
                                Text(s, style: TextStyle(fontSize: 12.5, color: p.soft)),
                            ],
                          ),
                        ),
                        if (_medHasSound) ...[
                          const SizedBox(height: 8),
                          _playerCard(p, tone),
                        ],
                        // daire sayfanın ortasında: dokun = başlat / durdur, uzun bas = sıfırla
                        Expanded(
                          child: Center(
                            child: ListenableBuilder(
                              listenable: _freq,
                              builder: (context, _) => GestureDetector(
                                onTap: _start,
                                onLongPress: _resetHold,
                                child: _core(tone, 0, 0, false),
                              ),
                            ),
                          ),
                        ),
                        if (!idle)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 6),
                            child: Text(tx('Dokun: devam · Uzun bas: sıfırla'),
                                style: TextStyle(fontSize: 12, color: p.soft)),
                          ),
                        // stil ve renk (daireye basınca tam ekranda uygulanır)
                        Wrap(
                          spacing: 6,
                          alignment: WrapAlignment.center,
                          children: [
                            for (var i = 0; i < _medStyles.length; i++)
                              ChoiceChip(
                                visualDensity: VisualDensity.compact,
                                label: Text(tx(_medStyles[i]),
                                    style: const TextStyle(fontSize: 12)),
                                selected: _medStyle == i,
                                onSelected: (_) {
                                  store.setProf('medStyle', '$i');
                                  setState(() {});
                                },
                              ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            for (var i = 0; i < _medCols.length; i++)
                              GestureDetector(
                                onTap: () {
                                  store.setProf('medColor', '$i');
                                  setState(() {});
                                },
                                child: Container(
                                  width: 30,
                                  height: 30,
                                  margin: const EdgeInsets.symmetric(horizontal: 4),
                                  decoration: BoxDecoration(
                                    color: _medCols[i],
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                        color: _medColorI == i ? p.ink : Colors.transparent,
                                        width: 2.5),
                                  ),
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        if (canLog)
                          _bigBtn(tx('Kayda ekle'), Icons.bookmark_add_outlined, _logNow,
                              filled: false),
                        if (_elapsedMin >= 0.5) ...[
                          const SizedBox(height: 10),
                          _bigBtn(tx('Rutine kaydet'), Icons.add_task_rounded, _save),
                        ],
                        const SizedBox(height: 8),
                        _medHistory(p, tone),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  static const _medStyles = ['Göl', 'Aura', 'Yağmur', 'Akış'];
  static const _medCols = <Color>[
    Color(0xFF8E6CEF), // mor
    Color(0xFF4F8EF7), // mavi
    Color(0xFF26A69A), // turkuaz
    Color(0xFF43A047), // yeşil
    Color(0xFFFFB300), // altın
    Color(0xFFFB8C00), // turuncu
    Color(0xFFEC407A), // pembe
    Color(0xFFEF5350), // kırmızı
  ];
  int get _medStyle => (int.tryParse(store.pStr('medStyle', '0')) ?? 0) % _medStyles.length;
  int get _medColorI => (int.tryParse(store.pStr('medColor', '0')) ?? 0) % _medCols.length;

  /// Uzun basış: seansı sıfırlar
  void _resetHold() {
    HapticFeedback.mediumImpact();
    _pause();
    _reset();
  }

  /// Seçili frekansa göre dairenin kelimesi (tek kelime, harf aralıklı)
  String _wordOf(String id) {
    const m = {
      'hz_111': 'Şifa',
      'hz_136': 'Huzur',
      'hz_174': 'Rahatlama',
      'hz_285': 'Yenilenme',
      'hz_396': 'Özgürlük',
      'hz_417': 'Dönüşüm',
      'hz_432': 'Huzur',
      'hz_480': 'Denge',
      'hz_528': 'Şifa',
      'hz_639': 'Uyum',
      'hz_741': 'Arınma',
      'hz_852': 'Sezgi',
      'hz_963': 'Bilinç',
      'bin_schumann': 'Denge',
      'bin_gamma': 'Farkındalık',
    };
    final w = m[id];
    if (w != null) return tx(w);
    if (id.startsWith('bin_d')) return tx('Dinlenme');
    if (id.startsWith('bin_t') || id == 'bin_theta') return tx('Huzur');
    if (id.startsWith('bin_a') || id == 'bin_alpha') return tx('Sakinlik');
    if (id.startsWith('bin_b') || id == 'bin_beta') return tx('Odak');
    if (id.startsWith('noise_')) return tx('Sessizlik');
    return tx('Huzur');
  }

  /// Ortadaki daire: boşta "Başlat / Devam"; seansta üstte küçük kelime (frekansa göre: Şifa, Huzur...),
  /// altında büyük nefes aşaması (Nefes al / Tut / Nefes ver)
  Widget _core(Color tone, double v, int ph, bool running) {
    final size = 150 + 70 * v;
    final phase = ph == 0 ? tx('Nefes al') : (ph == 2 ? tx('Nefes ver') : tx('Tut'));
    final word = _freq.sel.isNotEmpty ? _wordOf(_freq.sel) : '';
    final main = !running ? (_medCtl.idle ? tx('Başlat') : tx('Devam')) : phase;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(colors: [
          tone.withOpacity(0.9),
          tone.withOpacity(0.45),
        ]),
        boxShadow: [
          BoxShadow(color: tone.withOpacity(0.25 + 0.30 * v), blurRadius: 20 + 30 * v),
        ],
      ),
      alignment: Alignment.center,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (word.isNotEmpty)
            Text(word,
                style: const TextStyle(
                    fontSize: 12, letterSpacing: 4, color: Colors.white70)),
          Text(main,
              style: const TextStyle(
                  fontSize: 26, fontWeight: FontWeight.w700, color: Colors.white)),
        ],
      ),
    );
  }

  /// Geçmiş seanslar: dokununca not, çöp kutusu ile sil
  Widget _medHistory(Pal p, Color tone) {
    final list = store.medLog;
    // 1.25.86: kayıtlar altta, varsayılan kapalı (sayfa sade kalsın)
    return Theme(
      data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
      child: ExpansionTile(
        tilePadding: EdgeInsets.zero,
        childrenPadding: EdgeInsets.zero,
        leading: Icon(Icons.history_rounded, color: tone),
        title: Text(tx('Meditasyon kayıtları'),
            style: TextStyle(
                fontSize: 16, fontWeight: FontWeight.w700, color: p.ink)),
        trailing: list.isNotEmpty
            ? Text(
                tx('{0} dk',
                    [fmt(list.fold<double>(0, (a, m) => a + m.minutes))]),
                style: TextStyle(color: p.soft))
            : null,
        expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
        const SizedBox(height: 4),
        if (list.isEmpty)
          Padding(
            padding: const EdgeInsets.all(12),
            child: Text(tx('Henüz kayıt yok. Biten seanslar buraya eklenir.'),
                textAlign: TextAlign.center,
                style: TextStyle(color: p.soft)),
          )
        else
          for (final m in list)
            Container(
              margin: const EdgeInsets.only(bottom: 8),
              decoration: BoxDecoration(
                color: Color.alphaBlend(
                    tone.withOpacity(p.dark ? 0.14 : 0.08), p.card),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: tone.withOpacity(0.35)),
              ),
              child: ListTile(
                onTap: () => _editNote(m),
                title: Text(
                    '${dtLabel(m.ms)}  •  ${tx('{0} dk', [fmt(m.minutes)])}',
                    style: TextStyle(
                        fontWeight: FontWeight.w600, color: p.ink)),
                subtitle: Text(
                    m.note.isEmpty ? tx('Not eklemek için dokun') : m.note,
                    style: TextStyle(
                        color: p.soft,
                        fontStyle:
                            m.note.isEmpty ? FontStyle.italic : FontStyle.normal)),
                trailing: IconButton(
                    tooltip: tx('Sil'),
                    onPressed: () => _deleteSession(m),
                    icon: const Icon(Icons.delete_outline_rounded)),
              ),
            ),
      ],
    ),
    );
  }
}

// ---------------------------------------------------------------
// KAZA NAMAZI: her vakit için kalan sayı; − ile düşer, + ile artar.
// Sayı elle de girilebilir; negatif değerler de kabul edilir.
// ---------------------------------------------------------------
class KazaPage extends StatefulWidget {
  const KazaPage({super.key});

  @override
  State<KazaPage> createState() => _KazaPageState();
}

class _KazaPageState extends State<KazaPage> {
  static const _names = ['Sabah', 'Öğle', 'İkindi', 'Akşam', 'Yatsı'];
  late final List<TextEditingController> _c;

  @override
  void initState() {
    super.initState();
    _c = [for (final v in store.kaza) TextEditingController(text: '$v')];
  }

  @override
  void dispose() {
    for (final c in _c) {
      c.dispose();
    }
    super.dispose();
  }

  void _set(int i, int v) {
    final x = v.clamp(-999999, 999999).toInt();
    store.setKaza(i, x);
    _c[i].text = '$x';
    _c[i].selection = TextSelection.collapsed(offset: _c[i].text.length);
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final p = palOf(context);
    final total = store.kaza.fold<int>(0, (a, b) => a + b);
    return _page(
      context,
      tx('Kaza namazı'),
      ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          Text(
              tx('Kılmadığın namaz sayısını gir; kıldıkça − ile düş. Eksi sayı da girilebilir.'),
              style: TextStyle(color: p.soft, height: 1.4)),
          const SizedBox(height: 14),
          for (var i = 0; i < 5; i++)
            Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.fromLTRB(14, 8, 8, 8),
              decoration: BoxDecoration(
                color: p.card,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: p.line),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(tx(_names[i]),
                        style: TextStyle(
                            color: p.ink,
                            fontWeight: FontWeight.w800,
                            fontSize: 17)),
                  ),
                  IconButton.filledTonal(
                    onPressed: () => _set(i, store.kaza[i] - 1),
                    icon: const Icon(Icons.remove_rounded),
                  ),
                  SizedBox(
                    width: 84,
                    child: TextField(
                      controller: _c[i],
                      textAlign: TextAlign.center,
                      keyboardType: const TextInputType.numberWithOptions(
                          signed: true, decimal: false),
                      inputFormatters: [
                        FilteringTextInputFormatter.allow(RegExp(r'[-0-9]')),
                        LengthLimitingTextInputFormatter(7),
                      ],
                      style: const TextStyle(
                          fontSize: 20, fontWeight: FontWeight.w800),
                      decoration: const InputDecoration(
                          border: InputBorder.none, isDense: true),
                      onChanged: (s) {
                        final v = int.tryParse(s);
                        if (v == null) return; // boş veya yalnız "-": yazılmaya devam
                        store.setKaza(i, v);
                        setState(() {});
                      },
                      onEditingComplete: () {
                        _set(i, int.tryParse(_c[i].text) ?? 0);
                        FocusScope.of(context).unfocus();
                      },
                    ),
                  ),
                  IconButton.filledTonal(
                    onPressed: () => _set(i, store.kaza[i] + 1),
                    icon: const Icon(Icons.add_rounded),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 6),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: p.accent.withOpacity(0.2),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(tx('Toplam kalan'),
                      style: TextStyle(
                          color: p.ink,
                          fontWeight: FontWeight.w800,
                          fontSize: 17)),
                ),
                Text('$total',
                    style: TextStyle(
                        color: p.ink,
                        fontWeight: FontWeight.w800,
                        fontSize: 24)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}


// ---------------------------------------------------------------
// Namaz: bugünün vakitleri ve her vakit için uyarı (aç/kapa + kaç dk önce)
// ---------------------------------------------------------------
class NamazPage extends StatelessWidget {
  const NamazPage({super.key});

  @override
  Widget build(BuildContext context) => const NamazHub();
}

/// 1.25.88: Meditasyon tam ekran stilleri: 0 Göl (taş dalgası), 1 Aura, 2 Yağmur, 3 Akış.
/// Hepsi aynı zaman kaynağından (döngü kronometresi) ve seçili renkten çizilir.
class _WavePainter extends CustomPainter {
  final int style;
  final double v; // 0..1 nefes büyüklüğü
  final Color tone;
  final int ms;
  _WavePainter(this.style, this.v, this.tone, this.ms);

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2);
    final maxR = math.sqrt(size.width * size.width + size.height * size.height) / 2;
    // tam ekran arka plan: seçili renge çalan koyu zemin
    canvas.drawRect(Offset.zero & size,
        Paint()..color = Color.alphaBlend(tone.withOpacity(0.22), const Color(0xFF0A0E1A)));
    const base = 80.0;
    switch (style) {
      case 1: // Aura: merkezden nefesle büyüyüp küçülen yumuşak ışık katmanları
        for (var i = 5; i >= 1; i--) {
          final r = base + (maxR - base) * (0.15 + 0.85 * v) * (i / 5);
          canvas.drawCircle(
              c,
              r,
              Paint()
                ..shader = RadialGradient(colors: [
                  tone.withOpacity(0.0),
                  tone.withOpacity(0.10 + 0.04 * (6 - i)),
                ], stops: const [0.45, 1.0])
                    .createShader(Rect.fromCircle(center: c, radius: r)));
        }
      case 2: // Yağmur: rastgele noktalara düşen damlalar, her biri küçük halkalar
        for (var k = 0; k < 14; k++) {
          final period = 2600 + k * 211;
          final shifted = ms + k * 397;
          final idx = shifted ~/ period;
          final t = (shifted % period) / period;
          final h = ((idx * 73856093) ^ (k * 19349663)) & 0xFFFF;
          final x = (h % 1000) / 1000 * size.width;
          final y = ((h ~/ 7) % 1000) / 1000 * size.height;
          for (var q = 0; q < 2; q++) {
            final tt = (t - q * 0.18);
            if (tt <= 0) continue;
            canvas.drawCircle(
                Offset(x, y),
                tt * 150,
                Paint()
                  ..style = PaintingStyle.stroke
                  ..strokeWidth = 1.8
                  ..color = tone.withOpacity(0.5 * (1 - tt)));
          }
        }
      case 3: // Akış: ekranda yavaşça kayan renk lekeleri (aurora)
        for (var i = 0; i < 3; i++) {
          final a = ms / 5000.0 + i * 2.1;
          final o = Offset(size.width * (0.5 + 0.38 * math.sin(a)),
              size.height * (0.5 + 0.38 * math.cos(a * 0.8 + i)));
          final hsl = HSLColor.fromColor(tone);
          final col = hsl.withHue((hsl.hue + (i - 1) * 40) % 360).toColor();
          final r = math.max(size.width, size.height) * (0.45 + 0.15 * v);
          canvas.drawCircle(
              o,
              r,
              Paint()
                ..shader = RadialGradient(colors: [
                  col.withOpacity(0.45),
                  col.withOpacity(0.0),
                ]).createShader(Rect.fromCircle(center: o, radius: r)));
        }
      default: // Göl: göle atılan taşın halkaları, merkezden dışa yayılır
        const period = 4200;
        for (var i = 0; i < 6; i++) {
          final t = ((ms + i * (period ~/ 6)) % period) / period;
          final r = base * 0.8 + (maxR - base * 0.8) * t;
          final a = math.pow(1 - t, 1.6).toDouble();
          canvas.drawCircle(
              c,
              r,
              Paint()
                ..style = PaintingStyle.stroke
                ..strokeWidth = 3.0 * (1 - t) + 1
                ..color = tone.withOpacity(0.55 * a));
          // ince ikinci halka (suyun yankısı)
          canvas.drawCircle(
              c,
              r * 0.93,
              Paint()
                ..style = PaintingStyle.stroke
                ..strokeWidth = 1
                ..color = tone.withOpacity(0.25 * a));
        }
    }
    // her stilde merkezde nefes parıltısı
    canvas.drawCircle(
        c,
        base + 60 * v,
        Paint()
          ..shader = RadialGradient(colors: [tone.withOpacity(0.35), tone.withOpacity(0.0)])
              .createShader(Rect.fromCircle(center: c, radius: base + 60 * v)));
  }

  @override
  bool shouldRepaint(_WavePainter o) => true;
}
