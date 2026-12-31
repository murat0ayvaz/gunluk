import 'dart:async';
import 'package:flutter_tts/flutter_tts.dart';
import 'dart:convert';
import 'dart:math' as math;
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
import 'links.dart' show LinkPin;
import 'studydata.dart';
import 'studyex.dart'; // 1.25.106: örnek cümleler / alıştırmalar
import 'studyex_b.dart';
import 'studyex_c.dart'; // 1.25.109: karta özel setler
import 'studypatterns.dart';
import 'studypat_ing.dart';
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

/// 1.25.105: ders sayfasındaki konu gruplarının açık/kapalı durumu (prof 'grpOpen' = {"ders|grup": true})
bool _grpOpen(String sid, String grp) {
  try {
    final m = jsonDecode(store.pStr('grpOpen', '{}')) as Map;
    return m['$sid|$grp'] == true;
  } catch (_) {
    return false;
  }
}

void _grpSet(String sid, String grp, bool v) {
  Map m;
  try {
    m = Map.from(jsonDecode(store.pStr('grpOpen', '{}')) as Map);
  } catch (_) {
    m = {};
  }
  if (v) {
    m['$sid|$grp'] = true;
  } else {
    m.remove('$sid|$grp');
  }
  store.setProf('grpOpen', jsonEncode(m));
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

/// 1.25.106: İngilizce (LGS) "Genel tekrar" grubu kaldırıldı ("Ünite özetleri (8. sınıf)" ve "Kelime").
/// Veriler silinmez; yalnızca listelerde, aramada, tekrar ve sayılarda görünmez.
const _hiddenTopics = {'lgs_ing.s0', 'lgs_ing.0'};

/// 1.25.106: konunun örnek cümleleri / alıştırmaları ([soru, cevap])
List<List<String>> _exOf(String topicId) => studyEx[topicId] ?? studyExB[topicId] ?? const <List<String>>[];

/// 1.25.109: derse göre ad. Türkçe ve İngilizce "Örnek cümleler", diğer dersler "Örnekler".
String _exName(String topicId) {
  final sid = topicId.split('.').first;
  return (sid == 'lgs_tr' || sid == 'lgs_ing' || sid == 'dil_en') ? tx('Örnek cümleler') : tx('Örnekler');
}

/// 1.25.109: konu adı (kimlikten)
String _tnameOf(String id) {
  final sj = _subj(id.split('.').first);
  if (sj == null) return '';
  for (final t in sj.topics) {
    if (t.id == id) return t.name;
  }
  return '';
}

/// 1.25.109: çalışma kartı (ön yüz, arka yüz, isteğe bağlı örnek cümle ve çevirisi)
class _SC {
  final String front, back, extra, extraBack, tag, itemId;
  final bool open; // arka yüz baştan açık mı (Örnekler sekmesi)
  const _SC(this.front, this.back,
      {this.extra = '', this.extraBack = '', this.tag = '', this.itemId = '', this.open = false});
}

/// 1.25.109: çalışma kartı sekmeleri. İngilizce konularda Kelimeler ve Kalıplar (her kalıp cümlesi tek kart),
/// ayrıca Örnekler (çözümü açık; kolay ilk yarı) ve Sorular (cevap gizli; kalan yarı).
/// cardKey doluysa yalnızca o karta özel set gösterilir.
List<(String, List<_SC>)> _cardTabs(String topicId, String? cardKey) {
  final tabs = <(String, List<_SC>)>[];
  if (cardKey == null) {
    final words = <_SC>[];
    final phr = <_SC>[];
    for (final i in _itemsOf(topicId)) {
      if (i.topic == topicId && _isSum(topicId)) continue;
      final tn = _tnameOf(i.topic);
      if (tn.contains('alıp')) {
        for (final ln in i.ex.split('\n')) {
          final k = ln.indexOf(' — ');
          if (k <= 0) continue;
          phr.add(_SC(ln.substring(0, k).trim(), ln.substring(k + 3).trim(), tag: i.exp));
        }
      } else if (tn.contains('elime')) {
        final parts = i.ex.split('##');
        words.add(_SC(i.front, i.exp,
            extra: parts[0].trim(), extraBack: parts.length > 1 ? parts[1].trim() : '', itemId: i.id));
      }
    }
    if (words.isNotEmpty) tabs.add((tx('Kelimeler'), words));
    if (phr.isNotEmpty) tabs.add((tx('Kalıplar'), phr));
  }
  final list = cardKey == null ? _exOf(topicId) : (studyExCard[cardKey] ?? const <List<String>>[]);
  if (list.isNotEmpty) {
    final h = list.length >= 4 ? list.length ~/ 2 : 0;
    if (h > 0) tabs.add((_exName(topicId), [for (final e in list.sublist(0, h)) _SC(e[0], e[1], open: true)]));
    tabs.add((tx('Sorular'), [for (final e in list.sublist(h)) _SC(e[0], e[1])]));
  }
  return tabs;
}

List<_TopicRef> _topicsOf(StudySubjectDef s) {
  final raw = <_TopicRef>[
    for (final t in studySummaries)
      if (t.subj == s.id ||
          (s.id == 'dil_en' &&
              t.subj == 'lgs_ing' &&
              (t.grp == 'Gramer ve kalıplar' ||
                  t.grp.startsWith('Okuma'))))
        if (!_hiddenTopics.contains(t.id)) _TopicRef(t.id, t.name, false, t.grp),
    for (final t in s.topics)
      if (!_under.containsKey(t.id) && !_hiddenTopics.contains(t.id))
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
              // 1.25.99: tüm derslerde konu arama
              if (list.isNotEmpty)
                IconButton(
                  tooltip: tx('Konu ara'),
                  icon: const Icon(Icons.search_rounded),
                  onPressed: () => Navigator.of(context)
                      .push(slideFromRight(_StudySearchPage(list, tx('Tüm derslerde ara')))),
                ),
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
          appBar: AppBar(title: Text(s.name, maxLines: 1), actions: [
            LinkPin(link: 'in:study:subj:${s.id}', label: s.name), // 1.25.100: ders kısayolu
            IconButton(
              tooltip: tx('Konu ara'),
              icon: const Icon(Icons.search_rounded),
              onPressed: () => Navigator.of(context)
                  .push(slideFromRight(_StudySearchPage([s], s.name))),
            ),
          ]),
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
                      '${sid == 'lgs_ing' ? ingPatterns().length : studyPatterns[sid]!.length}'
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
          appBar: AppBar(title: Text(tx('Ders çalış'), maxLines: 1), actions: [
            IconButton(
              tooltip: tx('Konu ara'),
              icon: const Icon(Icons.search_rounded),
              onPressed: () => Navigator.of(context)
                  .push(slideFromRight(_StudySearchPage([s], s.name))),
            ),
          ]),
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
              // 1.25.105: başlıklı konular (Anlam bilgisi, Dil bilgisi...) kapalı grup kartı; sağdaki okla açılır
              for (var i = 0; i < topics.length; i++) ...[
                if (topics[i].grp.isEmpty)
                  _topicTile(context, p, topics[i])
                else if (i == 0 || topics[i - 1].grp != topics[i].grp)
                  _groupBlock(context, p, [
                    for (var j = i; j < topics.length && topics[j].grp == topics[i].grp; j++) topics[j]
                  ]),
              ],
            ],
          ),
        );
      },
    );
  }

  /// Grup kartı: başlık + konu / bilgi sayısı + ok; açıkken konular içeride listelenir
  Widget _groupBlock(BuildContext context, Pal p, List<_TopicRef> ts) {
    final grp = ts.first.grp;
    final open = _grpOpen(sid, grp);
    final bilgi = ts.fold<int>(0, (a, t) => a + _itemsOf(t.id).length);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Column(children: [
        Material(
          color: p.card,
          borderRadius: BorderRadius.circular(16),
          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: () => _grpSet(sid, grp, !open),
            child: Container(
              padding: const EdgeInsets.fromLTRB(16, 14, 10, 14),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: p.line),
              ),
              child: Row(children: [
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(tx(grp),
                        style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800, color: p.ink)),
                    const SizedBox(height: 2),
                    Text(tx('{0} konu • {1} bilgi', ['${ts.length}', '$bilgi']),
                        style: TextStyle(fontSize: 13, color: p.soft)),
                  ]),
                ),
                Icon(open ? Icons.keyboard_arrow_up_rounded : Icons.keyboard_arrow_down_rounded,
                    size: 30, color: p.ink),
              ]),
            ),
          ),
        ),
        if (open)
          Padding(
            padding: const EdgeInsets.only(left: 18, top: 8),
            child: Column(children: [for (final t in ts) _topicTile(context, p, t)]),
          ),
      ]),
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
  final Set<int> _gOpen = {0}; // 1.25.105: açık kelime grupları (ilk grup açık başlar)
  final Set<String> _gramOpen = {}; // 1.25.105: açık gramer kartları
  final Set<String> _secOpen = {'k'}; // 1.25.106: ünite sayfasında açık bölümler (k=Konular, g=Gramer, w=Kelimeler)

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

  Future<void> _note(BuildContext context, StudyNote? n) => _editNoteFor(context, topicId, n);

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
              LinkPin(link: 'in:study:topic:$sid:$topicId', label: name), // 1.25.100: konu kısayolu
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
              // 1.25.109: sol üstte "Çalışma kartları" (kelime, kalıp, örnek, soru kartları), sağda tekrar listesine ekle
              if (_cardTabs(topicId, null).isNotEmpty || notInRev.length > 1)
                Row(children: [
                  if (_cardTabs(topicId, null).isNotEmpty) _exLink(context),
                  const Spacer(),
                  if (notInRev.length > 1)
                    TextButton.icon(
                      onPressed: () => store.studyAddRev(notInRev.map((i) => i.id)),
                      icon: const Icon(Icons.playlist_add_rounded, size: 18),
                      label: Text(tx('Hepsini tekrar listesine ekle')),
                    ),
                ]),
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
              ..._itemWidgets(context, p, items),
              const SizedBox(height: 14),
              _header(p, tx('Notlar'), Icons.sticky_note_2_outlined,
                  () => _note(context, null)),
              if (notes.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Text(tx('Bu konuya henüz not yazılmadı.'),
                      style: TextStyle(color: p.soft, fontSize: 13)),
                ),
              for (final n in notes) _noteCard(context, p, n, topicId),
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

  /// 1.25.105: gramer / kalıp kartı mı? (İngilizce konuda çok satırlı "English — Türkçe" örnekli kart)
  bool _isGram(_Item i) => _engVocab(i.topic) && (i.ex.contains('\n') || i.front.contains(' + '));

  /// 1.25.106: ünite sayfası mı? (Ünite 1-10: Konular / Gramer / Kelimeler açılır bölümleri)
  bool _isUnit(String id) => id.startsWith('lgs_ing.s') && _underOf(id).isNotEmpty;

  String _topicNameOf(String id) {
    final sj = _subj(id.split('.').first);
    if (sj == null) return '';
    for (final t in sj.topics) {
      if (t.id == id) return t.name;
    }
    return '';
  }

  /// 1.25.106: bölüm sınıflandırması. Gramer: "Gramer ..." / "Sık yapılan hata" özet parçaları,
  /// kalıp kartları ve çok satırlı gramer kartları. Kelimeler: eski "kelimeler" kart setleri. Kalanı Konular.
  String _secOf(_Item i) {
    if (i.topic == topicId) {
      final f = i.front.toLowerCase();
      if (f.startsWith('gramer') || f.startsWith('sık yapılan hata')) return 'g';
      return 'k';
    }
    final tn = _topicNameOf(i.topic);
    if (tn.contains('alıp') || _isGram(i)) return 'g';
    if (tn.contains('elime')) return 'w';
    return 'k';
  }

  /// 1.25.106: açılır bölüm başlığı (Konular / Gramer / Kelimeler)
  Widget _secBlock(Pal p, String key, String title, IconData ic, int n, List<Widget> kids) {
    final open = _secOpen.contains(key);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Padding(
        padding: const EdgeInsets.only(bottom: 8, top: 2),
        child: Material(
          color: p.card,
          borderRadius: BorderRadius.circular(16),
          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: () => setState(() {
              if (!_secOpen.remove(key)) _secOpen.add(key);
            }),
            child: Container(
              padding: const EdgeInsets.fromLTRB(16, 14, 12, 14),
              decoration: BoxDecoration(borderRadius: BorderRadius.circular(16), border: Border.all(color: p.line)),
              child: Row(children: [
                Icon(ic, size: 24, color: p.accent),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(title, style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: p.ink)),
                    Text(tx('{0} bilgi', ['$n']), style: TextStyle(fontSize: 13, color: p.soft)),
                  ]),
                ),
                Icon(open ? Icons.keyboard_arrow_up_rounded : Icons.keyboard_arrow_down_rounded, size: 30, color: p.ink),
              ]),
            ),
          ),
        ),
      ),
      if (open) Padding(padding: const EdgeInsets.only(left: 8), child: Column(children: kids)),
    ]);
  }

  /// 1.25.106: ünite sayfası düzeni: Konular, Gramer, Kelimeler (10'arlı alt gruplar)
  List<Widget> _unitWidgets(BuildContext context, Pal p, List<_Item> items) {
    final ks = items.where((i) => _secOf(i) == 'k').toList();
    final gs = items.where((i) => _secOf(i) == 'g').toList();
    final ws = items.where((i) => _secOf(i) == 'w').toList();
    final out = <Widget>[];
    if (ks.isNotEmpty) {
      out.add(_secBlock(p, 'k', tx('Konular'), Icons.menu_book_rounded, ks.length,
          [for (final i in ks) _piece(context, p, i)]));
    }
    if (gs.isNotEmpty) {
      out.add(_secBlock(p, 'g', tx('Gramer'), Icons.rule_rounded, gs.length,
          [for (final i in gs) _isGram(i) ? _gramCard(context, p, i) : _piece(context, p, i)]));
    }
    if (ws.isNotEmpty) {
      out.add(_secBlock(p, 'w', tx('Kelimeler'), Icons.translate_rounded, ws.length, [
        Align(
          alignment: Alignment.centerRight,
          child: TextButton.icon(
            onPressed: () => setState(() {
              _all = !_all;
              _open.clear();
            }),
            icon: Icon(_all ? Icons.visibility_off_outlined : Icons.visibility_outlined, size: 18),
            label: Text(_all ? tx('Anlamları gizle') : tx('Anlamları göster')),
          ),
        ),
        ..._wordGroups(context, p, ws),
      ]));
    }
    // kullanıcının eklediği kartlar da Konular içinde görünsün (ks'e zaten girer: i.topic == topicId)
    return out;
  }

  /// 1.25.105: kart listesi. 1.25.106: ünite sayfalarında Konular / Gramer / Kelimeler bölümleri.
  List<Widget> _itemWidgets(BuildContext context, Pal p, List<_Item> items) {
    if (items.isEmpty) return [];
    if (_isUnit(topicId)) return _unitWidgets(context, p, items);
    if (!_engVocab(topicId)) return [for (final i in items) _piece(context, p, i)];
    final grams = items.where(_isGram).toList();
    final words = items.where((i) => !_isGram(i)).toList();
    final out = <Widget>[];
    out.addAll(_wordGroups(context, p, words));
    if (grams.isNotEmpty) {
      out.add(Padding(
        padding: const EdgeInsets.only(top: 14, bottom: 8),
        child: Row(children: [
          Icon(Icons.rule_rounded, size: 20, color: p.accent),
          const SizedBox(width: 8),
          Text(tx('Kalıplar ve gramer'),
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: p.ink)),
        ]),
      ));
      for (final g in grams) {
        out.add(_gramCard(context, p, g));
      }
    }
    return out;
  }

  /// 1.25.105: kelimeler 10'arlı kapalı gruplara bölünür (en fazla 10 kelime varsa düz liste)
  List<Widget> _wordGroups(BuildContext context, Pal p, List<_Item> words) {
    final out = <Widget>[];
    if (words.length <= 10) {
      out.addAll([for (final w in words) _piece(context, p, w)]);
    } else {
      final nG = (words.length + 9) ~/ 10;
      for (var g = 0; g < nG; g++) {
        final part = words.sublist(g * 10, math.min(words.length, g * 10 + 10));
        final open = _gOpen.contains(g);
        final inRev = part.where(_inRev).length;
        out.add(Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Material(
            color: p.card,
            borderRadius: BorderRadius.circular(16),
            child: InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: () => setState(() {
                if (!_gOpen.remove(g)) _gOpen.add(g);
              }),
              child: Container(
                padding: const EdgeInsets.fromLTRB(16, 12, 10, 12),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: p.line),
                ),
                child: Row(children: [
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('${tx('Kelimeler')} ${g * 10 + 1}–${g * 10 + part.length}',
                          style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: p.ink)),
                      Text(tx('{0} kelime • {1} tekrarda', ['${part.length}', '$inRev']),
                          style: TextStyle(fontSize: 12.5, color: p.soft)),
                    ]),
                  ),
                  // grubu sırayla sesli oku
                  _sayBtn('grp_${topicId}_$g', part.map((w) => '${w.front}. ${_exEn(w.ex)}').join('. '), lang: 'en-US'),
                  Icon(open ? Icons.keyboard_arrow_up_rounded : Icons.keyboard_arrow_down_rounded,
                      size: 28, color: p.ink),
                ]),
              ),
            ),
          ),
        ));
        if (open) {
          out.add(Padding(
            padding: const EdgeInsets.only(left: 14),
            child: Column(children: [for (final w in part) _piece(context, p, w)]),
          ));
        }
      }
    }
    return out;
  }

  /// 1.25.105: gramer kartı: kapalı başlık + ok; açılınca her satır = rozet (Olumlu/Olumsuz/Soru...) + İngilizce cümle,
  /// altında küçük gri Türkçe (göz simgesiyle ya da "Anlamları göster" ile açılır)
  Widget _gramCard(BuildContext context, Pal p, _Item i) {
    final open = _gramOpen.contains(i.id);
    final showTr = _all || _open.contains(i.id);
    final lines = i.ex.split('\n').where((l) => l.trim().isNotEmpty).toList();
    Color tagColor(String t) {
      final x = t.toLowerCase();
      if (x.startsWith('olumsuz')) return const Color(0xFFD64545);
      if (x.startsWith('soru')) return const Color(0xFF3E9FD6);
      if (x.startsWith('olumlu')) return const Color(0xFF2E9E5B);
      return const Color(0xFFC9A227);
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: p.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: p.line),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () => setState(() {
            if (!_gramOpen.remove(i.id)) _gramOpen.add(i.id);
          }),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 4, 10),
            child: Row(children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(i.front,
                      style: TextStyle(fontSize: 16.5, fontWeight: FontWeight.w800, color: p.ink)),
                  Text(tx('{0} satır', ['${lines.length}']),
                      style: TextStyle(fontSize: 12.5, color: p.soft)),
                ]),
              ),
              _sayBtn('card_${i.id}', i.ex.replaceAll(' — ', ' = '), en: true),
              PopupMenuButton<String>(
                padding: EdgeInsets.zero,
                onSelected: (v) async {
                  if (v == 'edit') {
                    _edit(context, i);
                  } else {
                    final ok = await confirmDialog(context, tx('Kart silinsin mi?'), i.front);
                    if (ok) store.deleteStudyCard(i.id);
                  }
                },
                itemBuilder: (_) => [
                  PopupMenuItem(value: 'edit', child: Text(tx('Düzenle'))),
                  PopupMenuItem(value: 'del', child: Text(tx('Sil'))),
                ],
              ),
              Icon(open ? Icons.keyboard_arrow_up_rounded : Icons.keyboard_arrow_down_rounded,
                  size: 28, color: p.ink),
              const SizedBox(width: 6),
            ]),
          ),
        ),
        if (open)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 12, 10),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              for (final l in lines)
                Builder(builder: (_) {
                  final m = RegExp(r'^(Olumlu|Olumsuz|Soru|Kısa cevap|Cevap|Kural|Not|Örnek):\s*').firstMatch(l);
                  final tag = m?.group(1);
                  final body = m == null ? l : l.substring(m.end);
                  final parts = body.split(' — ');
                  final en = parts.first.trim();
                  final tr = parts.length > 1 ? parts.sublist(1).join(' — ').trim() : '';
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      if (tag != null)
                        Container(
                          margin: const EdgeInsets.only(right: 8, top: 2),
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: tagColor(tag).withOpacity(0.15),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(tag,
                              style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, color: tagColor(tag))),
                        ),
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(en, style: TextStyle(fontSize: 14.5, height: 1.35, color: p.ink)),
                          if (showTr && tr.isNotEmpty)
                            Text(tr, style: TextStyle(fontSize: 12.5, height: 1.35, color: p.soft)),
                        ]),
                      ),
                    ]),
                  );
                }),
              Row(children: [
                if (studyExCard.containsKey('${i.topic}|${i.front}')) _exLink(context, cardKey: '${i.topic}|${i.front}'),
                const Spacer(),
                IconButton(
                  visualDensity: VisualDensity.compact,
                  tooltip: tx('Türkçesini göster / gizle'),
                  onPressed: () => setState(() {
                    if (!_open.remove(i.id)) _open.add(i.id);
                  }),
                  icon: Icon(showTr ? Icons.visibility_off_outlined : Icons.visibility_outlined, color: p.soft),
                ),
                if (i.builtin)
                  TextButton.icon(
                    onPressed: () => store.studyToggleRev(i.id),
                    icon: Icon(_inRev(i) ? Icons.check_circle_rounded : Icons.replay_rounded, size: 18),
                    label: Text(_inRev(i) ? tx('Tekrar listesinde') : tx('Tekrar et')),
                  ),
              ]),
            ]),
          ),
      ]),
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

  /// 1.25.106: "Örnek cümleler" bağlantısı: konunun örnek / alıştırma sayfasını açar
  Widget _exLink(BuildContext context, {String? cardKey}) => TextButton.icon(
        onPressed: () => Navigator.of(context).push(slideFromRight(_StudyCardsPage(topicId, name, cardKey: cardKey))),
        icon: Icon(cardKey == null ? Icons.style_rounded : Icons.edit_note_rounded, size: 20),
        label: Text(cardKey == null ? tx('Çalışma kartları') : _exName(topicId)),
      );

  /// 1.25.109: karta özel örnek seti varsa sol altta bağlantı; yoksa yalnızca sağda Tekrar et
  Widget _exRow(BuildContext context, _Item i, {required Widget child}) {
    final key = '${i.topic}|${i.front}';
    return Row(children: [
      if (studyExCard.containsKey(key)) _exLink(context, cardKey: key),
      const Spacer(),
      child,
    ]);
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
              // 1.25.99: sesli oku (kelime kartında İngilizce kelime + örnek cümle İngilizce okunur)
              if (vocab)
                _sayBtn('card_${i.id}', '${i.front}. ${_exEn(i.ex)}', lang: 'en-US')
              else
                _sayBtn('card_${i.id}',
                    '${i.front}. ${i.exp.replaceAll(' || ', '. Cevap: ')}${i.ex.isEmpty ? '' : '. ${i.ex}'}',
                    en: _enTopic(i.topic)), // 1.25.102: İngilizce derste İngilizce kısımlar İngilizce okunur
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
          // 1.25.106: sol altta "Örnek cümleler" bağlantısı (konunun örnekleri varsa), sağda Tekrar et
          _exRow(
            context,
            i,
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
  final r = await showDialog<List<String>>(
      context: context,
      builder: (_) => _NoteDialog(title: n?.title ?? '', text: n?.text ?? ''));
  if (r == null || r[1].trim().isEmpty) return;
  if (n == null) {
    store.addStudyNote(key, r[1], title: r[0]);
  } else {
    store.editStudyNote(n.id, r[1], title: r[0]);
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
    _NoteTile(n: n, noteKey: key, sub: sub);

/// 1.25.99: Kapalı duran not kartı: başlık + tarih + ok. Oka (karta) dokununca not açılır; açıkken
/// sesli oku, düzenle ve sil düğmeleri görünür.
class _NoteTile extends StatefulWidget {
  final StudyNote n;
  final String noteKey;
  final String sub;
  const _NoteTile({required this.n, required this.noteKey, this.sub = ''});

  @override
  State<_NoteTile> createState() => _NoteTileState();
}

class _NoteTileState extends State<_NoteTile> {
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    final p = palOf(context);
    final n = widget.n;
    final sub = widget.sub;
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: p.card,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: p.line),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () => setState(() => _open = !_open),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 10, 8, 10),
            child: Row(children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(n.head,
                      maxLines: _open ? 3 : 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: p.ink, fontWeight: FontWeight.w700, fontSize: 16)),
                  const SizedBox(height: 2),
                  Text(sub.isEmpty ? dtLabel(n.ms) : '$sub • ${dtLabel(n.ms)}',
                      style: TextStyle(color: p.soft, fontSize: 11.5)),
                ]),
              ),
              Icon(_open ? Icons.keyboard_arrow_up_rounded : Icons.keyboard_arrow_down_rounded,
                  color: p.soft),
            ]),
          ),
        ),
        if (_open) ...[
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 0, 14, 4),
            child: Text(n.text, style: TextStyle(color: p.ink, fontSize: 15, height: 1.45)),
          ),
          Row(mainAxisAlignment: MainAxisAlignment.end, children: [
            _sayBtn('note_${n.id}', '${n.head}. ${n.text}', en: _enTopic(widget.noteKey)),
            IconButton(
              visualDensity: VisualDensity.compact,
              tooltip: tx('Düzenle'),
              icon: const Icon(Icons.edit_outlined),
              onPressed: () => _editNoteFor(context, widget.noteKey, n),
            ),
            IconButton(
              visualDensity: VisualDensity.compact,
              tooltip: tx('Sil'),
              icon: const Icon(Icons.delete_outline_rounded),
              onPressed: () async {
                final ok = await confirmDialog(context, tx('Not silinsin mi?'), n.head);
                if (ok) store.deleteStudyNote(n.id);
              },
            ),
          ]),
        ],
      ]),
    );
  }
}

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
  final String title;
  final String text;
  const _NoteDialog({this.title = '', required this.text});

  @override
  State<_NoteDialog> createState() => _NoteDialogState();
}

