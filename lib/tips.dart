import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'data.dart';
import 'holidays.dart';
import 'memo.dart' show MemoPage;
import 'strings.dart';
import 'theme.dart';
import 'ui.dart';
import 'voicecmd.dart' show voiceListener;

// ---------------------------------------------------------------
// ANA EKRAN: SÜREKLİ DİNLEME ŞERİDİ + ÖZLÜ SÖZ / İPUCU SATIRI
//  - Sürekli dinleme açıkken (mikrofona uzun basınca ya da Ayarlar'dan) üstte "Sürekli dinleme aktif"
//    şeridi görünür; dokununca kapanır. İkinci satırda son duyulan söz ya da uyandırma kelimesi yazar.
//  - Aşağıdaki bildirim alanının (hava, namaz) en üstünde bir kart: özlü sözler (Ayarlar > Özlü
//    sözler'de seçili türlerden) ve uygulama ipuçları sırayla gelir. Dokununca kapanır. Saat başı ve her
//    açılışta yenilenir. Ayarlar > Ana ekran'dan kapatılır.
// ---------------------------------------------------------------
bool tipsOn() => store.pBool('tipson', true);

/// Söz kartı (ipucu kartından ayrı açılıp kapatılır; ilk değeri eski ortak ayardan gelir)
bool quotesOn() => store.pBool('quoteon', store.pBool('tipson', true));

const _tips = <String>[
  'İpucu: Mikrofona uzun basınca sürekli dinleme açılır.',
  'İpucu: "Komut listesi" dersen tüm sesli komutları görürsün.',
  'İpucu: Radyo, TV ve diğer sayfaların üstündeki anahtarla çalma çubuğunu ana ekrana ekleyebilirsin.',
  'İpucu: Ana ekrandaki radyo şeridini yukarı ya da aşağı kaydırınca istasyon değişir.',
  'İpucu: Radyoda istasyonun yanındaki yıldıza basarak favori yap; şeridin ⌄ panelinde görünür.',
  'İpucu: "TV aç" dersen son izlediğin kanal pop-up olarak açılır.',
  'İpucu: TV pop-up\'ına dokununca büyür; köşedeki düğmeyle tam ekran olur.',
  'İpucu: Radyoda çalan şarkıyı tanımak için Shazam düğmesine bas.',
  'İpucu: Beğendiğin şarkıyı kalp simgesiyle İsteklerim listene ekleyebilirsin.',
  'İpucu: Yedeği Ayarlar > Yedek bölümünden alabilirsin; otomatik yedek de var.',
  'İpucu: "Radyo kapat" ya da "durdur" diyerek çalanı susturabilirsin.',
  'İpucu: Uyandırma kelimesini Ayarlar > Sesli komut bölümünden değiştirebilirsin.',
  'İpucu: "Asistan" gibi uzun ve net bir uyandırma kelimesi daha iyi algılanır.',
  'İpucu: Rutini sola tam çekersen yalnız o günden silinir.',
  'İpucu: "Haber oku" dersen haberler sesli okunur.',
  'İpucu: "Saat kaç" ya da "bugün ne yaptım" diye sorabilirsin.',
  'İpucu: Bu satır dokununca bir sonrakine geçer; Ayarlar > Ana ekran\'dan kapatabilirsin.',
];

/// Söz / ipucu seçimi: uygulama genelinde tek yerde tutulur (sayfa yenilense de aynı kalır).
/// Yenilenme: program açıkken saat başı; program kapalıyken her açılışta; arka plandan 1 dakikadan
/// uzun süre sonra dönüşte. Sözler ve ipuçları sırayla (söz, ipucu, söz...) gelir.
/// İki ayrı kart: İPUCU ve SÖZ. Her biri kendi başına saatte bir (ve uygulama açılıp geri gelince)
/// yenilenir; sağa kaydırınca gizlenir (bir sonraki yenilenmede geri gelir), sola kaydırınca yenisi gelir.
class _Slot extends ChangeNotifier {
  final bool quote;
  final _rnd = Random();
  String text = '';
  bool dismissed = false;
  int serial = 0; // her değişimde artar: kaydırılan kartın anahtarı yenilensin
  DateTime at = DateTime.fromMillisecondsSinceEpoch(0);
  _Slot(this.quote);

