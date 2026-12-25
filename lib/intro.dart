import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'data.dart';
import 'fireworks.dart';
import 'quotes.dart';
import 'strings.dart';
import 'ui.dart';

// ---------------------------------------------------------------
// ORTAK: açılış / kurulum görseli
// Görsel TAM GENİŞLİKTE ve KIRPILMADAN üstte durur (altı beyaza soluyor);
// altındaki alan beyazdır ve yazılar bu beyaz alana koyu renkte yazılır.
// Ekran çok kısaysa görselin sadece alt kısmı (beyaz soluma) kırpılır.
// ---------------------------------------------------------------
const _ink = Color(0xFF2E3238); // beyaz zeminde koyu yazı
const _soft = Color(0xFF6B7078);
const _gold = Color(0xFF9A7B3D);

// Açılış ekranı (1.25.75): sabit, açık yeşilden maviye zemin. Tanıtım sayfaları yukarıdaki beyaz düzeni kullanmaya devam eder.
const _sTop = Color(0xFFCCEDDA); // zeminin üstü (kapak görselinin altındaki renkle AYNI: assets/splash_c.jpg)
const _sBot = Color(0xFFE8F2FC); // zeminin altı
const _sInk = Color(0xFF183442);
const _sSoft = Color(0xFF304E5E);
const _sTip = Color(0xFF365464);
const _sAcc = Color(0xFF26688C);

/// Zeminde duran araç simgeleri: (simge, x oranı, y px, boyut px, arkada mı) -- tasarım 1080 px genişliğe göre.
/// y: üstteki grupta kapak görselinin altından, alttaki grupta ekranın altından ölçülür.
class _Deco {
  final IconData icon;
  final double x, y, s;
  final bool fromBottom, behind;
  const _Deco(this.icon, this.x, this.y, this.s, {this.fromBottom = false, this.behind = false});
}

const _decos = <_Deco>[
  _Deco(Icons.radio_rounded, 90, 24, 100),
  _Deco(Icons.live_tv_rounded, 215, -11, 70),
  _Deco(Icons.music_note_rounded, 320, 54, 84),
  _Deco(Icons.podcasts_rounded, 70, 149, 64),
  _Deco(Icons.newspaper_rounded, 190, 164, 110),
  _Deco(Icons.self_improvement_rounded, 300, 244, 62),
  _Deco(Icons.air_rounded, 790, 4, 76),
  _Deco(Icons.checklist_rounded, 905, 44, 112),
  _Deco(Icons.water_drop_outlined, 1010, -11, 66),
  _Deco(Icons.hourglass_bottom_rounded, 800, 144, 92),
  _Deco(Icons.local_fire_department_outlined, 945, 174, 72),
  _Deco(Icons.timer_outlined, 1015, 254, 84),
  _Deco(Icons.touch_app_outlined, 775, 254, 60),
  _Deco(Icons.access_time_rounded, 90, 110, 100, fromBottom: true),
  _Deco(Icons.event_repeat_rounded, 205, 150, 64, fromBottom: true),
  _Deco(Icons.alarm_rounded, 310, 80, 88, fromBottom: true),
  _Deco(Icons.wb_sunny_outlined, 430, 145, 70, fromBottom: true),
  _Deco(Icons.account_balance_wallet_rounded, 535, 75, 96, fromBottom: true),
  _Deco(Icons.task_alt_rounded, 650, 145, 62, fromBottom: true),
  _Deco(Icons.sticky_note_2_outlined, 520, 384, 110, behind: true),
  _Deco(Icons.menu_book_rounded, 150, 489, 90, behind: true),
];
const _decoColors = <Color>[
  Color(0xFFE76F8C),
  Color(0xFFE09E34),
  Color(0xFF8264D2),
  Color(0xFF3482D2),
  Color(0xFF28A082),
  Color(0xFFE4644C),
  Color(0xFFC86EB4),
];
const _imgRatio = 1200 / 896; // görselin yükseklik / genişlik oranı

/// Verilen genişlikte görselin ekranda kaplayacağı yükseklik
double _imageHeight(double w, double maxH, double reserve) {
  final natural = w * _imgRatio;
  final room = maxH - reserve;
  if (natural <= room) return natural;
  return room < 200 ? 200 : room;
}

Widget _bookImage(double h, [String asset = 'assets/splash.jpg']) => SizedBox(
      width: double.infinity,
      height: h,
      child: Image.asset(
        asset,
        fit: BoxFit.cover,
        alignment: Alignment.topCenter,
        errorBuilder: (context, error, stack) =>
            const ColoredBox(color: Colors.white),
      ),
    );

