import 'dart:ui' show DartPluginRegistrant;
import 'package:flutter/widgets.dart';
import 'package:flutter/services.dart';
import 'data.dart';
import 'weather.dart';
import 'widget.dart';

// ---------------------------------------------------------------
// WIDGET HAVA YENİLEMESİ (uygulama kapalıyken)
//  Android tarafı (GwWx "gw.tick" alarmı, yarım saatte bir) kısa ömürlü bir arka plan motoru
//  açıp bu işlevi çalıştırır. Hava verisi alınır, yalnız hava alanları widget verisine
//  eklenir ("wxmerge") ve motor kapatılır. Dosyaya hiçbir şey yazılmaz (store.bgMode).
// ---------------------------------------------------------------
@pragma('vm:entry-point')
Future<void> wxBg() async {
  WidgetsFlutterBinding.ensureInitialized();
  DartPluginRegistrant.ensureInitialized();
  const ch = MethodChannel('gunluk/widget');
  try {
    store.bgMode = true;
    await store.init().timeout(const Duration(seconds: 8));
    await weather.refreshQuiet();
    if (weather.data != null && weather.updatedAt != null) {
      await ch.invokeMethod('wxmerge', {'json': widgetSvc.buildJson()});
    }
  } catch (_) {}
  try {
    await ch.invokeMethod('done');
  } catch (_) {}
}
