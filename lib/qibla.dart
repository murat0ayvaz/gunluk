import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_compass/flutter_compass.dart';
import 'package:geolocator/geolocator.dart';
import 'ambient.dart';
import 'buzz.dart';
import 'data.dart';
import 'strings.dart';
import 'tools.dart' show ToolPin;
import 'ui.dart';

// ---------------------------------------------------------------
// KIBLE PUSULASI
//  - Konum: telefonun konumu (olmazsa hava durumunda seçili şehir).
//  - Kıble yönü: konumdan Kabe'ye büyük daire yönü (derece, kuzeyden saat yönünde).
//  - Pusula: telefonun manyetik sensörü (flutter_compass). Kadran telefonun yönüne göre
//    döner; Kabe simgesi kıble yönünde durur. Tam karşıya gelince yeşil olur ve titrer.
// ---------------------------------------------------------------

const double _kaabaLat = 21.4225;
const double _kaabaLon = 39.8262;

/// Konumdan Kabe'ye yön (0-360, kuzeyden saat yönünde)
double qiblaBearing(double lat, double lon) {
  final p1 = lat * pi / 180, p2 = _kaabaLat * pi / 180;
  final dl = (_kaabaLon - lon) * pi / 180;
  final y = sin(dl) * cos(p2);
  final x = cos(p1) * sin(p2) - sin(p1) * cos(p2) * cos(dl);
  return (atan2(y, x) * 180 / pi + 360) % 360;
}

/// Konumdan Kabe'ye km
double qiblaKm(double lat, double lon) {
  const r = 6371.0;
  final p1 = lat * pi / 180, p2 = _kaabaLat * pi / 180;
  final dp = p2 - p1, dl = (_kaabaLon - lon) * pi / 180;
  final a = pow(sin(dp / 2), 2) + cos(p1) * cos(p2) * pow(sin(dl / 2), 2);
  return 2 * r * asin(sqrt(a));
}

String _dir8(double d) {
  const n = ['K', 'KD', 'D', 'GD', 'G', 'GB', 'B', 'KB'];
  return tx(n[((d + 22.5) % 360 ~/ 45)]);
}

class QiblaPage extends StatefulWidget {
  const QiblaPage({super.key});

  @override
  State<QiblaPage> createState() => _QiblaPageState();
}

class _QiblaPageState extends State<QiblaPage> {
  double? _lat, _lon;
  String? _err;
  bool _locating = true;
  StreamSubscription<CompassEvent>? _sub;
  double _disp = 0; // ekrandaki (süreklilik için açılmış) yön
  bool _hasHeading = false;
  bool _noSensor = false;
  bool _onTarget = false;
  double? _acc;

