import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' show ImageFilter;
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'data.dart';
import 'strings.dart';
import 'prayer.dart' show prayer;
import 'theme.dart';
import 'weather.dart' show weather;
import 'ui.dart';

// ---------------------------------------------------------------
// AMBİYANS ARKA PLAN
//  Her sayfanın arkasında, o sayfanın rengine ait açık-koyu tonlar arasında yumuşak geçiş
//  ve saydam şekiller. Kartlar dolu renkte kaldığı için yazılar okunur.
//  Ana ekran: her açılışta / uygulamaya dönüşte şu şekillerden biri rastgele gelir:
//    R (iki dalga), D (dalga sol altta), D (dalga sol üstte), büyük baloncuklar, uzun S, çift S,
//    baloncuk kümesi, yarım daireler, dalga katmanları, spiral (Ayarlar'dan sabitlenebilir).
//  Ayarlar > Ana ekran > Arka plan: Standart şekiller ya da Telefondan resimler (saydamlık, bulanıklık, değişim süresi).
//  Hava durumu sayfası: güncel hava koduna göre güneş, bulut, yağmur, kar, sis, fırtına, gece.
//  Ayarlar > Ana ekran > "Ambiyans arka plan" ile hepsi birden kapatılır.
// ---------------------------------------------------------------
const double _kSynodic = 29.530588853;

/// 1.25.112: ayın yaşı (gün): 0 = yeni ay, ~14.77 = dolunay. Referans yeni ay: 2000-01-06 18:14 UTC.
double moonAgeDays() {
  final d = DateTime.now().toUtc().difference(DateTime.utc(2000, 1, 6, 18, 14)).inSeconds / 86400.0;
  final a = d % _kSynodic;
  return a < 0 ? a + _kSynodic : a;
}

/// 1.25.112: Ana ekran arka planı hava durumu (hareketli) seçili mi
bool ambWxOn() => store.pBool('ambwx', false);

/// Ana ekran hava arka planı için (hava kodu, gece mi); veri yoksa null (standart şekle döner).
/// Gece: güneş doğuş/batış saatine göre (namaz vakitleri varsa), yoksa 06-20 dışı.
(int, bool)? homeWx() {
  if (!ambWxOn()) return null;
  final c = weather.data?.nowCode;
  if (c == null) return null;
  final now = DateTime.now();
  final cur = now.hour * 60 + now.minute;
  var night = now.hour < 6 || now.hour >= 20;
  try {
    final t = prayer.times;
    if (t != null && t.length >= 5) {
      int mn(String x) {
        final q = x.split(':');
        return int.parse(q[0].trim()) * 60 + int.parse(q[1].trim());
      }
      night = cur < mn(t[1]) || cur >= mn(t[4]);
    }
  } catch (_) {}
  return (c, night);
}

bool ambienceOn() => store.pBool('amb', true);

/// Sade gradyan: şekilsiz, yukarıdan aşağı açılan ton (Ayarlar > Ana ekran)
bool ambFlat() => store.pBool('ambflat', false);

/// Ana ekran şekli sayısı
const int kAmbShapes = 10;

/// Sabitlenen ana ekran şekli (-1: her açılışta rastgele)
int ambShape() => store.pInt('ambshape', -1);

/// Belirginlik: 0 hafif, 1 normal, 2 belirgin
int ambInt() => store.pInt('ambint', 1);

/// Telefondan resim modu mu (Ayarlar > Ana ekran > Arka plan > Telefondan)
bool ambPhone() => store.pInt('ambmode', 0) == 1;

/// Seçilen resim dosyalarının adları
List<String> ambImages() {
  final s = store.pStr('ambimgs');
  return s.isEmpty ? <String>[] : s.split('|');
}

/// Şu an gösterilecek resmin dosya adı
String? ambCurrentImage() {
  final l = ambImages();
  if (l.isEmpty) return null;
  return l[store.pInt('ambidx', 0) % l.length];
}

/// Süre dolduysa ya da (her açılışta seçiliyse) uygulama açıldığında sonraki resme geçer
void ambAdvance({required bool launch}) {
  final l = ambImages();
  if (l.length < 2 || !ambPhone()) return;
  final each = store.pInt('ambeach', 0);
  final now = DateTime.now().millisecondsSinceEpoch;
  final due = each <= 0 ? launch : (now - store.pInt('ambat', 0) >= each * 1000);
  if (!due) return;
  var i = store.pInt('ambidx', 0) % l.length;
  if (store.pBool('ambrand', false)) {
    var j = math.Random().nextInt(l.length - 1);
    if (j >= i) j++;
    i = j;
  } else {
    i = (i + 1) % l.length;
  }
  store.setProf('ambidx', i);
  store.setProf('ambat', now);
}

String? _ambDir;
Future<void> _ambLoadDir() async {
  if (_ambDir != null) return;
  try {
    _ambDir = (await store.voiceDir()).path;
  } catch (_) {}
}

/// AppBar / Scaffold rengi: ambiyans açıkken saydam (arkadaki geçiş görünsün)
Color ambBg(Pal p) => ambienceOn() ? Colors.transparent : p.bg;

// kind -> (renk, şekil türü). Renk null ise temanın vurgu rengi kullanılır.
// Şekil türü 0 = ana ekran (rastgele R / D / kalp)
// 1.25.83: tüm renkler sakin mavi / yeşil / gri-mavi ailesinde (_calm ayrıca bu aralığa çeker)
const Map<String, (Color?, int)> _kinds = {
  'home': (null, 0),
  'wallet': (Color(0xFF4F9C8A), 1),
  'study': (Color(0xFF5B8FB5), 2),
  'media': (Color(0xFF5E86A3), 3),
  'settings': (Color(0xFF6B8CA8), 4),
  'stats': (Color(0xFF5FA39A), 1),
  'diary': (Color(0xFF6E94A6), 2),
  'tools': (Color(0xFF17A9C4), 3),
  'short': (Color(0xFF6A8FB0), 4),
  'weather': (Color(0xFF3FA7E0), 1),
  'misc': (null, 2),
};

class AmbientBg extends StatefulWidget {
  final String kind;

  /// Doluysa hava durumu arka planı: (WMO hava kodu, gece mi)
  final (int, bool)? wx;
  const AmbientBg({super.key, this.kind = 'home', this.wx});

  @override
  State<AmbientBg> createState() => _AmbientBgState();
}

class _AmbientBgState extends State<AmbientBg> with WidgetsBindingObserver {
  int _v = 0; // ana ekran şekli 0..9 (R, D, D, baloncuk, S, çift S, küme, yarım daire, katman, spiral)

  @override
  void initState() {
    super.initState();
    _v = _pick();
    _ambLoadDir().then((_) {
      if (mounted) setState(() {});
    });
    if (widget.kind == 'home') {
      WidgetsBinding.instance.addObserver(this);
      WidgetsBinding.instance.addPostFrameCallback((_) => ambAdvance(launch: true));
    }
  }