class _NoteDialogState extends State<_NoteDialog> {
  late final TextEditingController _h = TextEditingController(text: widget.title);
  late final TextEditingController _c = TextEditingController(text: widget.text);

  @override
  void dispose() {
    _h.dispose();
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.text.isEmpty ? tx('Yeni not') : tx('Notu düzenle')),
      content: SingleChildScrollView(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          // 1.25.99: not başlığı (boş bırakılırsa metnin ilk kelimeleri başlık olur)
          TextField(
            controller: _h,
            textCapitalization: TextCapitalization.sentences,
            decoration: InputDecoration(labelText: tx('Başlık')),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _c,
            autofocus: widget.text.isEmpty,
            minLines: 3,
            maxLines: 8,
            textCapitalization: TextCapitalization.sentences,
            decoration: InputDecoration(labelText: tx('Not')),
          ),
        ]),
      ),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(context), child: Text(tx('Vazgeç'))),
        FilledButton(
            onPressed: () => Navigator.pop(context, [_h.text, _c.text]),
            child: Text(tx('Kaydet'))),
      ],
    );
  }
}

/// 1.25.102: İngilizce dersi / konusu mu? (sesli okumada İngilizce kısımlar İngilizce sesle okunur)
bool _enTopic(String id) => id.startsWith('lgs_ing') || id.startsWith('dil_en');

