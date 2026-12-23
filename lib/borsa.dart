import 'dart:async';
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
    final cl = (((r['indicators']['quote']) as List).first['close'] as List)
        .whereType<num>()
        .map((e) => e.toDouble())
        .toList();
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

class BorsaTab extends StatefulWidget {
  const BorsaTab({super.key});

  @override
  State<BorsaTab> createState() => _BorsaTabState();
}

class _BorsaTabState extends State<BorsaTab> {
  static const _idx = [
    ('XU100.IS', 'BIST 100'),
    ('XU030.IS', 'BIST 30'),
    ('XBANK.IS', 'BIST Banka'),
  ];
  static const _fx = [
    ('USDTRY=X', 'Dolar / TL'),
    ('EURTRY=X', 'Euro / TL'),
  ];

  final Map<String, _Q> _q = {};
  _Q? _gram; // ons altın × dolar / 31,1035
  bool _loading = false;
  DateTime? _at;
  Timer? _timer;

  List<String> get _wl {
    final s = store.pStr('borsaWl');
    return s.isEmpty ? <String>[] : s.split(',');
  }

  @override
  void initState() {
    super.initState();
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
    final jobs = <Future<_Q>>[
      for (final e in _idx) _fetch(e.$1, e.$2),
      for (final e in _fx) _fetch(e.$1, e.$2),
      _fetch('GC=F', tx('Ons altın (USD)')),
      for (final s in _wl) _fetch(s.contains('.') ? s : '$s.IS', s),
    ];
    final res = await Future.wait(jobs);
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

  Future<void> _add() async {
    final c = TextEditingController();
    final s = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(tx('Hisse ekle')),
        content: TextField(
          controller: c,
          autofocus: true,
          textCapitalization: TextCapitalization.characters,
          decoration: InputDecoration(
              labelText: tx('Hisse kodu'), hintText: 'THYAO, ASELS, EREGL'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text(tx('Vazgeç'))),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, c.text), child: Text(tx('Ekle'))),
        ],
      ),
    );
    c.dispose();
    final code = (s ?? '').trim().toUpperCase().replaceAll(' ', '');
    if (code.isEmpty) return;
    if (_wl.contains(code)) return;
    final test = await _fetch(code.contains('.') ? code : '$code.IS', code);
    if (test.err != null || test.price == null) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(tx('"{0}" bulunamadı.', [code]))));
      return;
    }
    store.setProf('borsaWl', [..._wl, code].join(','));
    _q[test.sym] = test;
    if (mounted) setState(() {});
  }

  Future<void> _remove(String code) async {
    final ok = await confirmDialog(context, tx('Listeden çıkarılsın mı?'), code);
    if (!ok) return;
    store.setProf('borsaWl', _wl.where((x) => x != code).join(','));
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
    Widget rows(List<_Q?> l, {void Function(String)? onLong}) => Column(children: [
          for (final q in l)
            if (q != null) _row(p, q, onLong: onLong),
        ]);
    final wl = _wl;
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
              tooltip: tx('Yenile'),
              onPressed: _loading ? null : _load,
              icon: _loading
                  ? const SizedBox(
                      width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Icon(Icons.refresh_rounded),
            ),
          ]),
          head(tx('Endeksler')),
          rows([for (final e in _idx) _q[e.$1] ?? _Q(e.$1, e.$2)]),
          head(tx('Döviz')),
          rows([for (final e in _fx) _q[e.$1] ?? _Q(e.$1, e.$2)]),
          head(tx('Altın')),
          rows([_gram, _q['GC=F']]),
          head(tx('İzleme listem'),
              trailing: TextButton.icon(
                  onPressed: _add,
                  icon: const Icon(Icons.add_rounded, size: 18),
                  label: Text(tx('Hisse ekle')))),
          if (wl.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Text(tx('Henüz hisse yok. "Hisse ekle" ile BIST kodu gir (ör. THYAO).'),
                  style: TextStyle(color: p.soft, fontSize: 13)),
            ),
          rows([
            for (final s in wl) _q[s.contains('.') ? s : '$s.IS'] ?? _Q(s, s)
          ], onLong: (sym) => _remove(sym.replaceAll('.IS', ''))),
          const SizedBox(height: 14),
          Text(
            tx('Veriler Yahoo Finance kaynaklıdır; BIST verisi yaklaşık 15 dk gecikmelidir. Bilgi amaçlıdır, yatırım tavsiyesi değildir. Listeden çıkarmak için hisseye uzun bas.'),
            style: TextStyle(color: p.soft, fontSize: 11.5, height: 1.4),
          ),
        ],
      ),
    );
  }

  Widget _row(Pal p, _Q q, {void Function(String)? onLong}) {
    final pct = q.pct;
    final up = (pct ?? 0) >= 0;
    final col = pct == null ? p.soft : (up ? const Color(0xFF2E9E5B) : const Color(0xFFD64545));
    final dec = (q.price ?? 0) >= 1000 ? 2 : ((q.price ?? 0) >= 10 ? 2 : 4);
    return Container(
      margin: const EdgeInsets.only(bottom: 6),
      decoration: BoxDecoration(
        color: p.card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: p.line),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: q.price == null
            ? null
            : () => showModalBottomSheet(
                  context: context,
                  isScrollControlled: true,
                  builder: (_) => _ChartSheet(q.sym == 'GRAM' ? 'GC=F' : q.sym, q.name,
                      gramK: q.sym == 'GRAM' ? (_q['USDTRY=X']?.price ?? 0) / 31.1035 : 1),
                ),
        onLongPress: onLong == null ? null : () => onLong(q.sym),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          child: Row(children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(q.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: p.ink)),
                Text(q.err ?? (q.sym == 'GRAM' ? 'GC=F × USDTRY' : q.sym),
                    style: TextStyle(fontSize: 11.5, color: q.err != null ? col : p.soft)),
              ]),
            ),
            if (q.spark.length >= 2)
              SizedBox(
                width: 64,
                height: 26,
                child: CustomPaint(painter: _SparkPainter(q.spark, col)),
              ),
            const SizedBox(width: 10),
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