  /// Ana ekranda sabitlenmiş şekil ya da rastgele; diğer sayfalarda 0 = kendi şekli, 1-2 = baloncuk / S
  int _pick() {
    if (widget.kind == 'home') {
      final f = ambShape();
      return (f >= 0 && f < kAmbShapes) ? f : math.Random().nextInt(kAmbShapes);
    }
    return math.Random().nextInt(3);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState s) {
    // uygulamaya her dönüşte yeni şekil
    if (s == AppLifecycleState.resumed && mounted) {
      ambAdvance(launch: true);
      setState(() => _v = _pick());
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final w = widget.wx ?? (widget.kind == 'home' ? homeWx() : null);
    if (w != null) return _WxBg(code: w.$1, night: w.$2);
    final p = palOf(context);
    final k = _kinds[widget.kind] ?? _kinds['misc']!;
    final base = _calm(k.$1 ?? p.accent);
    Color mix(double o) => Color.alphaBlend(base.withOpacity(o), p.bg);
    // 1.25.83: renkler hafif ve saydam (eski değerlerin yaklaşık yarısı)
    final a = p.dark ? [0.18, 0.06, 0.14] : [0.16, 0.05, 0.12];
    final flat = ambFlat();
    // Belirginlik: hafif 1.0, normal 1.25, belirgin 1.6 (koyu temada artış yarı kadar)
    final im = ambInt() == 0 ? 1.0 : (ambInt() == 2 ? 1.6 : 1.25);
    final mul = p.dark ? 1 + (im - 1) * 0.5 : im;
    // Telefondan resim: ana ekranda her zaman, diğer sayfalarda "Tüm sayfalarda" açıksa
    final img = ambPhone() && (widget.kind == 'home' || store.pBool('ambpage', false))
        ? ambCurrentImage()
        : null;
    final imgFile = (img != null && _ambDir != null) ? File('$_ambDir/$img') : null;
    // Sade gradyan: yukarıdan aşağı gittikçe açılan ton, şekil yok
    final fa = p.dark ? [0.22, 0.12, 0.04] : [0.19, 0.10, 0.03];
    return IgnorePointer(
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: flat
              ? LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [mix(fa[0]), mix(fa[1]), mix(fa[2])],
                  stops: const [0.0, 0.5, 1.0],
                )
              : LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [mix(a[0]), mix(a[1]), mix(a[2])],
                  stops: const [0.0, 0.5, 1.0],
                ),
        ),
        child: imgFile != null
            ? Stack(fit: StackFit.expand, children: [
                // resmin kapatmadığı yerler: standart arka plan (şekiller) ya da sabit gri
                if (store.pInt('ambgap', 0) == 1)
                  ColoredBox(color: p.dark ? const Color(0xFF2B2D31) : const Color(0xFFD9DCE0))
                else if (!flat)
                  CustomPaint(
                    painter: _ShapePainter(p.dark, base, k.$2, _v, mul),
                    child: const SizedBox.expand(),
                  ),
                _PhoneImage(file: imgFile),
              ])
            : flat
                ? const SizedBox.expand()
                : CustomPaint(
                    painter: _ShapePainter(p.dark, base, k.$2, _v, mul),
                    child: const SizedBox.expand(),
                  ),
      ),
    );
  }
}

/// Scaffold yerine kullanılır: aynı alanlar + sayfaya özel ambiyans arka plan
class AmbScaffold extends StatelessWidget {
  final String kind;
  final (int, bool)? wx;
  final PreferredSizeWidget? appBar;
  final Widget? body;
  final Color? backgroundColor;
  final Widget? floatingActionButton;
  final Widget? endDrawer;
  final Widget? bottomNavigationBar;
  const AmbScaffold({
    super.key,
    this.kind = 'misc',
    this.wx,
    this.appBar,
    this.body,
    this.backgroundColor,
    this.floatingActionButton,
    this.endDrawer,
    this.bottomNavigationBar,
  });

  @override
  Widget build(BuildContext context) {
    if (!ambienceOn()) {
      return Scaffold(
        appBar: appBar,
        body: body,
        backgroundColor: backgroundColor,
        floatingActionButton: floatingActionButton,
        endDrawer: endDrawer,
        bottomNavigationBar: bottomNavigationBar,
      );
    }
    return Stack(
      fit: StackFit.expand,
      children: [
        Positioned.fill(child: AmbientBg(kind: kind, wx: wx)),
        Scaffold(
          backgroundColor: Colors.transparent,
          appBar: appBar,
          body: body,
          floatingActionButton: floatingActionButton,
          endDrawer: endDrawer,
          bottomNavigationBar: bottomNavigationBar,
        ),
      ],
    );
  }
}

/// Her rengi sakin mavi-yeşil aralığına çeker (ton 165-215, düşük doygunluk)
Color _calm(Color c) {
  final h = HSLColor.fromColor(c);
  final hue = 165 + (h.hue % 360) / 360 * 50;
  return h
      .withHue(hue)
      .withSaturation(h.saturation.clamp(0.0, 0.30))
      .toColor();
}

/// Köşe tonu: ana tonun yakınında kalır (mavi-yeşil aralığında küçük kaydırma), pembe/mor çıkmaz
Color _shift(Color c, double deg, {double s = 0.7, double l = 0.62}) {
  final h = HSLColor.fromColor(c);
  final hue = (h.hue + deg * 0.22).clamp(160.0, 220.0);
  return h
      .withHue(hue)
      .withSaturation(s * 0.4)
      .withLightness(l)
      .toColor();
}

class _ShapePainter extends CustomPainter {
  final bool dark;
  final Color accent;
  final int variant; // sayfa şekli türü (0 = ana ekran)
  final int home; // ana ekran şekli (0..9); diğer sayfalarda 0 kendi şekli, 1 baloncuk, 2 S
  final double mul; // belirginlik çarpanı
  _ShapePainter(this.dark, Color accent, this.variant, this.home, [this.mul = 1.0])
      : accent = _calm(accent);

  // 1.25.83: tüm şekil ve çizgiler daha saydam (0.55 çarpanı)
  double _o(double v) => (v * mul * 0.55).clamp(0.0, 1.0);

  Paint _fill(double light, double dk, [Color? c]) =>
      Paint()..color = (c ?? Colors.white).withOpacity(_o(dark ? dk : light));

