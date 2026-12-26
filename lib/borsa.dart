import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'data.dart';
import 'net.dart';
import 'strings.dart';
import 'theme.dart' show Pal;
import 'ui.dart';

// ---------------------------------------------------------------
// BORSA VERİLERİ (Medya sayfasında sekme) -- 1.25.94
// Kaynak: Yahoo Finance'in anahtarsız grafik servisi (resmî olmayan). BIST verisi yaklaşık 15 dk gecikmelidir.
// Bölümler: Endeksler, Döviz, Altın, İzleme listem (kullanıcı ekler / siler; prof 'borsaWl' = "THYAO,ASELS").
// Sayfa açıkken dakikada bir kendini yeniler; aşağı çekerek ya da sağ üstteki düğmeyle elle de yenilenir.
// ---------------------------------------------------------------

const _ua =
    'Mozilla/5.0 (Linux; Android 13) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0 Mobile Safari/537.36';

class _Q {
  final String sym;
  final String name;
  double? price;
  double? prev; // bir önceki kapanış (günlük değişim için)
  String cur = '';
  List<double> spark = [];
  // 1.25.99: büyük grafik için zaman damgaları (sn) ve açılış / yüksek / düşük serileri (spark ile aynı uzunlukta)
  List<int> ts = [];
  List<double> op = [], hi = [], lo = [];
  String? err;
  _Q(this.sym, this.name);

  double? get pct =>
      (price == null || prev == null || prev == 0) ? null : (price! - prev!) / prev! * 100;
}

/// 1.234,56 biçimi (Türkçe)
String _fmt(double v, [int dec = 2]) {
  final neg = v < 0;
  final s = v.abs().toStringAsFixed(dec);
  final parts = s.split('.');
  final ip = parts[0];
  final b = StringBuffer();
  for (var i = 0; i < ip.length; i++) {
    if (i > 0 && (ip.length - i) % 3 == 0) b.write('.');
    b.write(ip[i]);
  }
  return '${neg ? '-' : ''}$b${dec > 0 ? ',${parts[1]}' : ''}';
}

Future<_Q> _fetch(String sym, String name, {String range = '1mo', String interval = '1d'}) async {
  final q = _Q(sym, name);
  try {
    final j = await httpGetJson(
        Uri.https('query1.finance.yahoo.com', '/v8/finance/chart/$sym',
            {'interval': interval, 'range': range}),
        ua: _ua);
    final r = ((j['chart']['result']) as List).first as Map;
    final meta = r['meta'] as Map;
    q.cur = (meta['currency'] ?? '').toString();
    final qd = ((r['indicators']['quote']) as List).first as Map;
    final tsRaw = (r['timestamp'] as List?) ?? const [];
    List nums(String k) => (qd[k] as List?) ?? const [];
    final cRaw = nums('close'), oRaw = nums('open'), hRaw = nums('high'), lRaw = nums('low');
    // 1.25.99: boş (null) ya da sıfır/negatif noktalar atılır (seyrek işlem gören fonlarda sivri hatalı tepe yapıyordu)
    final cl = <double>[];
    for (var i = 0; i < cRaw.length; i++) {
      final c = cRaw[i];
      if (c is! num || c <= 0) continue;
      final cv = c.toDouble();
      cl.add(cv);
      q.ts.add(i < tsRaw.length && tsRaw[i] is num ? (tsRaw[i] as num).toInt() : 0);
      double pick(List l) => (i < l.length && l[i] is num && (l[i] as num) > 0) ? (l[i] as num).toDouble() : cv;
      q.op.add(pick(oRaw));
      q.hi.add(pick(hRaw));
      q.lo.add(pick(lRaw));
    }
    q.spark = cl;
    q.price = (meta['regularMarketPrice'] as num?)?.toDouble() ?? (cl.isNotEmpty ? cl.last : null);
    // Günlük değişim: serideki son iki kapanış (son çubuk, seans açıkken canlı fiyattır)
    if (cl.length >= 2) {
      q.prev = cl[cl.length - 2];
    } else {
      q.prev = (meta['chartPreviousClose'] as num?)?.toDouble();
    }
  } catch (e) {
    q.err = tx('Veri alınamadı');
  }
  return q;
}

// ---------------------------------------------------------------
// 1.25.99: Borsa sekmesi yenilendi
//  - Hisse/sembol arama: en az 3 harf yazınca Yahoo arama servisi (BIST .IS önde) + uygulamaya gömülü BIST listesi (yedek).
//  - Ana sayfadaki üç bölüm (Endeksler, Döviz, Altın) düzenlenebilir: ekle / sil / sürükleyip sırala (üstteki kalem simgesi).
//  - Sınırsız sayıda adlandırılabilir izleme listesi (sekmeler halinde). Eski tek liste ("borsaWl") ilk açılışta "İzleme listem" olarak taşınır.
//  Saklama (store.prof, JSON): 'borsaSec' = {"idx":[[sym,ad]..],"fx":[..],"gold":[..]}, 'borsaLists' = [{"n":ad,"s":[[sym,ad]..]}], 'borsaCur' = seçili liste.
// ---------------------------------------------------------------

