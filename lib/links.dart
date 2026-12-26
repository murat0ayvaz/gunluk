import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'data.dart';
import 'diary.dart';
import 'media.dart';
import 'music.dart' show musicSub;
import 'settings.dart';
import 'shortcuts.dart';
import 'strings.dart';
import 'study.dart';
import 'tools.dart';
import 'ui.dart';

// ---------------------------------------------------------------
// RUTİNE BAĞLAMA
//  Rutine uygulama içi bir yer (Ders çalışma, bir araç, Müzik/Radyo...) ya da
//  telefondaki bir uygulama bağlanır. Rutinin adına dokununca (veya hatırlatma
//  bildirimine dokununca) bağlı yer açılır.
//  Kayıt biçimi: in:study | in:study:lgs | in:tool:<araç> | in:media:<sekme> |
//                in:diary | in:shortcuts | in:settings | app:<paket>|<ad> |
//                url:<adres>  (1.25.85: bir uygulamanın içindeki belirli yere giden derin bağlantı / web adresi)
// ---------------------------------------------------------------

class LinkTarget {
  final String id;
  final String label;
  final IconData icon;
  const LinkTarget(this.id, this.label, this.icon);
}

/// Uygulama içi bağlanabilir yerler
List<LinkTarget> inAppTargets() => [
      LinkTarget('in:study', tx('Ders çalışma'), Icons.school_rounded),
      LinkTarget('in:study:lgs', '${tx('Ders çalışma')}: ${tx('LGS')}',
          Icons.menu_book_rounded),
      LinkTarget('in:study:dil', '${tx('Ders çalışma')}: ${tx('Yabancı dil')}',
          Icons.translate_rounded),
      for (final t in toolList())
        LinkTarget('in:tool:${t.$1}', '${tx('Araçlar')}: ${t.$2}', t.$3),
      LinkTarget('in:media:music', '${tx('Medya')}: ${tx('Müzik')}',
          Icons.music_note_rounded),
      LinkTarget('in:media:radio', '${tx('Medya')}: ${tx('Radyo')}',
          Icons.radio_rounded),
      LinkTarget('in:media:tv', '${tx('Medya')}: ${tx('TV')}',
          Icons.live_tv_rounded),
      LinkTarget('in:media:podcast', '${tx('Medya')}: ${tx('Podcast')}',
          Icons.podcasts_rounded),
      LinkTarget('in:media:news', '${tx('Medya')}: ${tx('Haber')}',
          Icons.newspaper_rounded),
      LinkTarget('in:media:borsa', '${tx('Medya')}: ${tx('Borsa')}',
          Icons.show_chart_rounded),
      LinkTarget('in:media:online', '${tx('Medya')}: ${tx('Online')}',
          Icons.cloud_queue_rounded),
      LinkTarget('in:diary', tx('Günlük'), Icons.menu_book_rounded),
      LinkTarget('in:shortcuts', tx('Kısayollar'), Icons.apps_rounded),
      LinkTarget('in:settings', tx('Ayarlar'), Icons.settings_outlined),
    ];

/// Bağlantının görünen adı ('' ise bağlantı yok)
String linkLabel(String link) {
  if (link.isEmpty) return '';
  if (link.startsWith('app:')) {
    final i = link.indexOf('|');
    return i < 0 ? link.substring(4) : link.substring(i + 1);
  }
  if (link.startsWith('url:')) return link.substring(4);
  for (final t in inAppTargets()) {
    if (t.id == link) return t.label;
  }
  return '';
}

IconData linkIcon(String link) {
  if (link.startsWith('in:study:subj:') || link.startsWith('in:study:topic:')) {
    return Icons.menu_book_rounded; // 1.25.100: ders / konu kısayolu
  }
  if (link.startsWith('app:')) return Icons.open_in_new_rounded;
  if (link.startsWith('url:')) return Icons.link_rounded;
  for (final t in inAppTargets()) {
    if (t.id == link) return t.icon;
  }
  return Icons.link_rounded;
}

