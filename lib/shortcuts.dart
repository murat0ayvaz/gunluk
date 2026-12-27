import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'ambient.dart';
import 'data.dart';
import 'notify.dart';
import 'strings.dart';
import 'timing.dart' show appLaunchOf, showAppSchedule;
import 'ui.dart';

// ---------------------------------------------------------------
// KISAYOLLAR
//  - Telefondaki yüklü uygulamalardan seçtiklerin burada kısayol olur; dokununca açılır.
//  - Her uygulama için otomatik başlatma: saati gelince bildirim gelir, dokununca
//    uygulama açılır (Android, uygulamayı bildirime dokunulmadan başlatmaya izin vermez).
//  - Android tarafı: MainActivity'deki "gunluk/apps" kanalı (derleme dosyası ekler).
// ---------------------------------------------------------------

class AppsChannel {
  static const _c = MethodChannel('gunluk/apps');

  /// Telefondaki başlatılabilir uygulamalar: (ad, paket)
  static Future<List<(String, String)>> list() async {
    try {
      final r = await _c.invokeMethod<List<dynamic>>('list');
      final out = <(String, String)>[];
      for (final e in r ?? const []) {
        final m = Map<String, dynamic>.from(e as Map);
        out.add(('${m['name']}', '${m['pkg']}'));
      }
      out.sort((a, b) => a.$1.toLowerCase().compareTo(b.$1.toLowerCase()));
      return out;
    } catch (_) {
      return [];
    }
  }

  /// Dosyayı telefonun İndirilenler/GunlukYedek klasörüne yazar (Android 10+).
  /// Uygulama kaldırılsa da bu dosya silinmez. Başarılıysa true.
  static Future<bool> saveDownload(String name, Uint8List bytes) async {
    try {
      return (await _c.invokeMethod<bool>(
              'saveDownload', {'name': name, 'bytes': bytes})) ??
          false;
    } catch (_) {
      return false;
    }
  }

  /// Telefondaki uygulamanın kendi simgesi (PNG baytları); yoksa null
  static Future<Uint8List?> icon(String pkg) async {
    try {
      final r = await _c.invokeMethod<Uint8List>('icon', {'pkg': pkg});
      return r;
    } catch (_) {
      return null;
    }
  }

  /// 1.25.100: Telefonun ana ekranına bu uygulamanın içindeki bir yere kısayol ekler (Android 8+; onay penceresi çıkar).
  static Future<bool> pinShortcut(String label, String link) async {
    try {
      return (await _c.invokeMethod<bool>('pinShortcut', {'label': label, 'link': link})) ?? false;
    } catch (_) {
      return false;
    }
  }

  /// 1.25.105: ses dosyasının süresi (milisaniye); okunamazsa 0
  static Future<int> audioMs(String path) async {
    try {
      return (await _c.invokeMethod<int>('audioMs', {'path': path})) ?? 0;
    } catch (_) {
      return 0;
    }
  }

  /// 1.25.102: iki .m4a ses dosyasını (a sonra b) yeniden sıkıştırmadan [out] dosyasında birleştirir
  static Future<bool> mergeAudio(String a, String b, String out) async {
    try {
      return (await _c.invokeMethod<bool>('mergeAudio', {'a': a, 'b': b, 'out': out})) ?? false;
    } catch (_) {
      return false;
    }
  }

  /// Telefon ana ekranındaki kısayolla gelen bağlantı (bir kez okunur); yoksa null
  static Future<String?> takeLink() async {
    try {
      final r = await _c.invokeMethod<String>('takeLink');
      return (r == null || r.isEmpty) ? null : r;
    } catch (_) {
      return null;
    }
  }

  static Future<bool> launch(String pkg) async {
    try {
      return (await _c.invokeMethod<bool>('launch', {'pkg': pkg})) ?? false;
    } catch (_) {
      return false;
    }
  }
}

/// Telefondaki uygulamalardan birini seçtirir: (ad, paket); vazgeçilirse null
/// Rutine bağlamak için kullanılır: Kısayollar'a eklenmiş uygulamalar da listelenir (üstte).
Future<(String, String)?> pickPhoneApp(BuildContext context) =>
    showDialog<(String, String)>(
        context: context, builder: (_) => const _AppPicker(forLink: true));