  void next() {
    serial++;
    at = DateTime.now();
    dismissed = false;
    if (quote) {
      final pool = store.quotePool();
      if (pool.isEmpty) {
        text = '';
      } else {
        final q = pool[_rnd.nextInt(pool.length)];
        text = q.ref.isEmpty ? '“${q.text}”' : '“${q.text}” · ${q.ref}';
      }
    } else {
      text = tx(_tips[_rnd.nextInt(_tips.length)]);
    }
    notifyListeners();
  }

  void dismiss() {
    serial++;
    dismissed = true;
    notifyListeners();
  }
}

class _TipBrain with WidgetsBindingObserver {
  final tip = _Slot(false);
  final quote = _Slot(true);
  Timer? _t;
  DateTime? _paused;

  void start() {
    if (_t != null) return;
    WidgetsBinding.instance.addObserver(this);
    _t = Timer.periodic(const Duration(minutes: 1), (_) {
      for (final sl in [tip, quote]) {
        if (DateTime.now().difference(sl.at) >= const Duration(hours: 1)) sl.next();
      }
    });
    tip.next(); // uygulama her açıldığında yeni ipucu ve söz
    quote.next();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState s) {
    if (s == AppLifecycleState.paused) {
      _paused = DateTime.now();
    } else if (s == AppLifecycleState.resumed) {
      final p = _paused;
      _paused = null;
      if (p != null && DateTime.now().difference(p) >= const Duration(minutes: 1)) {
        tip.next();
        quote.next();
      }
    }
  }
}

final _tipBrain = _TipBrain();

/// Ana ekranın alt bildirim alanında en üstte görünen iki ayrı kart: ipucu ve söz.
class HomeTipCard extends StatefulWidget {
  const HomeTipCard({super.key});

  @override
  State<HomeTipCard> createState() => _HomeTipCardState();
}

class _HomeTipCardState extends State<HomeTipCard> {
  // 1.25.85: Zamanı gelen hatırlatma (milli / dini gün kartı) sola kaydırınca geçici gizlenir.
  // Veri silinmez; ana ekran yenilenince (aşağı çekince, homeReset) ya da uygulama yeniden
  // açılınca kart geri gelir. Durum statik: kart yeniden çizilse de gizli kalır.
  static bool _holHidden = false;

  void _onReset() {
    // ana ekran yenilendi: gizlenen kart geri gelsin
    if (_holHidden && mounted) setState(() => _holHidden = false);
  }

  @override
  void initState() {
    super.initState();
    _tipBrain.start();
    homeReset.addListener(_onReset);
  }

  @override
  void dispose() {
    homeReset.removeListener(_onReset);
    super.dispose();
  }