/// 1.25.102: Metni dil parçalarına böler. Parantez içi, "=" ve "→" sağı, "||" cevabı Türkçe sayılır;
/// diğer kısımlar Türkçe harf / kelime içeriyorsa Türkçe, içermiyorsa İngilizce okunur.
bool _isTrChunk(String c) {
  if (RegExp(r'[çğıİöşüÇĞÖŞÜ]').hasMatch(c)) return true;
  const w = {
    've', 'bir', 'bu', 'için', 'ile', 'olur', 'değil', 'de', 'da', 'ama', 'çünkü', 'denir', 'yani',
    'soru', 'cevap', 'ne', 'nedir', 'hangi', 'kalıbı', 'zaman', 'kullanılır', 'gelir', 'sonra', 'önce',
  };
  for (final x in c.toLowerCase().split(RegExp(r'[^a-zçğıöşü]+'))) {
    if (w.contains(x)) return true;
  }
  return false;
}

List<(String, String)> _segs(String text, String lang, bool en) {
  final clean = text.replaceAll(' || ', '. Cevap: ').replaceAll('•', ' ').replaceAll('_____', ' boşluk ').replaceAll(RegExp(r'_+'), ' boşluk ');
  if (lang != 'auto') return [(clean, lang)];
  if (!en) return [(clean, 'tr-TR')];
  final out = <(String, String)>[];
  void add(String t, String l) {
    t = t.trim();
    if (t.isEmpty || !RegExp(r'[A-Za-zçğıöşüÇĞÖŞÜİ0-9]').hasMatch(t)) return;
    if (out.isNotEmpty && out.last.$2 == l) {
      out[out.length - 1] = ('${out.last.$1} $t', l);
    } else {
      out.add((t, l));
    }
  }

  // parantez içi = Türkçe çeviri
  var last = 0;
  void plain(String t) {
    for (final line in t.split(RegExp(r'\n|(?<=[.!?])\s+|\s/\s'))) {
      final eq = RegExp(r'\s(=|→|##)\s').firstMatch(line);
      if (eq != null) {
        add(line.substring(0, eq.start), _isTrChunk(line.substring(0, eq.start)) ? 'tr-TR' : 'en-US');
        add(line.substring(eq.end), 'tr-TR');
      } else {
        add(line, _isTrChunk(line) ? 'tr-TR' : 'en-US');
      }
    }
  }

  for (final m in RegExp(r'\(([^)]*)\)').allMatches(clean)) {
    plain(clean.substring(last, m.start));
    add(m.group(1)!, 'tr-TR');
    last = m.end;
  }
  plain(clean.substring(last));
  return out;
}

