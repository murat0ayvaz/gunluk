import 'dart:async';
import 'dart:math' show Random, pi; // 1.25.99: pi kart çevirme animasyonu için
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'ambient.dart';
import 'data.dart';
import 'media.dart' show slideFromRight;
import 'notify.dart';
import 'reminders.dart' show dtLabel, permissionMessage;
import 'strings.dart';
import 'theme.dart' show Pal;
import 'tools.dart' show ToolPin, ToolScope;
import 'studydata.dart';
import 'studypatterns.dart';
import 'studysum.dart';
import 'ui.dart';
import 'voice.dart';

// ---------------------------------------------------------------
// DERS ÇALIŞMA
// Sekmeler: LGS / Yabancı dil. Paketler isteğe bağlı yüklenir / silinir.
// Ders -> iki bölüm:
//   Ders çalış : konular; her konuda bilgi parçaları, notlar, ses kayıtları.
//                Bilginin yanındaki "Tekrar et" düğmesi onu tekrar listesine ekler.
//   Tekrar et  : tekrar listesindeki kartlar; Biliyorum -> 1, 3, 7, 14 gün sonra.
// Haftalık çalışma programı: gün + ders + saat aralığı (isteğe bağlı hatırlatma).
// ---------------------------------------------------------------

class _Item {
  final String id; // hazır: '<konuId>#<sıra>', kullanıcı: kart kimliği
  final String topic;
  final String front;
  final String exp;
  final String ex;
  final bool builtin;
  const _Item(this.id, this.topic, this.front, this.exp, this.ex, this.builtin);
}

/// 1.25.99: İngilizce kelime / kalıp konusu mu? (ilk bakışta sadece İngilizce görünür, anlam göz simgesiyle açılır)
bool _engVocab(String topicId) {
  final i = topicId.indexOf('.');
  if (i < 0) return false;
  final sid = topicId.substring(0, i);
  if (sid != 'lgs_ing' && sid != 'dil_en') return false;
  final s = _subj(sid);
  if (s == null) return false;
  for (final t in s.topics) {
    if (t.id == topicId) {
      final n = t.name;
      return n.contains('elime') || n.contains('alıp') || n.contains('diom') || n.contains('kökleri');
    }
  }
  return false;
}

/// Örnek cümle verisi "İngilizce cümle ## Türkçesi" biçimindedir (1.25.99)
String _exEn(String ex) => ex.split(' ## ').first;
String _exTr(String ex) => ex.contains(' ## ') ? ex.split(' ## ').last : '';

StudySubjectDef? _subj(String id) {
  for (final s in studySubjects) {
    if (s.id == id) return s;
  }
  return null;
}

class _TopicRef {
  final String id;
  final String name;
  final bool custom;
  final String grp;
  const _TopicRef(this.id, this.name, this.custom, [this.grp = '']);
}

// Hazır kart setleri, ilgili ünite/konunun içine taşınır (kart kimlikleri değişmez)
const _under = <String, String>{
  'lgs_tr.0': 'lgs_tr.s8', 'lgs_tr.1': 'lgs_tr.s8',
  'lgs_tr.2': 'lgs_tr.s10', 'lgs_tr.8': 'lgs_tr.s10',
  'lgs_tr.3': 'lgs_tr.s9', 'lgs_tr.4': 'lgs_tr.s4', 'lgs_tr.5': 'lgs_tr.s4',
  'lgs_tr.6': 'lgs_tr.s4', 'lgs_tr.7': 'lgs_tr.s4', 'lgs_tr.9': 'lgs_tr.s11',
  'lgs_mat.0': 'lgs_mat.s1', 'lgs_mat.1': 'lgs_mat.s5',
  'lgs_mat.2': 'lgs_mat.s7', 'lgs_mat.3': 'lgs_mat.s4',
  'lgs_fen.0': 'lgs_fen.s0', 'lgs_fen.1': 'lgs_fen.s1',
  'lgs_fen.2': 'lgs_fen.s2', 'lgs_fen.3': 'lgs_fen.s3',
  'lgs_fen.4': 'lgs_fen.s6',
  'lgs_ink.2': 'lgs_ink.s3',
  'lgs_din.0': 'lgs_din.s0', 'lgs_din.1': 'lgs_din.s3', 'lgs_din.2': 'lgs_din.s2',
  'lgs_ing.3': 'lgs_ing.s1', 'lgs_ing.4': 'lgs_ing.s1',
  'lgs_ing.5': 'lgs_ing.s2', 'lgs_ing.6': 'lgs_ing.s2',
  'lgs_ing.7': 'lgs_ing.s3', 'lgs_ing.8': 'lgs_ing.s3',
  'lgs_ing.9': 'lgs_ing.s4', 'lgs_ing.10': 'lgs_ing.s4',
  'lgs_ing.11': 'lgs_ing.s5', 'lgs_ing.12': 'lgs_ing.s5',
  'lgs_ing.13': 'lgs_ing.s6', 'lgs_ing.14': 'lgs_ing.s6',
  'lgs_ing.15': 'lgs_ing.s7', 'lgs_ing.16': 'lgs_ing.s7',
  'lgs_ing.17': 'lgs_ing.s8', 'lgs_ing.18': 'lgs_ing.s8',
  'lgs_ing.19': 'lgs_ing.s9', 'lgs_ing.20': 'lgs_ing.s9',
  'lgs_ing.21': 'lgs_ing.s10', 'lgs_ing.22': 'lgs_ing.s10',
};

// Taşınmayan kart setlerinin grubu
const _cardGrp = <String, String>{
  'lgs_ink.0': 'Genel tekrar', 'lgs_ink.1': 'Genel tekrar',
  'lgs_ing.0': 'Genel tekrar', 'lgs_ing.1': 'Gramer ve kalıplar',
  'lgs_ing.2': 'Gramer ve kalıplar',
  'lgs_ing.23': 'LGS sınav dili', 'lgs_ing.24': 'LGS sınav dili',
  'dil_en.0': 'Kelime ve deyimler', 'dil_en.3': 'Kelime ve deyimler',
  'dil_en.1': 'Gramer ve kalıplar', 'dil_en.2': 'Gramer ve kalıplar',
  'dil_en.4': 'Gramer ve kalıplar', 'dil_en.5': 'Gramer ve kalıplar',
  'dil_en.6': 'Gramer ve kalıplar', 'dil_en.7': 'Gramer ve kalıplar',
  'dil_en.8': 'Gramer ve kalıplar', 'dil_en.9': 'Gramer ve kalıplar',
};

List<String> _underOf(String sumId) =>
    [for (final e in _under.entries) if (e.value == sumId) e.key];

bool _isSum(String topicId) {
  final i = topicId.indexOf('.');
  return i > 0 && topicId.startsWith('s', i + 1);
}

List<_TopicRef> _topicsOf(StudySubjectDef s) {
  final raw = <_TopicRef>[
    for (final t in studySummaries)
      if (t.subj == s.id ||
          (s.id == 'dil_en' &&
              t.subj == 'lgs_ing' &&
              (t.grp == 'Gramer ve kalıplar' ||
                  t.grp.startsWith('Okuma'))))
        _TopicRef(t.id, t.name, false, t.grp),
    for (final t in s.topics)
      if (!_under.containsKey(t.id))
        _TopicRef(t.id, t.name, false, _cardGrp[t.id] ?? 'Diğer'),
  ];
  // gruplar ilk görüldükleri sırayla; grup içinde özgün sıra korunur
  final order = <String>[];
  for (final r in raw) {
    if (!order.contains(r.grp)) order.add(r.grp);
  }
  final out = <_TopicRef>[
    for (final g in order)
      for (final r in raw)
        if (r.grp == g) r,
  ];
  for (final t in store.studyTopics) {
    if (t.subj == s.id) out.add(_TopicRef(t.id, t.name, true, 'Kendi konuların'));
  }
  return out;
}

List<_Item> _itemsOf(String topicId) {
  final out = <_Item>[];
  if (!topicId.startsWith('u:')) {
    if (_isSum(topicId)) {
      for (final t in studySummaries) {
        if (t.id != topicId) continue;
        for (var i = 0; i < t.pieces.length; i++) {
          final id = '$topicId#$i';
          if (store.studyHid.contains(id)) continue;
          out.add(_Item(id, topicId, t.pieces[i][0], t.pieces[i][1], '', true));
        }
      }
      for (final cid in _underOf(topicId)) {
        final s = _subj(cid.split('.').first);
        if (s == null) continue;
        for (final t in s.topics) {
          if (t.id != cid) continue;
          for (var i = 0; i < t.cards.length; i++) {
            final id = '$cid#$i';
            if (store.studyHid.contains(id)) continue;
            final c = t.cards[i];
            out.add(_Item(id, cid, c[0], c[1], c[2], true));
          }
        }
      }
    } else {
      final s = _subj(topicId.split('.').first);
      if (s != null) {
        for (final t in s.topics) {
          if (t.id != topicId) continue;
          for (var i = 0; i < t.cards.length; i++) {
            final id = '$topicId#$i';
            if (store.studyHid.contains(id)) continue;
            final c = t.cards[i];
            out.add(_Item(id, topicId, c[0], c[1], c[2], true));
          }
        }
      }
    }
  }
  for (final c in store.studyCards) {
    if (c.topic == topicId) {
      out.add(_Item(c.id, topicId, c.front, c.exp, c.ex, false));
    }
  }
  return out;
}

List<_Item> _itemsOfSubject(StudySubjectDef s) =>
    [for (final t in _topicsOf(s)) ..._itemsOf(t.id)];

/// Tekrar listesinde mi? Kendi kartların her zaman listededir.
bool _inRev(_Item i) => !i.builtin || store.studyInRev(i.id);

List<_Item> _revOf(StudySubjectDef s) =>
    _itemsOfSubject(s).where(_inRev).toList();

int _dueCount(List<_Item> l) => l.where((i) => store.studyIsDue(i.id)).length;

String _groupName(String g) => g == 'dil' ? tx('Yabancı dil') : tx('LGS');

// ---------------------------------------------------------------
// Ana sayfa: sekmeler ve dersler
// ---------------------------------------------------------------
class StudyPage extends StatefulWidget {
  const StudyPage({super.key});

  @override
  State<StudyPage> createState() => _StudyPageState();
}