  Paint _stroke(double w, double light, double dk, [Color? c]) => Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = w
    ..strokeCap = StrokeCap.round
    ..color = (c ?? Colors.white).withOpacity(_o(dark ? dk : light));

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    // diğer sayfalar: 1 = baloncuklar, 2 = uzun S (0 = sayfanın kendi şekli)
    if (variant != 0 && home == 1) {
      _bubbles(canvas, w, h);
      return;
    }
    if (variant != 0 && home == 2) {
      _bigS(canvas, w, h);
      return;
    }
    switch (variant) {
      case 0:
        switch (home) {
          case 1:
            _dShape(canvas, w, h, true);
            break;
          case 2:
            _dShape(canvas, w, h, false);
            break;
          case 3:
            _bubbles(canvas, w, h);
            break;
          case 4:
            _bigS(canvas, w, h);
            break;
          case 5:
            _doubleS(canvas, w, h);
            break;
          case 6:
            _cluster(canvas, w, h);
            break;
          case 7:
            _halfCircles(canvas, w, h);
            break;
          case 8:
            _layers(canvas, w, h);
            break;
          case 9:
            _spiral(canvas, w, h);
            break;
          default:
            _waves(canvas, w, h);
        }
        break;
      case 1:
        _waves(canvas, w, h);
        break;
      case 2:
        _bands(canvas, w, h);
        break;
      case 3:
        _blobs(canvas, w, h);
        break;
      default:
        _stripes(canvas, w, h);
    }
  }

  // Üstten gelen ince dalga
  void _upWave(Canvas canvas, double w, double h) {
    final up = Path()
      ..moveTo(w, h * 0.14)
      ..cubicTo(w * 0.72, h * 0.30, w * 0.36, h * 0.08, 0, h * 0.26);
    final area = Path.from(up)
      ..lineTo(0, 0)
      ..lineTo(w, 0)
      ..close();
    canvas.drawPath(area, _fill(0.10, 0.09, accent));
    canvas.drawPath(up, _stroke(1.2, 0.5, 0.10));
  }

  // Alttan akan geniş dalga + üstten ince dalga (ilk ambiyans, "R")
  void _waves(Canvas canvas, double w, double h) {
    final line = Path()
      ..moveTo(0, h * 0.52)
      ..cubicTo(w * 0.28, h * 0.64, w * 0.58, h * 0.88, w, h * 0.80);
    final low = Path.from(line)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(low, _fill(0.30, 0.04));
    canvas.drawPath(line, _stroke(1.6, 0.65, 0.12));
    _upWave(canvas, w, h);
  }

  // "D": soldan taşan geniş kavis; yuvarlağın içinde köşelerden farklı tonlar
  void _dShape(Canvas canvas, double w, double h, bool waveBottom) {
    final arc = Path()
      ..moveTo(w * 0.22, 0)
      ..cubicTo(w * 1.12, h * 0.10, w * 1.12, h * 0.90, w * 0.22, h);
    final inside = Path.from(arc)
      ..lineTo(0, h)
      ..lineTo(0, 0)
      ..close();
    final outside = Path.from(arc)
      ..lineTo(w, h)
      ..lineTo(w, 0)
      ..close();
    final rect = Rect.fromLTWH(0, 0, w, h);
    final op = dark ? 0.34 : 0.30;
    final t1 = _shift(accent, 40);
    final t2 = _shift(accent, -45, l: 0.6);
    final t3 = _shift(accent, 85);
    Shader rg(Alignment c, double r, Color col, double o) => RadialGradient(
          center: c,
          radius: r,
          colors: [col.withOpacity(o), col.withOpacity(0)],
        ).createShader(rect);
    canvas.drawPath(
        inside, Paint()..shader = rg(const Alignment(-1, -1), 0.95, t1, op));
    canvas.drawPath(inside,
        Paint()..shader = rg(const Alignment(0.8, -0.1), 0.75, t2, op * 0.9));
    canvas.drawPath(
        inside, Paint()..shader = rg(const Alignment(-1, 1), 1.05, t3, op));
    canvas.drawPath(outside, _fill(0.30, 0.04));
    canvas.drawPath(arc, _stroke(1.8, 0.70, 0.14));
    // karşı köşedeki dalga
    final Path wv;
    final Path area;
    if (waveBottom) {
      wv = Path()
        ..moveTo(0, h * 0.80)
        ..cubicTo(w * 0.30, h * 0.70, w * 0.60, h * 0.96, w, h * 0.88);
      area = Path.from(wv)
        ..lineTo(w, h)
        ..lineTo(0, h)
        ..close();
    } else {
      wv = Path()
        ..moveTo(0, h * 0.12)
        ..cubicTo(w * 0.18, h * 0.02, w * 0.34, h * 0.12, w * 0.40, 0);
      area = Path.from(wv)
        ..lineTo(0, 0)
        ..close();
    }
    canvas.drawPath(area, _fill(0.14, 0.12, accent));
    canvas.drawPath(wv, _stroke(1.4, 0.6, 0.12));
  }

  // Yumuşak tonlu dört ana renk: vurgu ve komşu tonları
  List<Color> get _tones => [
        accent,
        _shift(accent, 40),
        _shift(accent, -45, l: 0.6),
        _shift(accent, 85),
      ];

  /// İçi yumuşak ton geçişli, kenarı ince beyaz çizgili daire
  void _bubble(Canvas canvas, Offset c, double r, Color tone, double o) {
    final rect = Rect.fromCircle(center: c, radius: r);
    canvas.drawCircle(
        c,
        r,
        Paint()
          ..shader = RadialGradient(
            center: const Alignment(-0.35, -0.45),
            radius: 1.0,
            colors: [tone.withOpacity(_o(o)), tone.withOpacity(_o(o * 0.35))],
          ).createShader(rect));
    canvas.drawCircle(c, r, _stroke(1.4, 0.65, 0.12));
  }

  // Büyük baloncuklar: kenarlardan taşan, farklı boyda ve tonda
  void _bubbles(Canvas canvas, double w, double h) {
    final t = _tones;
    _bubble(canvas, Offset(w * 0.88, h * 0.10), w * 0.36, t[0], 0.36);
    _bubble(canvas, Offset(w * 0.04, h * 0.42), w * 0.28, t[1], 0.34);
    _bubble(canvas, Offset(w * 0.86, h * 0.64), w * 0.42, t[3], 0.32);
    _bubble(canvas, Offset(w * 0.14, h * 0.92), w * 0.30, t[2], 0.34);
    _bubble(canvas, Offset(w * 0.50, h * 0.30), w * 0.09, t[2], 0.30);
    _bubble(canvas, Offset(w * 0.34, h * 0.64), w * 0.06, t[1], 0.30);
    canvas.drawCircle(Offset(w * 0.86, h * 0.64), w * 0.22, _fill(0.22, 0.04));
  }

  // Ekranı iki kez kıvrılarak geçen uzun, geniş S şeridi
  Path _sPath(double w, double h, [double dx = 0]) => Path()
    ..moveTo(w * (0.95 + dx), -h * 0.04)
    ..cubicTo(w * (1.15 + dx), h * 0.22, w * (0.02 + dx), h * 0.16, w * (0.14 + dx), h * 0.42)
    ..cubicTo(w * (0.26 + dx), h * 0.68, w * (1.15 + dx), h * 0.58, w * (0.88 + dx), h * 1.04);

  void _bigS(Canvas canvas, double w, double h) {
    final t = _tones;
    final s = _sPath(w, h);
    final rect = Rect.fromLTWH(0, 0, w, h);
    canvas.drawPath(
        s,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = w * 0.22
          ..strokeCap = StrokeCap.round
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [t[0].withOpacity(_o(0.34)), t[1].withOpacity(_o(0.30)), t[3].withOpacity(_o(0.34))],
          ).createShader(rect));
    canvas.drawPath(s.shift(Offset(-w * 0.11, 0)), _stroke(1.5, 0.7, 0.13));
    canvas.drawPath(s.shift(Offset(w * 0.11, 0)), _stroke(1.5, 0.7, 0.13));
    canvas.drawPath(s, _stroke(1.2, 0.45, 0.10, t[2]));
  }

  // Çift S: iki ince S şeridi yan yana
  void _doubleS(Canvas canvas, double w, double h) {
    final t = _tones;
    final rect = Rect.fromLTWH(0, 0, w, h);
    for (var k = 0; k < 2; k++) {
      final s = _sPath(w, h, k == 0 ? -0.30 : 0.02);
      canvas.drawPath(
          s,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = w * 0.10
            ..strokeCap = StrokeCap.round
            ..shader = LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: k == 0
                  ? [t[1].withOpacity(_o(0.34)), t[2].withOpacity(_o(0.28))]
                  : [t[0].withOpacity(_o(0.34)), t[3].withOpacity(_o(0.30))],
            ).createShader(rect));
      canvas.drawPath(s, _stroke(1.3, 0.7, 0.13));
    }
  }

  // Baloncuk kümesi: iki köşede toplanan büyük ve küçük baloncuklar
  void _cluster(Canvas canvas, double w, double h) {
    final t = _tones;
    _bubble(canvas, Offset(w * 0.92, h * 0.90), w * 0.46, t[0], 0.34);
    _bubble(canvas, Offset(w * 0.58, h * 0.98), w * 0.20, t[1], 0.34);
    _bubble(canvas, Offset(w * 1.0, h * 0.58), w * 0.17, t[3], 0.34);
    _bubble(canvas, Offset(w * 0.68, h * 0.78), w * 0.08, t[2], 0.32);
    _bubble(canvas, Offset(w * 0.10, h * 0.08), w * 0.34, t[2], 0.34);
    _bubble(canvas, Offset(w * 0.36, h * 0.00), w * 0.14, t[3], 0.32);
    _bubble(canvas, Offset(w * 0.00, h * 0.30), w * 0.14, t[1], 0.32);
    _bubble(canvas, Offset(w * 0.30, h * 0.16), w * 0.05, t[0], 0.30);
  }

  // Yarım daireler: iki kenardan taşan iç içe halkalar
  void _halfCircles(Canvas canvas, double w, double h) {
    final t = _tones;
    void ring(Offset c, double r, Color tone, double o) {
      canvas.drawCircle(
          c,
          r,
          Paint()
            ..shader = RadialGradient(
              colors: [tone.withOpacity(_o(o * 0.4)), tone.withOpacity(_o(o))],
              stops: const [0.4, 1.0],
            ).createShader(Rect.fromCircle(center: c, radius: r)));
      canvas.drawCircle(c, r, _stroke(1.6, 0.7, 0.13));
      canvas.drawCircle(c, r * 0.72, _stroke(1.2, 0.5, 0.10));
      canvas.drawCircle(c, r * 0.46, _stroke(1.0, 0.4, 0.08));
    }

    ring(Offset(-w * 0.08, h * 0.26), w * 0.60, t[1], 0.36);
    ring(Offset(w * 1.08, h * 0.76), w * 0.68, t[0], 0.34);
  }

  // Dalga katmanları: alttan yukarı üç yumuşak renkli dalga
  void _layers(Canvas canvas, double w, double h) {
    final t = _tones;
    final bases = [0.50, 0.68, 0.84];
    final cols = [t[1], t[0], t[3]];
    for (var i = 0; i < 3; i++) {
      final y = h * bases[i];
      final line = Path()
        ..moveTo(0, y)
        ..cubicTo(w * 0.28, y - h * 0.10, w * 0.62, y + h * 0.10, w, y - h * 0.04);
      final area = Path.from(line)
        ..lineTo(w, h)
        ..lineTo(0, h)
        ..close();
      canvas.drawPath(area, Paint()..color = cols[i].withOpacity(_o(dark ? 0.16 : 0.26)));
      canvas.drawPath(line, _stroke(1.5, 0.7, 0.13));
    }
  }

  // Spiral kıvrım: sağ üst köşeden açılan iç içe kavisli çizgiler
  void _spiral(Canvas canvas, double w, double h) {
    final t = _tones;
    final c = Offset(w * 1.02, -h * 0.02);
    for (var i = 5; i >= 1; i--) {
      final r = w * 0.24 * i;
      final tone = t[i % 4];
      canvas.drawCircle(c, r, Paint()..color = tone.withOpacity(_o(dark ? 0.07 : 0.12)));
      canvas.drawCircle(c, r, _stroke(i.isOdd ? 1.8 : 1.1, i.isOdd ? 0.7 : 0.45, 0.12));
    }
    // karşı köşede ince bir kavis
    final arc = Path()
      ..moveTo(0, h * 0.74)
      ..cubicTo(w * 0.25, h * 0.66, w * 0.40, h * 0.92, w * 0.15, h);
    canvas.drawPath(arc, _stroke(1.5, 0.6, 0.12, t[2]));
  }

  // Çapraz geniş bantlar
  void _bands(Canvas canvas, double w, double h) {
    for (var i = 0; i < 3; i++) {
      final y = h * (0.18 + i * 0.30);
      final p = Path()
        ..moveTo(0, y)
        ..cubicTo(w * 0.3, y - h * 0.10, w * 0.7, y + h * 0.12, w, y - h * 0.04)
        ..lineTo(w, y + h * 0.10)
        ..cubicTo(w * 0.7, y + h * 0.22, w * 0.3, y, 0, y + h * 0.14)
        ..close();
      canvas.drawPath(p, i.isEven ? _fill(0.28, 0.04) : _fill(0.10, 0.09, accent));
    }
  }

  // Yumuşak daireler
  void _blobs(Canvas canvas, double w, double h) {
    void c(double x, double y, double r, Paint p) =>
        canvas.drawCircle(Offset(x * w, y * h), r * w, p);
    c(0.85, 0.12, 0.38, _fill(0.10, 0.09, accent));
    c(0.10, 0.45, 0.30, _fill(0.24, 0.04));
    c(0.75, 0.80, 0.42, _fill(0.12, 0.09, accent));
    c(0.20, 0.95, 0.28, _fill(0.26, 0.04));
    canvas.drawCircle(Offset(0.85 * w, 0.12 * h), 0.38 * w, _stroke(1.2, 0.5, 0.10));
    canvas.drawCircle(Offset(0.75 * w, 0.80 * h), 0.42 * w, _stroke(1.2, 0.5, 0.10));
  }

  // Sakin yatay dalgalı çizgiler
  void _stripes(Canvas canvas, double w, double h) {
    for (var i = 0; i < 5; i++) {
      final y = h * (0.12 + i * 0.19);
      final p = Path()
        ..moveTo(0, y)
        ..cubicTo(w * 0.25, y - h * 0.04, w * 0.5, y + h * 0.05, w * 0.75, y - h * 0.02)
        ..cubicTo(w * 0.88, y - h * 0.05, w * 0.95, y, w, y + h * 0.01);
      canvas.drawPath(p, _stroke(i.isEven ? 22 : 10, i.isEven ? 0.20 : 0.45, i.isEven ? 0.03 : 0.09, i.isEven ? null : accent));
    }
  }

  @override
  bool shouldRepaint(_ShapePainter o) =>
      o.dark != dark ||
      o.accent != accent ||
      o.variant != variant ||
      o.home != home ||
      o.mul != mul;
}