/// Uygulamanın kendi simgesi; yüklenene dek ya da yoksa harf gösterir. Bir kez yüklenir.
final Map<String, Future<Uint8List?>> _iconCache = {};

class AppIcon extends StatelessWidget {
  final String pkg;
  final String name;
  final double size;
  const AppIcon(
      {super.key, required this.pkg, required this.name, this.size = 56});

  @override
  Widget build(BuildContext context) {
    final p = palOf(context);
    final f = _iconCache.putIfAbsent(pkg, () => AppsChannel.icon(pkg));
    return FutureBuilder<Uint8List?>(
      future: f,
      builder: (context, snap) {
        final b = snap.data;
        if (b != null) {
          return ClipRRect(
            borderRadius: BorderRadius.circular(size * 0.24),
            child: Image.memory(b,
                width: size,
                height: size,
                fit: BoxFit.cover,
                gaplessPlayback: true),
          );
        }
        return Container(
          width: size,
          height: size,
          alignment: Alignment.center,
          decoration: BoxDecoration(
              color: p.accent.withOpacity(0.25),
              borderRadius: BorderRadius.circular(size * 0.24)),
          child: Text(
              name.isEmpty ? '?' : name.characters.first.toUpperCase(),
              style: TextStyle(
                  color: p.ink,
                  fontWeight: FontWeight.w800,
                  fontSize: size * 0.4)),
        );
      },
    );
  }
}

class ShortcutsPage extends StatelessWidget {
  const ShortcutsPage({super.key});

  Future<void> _add(BuildContext context) async {
    final r = await showDialog<List<(String, String)>>(
        context: context, builder: (_) => const _AppPicker());
    if (r == null) return;
    for (final a in r) {
      store.addShortcut(a.$1, a.$2);
    }
  }

  Future<void> _open(BuildContext context, AppShortcut s) async {
    final ok = await AppsChannel.launch(s.pkg);
    if (!ok && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(tx('Uygulama açılamadı. Silinmiş olabilir.'))));
    }
  }

  Future<AppShortcut?> _choose(BuildContext context, String title) {
    return showDialog<AppShortcut>(
        context: context,
        builder: (_) => _ShortcutChooser(title: title));
  }

  Future<void> _menu(BuildContext context, String v) async {
    if (v == 'alarm') {
      final s = await _choose(context, tx('Alarm kur'));
      if (s != null && context.mounted) await showAppSchedule(context, s);
    } else if (v == 'alarms') {
      await showDialog<void>(
          context: context, builder: (_) => const _AlarmList());
    } else if (v == 'del') {
      final s = await _choose(context, tx('Kısayol sil'));
      if (s == null || !context.mounted) return;
      final ok =
          await confirmDialog(context, tx('Kısayol silinsin mi?'), s.name);
      if (ok) {
        final gone = store.removeShortcut(s.id);
        for (final g in gone) {
          await Notifier.cancelLauncher(g);
        }
      }
    }
  }

  Widget _cell(BuildContext context, int i, AppShortcut s) {
    final p = palOf(context);
    final a = appLaunchOf(s.pkg);
    Widget face(double op) => Opacity(
          opacity: op,
          child: Center(
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                AppIcon(pkg: s.pkg, name: s.name, size: 60),
                if (a != null && a.on)
                  Positioned(
                    right: -4,
                    bottom: -4,
                    child: Container(
                      padding: const EdgeInsets.all(3),
                      decoration: BoxDecoration(
                          color: p.accent,
                          shape: BoxShape.circle,
                          border: Border.all(color: p.card, width: 1.5)),
                      child: const Icon(Icons.alarm_rounded,
                          size: 12, color: Colors.white),
                    ),
                  ),
              ],
            ),
          ),
        );
    return DragTarget<int>(
      onWillAcceptWithDetails: (d) => d.data != i,
      onAcceptWithDetails: (d) => store.moveShortcut(d.data, i),
      builder: (context, cand, _) {
        final hot = cand.isNotEmpty;
        return LongPressDraggable<int>(
          data: i,
          feedback: Material(
            color: Colors.transparent,
            child: Transform.scale(
                scale: 1.15,
                child: AppIcon(pkg: s.pkg, name: s.name, size: 60)),
          ),
          childWhenDragging: face(0.25),
          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: () => _open(context, s),
            child: Container(
              decoration: hot
                  ? BoxDecoration(
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: p.accent, width: 2))
                  : null,
              child: face(1),
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = palOf(context);
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final list = store.shortcuts;
        return AmbScaffold(
          kind: 'short',
          backgroundColor: ambBg(p),
          appBar: AppBar(
            title: Text(tx('Kısayollar')),
            actions: [
              PopupMenuButton<String>(
                onSelected: (v) => _menu(context, v),
                itemBuilder: (_) => [
                  PopupMenuItem(
                      value: 'alarm', child: Text(tx('Alarm kur'))),
                  PopupMenuItem(
                      value: 'alarms', child: Text(tx('Alarmlarım'))),
                  PopupMenuItem(
                      value: 'del', child: Text(tx('Kısayol sil'))),
                ],
              ),
            ],
          ),
          floatingActionButton: FloatingActionButton(
            tooltip: tx('Uygulama ekle'),
            onPressed: () => _add(context),
            child: const Icon(Icons.add_rounded),
          ),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 90),
            children: [
              Text(
                  tx('Simgeye dokun: uygulama açılır. Uzun basıp sürükle: yeri değişir. Alarm ve silme sağ üstteki üç noktada.'),
                  style: TextStyle(color: p.soft, fontSize: 13, height: 1.4)),
              const SizedBox(height: 12),
              if (list.isEmpty)
                Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(tx('Henüz kısayol yok.'),
                      textAlign: TextAlign.center,
                      style: TextStyle(color: p.soft)),
                )
              else
                GridView.count(
                  crossAxisCount: 4,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  mainAxisSpacing: 14,
                  crossAxisSpacing: 8,
                  children: [
                    for (var i = 0; i < list.length; i++)
                      _cell(context, i, list[i]),
                  ],
                ),
            ],
          ),
        );
      },
    );
  }
}