class _StudyPageState extends State<StudyPage> {
  bool _asking = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _maybeAsk());
  }

  /// Ayarlar > Uygulamalar'da açık olan bölümler
  List<String> get _tabs => [
        for (final t in const ['lgs', 'dil'])
          if (!store.appHidden('study_$t')) t
      ];

  String get _tab {
    // 1.25.94: 'rec' = "Not ve ders kayıtları" sekmesi (tüm derslerin not ve ses kayıtları)
    if (store.studyTab == 'rec') return 'rec';
    final want = store.studyTab == 'dil' ? 'dil' : 'lgs';
    final v = _tabs;
    if (v.isEmpty || v.contains(want)) return want;
    return v.first;
  }

  Future<void> _maybeAsk() async {
    if (!mounted || _asking || _tabs.isEmpty) return;
    final g = _tab;
    if (g == 'rec') return;
    if (store.studyAsked.contains(g)) return;
    _asking = true;
    final yes = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        title: Text(tx('{0} paketini yükleyelim mi?', [_groupName(g)])),
        content: Text(tx(
            'Konu özetleri ve kartlar yüklenir. İstediğin zaman dersleri silebilir ya da paketi yeniden yükleyebilirsin. Kendi kartların, notların ve ses kayıtların silinmez.')),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(tx('Şimdi değil'))),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(tx('Yükle'))),
        ],
      ),
    );
    _asking = false;
    store.studyAsk(g);
    if (yes == true) {
      store.studyInstall(
          studySubjects.where((s) => s.group == g).map((s) => s.id));
    }
  }

  void _setTab(String t) {
    store.setStudyTab(t);
    WidgetsBinding.instance.addPostFrameCallback((_) => _maybeAsk());
  }

  Future<void> _deletePackage() async {
    final g = _tab;
    final ok = await confirmDialog(
        context,
        tx('{0} paketi silinsin mi?', [_groupName(g)]),
        tx('Hazır dersler kaldırılır. Kendi kartların, notların ve ses kayıtların silinmez. İstediğin zaman yeniden yükleyebilirsin.'),
        okLabel: tx('Sil'));
    if (ok) {
      store.studyUninstall(
          studySubjects.where((s) => s.group == g).map((s) => s.id));
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final p = palOf(context);
        final tabs = _tabs;
        if (tabs.isEmpty) {
          return AmbScaffold(kind: 'study', 
            backgroundColor: ambBg(p),
            appBar: AppBar(title: Text(tx('Ders çalışma'))),
            body: Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Text(
                    tx('Tüm bölümler Ayarlar > Uygulamalar bölümünden kapatılmış.'),
                    textAlign: TextAlign.center,
                    style: TextStyle(color: p.soft, height: 1.4)),
              ),
            ),
          );
        }
        final tab = _tab;
        final all = studySubjects.where((s) => s.group == tab).toList();
        final list = all.where((s) => store.studyPk.contains(s.id)).toList();
        final missing = all.where((s) => !store.studyPk.contains(s.id)).toList();
        return AmbScaffold(kind: 'study', 
          backgroundColor: ambBg(p),
          appBar: AppBar(
            title: Text(tx('Ders çalışma')),
            actions: [
              PopupMenuButton<String>(
                onSelected: (v) {
                  if (v == 'del') _deletePackage();
                  if (v == 'inst') {
                    store.studyInstall(all.map((s) => s.id));
                  }
                },
                itemBuilder: (_) => [
                  if (missing.isNotEmpty)
                    PopupMenuItem(
                        value: 'inst',
                        child: Text(tx('{0} paketini yükle', [_groupName(tab)]))),
                  if (list.isNotEmpty)
                    PopupMenuItem(
                        value: 'del',
                        child: Text(tx('{0} paketini sil', [_groupName(tab)]))),
                ],
              ),
            ],
          ),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            children: [
              SegmentedButton<String>(
                segments: [
                  for (final t in tabs)
                    ButtonSegment(
                        value: t,
                        label: Text(t == 'lgs' ? tx('LGS') : tx('Yabancı dil'))),
                  ButtonSegment(value: 'rec', label: Text(tx('Not ve kayıtlar'))),
                ],
                selected: {tab},
                showSelectedIcon: false,
                onSelectionChanged: (s) => _setTab(s.first),
              ),
              const SizedBox(height: 10),
              if (tab == 'rec') const _AllNotes() else ...[
              _planCard(context, p),
              const SizedBox(height: 10),
              for (final s in list) _subjectCard(context, p, s),
              if (missing.isNotEmpty) ...[
                const SizedBox(height: 6),
                if (list.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    child: Text(
                        tx('{0} paketi yüklü değil.', [_groupName(tab)]),
                        textAlign: TextAlign.center,
                        style: TextStyle(color: p.soft)),
                  ),
                for (final s in missing)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: OutlinedButton.icon(
                      onPressed: () => store.studyInstall([s.id]),
                      icon: const Icon(Icons.download_rounded, size: 18),
                      label: Text(tx('{0} dersini yükle', [s.name])),
                    ),
                  ),
                if (missing.length > 1)
                  FilledButton.icon(
                    onPressed: () => store.studyInstall(all.map((s) => s.id)),
                    icon: const Icon(Icons.download_done_rounded),
                    label: Text(tx('{0} paketini yükle', [_groupName(tab)])),
                  ),
              ],
              const SizedBox(height: 12),
              Text(
                tx('Hazır içerikler yardımcı notlardır; kaynaklarla tek tek doğrulanmamıştır. Düzenleyebilir, silebilir ve kendi kartlarını ekleyebilirsin.'),
                style: TextStyle(color: p.soft, fontSize: 12, height: 1.4),
              ),
              ],
            ],
          ),
        );
      },
    );
  }

  Widget _planCard(BuildContext context, Pal p) {
    final n = store.studyPlanOf(store.studyProg.id).length;
    return Material(
      color: p.card,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => Navigator.of(context).push(slideFromRight(const StudyPlanPage(viewOnly: true))),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: p.line),
          ),
          child: Row(
            children: [
              CircleAvatar(
                backgroundColor: p.accent.withOpacity(0.15),
                child: Icon(Icons.calendar_month_rounded, color: p.accent),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(tx('Haftalık çalışma programı'),
                        style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: p.ink)),
                    const SizedBox(height: 2),
                    Text(
                        store.studyProgs.length > 1
                            ? '${store.studyProg.name} • ${tx('{0} ders saati', ['$n'])}'
                            : tx('{0} ders saati', ['$n']),
                        style: TextStyle(color: p.soft, fontSize: 12.5)),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right_rounded),
            ],
          ),
        ),
      ),
    );
  }

  Widget _subjectCard(BuildContext context, Pal p, StudySubjectDef s) {
    final rev = _revOf(s);
    final due = _dueCount(rev);
    final topics = _topicsOf(s).length;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: p.card,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () =>
              Navigator.of(context).push(slideFromRight(_SubjectPage(s.id))),
          child: Container(
            padding: const EdgeInsets.fromLTRB(14, 14, 4, 14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: p.line),
            ),
            child: Row(
              children: [
                CircleAvatar(
                  backgroundColor: p.accent.withOpacity(0.15),
                  child: Icon(
                      s.group == 'dil'
                          ? Icons.translate_rounded
                          : Icons.menu_book_rounded,
                      color: p.accent),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(s.name,
                          style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              color: p.ink)),
                      const SizedBox(height: 2),
                      Text(
                          tx('{0} konu • {1} tekrar bekliyor',
                              ['$topics', '$due']),
                          style: TextStyle(color: p.soft, fontSize: 12.5)),
                    ],
                  ),
                ),
                PopupMenuButton<String>(
                  onSelected: (v) async {
                    final ok = await confirmDialog(
                        context,
                        tx('{0} dersi silinsin mi?', [s.name]),
                        tx('Hazır konular kaldırılır. Kendi kartların, notların ve ses kayıtların silinmez. İstediğin zaman yeniden yükleyebilirsin.'),
                        okLabel: tx('Sil'));
                    if (ok) store.studyUninstall([s.id]);
                  },
                  itemBuilder: (_) => [
                    PopupMenuItem(value: 'del', child: Text(tx('Dersi sil'))),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------
// Ders: iki başlık (Ders çalış / Tekrar et)
// ---------------------------------------------------------------
class _SubjectPage extends StatelessWidget {
  final String sid;
  const _SubjectPage(this.sid);

  @override
  Widget build(BuildContext context) {
    final s = _subj(sid)!;
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final p = palOf(context);
        final topics = _topicsOf(s).length;
        final rev = _revOf(s);
        final due = _dueCount(rev);
        return AmbScaffold(kind: 'study', 
          backgroundColor: ambBg(p),
          appBar: AppBar(title: Text(s.name, maxLines: 1)),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
            children: [
              _big(context, p, Icons.auto_stories_rounded, tx('Ders çalış'),
                  tx('{0} konu', ['$topics']),
                  () => Navigator.of(context)
                      .push(slideFromRight(_TopicListPage(sid)))),
              const SizedBox(height: 12),
              _big(context, p, Icons.replay_rounded, tx('Tekrar et'),
                  tx('{0} kart • {1} tekrar bekliyor', ['${rev.length}', '$due']),
                  () => Navigator.of(context)
                      .push(slideFromRight(_RevPage(sid)))),
              if (studyPatterns.containsKey(sid)) ...[
                const SizedBox(height: 12),
                _big(
                    context,
                    p,
                    Icons.psychology_alt_rounded,
                    tx('Soru kalıpları'),
                    tx('{0} soru tipi ve nasıl çözülür', [
                      '${studyPatterns[sid]!.length}'
                    ]),
                    () => Navigator.of(context)
                        .push(slideFromRight(_PatternPage(sid)))),
              ],
              // 1.25.94: dersin genel notları ve ses kayıtları (konuya bağlı değil; anahtar '@<dersId>')
              const SizedBox(height: 20),
              _NotesBlock('@$sid'),
            ],
          ),
        );
      },
    );
  }

  Widget _big(BuildContext context, Pal p, IconData icon, String title,
      String sub, VoidCallback onTap) {
    return Material(
      color: p.card,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: p.line),
          ),
          child: Row(
            children: [
              CircleAvatar(
                radius: 26,
                backgroundColor: p.accent.withOpacity(0.15),
                child: Icon(icon, color: p.accent, size: 28),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title,
                        style: TextStyle(
                            fontSize: 19,
                            fontWeight: FontWeight.w700,
                            color: p.ink)),
                    const SizedBox(height: 3),
                    Text(sub, style: TextStyle(color: p.soft, fontSize: 13)),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right_rounded),
            ],
          ),
        ),
      ),
    );
  }
}

void _startReview(BuildContext context, String title, List<_Item> items,
    {bool all = false}) {
  final now = items.where((i) => store.studyIsDue(i.id)).toList();
  final use = all || now.isEmpty ? items : now;
  if (use.isEmpty) return;
  Navigator.of(context).push(slideFromRight(_ReviewPage(title, use)));
}

// ---------------------------------------------------------------
// Ders çalış: konu başlıkları
// ---------------------------------------------------------------
class _TopicListPage extends StatelessWidget {
  final String sid;
  const _TopicListPage(this.sid);