// ---------------------------------------------------------------
// HAVA DURUMU ARKA PLANI
//  Güncel hava koduna göre yavaş hareketli arka plan. Hareket 40 sn'lik tek döngüdür.
// ---------------------------------------------------------------

/// WMO hava kodu -> arka plan türü
String _wxKind(int code) {
  if (code == 0 || code == 1) return 'sun';
  if (code == 2) return 'part';
  if (code == 3) return 'cloud';
  if (code == 45 || code == 48) return 'fog';
  if ((code >= 51 && code <= 67) || (code >= 80 && code <= 82)) return 'rain';
  if ((code >= 71 && code <= 77) || code == 85 || code == 86) return 'snow';
  if (code >= 95) return 'storm';
  return 'cloud';
}

/// Sözde rastgele (sabit) sayı: 0..1
double _h(num x) {
  final s = math.sin(x.toDouble() * 12.9898) * 43758.5453;
  return s - s.floorToDouble();
}

class _WxBg extends StatefulWidget {
  final int code;
  final bool night;
  const _WxBg({required this.code, required this.night});

  @override
  State<_WxBg> createState() => _WxBgState();
}

class _WxBgState extends State<_WxBg> with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: const Duration(seconds: 40))
        ..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = palOf(context);
    final kind = _wxKind(widget.code);
    final night = widget.night;
    // (renk, opaklık) üçlüsü: sol üst, orta, sağ alt
    List<(Color, double)> t;
    if (night && (kind == 'sun' || kind == 'part' || kind == 'cloud' || kind == 'fog')) {
      t = const [
        (Color(0xFF1B2A5C), 0.50),
        (Color(0xFF0E1633), 0.22),
        (Color(0xFF243A7A), 0.42)
      ];
    } else {
      switch (kind) {
        case 'sun':
          t = const [
            (Color(0xFFF6B042), 0.36),
            (Color(0xFFFFE08A), 0.14),
            (Color(0xFFF59E42), 0.28)
          ];
          break;
        case 'part':
          t = const [
            (Color(0xFF4F8EF7), 0.32),
            (Color(0xFF9CC4F5), 0.12),
            (Color(0xFF6FA8E8), 0.24)
          ];
          break;
        case 'rain':
          t = const [
            (Color(0xFF566B88), 0.54),
            (Color(0xFF8396B2), 0.30),
            (Color(0xFF475A76), 0.50)
          ];
          break;
        case 'storm':
          t = const [
            (Color(0xFF3B3F63), 0.60),
            (Color(0xFF6A6A9A), 0.28),
            (Color(0xFF2E3150), 0.54)
          ];
          break;
        case 'snow':
          t = const [
            (Color(0xFFA9CBE8), 0.42),
            (Color(0xFFE6F1FA), 0.18),
            (Color(0xFF93B8DA), 0.32)
          ];
          break;
        case 'fog':
          t = const [
            (Color(0xFFA8B0B8), 0.38),
            (Color(0xFFD5DAE0), 0.18),
            (Color(0xFF9AA2AB), 0.32)
          ];
          break;
        default:
          t = const [
            (Color(0xFF8895A5), 0.36),
            (Color(0xFFB4BDC8), 0.14),
            (Color(0xFF7C8795), 0.28)
          ];
      }
    }
    final extra = p.dark ? 0.06 : 0.0; // koyu temada biraz daha belirgin
    final cols = [
      for (final e in t)
        Color.alphaBlend(e.$1.withOpacity((e.$2 + extra).clamp(0.0, 1.0)), p.bg)
    ];
    return IgnorePointer(
      child: RepaintBoundary(
        child: AnimatedBuilder(
          animation: _c,
          builder: (context, _) => CustomPaint(
            painter: _WxPainter(kind, night, p.dark, _c.value, cols),
            child: const SizedBox.expand(),
          ),
        ),
      ),
    );
  }
}