/// Kısayol simgelerinden birini seçtirir
class _ShortcutChooser extends StatelessWidget {
  final String title;
  const _ShortcutChooser({required this.title});

  @override
  Widget build(BuildContext context) {
    final p = palOf(context);
    final list = store.shortcuts;
    return AlertDialog(
      title: Text(title),
      content: SizedBox(
        width: double.maxFinite,
        child: list.isEmpty
            ? Text(tx('Henüz kısayol yok.'), style: TextStyle(color: p.soft))
            : GridView.count(
                shrinkWrap: true,
                crossAxisCount: 4,
                mainAxisSpacing: 10,
                crossAxisSpacing: 6,
                childAspectRatio: 0.8,
                children: [
                  for (final s in list)
                    InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: () => Navigator.pop(context, s),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          AppIcon(pkg: s.pkg, name: s.name, size: 48),
                          const SizedBox(height: 4),
                          Text(s.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(color: p.ink, fontSize: 11)),
                        ],
                      ),
                    ),
                ],
              ),
      ),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(context), child: Text(tx('Kapat'))),
      ],
    );
  }
}

/// Alarmı olan kısayolların listesi: aç/kapa, saati değiştir, alarmı sil
class _AlarmList extends StatelessWidget {
  const _AlarmList();

  @override
  Widget build(BuildContext context) {
    final p = palOf(context);
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final items = [
          for (final s in store.shortcuts)
            if (appLaunchOf(s.pkg) != null) s
        ];
        return AlertDialog(
          title: Text(tx('Alarmlarım')),
          content: SizedBox(
            width: double.maxFinite,
            child: items.isEmpty
                ? Text(tx('Henüz alarm yok. Üç noktadan Alarm kur.'),
                    style: TextStyle(color: p.soft))
                : ListView(
                    shrinkWrap: true,
                    children: [
                      for (final s in items)
                        Builder(builder: (context) {
                          final a = appLaunchOf(s.pkg)!;
                          return ListTile(
                            contentPadding: EdgeInsets.zero,
                            leading:
                                AppIcon(pkg: s.pkg, name: s.name, size: 40),
                            title: Text(
                                '${a.h.toString().padLeft(2, '0')}:${a.m.toString().padLeft(2, '0')}',
                                style: TextStyle(
                                    color: p.ink,
                                    fontWeight: FontWeight.w700)),
                            subtitle: Text(s.name,
                                maxLines: 1, overflow: TextOverflow.ellipsis),
                            onTap: () => showAppSchedule(context, s),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Switch(
                                  value: a.on,
                                  onChanged: (v) async {
                                    a.on = v;
                                    store.touchLauncher();
                                    await Notifier.syncLauncher(a);
                                  },
                                ),
                                IconButton(
                                  icon: const Icon(
                                      Icons.delete_outline_rounded),
                                  onPressed: () async {
                                    store.deleteLauncher(a.id);
                                    await Notifier.cancelLauncher(a);
                                  },
                                ),
                              ],
                            ),
                          );
                        }),
                    ],
                  ),
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(context),
                child: Text(tx('Kapat'))),
          ],
        );
      },
    );
  }
}