/// Satıra dokununca açılan büyük grafik: 5 gün / 1 ay / 6 ay / 1 yıl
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
    ('5d', '1d', '5G'),
    ('1mo', '1d', '1A'),
    ('6mo', '1d', '6A'),
    ('1y', '1wk', '1Y'),
  ];
  String _r = '1mo';
  _Q? _d;
  bool _busy = true;

  @override
  void initState() {
    super.initState();
    _go();
  }

  Future<void> _go() async {
    setState(() => _busy = true);
    final r = _ranges.firstWhere((e) => e.$1 == _r);
    final q = await _fetch(widget.sym, widget.name, range: r.$1, interval: r.$2);
    if (widget.gramK != 1) q.spark = [for (final v in q.spark) v * widget.gramK];
    if (!mounted) return;
    setState(() {
      _d = q;
      _busy = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final p = palOf(context);
    final d = _d;
    final sp = d?.spark ?? const <double>[];
    final up = sp.length < 2 || sp.last >= sp.first;
    final col = up ? const Color(0xFF2E9E5B) : const Color(0xFFD64545);
    final chg = sp.length < 2 || sp.first == 0 ? null : (sp.last - sp.first) / sp.first * 100;
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 14, 18, 18),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(widget.name,
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: p.ink)),
          const SizedBox(height: 4),
          Text(
              chg == null ? '' : '${up ? '+' : ''}${_fmt(chg, 2)}%  •  ${_fmt(sp.first, 2)} → ${_fmt(sp.last, 2)}',
              style: TextStyle(color: col, fontWeight: FontWeight.w700)),
          const SizedBox(height: 12),
          SizedBox(
            height: 180,
            width: double.infinity,
            child: _busy
                ? const Center(child: CircularProgressIndicator())
                : (sp.length < 2
                    ? Center(child: Text(tx('Veri yok'), style: TextStyle(color: p.soft)))
                    : CustomPaint(painter: _SparkPainter(sp, col))),
          ),
          const SizedBox(height: 12),
          Wrap(spacing: 8, children: [
            for (final r in _ranges)
              ChoiceChip(
                label: Text(r.$3),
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
