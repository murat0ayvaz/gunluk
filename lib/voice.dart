import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:record/record.dart';
import 'data.dart';
import 'media.dart';
import 'reminders.dart';
import 'shortcuts.dart' show AppsChannel;
import 'strings.dart';
import 'ui.dart';
import 'voicecmd.dart' show voiceListener;

// ---------------------------------------------------------------
// SES KAYDI
//  - recordVoice(): mikrofonla kayıt penceresi; bitince dosya adını döndürür
//  - VoicePlayButton / VoiceTile: kaydı çal / durdur
//  Kayıtlar uygulamanın kendi "voice" klasöründe durur (yedek .zip dosyasına girer).
// ---------------------------------------------------------------

// 1.25.105: kayıt adı ve süresi (prof 'vmeta' = {dosya: [ad, saniye]}); yedeğe profil içinde girer
Map<String, dynamic> _vmeta() {
  try {
    return Map<String, dynamic>.from(jsonDecode(store.pStr('vmeta', '{}')) as Map);
  } catch (_) {
    return {};
  }
}

String voiceTitle(String name) {
  final e = _vmeta()[name];
  return (e is List && e.isNotEmpty) ? e[0].toString() : '';
}

int voiceSecs(String name) {
  final e = _vmeta()[name];
  return (e is List && e.length > 1) ? (int.tryParse('${e[1]}') ?? 0) : 0;
}

void voiceMetaSet(String name, {String? title, int? secs}) {
  final m = _vmeta();
  m[name] = [title ?? voiceTitle(name), secs ?? voiceSecs(name)];
  store.setProf('vmeta', jsonEncode(m));
}

void _voiceMetaDel(String name) {
  final m = _vmeta();
  if (m.remove(name) != null) store.setProf('vmeta', jsonEncode(m));
}

String voiceDur(int s) =>
    '${(s ~/ 60).toString().padLeft(2, '0')}:${(s % 60).toString().padLeft(2, '0')}';

/// Kayıt penceresini açar; "Kaydet" ile kaydedilen dosyanın ADINI döndürür (vazgeçilirse null).
/// [startSec]: devam edilen kaydın mevcut süresi (sayaç buradan başlar); [askName]: ad kutusu gösterilsin mi.
Future<String?> recordVoice(BuildContext context, {int startSec = 0, bool askName = true}) async {
  // Sürekli dinleme açıksa mikrofon çakışmasın: kayıt boyunca dinleme durur
  await voiceListener.pause();
  try {
    return await showDialog<String>(
        context: context,
        barrierDismissible: false,
        builder: (_) => _RecorderDialog(startSec: startSec, askName: askName && startSec == 0));
  } finally {
    voiceListener.resume();
  }
}

class _RecorderDialog extends StatefulWidget {
  final int startSec;
  final bool askName;
  const _RecorderDialog({this.startSec = 0, this.askName = true});

  @override
  State<_RecorderDialog> createState() => _RecorderDialogState();
}

class _RecorderDialogState extends State<_RecorderDialog> with SingleTickerProviderStateMixin {
  late final AnimationController _anim = AnimationController(vsync: this, duration: const Duration(milliseconds: 1800)); // 1.25.105: mikrofon dalga animasyonu
  final TextEditingController _title = TextEditingController();
  final AudioRecorder _rec = AudioRecorder();
  Timer? _t;
  late int _sec = widget.startSec; // devam edilen kayıtta sayaç eski süreden başlar
  String? _name;
  String? _path;
  String? _err;
  bool _busy = false;
  bool _paused = false; // 1.25.99: duraklatıldı mı (süre sayacı da durur)
  bool _started = false; // 1.25.106: pencere "hazır" açılır; mikrofona dokunulunca kayıt başlar

  @override
  void initState() {
    super.initState();
    // 1.25.106: kayıt kendiliğinden BAŞLAMAZ (eskiden burada _start() çağrılıyordu)
  }

  @override
  void dispose() {
    _t?.cancel();
    _anim.dispose();
    _title.dispose();
    _rec.dispose();
    super.dispose();
  }

  Future<void> _start() async {
    try {
      if (!await _rec.hasPermission()) {
        setState(() => _err = tx('Mikrofon izni verilmedi.'));
        return;
      }
      await media.stop();
      final dir = await store.voiceDir();
      final name = 'v_${DateTime.now().millisecondsSinceEpoch}.m4a';
      final path = '${dir.path}/$name';
      await _rec.start(const RecordConfig(encoder: AudioEncoder.aacLc),
          path: path);
      _name = name;
      _path = path;
      _started = true; // 1.25.106: kayıt fiilen başladı
      _anim.repeat();
      _t = Timer.periodic(const Duration(seconds: 1), (_) {
        if (mounted && !_paused) setState(() => _sec++); // duraklatılınca sayaç ilerlemez
      });
      if (mounted) setState(() {});
    } catch (e) {
      if (mounted) setState(() => _err = tx('Kayıt başlatılamadı.'));
    }
  }