/// Telefondaki uygulamalardan seçim (arama kutulu)
class _AppPicker extends StatefulWidget {
  final bool forLink; // true: eklenmiş kısayollar da görünür (rutine bağlama)
  const _AppPicker({this.forLink = false});

  @override
  State<_AppPicker> createState() => _AppPickerState();
}

class _AppPickerState extends State<_AppPicker> {
  List<(String, String)>? _all;
  String _q = '';
  final Set<String> _sel = {}; // çoklu seçim (paket adları)

  @override
  void initState() {
    super.initState();
    AppsChannel.list().then((l) {
      if (mounted) setState(() => _all = l);
    });
  }

  @override
  Widget build(BuildContext context) {
    final p = palOf(context);
    final all = _all;
    final q = _q.toLowerCase();
    final list = all == null
        ? <(String, String)>[]
        : [
            for (final a in all)
              if ((widget.forLink || !store.hasShortcut(a.$2)) &&
                  (q.isEmpty || a.$1.toLowerCase().contains(q)))
                a
          ];
    if (widget.forLink) {
      // Kısayollarıma eklediklerim en üstte
      list.sort((a, b) {
        final sa = store.hasShortcut(a.$2) ? 0 : 1;
        final sb = store.hasShortcut(b.$2) ? 0 : 1;
        if (sa != sb) return sa.compareTo(sb);
        return a.$1.toLowerCase().compareTo(b.$1.toLowerCase());
      });
    }
    return AlertDialog(
      title: Text(tx('Uygulama seç')),
      content: SizedBox(
        width: double.maxFinite,
        height: 420,
        child: Column(
          children: [
            TextField(
              decoration: InputDecoration(
                  prefixIcon: const Icon(Icons.search_rounded),
                  hintText: tx('Ara'),
                  isDense: true),
              onChanged: (v) => setState(() => _q = v),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: all == null
                  ? const Center(child: CircularProgressIndicator())
                  : list.isEmpty
                      ? Center(
                          child: Text(
                              all.isEmpty
                                  ? tx('Uygulama listesi alınamadı.')
                                  : tx('Uygulama bulunamadı.'),
                              style: TextStyle(color: p.soft)))
                      : ListView.builder(
                          itemCount: list.length,
                          itemBuilder: (context, i) => ListTile(
                            dense: true,
                            leading: AppIcon(
                                pkg: list[i].$2, name: list[i].$1, size: 32),
                            title: Text(list[i].$1,
                                maxLines: 1, overflow: TextOverflow.ellipsis),
                            subtitle: widget.forLink && store.hasShortcut(list[i].$2)
                                ? Text(tx('Kısayollarım'),
                                    style: TextStyle(color: p.accent, fontSize: 12))
                                : null,
                            trailing: widget.forLink
                                ? null
                                : Checkbox(
                                    value: _sel.contains(list[i].$2),
                                    onChanged: (_) => _toggle(list[i].$2)),
                            onTap: () => widget.forLink
                                ? Navigator.pop(context, list[i])
                                : _toggle(list[i].$2),
                          ),
                        ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(context), child: Text(tx('Kapat'))),
        if (!widget.forLink)
          FilledButton(
            onPressed: _sel.isEmpty
                ? null
                : () => Navigator.pop(context, [
                      for (final a in all ?? const <(String, String)>[])
                        if (_sel.contains(a.$2)) a
                    ]),
            child: Text('${tx('Ekle')} (${_sel.length})'),
          ),
      ],
    );
  }

  void _toggle(String pkg) {
    setState(() {
      if (!_sel.remove(pkg)) _sel.add(pkg);
    });
  }
}