/// Gömülü BIST hisse listesi (arama servisi yanıt vermezse yedek): kod, kısa ad
const _bistList = <(String, String)>[
  ('AEFES', 'Anadolu Efes'), ('AGHOL', 'Anadolu Grubu Holding'), ('AKBNK', 'Akbank'), ('AKSA', 'Aksa Akrilik'),
  ('AKSEN', 'Aksa Enerji'), ('ALARK', 'Alarko Holding'), ('ALFAS', 'Alfa Solar Enerji'), ('ANSGR', 'Anadolu Sigorta'),
  ('ARCLK', 'Arçelik'), ('ASELS', 'Aselsan'), ('ASTOR', 'Astor Enerji'), ('BERA', 'Bera Holding'),
  ('BIENY', 'Bien Yapı'), ('BIMAS', 'BİM Mağazalar'), ('BIOEN', 'Biotrend Enerji'), ('BJKAS', 'Beşiktaş Futbol'),
  ('BRISA', 'Brisa'), ('BRSAN', 'Borusan Boru'), ('BTCIM', 'Batıçim'), ('CANTE', 'Çan2 Termik'),
  ('CCOLA', 'Coca-Cola İçecek'), ('CIMSA', 'Çimsa'), ('CWENE', 'CW Enerji'), ('DEVA', 'Deva Holding'),
  ('DOAS', 'Doğuş Otomotiv'), ('DOHOL', 'Doğan Holding'), ('ECILC', 'Eczacıbaşı İlaç'), ('EGEEN', 'Ege Endüstri'),
  ('EKGYO', 'Emlak Konut GYO'), ('ENJSA', 'Enerjisa'), ('ENKAI', 'Enka İnşaat'), ('EREGL', 'Ereğli Demir Çelik'),
  ('EUPWR', 'Europower Enerji'), ('FENER', 'Fenerbahçe Futbol'), ('FROTO', 'Ford Otosan'), ('GARAN', 'Garanti BBVA'),
  ('GENIL', 'Gen İlaç'), ('GESAN', 'Girişim Elektrik'), ('GLYHO', 'Global Yatırım Holding'), ('GSRAY', 'Galatasaray'),
  ('GUBRF', 'Gübre Fabrikaları'), ('GWIND', 'Galata Wind'), ('HALKB', 'Halkbank'), ('HEKTS', 'Hektaş'),
  ('IPEKE', 'İpek Enerji'), ('ISCTR', 'İş Bankası C'), ('ISDMR', 'İskenderun Demir Çelik'), ('ISGYO', 'İş GYO'),
  ('ISMEN', 'İş Yatırım'), ('KARSN', 'Karsan Otomotiv'), ('KCAER', 'Kocaer Çelik'), ('KCHOL', 'Koç Holding'),
  ('KLSER', 'Kaleseramik'), ('KMPUR', 'Kimteks Poliüretan'), ('KONTR', 'Kontrolmatik'), ('KORDS', 'Kordsa'),
  ('KOZAA', 'Koza Madencilik'), ('KOZAL', 'Koza Altın'), ('KRDMD', 'Kardemir D'), ('LOGO', 'Logo Yazılım'),
  ('MAVI', 'Mavi Giyim'), ('MGROS', 'Migros'), ('MIATK', 'Mia Teknoloji'), ('NTHOL', 'Net Holding'),
  ('ODAS', 'Odaş Elektrik'), ('OTKAR', 'Otokar'), ('OYAKC', 'Oyak Çimento'), ('PENTA', 'Penta Teknoloji'),
  ('PETKM', 'Petkim'), ('PGSUS', 'Pegasus'), ('QUAGR', 'Qua Granite'), ('REEDR', 'Reeder Teknoloji'),
  ('SAHOL', 'Sabancı Holding'), ('SASA', 'Sasa Polyester'), ('SDTTR', 'SDT Uzay'), ('SISE', 'Şişecam'),
  ('SKBNK', 'Şekerbank'), ('SMRTG', 'Smart Güneş'), ('SNGYO', 'Sinpaş GYO'), ('SOKM', 'Şok Marketler'),
  ('TATGD', 'Tat Gıda'), ('TAVHL', 'TAV Havalimanları'), ('TCELL', 'Turkcell'), ('THYAO', 'Türk Hava Yolları'),
  ('TKFEN', 'Tekfen Holding'), ('TMSN', 'Tümosan'), ('TOASO', 'Tofaş'), ('TRGYO', 'Torunlar GYO'),
  ('TSKB', 'TSKB'), ('TSPOR', 'Trabzonspor'), ('TTKOM', 'Türk Telekom'), ('TTRAK', 'Türk Traktör'),
  ('TUPRS', 'Tüpraş'), ('TURSG', 'Türkiye Sigorta'), ('ULKER', 'Ülker'), ('VAKBN', 'Vakıfbank'),
  ('VESBE', 'Vestel Beyaz Eşya'), ('VESTL', 'Vestel'), ('YEOTK', 'Yeo Teknoloji'), ('YKBNK', 'Yapı Kredi'),
  ('ZOREN', 'Zorlu Enerji'),
];

/// Yahoo sembolü: kod zaten . = - ^ içeriyorsa olduğu gibi, yoksa BIST (.IS)
String _ys(String s) => RegExp(r'[.=\-^]').hasMatch(s) ? s : '$s.IS';