/// Bağlı yeri açar; kapalı bölüm ya da açılamayan uygulama için kısa uyarı verir
Future<void> openLink(BuildContext context, String link) async {
  if (link.isEmpty) return;
  void warn(String m) {
    if (!context.mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(m)));
  }

  final nav = Navigator.of(context);
  if (link.startsWith('url:')) {
    // derin bağlantı (örn. uygulamaadi://kitap) ya da web adresi: ilgili uygulama açar
    try {
      final ok = await launchUrl(Uri.parse(link.substring(4)),
          mode: LaunchMode.externalApplication);
      if (!ok) warn(tx('Bağlantı açılamadı. Adresi kontrol et.'));
    } catch (_) {
      warn(tx('Bağlantı açılamadı. Adresi kontrol et.'));
    }
    return;
  }
  if (link.startsWith('app:')) {
    final rest = link.substring(4);
    final i = rest.indexOf('|');
    final pkg = i < 0 ? rest : rest.substring(0, i);
    final ok = await AppsChannel.launch(pkg);
    if (!ok) warn(tx('Uygulama açılamadı. Silinmiş olabilir.'));
    return;
  }
  final parts = link.split(':'); // in, tür, [ayrıntı]
  if (parts.length < 2) return;
  switch (parts[1]) {
    case 'study':
      if (store.appHidden('study')) return warn(tx('Bu bölüm kapalı.'));
      // 1.25.100: doğrudan ders (in:study:subj:<ders>) ya da konu (in:study:topic:<ders>:<konu>)
      if (parts.length > 3 && parts[2] == 'subj') {
        final pg = studySubjectPage(parts[3]);
        if (pg == null) return warn(tx('Bu bölüm bulunamadı.'));
        nav.push(slideFromRight(pg));
        return;
      }
      if (parts.length > 4 && parts[2] == 'topic') {
        final pg = studyTopicPage(parts[3], parts[4]);
        if (pg == null) return warn(tx('Bu bölüm bulunamadı.'));
        nav.push(slideFromRight(pg));
        return;
      }
      if (parts.length > 2) {
        if (store.appHidden('study_${parts[2]}')) {
          return warn(tx('Bu bölüm kapalı.'));
        }
        store.setStudyTab(parts[2]);
      }
      nav.push(slideFromRight(const StudyPage()));
      break;
    case 'tool':
      final id = parts.length > 2 ? parts[2] : '';
      if (store.hiddenTools.contains(id) ||
          (id == 'wallet' && store.appHidden('wallet'))) {
        return warn(tx('Bu bölüm kapalı.'));
      }
      final page = toolPageOf(id);
      if (page == null) return warn(tx('Bu bölüm bulunamadı.'));
      nav.push(slideFromRight(page));
      break;
    case 'media':
      final tab = parts.length > 2 ? parts[2] : null;
      if (store.appHidden('media') ||
          (tab != null && store.appHidden(tab))) {
        return warn(tx('Bu bölüm kapalı.'));
      }
      if (tab == 'online') musicSub.value = 1; // Online artık Müzik sekmesinin içinde
      nav.push(slideFromRight(MediaPage(initial: tab == 'online' ? 'music' : tab)));
      break;
    case 'diary':
      if (store.appHidden('diary')) return warn(tx('Bu bölüm kapalı.'));
      nav.push(MaterialPageRoute<void>(builder: (_) => const DiaryCalendarPage()));
      break;
    case 'shortcuts':
      if (store.appHidden('shortcuts')) return warn(tx('Bu bölüm kapalı.'));
      nav.push(slideFromRight(const ShortcutsPage()));
      break;
    case 'settings':
      nav.push(MaterialPageRoute<void>(builder: (_) => const SettingsPage()));
      break;
  }
}

// ---------------------------------------------------------------
// 1.25.85: PROGRAM TAVSİYESİ
//  Rutinin adındaki / kategorisindeki kelimelere göre uygun yerler önerilir (ör. dini içerikli
//  rutin için Zikirmatik, Vakitler, Kaza namazı ve telefonda kurulu Sebat / Kuran / Diyanet gibi
//  uygulamalar). Öneriler "Bağla" penceresinin en üstünde "Önerilen" başlığıyla görünür.
// ---------------------------------------------------------------
String _norm(String s) => s
    .toLowerCase()
    .replaceAll('İ', 'i')
    .replaceAll('ı', 'i')
    .replaceAll('ş', 's')
    .replaceAll('ç', 'c')
    .replaceAll('ğ', 'g')
    .replaceAll('ö', 'o')
    .replaceAll('ü', 'u');

class _Hint {
  final List<String> words; // rutin adında geçen kelimeler (normalize)
  final List<String> inApp; // önerilen uygulama içi yerler
  final List<String> apps; // telefonda kurulu uygulama adında geçen kelimeler (normalize)
  const _Hint(this.words, this.inApp, this.apps);
}