// ---------------------------------------------------------------
// AÇILIŞ EKRANI: her açılışta 3 saniye görünür; altta kısa bir
// kullanım ipucu (tooltip) çıkar, her açılışta farklı bir ipucu.
// ---------------------------------------------------------------
List<String> _tips() => [
      tx('Ekle için bölüm başlığındaki ⊕ düğmesine dokun.'),
      tx('Bir satırı sağa kaydırınca düzenlenir; sola kaydırınca rutin o gün kalkar. Tüm günlerden kaldırmak için düzenlemede “Rutin olsun” anahtarını kapat.'),
      tx('Satırın solundaki ≡ simgesinden sürükleyerek rutinlerini sıralayabilirsin.'),
      tx('Boş yere sağa veya sola kaydırarak günler arasında geçebilirsin.'),
      tx('Günün notunu yazmak için ana ekranda rutinlerin altındaki Günlük başlığını açabilirsin.'),
      tx('Yapılacaklar, Günlük ve Hatırlatıcı ana ekranda rutinlerin altındaki açılır başlıklarda.'),
      tx('Soldaki menüden kategorilerin istatistiklerine ulaşabilirsin.'),
      tx('Soldaki menüde Günlük’e dokunarak notlarını takvimden görebilirsin.'),
      tx('Rutin oluştururken hangi günlerde görüneceğini seçebilirsin.'),
      tx('Ayarlar’dan tema, dil, özlü sözler ve uygulama kilidini ayarlayabilirsin.'),
      tx('Uygulamayı kaldırmadan önce Ayarlar’dan yedek almayı unutma.'),
    ];

class SplashPage extends StatefulWidget {
  final bool ready; // veri okundu mu (okununca yüzde ve "Geç" görünür)
  final VoidCallback onGo;
  const SplashPage({super.key, required this.ready, required this.onGo});