/// 1.25.99: Sesli okuma. Aynı anda tek metin okunur; aynı düğmeye tekrar basınca durur.
/// 1.25.102: İngilizce derslerde metin dil parçalarına bölünür (İngilizce İngilizce, Türkçe Türkçe okunur);
/// okuma hızı ayarlanabilir (prof 'ttsr', 20-80; düğmeye uzun basınca açılır).
class _Say {
  static FlutterTts? _t;
  static final ValueNotifier<String?> now = ValueNotifier<String?>(null);

  static Future<FlutterTts> _e() async {
    var t = _t;
    if (t == null) {
      t = FlutterTts();
      await t.awaitSpeakCompletion(true); // parçalar sırayla, biri bitince diğeri
      t.setErrorHandler((_) => now.value = null); // 1.25.103: void döndürür, await edilmez
      // 1.25.106: seçilen okuma motoru (ayarlardan); yoksa telefonun varsayılanı
      final eng = store.pStr('ttsEng', '');
      if (eng.isNotEmpty) {
        try {
          await t.setEngine(eng);
        } catch (_) {}
      }
      _t = t;
    }
    await t.setSpeechRate(store.pInt('ttsr', 45) / 100.0);
    return t;
  }

  static Future<void> toggle(String id, String text, {String lang = 'auto', bool en = false}) async {
    try {
      final t = await _e();
      if (now.value == id) {
        now.value = null;
        await t.stop();
        return;
      }
      now.value = id;
      await t.stop();
      for (final sg in _segs(text, lang, en)) {
        if (now.value != id) return; // başka metne geçildi ya da durduruldu
        await t.setLanguage(sg.$2);
        await _applyVoice(t, sg.$2);
        await t.speak(sg.$1);
      }
      if (now.value == id) now.value = null;
    } catch (_) {
      if (now.value == id) now.value = null;
    }
  }