class _WxPainter extends CustomPainter {
  final String kind;
  final bool night, dark;
  final double t; // 0..1, 40 sn'lik döngü
  final List<Color> cols;
  _WxPainter(this.kind, this.night, this.dark, this.t, this.cols);

  void _halo(Canvas c, Offset o, double r, Color col, double op) {
    c.drawCircle(
        o,
        r,
        Paint()
          ..shader = RadialGradient(
                  colors: [col.withOpacity(op), col.withOpacity(0)])
              .createShader(Rect.fromCircle(center: o, radius: r)));
  }

  /// Tek parça (üst üste binmeyen) bulut şekli
  void _cloud(Canvas c, double cx, double cy, double s, double op) {
    // Kabarık bulut: ortası yüksek, yanları alçalan 7 daire + yassı taban
    final path = Path();
    const n = 7;
    for (var i = 0; i < n; i++) {
      final u = i / (n - 1);
      final r = s * (0.20 + 0.34 * math.pow(math.sin(math.pi * u), 0.9)) *
          (0.9 + 0.2 * _h(i + s));
      final x = cx + (u - 0.5) * s * 1.7;
      path.addOval(Rect.fromCircle(center: Offset(x, cy + s * 0.35 - r), radius: r));
    }
    path.addRRect(RRect.fromRectAndRadius(
        Rect.fromLTWH(cx - s * 0.88, cy + s * 0.18, s * 1.76, s * 0.2),
        Radius.circular(s * 0.1)));
    c.drawPath(path, Paint()..color = Colors.white.withOpacity(op));
  }

  void _clouds(Canvas c, Size z, int n, double op, double speedK) {
    for (var i = 0; i < n; i++) {
      final s = z.width * (0.16 + _h(i * 3 + 1) * 0.12);
      final span = z.width + s * 3;
      final x = ((t * speedK + _h(i * 7 + 2)) % 1.0) * span - s * 1.5;
      final y = z.height * (0.08 + _h(i * 5 + 3) * 0.55);
      _cloud(c, x, y, s, op);
    }
  }

  void _rain(Canvas c, Size z, int n, {double speed = 1}) {
    final col = dark ? Colors.white : const Color(0xFF2B4466);
    final pt = Paint()
      ..strokeWidth = 1.9
      ..strokeCap = StrokeCap.round
      ..color = col.withOpacity(dark ? 0.50 : 0.62);
    for (var i = 0; i < n; i++) {
      final x = _h(i * 2 + 1) * z.width * 1.2 - z.width * 0.1;
      final sp = (12 + (i % 5) * 2) * speed;
      final y = ((t * sp + _h(i * 3 + 2)) % 1.0) * (z.height + 60) - 30;
      c.drawLine(Offset(x, y), Offset(x - 6, y + 22), pt);
    }
  }

  void _snow(Canvas c, Size z, int n) {
    final col = dark ? Colors.white : const Color(0xFF8DB6DD);
    for (var i = 0; i < n; i++) {
      final sp = 4 + (i % 4);
      final x = _h(i * 2 + 1) * z.width +
          math.sin(t * 2 * math.pi * 2 + _h(i + 5) * 6) * 14;
      final y = ((t * sp + _h(i * 3 + 2)) % 1.0) * (z.height + 20) - 10;
      final r = 1.5 + _h(i * 4 + 3) * 2.5;
      c.drawCircle(Offset(x, y), r, Paint()..color = col.withOpacity(dark ? 0.55 : 0.70));
    }
  }