  @override
  State<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends State<SplashPage> with SingleTickerProviderStateMixin {
  // 1.25.98: ekran TAM 5 sn açık kalır (süre ekran açılınca başlar); veri hazırsa 5. sn'de geçer.
  Timer? _auto;
  bool _went = false;
  bool _due = false; // 5 sn doldu mu
  late final AnimationController _wave; // su dalgası + baloncuklar için sürekli ilerleyen faz

  void _go() {
    if (_went) return; // çift geçişi engelle (hem zamanlayıcı hem dokunuş)
    _went = true;
    _auto?.cancel();
    widget.onGo();
  }

  void _arm() {
    if (_due && widget.ready && !_went) _go();
  }

  @override
  void initState() {
    super.initState();
    _wave = AnimationController(vsync: this, duration: const Duration(seconds: 6))..repeat();
    _auto = Timer(const Duration(seconds: 5), () {
      _due = true;
      _arm();
    });
  }

  @override
  void didUpdateWidget(covariant SplashPage old) {
    super.didUpdateWidget(old);
    _arm();
  }

  @override
  void dispose() {
    _auto?.cancel();
    _wave.dispose();
    super.dispose();
  }

  // Açılışta gösterilen rastgele motivasyon sözü
  late final int _quoteSeed =
      store.pickSplashQuote(builtInQuotes('motivation', appLang).length);

  /// Bugünkü hedef yüzdesine göre açıklama
  String _message(GoalStat g) {
    final p = g.pct;
    if (g.all) return tx('Tebrikler! Bugünkü hedeflerinin tamamına ulaştın.');
    if (p == 0) {
      return tx('Bugün henüz bir hedefine ulaşmadın. Küçük bir adımla başla, hepsine ulaşman zor olmayacak.');
    }
    if (p < 40) {
      return tx('Hedeflerinin %{0} kadarına ulaştın. Güzel bir başlangıç, hepsine ulaşman zor olmayacak.', [p]);
    }
    if (p < 80) {
      return tx('Hedeflerinin %{0} kadarına ulaştın. Yolun büyük kısmı geride, hepsine ulaşman zor olmayacak.', [p]);
    }
    return tx('Hedeflerinin %{0} kadarına ulaştın. Bitirmene çok az kaldı!', [p]);
  }

  // 1.25.98: halka yerine hareketli SU dairesi (su takibindeki gibi). Seviye = bugünkü hedef yüzdesi.
  Widget _ring(GoalStat g, double size) {
    return SizedBox(
      width: size,
      height: size,
      child: TweenAnimationBuilder<double>(
        tween: Tween<double>(begin: 0, end: g.pct / 100),
        duration: const Duration(milliseconds: 1800),
        curve: Curves.easeOutCubic,
        builder: (context, v, _) => AnimatedBuilder(
          animation: _wave,
          builder: (context, _) {
            final label = '%${(v * 100).round()}';
            return Stack(
              alignment: Alignment.center,
              children: [
                CustomPaint(
                    size: Size(size, size),
                    painter: _WaterPainter(level: v, phase: _wave.value, done: g.all)),
                // yazı: beyaz kenarlıklı, su üstünde de okunur
                Text(label,
                    style: TextStyle(
                        fontSize: 38,
                        fontWeight: FontWeight.w800,
                        foreground: Paint()
                          ..style = PaintingStyle.stroke
                          ..strokeWidth = 5
                          ..color = Colors.white)),
                Text(label,
                    style: const TextStyle(
                        fontSize: 38, fontWeight: FontWeight.w800, color: _sInk)),
              ],
            );
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final g = widget.ready ? store.todayGoals() : const GoalStat(0, 0);
    final showGoal = widget.ready && g.total > 0;
    return Scaffold(
      backgroundColor: _sBot,
      body: LayoutBuilder(
        builder: (context, c) {
          final imgH = _imageHeight(c.maxWidth, c.maxHeight, 330);
          final ringS = 150.0; // su dairesi çapı
          final k = c.maxWidth / 1080; // tasarım 1080 px genişliğe göre çizildi
          final solidFrom = imgH * 1150 / 1200 - 1; // görselin altındaki düz renk bandının başı
          return Stack(
            children: [
              // Sabit zemin: kapak görselinin altından başlayan yeşilden maviye geçiş
              Positioned(
                top: solidFrom,
                left: 0,
                right: 0,
                bottom: 0,
                child: const DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [_sTop, _sBot],
                    ),
                  ),
                ),
              ),
              // Araç simgeleri: saydam, her açılışta aynı yerde
              for (var i = 0; i < _decos.length; i++)
                () {
                  final d = _decos[i];
                  final size = d.s * k;
                  final left = d.x * k - size / 2;
                  final col = _decoColors[i % _decoColors.length]
                      .withOpacity(d.behind ? 0.22 : 0.39);
                  final icon = IgnorePointer(child: Icon(d.icon, size: size, color: col));
                  return d.fromBottom
                      ? Positioned(left: left, bottom: d.y * k - size / 2, child: icon)
                      : Positioned(left: left, top: imgH + d.y * k - size / 2, child: icon);
                }(),
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                child: Stack(children: [
                  _bookImage(imgH, 'assets/splash_c.jpg'),
                  // ekran kısaysa görselin altı kırpılır: yumuşakça zemin rengine karışsın
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 0,
                    height: 36,
                    child: const DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [Color(0x00CCEDDA), _sTop],
                        ),
                      ),
                    ),
                  ),
                ]),
              ),
              // 1.25.98: su dairesi, kapak görseli ile açık zemin sınırının TAM ortasında (büyütüldü)
              if (showGoal)
                Positioned(
                  top: imgH - ringS / 2,
                  left: 0,
                  right: 0,
                  child: Center(
                    child: GestureDetector(
                        behavior: HitTestBehavior.opaque, onTap: _go, child: _ring(g, ringS)),
                  ),
                ),
              // Mesaj + ince çizgi + hadis + ayet: halkanın altındaki açık alanda tek blok, dikey ortalı
              Positioned(
                top: imgH + ringS / 2 + 8,
                left: 24,
                right: 24,
                bottom: 36,
                child: Center(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: ConstrainedBox(
                      constraints: BoxConstraints(maxWidth: c.maxWidth - 48),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (showGoal) ...[
                            Text(
                              _message(g),
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                  color: _sInk, fontSize: 16, fontWeight: FontWeight.w700, height: 1.35),
                            ),
                            const SizedBox(height: 14),
                            Container(width: 26, height: 1.5, color: _sAcc),
                            const SizedBox(height: 14),
                          ],
                          // 1.25.96: SABİT hadis ve ayet (anlam + kaynak numarası)
                          const Text(
                            '“Allah katında amellerin en sevimlisi, az da olsa devamlı olanıdır.”\n— Buhârî, 6464; Müslim, 783',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                                color: _sSoft, fontSize: 14.5, height: 1.4, fontStyle: FontStyle.italic),
                          ),
                          const SizedBox(height: 10),
                          const Text(
                            '“Kalıcı salih ameller Rabbinin katında sevapça daha hayırlı ve umut bakımından daha iyidir.”\n— Kehf, 18/46',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                                color: _sSoft, fontSize: 14.5, height: 1.4, fontStyle: FontStyle.italic),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              // veri okunurken dönen küçük halka
              if (!widget.ready)
                const Positioned(
                  right: 16,
                  bottom: 18,
                  child: SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(strokeWidth: 2.5, color: _sAcc)),
                ),
              // 1.25.98: hedef yoksa "Devam" yazısı yok; ekrana dokununca geçer
              if (widget.ready && !showGoal)
                Positioned.fill(
                    child: GestureDetector(behavior: HitTestBehavior.translucent, onTap: _go)),
              if (showGoal && g.all) const Positioned.fill(child: FireworksOverlay()),
            ],
          );
        },
      ),
    );
  }
}