  /// 1.25.106: hazır durumda dokunma kaydı başlatır; sonra duraklat / devam et.
  Future<void> _onMic() async {
    if (_busy) return;
    if (!_started) {
      await _start();
    } else {
      await _togglePause();
    }
  }

  /// 1.25.99: duraklat / devam et. "Kaydet"e basılana kadar hepsi TEK dosyada kalır.
  Future<void> _togglePause() async {
    if (_busy || _path == null) return;
    try {
      if (_paused) {
        await _rec.resume();
      } else {
        await _rec.pause();
      }
      if (mounted) {
        setState(() => _paused = !_paused);
        _paused ? _anim.stop() : _anim.repeat();
      }
    } catch (_) {
      if (mounted) setState(() => _err = tx('Kayıt duraklatılamadı.'));
    }
  }

  Future<void> _finish() async {
    if (_busy) return;
    _busy = true;
    _t?.cancel();
    try {
      await _rec.stop();
    } catch (_) {}
    if (!mounted) return;
    final f = _path == null ? null : File(_path!);
    final ok = f != null && f.existsSync() && f.lengthSync() > 0;
    if (ok) voiceMetaSet(_name!, title: _title.text.trim(), secs: _sec); // 1.25.105: ad ve toplam süre
    Navigator.pop(context, ok ? _name : null);
  }

  Future<void> _cancel() async {
    if (_busy) return;
    _busy = true;
    _t?.cancel();
    try {
      await _rec.stop();
    } catch (_) {}
    try {
      if (_path != null) await File(_path!).delete();
    } catch (_) {}
    if (!mounted) return;
    Navigator.pop(context, null);
  }

