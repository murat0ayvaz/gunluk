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