const _hints = <_Hint>[
  _Hint(
      ['din', 'dua', 'zikir', 'kuran', 'kur an', 'namaz', 'ibadet', 'sebat', 'hatim', 'iman', 'tesbih', 'cuma', 'ezan', 'kaza'],
      ['in:tool:zikir', 'in:tool:namaz', 'in:tool:kaza'],
      ['sebat', 'kuran', 'diyanet', 'ezan', 'namaz', 'dua', 'mushaf', 'zikir', 'islam']),
  _Hint(['kitap', 'okuma', 'oku', 'roman', 'sayfa'], ['in:study'],
      ['sebat', 'kitap', 'kindle', 'books', 'okuma', 'storytel', 'dr', 'pdf']),
  _Hint(['meditasyon', 'nefes', 'yoga', 'rahatla', 'mindful', 'gevsem'],
      ['in:tool:meditate'], ['calm', 'headspace', 'meditasyon', 'insight']),
  _Hint(['ders', 'calis', 'odev', 'sinav', 'lgs', 'ingilizce', 'ingiliz', 'dil ', 'kelime', 'matematik'],
      ['in:study', 'in:study:lgs', 'in:study:dil', 'in:tool:pomodoro'],
      ['duolingo', 'khan', 'babbel', 'kelime', 'eba', 'morpa']),
  _Hint(['su ic', 'su ', 'water'], ['in:tool:water'], []),
  _Hint(['uyku', 'yatak', 'sleep'], ['in:tool:sleep'], ['sleep']),
  _Hint(['spor', 'kosu', 'yuru', 'antrenman', 'egzersiz', 'fitness', 'adim'],
      [], ['strava', 'fit', 'adim', 'step', 'nike', 'sport', 'run']),
  _Hint(['muzik', 'sarki', 'dinle'], ['in:media:music', 'in:media:radio'], ['spotify', 'muzik', 'music']),
  _Hint(['podcast'], ['in:media:podcast'], ['podcast']),
  _Hint(['haber', 'gazete'], ['in:media:news'], ['haber']),
  _Hint(['gunluk', 'not ', 'yaz'], ['in:diary'], ['not', 'note', 'keep']),
];

/// Rutin adı / kategorisine göre uygulama içi öneriler
List<LinkTarget> suggestInApp(String hint) {
  final h = ' ${_norm(hint)} ';
  if (h.trim().isEmpty) return const [];
  final ids = <String>[];
  for (final k in _hints) {
    if (k.words.any((w) => h.contains(w))) {
      for (final i in k.inApp) {
        if (!ids.contains(i)) ids.add(i);
      }
    }
  }
  final all = inAppTargets();
  return [
    for (final id in ids)
      for (final t in all)
        if (t.id == id) t
  ];
}

/// Rutin adına göre, telefonda kurulu uygulamalardan öneriler: (ad, paket)
Future<List<(String, String)>> suggestPhoneApps(String hint) async {
  final h = ' ${_norm(hint)} ';
  if (h.trim().isEmpty) return const [];
  final keys = <String>{};
  for (final k in _hints) {
    if (k.words.any((w) => h.contains(w))) keys.addAll(k.apps);
  }
  if (keys.isEmpty) return const [];
  final apps = await AppsChannel.list();
  return [
    for (final a in apps)
      if (keys.any((k) => _norm(a.$1).contains(k))) a
  ].take(6).toList();
}

/// "Bağlan: adres" penceresi (derin bağlantı)
Future<String?> _askUrl(BuildContext context) async {
  final c = TextEditingController();
  final r = await showDialog<String>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(tx('Bağlantı adresi')),
      content: Column(mainAxisSize: MainAxisSize.min, children: [
        TextField(
          controller: c,
          autofocus: true,
          keyboardType: TextInputType.url,
          decoration: const InputDecoration(hintText: 'uygulama://sayfa  ya da  https://...'),
        ),
        const SizedBox(height: 10),
        Text(
            tx('Bir uygulamanın içindeki belirli bir sayfayı (ör. kitap okuma) açmak için uygulamanın verdiği bağlantı adresini yaz. Bunu desteklemeyen uygulamalarda yalnız uygulama açılabilir.'),
            style: const TextStyle(fontSize: 12, height: 1.35)),
      ]),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: Text(tx('Vazgeç'))),
        FilledButton(
            onPressed: () => Navigator.pop(ctx, c.text.trim()),
            child: Text(tx('Tamam'))),
      ],
    ),
  );
  c.dispose();
  return (r == null || r.isEmpty) ? null : 'url:$r';
}

