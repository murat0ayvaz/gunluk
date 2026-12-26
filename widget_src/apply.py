# Ana ekran aracını (widget) Android projesine ekler. build.yml'den çalıştırılır:
#   python3 widget_src/apply.py
# Yaptıkları: Kotlin sağlayıcı + yerleşim + simgeler kopyalanır, AndroidManifest'e alıcı eklenir,
# MainActivity'ye "gunluk/widget" kanalı ve araçtan gelen isteği okuyan kod eklenir.
import os
import re
import shutil

HERE = os.path.dirname(os.path.abspath(__file__))
RES = 'android/app/src/main/res'

main_kt = None
for root, _, files in os.walk('android/app/src/main'):
    if 'MainActivity.kt' in files:
        main_kt = os.path.join(root, 'MainActivity.kt')
        break
if main_kt is None:
    raise SystemExit('HATA: MainActivity.kt bulunamadi')
t = open(main_kt, encoding='utf-8').read()
pk = re.search(r'^package\s+([\w.]+)', t, re.M).group(1)
kt_dir = os.path.dirname(main_kt)

# 1) Kotlin sağlayıcı
for fn in sorted(os.listdir(HERE)):
    if fn.endswith('.kt'):
        src = open(os.path.join(HERE, fn), encoding='utf-8').read().replace('__PK__', pk)
        open(os.path.join(kt_dir, fn), 'w', encoding='utf-8').write(src)

# 2) Kaynaklar
def put(fn, sub):
    d = os.path.join(RES, sub)
    os.makedirs(d, exist_ok=True)
    shutil.copy(os.path.join(HERE, fn), os.path.join(d, fn))

put('gunluk_widget.xml', 'layout')
put('gunluk_widget_info.xml', 'xml')
put('gunluk_widget_bg.xml', 'drawable')
for fn in sorted(os.listdir(HERE)):
    if fn.endswith('.png') and fn.startswith('gw_'):
        put(fn, 'drawable-nodpi')
        continue
    if not fn.endswith('.xml'):
        continue
    if fn.startswith('gwl_'):
        put(fn, 'layout')
    elif fn.startswith('gwi_'):
        put(fn, 'xml')
    elif fn.startswith('gw_'):
        put(fn, 'drawable')

# Kaynak küçültücü (shrinkResources) bu kaynakları getIdentifier ile kullandığımız için silmesin
os.makedirs(os.path.join(RES, 'raw'), exist_ok=True)
open(os.path.join(RES, 'raw', 'gw_keep.xml'), 'w', encoding='utf-8').write(
    '<?xml version="1.0" encoding="utf-8"?>\n'
    '<resources xmlns:tools="http://schemas.android.com/tools"\n'
    '    tools:keep="@layout/gunluk_widget,@layout/gwl_*,@xml/gunluk_widget_info,@xml/gwi_*,@drawable/gw_*,@drawable/gunluk_widget_bg" />\n')

# 3) Manifest: alıcı
m = 'android/app/src/main/AndroidManifest.xml'
s = open(m, encoding='utf-8').read()
if 'GwMedia' not in s:
    def rec(cls, label, info):
        return (
            '        <receiver android:name=".%s" android:exported="true" android:label="%s">\n'
            '            <intent-filter>\n'
            '                <action android:name="android.appwidget.action.APPWIDGET_UPDATE" />\n'
            '            </intent-filter>\n'
            '            <meta-data android:name="android.appwidget.provider" android:resource="@xml/%s" />\n'
            '        </receiver>\n') % (cls, label, info)
    rcv = (rec('GwMedia', 'Daily Routine · Medya', 'gwi_media')
           + rec('GwRoutine', 'Daily Routine · Rutinler', 'gwi_list')
           + rec('GwTodo', 'Daily Routine · Yapılacaklar', 'gwi_list')
           + rec('GwWx', 'Daily Routine · Hava ve namaz', 'gwi_wx')
           + rec('GwWeather', 'Daily Routine · Hava durumu', 'gwi_weather')
           + rec('GwPrayer', 'Daily Routine · İmsakiye', 'gwi_pray')
           + '        <service android:name=".GwListService" android:exported="false" android:permission="android.permission.BIND_REMOTEVIEWS" />\n')
    s = s.replace('</application>', rcv + '    </application>', 1)
    open(m, 'w', encoding='utf-8').write(s)

# 3a) 1.25.94: namaz geri sayım bildirimi alıcısı
s = open(m, encoding='utf-8').read()
if 'GwNotif' not in s:
    s = s.replace('</application>', '        <receiver android:name=".GwNotif" android:exported="false" />\n    </application>', 1)
    open(m, 'w', encoding='utf-8').write(s)