  /// 1.25.106: seçilen sesi uygula ("ad|yerel" biçiminde saklanır). Ses silinmişse sessizce
  /// telefonun varsayılan sesine döner (hata yutulur).
  static Future<void> _applyVoice(FlutterTts t, String lang) async {
    final v = store.pStr(lang.startsWith('tr') ? 'ttsVtr' : 'ttsVen', '');
    if (v.isEmpty || !v.contains('|')) return;
    final i = v.indexOf('|');
    try {
      await t.setVoice({'name': v.substring(0, i), 'locale': v.substring(i + 1)});
    } catch (_) {}
  }

  static Future<void> stop() async {
    now.value = null;
    try {
      await (await _e()).stop();
    } catch (_) {}
  }
}

/// Hoparlör düğmesi: okurken durdur simgesine döner; uzun basınca okuma hızı penceresi
Widget _sayBtn(String id, String text, {String lang = 'auto', bool en = false}) =>
    ValueListenableBuilder<String?>(
      valueListenable: _Say.now,
      builder: (context, cur, _) => GestureDetector(
        onLongPress: () => _speedDialog(context),
        child: IconButton(
          visualDensity: VisualDensity.compact,
          tooltip: cur == id ? tx('Durdur') : tx('Sesli oku (uzun bas: hız)'),
          onPressed: () => _Say.toggle(id, text, lang: lang, en: en),
          icon: Icon(cur == id ? Icons.stop_circle_outlined : Icons.volume_up_rounded),
        ),
      ),
    );

Future<void> _speedDialog(BuildContext context) => showTtsSettings(context);

/// 1.25.106: Okuma ayarları (hız, motor, Türkçe ve İngilizce ses). Ayarlar > Sesli okuma ve
/// hoparlör düğmesine uzun basınca açılır. Yalnızca telefonda kurulu sesler listelenir.
Future<void> showTtsSettings(BuildContext context) =>
    showDialog<void>(context: context, builder: (_) => const _TtsDialog());

class _TtsDialog extends StatefulWidget {
  const _TtsDialog();

  @override
  State<_TtsDialog> createState() => _TtsDialogState();
}

class _TtsDialogState extends State<_TtsDialog> {
  double _v = store.pInt('ttsr', 45).toDouble();
  List<String> _engines = [];
  List<(String, String)> _tr = []; // (ad, yerel)
  List<(String, String)> _en = [];
  String _eng = store.pStr('ttsEng', '');
  bool _busy = true;

  @override
  void initState() {
    super.initState();
    _load(first: true);
  }

  Future<void> _load({bool first = false}) async {
    setState(() => _busy = true);
    try {
      final t = await _Say._e();
      if (first) {
        final e = await t.getEngines;
        if (e is List) _engines = [for (final x in e) '$x'];
      }
      final vs = await t.getVoices;
      final tr = <(String, String)>[];
      final en = <(String, String)>[];
      if (vs is List) {
        for (final x in vs) {
          if (x is! Map) continue;
          final n = '${x['name']}';
          final l = '${x['locale']}';
          if (l.toLowerCase().startsWith('tr')) tr.add((n, l));
          if (l.toLowerCase().startsWith('en')) en.add((n, l));
        }
      }
      tr.sort((a, b) => a.$1.compareTo(b.$1));
      en.sort((a, b) => a.$1.compareTo(b.$1));
      _tr = tr;
      _en = en;
    } catch (_) {}
    if (mounted) setState(() => _busy = false);
  }

  // kayıtlı ses hâlâ listede mi? (silinmişse "Varsayılan" görünür)
  String _cur(String key, List<(String, String)> list) {
    final v = store.pStr(key, '');
    for (final x in list) {
      if ('${x.$1}|${x.$2}' == v) return v;
    }
    return '';
  }