/// Bağlanacak yeri seçtirir: "Uygulama içi" listesi + "Telefon uygulaması".
/// Dönen: bağlantı metni; vazgeçilirse null.
Future<String?> pickLink(BuildContext context, {String hint = ''}) {
  final inSug = suggestInApp(hint);
  final appSug = suggestPhoneApps(hint);
  return showDialog<String>(
    context: context,
    builder: (ctx) {
      final p = palOf(ctx);
      final list = inAppTargets();
      return AlertDialog(
        title: Text(tx('Bağla')),
        content: SizedBox(
          width: double.maxFinite,
          height: 440,
          child: ListView(
            children: [
              // Önerilen: rutin adına göre (ör. dini içerik -> Zikirmatik, Sebat uygulaması)
              FutureBuilder<List<(String, String)>>(
                future: appSug,
                builder: (ctx, snap) {
                  final apps = snap.data ?? const <(String, String)>[];
                  if (inSug.isEmpty && apps.isEmpty) return const SizedBox.shrink();
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 4),
                        child: Text(tx('Önerilen'),
                            style: TextStyle(
                                color: p.accent,
                                fontSize: 12.5,
                                fontWeight: FontWeight.w800)),
                      ),
                      for (final t in inSug)
                        ListTile(
                          dense: true,
                          leading: Icon(t.icon, color: p.accent),
                          title: Text(t.label),
                          onTap: () => Navigator.pop(ctx, t.id),
                        ),
                      for (final a in apps)
                        ListTile(
                          dense: true,
                          leading: Icon(Icons.open_in_new_rounded, color: p.accent),
                          title: Text(a.$1),
                          subtitle: Text(tx('Telefondaki uygulama')),
                          onTap: () => Navigator.pop(ctx, 'app:${a.$2}|${a.$1}'),
                        ),
                      const Divider(),
                    ],
                  );
                },
              ),
              ListTile(
                dense: true,
                leading: const Icon(Icons.link_rounded),
                title: Text(tx('Uygulama içindeki bir yere bağlantı (adres)…'),
                    style: const TextStyle(fontWeight: FontWeight.w700)),
                onTap: () async {
                  final r = await _askUrl(ctx);
                  if (r != null && ctx.mounted) Navigator.pop(ctx, r);
                },
              ),
              ListTile(
                dense: true,
                leading: const Icon(Icons.phone_android_rounded),
                title: Text(tx('Telefondaki uygulama seç…'),
                    style: const TextStyle(fontWeight: FontWeight.w700)),
                onTap: () async {
                  final r = await pickPhoneApp(ctx);
                  if (r != null && ctx.mounted) {
                    Navigator.pop(ctx, 'app:${r.$2}|${r.$1}');
                  }
                },
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
                child: Text(tx('Uygulama içi'),
                    style: TextStyle(color: p.soft, fontSize: 12.5)),
              ),
              for (final t in list)
                ListTile(
                  dense: true,
                  leading: Icon(t.icon),
                  title: Text(t.label),
                  onTap: () => Navigator.pop(ctx, t.id),
                ),
            ],
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx), child: Text(tx('Kapat'))),
        ],
      );
    },
  );
}

/// 1.25.100: Sayfanın üst çubuğundaki raptiye. Dokununca: uygulamanın ana ekranına ekle/kaldır
/// ve telefonun ana ekranına kısayol ekle seçenekleri çıkar.
class LinkPin extends StatelessWidget {
  final String link; // in:... bağlantısı
  final String label;
  const LinkPin({super.key, required this.link, required this.label});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (ctx, _) {
        final on = store.linkPinOn(link);
        return IconButton(
          tooltip: tx('Ana ekrana kısayol'),
          icon: Icon(on ? Icons.push_pin_rounded : Icons.push_pin_outlined,
              color: on ? const Color(0xFF2FB38A) : null),
          onPressed: () => showModalBottomSheet<void>(
            context: ctx,
            builder: (sc) => SafeArea(
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                ListTile(
                  leading: Icon(on ? Icons.push_pin_rounded : Icons.push_pin_outlined),
                  title: Text(on ? tx('Uygulamanın ana ekranından kaldır') : tx('Uygulamanın ana ekranına ekle')),
                  onTap: () {
                    Navigator.pop(sc);
                    store.toggleLinkPin(link, label);
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.add_to_home_screen_rounded),
                  title: Text(tx('Telefonun ana ekranına ekle')),
                  subtitle: Text(label),
                  onTap: () async {
                    Navigator.pop(sc);
                    final ok = await AppsChannel.pinShortcut(label, link);
                    if (!ctx.mounted) return;
                    ScaffoldMessenger.of(ctx)
                      ..hideCurrentSnackBar()
                      ..showSnackBar(SnackBar(
                          content: Text(ok
                              ? tx('Telefon ana ekranına eklemek için onay penceresini kabul et.')
                              : tx('Bu telefon ana ekran kısayolunu desteklemiyor.'))));
                  },
                ),
              ]),
            ),
          ),
        );
      },
    );
  }
}