  @override
  Widget build(BuildContext context) {
    final s = _subj(sid)!;
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final p = palOf(context);
        final topics = _topicsOf(s);
        return AmbScaffold(kind: 'study', 
          backgroundColor: ambBg(p),
          appBar: AppBar(title: Text(tx('Ders çalış'), maxLines: 1)),
          floatingActionButton: FloatingActionButton.extended(
            onPressed: () async {
              final n = await askText(context, tx('Yeni konu'),
                  label: tx('Konu başlığı'));
              if (n != null && n.trim().isNotEmpty) {
                store.addStudyTopic(s.id, n);
              }
            },
            icon: const Icon(Icons.add_rounded),
            label: Text(tx('Konu ekle')),
          ),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 90),
            children: [
              for (var i = 0; i < topics.length; i++) ...[
                if (topics[i].grp.isNotEmpty &&
                    (i == 0 || topics[i - 1].grp != topics[i].grp))
                  Padding(
                    padding: EdgeInsets.fromLTRB(2, i == 0 ? 2 : 14, 2, 8),
                    child: Text(tx(topics[i].grp),
                        style: TextStyle(
                            fontSize: 21,
                            fontWeight: FontWeight.w800,
                            color: p.ink)),
                  ),
                _topicTile(context, p, topics[i]),
              ],
            ],
          ),
        );
      },
    );
  }

  Widget _topicTile(BuildContext context, Pal p, _TopicRef t) {
    final items = _itemsOf(t.id);
    final inRev = items.where(_inRev).length;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: p.card,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: () => Navigator.of(context)
              .push(slideFromRight(_TopicPage(sid, t.id, t.name))),
          child: Container(
            padding: const EdgeInsets.fromLTRB(14, 12, 6, 12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: p.line),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(t.name,
                          style: TextStyle(
                              fontSize: 15.5,
                              fontWeight: FontWeight.w600,
                              color: p.ink)),
                      const SizedBox(height: 2),
                      Text(
                          tx('{0} bilgi • {1} tekrar listesinde',
                              ['${items.length}', '$inRev']),
                          style: TextStyle(color: p.soft, fontSize: 12)),
                    ],
                  ),
                ),
                if (t.custom)
                  PopupMenuButton<String>(
                    onSelected: (v) async {
                      if (v == 'ren') {
                        final n = await askText(context, tx('Konu adı'),
                            initial: t.name, label: tx('Konu başlığı'));
                        if (n != null && n.trim().isNotEmpty) {
                          store.renameStudyTopic(t.id, n);
                        }
                      } else {
                        final ok = await confirmDialog(
                            context,
                            tx('Konu silinsin mi?'),
                            tx('Bu konudaki tüm kartların da silinir.'));
                        if (ok) store.deleteStudyTopic(t.id);
                      }
                    },
                    itemBuilder: (_) => [
                      PopupMenuItem(value: 'ren', child: Text(tx('Adını değiştir'))),
                      PopupMenuItem(value: 'del', child: Text(tx('Sil'))),
                    ],
                  )
                else
                  const Padding(
                    padding: EdgeInsets.only(right: 8),
                    child: Icon(Icons.chevron_right_rounded),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------
// Konu: bilgi parçaları + notlar + ses kayıtları
// ---------------------------------------------------------------
class _TopicPage extends StatefulWidget {
  final String sid;
  final String topicId;
  final String name;
  const _TopicPage(this.sid, this.topicId, this.name);

  @override
  State<_TopicPage> createState() => _TopicPageState();
}

class _TopicPageState extends State<_TopicPage> {
  String get sid => widget.sid;
  String get topicId => widget.topicId;
  String get name => widget.name;
  bool _all = false; // 1.25.99: "Anlamları göster" (hepsi açık)
  final Set<String> _open = {}; // tek tek açılan kartlar

  Future<void> _edit(BuildContext context, _Item? it) async {
    final r = await showDialog<List<String>>(
        context: context,
        builder: (_) => _CardDialog(
            front: it?.front ?? '', exp: it?.exp ?? '', ex: it?.ex ?? ''));
    if (r == null) return;
    if (it == null) {
      store.addStudyCard(topicId, r[0], r[1], r[2]);
    } else if (it.builtin) {
      store.editBuiltinCard(it.id, topicId, r[0], r[1], r[2]);
    } else {
      store.editStudyCard(it.id, r[0], r[1], r[2]);
    }
  }

  Future<void> _note(BuildContext context, StudyNote? n) async {
    final t = await showDialog<String>(
        context: context, builder: (_) => _NoteDialog(text: n?.text ?? ''));
    if (t == null || t.trim().isEmpty) return;
    if (n == null) {
      store.addStudyNote(topicId, t);
    } else {
      store.editStudyNote(n.id, t);
    }
  }

  Future<void> _record(BuildContext context) async {
    final f = await recordVoice(context);
    if (f != null) store.addStudyRec(topicId, f);
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final p = palOf(context);
        final items = _itemsOf(topicId);
        final notes = store.studyNotes.where((n) => n.topic == topicId).toList();
        final recs = store.studyRecs.where((r) => r.topic == topicId).toList();
        final hidIds = [topicId, ..._underOf(topicId)];
        final hasHidden = store.studyHid
            .any((h) => hidIds.any((t) => h.startsWith('$t#')));
        final notInRev =
            items.where((i) => i.builtin && !store.studyInRev(i.id)).toList();
        return AmbScaffold(kind: 'study', 
          backgroundColor: ambBg(p),
          appBar: AppBar(
            title: Text(name, maxLines: 1),
            actions: [
              if (hasHidden)
                IconButton(
                  tooltip: tx('Silinen hazır kartları geri getir'),
                  icon: const Icon(Icons.restore_rounded),
                  onPressed: () {
                    for (final t in hidIds) {
                      store.restoreStudyHidden(t);
                    }
                  },
                ),
            ],
          ),
          floatingActionButton: FloatingActionButton.extended(
            onPressed: () => _edit(context, null),
            icon: const Icon(Icons.add_rounded),
            label: Text(tx('Kart ekle')),
          ),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 90),
            children: [
              if (notInRev.length > 1)
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton.icon(
                    onPressed: () =>
                        store.studyAddRev(notInRev.map((i) => i.id)),
                    icon: const Icon(Icons.playlist_add_rounded, size: 18),
                    label: Text(tx('Hepsini tekrar listesine ekle')),
                  ),
                ),
              if (items.isEmpty)
                Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(tx('Henüz bilgi yok. Kart ekle düğmesiyle başla.'),
                      textAlign: TextAlign.center,
                      style: TextStyle(color: p.soft)),
                ),
              if (items.isNotEmpty && _engVocab(topicId))
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Row(children: [
                    Icon(Icons.translate_rounded, size: 20, color: p.accent),
                    const SizedBox(width: 8),
                    Expanded(
                        child: Text(
                            name.contains('alıp') || name.contains('kökleri') ? tx('Kalıplar') : tx('Kelimeler'),
                            style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: p.ink))),
                    TextButton.icon(
                      onPressed: () => setState(() {
                        _all = !_all;
                        _open.clear();
                      }),
                      icon: Icon(_all ? Icons.visibility_off_outlined : Icons.visibility_outlined, size: 18),
                      label: Text(_all ? tx('Anlamları gizle') : tx('Anlamları göster')),
                    ),
                  ]),
                ),
              for (final i in items) _piece(context, p, i),
              const SizedBox(height: 14),
              _header(p, tx('Notlar'), Icons.sticky_note_2_outlined,
                  () => _note(context, null)),
              if (notes.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Text(tx('Bu konuya henüz not yazılmadı.'),
                      style: TextStyle(color: p.soft, fontSize: 13)),
                ),
              for (final n in notes)
                Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  decoration: BoxDecoration(
                    color: p.card,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: p.line),
                  ),
                  child: ListTile(
                    onTap: () => _note(context, n),
                    title: Text(n.text, style: TextStyle(color: p.ink)),
                    subtitle: Text(dtLabel(n.ms),
                        style: TextStyle(color: p.soft, fontSize: 11.5)),
                    trailing: IconButton(
                      icon: const Icon(Icons.delete_outline_rounded),
                      onPressed: () async {
                        final ok = await confirmDialog(
                            context, tx('Not silinsin mi?'), n.text);
                        if (ok) store.deleteStudyNote(n.id);
                      },
                    ),
                  ),
                ),
              const SizedBox(height: 10),
              _header(p, tx('Ses kayıtları'), Icons.mic_none_rounded,
                  () => _record(context)),
              if (recs.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Text(tx('Bu konuya henüz ses kaydı yok.'),
                      style: TextStyle(color: p.soft, fontSize: 13)),
                ),
              for (final r in recs)
                VoiceTile(
                  name: r.file,
                  onDelete: () async {
                    final ok = await confirmDialog(context,
                        tx('Ses kaydı silinsin mi?'), tx('Kayıt kalıcı olarak silinir.'));
                    if (ok) store.deleteStudyRec(r.id);
                  },
                ),
              if (recs.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(
                      tx('Ses kayıtları yedek .zip dosyasına ve otomatik yedeğe girer.'),
                      style: TextStyle(color: p.soft, fontSize: 11.5)),
                ),
            ],
          ),
        );
      },
    );
  }

  Widget _header(Pal p, String text, IconData icon, VoidCallback onAdd) => Row(
        children: [
          Icon(icon, size: 20, color: p.accent),
          const SizedBox(width: 8),
          Expanded(
              child: Text(text,
                  style: TextStyle(
                      fontSize: 20, fontWeight: FontWeight.w800, color: p.ink))),
          TextButton.icon(
              onPressed: onAdd,
              icon: Icon(
                  icon == Icons.mic_none_rounded
                      ? Icons.fiber_manual_record_rounded
                      : Icons.add_rounded,
                  size: 18),
              label: Text(icon == Icons.mic_none_rounded
                  ? tx('Kaydet')
                  : tx('Not ekle'))),
        ],
      );

  /// 1.25.99: kelime kartı gövdesi: İngilizce örnek cümle hep görünür; Türkçe karşılık ve cümlenin Türkçesi göz simgesiyle açılır
  Widget _vocabBody(Pal p, _Item i, bool open) {
    final en = _exEn(i.ex);
    final tr = _exTr(i.ex);
    return Padding(
      padding: const EdgeInsets.only(right: 8, top: 4),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        if (en.isNotEmpty)
          Text(en,
              style: TextStyle(color: p.ink, fontSize: 14.5, fontStyle: FontStyle.italic, height: 1.4)),
        const SizedBox(height: 6),
        if (open) ...[
          Text(i.exp, style: TextStyle(color: p.ink, fontSize: 16, fontWeight: FontWeight.w600)),
          if (tr.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Text(tr, style: TextStyle(color: p.soft, fontSize: 13.5, height: 1.4)),
            ),
        ] else
          Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Icon(Icons.visibility_outlined, size: 30, color: p.soft.withOpacity(0.4)),
            ),
          ),
      ]),
    );
  }

  Widget _piece(BuildContext context, Pal p, _Item i) {
    final inRev = _inRev(i);
    final vocab = _engVocab(i.topic);
    final open = !vocab || _all || _open.contains(i.id);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: vocab
          ? () => setState(() {
                if (!_open.remove(i.id)) _open.add(i.id);
              })
          : null,
      child: Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.fromLTRB(14, 12, 6, 6),
      decoration: BoxDecoration(
        color: p.card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: p.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(top: 2, right: 6),
                  child: Text(i.front,
                      style: TextStyle(
                          color: p.ink,
                          fontWeight: FontWeight.w700,
                          fontSize: 15)),
                ),
              ),
              PopupMenuButton<String>(
                padding: EdgeInsets.zero,
                onSelected: (v) async {
                  if (v == 'edit') {
                    _edit(context, i);
                  } else {
                    final ok = await confirmDialog(
                        context, tx('Kart silinsin mi?'), i.front);
                    if (ok) store.deleteStudyCard(i.id);
                  }
                },
                itemBuilder: (_) => [
                  PopupMenuItem(value: 'edit', child: Text(tx('Düzenle'))),
                  PopupMenuItem(value: 'del', child: Text(tx('Sil'))),
                ],
              ),
            ],
          ),
          if (vocab) _vocabBody(p, i, open),
          if (!vocab && i.exp.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(right: 8, top: 2),
              child: i.exp.contains('||')
                  ? _Reveal(
                      key: ValueKey('rv_${i.id}'),
                      text: i.exp.split('||').first.trim(),
                      answer: i.exp.substring(i.exp.indexOf('||') + 2).trim())
                  : Text(i.exp,
                      style: TextStyle(color: p.ink, fontSize: 14, height: 1.4)),
            ),
          if (!vocab && i.ex.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(right: 8, top: 4),
              child: Text(i.ex,
                  style: TextStyle(
                      color: p.soft,
                      fontSize: 13,
                      fontStyle: FontStyle.italic,
                      height: 1.4)),
            ),
          Align(
            alignment: Alignment.centerRight,
            child: i.builtin
                ? TextButton.icon(
                    onPressed: () => store.studyToggleRev(i.id),
                    icon: Icon(
                        inRev
                            ? Icons.check_circle_rounded
                            : Icons.replay_rounded,
                        size: 18),
                    label: Text(inRev ? tx('Tekrar listesinde') : tx('Tekrar et')),
                  )
                : Padding(
                    padding: const EdgeInsets.only(right: 8, bottom: 6),
                    child: Text(tx('Kendi kartın • tekrar listesinde'),
                        style: TextStyle(color: p.soft, fontSize: 11.5)),
                  ),
          ),
        ],
      ),
      ),
    );
  }
}

/// 1.25.94: not ekle / düzenle (konu ya da ders anahtarı için)
Future<void> _editNoteFor(BuildContext context, String key, StudyNote? n) async {
  final t = await showDialog<String>(
      context: context, builder: (_) => _NoteDialog(text: n?.text ?? ''));
  if (t == null || t.trim().isEmpty) return;
  if (n == null) {
    store.addStudyNote(key, t);
  } else {
    store.editStudyNote(n.id, t);
  }
}

Widget _blockHeader(Pal p, String text, IconData icon, String addLabel, IconData addIcon,
        VoidCallback onAdd) =>
    Row(
      children: [
        Icon(icon, size: 20, color: p.accent),
        const SizedBox(width: 8),
        Expanded(
            child: Text(text,
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: p.ink))),
        TextButton.icon(
            onPressed: onAdd, icon: Icon(addIcon, size: 18), label: Text(addLabel)),
      ],
    );