const _defSec = <String, List<List<String>>>{
  'idx': [
    ['XU100.IS', 'BIST 100'],
    ['XU030.IS', 'BIST 30'],
    ['XBANK.IS', 'BIST Banka'],
  ],
  'fx': [
    ['USDTRY=X', 'Dolar / TL'],
    ['EURTRY=X', 'Euro / TL'],
  ],
  'gold': [
    ['GRAM', 'Gram altın (TL)'],
    ['GC=F', 'Ons altın (USD)'],
  ],
};

class BorsaTab extends StatefulWidget {
  const BorsaTab({super.key});

  @override
  State<BorsaTab> createState() => _BorsaTabState();
}

class _BorsaTabState extends State<BorsaTab> {
  final Map<String, _Q> _q = {};
  _Q? _gram; // ons altın × dolar / 31,1035
  bool _loading = false;
  bool _edit = false; // düzenleme modu (sil / sürükle)
  DateTime? _at;
  Timer? _timer;

  // ---- saklanan ayarlar ----
  late Map<String, List<List<String>>> _sec;
  late List<Map<String, dynamic>> _lists; // {n: ad, s: [[sym, ad], ...]}
  int _cur = 0;

  static List<List<String>> _pairs(dynamic l) => [
        for (final e in (l as List)) [for (final x in (e as List)) x.toString()]
      ];

  void _readPrefs() {
    // ana bölümler
    _sec = {for (final e in _defSec.entries) e.key: [for (final x in e.value) [x[0], tx(x[1])]]};
    try {
      final raw = store.pStr('borsaSec');
      if (raw.isNotEmpty) {
        final j = jsonDecode(raw) as Map;
        for (final k in _sec.keys.toList()) {
          if (j[k] != null) _sec[k] = _pairs(j[k]);
        }
      }
    } catch (_) {}
    // izleme listeleri
    _lists = [];
    try {
      final raw = store.pStr('borsaLists');
      if (raw.isNotEmpty) {
        for (final e in (jsonDecode(raw) as List)) {
          _lists.add({'n': (e['n'] ?? '').toString(), 's': _pairs(e['s'])});
        }
      }
    } catch (_) {}
    if (_lists.isEmpty) {
      // eski tek liste ("borsaWl") taşınır
      final old = store.pStr('borsaWl');
      final codes = old.isEmpty ? <String>[] : old.split(',');
      _lists.add({
        'n': tx('İzleme listem'),
        's': [for (final c in codes) [_ys(c), c]],
      });
    }
    _cur = store.pInt('borsaCur', 0).clamp(0, _lists.length - 1);
  }

  void _save() {
    store.setProf('borsaSec', jsonEncode(_sec));
    store.setProf('borsaLists', jsonEncode(_lists));
    store.setProf('borsaCur', _cur);
  }

  List<List<String>> get _wl => (_lists[_cur]['s'] as List).cast<List<String>>();