  Widget _voiceRow(String label, String key, List<(String, String)> list, String sample, String lang) {
    final cur = _cur(key, list);
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const SizedBox(height: 10),
      Text(label, style: const TextStyle(fontWeight: FontWeight.w700)),
      if (list.isEmpty)
        Text(tx('Bu dilde kurulu ses bulunamadı. Telefonun metin okuma ayarından ses indirebilirsin.'),
            style: const TextStyle(fontSize: 12.5))
      else
        Row(children: [
          Expanded(
            child: DropdownButton<String>(
              isExpanded: true,
              value: cur,
              items: [
                DropdownMenuItem(value: '', child: Text(tx('Varsayılan'))),
                for (final x in list)
                  DropdownMenuItem(value: '${x.$1}|${x.$2}', child: Text('${x.$1} (${x.$2})', overflow: TextOverflow.ellipsis)),
              ],
              onChanged: (v) => setState(() => store.setProf(key, v ?? '')),
            ),
          ),
          TextButton(
            onPressed: () => _Say.toggle('tts_test_$key', sample, lang: lang),
            child: Text(tx('Dinle')),
          ),
        ]),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(tx('Okuma ayarları')),
      content: SizedBox(
        width: double.maxFinite,
        child: _busy
            ? const SizedBox(height: 80, child: Center(child: CircularProgressIndicator()))
            : SingleChildScrollView(
                child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(tx('Okuma hızı'), style: const TextStyle(fontWeight: FontWeight.w700)),
                  Row(children: [
                    const Icon(Icons.slow_motion_video_rounded),
                    Expanded(
                      child: Slider(
                        min: 20,
                        max: 80,
                        divisions: 12,
                        value: _v,
                        label: '${_v.round()}',
                        onChanged: (x) => setState(() => _v = x),
                        onChangeEnd: (x) => store.setProf('ttsr', x.round()),
                      ),
                    ),
                    const Icon(Icons.speed_rounded),
                  ]),
                  if (_engines.length > 1) ...[
                    Text(tx('Okuma motoru'), style: const TextStyle(fontWeight: FontWeight.w700)),
                    DropdownButton<String>(
                      isExpanded: true,
                      value: _engines.contains(_eng) ? _eng : '',
                      items: [
                        DropdownMenuItem(value: '', child: Text(tx('Varsayılan'))),
                        for (final e in _engines) DropdownMenuItem(value: e, child: Text(e, overflow: TextOverflow.ellipsis)),
                      ],
                      onChanged: (v) async {
                        _eng = v ?? '';
                        store.setProf('ttsEng', _eng);
                        // motor değişince seslerin listesi de değişir; seçili sesler sıfırlanır
                        store.setProf('ttsVtr', '');
                        store.setProf('ttsVen', '');
                        try {
                          final t = await _Say._e();
                          if (_eng.isNotEmpty) await t.setEngine(_eng);
                        } catch (_) {}
                        await _load();
                      },
                    ),
                  ],
                  _voiceRow(tx('Türkçe ses'), 'ttsVtr', _tr, 'Merhaba, ben okuma sesinim. Bu cümle deneme içindir.', 'tr-TR'),
                  _voiceRow(tx('İngilizce ses'), 'ttsVen', _en, 'Hello, this is a test sentence for the reading voice.', 'en-US'),
                ]),
              ),
      ),
      actions: [
        TextButton(
            onPressed: () {
              _Say.stop();
              Navigator.pop(context);
            },
            child: Text(tx('Tamam'))),
      ],
    );
  }
}

// ---------------------------------------------------------------
// 1.25.109: Çalışma kartları. Sekmeler: Kelimeler, Kalıplar (İngilizce), Örnekler / Örnek cümleler
// (çözümü açık), Sorular (cevap gizli). Her sekmede tam ekran kartlar; yukarı kaydırınca sonraki karta geçilir,
// karta dokununca anlam / cevap açılır. Her kartta sesli okuma, karıştırma ve (kelimede) Tekrar et.
// ---------------------------------------------------------------
class _StudyCardsPage extends StatelessWidget {
  final String topicId;
  final String name;
  final String? cardKey;
  const _StudyCardsPage(this.topicId, this.name, {this.cardKey});

  @override
  Widget build(BuildContext context) {
    final p = palOf(context);
    final tabs = _cardTabs(topicId, cardKey);
    final en = _enTopic(topicId);
    return DefaultTabController(
      length: tabs.length,
      child: AmbScaffold(
        kind: 'study',
        backgroundColor: ambBg(p),
        appBar: AppBar(
          title: Text(cardKey == null ? name : cardKey!.split('|').last, maxLines: 1),
          bottom: tabs.length > 1
              ? TabBar(isScrollable: true, tabs: [for (final t in tabs) Tab(text: t.$1)])
              : null,
        ),
        body: tabs.isEmpty
            ? Center(child: Text(tx('Henüz kart yok.'), style: TextStyle(color: p.soft)))
            : TabBarView(
                children: [
                  for (final t in tabs)
                    _CardDeck(
                      key: ValueKey('$topicId|${cardKey ?? ''}|${t.$1}'),
                      topicId: topicId,
                      cards: t.$2,
                      en: en || t.$1 == tx('Kelimeler') || t.$1 == tx('Kalıplar'),
                      isQa: t.$1 != tx('Kelimeler') && t.$1 != tx('Kalıplar'),
                    ),
                ],
              ),
      ),
    );
  }
}

class _CardDeck extends StatefulWidget {
  final String topicId;
  final List<_SC> cards;
  final bool en;
  final bool isQa;
  const _CardDeck({super.key, required this.topicId, required this.cards, required this.en, required this.isQa});

  @override
  State<_CardDeck> createState() => _CardDeckState();
}

class _CardDeckState extends State<_CardDeck> {
  late List<int> _order = List<int>.generate(widget.cards.length, (i) => i);
  final Set<int> _open = {}; // açılmış kartlar (kart sırası değil, kart numarası)
  final PageController _pc = PageController();
  int _idx = 0;

  @override
  void initState() {
    super.initState();
    for (var i = 0; i < widget.cards.length; i++) {
      if (widget.cards[i].open) _open.add(i);
    }
  }

  @override
  void dispose() {
    _Say.stop();
    _pc.dispose();
    super.dispose();
  }

  void _shuffle() {
    setState(() {
      _order.shuffle(math.Random());
      _idx = 0;
    });
    if (_pc.hasClients) _pc.jumpToPage(0);
  }