Widget _noteCard(BuildContext context, Pal p, StudyNote n, String key, {String sub = ''}) =>
    Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: p.card,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: p.line),
      ),
      child: ListTile(
        onTap: () => _editNoteFor(context, key, n),
        title: Text(n.text, style: TextStyle(color: p.ink)),
        subtitle: Text(sub.isEmpty ? dtLabel(n.ms) : '$sub • ${dtLabel(n.ms)}',
            style: TextStyle(color: p.soft, fontSize: 11.5)),
        trailing: IconButton(
          icon: const Icon(Icons.delete_outline_rounded),
          onPressed: () async {
            final ok = await confirmDialog(context, tx('Not silinsin mi?'), n.text);
            if (ok) store.deleteStudyNote(n.id);
          },
        ),
      ),
    );

/// 1.25.94: bir anahtara (konu ya da '@dersId') bağlı Notlar + Ses kayıtları bölümleri
class _NotesBlock extends StatelessWidget {
  final String keyId;
  const _NotesBlock(this.keyId);

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final p = palOf(context);
        final notes = store.studyNotes.where((n) => n.topic == keyId).toList();
        final recs = store.studyRecs.where((r) => r.topic == keyId).toList();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _blockHeader(p, tx('Notlar'), Icons.sticky_note_2_outlined, tx('Not ekle'),
                Icons.add_rounded, () => _editNoteFor(context, keyId, null)),
            if (notes.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Text(tx('Henüz not yazılmadı.'),
                    style: TextStyle(color: p.soft, fontSize: 13)),
              ),
            for (final n in notes) _noteCard(context, p, n, keyId),
            const SizedBox(height: 10),
            _blockHeader(p, tx('Ses kayıtları'), Icons.mic_none_rounded, tx('Kaydet'),
                Icons.fiber_manual_record_rounded, () async {
              final f = await recordVoice(context);
              if (f != null) store.addStudyRec(keyId, f);
            }),
            if (recs.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Text(tx('Henüz ses kaydı yok.'),
                    style: TextStyle(color: p.soft, fontSize: 13)),
              ),
            for (final r in recs)
              VoiceTile(
                name: r.file,
                onDelete: () async {
                  final ok = await confirmDialog(context, tx('Ses kaydı silinsin mi?'),
                      tx('Kayıt kalıcı olarak silinir.'));
                  if (ok) store.deleteStudyRec(r.id);
                },
              ),
            if (recs.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                    tx('Ses kayıtları yedek .zip dosyasına ve otomatik yedeğe girer.'),
                    style: TextStyle(color: p.soft, fontSize: 11.5)),
              ),
          ],
        );
      },
    );
  }
}

/// 1.25.94: LGS sayfasındaki "Not ve kayıtlar" sekmesi: tüm derslerin / konuların not ve ses kayıtları,
/// derse göre gruplu, arama kutulu.
class _AllNotes extends StatefulWidget {
  const _AllNotes();

  @override
  State<_AllNotes> createState() => _AllNotesState();
}

class _AllNotesState extends State<_AllNotes> {
  String _q = '';

  @override
  Widget build(BuildContext context) {
    final p = palOf(context);
    // anahtar -> (ders adı, konu adı)
    final names = <String, (String, String)>{};
    for (final s in studySubjects) {
      names['@${s.id}'] = (s.name, tx('Ders notu'));
      for (final t in _topicsOf(s)) {
        names[t.id] = (s.name, t.name);
      }
    }
    (String, String) nm(String k) => names[k] ?? (tx('Diğer'), '');
    final q = _q.trim().toLowerCase();
    bool hit(String k, String text) {
      if (q.isEmpty) return true;
      final (l, tp) = nm(k);
      return text.toLowerCase().contains(q) ||
          l.toLowerCase().contains(q) ||
          tp.toLowerCase().contains(q);
    }

    final notes = [for (final n in store.studyNotes) if (hit(n.topic, n.text)) n];
    final recs = [for (final r in store.studyRecs) if (hit(r.topic, '')) r];
    // ders adına göre grupla (Türkçe sıralı)
    final lessons = <String>{
      for (final n in notes) nm(n.topic).$1,
      for (final r in recs) nm(r.topic).$1,
    }.toList()
      ..sort((a, b) => _trKey(a).compareTo(_trKey(b)));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextField(
          onChanged: (v) => setState(() => _q = v),
          decoration: InputDecoration(
            prefixIcon: const Icon(Icons.search_rounded),
            hintText: tx('Not, ders veya konu ara'),
            isDense: true,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
          ),
        ),
        const SizedBox(height: 12),
        if (lessons.isEmpty)
          Padding(
            padding: const EdgeInsets.all(24),
            child: Text(
                tx('Henüz not ya da ses kaydı yok. Ders ve konu sayfalarından ekleyebilirsin.'),
                textAlign: TextAlign.center,
                style: TextStyle(color: p.soft, height: 1.4)),
          ),
        for (final l in lessons) ...[
          Padding(
            padding: const EdgeInsets.only(top: 6, bottom: 6),
            child: Text(l,
                style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800, color: p.ink)),
          ),
          for (final n in notes.where((n) => nm(n.topic).$1 == l))
            _noteCard(context, p, n, n.topic, sub: nm(n.topic).$2),
          for (final r in recs.where((r) => nm(r.topic).$1 == l)) ...[
            if (nm(r.topic).$2.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(left: 4, bottom: 2),
                child: Text(nm(r.topic).$2, style: TextStyle(color: p.soft, fontSize: 11.5)),
              ),
            VoiceTile(
              name: r.file,
              onDelete: () async {
                final ok = await confirmDialog(context, tx('Ses kaydı silinsin mi?'),
                    tx('Kayıt kalıcı olarak silinir.'));
                if (ok) store.deleteStudyRec(r.id);
              },
            ),
          ],
        ],
        const SizedBox(height: 24),
      ],
    );
  }
}

class _NoteDialog extends StatefulWidget {
  final String text;
  const _NoteDialog({required this.text});

  @override
  State<_NoteDialog> createState() => _NoteDialogState();
}

class _NoteDialogState extends State<_NoteDialog> {
  late final TextEditingController _c = TextEditingController(text: widget.text);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.text.isEmpty ? tx('Yeni not') : tx('Notu düzenle')),
      content: TextField(
        controller: _c,
        autofocus: true,
        minLines: 3,
        maxLines: 8,
        textCapitalization: TextCapitalization.sentences,
        decoration: InputDecoration(labelText: tx('Not')),
      ),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(context), child: Text(tx('Vazgeç'))),
        FilledButton(
            onPressed: () => Navigator.pop(context, _c.text),
            child: Text(tx('Kaydet'))),
      ],
    );
  }
}

// ---------------------------------------------------------------
// Tekrar et: tekrar listesindeki kartlar
// ---------------------------------------------------------------
class _RevPage extends StatelessWidget {
  final String sid;
  const _RevPage(this.sid);

  String _status(_Item i) {
    final b = store.studyBox(i.id);
    if (b == 0) return tx('Yeni');
    return store.studyIsDue(i.id) ? tx('Tekrar zamanı') : tx('Öğrenildi');
  }