  @override
  void initState() {
    super.initState();
    _readPrefs();
    _load();
    _timer = Timer.periodic(const Duration(seconds: 60), (_) => _load());
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _load() async {
    if (_loading) return;
    _loading = true;
    if (mounted) setState(() {});
    final names = <String, String>{};
    for (final l in _sec.values) {
      for (final e in l) {
        if (e[0] != 'GRAM') names[e[0]] = e[1];
      }
    }
    for (final e in _wl) {
      names[e[0]] = e[1];
    }
    // gram altın için ons ve dolar kuru her zaman gerekir
    names.putIfAbsent('GC=F', () => tx('Ons altın (USD)'));
    names.putIfAbsent('USDTRY=X', () => tx('Dolar / TL'));
    final res = await Future.wait([for (final e in names.entries) _fetch(e.key, e.value)]);
    for (final r in res) {
      _q[r.sym] = r;
    }
    // gram altın (TL): ons × USDTRY / 31,1035; seri son kura göre ölçeklenir
    final gc = _q['GC=F'];
    final usd = _q['USDTRY=X'];
    if (gc?.price != null && usd?.price != null) {
      final g = _Q('GRAM', tx('Gram altın (TL)'));
      final k = usd!.price! / 31.1035;
      g.price = gc!.price! * k;
      g.prev = gc.prev == null ? null : gc.prev! * k;
      g.spark = [for (final v in gc.spark) v * k];
      g.cur = 'TRY';
      _gram = g;
    }
    _at = DateTime.now();
    _loading = false;
    if (mounted) setState(() {});
  }

  /// Arama penceresini açar; seçilen (sembol, ad) ile ilgili listeye ekler
  Future<void> _addTo(List<List<String>> list, {bool bist = false}) async {
    final r = await showDialog<(String, String)>(
        context: context, builder: (_) => _SymbolSearch(bist: bist));
    if (r == null) return;
    if (list.any((e) => e[0] == r.$1)) return;
    final test = await _fetch(r.$1, r.$2);
    if (test.err != null || test.price == null) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(tx('"{0}" bulunamadı.', [r.$1]))));
      return;
    }
    list.add([r.$1, r.$2]);
    _q[test.sym] = test;
    _save();
    if (mounted) setState(() {});
  }

  Future<void> _newList() async {
    final n = await askText(context, tx('Yeni izleme listesi'), label: tx('Liste adı'));
    if (n == null || n.trim().isEmpty) return;
    _lists.add({'n': n.trim(), 's': <List<String>>[]});
    _cur = _lists.length - 1;
    _save();
    if (mounted) setState(() {});
  }

  Future<void> _listMenu(int i) async {
    final a = await showDialog<String>(
      context: context,
      builder: (ctx) => SimpleDialog(title: Text(_lists[i]['n'] as String), children: [
        SimpleDialogOption(
            onPressed: () => Navigator.pop(ctx, 'ren'), child: Text(tx('Yeniden adlandır'))),
        if (_lists.length > 1)
          SimpleDialogOption(
              onPressed: () => Navigator.pop(ctx, 'del'),
              child: Text(tx('Listeyi sil'), style: const TextStyle(color: Color(0xFFC0504D)))),
      ]),
    );
    if (a == 'ren') {
      if (!mounted) return;
      final n = await askText(context, tx('Liste adı'), label: tx('Liste adı'), initial: _lists[i]['n'] as String);
      if (n != null && n.trim().isNotEmpty) _lists[i]['n'] = n.trim();
    } else if (a == 'del') {
      if (!mounted) return;
      final ok = await confirmDialog(context, tx('Liste silinsin mi?'), _lists[i]['n'] as String);
      if (!ok) return;
      _lists.removeAt(i);
      _cur = _cur.clamp(0, _lists.length - 1);
    } else {
      return;
    }
    _save();
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final p = palOf(context);
    Widget head(String t, {Widget? trailing}) => Padding(
          padding: const EdgeInsets.fromLTRB(4, 14, 4, 6),
          child: Row(children: [
            Expanded(
                child: Text(t,
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: p.ink))),
            if (trailing != null) trailing,
          ]),
        );
    Widget addBtn(List<List<String>> l, {bool bist = false, String? label}) => TextButton.icon(
        onPressed: () => _addTo(l, bist: bist),
        icon: const Icon(Icons.add_rounded, size: 18),
        label: Text(label ?? tx('Ekle')));
    Widget sec(String title, String key) => Column(children: [
          head(title, trailing: addBtn(_sec[key]!)),
          _items(p, _sec[key]!),
        ]);
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(14, 4, 14, 24),
        children: [
          Row(children: [
            Expanded(
              child: Text(
                  _at == null
                      ? tx('Yükleniyor…')
                      : tx('Son güncelleme {0}', [
                          '${_at!.hour.toString().padLeft(2, '0')}:${_at!.minute.toString().padLeft(2, '0')}'
                        ]),
                  style: TextStyle(color: p.soft, fontSize: 12)),
            ),
            IconButton(
              tooltip: _edit ? tx('Bitti') : tx('Düzenle'),
              onPressed: () => setState(() => _edit = !_edit),
              icon: Icon(_edit ? Icons.check_rounded : Icons.edit_outlined),
            ),
            IconButton(
              tooltip: tx('Yenile'),
              onPressed: _loading ? null : _load,
              icon: _loading
                  ? const SizedBox(
                      width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Icon(Icons.refresh_rounded),
            ),
          ]),
          sec(tx('Endeksler'), 'idx'),
          sec(tx('Döviz'), 'fx'),
          sec(tx('Altın'), 'gold'),
          head(tx('İzleme listesi'), trailing: addBtn(_wl, bist: true, label: tx('Hisse ekle'))),
          // liste sekmeleri: istediğin kadar liste; uzun basınca yeniden adlandır / sil
          SizedBox(
            height: 42,
            child: ListView(scrollDirection: Axis.horizontal, children: [
              for (var i = 0; i < _lists.length; i++)
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: GestureDetector(
                    onLongPress: () => _listMenu(i),
                    child: ChoiceChip(
                      label: Text(_lists[i]['n'] as String),
                      selected: i == _cur,
                      onSelected: (_) {
                        _cur = i;
                        _save();
                        setState(() {});
                        _load();
                      },
                    ),
                  ),
                ),
              ActionChip(
                  avatar: const Icon(Icons.add_rounded, size: 18),
                  label: Text(tx('Yeni liste')),
                  onPressed: _newList),
            ]),
          ),
          const SizedBox(height: 8),
          if (_wl.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Text(tx('Bu listede henüz hisse yok. "Hisse ekle" ile ilk 3 harfi yazıp ara (ör. THY).'),
                  style: TextStyle(color: p.soft, fontSize: 13)),
            ),
          _items(p, _wl),
          const SizedBox(height: 14),
          Text(
            tx('Veriler Yahoo Finance kaynaklıdır; BIST verisi yaklaşık 15 dk gecikmelidir. Bilgi amaçlıdır, yatırım tavsiyesi değildir. Düzenlemek (silmek, sıralamak) için üstteki kalem simgesine dokun; liste adına uzun basarak yeniden adlandırabilir ya da silebilirsin.'),
            style: TextStyle(color: p.soft, fontSize: 11.5, height: 1.4),
          ),
        ],
      ),
    );
  }

  _Q? _qOf(List<String> e) => e[0] == 'GRAM' ? _gram : _q[e[0]];

  /// Bir listenin satırları. Düzenleme modunda sürüklenip sıralanır, silinir.
  Widget _items(Pal p, List<List<String>> l) {
    Widget rowOf(List<String> e, int i) {
      final q = _qOf(e) ?? _Q(e[0], e[1]);
      return _row(p, q,
          key: ValueKey('b_${e[0]}'),
          shownName: e[1],
          index: i,
          onDelete: () {
            l.removeAt(i);
            _save();
            setState(() {});
          });
    }

    if (_edit) {
      return ReorderableListView(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        buildDefaultDragHandles: false,
        onReorder: (a, b) {
          if (b > a) b--;
          final x = l.removeAt(a);
          l.insert(b, x);
          _save();
          setState(() {});
        },
        children: [for (var i = 0; i < l.length; i++) rowOf(l[i], i)],
      );
    }
    return Column(children: [for (var i = 0; i < l.length; i++) rowOf(l[i], i)]);
  }

  Widget _row(Pal p, _Q q,
      {required Key key,
      required String shownName,
      required int index,
      required VoidCallback onDelete}) {
    final pct = q.pct;
    final up = (pct ?? 0) >= 0;
    final col = pct == null ? p.soft : (up ? const Color(0xFF2E9E5B) : const Color(0xFFD64545));
    final dec = (q.price ?? 0) >= 1000 ? 2 : ((q.price ?? 0) >= 10 ? 2 : 4);
    return Container(
      key: key,
      margin: const EdgeInsets.only(bottom: 6),
      decoration: BoxDecoration(
        color: p.card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: p.line),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: (q.price == null || _edit)
            ? null
            : () => showModalBottomSheet(
                  context: context,
                  isScrollControlled: true,
                  builder: (_) => _ChartSheet(q.sym == 'GRAM' ? 'GC=F' : q.sym, shownName,
                      gramK: q.sym == 'GRAM' ? (_q['USDTRY=X']?.price ?? 0) / 31.1035 : 1),
                ),
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: _edit ? 6 : 14, vertical: 10),
          child: Row(children: [
            if (_edit)
              ReorderableDragStartListener(
                index: index,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  child: Icon(Icons.drag_handle_rounded, color: p.soft),
                ),
              ),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(shownName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: p.ink)),
                Text(q.err ?? (q.sym == 'GRAM' ? 'GC=F × USDTRY' : q.sym.replaceAll('.IS', '')),
                    style: TextStyle(fontSize: 11.5, color: q.err != null ? col : p.soft)),
              ]),
            ),
            if (q.spark.length >= 2 && !_edit)
              SizedBox(
                width: 64,
                height: 26,
                child: CustomPaint(painter: _SparkPainter(q.spark, col)),
              ),
            const SizedBox(width: 10),
            if (_edit)
              IconButton(
                  tooltip: tx('Kaldır'),
                  onPressed: onDelete,
                  icon: const Icon(Icons.remove_circle_outline_rounded, color: Color(0xFFC0504D)))
            else
              SizedBox(
                width: 92,
                child: Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                  Text(q.price == null ? '—' : _fmt(q.price!, dec),
                      style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: p.ink)),
                  Text(pct == null ? '' : '${up ? '+' : ''}${_fmt(pct, 2)}%',
                      style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: col)),
                ]),
              ),
          ]),
        ),
      ),
    );
  }
}