// 1.25.98: hareketli su dairesi. İki kayan dalga katmanı + yükselen küçük baloncuklar; dış çizgi ince ve silik.
class _WaterPainter extends CustomPainter {
  final double level; // 0..1
  final double phase; // 0..1 (sürekli döner)
  final bool done;
  _WaterPainter({required this.level, required this.phase, required this.done});

  @override
  void paint(Canvas canvas, Size size) {
    final r = size.width / 2;
    final c = Offset(r, r);
    final circle = Path()..addOval(Rect.fromCircle(center: c, radius: r - 2));
    // zemin: yarı saydam açık
    canvas.drawPath(circle, Paint()..color = const Color(0xCCFFFFFF));
    canvas.save();
    canvas.clipPath(circle);
    final top = size.height - (size.height - 4) * level - 2; // su yüzeyi
    final amp = level <= 0.02 || level >= 0.99 ? 0.0 : 4.5;
    Path wave(double ph, double a, double off) {
      final p = Path()..moveTo(0, size.height);
      for (double x = 0; x <= size.width; x += 3) {
        final y = top + sin((x / size.width * 2 * pi) + ph * 2 * pi + off) * a;
        p.lineTo(x, y);
      }
      p.lineTo(size.width, size.height);
      p.close();
      return p;
    }
    final c1 = done ? const Color(0xFF5CC38B) : const Color(0xFF7DBBE6);
    final c2 = done ? const Color(0xFF2E8B57) : const Color(0xFF4A9AD0);
    // arka dalga (açık, ters yönde), ön dalga (koyu)
    canvas.drawPath(wave(-phase, amp, 1.2), Paint()..color = c1.withOpacity(0.55));
    canvas.drawPath(wave(phase, amp * 0.8, 0), Paint()..color = c2.withOpacity(0.62));
    // baloncuklar: faza göre yükselir, sudan çıkınca görünmez
    if (level > 0.05) {
      for (var i = 0; i < 6; i++) {
        final seed = (i * 0.37 + 0.11) % 1.0;
        final t = (phase * (1 + i % 2) + seed) % 1.0;
        final bx = r + (sin(seed * 20) * (r * 0.55)) + sin(t * 2 * pi * 2 + i) * 3;
        final by = size.height - 6 - (size.height - 6 - top) * t;
        if (by < top + 4) continue;
        canvas.drawCircle(Offset(bx, by), 1.8 + (i % 3) * 0.9,
            Paint()..color = Colors.white.withOpacity(0.55 * (1 - t) + 0.15));
      }
    }
    canvas.restore();
    // ince, silik dış çizgi
    canvas.drawCircle(
        c,
        r - 2,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5
          ..color = const Color(0x66FFFFFF));
  }

  @override
  bool shouldRepaint(covariant _WaterPainter o) =>
      o.level != level || o.phase != phase || o.done != done;
}

// ---------------------------------------------------------------
// TANITIM SAYFALARI: ilk kurulumda 3 kaydırmalı sayfa.
// Her sayfada aynı görsel üstte, yazılar altındaki beyaz alanda.
// (Ayarlar'dan "Tanıtımı göster" ile tekrar açılabilir)
// ---------------------------------------------------------------
class _Pg {
  final String title;
  final String text;
  const _Pg(this.title, this.text);
}