  @override
  Widget build(BuildContext context) {
    final s = _subj(sid)!;
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final p = palOf(context);
        final items = _revOf(s);
        final due = _dueCount(items);
        return AmbScaffold(kind: 'study', 
          backgroundColor: ambBg(p),
          appBar: AppBar(title: Text(tx('Tekrar et'), maxLines: 1)),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            children: [
              FilledButton.icon(
                onPressed:
                    items.isEmpty ? null : () => _startReview(context, s.name, items),
                icon: const Icon(Icons.replay_rounded),
                label: Text(due > 0
                    ? tx('Tekrar et ({0})', ['$due'])
                    : tx('Hepsini yeniden çalış')),
              ),
              if (items.isNotEmpty && due == 0)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(tx('Şimdilik tekrar bekleyen kart yok.'),
                      style: TextStyle(color: p.soft, fontSize: 12.5)),
                ),
              const SizedBox(height: 10),
              if (items.isEmpty)
                Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(
                      tx('Tekrar listesi boş. Ders çalış bölümünde bir bilginin yanındaki Tekrar et düğmesine bas.'),
                      textAlign: TextAlign.center,
                      style: TextStyle(color: p.soft)),
                ),
              for (final i in items)
                Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  decoration: BoxDecoration(
                    color: p.card,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: p.line),
                  ),
                  child: ListTile(
                    title: Text(i.front,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                            color: p.ink, fontWeight: FontWeight.w600)),
                    subtitle: Text(_status(i),
                        style: TextStyle(color: p.soft, fontSize: 12.5)),
                    trailing: IconButton(
                      tooltip: tx('Listeden çıkar'),
                      icon: const Icon(Icons.close_rounded),
                      onPressed: () async {
                        if (i.builtin) {
                          store.studyRemoveRev(i.id);
                        } else {
                          final ok = await confirmDialog(context,
                              tx('Kart silinsin mi?'), i.front);
                          if (ok) store.deleteStudyCard(i.id);
                        }
                      },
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
// Haftalık çalışma programı
// ---------------------------------------------------------------
String _hm2(int h, int m) =>
    '${h.toString().padLeft(2, '0')}:${m.toString().padLeft(2, '0')}';

// 1.25.85: Haftalık çalışma programı artık
//   - TABLO (satırlar: saat aralıkları, sütunlar: günler) ve GÜN GÜN (günler arası kaydırılır) görünümlü,
//   - birden fazla program tutabilir (üstteki çipler: "Okul dönemi", "Yaz tatili"...; + ile yeni program,
//     isteğe bağlı mevcut programdan kopyalanır; ⋮ menüsünden adı değişir / silinir).
/// Türkçe alfabe sırasına göre karşılaştırma anahtarı (Ç, Ğ, İ, Ö, Ş, Ü yerinde)
String _trKey(String s) {
  const order = 'abcçdefgğhıijklmnoöprsştuüvyz';
  final b = StringBuffer();
  for (final r in s.replaceAll('İ', 'i').replaceAll('I', 'ı').toLowerCase().runes) {
    final c = String.fromCharCode(r);
    final i = order.indexOf(c);
    b.write(String.fromCharCode(i >= 0 ? 0x61 + i : 0x20 + (r % 32)));
  }
  return b.toString();
}

/// Tabloda kısa ad: ilk kelimenin ilk 3 harfi (Matematik → Mat). "T.C." gibi noktalı kelimeler atlanır.
String _abbr(String subj) {
  final ws = subj.trim().split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
  if (ws.isEmpty) return '';
  final ok = ws.where((w) => !w.contains('.')).toList();
  final w = (ok.isNotEmpty ? ok : ws).first;
  return String.fromCharCodes(w.runes.take(3));
}

/// Tüm ders adları, isim sıralı: hazır dersler + eklenen dersler + programda kullanılanlar
List<String> allStudySubjectNames() {
  final seen = <String>{};
  final out = <String>[];
  void add(String n) {
    final t = n.trim();
    if (t.isNotEmpty && seen.add(t.toLowerCase())) out.add(t);
  }
  for (final s in studySubjects) {
    add(s.name);
  }
  final c = store.pStr('spSubj');
  if (c.isNotEmpty) c.split(';').forEach(add);
  for (final r in store.studyPlan) {
    add(r.subj);
  }
  out.sort((a, b) => _trKey(a).compareTo(_trKey(b)));
  return out;
}

/// 1.25.86: Asıl (düzenlenebilir) program Araçlar > Ajanda'da; Ders çalışma altından
/// sadece görüntüleme (günlük / haftalık, tam ekran) açılır.
class StudyPlanPage extends StatefulWidget {
  final bool viewOnly;
  const StudyPlanPage({super.key, this.viewOnly = false});

  @override
  State<StudyPlanPage> createState() => _PlanPageState();
}

class _PlanPageState extends State<StudyPlanPage> {
  bool get _ro => widget.viewOnly;

  // 1.25.88: tablo altındaki program notu (program değişince metin yenilenir; yazarken kısa gecikmeyle kaydedilir)
  final TextEditingController _noteC = TextEditingController();
  String _noteProg = '\u0000';
  Timer? _noteT;

  Widget _noteBox(Pal p) {
    final g = store.studyProg;
    if (_noteProg != g.id) {
      _noteProg = g.id;
      _noteC.text = g.note;
    }
    if (_ro) {
      if (g.note.trim().isEmpty) return const SizedBox.shrink();
      return Container(
        width: double.infinity,
        margin: const EdgeInsets.only(top: 10),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
            color: p.card,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: p.line)),
        child: Text(g.note, style: TextStyle(color: p.ink, height: 1.35)),
      );
    }
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: TextField(
        controller: _noteC,
        keyboardType: TextInputType.multiline,
        textInputAction: TextInputAction.newline,
        minLines: 3,
        maxLines: 10,
        decoration: InputDecoration(
          labelText: tx('Program notu'),
          hintText: tx('Bu programa not yaz...'),
          alignLabelWithHint: true,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        ),
        onChanged: (t) {
          _noteT?.cancel();
          _noteT = Timer(const Duration(milliseconds: 600),
              () => store.setStudyProgCfg(g.id, note: t));
        },
      ),
    );
  }

  int _day = DateTime.now().weekday; // gün gün görünümünde açık gün (1 = pazartesi)
  late PageController _pc = PageController(initialPage: _pageOf());

  /// Açık günün, programın gün listesindeki sırası
  int _pageOf() {
    final i = store.studyProg.days.indexOf(_day);
    return i < 0 ? 0 : i;
  }

  bool get _table => store.pStr('spView', 'table') != 'day';

  bool _imm = false;

  /// Yatayda sistem çubuklarını gizler (tam ekran), dikeye dönünce / sayfadan çıkınca geri getirir
  void _immersive(bool on) {
    if (on == _imm) return;
    _imm = on;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      SystemChrome.setEnabledSystemUIMode(
          on ? SystemUiMode.immersiveSticky : SystemUiMode.manual,
          overlays: on ? null : SystemUiOverlay.values);
    });
  }

  /// Günlük (false) / haftalık (true) görünüm
  void _setView(bool table) {
    // günlük görünüme geçerken sayfa denetleyicisi açık günden başlasın
    if (_table && !table) {
      _pc.dispose();
      _pc = PageController(initialPage: _pageOf());
    }
    store.setProf('spView', table ? 'table' : 'day');
  }

  @override
  void dispose() {
    // bekleyen not kaydı varsa hemen yaz
    if (_noteT?.isActive ?? false) {
      _noteT!.cancel();
      store.setStudyProgCfg(_noteProg, note: _noteC.text);
    }
    _noteC.dispose();
    if (_imm) {
      SystemChrome.setEnabledSystemUIMode(SystemUiMode.manual,
          overlays: SystemUiOverlay.values);
    }
    _pc.dispose();
    super.dispose();
  }

  /// Ders ekleme ekranını açar (gün önceden seçili gelir)
  Future<void> _open(int day) async {
    if (_ro) return;
    await Navigator.of(context)
        .push(slideFromRight(_PlanBuilderPage(day: day)));
  }

  Future<void> _delete(StudyPlan r) async {
    final ok = await confirmDialog(
        context, tx('Satır silinsin mi?'), '${wdName(r.day)} ${r.subj}');
    if (ok) {
      await Notifier.cancelPlan(r);
      store.deleteStudyPlan(r.id);
    }
  }

  // ----- Programlar -----
  Future<void> _newProg() async {
    final name = await askText(context, tx('Yeni program'),
        label: tx('Program adı'));
    if (name == null || !mounted) return;
    final from = store.studyProg.id;
    final hasRows = store.studyPlanOf(from).isNotEmpty;
    var copy = false;
    if (hasRows) {
      copy = await confirmDialog(
          context,
          tx('Mevcut programdaki dersler kopyalansın mı?'),
          tx('Kopyalanan derslerin hatırlatması kapalı gelir.'),
          okLabel: tx('Kopyala'),
          cancelLabel: tx('Boş başla'));
    }
    final src = store.studyPlanOf(from);
    final g = store.addStudyProg(name);
    if (copy) {
      for (final r in src) {
        store.addStudyPlan(r.day, r.subj, r.sh, r.sm, r.eh, r.em, false,
            prog: g.id);
      }
    }
  }

  Future<void> _renameProg() async {
    final g = store.studyProg;
    final name = await askText(context, tx('Program adı'),
        initial: g.name, label: tx('Program adı'));
    if (name != null) store.renameStudyProg(g.id, name);
  }

  /// Program ayarları: saat aralığı (tabloda görünen ilk / son saat) ve gün kapsamı
  Future<void> _progCfg() async {
    final g = store.studyProg;
    var h0 = g.h0, h1 = g.h1, dm = g.dm;
    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(builder: (ctx, setS) {
        Widget hourBox(int v, int min, int max, ValueChanged<int> on) =>
            DropdownButton<int>(
              value: v,
              menuMaxHeight: 300,
              items: [
                for (var h = min; h <= max; h++)
                  DropdownMenuItem(value: h, child: Text(_hm2(h % 24, 0)))
              ],
              onChanged: (x) {
                if (x != null) on(x);
              },
            );
        return AlertDialog(
          title: Text(tx('Program ayarları')),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(tx('Günler')),
              const SizedBox(height: 6),
              SegmentedButton<int>(
                showSelectedIcon: false,
                segments: [
                  ButtonSegment(value: 0, label: Text(tx('Tüm hafta'))),
                  ButtonSegment(value: 1, label: Text(tx('Hafta içi'))),
                  ButtonSegment(value: 2, label: Text(tx('Hafta sonu'))),
                ],
                selected: {dm},
                onSelectionChanged: (v) => setS(() => dm = v.first),
              ),
              const SizedBox(height: 14),
              Text(tx('Saat aralığı')),
              Row(children: [
                hourBox(h0, 0, h1, (v) => setS(() => h0 = v)),
                const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 10),
                    child: Text('–')),
                hourBox(h1 + 1, h0 + 1, 24, (v) => setS(() => h1 = v - 1)),
              ]),
            ],
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx), child: Text(tx('Vazgeç'))),
            FilledButton(
                onPressed: () {
                  store.setStudyProgCfg(g.id, h0: h0, h1: h1, dm: dm);
                  Navigator.pop(ctx);
                },
                child: Text(tx('Kaydet'))),
          ],
        );
      }),
    );
  }

  Future<void> _deleteProg() async {
    final g = store.studyProg;
    if (store.studyProgs.length <= 1) {
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(tx('En az bir program kalmalı.'))));
      return;
    }
    final ok = await confirmDialog(
        context,
        tx('"{0}" programı silinsin mi?', [g.name]),
        tx('Programdaki tüm dersler silinir.'),
        okLabel: tx('Sil'));
    if (!ok) return;
    for (final r in store.studyPlanOf(g.id)) {
      await Notifier.cancelPlan(r);
    }
    store.deleteStudyProg(g.id);
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final p = palOf(context);
        final prog = store.studyProg;
        final rows = store.studyPlanOf(prog.id);
        // 1.25.87: yatayda üst katmanlar tek satıra iner ve sistem çubukları gizlenir (tam ekran)
        final land = MediaQuery.of(context).orientation == Orientation.landscape;
        _immersive(land);
        return AmbScaffold(
          kind: 'study',
          backgroundColor: ambBg(p),
          appBar: AppBar(
            toolbarHeight: land ? 40 : null,
            title: land
                ? PopupMenuButton<String>(
                    tooltip: tx('Program seç'),
                    onSelected: (id) => store.setStudyProgSel(id),
                    itemBuilder: (_) => [
                      for (final g in store.studyProgs)
                        PopupMenuItem(value: g.id, child: Text(g.name)),
                    ],
                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                      Flexible(
                          child: Text(prog.name,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontSize: 17))),
                      const Icon(Icons.arrow_drop_down_rounded),
                    ]),
                  )
                : Text(_ro ? tx('Ders programı') : tx('Ders programı (düzenle)')),
            actions: [
              if (land)
                IconButton(
                  tooltip: _table ? tx('Günlük') : tx('Haftalık'),
                  icon: Icon(_table
                      ? Icons.view_day_outlined
                      : Icons.table_chart_outlined),
                  onPressed: () => _setView(!_table),
                ),
              if (_ro)
                IconButton(
                  tooltip: tx('Programı düzenle'),
                  icon: const Icon(Icons.edit_calendar_outlined),
                  onPressed: () => Navigator.of(context).push(slideFromRight(
                      const ToolScope(id: 'studyplan', child: StudyPlanPage()))),
                )
              else ...[
                PopupMenuButton<String>(
                  onSelected: (v) {
                    if (v == 'new') _newProg();
                    if (v == 'ren') _renameProg();
                    if (v == 'cfg') _progCfg();
                    if (v == 'del') _deleteProg();
                  },
                  itemBuilder: (_) => [
                    PopupMenuItem(value: 'new', child: Text(tx('Yeni program'))),
                    PopupMenuItem(
                        value: 'cfg', child: Text(tx('Saat ve gün ayarı'))),
                    PopupMenuItem(
                        value: 'ren', child: Text(tx('Adını değiştir'))),
                    PopupMenuItem(value: 'del', child: Text(tx('Programı sil'))),
                  ],
                ),
                const ToolPin(),
              ],
            ],
          ),
          floatingActionButton: _ro
              ? null
              : (land
                  ? FloatingActionButton.small(
                      onPressed: () => _open(_day),
                      child: const Icon(Icons.add_rounded))
                  : FloatingActionButton.extended(
                      onPressed: () => _open(_day),
                      icon: const Icon(Icons.add_rounded),
                      label: Text(tx('Ders ekle')),
                    )),
          body: Column(
            children: [
              // program seçici (yatayda başlıktaki menüye taşındı)
              if (!land)
              SizedBox(
                height: 48,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.fromLTRB(12, 6, 12, 4),
                  children: [
                    for (final g in store.studyProgs)
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          label: Text(g.name),
                          selected: g.id == prog.id,
                          onSelected: (_) => store.setStudyProgSel(g.id),
                        ),
                      ),
                    if (!_ro)
                      ActionChip(
                        avatar: const Icon(Icons.add_rounded, size: 16),
                        label: Text(tx('Yeni program')),
                        onPressed: _newProg,
                      ),
                  ],
                ),
              ),
              // günlük / haftalık seçimi (yatayda üst çubuktaki düğme)
              if (!land)
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 0, 12, 4),
                child: SizedBox(
                  width: double.infinity,
                  child: SegmentedButton<bool>(
                    showSelectedIcon: false,
                    segments: [
                      ButtonSegment(value: false, label: Text(tx('Günlük'))),
                      ButtonSegment(value: true, label: Text(tx('Haftalık'))),
                    ],
                    selected: {_table},
                    onSelectionChanged: (v) => _setView(v.first),
                  ),
                ),
              ),
              Expanded(child: _table ? _tableView(p, rows) : _dayView(p, rows)),
            ],
          ),
        );
      },
    );
  }

  // ---------- TABLO: satır = saat aralığı, sütun = gün ----------
  static const _tones = [
    Color(0xFF4F8EF7),
    Color(0xFF2FB38A),
    Color(0xFFE9A23B),
    Color(0xFF8E6CEF),
    Color(0xFFE8674A),
    Color(0xFF17A9C4),
    Color(0xFFD65DB1),
    Color(0xFF7CB342),
  ];

  /// Ders adına göre sabit renk (aynı ders her yerde aynı renk)
  Color _toneOf(String subj) {
    var h = 0;
    for (final c in subj.toLowerCase().codeUnits) {
      h = (h * 31 + c) & 0x7fffffff;
    }
    return _tones[h % _tones.length];
  }

  // 1.25.86: HAFTALIK TABLO — satırlar saat başları (06:00-07:00 ...), sütunlar günler.
  // Dersi olmayan saat satırları ince; dersli satırlar normal yükseklikte. Hücrede ders adı ilk
  // 3 harfle kısalır (Matematik → Mat). Hücreye dokununca ders seçme penceresi, ders çipini
  // basılı tutup başka hücreye bırakınca taşınır.
  Widget _tableView(Pal p, List<StudyPlan> rows) {
    final today = DateTime.now().weekday;
    final pr = store.studyProg;
    final dayList = pr.days;
    var lo = pr.h0, hi = pr.h1;
    for (final r in rows) {
      if (r.sh < lo) lo = r.sh;
      if (r.sh > hi) hi = r.sh;
    }

    List<StudyPlan> inCell(int d, int h) {
      final l = rows.where((r) => r.day == d && r.sh == h).toList()
        ..sort((a, b) => _trKey(a.subj).compareTo(_trKey(b.subj)));
      return l;
    }

    Widget head(String t, {bool hi = false}) => Container(
          height: 32,
          alignment: Alignment.center,
          margin: const EdgeInsets.all(1.5),
          decoration: BoxDecoration(
            color: hi ? p.accent.withOpacity(0.18) : p.card,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: hi ? p.accent : p.line),
          ),
          child: Text(t,
              style: TextStyle(
                  fontSize: 12, fontWeight: FontWeight.w700, color: p.ink)),
        );

    Widget chip(StudyPlan r) {
      final tone = _toneOf(r.subj);
      final w = Container(
        width: double.infinity,
        margin: const EdgeInsets.symmetric(vertical: 1),
        padding: const EdgeInsets.symmetric(vertical: 4),
        decoration: BoxDecoration(
          color: tone.withOpacity(p.dark ? 0.32 : 0.22),
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: tone.withOpacity(0.7)),
        ),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Text(_abbr(r.subj),
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.clip,
              style: TextStyle(
                  fontSize: 11.5, fontWeight: FontWeight.w700, color: p.ink)),
          // konu varsa küçük harfle altında
          if (r.topic.isNotEmpty)
            Text(r.topic,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 8.5, height: 1.1, color: p.soft)),
        ]),
      );
      if (_ro) return w;
      return LongPressDraggable<StudyPlan>(
        data: r,
        feedback: Material(
          color: Colors.transparent,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: tone,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text('${_abbr(r.subj)}  ${wdShort(r.day)} ${_hm2(r.sh, r.sm)}',
                style: const TextStyle(
                    color: Colors.white, fontWeight: FontWeight.w700)),
          ),
        ),
        childWhenDragging: Opacity(opacity: 0.3, child: w),
        child: w,
      );
    }

    Widget cell(int d, int h) {
      final hit = inCell(d, h);
      final thin = !rows.any((r) => r.sh == h);
      final body = Container(
        constraints: BoxConstraints(minHeight: thin ? 22 : 40),
        margin: const EdgeInsets.all(1.5),
        padding: const EdgeInsets.all(2),
        decoration: BoxDecoration(
          color: p.bg,
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: p.line.withOpacity(thin ? 0.5 : 1)),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [for (final r in hit) chip(r)],
        ),
      );
      if (_ro) return body;
      return DragTarget<StudyPlan>(
        onWillAcceptWithDetails: (_) => true,
        onAcceptWithDetails: (det) => _move(det.data, d, h),
        builder: (context, cand, _) => GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => _cellDialog(d, h),
          child: cand.isEmpty
              ? body
              : Container(
                  decoration: BoxDecoration(
                    color: p.accent.withOpacity(0.25),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: body,
                ),
        ),
      );
    }

    const timeW = 64.0;
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(6, 2, 6, 90),
      child: Column(
        children: [
          Row(children: [
            const SizedBox(width: timeW),
            for (final d in dayList)
              Expanded(child: head(wdShort(d), hi: d == today)),
          ]),
          for (var h = lo; h <= hi; h++)
            Builder(builder: (context) {
              final thin = !rows.any((r) => r.sh == h);
              return IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Container(
                      width: timeW,
                      alignment: Alignment.center,
                      margin: const EdgeInsets.all(1.5),
                      decoration: BoxDecoration(
                        color: thin ? Colors.transparent : p.card,
                        borderRadius: BorderRadius.circular(6),
                        border: thin ? null : Border.all(color: p.line),
                      ),
                      child: Text(
                          '${_hm2(h, 0)}-${_hm2((h + 1) % 24, 0)}',
                          style: TextStyle(
                              fontSize: thin ? 9.5 : 10.5,
                              color: thin ? p.soft.withOpacity(0.8) : p.soft)),
                    ),
                    for (final d in dayList) Expanded(child: cell(d, h)),
                  ],
                ),
              );
            }),
          const SizedBox(height: 8),
          Text(
              _ro
                  ? tx('Düzenlemek için Araçlar > Ajanda > Ders programı.')
                  : tx('Saate dokun: ders ekle / çıkar. Dersi basılı tutup başka saate sürükle.'),
              style: TextStyle(color: p.soft, fontSize: 11.5)),
          _noteBox(p),
        ],
      ),
    );
  }

  /// Dersi başka güne / saate taşır (süresi korunur)
  Future<void> _move(StudyPlan r, int d, int h) async {
    if (r.day == d && r.sh == h) return;
    final dur = (r.eh * 60 + r.em) - (r.sh * 60 + r.sm);
    var e = h * 60 + (dur > 0 ? dur : 60);
    if (e > 23 * 60 + 59) e = 23 * 60 + 59;
    final dup = store.studyPlanOf(store.studyProg.id).any(
        (x) => x.id != r.id && x.day == d && x.sh == h && x.subj == r.subj);
    if (dup) return;
    store.updateStudyPlan(r, day: d, sh: h, sm: 0, eh: e ~/ 60, em: e % 60);
    await Notifier.syncPlan(r);
  }

  /// Hücre penceresi: o saatteki kayıtlar (konu düzenle / sil) + isim sıralı ders listesi,
  /// ders dışı serbest yazı, konu ve Ekle
  Future<void> _cellDialog(int d, int h) async {
    final p = palOf(context);
    var sel = '';
    final free = TextEditingController();
    final topic = TextEditingController();
    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(builder: (ctx, setS) {
        final here = store
            .studyPlanOf(store.studyProg.id)
            .where((r) => r.day == d && r.sh == h)
            .toList()
          ..sort((a, b) => _trKey(a.subj).compareTo(_trKey(b.subj)));
        final names = allStudySubjectNames();
        return AlertDialog(
          title: Text('${wdName(d)}  ${_hm2(h, 0)}-${_hm2((h + 1) % 24, 0)}'),
          content: SizedBox(
            width: double.maxFinite,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (here.isNotEmpty) ...[
                    Text(tx('Bu saatte'),
                        style: TextStyle(color: p.soft, fontSize: 12)),
                    for (final r in here)
                      ListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        title: Text(r.subj),
                        subtitle: r.topic.isEmpty ? null : Text(r.topic),
                        trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                          IconButton(
                            visualDensity: VisualDensity.compact,
                            tooltip: tx('Konu yaz'),
                            icon: const Icon(Icons.edit_note_rounded),
                            onPressed: () async {
                              final t = await askText(ctx, tx('Konu'),
                                  initial: r.topic, label: r.subj);
                              if (t != null) {
                                store.updateStudyPlan(r, topic: t);
                                setS(() {});
                              }
                            },
                          ),
                          IconButton(
                            visualDensity: VisualDensity.compact,
                            tooltip: tx('Çıkar'),
                            icon: const Icon(Icons.delete_outline_rounded),
                            onPressed: () async {
                              await Notifier.cancelPlan(r);
                              store.deleteStudyPlan(r.id);
                              setS(() {});
                            },
                          ),
                        ]),
                      ),
                    const Divider(),
                  ],
                  Text(tx('Ders seç'),
                      style: TextStyle(color: p.soft, fontSize: 12)),
                  SizedBox(
                    height: 200,
                    child: ListView(
                      children: [
                        for (final n in names)
                          ListTile(
                            dense: true,
                            visualDensity: VisualDensity.compact,
                            contentPadding: EdgeInsets.zero,
                            leading: Icon(
                                sel == n
                                    ? Icons.radio_button_checked_rounded
                                    : Icons.radio_button_off_rounded,
                                size: 20,
                                color: sel == n ? p.accent : p.soft),
                            title: Text(n, style: const TextStyle(fontSize: 14)),
                            onTap: () => setS(() => sel = sel == n ? '' : n),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 6),
                  TextField(
                    controller: free,
                    decoration: InputDecoration(
                      isDense: true,
                      labelText: tx('Ders dışı bir şey yaz (isteğe bağlı)'),
                      border: const OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: topic,
                    decoration: InputDecoration(
                      isDense: true,
                      labelText: tx('Konu (isteğe bağlı)'),
                      border: const OutlineInputBorder(),
                    ),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx), child: Text(tx('Kapat'))),
            FilledButton(
              onPressed: () async {
                final items = [
                  if (sel.isNotEmpty) sel,
                  if (free.text.trim().isNotEmpty) free.text.trim(),
                ];
                if (items.isEmpty) return;
                for (final n in items) {
                  final exists = store
                      .studyPlanOf(store.studyProg.id)
                      .any((r) => r.day == d && r.sh == h && r.subj == n);
                  if (!exists) {
                    final x = store.addStudyPlan(
                        d, n, h, 0, (h + 1) % 24, 0, false,
                        prog: store.studyProg.id, topic: topic.text);
                    await Notifier.syncPlan(x);
                  }
                }
                free.clear();
                topic.clear();
                setS(() => sel = '');
              },
              child: Text(tx('Ekle')),
            ),
          ],
        );
      }),
    );
    free.dispose();
    topic.dispose();
  }

  // ---------- GÜN GÜN: gün çipleri + günler arası kaydırma ----------
  Widget _dayView(Pal p, List<StudyPlan> rows) {
    final today = DateTime.now().weekday;
    final dl = store.studyProg.days;
    if (!dl.contains(_day)) _day = dl.first;
    return Column(
      children: [
        SizedBox(
          height: 52,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.fromLTRB(12, 4, 12, 6),
            children: [
              for (final d in dl)
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(
                        '${wdShort(d)}${rows.any((r) => r.day == d) ? ' · ${rows.where((r) => r.day == d).length}' : ''}'
                        '${d == today ? ' •' : ''}'),
                    selected: _day == d,
                    onSelected: (_) {
                      setState(() => _day = d);
                      _pc.animateToPage(dl.indexOf(d),
                          duration: const Duration(milliseconds: 250),
                          curve: Curves.easeOut);
                    },
                  ),
                ),
            ],
          ),
        ),
        Expanded(
          child: PageView.builder(
            controller: _pc,
            itemCount: dl.length,
            onPageChanged: (i) => setState(() => _day = dl[i]),
            itemBuilder: (context, i) => _dayPage(p, rows, dl[i]),
          ),
        ),
      ],
    );
  }

  Widget _dayPage(Pal p, List<StudyPlan> all, int d) {
    final rows = all.where((r) => r.day == d).toList()
      ..sort((a, b) => (a.sh * 60 + a.sm).compareTo(b.sh * 60 + b.sm));
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 90),
      children: [
        Text(wdName(d),
            style: TextStyle(
                color: p.ink, fontWeight: FontWeight.w800, fontSize: 22)),
        const SizedBox(height: 8),
        if (rows.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 24),
            child: Text(tx('Bu gün için ders yok.'),
                textAlign: TextAlign.center, style: TextStyle(color: p.soft)),
          ),
        for (final r in rows)
          Container(
            margin: const EdgeInsets.only(bottom: 8),
            decoration: BoxDecoration(
              color: p.card,
              borderRadius: BorderRadius.circular(12),
              border: Border(
                left: BorderSide(color: _toneOf(r.subj), width: 5),
                top: BorderSide(color: p.line),
                right: BorderSide(color: p.line),
                bottom: BorderSide(color: p.line),
              ),
            ),
            child: ListTile(
              onTap: _ro ? null : () => _open(d),
              title: Text(r.subj,
                  style: TextStyle(color: p.ink, fontWeight: FontWeight.w600)),
              subtitle: Text(
                  '${_hm2(r.sh, r.sm)}–${_hm2(r.eh, r.em)}'
                  '${r.topic.isEmpty ? '' : '\n${r.topic}'}',
                  style: TextStyle(color: p.soft)),
              trailing: _ro
                  ? (r.remind
                      ? Icon(Icons.notifications_active_rounded,
                          size: 18, color: p.soft)
                      : null)
                  : Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Switch(
                    value: r.remind,
                    onChanged: (v) async {
                      store.updateStudyPlan(r, remind: v);
                      await Notifier.syncPlan(r);
                      if (v) await permissionMessage();
                    },
                  ),
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    icon: const Icon(Icons.delete_outline_rounded),
                    onPressed: () => _delete(r),
                  ),
                ],
              ),
            ),
          ),
        const SizedBox(height: 4),
        Text(
            _ro
                ? tx('Günler arasında sağa / sola kaydır.')
                : tx('Hatırlatma isteğe bağlıdır; açık olan derslerin başlangıç saatinde bildirim gelir. Günler arasında sağa / sola kaydır.'),
            style: TextStyle(color: p.soft, fontSize: 12)),
      ],
    );
  }
}