/// 1.25.99: sembol arama penceresi. En az 3 harf yazınca Yahoo aramasıyla eşleşenleri listeler
/// (BIST .IS sonuçları önde); servis yanıt vermezse gömülü BIST listesinde arar.
/// Dönen değer: (Yahoo sembolü, görünen ad).
class _SymbolSearch extends StatefulWidget {
  final bool bist; // true: hisse arama (BIST önde); false: her tür sembol
  const _SymbolSearch({required this.bist});

  @override
  State<_SymbolSearch> createState() => _SymbolSearchState();
}

class _SymbolSearchState extends State<_SymbolSearch> {
  final _c = TextEditingController();
  Timer? _deb;
  List<(String, String, String)> _res = []; // sembol, ad, borsa
  bool _busy = false;
  String _last = '';

  @override
  void dispose() {
    _deb?.cancel();
    _c.dispose();
    super.dispose();
  }

  String _norm(String s) => s
      .toLowerCase()
      .replaceAll('ı', 'i')
      .replaceAll('İ', 'i')
      .replaceAll('ş', 's')
      .replaceAll('ğ', 'g')
      .replaceAll('ü', 'u')
      .replaceAll('ö', 'o')
      .replaceAll('ç', 'c');

  void _onChanged(String v) {
    _deb?.cancel();
    final t = v.trim();
    if (t.length < 3) {
      setState(() {
        _res = [];
        _busy = false;
      });
      return;
    }
    _deb = Timer(const Duration(milliseconds: 350), () => _search(t));
  }

