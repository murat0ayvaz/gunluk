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

class _SplashPageState extends State<SplashPage> {
  // 1.25.90: veri okununca 5 sn sonra ekran kendiliğinden geçer; halkaya basınca hemen geçer.
  Timer? _auto;
  bool _went = false;

  void _go() {
    if (_went) return; // çift geçişi engelle (hem zamanlayıcı hem dokunuş)
    _went = true;
    _auto?.cancel();
    widget.onGo();
  }

  void _arm() {
    if (widget.ready && _auto == null && !_went) {
      _auto = Timer(const Duration(seconds: 5), _go);
    }
  }

  @override
  void initState() {
    super.initState();
    _arm();
  }

  @override
  void didUpdateWidget(covariant SplashPage old) {
    super.didUpdateWidget(old);
    _arm();
  }

  @override
  void dispose() {
    _auto?.cancel();
    super.dispose();
  }

  late final String _tip = () {
    final t = _tips();
    return t[Random().nextInt(t.length)];
  }();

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

  Widget _ring(GoalStat g) {
    return SizedBox(
      width: 112,
      height: 112,
      child: TweenAnimationBuilder<double>(
        tween: Tween<double>(begin: 0, end: g.pct / 100),
        duration: const Duration(milliseconds: 1000),
        curve: Curves.easeOutCubic,
        builder: (context, v, _) => Stack(
          alignment: Alignment.center,
          children: [
            SizedBox(
              width: 112,
              height: 112,
              child: CircularProgressIndicator(
                value: v,
                strokeWidth: 10,
                backgroundColor: const Color(0xFFDEF0F0),
                color: g.all ? const Color(0xFF2E8B57) : _sAcc,
              ),
            ),
            // 1.25.90: yüzdenin altında "Devam" yazar; halkaya basınca ekran geçer
            Column(mainAxisSize: MainAxisSize.min, children: [
              Text('%${(v * 100).round()}',
                  style: const TextStyle(
                      fontSize: 28, fontWeight: FontWeight.w800, color: _sInk)),
              Text(tx('Devam'),
                  style: const TextStyle(
                      fontSize: 13, fontWeight: FontWeight.w700, color: _sAcc)),
            ]),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final pool = builtInQuotes('motivation', appLang);
    final q = pool.isEmpty ? null : pool[_quoteSeed % pool.length];
    final g = widget.ready ? store.todayGoals() : const GoalStat(0, 0);
    final showGoal = widget.ready && g.total > 0;
    return Scaffold(
      backgroundColor: _sBot,
      body: LayoutBuilder(
        builder: (context, c) {
          final imgH = _imageHeight(c.maxWidth, c.maxHeight, 330);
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
              // Yüzde, açıklama, söz ve ipucu: halka görselin altındaki geçişe oturur
              Positioned(
                top: imgH - 24,
                left: 24,
                right: 24,
                bottom: 78,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.topCenter,
                  child: ConstrainedBox(
                    constraints: BoxConstraints(maxWidth: c.maxWidth - 48),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (showGoal) ...[
                          GestureDetector(
                              behavior: HitTestBehavior.opaque, onTap: _go, child: _ring(g)),
                          const SizedBox(height: 18),
                          Text(
                            _message(g),
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                                color: _sInk, fontSize: 16, fontWeight: FontWeight.w700, height: 1.35),
                          ),
                          const SizedBox(height: 10),
                        ] else
                          const SizedBox(height: 40),
                        if (q != null)
                          Text(
                            q.ref.isEmpty ? '“${q.text}”' : '“${q.text}”\n— ${q.ref}',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                                color: _sSoft,
                                fontSize: showGoal ? 14.5 : 16,
                                height: 1.4,
                                fontStyle: FontStyle.italic),
                          ),
                        const SizedBox(height: 16),
                        Container(width: 26, height: 1.5, color: _sAcc),
                        const SizedBox(height: 10),
                        Text(
                          _tip,
                          textAlign: TextAlign.center,
                          style: const TextStyle(color: _sTip, fontSize: 12, height: 1.35),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              // 1.25.90: "Geç" düğmesi kaldırıldı. Hedef yoksa ortada sadece "Devam" yuvarlağı; veri okunurken dönen halka
              if (!widget.ready)
                const Positioned(
                  right: 16,
                  bottom: 18,
                  child: SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(strokeWidth: 2.5, color: _sAcc)),
                )
              else if (!showGoal)
                Positioned(
                  right: 0,
                  left: 0,
                  bottom: 24,
                  child: Center(
                    child: GestureDetector(
                      onTap: _go,
                      child: Container(
                        width: 84,
                        height: 84,
                        alignment: Alignment.center,
                        decoration: const BoxDecoration(shape: BoxShape.circle, color: _sAcc),
                        child: Text(tx('Devam'),
                            style: const TextStyle(
                                color: Colors.white, fontWeight: FontWeight.w800, fontSize: 15)),
                      ),
                    ),
                  ),
                ),
              if (showGoal && g.all) const Positioned.fill(child: FireworksOverlay()),
            ],
          );
        },
      ),
    );
  }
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