// ---------------------------------------------------------------
// DERS EKLEME EKRANI (1.25.86): dersler → günler → saatler → Ekle; altta seçili günlerin programı
// ---------------------------------------------------------------
class _PlanBuilderPage extends StatefulWidget {
  final int day;
  const _PlanBuilderPage({required this.day});

  @override
  State<_PlanBuilderPage> createState() => _PlanBuilderPageState();
}

/// 1.25.86: Ders ekle — 1) dersleri seç (çoklu, isim sıralı) 2) günleri seç 3) saatleri seç
/// 4) Ekle. Altta seçili günlerin programı görünür; mavi çipe dokununca ders programdan kalkar.
class _PlanBuilderPageState extends State<_PlanBuilderPage> {
  static const _blue = Color(0xFF4F8EF7);
  late final Set<int> _days = {
    store.studyProg.days.contains(widget.day)
        ? widget.day
        : store.studyProg.days.first
  };
  final Set<String> _subs = {};
  final Set<int> _hours = {};
  bool _rem = false;

  String get _prog => store.studyProg.id;

  List<String> get _custom {
    final t = store.pStr('spSubj');
    return t.isEmpty ? [] : t.split(';').where((x) => x.trim().isNotEmpty).toList();
  }

  /// Gruplar kendi içinde isim sıralı
  List<(String, List<String>)> _groups() {
    final seen = <String>{};
    List<String> uniq(Iterable<String> l) {
      final r = [for (final n in l) if (seen.add(n.toLowerCase())) n];
      r.sort((a, b) => _trKey(a).compareTo(_trKey(b)));
      return r;
    }

    final lgs = uniq(studySubjects.where((s) => s.group == 'lgs').map((s) => s.name));
    final dil = uniq(studySubjects.where((s) => s.group == 'dil').map((s) => s.name));
    final other = uniq([..._custom, for (final r in store.studyPlan) r.subj]);
    return [
      (tx('LGS dersleri'), lgs),
      (tx('Yabancı dil'), dil),
      (tx('Diğer dersler'), other),
    ];
  }