  Future<void> _search(String t) async {
    _last = t;
    setState(() => _busy = true);
    final out = <(String, String, String)>[];
    // 1) gömülü BIST listesi (anında)
    final n = _norm(t);
    for (final e in _bistList) {
      if (_norm(e.$1).startsWith(n) || _norm(e.$2).contains(n)) {
        out.add(('${e.$1}.IS', e.$2, 'BIST'));
      }
    }
    // 2) Yahoo arama servisi
    try {
      final j = await httpGetJson(
          Uri.https('query1.finance.yahoo.com', '/v1/finance/search',
              {'q': t, 'quotesCount': '20', 'newsCount': '0', 'lang': 'tr-TR', 'region': 'TR'}),
          ua: _ua);
      for (final x in (j['quotes'] as List? ?? const [])) {
        final sym = (x['symbol'] ?? '').toString();
        if (sym.isEmpty) continue;
        final nm = (x['shortname'] ?? x['longname'] ?? sym).toString();
        final ex = (x['exchDisp'] ?? x['exchange'] ?? '').toString();
        if (out.any((o) => o.$1 == sym)) continue;
        out.add((sym, nm, sym.endsWith('.IS') ? 'BIST' : ex));
      }
    } catch (_) {}
    // BIST sonuçları önde
    out.sort((a, b) {
      final ai = a.$1.endsWith('.IS') ? 0 : 1, bi = b.$1.endsWith('.IS') ? 0 : 1;
      return ai != bi ? ai - bi : a.$1.compareTo(b.$1);
    });
    if (!mounted || _last != t) return;
    setState(() {
      _res = out;
      _busy = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final p = palOf(context);
    final t = _c.text.trim();
    return AlertDialog(
      title: Text(widget.bist ? tx('Hisse ara') : tx('Sembol ara')),
      content: SizedBox(
        width: double.maxFinite,
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          TextField(
            controller: _c,
            autofocus: true,
            textCapitalization: TextCapitalization.characters,
            onChanged: _onChanged,
            decoration: InputDecoration(
              labelText: tx('İlk 3 harfi yaz (ör. THY)'),
              suffixIcon: _busy
                  ? const Padding(
                      padding: EdgeInsets.all(12),
                      child: SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)))
                  : null,
            ),
          ),
          const SizedBox(height: 8),
          Flexible(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 340),
              child: ListView(shrinkWrap: true, children: [
                if (t.length < 3)
                  Padding(
                    padding: const EdgeInsets.all(8),
                    child: Text(tx('Aramak için en az 3 harf yaz.'),
                        style: TextStyle(color: p.soft, fontSize: 13)),
                  ),
                for (final r in _res)
                  ListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    title: Text(r.$1.replaceAll('.IS', ''),
                        style: const TextStyle(fontWeight: FontWeight.w800)),
                    subtitle: Text(r.$2, maxLines: 1, overflow: TextOverflow.ellipsis),
                    trailing: Text(r.$3, style: TextStyle(fontSize: 11.5, color: p.soft)),
                    onTap: () => Navigator.pop(context, (r.$1, r.$2)),
                  ),
                if (t.length >= 3 && !_busy && _res.isEmpty)
                  Padding(
                    padding: const EdgeInsets.all(8),
                    child: Text(tx('Sonuç yok. Kodu bilirsen aşağıdan doğrudan ekleyebilirsin.'),
                        style: TextStyle(color: p.soft, fontSize: 13)),
                  ),
                if (t.length >= 2)
                  ListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.add_circle_outline_rounded),
                    title: Text(tx('“{0}” kodunu doğrudan ekle', [t.toUpperCase()])),
                    onTap: () => Navigator.pop(context, (_ys(t.toUpperCase().replaceAll(' ', '')), t.toUpperCase())),
                  ),
              ]),
            ),
          ),
        ]),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(tx('Vazgeç'))),
      ],
    );
  }
}

class _SparkPainter extends CustomPainter {
  final List<double> v;
  final Color c;
  _SparkPainter(this.v, this.c);

  @override
  void paint(Canvas canvas, Size s) {
    if (v.length < 2) return;
    var lo = v.first, hi = v.first;
    for (final x in v) {
      if (x < lo) lo = x;
      if (x > hi) hi = x;
    }
    final span = (hi - lo) == 0 ? 1.0 : (hi - lo);
    final path = Path();
    for (var i = 0; i < v.length; i++) {
      final x = s.width * i / (v.length - 1);
      final y = s.height - (v[i] - lo) / span * (s.height - 2) - 1;
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    canvas.drawPath(
        path,
        Paint()
          ..color = c
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.6
          ..strokeJoin = StrokeJoin.round);
  }

  @override
  bool shouldRepaint(covariant _SparkPainter o) => o.v != v || o.c != c;
}

/// Satıra dokununca açılan büyük grafik (1.25.99): gün içi (5 dk), 5 gün (saatlik), 1 ay / 6 ay / 1 yıl (günlük), tümü (aylık).
/// Çizgi (dolgulu alan) ya da mum; fiyat/tarih eksenleri; parmakla dokununca çapraz çizgi ve o noktanın değeri.
class _ChartSheet extends StatefulWidget {
  final String sym;
  final String name;
  final double gramK;
  const _ChartSheet(this.sym, this.name, {this.gramK = 1});

  @override
  State<_ChartSheet> createState() => _ChartSheetState();
}

class _ChartSheetState extends State<_ChartSheet> {
  static const _ranges = [
    ('1d', '5m', '1G'),
    ('5d', '60m', '5G'),
    ('1mo', '1d', '1A'),
    ('6mo', '1d', '6A'),
    ('1y', '1d', '1Y'),
    ('max', '1mo', 'Tümü'),
  ];
  String _r = '1mo';
  bool _candle = false;
  _Q? _d;
  bool _busy = true;
  int? _sel; // dokunulan nokta

  @override
  void initState() {
    super.initState();
    _go();
  }