  @override
  void initState() {
    super.initState();
    _locate();
    final s = FlutterCompass.events;
    if (s == null) {
      _noSensor = true;
    } else {
      _sub = s.listen((e) {
        final h = e.heading;
        if (h == null || !mounted) return;
        setState(() {
          _acc = e.accuracy;
          if (!_hasHeading) {
            _disp = h;
            _hasHeading = true;
          } else {
            // en kısa yoldan, yumuşatarak dön
            var d = (h - _disp) % 360;
            if (d > 180) d -= 360;
            _disp += d * 0.25;
          }
          _checkTarget();
        });
      }, onError: (_) {
        if (mounted) setState(() => _noSensor = true);
      });
    }
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  double? get _q =>
      (_lat == null || _lon == null) ? null : qiblaBearing(_lat!, _lon!);

  void _checkTarget() {
    final q = _q;
    if (q == null || !_hasHeading) return;
    var d = (q - _disp) % 360;
    if (d > 180) d -= 360;
    final on = d.abs() <= 3;
    if (on && !_onTarget) buzz(40, 140);
    _onTarget = on;
  }

  Future<void> _locate() async {
    setState(() {
      _locating = true;
      _err = null;
    });
    try {
      if (!await Geolocator.isLocationServiceEnabled()) throw Exception('gpsoff');
      var perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied) {
        perm = await Geolocator.requestPermission();
      }
      if (perm == LocationPermission.denied ||
          perm == LocationPermission.deniedForever) {
        throw Exception('perm');
      }
      Position pos;
      try {
        pos = await Geolocator.getCurrentPosition()
            .timeout(const Duration(seconds: 15));
      } catch (_) {
        final last = await Geolocator.getLastKnownPosition();
        if (last == null) rethrow;
        pos = last;
      }
      if (!mounted) return;
      setState(() {
        _lat = pos.latitude;
        _lon = pos.longitude;
        _locating = false;
      });
    } catch (e) {
      // konum alınamadı: hava durumundaki şehri kullan
      final la = store.wxLat, lo = store.wxLon;
      if (!mounted) return;
      setState(() {
        _locating = false;
        if (la != null && lo != null) {
          _lat = la;
          _lon = lo;
        } else {
          _err = '$e'.contains('gpsoff')
              ? tx('Telefonun konumu kapalı. Konumu açıp yeniden dene.')
              : tx('Konum izni verilmedi. İzin verip yeniden dene.');
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = palOf(context);
    final q = _q;
    final on = _onTarget;
    final good = const Color(0xFF2FB38A);
    return AmbScaffold(
      kind: 'weather',
      backgroundColor: ambBg(p),
      appBar: AppBar(title: Text(tx('Kıble')), actions: const [ToolPin()]),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
        children: [
          if (_locating)
            const Padding(
                padding: EdgeInsets.all(40),
                child: Center(child: CircularProgressIndicator()))
          else if (q == null)
            Padding(
              padding: const EdgeInsets.all(24),
              child: Column(children: [
                Text(_err ?? tx('Konum alınamadı.'),
                    textAlign: TextAlign.center,
                    style: TextStyle(color: p.soft, height: 1.4)),
                const SizedBox(height: 12),
                FilledButton(onPressed: _locate, child: Text(tx('Yeniden dene'))),
              ]),
            )
          else ...[
            Center(
              child: SizedBox(
                width: 300,
                height: 300,
                child: CustomPaint(
                  painter: _DialPainter(
                    heading: _hasHeading ? _disp : 0,
                    qibla: q,
                    on: on,
                    ink: p.ink,
                    soft: p.soft,
                    face: p.card,
                    line: p.line,
                    good: good,
                    accent: p.accent,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Center(
              child: Text(
                  '${tx('Kıble')}: ${q.round()}° (${_dir8(q)})',
                  style: TextStyle(
                      color: on ? good : p.ink,
                      fontSize: 22,
                      fontWeight: FontWeight.w800)),
            ),
            const SizedBox(height: 4),
            Center(
              child: Text(
                  tx('Kabe\'ye {0} km', [
                    qiblaKm(_lat!, _lon!).round().toString()
                  ]),
                  style: TextStyle(color: p.soft)),
            ),
            const SizedBox(height: 14),
            if (_noSensor)
              _note(p, tx('Bu telefonda pusula sensörü bulunamadı. Yalnız kıble yönü (derece) gösterilir; kuzeye göre kendin çevirebilirsin.'))
            else if (!_hasHeading)
              _note(p, tx('Pusula sensörü bekleniyor...'))
            else if (_acc != null && _acc! > 20)
              _note(p, tx('Pusula hassas değil: telefonu havada 8 şeklinde çevir.')),
            _note(p, tx('Telefonu düz tut; metal, mıknatıs ve kılıf kapağından uzak dur. Tam karşıya gelince kadran yeşile döner ve titrer.')),
          ],
        ],
      ),
    );
  }

  Widget _note(dynamic p, String t) => Padding(
        padding: const EdgeInsets.only(top: 8),
        child: Text(t,
            textAlign: TextAlign.center,
            style: TextStyle(color: p.soft, fontSize: 12.5, height: 1.4)),
      );
}

class _DialPainter extends CustomPainter {
  final double heading, qibla;
  final bool on;
  final Color ink, soft, face, line, good, accent;
  _DialPainter(
      {required this.heading,
      required this.qibla,
      required this.on,
      required this.ink,
      required this.soft,
      required this.face,
      required this.line,
      required this.good,
      required this.accent});

  Offset _at(Offset c, double r, double deg) {
    final a = (deg - 90) * pi / 180;
    return Offset(c.dx + r * cos(a), c.dy + r * sin(a));
  }

  void _text(Canvas cv, String t, Offset o, double size, Color col,
      {FontWeight w = FontWeight.w700}) {
    final tp = TextPainter(
        text: TextSpan(
            text: t,
            style: TextStyle(color: col, fontSize: size, fontWeight: w)),
        textDirection: TextDirection.ltr)
      ..layout();
    tp.paint(cv, o - Offset(tp.width / 2, tp.height / 2));
  }

  @override
  void paint(Canvas cv, Size s) {
    final c = Offset(s.width / 2, s.height / 2);
    final R = s.width / 2 - 6;
    final ring = on ? good : line;
    cv.drawCircle(c, R, Paint()..color = face);
    cv.drawCircle(
        c,
        R,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = on ? 5 : 2.5
          ..color = ring);
    // Kadran: telefonun yönüne göre ters döner (K hep gerçek kuzeyi gösterir)
    for (var d = 0; d < 360; d += 10) {
      final a = d - heading;
      final major = d % 90 == 0;
      cv.drawLine(
          _at(c, R - (major ? 16 : 9), a),
          _at(c, R - 2, a),
          Paint()
            ..strokeWidth = major ? 2.5 : 1.2
            ..color = soft);
    }
    const lab = [('K', 0), ('D', 90), ('G', 180), ('B', 270)];
    for (final l in lab) {
      _text(cv, tx(l.$1), _at(c, R - 32, l.$2 - heading), 17,
          l.$2 == 0 ? const Color(0xFFD94A3D) : ink);
    }
    // Kıble ışını ve Kabe simgesi
    final qa = qibla - heading;
    final col = on ? good : accent;
    cv.drawLine(
        c,
        _at(c, R - 58, qa),
        Paint()
          ..strokeWidth = 5
          ..strokeCap = StrokeCap.round
          ..color = col);
    final kc = _at(c, R - 64 - 6, qa);
    // ok ucu
    final tip = _at(c, R - 86, qa);
    final l = _at(c, R - 86 - 0, qa - 7);
    final r = _at(c, R - 86 - 0, qa + 7);
    final head = Path()
      ..moveTo(_at(c, R - 60, qa).dx, _at(c, R - 60, qa).dy)
      ..lineTo(l.dx, l.dy)
      ..lineTo(r.dx, r.dy)
      ..close();
    cv.drawPath(head, Paint()..color = col);
    // Kabe: siyah küp + altın şerit
    final box = Rect.fromCenter(center: kc, width: 34, height: 34);
    final rr = RRect.fromRectAndRadius(box, const Radius.circular(5));
    cv.drawRRect(rr, Paint()..color = const Color(0xFF1B1B1B));
    cv.drawRect(
        Rect.fromLTWH(box.left, box.top + 9, box.width, 5),
        Paint()..color = const Color(0xFFD9B44A));
    cv.drawRRect(
        rr,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5
          ..color = Colors.white70);
    cv.drawCircle(tip, 0, Paint());
    // Orta nokta
    cv.drawCircle(c, 7, Paint()..color = ink);
    cv.drawCircle(c, 3, Paint()..color = face);
    // Sabit işaret: telefonun üstü
    final top = Path()
      ..moveTo(c.dx, c.dy - R - 2)
      ..lineTo(c.dx - 9, c.dy - R + 14)
      ..lineTo(c.dx + 9, c.dy - R + 14)
      ..close();
    cv.drawPath(top, Paint()..color = on ? good : const Color(0xFF3E6FD9));
  }

  @override
  bool shouldRepaint(_DialPainter o) =>
      o.heading != heading || o.qibla != qibla || o.on != on || o.ink != ink;
}