# 3b) Ana etkinlik küçük pencereyi (resim içinde resim) desteklesin
s = open(m, encoding='utf-8').read()
if 'supportsPictureInPicture' not in s:
    s = s.replace('<activity', '<activity android:supportsPictureInPicture="true"', 1)
    open(m, 'w', encoding='utf-8').write(s)

# 4) MainActivity: kanal + araçtan gelen istek
if 'gunluk/widget' not in t:
    if 'import android.os.Bundle' not in t:
        t = t.replace('import android.content.Intent\n', 'import android.content.Context\nimport android.content.Intent\nimport android.os.Bundle\n', 1)
    members = (
        '    companion object {\n'
        '        var pending: String? = null\n'
        '        var pipChannel: MethodChannel? = null\n'
        '        var pipWanted = false\n'
        '    }\n\n'
        '    // TV: Ana ekran tuşuna basınca küçük pencereye (resim içinde resim) geç\n'
        '    override fun onUserLeaveHint() {\n'
        '        super.onUserLeaveHint()\n'
        '        if (pipWanted) enterPip()\n'
        '    }\n\n'
        '    private fun enterPip(): Boolean {\n'
        '        if (Build.VERSION.SDK_INT < 26) return false\n'
        '        return try {\n'
        '            val b = android.app.PictureInPictureParams.Builder().setAspectRatio(android.util.Rational(16, 9))\n'
        '            if (Build.VERSION.SDK_INT >= 31) b.setSeamlessResizeEnabled(true)\n'
        '            enterPictureInPictureMode(b.build())\n'
        '        } catch (e: Exception) {\n'
        '            false\n'
        '        }\n'
        '    }\n\n'
        '    override fun onPictureInPictureModeChanged(isInPictureInPictureMode: Boolean, newConfig: android.content.res.Configuration) {\n'
        '        super.onPictureInPictureModeChanged(isInPictureInPictureMode, newConfig)\n'
        '        try {\n'
        '            pipChannel?.invokeMethod("pip", isInPictureInPictureMode)\n'
        '        } catch (e: Exception) {\n'
        '        }\n'
        '    }\n\n'
        '    override fun onCreate(savedInstanceState: Bundle?) {\n'
        '        super.onCreate(savedInstanceState)\n'
        '        makeSilentChannel()\n'
        '        readWidgetIntent(intent)\n'
        '    }\n\n'
        '    // Medya bildirimi kanalı: sessiz, titreşimsiz (lib/media.dart aynı kimliği kullanır)\n'
        '    private fun makeSilentChannel() {\n'
        '        if (Build.VERSION.SDK_INT >= 26) {\n'
        '            try {\n'
        '                val nm = getSystemService(Context.NOTIFICATION_SERVICE) as android.app.NotificationManager\n'
        '                val ch = android.app.NotificationChannel("com.example.gunluk.audio3", "Daily Routine müzik", android.app.NotificationManager.IMPORTANCE_LOW)\n'
        '                ch.setSound(null, null)\n'
        '                ch.enableVibration(false)\n'
        '                ch.setShowBadge(false)\n'
        '                nm.createNotificationChannel(ch)\n'
        '            } catch (e: Exception) {\n'
        '            }\n'
        '        }\n'
        '    }\n\n'
        '    override fun onNewIntent(intent: Intent) {\n'
        '        super.onNewIntent(intent)\n'
        '        readWidgetIntent(intent)\n'
        '    }\n\n'
        '    private fun readWidgetIntent(i: Intent?) {\n'
        '        // 1.25.103: telefon ana ekran kısayolundan gelen bağlantı (Dart takeLink ile alır)\n'
        '        val gl = i?.getStringExtra("glink")\n'
        '        if (gl != null) pendingLink = gl\n'
        '        val a = i?.getStringExtra("widget_action")\n'
        '        if (a != null) {\n'
        '            pending = a\n'
        '            i?.removeExtra("widget_action")\n'
        '        }\n'
        '    }\n\n')
    t = t.replace('class MainActivity : AudioServiceActivity() {\n',
                  'class MainActivity : AudioServiceActivity() {\n' + members, 1)
    chan = (
        '        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "gunluk/widget").setMethodCallHandler { call, result ->\n'
        '            when (call.method) {\n'
        '                "update" -> {\n'
        '                    val json = call.argument<String>("json")\n'
        '                    if (json != null) {\n'
        '                        getSharedPreferences("gunluk_widget", Context.MODE_PRIVATE).edit().putString("data", json).apply()\n'
        '                        GunlukWidget.refresh(this)\n'
        '                    }\n'
        '                    result.success(true)\n'
        '                }\n'
        '                "pnSet" -> {\n'
        '                    var ok = false\n'
        '                    try {\n'
        '                        GwNotif.set(this, call.argument<String>("json") ?: "[]")\n'
        '                        ok = true\n'
        '                    } catch (e: Throwable) {\n'
        '                    }\n'
        '                    result.success(ok)\n'
        '                }\n'
        '                "wxnow" -> {\n'
        '                    try {\n'
        '                        GwWx.bgRefresh(applicationContext, null, true)\n'
        '                    } catch (e: Throwable) {\n'
        '                    }\n'
        '                    result.success(true)\n'
        '                }\n'
        '                "status" -> {\n'
        '                    var n = 0\n'
        '                    var placed = 0\n'
        '                    try {\n'
        '                        val mgr = android.appwidget.AppWidgetManager.getInstance(this)\n'
        '                        for (pi in mgr.installedProviders) {\n'
        '                            if (pi.provider.packageName == packageName) n++\n'
        '                        }\n'
        '                        for (cls in arrayOf<Class<*>>(GunlukWidget::class.java, GwMedia::class.java, GwRoutine::class.java, GwTodo::class.java, GwWx::class.java, GwWeather::class.java, GwPrayer::class.java)) {\n'
        '                            placed += mgr.getAppWidgetIds(android.content.ComponentName(this, cls)).size\n'
        '                        }\n'
        '                    } catch (e: Exception) {\n'
        '                    }\n'
        '                    val wsp = getSharedPreferences("gunluk_widget", Context.MODE_PRIVATE)\n'
        '                    var exact = true\n'
        '                    try {\n'
        '                        if (Build.VERSION.SDK_INT >= 31) exact = (getSystemService(Context.ALARM_SERVICE) as android.app.AlarmManager).canScheduleExactAlarms()\n'
        '                    } catch (e: Exception) {\n'
        '                    }\n'
        '                    result.success(mapOf("providers" to n, "placed" to placed, "bgAt" to wsp.getLong("wx_bg_at", 0L), "bgRes" to (wsp.getString("wx_bg_res", "") ?: ""), "exact" to exact))\n'
        '                }\n'
        '                "pin" -> {\n'
        '                    var ok = false\n'
        '                    try {\n'
        '                        if (Build.VERSION.SDK_INT >= 26) {\n'
        '                            val mgr = android.appwidget.AppWidgetManager.getInstance(this)\n'
        '                            if (mgr.isRequestPinAppWidgetSupported) {\n'
        '                                val kind = call.argument<String>("kind") ?: "all"\n'
        '                                val cls: Class<*> = when (kind) {\n'
        '                                    "media" -> GwMedia::class.java\n'
        '                                    "list" -> GwRoutine::class.java\n'
        '                                    "todo" -> GwTodo::class.java\n'
        '                                    "wx" -> GwWx::class.java\n'
        '                                    "weather" -> GwWeather::class.java\n'
        '                                    "pray" -> GwPrayer::class.java\n'
        '                                    else -> GunlukWidget::class.java\n'
        '                                }\n'
        '                                ok = mgr.requestPinAppWidget(android.content.ComponentName(this, cls), null, null)\n'
        '                            }\n'
        '                        }\n'
        '                    } catch (e: Exception) {\n'
        '                    }\n'
        '                    result.success(ok)\n'
        '                }\n'
        '                "vibrate" -> {\n'
        '                    try {\n'
        '                        val ms = (call.argument<Int>("ms") ?: 60).toLong()\n'
        '                        val amp = call.argument<Int>("amp") ?: 180\n'
        '                        val vib: android.os.Vibrator = if (android.os.Build.VERSION.SDK_INT >= 31) {\n'
        '                            (getSystemService(Context.VIBRATOR_MANAGER_SERVICE) as android.os.VibratorManager).defaultVibrator\n'
        '                        } else {\n'
        '                            @Suppress("DEPRECATION")\n'
        '                            (getSystemService(Context.VIBRATOR_SERVICE) as android.os.Vibrator)\n'
        '                        }\n'
        '                        if (android.os.Build.VERSION.SDK_INT >= 26) {\n'
        '                            val eff = android.os.VibrationEffect.createOneShot(ms, if (amp in 1..255) amp else android.os.VibrationEffect.DEFAULT_AMPLITUDE)\n'
        '                            val att = android.media.AudioAttributes.Builder().setUsage(android.media.AudioAttributes.USAGE_ALARM).setContentType(android.media.AudioAttributes.CONTENT_TYPE_SONIFICATION).build()\n'
        '                            @Suppress("DEPRECATION")\n'
        '                            vib.vibrate(eff, att)\n'
        '                        } else {\n'
        '                            @Suppress("DEPRECATION")\n'
        '                            vib.vibrate(ms)\n'
        '                        }\n'
        '                    } catch (e: Exception) {\n'
        '                    }\n'
        '                    result.success(true)\n'
        '                }\n'
        '                "vibrateWave" -> {\n'
        '                    // 1.25.85: tekrarlayan titreşim dalgası (ekran kapalıyken de sürer; alarm kullanımı)\n'
        '                    try {\n'
        '                        val tl = call.argument<List<Int>>("t") ?: listOf<Int>()\n'
        '                        val al = call.argument<List<Int>>("a") ?: listOf<Int>()\n'
        '                        val rp = call.argument<Int>("r") ?: 0\n'
        '                        val vib: android.os.Vibrator = if (android.os.Build.VERSION.SDK_INT >= 31) {\n'
        '                            (getSystemService(Context.VIBRATOR_MANAGER_SERVICE) as android.os.VibratorManager).defaultVibrator\n'
        '                        } else {\n'
        '                            @Suppress("DEPRECATION")\n'
        '                            (getSystemService(Context.VIBRATOR_SERVICE) as android.os.Vibrator)\n'
        '                        }\n'
        '                        if (tl.isNotEmpty() && android.os.Build.VERSION.SDK_INT >= 26) {\n'
        '                            val tArr = LongArray(tl.size) { tl[it].toLong() }\n'
        '                            val aArr = IntArray(tl.size) { if (it < al.size) al[it] else 0 }\n'
        '                            val eff = if (vib.hasAmplitudeControl()) android.os.VibrationEffect.createWaveform(tArr, aArr, rp) else android.os.VibrationEffect.createWaveform(tArr, rp)\n'
        '                            val att = android.media.AudioAttributes.Builder().setUsage(android.media.AudioAttributes.USAGE_ALARM).setContentType(android.media.AudioAttributes.CONTENT_TYPE_SONIFICATION).build()\n'
        '                            @Suppress("DEPRECATION")\n'
        '                            vib.vibrate(eff, att)\n'
        '                        }\n'
        '                    } catch (e: Exception) {\n'
        '                    }\n'
        '                    result.success(true)\n'
        '                }\n'
        '                "vibrateStop" -> {\n'
        '                    try {\n'
        '                        val vib: android.os.Vibrator = if (android.os.Build.VERSION.SDK_INT >= 31) {\n'
        '                            (getSystemService(Context.VIBRATOR_MANAGER_SERVICE) as android.os.VibratorManager).defaultVibrator\n'
        '                        } else {\n'
        '                            @Suppress("DEPRECATION")\n'
        '                            (getSystemService(Context.VIBRATOR_SERVICE) as android.os.Vibrator)\n'
        '                        }\n'
        '                        vib.cancel()\n'
        '                    } catch (e: Exception) {\n'
        '                    }\n'
        '                    result.success(true)\n'
        '                }\n'
        '                "toBack" -> {\n'
        '                    // 1.25.85: widget oynat düğmesi: çalma başlayınca uygulama ekranı arkaya gider\n'
        '                    try {\n'
        '                        moveTaskToBack(true)\n'
        '                    } catch (e: Exception) {\n'
        '                    }\n'
        '                    result.success(true)\n'
        '                }\n'
        '                "take" -> {\n'
        '                    val a = pending\n'
        '                    pending = null\n'
        '                    result.success(a)\n'
        '                }\n'
        '                else -> result.notImplemented()\n'
        '            }\n'
        '        }\n'
        '        val pc = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "gunluk/pip")\n'
        '        pipChannel = pc\n'
        '        pc.setMethodCallHandler { call, result ->\n'
        '            when (call.method) {\n'
        '                "want" -> {\n'
        '                    pipWanted = call.argument<Boolean>("on") ?: false\n'
        '                    result.success(true)\n'
        '                }\n'
        '                "enter" -> result.success(enterPip())\n'
        '                else -> result.notImplemented()\n'
        '            }\n'
        '        }\n')
    key = '        super.configureFlutterEngine(flutterEngine)\n'
    if key not in t:
        raise SystemExit('HATA: configureFlutterEngine bulunamadi')
    t = t.replace(key, key + chan, 1)
    if 'import android.os.Bundle' not in t or 'GunlukWidget.refresh' not in t:
        raise SystemExit('HATA: MainActivity yamasi uygulanamadi')
    open(main_kt, 'w', encoding='utf-8').write(t)

print('Widget eklendi:', main_kt, pk)
print(t)