  /// Yıldızlar: farklı boy ve parlaklıkta, göz kırpar; birkaçı 4 uçlu ışıltılı. Ara sıra kayan yıldız.
  void _stars(Canvas c, Size z) {
    for (var i = 0; i < 90; i++) {
      final x = _h(i * 2 + 1) * z.width;
      final y = _h(i * 5 + 2) * z.height * 0.75;
      final big = i < 16;
      final tw = 0.5 + 0.5 * math.sin(t * 2 * math.pi * (3 + (i % 3)) + _h(i + 9) * 6.28);
      final r = big ? 1.3 + _h(i + 3) * 1.1 : 0.6 + _h(i + 3) * 0.8;
      final warm = _h(i + 17) > 0.7;
      final col = warm ? const Color(0xFFFFF1CF) : (_h(i + 23) > 0.5 ? Colors.white : const Color(0xFFD6E6FF));
      final op = (big ? 0.55 : 0.25) + (big ? 0.45 : 0.55) * tw;
      if (big) {
        c.drawCircle(Offset(x, y), r * 3.2,
            Paint()
              ..color = col.withOpacity(0.18 * op)
              ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3));
      }
      c.drawCircle(Offset(x, y), r, Paint()..color = col.withOpacity(op));
      if (i < 6) {
        final l = r * 7 * (0.6 + 0.4 * tw);
        final pt = Paint()
          ..strokeWidth = 0.9
          ..strokeCap = StrokeCap.round
          ..color = col.withOpacity(0.55 * op);
        c.drawLine(Offset(x - l, y), Offset(x + l, y), pt);
        c.drawLine(Offset(x, y - l), Offset(x, y + l), pt);
      }
    }
    // kayan yıldız: 40 sn'lik döngüde 2 kez, kısa
    for (final s0 in const [0.31, 0.74]) {
      final d = t - s0;
      if (d < 0 || d > 0.022) continue;
      final u = d / 0.022;
      final sx = z.width * (0.15 + 0.5 * s0);
      final sy = z.height * 0.06;
      final head = Offset(sx + u * z.width * 0.34, sy + u * z.height * 0.16);
      final tail = Offset(head.dx - z.width * 0.12, head.dy - z.height * 0.055);
      c.drawLine(
          tail,
          head,
          Paint()
            ..strokeWidth = 1.6
            ..strokeCap = StrokeCap.round
            ..shader = LinearGradient(colors: [
              Colors.white.withOpacity(0),
              Colors.white.withOpacity(0.9 * (1 - u))
            ]).createShader(Rect.fromPoints(tail, head)));
    }
  }

  /// Güneş: yumuşak hale, yavaş dönen ışınlar ve parlak çekirdek
  void _sun(Canvas c, Size z) {
    final w = z.width;
    final o = Offset(w * 0.82, z.height * 0.09);
    final pulse = 1 + 0.03 * math.sin(t * 2 * math.pi * 2);
    _halo(c, o, w * 0.70 * pulse, const Color(0xFFFFE9A8), dark ? 0.26 : 0.55);
    _halo(c, o, w * 0.34 * pulse, const Color(0xFFFFF4C8), dark ? 0.30 : 0.70);
    // ışınlar
    c.save();
    c.translate(o.dx, o.dy);
    c.rotate(t * 2 * math.pi * 0.5);
    const n = 18;
    for (var i = 0; i < n; i++) {
      final a = i * 2 * math.pi / n;
      final len = w * (0.34 + 0.16 * _h(i + 4)) * (1 + 0.05 * math.sin(t * 2 * math.pi * 3 + i));
      final wd = w * 0.012 * (1 + _h(i + 8));
      final p = Path()
        ..moveTo(math.cos(a - 0.03) * w * 0.07, math.sin(a - 0.03) * w * 0.07)
        ..lineTo(math.cos(a) * len + math.cos(a + math.pi / 2) * 0, math.sin(a) * len)
        ..lineTo(math.cos(a + 0.03) * w * 0.07, math.sin(a + 0.03) * w * 0.07)
        ..close();
      c.drawPath(
          p,
          Paint()
            ..shader = RadialGradient(colors: [
              const Color(0xFFFFF3C0).withOpacity(dark ? 0.35 : 0.65),
              const Color(0xFFFFE08A).withOpacity(0)
            ]).createShader(Rect.fromCircle(center: Offset.zero, radius: len))
            ..maskFilter = MaskFilter.blur(BlurStyle.normal, wd));
    }
    c.restore();
    // çekirdek
    c.drawCircle(
        o,
        w * 0.075,
        Paint()
          ..shader = const RadialGradient(colors: [
            Color(0xFFFFFFF4),
            Color(0xFFFFEE9C),
            Color(0xFFFFC84A)
          ], stops: [0.0, 0.6, 1.0])
              .createShader(Rect.fromCircle(center: o, radius: w * 0.075)));
  }

  /// Ay: küre gölgelemeli, lekeli ve kraterli, soluk mavi halesi var
  void _moon(Canvas c, Size z) {
    final w = z.width;
    final o = Offset(w * 0.80, z.height * 0.10);
    final r = w * 0.085;
    _halo(c, o, r * 5.2, const Color(0xFFBFD4FF), 0.26);
    _halo(c, o, r * 2.6, const Color(0xFFE6EEFF), 0.34);
    final rect = Rect.fromCircle(center: o, radius: r);
    c.drawCircle(
        o,
        r,
        Paint()
          ..shader = const RadialGradient(
                  center: Alignment(-0.35, -0.4),
                  radius: 1.15,
                  colors: [Color(0xFFFFFBEA), Color(0xFFF1EAD0), Color(0xFFCFC8AA)],
                  stops: [0.0, 0.55, 1.0])
              .createShader(rect));
    c.save();
    c.clipPath(Path()..addOval(rect));
    // maria: koyu yumuşak lekeler
    for (var i = 0; i < 6; i++) {
      final mx = o.dx + (_h(i * 3 + 1) - 0.5) * r * 1.3;
      final my = o.dy + (_h(i * 3 + 2) - 0.5) * r * 1.3;
      c.drawOval(
          Rect.fromCenter(
              center: Offset(mx, my),
              width: r * (0.4 + _h(i + 6) * 0.5),
              height: r * (0.3 + _h(i + 7) * 0.4)),
          Paint()
            ..color = const Color(0xFF9C9578).withOpacity(0.30)
            ..maskFilter = MaskFilter.blur(BlurStyle.normal, r * 0.12));
    }
    // kraterler
    for (var i = 0; i < 16; i++) {
      final a = _h(i * 5 + 1) * 6.283, d = math.sqrt(_h(i * 5 + 2)) * r * 0.85;
      final cx = o.dx + math.cos(a) * d, cy = o.dy + math.sin(a) * d;
      final cr = r * (0.04 + _h(i + 30) * 0.08);
      c.drawCircle(Offset(cx, cy), cr, Paint()..color = const Color(0xFF8C866C).withOpacity(0.16));
      c.drawCircle(
          Offset(cx + cr * 0.25, cy + cr * 0.25),
          cr * 0.8,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = cr * 0.25
            ..color = Colors.white.withOpacity(0.25));
    }
    // sağ alt kenar hafif gölge (küre hissi)
    c.drawCircle(
        o + Offset(r * 0.25, r * 0.25),
        r * 1.05,
        Paint()
          ..shader = RadialGradient(colors: [
            Colors.transparent,
            const Color(0xFF3A3A55).withOpacity(0.28)
          ], stops: const [0.7, 1.0])
              .createShader(Rect.fromCircle(center: o + Offset(r * 0.25, r * 0.25), radius: r * 1.05)));
    // 1.25.112: ay evresi: aydınlık olmayan kısım koyu gölge (terminatör eğrisi). Yeni ay → tamamen koyu, dolunay → gölge yok.
    final phi = 2 * math.pi * moonAgeDays() / _kSynodic;
    final k = math.cos(phi);
    final sg = phi < math.pi ? 1.0 : -1.0; // büyüyen ay: sağ taraf aydınlık (kuzey yarım küre)
    final sh = Path();
    const n = 36;
    for (var i = 0; i <= n; i++) {
      final th = math.pi * i / n;
      final hw = r * math.sin(th);
      final pt = Offset(o.dx - sg * hw, o.dy - r * math.cos(th));
      i == 0 ? sh.moveTo(pt.dx, pt.dy) : sh.lineTo(pt.dx, pt.dy);
    }
    for (var i = n; i >= 0; i--) {
      final th = math.pi * i / n;
      final hw = r * math.sin(th);
      sh.lineTo(o.dx + sg * k * hw, o.dy - r * math.cos(th));
    }
    sh.close();
    c.drawPath(sh, Paint()..color = const Color(0xFF0B1030).withOpacity(0.84));
    c.restore();
  }

  void _fog(Canvas c, Size z) {
    final op = dark ? 0.08 : 0.24;
    for (var i = 0; i < 4; i++) {
      final cx = z.width * 0.5 + math.sin(t * 2 * math.pi + i * 1.7) * z.width * 0.15;
      final cy = z.height * (0.18 + i * 0.22);
      c.drawOval(
          Rect.fromCenter(
              center: Offset(cx, cy), width: z.width * 1.5, height: z.height * 0.16),
          Paint()
            ..color = Colors.white.withOpacity(op)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 30));
    }
  }

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final rect = Offset.zero & size;
    canvas.drawRect(
        rect,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: cols,
            stops: const [0.0, 0.5, 1.0],
          ).createShader(rect));
    final cloudOp = dark ? 0.07 : 0.34;
    switch (kind) {
      case 'sun':
        if (night) {
          _stars(canvas, size);
          _moon(canvas, size);
        } else {
          _sun(canvas, size);
        }
        break;
      case 'part':
        if (night) {
          _stars(canvas, size);
          _moon(canvas, size);
        } else {
          _sun(canvas, size);
        }
        _clouds(canvas, size, 3, cloudOp, 1);
        break;
      case 'cloud':
        _clouds(canvas, size, 6, cloudOp, 1);
        break;
      case 'fog':
        _fog(canvas, size);
        break;
      case 'rain':
        _clouds(canvas, size, 4, dark ? 0.10 : 0.30, 1);
        _rain(canvas, size, 90);
        break;
      case 'storm':
        _clouds(canvas, size, 5, dark ? 0.10 : 0.30, 1);
        _rain(canvas, size, 130, speed: 1.3);
        // 40 sn'de 3 kısa şimşek parlaması
        var f = 0.0;
        for (final c0 in const [0.12, 0.47, 0.78]) {
          final d = (t - c0).abs();
          if (d < 0.012) f = math.max(f, 1 - d / 0.012);
        }
        if (f > 0) {
          canvas.drawRect(rect,
              Paint()..color = Colors.white.withOpacity((dark ? 0.12 : 0.18) * f));
        }
        break;
      case 'snow':
        _snow(canvas, size, 40);
        break;
    }
  }

  @override
  bool shouldRepaint(_WxPainter o) => true;
}


