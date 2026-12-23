import 'dart:ui' show DartPluginRegistrant;
import 'package:flutter/widgets.dart';
import 'package:flutter/services.dart';
import 'data.dart';
import 'prayer.dart';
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
  // 1.25.90: sonuç (ok / hata metni) Android tarafına iletilir; ayarlarda "son arka plan yenileme" olarak gösterilir.
  var res = 'ok';
  try {
    // 1.25.94: her aşamada Android tarafına haber verilir; yarım kalırsa ayarlardaki satır nerede kaldığını söyler
    Future<void> st(String s) async {
      try {
        await ch.invokeMethod('stage', {'s': s});
      } catch (_) {}
    }

    await st('motor açıldı');
    store.bgMode = true;
    await store.init().timeout(const Duration(seconds: 15));
    await st('veri okundu');
    await weather.refreshQuiet();
    await st('hava çekildi');
    // 1.25.91: arka plan motorunda namaz vakitleri yüklü değildi; gece/gündüz hesabı 06-20 yedeğine düşüp kışın
    // akşam 17'de bile "gündüz" gösteriyordu. Bugünün kayıtlı vakitleri (ağsız) okunur.
    // Kayıt dünden kalsa bile vakitler günde ~1 dk kayar; 06-20 yedeğinden çok daha doğrudur.
    try {
      final c = store.prayCache;
      if (c['t'] is List && (c['t'] as List).length == 6 && prayer.times == null) {
        prayer.times = [for (final x in c['t'] as List) '$x'];
      }
    } catch (_) {}
    if (weather.data != null && weather.updatedAt != null) {
      await ch.invokeMethod('wxmerge', {'json': widgetSvc.buildJson()});
    } else {
      res = 'veri yok (konum/ağ?)';
    }
  } catch (e) {
    res = 'hata: ${e.toString().split('\n').first}';
  }
  try {
    await ch.invokeMethod('done', {'res': res});
  } catch (_) {}
}