  Future<void> _go() async {
    setState(() {
      _busy = true;
      _sel = null;
    });
    final r = _ranges.firstWhere((e) => e.$1 == _r);
    final q = await _fetch(widget.sym, widget.name, range: r.$1, interval: r.$2);
    final k = widget.gramK;
    if (k != 1) {
      q.spark = [for (final v in q.spark) v * k];
      q.op = [for (final v in q.op) v * k];
      q.hi = [for (final v in q.hi) v * k];
      q.lo = [for (final v in q.lo) v * k];
    }
    if (!mounted) return;
    setState(() {
      _d = q;
      _busy = false;
    });
  }

  bool get _intraday => _r == '1d' || _r == '5d';

  String _when(int ts) {
    if (ts <= 0) return '';
    final d = DateTime.fromMillisecondsSinceEpoch(ts * 1000);
    String t(int v) => v.toString().padLeft(2, '0');
    if (_intraday) return '${t(d.day)}.${t(d.month)} ${t(d.hour)}:${t(d.minute)}';
    if (_r == 'max') return '${t(d.month)}.${d.year}';
    return '${t(d.day)}.${t(d.month)}.${d.year}';
  }

  @override
  Widget build(BuildContext context) {
    final p = palOf(context);
    final d = _d;
    final sp = d?.spark ?? const <double>[];
    final has = sp.length >= 2;
    final i = (_sel ?? (sp.length - 1)).clamp(0, sp.isEmpty ? 0 : sp.length - 1);
    final up = !has || sp.last >= sp.first;
    final col = up ? const Color(0xFF2E9E5B) : const Color(0xFFD64545);
    final cur = has ? sp[i] : null;
    final chg = (!has || sp.first == 0 || cur == null) ? null : (cur - sp.first) / sp.first * 100;
    double hiV = 0, loV = 0;
    if (has) {
      hiV = (d!.hi.isEmpty ? sp : d.hi).reduce((a, b) => a > b ? a : b);
      loV = (d.lo.isEmpty ? sp : d.lo).reduce((a, b) => a < b ? a : b);
    }
    Widget stat(String k, double? v) => Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(k, style: TextStyle(fontSize: 11.5, color: p.soft)),
            Text(v == null ? '—' : _fmt(v, v >= 10 ? 2 : 4),
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: p.ink)),
          ]),
        );
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 14, 18, 14),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Expanded(
                child: Text(widget.name,
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: p.ink))),
            // Çizgi / Mum
            SegmentedButton<bool>(
              showSelectedIcon: false,
              style: const ButtonStyle(visualDensity: VisualDensity.compact),
              segments: [
                ButtonSegment(value: false, label: Text(tx('Çizgi'))),
                ButtonSegment(value: true, label: Text(tx('Mum'))),
              ],
              selected: {_candle},
              onSelectionChanged: (v) => setState(() => _candle = v.first),
            ),
          ]),
          const SizedBox(height: 4),
          Text(
              cur == null
                  ? ''
                  : '${_fmt(cur, cur >= 10 ? 2 : 4)}   ${chg == null ? '' : '${chg >= 0 ? '+' : ''}${_fmt(chg, 2)}%'}   •   ${_when(d!.ts.length > i ? d.ts[i] : 0)}',
              style: TextStyle(color: col, fontWeight: FontWeight.w700)),
          const SizedBox(height: 10),
          SizedBox(
            height: 260,
            width: double.infinity,
            child: _busy
                ? const Center(child: CircularProgressIndicator())
                : (!has
                    ? Center(child: Text(tx('Veri yok'), style: TextStyle(color: p.soft)))
                    : LayoutBuilder(builder: (context, bc) {
                        void touch(double dx) {
                          const padL = 6.0, padR = 58.0;
                          final w = bc.maxWidth - padL - padR;
                          final f = ((dx - padL) / w).clamp(0.0, 1.0);
                          setState(() => _sel = (f * (sp.length - 1)).round());
                        }

                        return GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTapDown: (e) => touch(e.localPosition.dx),
                          onHorizontalDragStart: (e) => touch(e.localPosition.dx),
                          onHorizontalDragUpdate: (e) => touch(e.localPosition.dx),
                          onTapUp: (_) {},
                          child: CustomPaint(
                            size: Size(bc.maxWidth, 260),
                            painter: _BigChartPainter(
                              d: d!,
                              candle: _candle,
                              sel: _sel,
                              col: col,
                              ink: p.ink,
                              soft: p.soft,
                              grid: p.line,
                              label: _when,
                              short: !_intraday,
                              maxRange: _r == 'max',
                            ),
                          ),
                        );
                      })),
          ),
          const SizedBox(height: 10),
          if (has)
            Row(children: [
              stat(tx('Açılış'), d!.op.isEmpty ? sp.first : d.op.first),
              stat(tx('Yüksek'), hiV),
              stat(tx('Düşük'), loV),
              stat(tx('Son'), sp.last),
            ]),
          const SizedBox(height: 10),
          Wrap(spacing: 8, children: [
            for (final r in _ranges)
              ChoiceChip(
                label: Text(r.$3 == 'Tümü' ? tx('Tümü') : r.$3),
                selected: _r == r.$1,
                onSelected: (_) {
                  _r = r.$1;
                  _go();
                },
              ),
          ]),
        ]),
      ),
    );
  }
}