  @override
  Widget build(BuildContext context) {
    final p = palOf(context);
    final n = _order.length;
    return Column(children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 6, 8, 0),
        child: Row(children: [
          Text('${_idx + 1}/$n', style: TextStyle(fontWeight: FontWeight.w800, color: p.ink)),
          const SizedBox(width: 10),
          Expanded(
            child: Text(tx('Yukarı kaydır: sonraki • Dokun: anlamı göster'),
                style: TextStyle(fontSize: 12, color: p.soft), overflow: TextOverflow.ellipsis),
          ),
          IconButton(tooltip: tx('Karıştır'), onPressed: _shuffle, icon: const Icon(Icons.shuffle_rounded)),
        ]),
      ),
      Expanded(
        child: PageView.builder(
          controller: _pc,
          scrollDirection: Axis.vertical,
          itemCount: n,
          onPageChanged: (i) {
            _Say.stop();
            setState(() => _idx = i);
          },
          itemBuilder: (c, i) => _page(p, _order[i]),
        ),
      ),
    ]);
  }

  Widget _page(Pal p, int k) {
    final sc = widget.cards[k];
    final open = _open.contains(k);
    final big = !widget.isQa;
    final front = TextStyle(
        color: p.ink, fontSize: big ? 30 : 19, height: 1.35, fontWeight: big ? FontWeight.w800 : FontWeight.w700);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => setState(() {
          if (!_open.remove(k)) _open.add(k);
        }),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(20, 16, 12, 12),
          decoration: BoxDecoration(
            color: p.card,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: p.line),
          ),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            if (sc.tag.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Text(sc.tag, style: TextStyle(fontSize: 13, color: p.soft, fontWeight: FontWeight.w700)),
              ),
            Expanded(
              child: SingleChildScrollView(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Expanded(child: Text(sc.front, style: front)),
                    _sayBtn('sc_${widget.topicId}_$k', open && widget.isQa ? '${sc.front}. ${sc.back}' : sc.front,
                        en: widget.en),
                  ]),
                  if (sc.extra.isNotEmpty) ...[
                    const SizedBox(height: 14),
                    Text(sc.extra, style: TextStyle(color: p.ink, fontSize: 18, height: 1.4)),
                  ],
                  if (open) ...[
                    const Divider(height: 28),
                    Text(sc.back,
                        style: TextStyle(
                            color: p.accent,
                            fontSize: big ? 24 : 16,
                            height: 1.45,
                            fontWeight: FontWeight.w800)),
                    if (sc.extraBack.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Text(sc.extraBack, style: TextStyle(color: p.soft, fontSize: 16, height: 1.4)),
                    ],
                  ] else
                    Padding(
                      padding: const EdgeInsets.only(top: 28),
                      child: Center(
                        child: Text(widget.isQa ? tx('Dokun: cevabı göster') : tx('Dokun: anlamı göster'),
                            style: TextStyle(color: p.soft, fontSize: 14)),
                      ),
                    ),
                ]),
              ),
            ),
            if (sc.itemId.isNotEmpty)
              Align(
                alignment: Alignment.centerRight,
                child: TextButton.icon(
                  onPressed: () {
                    store.studyAddRev([sc.itemId]);
                    ScaffoldMessenger.of(context)
                        .showSnackBar(SnackBar(content: Text(tx('Tekrar listesine eklendi')), duration: const Duration(seconds: 1)));
                  },
                  icon: const Icon(Icons.replay_rounded, size: 18),
                  label: Text(tx('Tekrar et')),
                ),
              ),
          ]),
        ),
      ),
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
        // 1.25.102: kartın sorusunu (kelime ya da ön yüz) sesli oku
        Align(
          alignment: Alignment.centerRight,
          child: _engVocab(c.topic)
              ? _sayBtn('rev_${c.id}', '${c.front}. ${_exEn(c.ex)}', lang: 'en-US')
              : _sayBtn('rev_${c.id}', c.front.replaceAll(' || ', '. '), en: _enTopic(c.topic)),
        ),
        const SizedBox(height: 4),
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
    // 1.25.102: her bölümün yanında hoparlör (İngilizce kalıplarda İngilizce kısımlar İngilizce okunur)
    final sayId = 'pat_${sid}_${title.hashCode}_${text.hashCode}';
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
              _sayBtn(sayId, text, en: sid == 'lgs_ing'),
            ],
          ),
          const SizedBox(height: 5),
          Text(text,
              style: TextStyle(fontSize: 14.5, height: 1.45, color: p.ink)),
        ],
      ),
    );
  }

  Widget _secHead(Pal p, IconData icon, Color c, String title) => Padding(
        padding: const EdgeInsets.only(bottom: 6, top: 4),
        child: Row(children: [
          Icon(icon, size: 20, color: c),
          const SizedBox(width: 8),
          Expanded(child: Text(title, style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800, color: c))),
        ]),
      );

  @override
  Widget build(BuildContext context) {
    final p = palOf(context);
    final s = _subj(sid);
    // 1.25.100: İngilizce kalıplar örnek soru / ifade / ipucu alanlarıyla ve 5 yeni kalıpla gelir
    final list = sid == 'lgs_ing' ? ingPatterns() : (studyPatterns[sid] ?? const <List<String>>[]);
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
                    // 1.25.100: örnek sorular (şıklı, dokununca cevap + Türkçe açıklama), ifade tablosu, ipuçları
                    if (list[i].length > 7 && list[i][7].isNotEmpty) ...[
                      _secHead(p, Icons.quiz_rounded, const Color(0xFF3E9FD6), tx('Örnek sorular')),
                      _PatQuestions(list[i][7]),
                    ],
                    if (list[i].length > 8 && list[i][8].isNotEmpty) ...[
                      _secHead(p, Icons.translate_rounded, const Color(0xFF2E9E6B), tx('Soru kökleri ve kalıplar: Türkçesi')),
                      _PatPhrases(list[i][8]),
                    ],
                    if (list[i].length > 9 && list[i][9].isNotEmpty)
                      _sec(p, Icons.tips_and_updates_rounded, const Color(0xFFC9A227), tx('Sık hatalar ve ipuçları'), list[i][9]),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}


// ---------------------------------------------------------------
// 1.25.99: KONU ARAMA. Konu adlarında arar (ders sayfasında o ders, LGS sayfasında tüm dersler).
// Türkçe karakterden bağımsız (ışık = ISIK); sonuçlar ders > konu olarak gruplanır; eşleşen yazı vurgulanır;
// dokununca konu sayfası açılır.
// ---------------------------------------------------------------
String _fold(String s) {
  final b = StringBuffer();
  for (final r in s.runes) {
    final c = String.fromCharCode(r);
    switch (c) {
      case 'İ':
      case 'I':
      case 'ı':
        b.write('i');
        break;
      case 'Ş':
      case 'ş':
        b.write('s');
        break;
      case 'Ğ':
      case 'ğ':
        b.write('g');
        break;
      case 'Ü':
      case 'ü':
        b.write('u');
        break;
      case 'Ö':
      case 'ö':
        b.write('o');
        break;
      case 'Ç':
      case 'ç':
        b.write('c');
        break;
      default:
        b.write(c.toLowerCase());
    }
  }
  return b.toString();
}

class _StudySearchPage extends StatefulWidget {
  final List<StudySubjectDef> subjects;
  final String title;
  const _StudySearchPage(this.subjects, this.title);

  @override
  State<_StudySearchPage> createState() => _StudySearchPageState();
}

class _StudySearchPageState extends State<_StudySearchPage> {
  final _c = TextEditingController();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  Widget _hl(String text, String q, Pal p, TextStyle base) {
    final i = q.isEmpty ? -1 : _fold(text).indexOf(q);
    if (i < 0 || _fold(text).length != text.length) return Text(text, style: base);
    return Text.rich(TextSpan(style: base, children: [
      TextSpan(text: text.substring(0, i)),
      TextSpan(
          text: text.substring(i, i + q.length),
          style: TextStyle(backgroundColor: p.accent.withOpacity(0.28), fontWeight: FontWeight.w800)),
      TextSpan(text: text.substring(i + q.length)),
    ]));
  }