// ---------------------------------------------------------------
// TELEFONDAN RESİM KATMANI
//  Seçilen resim ekranı kaplar; saydamlık ve bulanıklık Ayarlar'dan ayarlanır.
// ---------------------------------------------------------------
class _PhoneImage extends StatelessWidget {
  final File file;
  const _PhoneImage({required this.file});

  @override
  Widget build(BuildContext context) {
    final op = (1 - store.pInt('ambtr', 0) / 100).clamp(0.0, 1.0);
    final blur = store.pInt('ambblur', 0).toDouble();
    // BoxFit.contain: resmin tamamı, oranı bozulmadan ve kırpılmadan görünür
    Widget im = SizedBox.expand(
      child: DecoratedBox(
        decoration: BoxDecoration(
          image: DecorationImage(
            image: ResizeImage(FileImage(file), width: 1080, allowUpscaling: true),
            fit: BoxFit.contain,
            alignment: Alignment.center,
            onError: (_, __) {},
          ),
        ),
      ),
    );
    if (blur > 0) {
      im = ImageFiltered(
        imageFilter: ImageFilter.blur(sigmaX: blur, sigmaY: blur, tileMode: TileMode.decal),
        child: im,
      );
    }
    return ClipRect(child: SizedBox.expand(child: Opacity(opacity: op, child: im)));
  }
}

// ---------------------------------------------------------------
// AYARLAR > ANA EKRAN > ARKA PLAN SEÇİCİ
//  Standart: 10 şekil (ya da rastgele) + belirginlik.
//  Telefondan: istediğin kadar resim, değişim süresi (elle yazılır), sıralı / rastgele,
//  saydamlık ve bulanıklık şerit çubukları, "tüm sayfalarda" anahtarı.
// ---------------------------------------------------------------
class AmbientPicker extends StatefulWidget {
  const AmbientPicker({super.key});
  @override
  State<AmbientPicker> createState() => _AmbientPickerState();
}

class _AmbientPickerState extends State<AmbientPicker> {
  final _ctl = TextEditingController();
  static const _units = [60, 3600, 86400]; // dk, sa, gün
  static const _unitNames = ['dk', 'sa', 'gün'];

  @override
  void initState() {
    super.initState();
    _ambLoadDir().then((_) {
      if (mounted) setState(() {});
    });
    final each = store.pInt('ambeach', 0);
    final u = store.pInt('ambunit', 1);
    _ctl.text = each <= 0 ? '' : (each / _units[u]).toStringAsFixed(each % _units[u] == 0 ? 0 : 1);
  }

  @override
  void dispose() {
    _ctl.dispose();
    super.dispose();
  }

  void _saveEach() {
    final v = double.tryParse(_ctl.text.trim().replaceAll(',', '.')) ?? 0;
    final u = store.pInt('ambunit', 1);
    store.setProf('ambeach', v <= 0 ? 0 : (v * _units[u]).round());
  }

  Future<void> _add() async {
    try {
      final r = await FilePicker.platform
          .pickFiles(type: FileType.image, allowMultiple: true, withData: true);
      if (r == null) return;
      final l = ambImages();
      for (final f in r.files) {
        final b = f.bytes;
        if (b == null) continue;
        final n = await store.ambSaveImage(b, f.extension ?? 'jpg');
        if (n != null) l.add(n);
      }
      store.setProf('ambimgs', l.join('|'));
      await _ambLoadDir();
      if (mounted) setState(() {});
    } catch (_) {}
  }

  Future<void> _remove(String name) async {
    final l = ambImages()..remove(name);
    store.setProf('ambimgs', l.join('|'));
    await store.ambDeleteImage(name);
    if (mounted) setState(() {});
  }

