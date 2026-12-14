import 'package:flutter/services.dart';

// ---------------------------------------------------------------
// TİTREŞİM: telefonun gerçek titreşim motoru (ana etkinlikteki 'vibrate' yöntemi).
// HapticFeedback sistemin "dokunma geri bildirimi" ayarına bağlıdır; MIUI'de kapalıysa
// hiç titremez. Bu yöntem süre ve şiddeti kendisi verir. Yöntem yoksa eskisine döner.
// ---------------------------------------------------------------
const _ch = MethodChannel('gunluk/widget');

/// [ms] süre, [amp] şiddet (1-255)
Future<void> buzz([int ms = 60, int amp = 180]) async {
  try {
    await _ch.invokeMethod<bool>('vibrate', {'ms': ms, 'amp': amp});
  } catch (_) {
    HapticFeedback.mediumImpact();
  }
}

/// 1.25.85: Uzun, tekrarlayan titreşim DALGASI (meditasyon / nefes).
/// Dalga telefonun titreşim servisinde çalışır; ekran kapansa ya da uygulama arka plana gitse
/// de kesilmez (Dart zamanlayıcıları ve animasyonlar ekran kapanınca durabilir, bu durmaz).
/// [timings]: ms cinsinden SIRAYLA bekle, titre, bekle, titre... (ilk eleman bekleme süresidir)
/// [amps]: her eleman için şiddet (0 = sessiz; titreme elemanlarında 1-255)
/// [repeat]: 0 = baştan sonsuz tekrar, -1 = tekrarlamadan bir kez
Future<void> buzzWave(List<int> timings, List<int> amps, {int repeat = 0}) async {
  try {
    await _ch.invokeMethod<bool>(
        'vibrateWave', {'t': timings, 'a': amps, 'r': repeat});
  } catch (_) {
    // eski yöntem yok: ilk titreşimi tek seferlik ver
    HapticFeedback.mediumImpact();
  }
}

/// Dalga titreşimini durdurur (duraklatma, bitiş, sayfadan çıkış)
Future<void> buzzStop() async {
  try {
    await _ch.invokeMethod<bool>('vibrateStop');
  } catch (_) {}
}