  Future<void> _addSubject() async {
    final n = await askText(context, tx('Ders ekle'), label: tx('Ders adı'));
    if (n == null || n.trim().isEmpty) return;
    final l = _custom;
    if (!l.any((x) => x.toLowerCase() == n.trim().toLowerCase())) l.add(n.trim());
    store.setProf('spSubj', l.join(';'));
    setState(() => _subs.add(n.trim()));
  }

  Future<void> _dropSubject(String n) async {
    if (!_custom.contains(n)) return;
    final ok = await confirmDialog(
        context, tx('"{0}" ders listesinden kaldırılsın mı?', [n]),
        tx('Programdaki kayıtlar silinmez.'),
        okLabel: tx('Kaldır'));
    if (!ok) return;
    store.setProf('spSubj', (_custom..remove(n)).join(';'));
    setState(() => _subs.remove(n));
  }

  bool get _ready => _subs.isNotEmpty && _days.isNotEmpty && _hours.isNotEmpty;

  /// Seçili ders × gün × saat kombinasyonlarının hepsini ekler (olanlar atlanır)
  Future<void> _addAll() async {
    final cur = store.studyPlanOf(_prog);
    var added = 0;
    var asked = false;
    for (final d in _days) {
      for (final h in _hours) {
        for (final s in _subs) {
          if (cur.any((r) => r.day == d && r.sh == h && r.subj == s)) continue;
          final n = store.addStudyPlan(d, s, h, 0, (h + 1) % 24, 0, _rem, prog: _prog);
          await Notifier.syncPlan(n);
          added++;
          if (_rem && !asked) {
            asked = true;
            await permissionMessage();
          }
        }
      }
    }
    if (!mounted) return;
    setState(() {
      _subs.clear();
      _hours.clear();
    });
    final m = ScaffoldMessenger.of(context);
    m.hideCurrentSnackBar();
    m.showSnackBar(SnackBar(content: Text(tx('{0} ders eklendi', ['$added']))));
  }

  Future<void> _removeRow(StudyPlan r) async {
    await Notifier.cancelPlan(r);
    store.deleteStudyPlan(r.id);
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final p = palOf(context);
    Widget label(String t) => Padding(
          padding: const EdgeInsets.only(top: 12, bottom: 4),
          child: Text(t,
              style: TextStyle(
                  color: p.soft, fontSize: 12.5, fontWeight: FontWeight.w700)),
        );
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final rows = store.studyPlanOf(_prog);
        final days = _days.toList()..sort();
        return AmbScaffold(
          kind: 'study',
          backgroundColor: ambBg(p),
          appBar: AppBar(title: Text(tx('Ders ekle'))),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(14, 4, 14, 40),
            children: [
              label(tx('1. Dersler (birden fazla seçilebilir)')),
              for (final g in _groups())
                if (g.$2.isNotEmpty || g.$1 == tx('Diğer dersler')) ...[
                  Padding(
                    padding: const EdgeInsets.only(top: 4, bottom: 2),
                    child: Text(g.$1, style: TextStyle(color: p.soft, fontSize: 11)),
                  ),
                  Wrap(
                    spacing: 5,
                    runSpacing: 0,
                    children: [
                      for (final n in g.$2)
                        GestureDetector(
                          onLongPress: () => _dropSubject(n),
                          child: FilterChip(
                            visualDensity: VisualDensity.compact,
                            materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            showCheckmark: false,
                            labelPadding: const EdgeInsets.symmetric(horizontal: 2),
                            label: Text(n, style: const TextStyle(fontSize: 11)),
                            selected: _subs.contains(n),
                            selectedColor: _blue.withOpacity(p.dark ? 0.55 : 0.35),
                            onSelected: (v) =>
                                setState(() => v ? _subs.add(n) : _subs.remove(n)),
                          ),
                        ),
                      if (g.$1 == tx('Diğer dersler'))
                        ActionChip(
                          visualDensity: VisualDensity.compact,
                          materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          avatar: const Icon(Icons.add_rounded, size: 14),
                          label: Text(tx('Ders ekle'),
                              style: const TextStyle(fontSize: 11)),
                          onPressed: _addSubject,
                        ),
                    ],
                  ),
                ],
              label(tx('2. Günler')),
              Wrap(
                spacing: 6,
                children: [
                  for (final d in store.studyProg.days)
                    FilterChip(
                      visualDensity: VisualDensity.compact,
                      label: Text(wdShort(d)),
                      selected: _days.contains(d),
                      onSelected: (v) => setState(() {
                        if (v) {
                          _days.add(d);
                        } else if (_days.length > 1) {
                          _days.remove(d);
                        }
                      }),
                    ),
                ],
              ),
              label(tx('3. Saatler (1 saatlik)')),
              Wrap(
                spacing: 5,
                runSpacing: 0,
                children: [
                  for (var h = store.studyProg.h0; h <= store.studyProg.h1; h++)
                    FilterChip(
                      visualDensity: VisualDensity.compact,
                      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      showCheckmark: false,
                      labelPadding: const EdgeInsets.symmetric(horizontal: 2),
                      label: Text('${_hm2(h, 0)}-${_hm2((h + 1) % 24, 0)}',
                          style: const TextStyle(fontSize: 11)),
                      selected: _hours.contains(h),
                      onSelected: (v) =>
                          setState(() => v ? _hours.add(h) : _hours.remove(h)),
                    ),
                ],
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                dense: true,
                title: Text(tx('Başlangıçta hatırlat')),
                value: _rem,
                onChanged: (v) => setState(() => _rem = v),
              ),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: _ready ? _addAll : null,
                  icon: const Icon(Icons.add_rounded),
                  label: Text(tx('Ekle')),
                ),
              ),
              label(tx('Seçili günlerin programı (kaldırmak için dokun)')),
              for (final d in days) ...[
                Padding(
                  padding: const EdgeInsets.only(top: 6, bottom: 2),
                  child: Text(wdName(d),
                      style: TextStyle(
                          color: p.ink, fontWeight: FontWeight.w800, fontSize: 14)),
                ),
                if (!rows.any((r) => r.day == d))
                  Text(tx('Bu gün için ders yok.'),
                      style: TextStyle(color: p.soft, fontSize: 12))
                else
                  Wrap(spacing: 5, runSpacing: 0, children: [
                    for (final r in (rows.where((r) => r.day == d).toList()
                      ..sort((a, b) {
                        final c = (a.sh * 60 + a.sm).compareTo(b.sh * 60 + b.sm);
                        return c != 0 ? c : _trKey(a.subj).compareTo(_trKey(b.subj));
                      })))
                      InputChip(
                        visualDensity: VisualDensity.compact,
                        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        backgroundColor: _blue.withOpacity(p.dark ? 0.5 : 0.3),
                        label: Text('${_hm2(r.sh, r.sm)} ${r.subj}',
                            style: const TextStyle(fontSize: 11)),
                        onPressed: () => _removeRow(r),
                      ),
                  ]),
              ],
            ],
          ),
        );
      },
    );
  }
}

class _CardDialog extends StatefulWidget {
  final String front, exp, ex;
  const _CardDialog({required this.front, required this.exp, required this.ex});

  @override
  State<_CardDialog> createState() => _CardDialogState();
}

class _CardDialogState extends State<_CardDialog> {
  late final TextEditingController _f = TextEditingController(text: widget.front);
  late final TextEditingController _e = TextEditingController(text: widget.exp);
  late final TextEditingController _x = TextEditingController(text: widget.ex);