  // const olarak eklendiği için ana sayfa yeniden çizilince kendiliğinden yenilenmez:
  // seçimler anında görünsün diye depoyu kendisi dinler
  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(listenable: store, builder: (context, _) => _content(context));
  }

  Widget _content(BuildContext context) {
    final p = palOf(context);
    final phone = ambPhone();
    final cur = ambShape();
    final imgs = ambImages();
    Widget tile(int idx, String label) {
      final sel = cur == idx;
      return GestureDetector(
        onTap: () => store.setProf('ambshape', idx),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Container(
            width: 60,
            height: 82,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: sel ? p.accent : p.soft.withOpacity(0.35), width: sel ? 2.4 : 1),
              color: Color.alphaBlend(p.accent.withOpacity(0.18), p.bg),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: idx < 0
                  ? Center(child: Icon(Icons.shuffle_rounded, color: p.accent))
                  : CustomPaint(
                      painter: _ShapePainter(p.dark, p.accent, 0, idx, 1.3),
                      child: const SizedBox.expand()),
            ),
          ),
          const SizedBox(height: 3),
          Text(label, style: TextStyle(fontSize: 11, color: p.soft)),
        ]),
      );
    }

    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Padding(
        padding: const EdgeInsets.only(top: 8, bottom: 6),
        child: Text(tx('Arka plan'), style: TextStyle(color: p.soft)),
      ),
      Wrap(spacing: 8, children: [
        ChoiceChip(
          label: Text(tx('Standart')),
          selected: !phone,
          onSelected: (_) => store.setProf('ambmode', 0),
        ),
        ChoiceChip(
          label: Text(tx('Telefondan')),
          selected: phone,
          onSelected: (_) => store.setProf('ambmode', 1),
        ),
      ]),
      const SizedBox(height: 10),
      if (!phone) ...[
        Wrap(spacing: 8, runSpacing: 8, children: [
          tile(-1, tx('Rastgele')),
          for (var i = 0; i < kAmbShapes; i++) tile(i, '${i + 1}'),
        ]),
        const SizedBox(height: 10),
        Text(tx('Belirginlik'), style: TextStyle(color: p.soft)),
        const SizedBox(height: 6),
        Wrap(spacing: 8, children: [
          for (final e in [
            [0, tx('Hafif')],
            [1, tx('Normal')],
            [2, tx('Belirgin')],
          ])
            ChoiceChip(
              label: Text(e[1] as String),
              selected: ambInt() == e[0],
              onSelected: (_) => store.setProf('ambint', e[0]),
            ),
        ]),
        Padding(
          padding: const EdgeInsets.only(top: 6, bottom: 4),
          child: Text(
              tx('Rastgele: her açılışta farklı şekil. Bir şekle dokunursan ana ekranda hep o görünür.'),
              style: TextStyle(color: p.soft, fontSize: 12.5, height: 1.35)),
        ),
      ] else ...[
        Wrap(spacing: 8, runSpacing: 8, children: [
          for (final n in imgs)
            Stack(clipBehavior: Clip.none, children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: SizedBox(
                  width: 64,
                  height: 64,
                  child: _ambDir == null
                      ? const SizedBox.shrink()
                      : Image.file(File('$_ambDir/$n'),
                          fit: BoxFit.cover,
                          cacheWidth: 200,
                          errorBuilder: (_, __, ___) => Icon(Icons.broken_image_outlined, color: p.soft)),
                ),
              ),
              Positioned(
                top: -6,
                right: -6,
                child: GestureDetector(
                  onTap: () => _remove(n),
                  child: Container(
                    width: 22,
                    height: 22,
                    decoration: BoxDecoration(color: p.ink, shape: BoxShape.circle),
                    child: Icon(Icons.close_rounded, size: 15, color: p.bg),
                  ),
                ),
              ),
            ]),
          GestureDetector(
            onTap: _add,
            child: Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: p.soft.withOpacity(0.6), width: 1.4),
              ),
              child: Icon(Icons.add_photo_alternate_outlined, color: p.soft),
            ),
          ),
        ]),
        if (imgs.isEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(tx('Resim ekle: telefondan istediğin kadar resim seçebilirsin. Resim yokken standart şekiller görünür.'),
                style: TextStyle(color: p.soft, fontSize: 12.5, height: 1.35)),
          ),
        if (imgs.length > 1) ...[
          const SizedBox(height: 12),
          Text(tx('Resmi değiştir'), style: TextStyle(color: p.soft)),
          const SizedBox(height: 6),
          Row(children: [
            SizedBox(
              width: 80,
              height: 48,
              child: TextField(
                maxLines: 1,
                controller: _ctl,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: InputDecoration(
                  hintText: '0',
                  isDense: true,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                ),
                onChanged: (_) => _saveEach(),
              ),
            ),
            const SizedBox(width: 10),
            Wrap(spacing: 6, children: [
              for (var i = 0; i < 3; i++)
                ChoiceChip(
                  label: Text(tx(_unitNames[i])),
                  selected: store.pInt('ambunit', 1) == i,
                  onSelected: (_) {
                    store.setProf('ambunit', i);
                    _saveEach();
                  },
                ),
            ]),
          ]),
          Padding(
            padding: const EdgeInsets.only(top: 4, bottom: 4),
            child: Text(tx('Boş ya da 0: uygulama her açıldığında sonraki resme geçer.'),
                style: TextStyle(color: p.soft, fontSize: 12.5, height: 1.35)),
          ),
          Wrap(spacing: 8, children: [
            ChoiceChip(
              label: Text(tx('Sırayla')),
              selected: !store.pBool('ambrand', false),
              onSelected: (_) => store.setProf('ambrand', false),
            ),
            ChoiceChip(
              label: Text(tx('Rastgele')),
              selected: store.pBool('ambrand', false),
              onSelected: (_) => store.setProf('ambrand', true),
            ),
          ]),
        ],
        const SizedBox(height: 10),
        Text(tx('Resmin kapatmadığı yerler'), style: TextStyle(color: p.soft)),
        const SizedBox(height: 6),
        Wrap(spacing: 8, children: [
          ChoiceChip(
            label: Text(tx('Standart arka plan')),
            selected: store.pInt('ambgap', 0) == 0,
            onSelected: (_) => store.setProf('ambgap', 0),
          ),
          ChoiceChip(
            label: Text(tx('Sabit gri')),
            selected: store.pInt('ambgap', 0) == 1,
            onSelected: (_) => store.setProf('ambgap', 1),
          ),
        ]),
        Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Text(tx('Resim kırpılmaz ve bozulmaz; tamamı görünür. Ekranda boş kalan yerler seçtiğin dolguyla kapanır.'),
              style: TextStyle(color: p.soft, fontSize: 12.5, height: 1.35)),
        ),
        const SizedBox(height: 10),
        Text('${tx('Saydamlık')}: %${store.pInt('ambtr', 0)}', style: TextStyle(color: p.soft)),
        Slider(
          value: store.pInt('ambtr', 0).toDouble().clamp(0, 100),
          min: 0,
          max: 100,
          divisions: 100,
          onChanged: (v) => store.setProf('ambtr', v.round()),
        ),
        Text('${tx('Bulanıklık')}: ${store.pInt('ambblur', 0)}', style: TextStyle(color: p.soft)),
        Slider(
          value: store.pInt('ambblur', 0).toDouble().clamp(0, 20),
          min: 0,
          max: 20,
          divisions: 20,
          onChanged: (v) => store.setProf('ambblur', v.round()),
        ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(tx('Tüm sayfalarda da kullan')),
          subtitle: Text(tx('Kapalıyken resim yalnız ana ekranda görünür.')),
          value: store.pBool('ambpage', false),
          onChanged: (v) => store.setProf('ambpage', v),
        ),
      ],
    ]);
  }
}