  Widget _card(Pal p, _Slot sl, bool on) {
    if (!on || sl.dismissed || sl.text.isEmpty) return const SizedBox.shrink();
    Widget bg(IconData i, Alignment al) => Container(
          alignment: al,
          padding: const EdgeInsets.symmetric(horizontal: 18),
          decoration: BoxDecoration(
              color: p.editBg, borderRadius: BorderRadius.circular(16)),
          child: Icon(i, color: p.soft),
        );
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 4, 12, 4),
      child: Dismissible(
        key: ValueKey('${sl.quote ? 'q' : 't'}${sl.serial}'),
        // diğer satırlarla aynı: sola kaydır = gizle (sağda), sağa kaydır = yenisi gelsin
        background: bg(Icons.refresh_rounded, Alignment.centerLeft),
        secondaryBackground: bg(Icons.visibility_off_outlined, Alignment.centerRight),
        onDismissed: (d) {
          if (d == DismissDirection.endToStart) {
            sl.dismiss();
          } else {
            sl.next();
          }
        },
        child: Material(
          color: p.card,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(color: p.line),
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
            child: Row(children: [
              Icon(
                  sl.quote
                      ? Icons.format_quote_rounded
                      : Icons.lightbulb_outline_rounded,
                  size: 22,
                  color: p.accent),
              const SizedBox(width: 12),
              Expanded(
                child: Text(sl.text,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 12.5, height: 1.3, color: p.ink)),
              ),
            ]),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = palOf(context);
    return ListenableBuilder(
      listenable: Listenable.merge([_tipBrain.tip, _tipBrain.quote, store]),
      builder: (context, _) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (holidayBanner().isNotEmpty && !_holHidden)
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 4, 12, 4),
              // Sola kaydır = gizle (yenilenince geri gelir)
              child: Dismissible(
                key: ValueKey('hol_${holidayBanner()}'),
                direction: DismissDirection.endToStart,
                background: Container(
                  alignment: Alignment.centerRight,
                  padding: const EdgeInsets.symmetric(horizontal: 18),
                  decoration: BoxDecoration(
                      color: p.editBg, borderRadius: BorderRadius.circular(16)),
                  child: Icon(Icons.visibility_off_outlined, color: p.soft),
                ),
                onDismissed: (_) => setState(() => _holHidden = true),
                child: Material(
                color: p.card,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                  side: BorderSide(color: p.line),
                ),
                child: InkWell(
                  borderRadius: BorderRadius.circular(16),
                  onTap: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(builder: (_) => const MemoPage(initialKind: 'rem'))),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
                    child: Row(children: [
                      Icon(Icons.event_available_rounded, size: 22, color: p.accent),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(holidayBanner(),
                            style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w600,
                                color: p.ink)),
                      ),
                    ]),
                  ),
                ),
              ),
              ),
            ),
          _card(p, _tipBrain.tip, tipsOn()),
          _card(p, _tipBrain.quote, quotesOn()),
        ],
      ),
    );
  }
}

/// Sürekli dinleme açıkken ana ekranda üstte görünen şerit (çalma şeridinin altında).
/// Dokununca dinleme kapanır. İkinci satırda son duyulan söz ya da uyandırma kelimesi yazar.
class HomeTicker extends StatelessWidget {
  const HomeTicker({super.key});

  @override
  Widget build(BuildContext context) {
    final p = palOf(context);
    return ListenableBuilder(
      listenable: Listenable.merge([store, voiceListener]),
      builder: (context, _) {
        final listen = store.voiceListen && !store.appHidden('voice');
        if (!listen) return const SizedBox.shrink();
        return InkWell(
          onTap: () {
            HapticFeedback.selectionClick();
            store.setVoiceListen(false);
            voiceListener.sync();
          },
          child: Container(
            width: double.infinity,
            color: p.accent.withOpacity(0.12),
            padding: const EdgeInsets.fromLTRB(14, 6, 8, 6),
            child: Row(children: [
              _Pulse(child: Icon(Icons.mic_rounded, size: 18, color: p.accent)),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(tx('Sürekli dinleme aktif'),
                        style: TextStyle(
                            fontSize: 13, fontWeight: FontWeight.w700, color: p.ink)),
                    Text(
                        voiceListener.lastHeard.isNotEmpty
                            ? tx('Son duyulan: {0}', [voiceListener.lastHeard])
                            : (voiceListener.listening
                                ? tx('"{0}" de', [store.voiceWake])
                                : tx('Mikrofon açılıyor…')),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 11.5, color: p.soft)),
                  ],
                ),
              ),
              Icon(Icons.close_rounded, size: 18, color: p.soft),
            ]),
          ),
        );
      },
    );
  }
}

/// Yanıp sönen küçük gösterge (dinleme açık)
class _Pulse extends StatefulWidget {
  final Widget child;
  const _Pulse({required this.child});

  @override
  State<_Pulse> createState() => _PulseState();
}

class _PulseState extends State<_Pulse> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 900))
    ..repeat(reverse: true);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      FadeTransition(opacity: Tween<double>(begin: 0.35, end: 1).animate(_c), child: widget.child);
}