class _BigChartPainter extends CustomPainter {
  final _Q d;
  final bool candle;
  final int? sel;
  final Color col, ink, soft, grid;
  final String Function(int) label;
  final bool short;
  final bool maxRange;
  _BigChartPainter({
    required this.d,
    required this.candle,
    required this.sel,
    required this.col,
    required this.ink,
    required this.soft,
    required this.grid,
    required this.label,
    required this.short,
    required this.maxRange,
  });

  void _text(Canvas c, String t, Offset o, {Color? color, double size = 10.5, bool right = false, bool center = false}) {
    final tp = TextPainter(
        text: TextSpan(text: t, style: TextStyle(fontSize: size, color: color ?? soft)),
        textDirection: TextDirection.ltr)
      ..layout();
    var dx = o.dx;
    if (right) dx -= tp.width;
    if (center) dx -= tp.width / 2;
    tp.paint(c, Offset(dx, o.dy - tp.height / 2));
  }

  @override
  void paint(Canvas canvas, Size s) {
    final v = d.spark;
    final n = v.length;
    if (n < 2) return;
    const padL = 6.0, padR = 58.0, padT = 8.0, padB = 22.0;
    final w = s.width - padL - padR, h = s.height - padT - padB;
    var lo = (candle && d.lo.length == n) ? d.lo.reduce((a, b) => a < b ? a : b) : v.reduce((a, b) => a < b ? a : b);
    var hi = (candle && d.hi.length == n) ? d.hi.reduce((a, b) => a > b ? a : b) : v.reduce((a, b) => a > b ? a : b);
    if (hi == lo) {
      hi += 1;
      lo -= 1;
    }
    final pad = (hi - lo) * 0.06;
    lo -= pad;
    hi += pad;
    double X(int i) => padL + w * i / (n - 1);
    double Y(double x) => padT + h * (1 - (x - lo) / (hi - lo));
    // ızgara + fiyat etiketleri (sağda)
    final gp = Paint()
      ..color = grid.withOpacity(0.6)
      ..strokeWidth = 1;
    for (var k = 0; k <= 4; k++) {
      final val = lo + (hi - lo) * k / 4;
      final y = Y(val);
      canvas.drawLine(Offset(padL, y), Offset(padL + w, y), gp);
      _text(canvas, _fmt(val, val >= 10 ? 2 : 4), Offset(s.width - 2, y), right: true);
    }
    // zaman etiketleri (altta, 4 adet)
    if (d.ts.length == n) {
      for (var k = 0; k < 4; k++) {
        final i = ((n - 1) * k / 3).round();
        final t = label(d.ts[i]);
        final parts = t.split(' ');
        _text(canvas, short ? t : parts.length > 1 ? parts[0] : t, Offset(X(i).clamp(padL + 18, padL + w - 18), s.height - 10), center: true);
      }
    }
    if (candle && d.op.length == n && d.hi.length == n && d.lo.length == n) {
      final bw = (w / n * 0.62).clamp(1.2, 14.0);
      for (var i = 0; i < n; i++) {
        final upc = v[i] >= d.op[i];
        final c = upc ? const Color(0xFF2E9E5B) : const Color(0xFFD64545);
        final pt = Paint()
          ..color = c
          ..strokeWidth = 1.2;
        canvas.drawLine(Offset(X(i), Y(d.hi[i])), Offset(X(i), Y(d.lo[i])), pt);
        final top = Y(upc ? v[i] : d.op[i]), bot = Y(upc ? d.op[i] : v[i]);
        canvas.drawRect(Rect.fromLTRB(X(i) - bw / 2, top, X(i) + bw / 2, bot < top + 1 ? top + 1 : bot), pt..style = PaintingStyle.fill);
      }
    } else {
      final path = Path();
      for (var i = 0; i < n; i++) {
        if (i == 0) {
          path.moveTo(X(i), Y(v[i]));
        } else {
          path.lineTo(X(i), Y(v[i]));
        }
      }
      final fill = Path.from(path)
        ..lineTo(X(n - 1), padT + h)
        ..lineTo(X(0), padT + h)
        ..close();
      canvas.drawPath(
          fill,
          Paint()
            ..shader = LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [col.withOpacity(0.28), col.withOpacity(0.0)],
            ).createShader(Rect.fromLTWH(padL, padT, w, h)));
      canvas.drawPath(
          path,
          Paint()
            ..color = col
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.8
            ..strokeJoin = StrokeJoin.round);
    }
    // seçili nokta: dikey + yatay çizgi ve nokta
    if (sel != null && sel! >= 0 && sel! < n) {
      final x = X(sel!), y = Y(v[sel!]);
      final cp = Paint()
        ..color = ink.withOpacity(0.45)
        ..strokeWidth = 1;
      canvas.drawLine(Offset(x, padT), Offset(x, padT + h), cp);
      canvas.drawLine(Offset(padL, y), Offset(padL + w, y), cp);
      canvas.drawCircle(Offset(x, y), 4.5, Paint()..color = col);
      canvas.drawCircle(Offset(x, y), 4.5, Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5);
    }
  }

  @override
  bool shouldRepaint(covariant _BigChartPainter o) =>
      o.d != d || o.candle != candle || o.sel != sel || o.col != col;
}