  @override
  void dispose() {
    _f.dispose();
    _e.dispose();
    _x.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.front.isEmpty && widget.exp.isEmpty
          ? tx('Yeni kart')
          : tx('Kartı düzenle')),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _f,
              autofocus: true,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(labelText: tx('Kelime / deyim')),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _e,
              minLines: 1,
              maxLines: 4,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(labelText: tx('Açıklama')),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _x,
              minLines: 1,
              maxLines: 4,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(labelText: tx('Örnek cümle')),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(context), child: Text(tx('Vazgeç'))),
        FilledButton(
          onPressed: () {
            if (_f.text.trim().isEmpty) return;
            Navigator.pop(context, [_f.text, _e.text, _x.text]);
          },
          child: Text(tx('Kaydet')),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------
// Tekrar: kart gelir; Biliyorum / Bilmiyorum
// ---------------------------------------------------------------
class _ReviewPage extends StatefulWidget {
  final String title;
  final List<_Item> items;
  const _ReviewPage(this.title, this.items);

  @override
  State<_ReviewPage> createState() => _ReviewPageState();
}

class _ReviewPageState extends State<_ReviewPage> {
  late final List<_Item> _q = List.of(widget.items)..shuffle(Random());
  bool _shown = false; // Bilmiyorum -> açıklama gösteriliyor
  bool _flip = false; // 1.25.99: İngilizce kelime kartı arka yüzde mi
  int _known = 0;
  late final int _total = widget.items.length;

  void _know() {
    final c = _q.removeAt(0);
    store.studyKnow(c.id);
    _known++;
    setState(() {
      _shown = false;
      _flip = false;
    });
  }

  /// Konu özeti parçası ve soru-cevap değil: içerik baştan görünür
  bool _plain(_Item c) => _isSum(c.topic) && !c.exp.contains('||');

  void _dontKnow() {
    store.studyForget(_q.first.id);
    if (_plain(_q.first)) {
      _next(); // içerik zaten görünüyordu; kart sona gider
    } else {
      setState(() {
        _shown = true;
        _flip = true; // kelime kartı: Türkçe karşılık için çevrilir
      });
    }
  }

  void _next() {
    // Bilinmeyen kart sıranın sonuna gider; oturumda tekrar karşına çıkar
    final c = _q.removeAt(0);
    _q.add(c);
    setState(() {
      _shown = false;
      _flip = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final p = palOf(context);
    final done = _q.isEmpty;
    return AmbScaffold(kind: 'study', 
      backgroundColor: ambBg(p),
      appBar: AppBar(title: Text(widget.title, maxLines: 1)),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: done ? _finished(p) : _card(p),
        ),
      ),
    );
  }

  Widget _finished(Pal p) => Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.check_circle_outline_rounded, size: 72, color: p.accent),
            const SizedBox(height: 12),
            Text(tx('Tekrar bitti'),
                style: TextStyle(
                    fontSize: 22, fontWeight: FontWeight.w700, color: p.ink)),
            const SizedBox(height: 6),
            Text(tx('{0} kart bilindi.', ['$_known']),
                style: TextStyle(color: p.soft)),
            const SizedBox(height: 20),
            FilledButton(
                onPressed: () => Navigator.pop(context), child: Text(tx('Tamam'))),
          ],
        ),
      );

  /// 1.25.99: kelime kartı: ortalamanın biraz üstünde, daraltılmış; dokununca 3B çevrilir.
  /// Ön yüz: İngilizce kelime + İngilizce örnek cümle. Arka yüz: Türkçe karşılık + cümlenin Türkçesi.
  Widget _flipCard(Pal p, _Item c) => LayoutBuilder(builder: (context, bc) {
        final h = bc.maxHeight * 0.62;
        return Align(
          alignment: const Alignment(0, -0.3),
          child: GestureDetector(
            onTap: () => setState(() => _flip = !_flip),
            child: TweenAnimationBuilder<double>(
              tween: Tween<double>(begin: 0, end: _flip ? 1 : 0),
              duration: const Duration(milliseconds: 450),
              curve: Curves.easeInOut,
              builder: (context, v, _) {
                final back = v > 0.5;
                return Transform(
                  alignment: Alignment.center,
                  transform: Matrix4.identity()
                    ..setEntry(3, 2, 0.0012)
                    ..rotateY(v * pi),
                  child: Transform(
                    alignment: Alignment.center,
                    // arka yüz ayna görüntüsü olmasın diye yarım tur geri çevrilir
                    transform: Matrix4.identity()..rotateY(back ? pi : 0),
                    child: _face(p, c, back, h),
                  ),
                );
              },
            ),
          ),
        );
      });

  Widget _face(Pal p, _Item c, bool back, double h) {
    final en = _exEn(c.ex);
    final tr = _exTr(c.ex);
    return Container(
      height: h,
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: p.card,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: p.line),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (!back) ...[
            Text(c.front,
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 30, fontWeight: FontWeight.w800, color: p.ink)),
            if (en.isNotEmpty) ...[
              const SizedBox(height: 18),
              Text(en,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                      fontSize: 17, fontStyle: FontStyle.italic, color: p.soft, height: 1.4)),
            ],
            const SizedBox(height: 22),
            Icon(Icons.touch_app_outlined, size: 22, color: p.soft.withOpacity(0.4)),
          ] else ...[
            Text(c.exp,
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800, color: p.ink)),
            if (tr.isNotEmpty) ...[
              const SizedBox(height: 18),
              Text(tr,
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 16, color: p.ink, height: 1.4)),
            ],
            if (en.isNotEmpty) ...[
              const SizedBox(height: 10),
              Text(en,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                      fontSize: 14, fontStyle: FontStyle.italic, color: p.soft, height: 1.4)),
            ],
          ],
        ],
      ),
    );
  }

  Widget _card(Pal p) {
    final c = _q.first;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(tx('Kalan: {0} / {1}', ['${_q.length}', '$_total']),
            textAlign: TextAlign.center,
            style: TextStyle(color: p.soft, fontSize: 12.5)),
        const SizedBox(height: 4),
        LinearProgressIndicator(value: _total == 0 ? 0 : _known / _total),
        const SizedBox(height: 16),
        Expanded(
          child: _engVocab(c.topic) ? _flipCard(p, c) : Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: p.card,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: p.line),
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const SizedBox(height: 12),
                  Text(c.front,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                          fontSize: _isSum(c.topic) ? 21 : 26,
                          fontWeight: FontWeight.w700,
                          color: p.ink)),
                  if (_plain(c)) ...[
                    const SizedBox(height: 18),
                    Text(c.exp,
                        style: TextStyle(fontSize: 17, color: p.ink, height: 1.5)),
                  ] else if (_isSum(c.topic)) ...[
                    const SizedBox(height: 18),
                    Text(c.exp.split('||').first.trim(),
                        style: TextStyle(fontSize: 18, color: p.ink, height: 1.5)),
                    if (_shown) ...[
                      const SizedBox(height: 18),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: p.accent.withOpacity(0.12),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                            c.exp.substring(c.exp.indexOf('||') + 2).trim(),
                            style: TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.w600,
                                color: p.ink,
                                height: 1.45)),
                      ),
                    ],
                  ] else if (_shown) ...[
                    const SizedBox(height: 22),
                    if (c.exp.isNotEmpty)
                      Text(c.exp,
                          textAlign: TextAlign.center,
                          style: TextStyle(fontSize: 17, color: p.ink, height: 1.4)),
                    if (c.ex.isNotEmpty) ...[
                      const SizedBox(height: 14),
                      Text(c.ex,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                              fontSize: 15,
                              fontStyle: FontStyle.italic,
                              color: p.soft,
                              height: 1.4)),
                    ],
                  ],
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 14),
        if (!_shown)
          Row(
            children: [
              Expanded(
                child: SizedBox(
                  height: 54,
                  child: OutlinedButton.icon(
                    onPressed: _dontKnow,
                    icon: const Icon(Icons.close_rounded),
                    label: Text(tx('Bilmiyorum')),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: SizedBox(
                  height: 54,
                  child: FilledButton.icon(
                    onPressed: _know,
                    icon: const Icon(Icons.check_rounded),
                    label: Text(tx('Biliyorum')),
                  ),
                ),
              ),
            ],
          )
        else
          SizedBox(
            height: 54,
            child: FilledButton(onPressed: _next, child: Text(tx('Anladım, devam'))),
          ),
      ],
    );
  }
}


/// Soru + dokununca açılan cevap ("soru || cevap" biçimindeki bilgiler)
class _Reveal extends StatefulWidget {
  final String text;
  final String answer;
  const _Reveal({super.key, required this.text, required this.answer});

  @override
  State<_Reveal> createState() => _RevealState();
}

class _RevealState extends State<_Reveal> {
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    final p = palOf(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(widget.text,
            style: TextStyle(color: p.ink, fontSize: 14, height: 1.4)),
        const SizedBox(height: 4),
        if (_open)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: p.accent.withOpacity(0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(widget.answer,
                style: TextStyle(
                    color: p.ink,
                    fontSize: 14,
                    height: 1.4,
                    fontWeight: FontWeight.w600)),
          )
        else
          TextButton(
            style: TextButton.styleFrom(
                padding: EdgeInsets.zero,
                minimumSize: const Size(0, 30),
                alignment: Alignment.centerLeft),
            onPressed: () => setState(() => _open = true),
            child: Text(tx('Cevabı göster')),
          ),
      ],
    );
  }
}


// ---------------------------------------------------------------
// Soru kalıpları: LGS'de sık çıkan soru tipleri ve çözüm yolları
// ---------------------------------------------------------------
class _PatternPage extends StatelessWidget {
  final String sid;
  const _PatternPage(this.sid);

  Widget _sec(Pal p, IconData icon, Color c, String title, String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 20, color: c),
              const SizedBox(width: 8),
              Expanded(
                child: Text(title,
                    style: TextStyle(
                        fontSize: 15.5, fontWeight: FontWeight.w800, color: c)),
              ),
            ],
          ),
          const SizedBox(height: 5),
          Text(text,
              style: TextStyle(fontSize: 14.5, height: 1.45, color: p.ink)),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = palOf(context);
    final s = _subj(sid);
    final list = studyPatterns[sid] ?? const <List<String>>[];
    return AmbScaffold(kind: 'study', 
      backgroundColor: ambBg(p),
      appBar: AppBar(
          title: Text('${s?.name ?? ''} • ${tx('Soru kalıpları')}', maxLines: 1)),
      body: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          Text(
              tx('LGS’de sık çıkan soru tipleri. Her kalıbın sorusunu, ne ölçtüğünü, nelere bakman gerektiğini, tuzaklarını ve çözüm adımlarını oku. Bu notlar genel bilgidir; resmî kaynaklarla tek tek doğrulanmamıştır.'),
              style: TextStyle(color: p.soft, fontSize: 12.5, height: 1.4)),
          const SizedBox(height: 12),
          for (var i = 0; i < list.length; i++)
            Container(
              margin: const EdgeInsets.only(bottom: 10),
              decoration: BoxDecoration(
                color: p.card,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: p.line),
              ),
              child: Theme(
                data: Theme.of(context)
                    .copyWith(dividerColor: Colors.transparent),
                child: ExpansionTile(
                  key: PageStorageKey('pat_${sid}_$i'),
                  tilePadding: const EdgeInsets.symmetric(horizontal: 14),
                  childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                  expandedCrossAxisAlignment: CrossAxisAlignment.start,
                  leading: CircleAvatar(
                    radius: 16,
                    backgroundColor: p.accent.withOpacity(0.18),
                    child: Text('${i + 1}',
                        style: TextStyle(
                            color: p.ink, fontWeight: FontWeight.w800)),
                  ),
                  title: Text(list[i][0],
                      style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                          color: p.ink)),
                  subtitle: Padding(
                    padding: const EdgeInsets.only(top: 3),
                    child: Text(list[i][1],
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                            fontSize: 12.5,
                            fontStyle: FontStyle.italic,
                            color: p.soft)),
                  ),
                  children: [
                    _sec(p, Icons.help_outline_rounded, const Color(0xFF3E9FD6),
                        tx('Soru kökü'), list[i][1]),
                    _sec(p, Icons.lightbulb_outline_rounded,
                        const Color(0xFFC9A227), tx('Bu soru ne ölçüyor?'),
                        list[i][2]),
                    _sec(p, Icons.search_rounded, const Color(0xFF2E9E6B),
                        tx('Soruda ne aramalıyız?'), list[i][3]),
                    _sec(p, Icons.warning_amber_rounded,
                        const Color(0xFFD1495B),
                        tx('Tuzaklar / olmaması gerekenler'), list[i][4]),
                    _sec(p, Icons.format_list_numbered_rounded,
                        const Color(0xFF8A6FD1), tx('Çözüm adımları'),
                        list[i][5]),
                    _sec(p, Icons.edit_note_rounded, const Color(0xFFE8883A),
                        tx('Örnek'), list[i][6]),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