  @override
  Widget build(BuildContext context) {
    final p = palOf(context);
    final m = (_sec ~/ 60).toString().padLeft(2, '0');
    final s = (_sec % 60).toString().padLeft(2, '0');
    return AlertDialog(
      title: Text(tx('Ses kaydı')),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(height: 8),
          if (_err != null)
            Text(_err!, textAlign: TextAlign.center)
          else
            Text('$m:$s',
                style: const TextStyle(
                    fontSize: 28, fontWeight: FontWeight.w700)),
          if (_err == null)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(!_started ? tx('Hazır') : (_paused ? tx('Duraklatıldı') : tx('Kaydediliyor...')),
                  style: TextStyle(color: p.soft)),
            ),
          // 1.25.105: TEK simge: dalgalanan mikrofon. Kayıtta halka dalgalar yayılır ve mikrofon nefes alır;
          // dokununca duraklar (dalgalar durur, küçük duraklat işareti çıkar), tekrar dokununca devam eder.
          if (_err == null) ...[
            const SizedBox(height: 14),
            GestureDetector(
              onTap: _onMic,
              child: SizedBox(
                width: 150,
                height: 150,
                child: AnimatedBuilder(
                  animation: _anim,
                  builder: (_, __) {
                    final t = (_paused || !_started) ? 0.0 : _anim.value;
                    return CustomPaint(
                      painter: _WavePainter(t, _paused || !_started),
                      child: Center(
                        child: Transform.scale(
                          scale: (_paused || !_started) ? 1.0 : 1.0 + 0.07 * math.sin(t * 2 * math.pi),
                          child: Container(
                            width: 84,
                            height: 84,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: _paused ? const Color(0xFF91B8E8) : const Color(0xFFD64545),
                            ),
                            child: Stack(alignment: Alignment.center, children: [
                              Icon(Icons.mic_rounded, size: 46, color: _paused ? const Color(0xFF283C5F) : Colors.white),
                              if (_started && _paused)
                                const Positioned(
                                    right: 6,
                                    bottom: 6,
                                    child: Icon(Icons.pause_circle_filled_rounded, size: 26, color: Color(0xFF283C5F))),
                            ]),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
            const SizedBox(height: 4),
            Text(!_started ? tx('Kayda başla') : (_paused ? tx('Devam') : tx('Duraklat')),
                style: TextStyle(color: p.accent, fontWeight: FontWeight.w600)),
            // 1.25.105: kayıt adı (isteğe bağlı)
            if (widget.askName)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: TextField(
                  controller: _title,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: InputDecoration(
                    isDense: true,
                    hintText: tx('Kayıt adı (isteğe bağlı)'),
                    prefixIcon: const Icon(Icons.edit_outlined, size: 18),
                    border: const OutlineInputBorder(),
                  ),
                ),
              ),
          ],
        ],
      ),
      // sol altta küçük Vazgeç, sağ altta Kaydet
      actionsAlignment: MainAxisAlignment.spaceBetween,
      actions: [
        TextButton(
            onPressed: _cancel,
            style: TextButton.styleFrom(
                textStyle: const TextStyle(fontSize: 13), visualDensity: VisualDensity.compact),
            child: Text(tx('Vazgeç'))),
        if (_err == null)
          FilledButton.icon(
              onPressed: _started ? _finish : null, // 1.25.106: kayıt başlamadan Kaydet pasif
              icon: const Icon(Icons.check_rounded),
              label: Text(tx('Kaydet'))),
      ],
    );
  }
}

/// 1.25.102: Kayıtlı bir sesin ÜZERİNE devam: yeni parça kaydedilir, eskisiyle birleştirilip aynı dosya adıyla
/// yerine yazılır (aynı kayıt uzar). Birleştirme olmazsa eski kayıt aynen kalır, yeni parça ayrı kayıt olur.
/// Dönüş: true = birleşti; false = yeni parça ayrı kaydedilemedi/yok; ayrıca ayrı kalan parçanın adı [sepName]'e yazılır.
Future<({bool merged, String? separate})> appendVoice(BuildContext context, String name) async {
  final dir = await store.voiceDir();
  // mevcut süre: kayıtlı değilse (eski kayıt) dosyadan okunur; sayaç bu süreden devam eder
  var cur = voiceSecs(name);
  if (cur == 0) {
    cur = ((await AppsChannel.audioMs('${dir.path}/$name')) / 1000).round();
    if (cur > 0) voiceMetaSet(name, secs: cur);
  }
  if (!context.mounted) return (merged: false, separate: null);
  final nn = await recordVoice(context, startSec: cur, askName: false);
  if (nn == null) return (merged: false, separate: null);
  try {
    if (media.isVoice && media.nowId == name) await media.stop();
    final total = voiceSecs(nn); // yeni parçanın sayacı eski süreden başladığı için bu TOPLAM süredir
    final a = '${dir.path}/$name', b = '${dir.path}/$nn', tmp = '${dir.path}/tmp_$name';
    final ok = await AppsChannel.mergeAudio(a, b, tmp);
    final tf = File(tmp);
    if (ok && tf.existsSync() && tf.lengthSync() > 0) {
      await tf.rename(a); // aynı dosya adı: kayda bağlı her yer (not, ders, günlük) olduğu gibi kalır
      try {
        await File(b).delete();
      } catch (_) {}
      voiceMetaSet(name, secs: total > 0 ? total : null);
      _voiceMetaDel(nn);
      return (merged: true, separate: null);
    }
    try {
      if (tf.existsSync()) await tf.delete();
    } catch (_) {}
    // birleşmedi: ayrı kalan parçanın süresi yalnızca yeni kısım kadardır
    voiceMetaSet(nn, secs: (total - cur) > 0 ? total - cur : null);
    return (merged: false, separate: nn);
  } catch (_) {
    return (merged: false, separate: nn);
  }
}

/// Kayıt adından (v_<ms>.m4a) zamanı okur
int voiceMs(String name) {
  final m = RegExp(r'v_(\d+)').firstMatch(name);
  return m == null ? 0 : int.tryParse(m.group(1)!) ?? 0;
}

bool _isCur(String name) => media.isVoice && media.nowId == name;

Future<void> _toggleVoice(String name, String title) async {
  if (_isCur(name)) {
    media.toggle();
    return;
  }
  final dir = await store.voiceDir();
  await media.playVoice('${dir.path}/$name', name, title);
}

/// Sadece çal/durdur simgesi (yapılacaklar satırında kullanılır)
class VoicePlayButton extends StatelessWidget {
  final String name;
  final String title;
  const VoicePlayButton({super.key, required this.name, required this.title});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: media,
      builder: (context, _) {
        final on = _isCur(name) && media.playing;
        return IconButton(
          visualDensity: VisualDensity.compact,
          tooltip: on ? tx('Durdur') : tx('Dinle'),
          onPressed: () => _toggleVoice(name, title),
          icon: Icon(
              on ? Icons.pause_circle_filled_rounded : Icons.play_circle_fill_rounded,
              size: 28,
              color: Theme.of(context).colorScheme.primary),
        );
      },
    );
  }
}

/// Günlükteki bir ses kaydı satırı. 1.25.105: ad (varsa), tarih ve toplam süre; kalem düğmesiyle ad verilir / değiştirilir.
class VoiceTile extends StatefulWidget {
  final String name;
  final VoidCallback? onDelete;
  const VoiceTile({super.key, required this.name, this.onDelete});