List<_Pg> _pages() => [
      _Pg(
        tx('Günün tek ekranda'),
        tx('Su, adım, çözülen soru, satılan ürün... Takip etmek istediğin her şeyi günlük olarak kaydet. Geçmiş günlere de veri girebilir, günün notunu yazabilirsin.'),
      ),
      _Pg(
        tx('Rutin oluştur, hedef koy'),
        tx('Rutinler başlığındaki ⊕ düğmesine dokun; kategori ve alt kategori seç, “Rutin olsun” anahtarını aç ve günlük hedefini yaz. Hedefe ulaşınca satır yeşile döner. Satırı sağa kaydırarak düzenle; sola kaydırarak rutini o gün için kaldır (tüm günlerden kaldırmak için düzenlemede “Rutin olsun” anahtarını kapat); ≡ ile sürükleyip sırala. Boş yere sağa veya sola kaydırarak günler arasında geçebilirsin.'),
      ),
      _Pg(
        tx('İstatistikler soldaki menüde'),
        tx('Sol üstteki ≡ menüsüne dokun: kategori istatistiklerini ve notu olan günlerin takvimini (Günlük) görürsün. Yapılacaklar, Günlük ve Hatırlatıcı ana ekranda rutinlerin altındaki açılır başlıklarda; ayarlar menünün içinde. Tüm verilerin sadece telefonunda saklanır.'),
      ),
    ];

class IntroPage extends StatefulWidget {
  final VoidCallback onDone;
  const IntroPage({super.key, required this.onDone});

  @override
  State<IntroPage> createState() => _IntroPageState();
}

class _IntroPageState extends State<IntroPage> {
  final _ctrl = PageController();
  int _i = 0;

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  void _next(int count) {
    if (_i == count - 1) {
      widget.onDone();
    } else {
      _ctrl.nextPage(
          duration: const Duration(milliseconds: 300), curve: Curves.easeOut);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = palOf(context);
    final pages = _pages();
    final last = _i == pages.length - 1;
    return Scaffold(
      backgroundColor: Colors.white,
      body: LayoutBuilder(
        builder: (context, c) {
          final imgH = _imageHeight(c.maxWidth, c.maxHeight, 380);
          return Stack(
            children: [
              Positioned(top: 0, left: 0, right: 0, child: _bookImage(imgH)),
              // Atla düğmesi (görselin üstünde, okunsun diye koyu yarı saydam zemin)
              Positioned(
                top: 0,
                right: 0,
                child: SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.all(8),
                    child: last
                        ? const SizedBox.shrink()
                        : TextButton(
                            style: TextButton.styleFrom(
                              foregroundColor: Colors.white,
                              backgroundColor: Colors.black38,
                            ),
                            onPressed: widget.onDone,
                            child: Text(tx('Atla')),
                          ),
                  ),
                ),
              ),
              // Görselin altındaki beyaz alan: sayfa yazıları, noktalar, düğme
              Positioned(
                top: imgH,
                left: 0,
                right: 0,
                bottom: 0,
                child: SafeArea(
                  top: false,
                  child: Column(
                    children: [
                      Expanded(
                        child: PageView.builder(
                          controller: _ctrl,
                          itemCount: pages.length,
                          onPageChanged: (v) => setState(() => _i = v),
                          itemBuilder: (_, i) {
                            final pg = pages[i];
                            return SingleChildScrollView(
                              padding: const EdgeInsets.fromLTRB(28, 4, 28, 8),
                              child: Column(
                                children: [
                                  Text(
                                    pg.title,
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                        fontSize: 24,
                                        fontWeight: FontWeight.w700,
                                        color: _ink),
                                  ),
                                  const SizedBox(height: 10),
                                  Text(
                                    pg.text,
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                        fontSize: 15.5,
                                        height: 1.45,
                                        color: _soft),
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                      ),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          for (var i = 0; i < pages.length; i++)
                            AnimatedContainer(
                              duration: const Duration(milliseconds: 200),
                              margin: const EdgeInsets.symmetric(horizontal: 4),
                              width: i == _i ? 22 : 8,
                              height: 8,
                              decoration: BoxDecoration(
                                color: i == _i
                                    ? p.accent
                                    : const Color(0xFFD5D7DB),
                                borderRadius: BorderRadius.circular(4),
                              ),
                            ),
                        ],
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(24, 14, 24, 20),
                        child: SizedBox(
                          width: double.infinity,
                          height: 52,
                          child: FilledButton(
                            onPressed: () => _next(pages.length),
                            child: Text(last ? tx('Başla') : tx('İleri')),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