  @override
  Widget build(BuildContext context) {
    final p = palOf(context);
    final q = _fold(_c.text.trim());
    final groups = <(StudySubjectDef, List<_TopicRef>)>[];
    if (q.isNotEmpty) {
      for (final s in widget.subjects) {
        final hit = [for (final t in _topicsOf(s)) if (_fold(t.name).contains(q)) t];
        if (hit.isNotEmpty) groups.add((s, hit));
      }
    }
    return AmbScaffold(
      kind: 'study',
      backgroundColor: ambBg(p),
      appBar: AppBar(
        title: TextField(
          controller: _c,
          autofocus: true,
          onChanged: (_) => setState(() {}),
          decoration: InputDecoration(
              hintText: widget.title, border: InputBorder.none, hintStyle: TextStyle(color: p.soft)),
        ),
        actions: [
          if (_c.text.isNotEmpty)
            IconButton(
                icon: const Icon(Icons.close_rounded),
                onPressed: () => setState(() => _c.clear())),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          if (q.isEmpty)
            Padding(
              padding: const EdgeInsets.all(24),
              child: Text(tx('Konu adı yaz. Türkçe karakter fark etmez (ışık = ISIK).'),
                  textAlign: TextAlign.center, style: TextStyle(color: p.soft)),
            )
          else if (groups.isEmpty)
            Padding(
              padding: const EdgeInsets.all(24),
              child: Text(tx('Sonuç yok.'), textAlign: TextAlign.center, style: TextStyle(color: p.soft)),
            ),
          for (final g in groups) ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(2, 12, 2, 6),
              child: Text(g.$1.name,
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: p.ink)),
            ),
            for (final t in g.$2)
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Material(
                  color: p.card,
                  borderRadius: BorderRadius.circular(12),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: () {
                      if (t.grp.isNotEmpty) _grpSet(g.$1.id, t.grp, true); // 1.25.105: bulunan konunun grubu açılır
                      Navigator.of(context)
                          .push(slideFromRight(_TopicPage(g.$1.id, t.id, t.name)));
                    },
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                      child: Row(children: [
                        Expanded(
                            child: _hl(t.name, q, p,
                                TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: p.ink))),
                        Icon(Icons.chevron_right_rounded, color: p.soft),
                      ]),
                    ),
                  ),
                ),
              ),
          ],
        ],
      ),
    );
  }
}

/// 1.25.100: kısayol bağlantıları için ders / konu sayfaları
Widget? studySubjectPage(String sid) => _subj(sid) == null ? null : _SubjectPage(sid);
Widget? studyTopicPage(String sid, String topicId) {
  final s = _subj(sid);
  if (s == null) return null;
  for (final t in _topicsOf(s)) {
    if (t.id == topicId) return _TopicPage(sid, topicId, t.name);
  }
  return null;
}


// ---------------------------------------------------------------
// 1.25.100: Soru kalıbı örnek soruları. Metin biçimi (bloklar boş satırla ayrılır):
//   Q: soru (birkaç satır olabilir) / A) B) C) D) şıklar / ANS: B / TR: Türkçe açıklama
// Şıka dokununca doğru/yanlış renklenir; "Cevabı göster" ve "Türkçesi" düğmeleri de var.
// ---------------------------------------------------------------
class _PQ {
  String stem = '';
  final opts = <String>[];
  String ans = '';
  String tr = '';
}

List<_PQ> _parsePQ(String raw) {
  final out = <_PQ>[];
  for (final blk in raw.split('\n\n')) {
    final q = _PQ();
    String? cur;
    for (final line in blk.split('\n')) {
      if (line.startsWith('Q:')) {
        cur = 'q';
        q.stem = line.substring(2).trim();
      } else if (RegExp(r'^[A-D]\) ').hasMatch(line)) {
        cur = 'o';
        q.opts.add(line);
      } else if (line.startsWith('ANS:')) {
        cur = 'a';
        q.ans = line.substring(4).trim();
      } else if (line.startsWith('TR:')) {
        cur = 't';
        q.tr = line.substring(3).trim();
      } else if (cur == 'q') {
        q.stem += '\n$line';
      } else if (cur == 't') {
        q.tr += '\n$line';
      }
    }
    if (q.stem.isNotEmpty && q.opts.isNotEmpty) out.add(q);
  }
  return out;
}

class _PatQuestions extends StatefulWidget {
  final String raw;
  const _PatQuestions(this.raw);

  @override
  State<_PatQuestions> createState() => _PatQuestionsState();
}

class _PatQuestionsState extends State<_PatQuestions> {
  late final List<_PQ> _qs = _parsePQ(widget.raw);
  final Map<int, String> _pick = {}; // soru no -> seçilen harf ('-' = cevabı göster)
  final Set<int> _trOn = {};

  @override
  Widget build(BuildContext context) {
    final p = palOf(context);
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      for (var n = 0; n < _qs.length; n++)
        Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: p.ink.withOpacity(0.04),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: p.line),
          ),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Expanded(
                child: Text('${n + 1}. ${_qs[n].stem}',
                    style: TextStyle(fontSize: 14.5, height: 1.4, fontWeight: FontWeight.w600, color: p.ink)),
              ),
              // 1.25.102: soru ve şıklar İngilizce okunur
              _sayBtn('pq_${widget.raw.hashCode}_$n', '${_qs[n].stem}. ${_qs[n].opts.join('. ')}', lang: 'en-US'),
            ]),
            const SizedBox(height: 8),
            for (final o in _qs[n].opts)
              Builder(builder: (_) {
                final letter = o.substring(0, 1);
                final picked = _pick[n];
                final show = picked != null;
                final right = letter == _qs[n].ans;
                Color? bg;
                if (show && right) bg = const Color(0xFF2E9E5B).withOpacity(0.22);
                if (show && picked == letter && !right) bg = const Color(0xFFD64545).withOpacity(0.22);
                return Padding(
                  padding: const EdgeInsets.only(bottom: 5),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(10),
                    onTap: () => setState(() => _pick[n] = letter),
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                      decoration: BoxDecoration(
                        color: bg,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: p.line),
                      ),
                      child: Text(o, style: TextStyle(fontSize: 14, color: p.ink)),
                    ),
                  ),
                );
              }),
            Row(children: [
              TextButton.icon(
                onPressed: () => setState(() => _pick[n] = _pick[n] ?? '-'),
                icon: const Icon(Icons.visibility_outlined, size: 18),
                label: Text(tx('Cevabı göster')),
              ),
              TextButton.icon(
                onPressed: () => setState(() {
                  _pick[n] = _pick[n] ?? '-';
                  _trOn.contains(n) ? _trOn.remove(n) : _trOn.add(n);
                }),
                icon: const Icon(Icons.translate_rounded, size: 18),
                label: Text(tx('Türkçesi')),
              ),
            ]),
            if (_pick[n] != null)
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Text('${tx('Cevap')}: ${_qs[n].ans}',
                    style: const TextStyle(fontWeight: FontWeight.w800, color: Color(0xFF2E9E5B))),
              ),
            if (_trOn.contains(n) && _qs[n].tr.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(_qs[n].tr, style: TextStyle(fontSize: 13.5, height: 1.45, color: p.soft)),
              ),
          ]),
        ),
    ]);
  }
}

/// "English = Türkçe" satırlarını iki sütunlu tablo olarak gösterir
class _PatPhrases extends StatelessWidget {
  final String raw;
  const _PatPhrases(this.raw);

  @override
  Widget build(BuildContext context) {
    final p = palOf(context);
    final rows = <List<String>>[];
    for (final l in raw.split('\n')) {
      final i = l.indexOf(' = ');
      if (i > 0) rows.add([l.substring(0, i), l.substring(i + 3)]);
    }
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: p.line),
      ),
      child: Column(children: [
        for (var i = 0; i < rows.length; i++)
          Container(
            color: i.isEven ? p.ink.withOpacity(0.04) : null,
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Expanded(
                  flex: 5,
                  child: Text(rows[i][0],
                      style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: p.ink))),
              const SizedBox(width: 8),
              Expanded(
                  flex: 5,
                  child: Text(rows[i][1], style: TextStyle(fontSize: 13.5, color: p.soft))),
              _sayBtn('pp_${raw.hashCode}_$i', rows[i][0], lang: 'en-US'), // 1.25.102: İngilizce ifade
            ]),
          ),
      ]),
    );
  }
}