  @override
  State<VoiceTile> createState() => _VoiceTileState();
}

class _VoiceTileState extends State<VoiceTile> {
  @override
  void initState() {
    super.initState();
    _fillDur();
  }

  /// Süresi kayıtlı olmayan eski kayıtlarda süre dosyadan bir kez okunup saklanır
  Future<void> _fillDur() async {
    if (voiceSecs(widget.name) > 0) return;
    try {
      final dir = await store.voiceDir();
      final s = ((await AppsChannel.audioMs('${dir.path}/${widget.name}')) / 1000).round();
      if (s > 0 && mounted) voiceMetaSet(widget.name, secs: s);
    } catch (_) {}
  }

  Future<void> _rename() async {
    final t = await askText(context, tx('Kayıt adı'),
        initial: voiceTitle(widget.name), label: tx('Ad'));
    if (t != null) voiceMetaSet(widget.name, title: t.trim());
  }

  @override
  Widget build(BuildContext context) {
    final p = palOf(context);
    final name = widget.name;
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final ms = voiceMs(name);
        final title = voiceTitle(name);
        final secs = voiceSecs(name);
        final date = ms > 0 ? dtLabel(ms) : '';
        final sub = [if (date.isNotEmpty) date, if (secs > 0) voiceDur(secs)].join(' • ');
        final label = title.isNotEmpty ? title : tx('Ses kaydı');
        return Container(
          margin: const EdgeInsets.only(bottom: 6),
          decoration: BoxDecoration(
            color: p.card,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: p.line),
          ),
          child: Row(
            children: [
              VoicePlayButton(name: name, title: title.isNotEmpty ? title : (date.isEmpty ? label : '$label • $date')),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(label, maxLines: 1, overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.w600)),
                  if (sub.isNotEmpty)
                    Text(sub, maxLines: 1, overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 12.5, color: p.soft)),
                ]),
              ),
              // kayda ad ver / adı değiştir
              IconButton(
                  visualDensity: VisualDensity.compact,
                  tooltip: tx('Ad ver'),
                  onPressed: _rename,
                  icon: Icon(Icons.edit_outlined, color: p.soft)),
              // 1.25.102: kaydın üzerine devam et (yeni kısım eskisinin sonuna eklenir; sayaç eski süreden başlar)
              IconButton(
                  visualDensity: VisualDensity.compact,
                  tooltip: tx('Kayda devam et'),
                  onPressed: () async {
                    final r = await appendVoice(context, name);
                    if (!context.mounted) return;
                    if (r.merged) {
                      ScaffoldMessenger.of(context)
                        ..hideCurrentSnackBar()
                        ..showSnackBar(SnackBar(content: Text(tx('Kayıt uzatıldı.'))));
                    } else if (r.separate != null) {
                      ScaffoldMessenger.of(context)
                        ..hideCurrentSnackBar()
                        ..showSnackBar(SnackBar(
                            content: Text(tx('Birleştirilemedi; yeni parça ayrı dosya olarak saklandı.'))));
                    }
                  },
                  icon: Icon(Icons.mic_none_rounded, color: p.soft)),
              if (widget.onDelete != null)
                IconButton(
                    visualDensity: VisualDensity.compact,
                    tooltip: tx('Sil'),
                    onPressed: widget.onDelete,
                    icon: Icon(Icons.delete_outline_rounded, color: p.soft)),
            ],
          ),
        );
      },
    );
  }
}

/// 1.25.105: Kayıt simgesinin etrafında halka halka yayılan ses dalgaları
class _WavePainter extends CustomPainter {
  final double t; // 0..1
  final bool paused;
  _WavePainter(this.t, this.paused);

  @override
  void paint(Canvas canvas, Size s) {
    final c = Offset(s.width / 2, s.height / 2);
    final base = 42.0, maxR = s.width / 2;
    if (paused) {
      canvas.drawCircle(
          c,
          base + 8,
          Paint()
            ..color = const Color(0xFF91B8E8).withOpacity(0.25)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 3);
      return;
    }
    for (var k = 0; k < 3; k++) {
      final f = (t + k / 3) % 1.0;
      final r = base + (maxR - base) * f;
      canvas.drawCircle(
          c,
          r,
          Paint()
            ..color = const Color(0xFFD64545).withOpacity((1 - f) * 0.45)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 3);
    }
  }

  @override
  bool shouldRepaint(covariant _WavePainter o) => o.t != t || o.paused != paused;
}
