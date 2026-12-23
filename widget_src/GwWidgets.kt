package __PK__

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.os.Build
import android.os.SystemClock
import android.os.Bundle
import java.util.Calendar
import android.view.KeyEvent
import android.view.View
import android.widget.RemoteViews
import android.widget.RemoteViewsService

// Ek ana ekran araçları: Medya, Rutin ve yapılacaklar (kaydırılabilir liste), Hava ve imsak, Bildirimler.
// Veriyi uygulama "gunluk_widget" tercihlerine yazar (GunlukWidget.refresh hepsini yeniler).

class GwMedia : AppWidgetProvider() {
    override fun onUpdate(context: Context, mgr: AppWidgetManager, ids: IntArray) {
        for (id in ids) mgr.updateAppWidget(id, build(context, GwPager.widthOf(context, mgr, id)))
    }

    override fun onAppWidgetOptionsChanged(context: Context, mgr: AppWidgetManager, id: Int, newOptions: Bundle?) {
        mgr.updateAppWidget(id, build(context, GwPager.widthOf(context, mgr, id)))
    }

    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action == GwPager.ACTION) {
            GwPager.apply(context, intent)
            GunlukWidget.refresh(context)
        } else {
            super.onReceive(context, intent)
        }
    }

    companion object {
        // Favori kutuları: sayfa sayfa (oklarla) kayar
        fun tiles(ctx: Context, rv: RemoteViews, d: org.json.JSONObject, kind: String, pre: String, arrows: String, n: Int, dark: Boolean, sfx: String, playingId: String, code: Int) {
            val g = GunlukWidget
            val arr = d.optJSONArray(if (kind == "radio") "rfav" else "tfav")
            val total = arr?.length() ?: 0
            val off = GwPager.offset(ctx, pre, total, n)
            GwPager.setTotal(ctx, pre, total)
            val icon = if (kind == "radio") "\uD83D\uDCFB" else "\uD83D\uDCFA"
            for (i in 1..2) {
                val id = pre + i
                val idx = off + i - 1
                if (i > n || arr == null || idx >= total) {
                    rv.setViewVisibility(g.rid(ctx, id), if (i > n) View.GONE else View.INVISIBLE)
                    if (i <= n) {
                        rv.setTextViewText(g.rid(ctx, id), "")
                        g.setBg(ctx, rv, id, "gw_card" + sfx)
                    }
                    continue
                }
                val fav = arr.optJSONArray(idx)
                val fid = fav?.optString(0) ?: ""
                val name = fav?.optString(1) ?: ""
                val active = fid.isNotEmpty() && fid == playingId
                g.txt(ctx, rv, id, name, g.ink(dark))
                g.setBg(ctx, rv, id, if (active) "gw_t_blue" + sfx else "gw_card" + sfx)
                rv.setViewVisibility(g.rid(ctx, id), View.VISIBLE)
                rv.setOnClickPendingIntent(g.rid(ctx, id), g.launchPi(ctx, (if (kind == "radio") "bg:" else "") + kind + ":" + fid, code + i))
            }
            GwPager.arrows(ctx, rv, arrows + "_prev", arrows + "_next", off, total, n, g.soft(dark))
            rv.setOnClickPendingIntent(g.rid(ctx, arrows + "_prev"), GwPager.pi(ctx, GwMedia::class.java, pre, -1, n, code + 20))
            rv.setOnClickPendingIntent(g.rid(ctx, arrows + "_next"), GwPager.pi(ctx, GwMedia::class.java, pre, 1, n, code + 21))
        }

        fun build(ctx: Context, wDp: Int = 300): RemoteViews {
            val g = GunlukWidget
            val rv = RemoteViews(ctx.packageName, ctx.resources.getIdentifier("gwl_media", "layout", ctx.packageName))
            val d = g.loadData(ctx)
            val dark = d.optBoolean("dark", false)
            val sfx = if (dark) "_d" else "_l"
            g.setBg(ctx, rv, "gw_root", "gw_g_media" + sfx)
            val mkind = d.optString("mkind", "")
            val playing = d.optBoolean("mplay", false)
            val mid = d.optString("mid", "")
            // 1.25.65: her sayfada 2 radyo ve 2 TV kanalı, sabit boyutlu kutular; oklarla sayfalanır
            val n = 2
            g.txt(ctx, rv, "gw_rf_h", "\uD83D\uDCFB", g.soft(dark))
            g.txt(ctx, rv, "gw_tf_h", "\uD83D\uDCFA", g.soft(dark))
            // Üst satır: çalan yayın ve oynat/duraklat (hiçbir şey çalmıyorsa son radyo)
            val act = d.optBoolean("ractive", false)
            val rname = d.optString("rname", "")
            g.txt(ctx, rv, "gw_np_s", if (act) d.optString("mt_now", "Çalıyor") else d.optString("mt_last", "Son çalan"), g.soft(dark))
            g.txt(ctx, rv, "gw_np_t", if (rname.isNotEmpty()) rname else d.optString("mt_radio", "Radyo"), g.ink(dark))
            val npb = g.rid(ctx, "gw_np_b")
            // 1.25.94: yuvarlak oynat/duraklat düğmesi (kendi renkleri var; renk filtresi uygulanmaz)
            rv.setImageViewResource(npb, g.rdraw(ctx, if (act && d.optBoolean("rplaying", false)) "gw_pb_pause" else "gw_pb_play"))
            val npPi = if (act) g.mediaPi(ctx, KeyEvent.KEYCODE_MEDIA_PLAY_PAUSE) else g.launchPi(ctx, "bg:radio", 31)
            rv.setOnClickPendingIntent(npb, npPi)
            rv.setOnClickPendingIntent(g.rid(ctx, "gw_np"), npPi)
            tiles(ctx, rv, d, "radio", "gw_rf", "gw_rfa", n, dark, sfx, if (mkind == "radio") mid else "", 200)
            tiles(ctx, rv, d, "tv", "gw_tf", "gw_tfa", n, dark, sfx, d.optString("tvid", ""), 300)
            val kinds = arrayOf("podcast", "music")
            val icons = arrayOf("\uD83C\uDF99\uFE0F ", "\uD83C\uDFB5 ")
            for (i in 0 until 2) {
                val k = kinds[i]
                g.setBg(ctx, rv, "gw_m_" + k, "gw_card" + sfx)
                val label = d.optString("mt_" + k, k)
                val epi = d.optString("m_" + k, "")
                val activeNow = mkind == k && epi.isNotEmpty()
                g.txt(ctx, rv, "gw_m_" + k + "_t", icons[i] + (if (activeNow) epi else label), g.ink(dark))
                g.vis(ctx, rv, "gw_m_" + k + "_s", false)
                val btn = g.rid(ctx, "gw_m_" + k + "_b")
                val activeThis = mkind == k
                rv.setImageViewResource(btn, g.rdraw(ctx, if (activeThis && playing) "gw_pb_pause" else "gw_pb_play"))
                val pi = if (activeThis) g.mediaPi(ctx, KeyEvent.KEYCODE_MEDIA_PLAY_PAUSE) else g.launchPi(ctx, "bg:" + k, 32 + i)
                rv.setOnClickPendingIntent(btn, pi)
                rv.setOnClickPendingIntent(g.rid(ctx, "gw_m_" + k), pi)
            }
            return rv
        }
    }
}

/// Oklarla sayfa kaydırma: widget'lar gerçek yatay kaydırmayı desteklemez
object GwPager {
    const val ACTION = "gw.page"

    private fun prefs(ctx: Context) = ctx.getSharedPreferences("gunluk_widget_ui", Context.MODE_PRIVATE)

    fun widthOf(ctx: Context, mgr: AppWidgetManager, id: Int): Int {
        return try {
            mgr.getAppWidgetOptions(id).getInt(AppWidgetManager.OPTION_APPWIDGET_MIN_WIDTH, 300)
        } catch (e: Exception) {
            300
        }
    }

    fun heightOf(ctx: Context, mgr: AppWidgetManager, id: Int): Int {
        return try {
            mgr.getAppWidgetOptions(id).getInt(AppWidgetManager.OPTION_APPWIDGET_MIN_HEIGHT, 220)
        } catch (e: Exception) {
            220
        }
    }

    /// Genişliğe göre kaç hücre sığar (iki yandaki ok alanı ve kenar boşluğu düşülür)
    fun cells(wDp: Int, cellDp: Int, reserved: Int, min: Int, max: Int): Int {
        val n = (wDp - reserved - 16) / cellDp
        return if (n < min) min else if (n > max) max else n
    }

    /// Bu kadar süre dokunulmazsa şeritler başa döner (15 sn)
    private const val IDLE_MS = 15000L

    fun offset(ctx: Context, key: String, total: Int, n: Int): Int {
        val pr = prefs(ctx)
        val ts = pr.getLong("ts_" + key, 0L)
        if (ts > 0L && System.currentTimeMillis() - ts > IDLE_MS) {
            pr.edit().putInt("off_" + key, 0).putLong("ts_" + key, 0L).apply()
            return 0
        }
        var o = pr.getInt("off_" + key, 0)
        val maxO = if (total > n) total - n else 0
        if (o > maxO) o = maxO
        if (o < 0) o = 0
        return o
    }

    fun setTotal(ctx: Context, key: String, total: Int) {
        prefs(ctx).edit().putInt("tot_" + key, total).apply()
    }

    /// Bir dokunuşta kaç hücre kayar (sayfa atlamak yerine 2-3 hücre: akıcı his)
    fun step(n: Int): Int = if (n >= 6) 3 else if (n >= 4) 2 else 1

    fun apply(ctx: Context, intent: Intent) {
        val k = intent.getStringExtra("k") ?: return
        val dd = intent.getIntExtra("d", 1)
        val n = intent.getIntExtra("n", 4)
        val tot = prefs(ctx).getInt("tot_" + k, 0)
        val maxO = if (tot > n) tot - n else 0
        val cur = prefs(ctx).getInt("off_" + k, 0)
        var o = cur + dd * step(n)
        if (o > maxO) o = maxO
        if (o < 0) o = 0
        val now = System.currentTimeMillis()
        prefs(ctx).edit().putInt("off_" + k, o).putLong("ts_" + k, now).apply()
        // ~15 sn sonra widget'ı yenile: şeritler başa (Şimdi'ye) dönsün
        try {
            val am = ctx.getSystemService(Context.ALARM_SERVICE) as android.app.AlarmManager
            val ii = Intent(ctx, GwWx::class.java)
            ii.action = "gw.idle"
            val pi = PendingIntent.getBroadcast(ctx, 900, ii,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE)
            val at = now + IDLE_MS + 500L
            try {
                // Kesin zamanlı alarm izni varsa ~15 sn'de tam yenilenir
                am.setExactAndAllowWhileIdle(android.app.AlarmManager.RTC, at, pi)
            } catch (e: SecurityException) {
                am.set(android.app.AlarmManager.RTC, at, pi)
            }
        } catch (e: Exception) {
        }
    }

    /// Okları gösterir; baştaki/sondaki ok sönük olur
    fun arrows(ctx: Context, rv: RemoteViews, prev: String, next: String, off: Int, total: Int, n: Int, on: Int) {
        val g = GunlukWidget
        val show = total > n
        rv.setViewVisibility(g.rid(ctx, prev), if (show) View.VISIBLE else View.GONE)
        rv.setViewVisibility(g.rid(ctx, next), if (show) View.VISIBLE else View.GONE)
        val dim = (on and 0x00FFFFFF) or 0x55000000
        rv.setTextColor(g.rid(ctx, prev), if (off <= 0) dim else on)
        rv.setTextColor(g.rid(ctx, next), if (off >= total - n) dim else on)
    }

    fun pi(ctx: Context, cls: Class<*>, key: String, delta: Int, n: Int, code: Int): PendingIntent {
        val i = Intent(ctx, cls)
        i.action = ACTION
        i.putExtra("k", key)
        i.putExtra("d", delta)
        i.putExtra("n", n)
        return PendingIntent.getBroadcast(ctx, code + (if (cls == GwWx::class.java) 400 else 0), i,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE)
    }
}

open class GwRoutine : AppWidgetProvider() {
    /// 0: yalnız Rutinler, 1: yalnız Yapılacaklar
    open val mode: Int = 0

    override fun onUpdate(context: Context, mgr: AppWidgetManager, ids: IntArray) {
        for (id in ids) mgr.updateAppWidget(id, build(context, mode))
        mgr.notifyAppWidgetViewDataChanged(ids, GunlukWidget.rid(context, "gw_list"))
    }

    companion object {
        fun build(ctx: Context, mode: Int = 0): RemoteViews {
            val g = GunlukWidget
            val rv = RemoteViews(ctx.packageName, ctx.resources.getIdentifier("gwl_list", "layout", ctx.packageName))
            val d = g.loadData(ctx)
            val dark = d.optBoolean("dark", false)
            g.setBg(ctx, rv, "gw_root", "gw_g_rt" + (if (dark) "_d" else "_l"))
            val svc = Intent(ctx, GwListService::class.java)
            svc.putExtra("m", mode)
            svc.data = android.net.Uri.parse("gw://list/" + mode)
            rv.setRemoteAdapter(g.rid(ctx, "gw_list"), svc)
            val i = Intent(ctx, MainActivity::class.java)
            i.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP)
            i.putExtra("widget_action", "open")
            val flags = PendingIntent.FLAG_UPDATE_CURRENT or (if (Build.VERSION.SDK_INT >= 31) PendingIntent.FLAG_MUTABLE else 0)
            rv.setPendingIntentTemplate(g.rid(ctx, "gw_list"), PendingIntent.getActivity(ctx, 40 + mode, i, flags))
            return rv
        }
    }
}

/** Yalnız Yapılacaklar aracı */
class GwTodo : GwRoutine() {
    override val mode: Int = 1
}

class GwListService : RemoteViewsService() {
    override fun onGetViewFactory(intent: Intent): RemoteViewsFactory = GwListFactory(applicationContext, intent.getIntExtra("m", 0))
}

class GwListFactory(private val ctx: Context, private val mode: Int = 0) : RemoteViewsService.RemoteViewsFactory {
    private val kinds = ArrayList<String>()
    private val texts = ArrayList<String>()
    private val done = ArrayList<Boolean>()
    private val acts = ArrayList<String>()
    private var dark = false

    private fun load() {
        kinds.clear()
        texts.clear()
        done.clear()
        acts.clear()
        val d = GunlukWidget.loadData(ctx)
        dark = d.optBoolean("dark", false)
        val arr = d.optJSONArray(if (mode == 1) "tl" else "rl") ?: return
        for (k in 0 until arr.length()) {
            val a = arr.optJSONArray(k) ?: continue
            kinds.add(a.optString(0))
            texts.add(a.optString(1))
            done.add(a.optBoolean(2, false))
            // Rutinler aracı Rutinler sayfasını, Yapılacaklar aracı Notlar'ı açar
            acts.add(if (mode == 1) "page:todotool" else "page:routinetool")
        }
    }

    override fun onCreate() {
        load()
    }

    override fun onDataSetChanged() {
        load()
    }

    override fun onDestroy() {
    }

    override fun getCount(): Int = kinds.size

    override fun getViewAt(position: Int): RemoteViews {
        val g = GunlukWidget
        if (position < 0 || position >= kinds.size) return RemoteViews(ctx.packageName, ctx.resources.getIdentifier("gwl_item", "layout", ctx.packageName))
        val head = kinds[position] == "h"
        val lay = ctx.resources.getIdentifier(if (head) "gwl_item_head" else "gwl_item", "layout", ctx.packageName)
        val rv = RemoteViews(ctx.packageName, lay)
        val id = g.rid(ctx, if (head) "gw_ith" else "gw_it")
        if (head) {
            rv.setTextViewText(id, texts[position])
            rv.setTextColor(id, g.ink(dark))
        } else {
            val ok = done[position]
            rv.setTextViewText(id, (if (ok) "\u2713 " else "\u2022 ") + texts[position])
            rv.setTextColor(id, if (ok) g.soft(dark) else g.ink(dark))
        }
        rv.setOnClickFillInIntent(id, Intent().putExtra("widget_action", acts[position]))
        return rv
    }

    override fun getLoadingView(): RemoteViews? = null
    override fun getViewTypeCount(): Int = 2
    override fun getItemId(position: Int): Long = position.toLong()
    override fun hasStableIds(): Boolean = false
}

open class GwWx : AppWidgetProvider() {
    /// 0: hava + imsak, 1: yalnız hava, 2: yalnız imsakiye
    open val mode: Int = 0

    override fun onUpdate(context: Context, mgr: AppWidgetManager, ids: IntArray) {
        for (id in ids) mgr.updateAppWidget(id, build(context, GwPager.widthOf(context, mgr, id), GwPager.heightOf(context, mgr, id), mode))
    }

    override fun onAppWidgetOptionsChanged(context: Context, mgr: AppWidgetManager, id: Int, newOptions: Bundle?) {
        mgr.updateAppWidget(id, build(context, GwPager.widthOf(context, mgr, id), GwPager.heightOf(context, mgr, id), mode))
    }

    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action == GwPager.ACTION) {
            GwPager.apply(context, intent)
            GunlukWidget.refresh(context)
        } else if (intent.action == "gw.tick") {
            GunlukWidget.refresh(context)
            bgRefresh(context, goAsync())
        } else if (intent.action == "gw.idle") {
            GunlukWidget.refresh(context)
        } else {
            super.onReceive(context, intent)
        }
    }

    companion object {
        private fun dayKey(ms: Long): Int {
            val c = Calendar.getInstance()
            c.timeInMillis = ms
            return c.get(Calendar.YEAR) * 1000 + c.get(Calendar.DAY_OF_YEAR)
        }

        /// Uygulama kapalıyken hava durumunu yeniler: kısa ömürlü bir Flutter motoru açar,
        /// lib/wxbg.dart içindeki wxBg çalışır, hava alanları "wxmerge" ile widget verisine eklenir.
        /// Veri 20 dakikadan tazeyse ya da widget'ta hava yoksa hiçbir şey yapılmaz.
        fun bgRefresh(ctx: Context, pr: BroadcastReceiver.PendingResult?, force: Boolean = false) {
            val app = ctx.applicationContext
            var engine: io.flutter.embedding.engine.FlutterEngine? = null
            var finished = false
            val handler = android.os.Handler(android.os.Looper.getMainLooper())
            fun fin() {
                if (finished) return
                finished = true
                try {
                    engine?.destroy()
                } catch (e: Exception) {
                }
                try {
                    pr?.finish()
                } catch (e: Exception) {
                }
            }
            try {
                val sp = app.getSharedPreferences("gunluk_widget", Context.MODE_PRIVATE)
                val raw = sp.getString("data", "") ?: ""
                val nowMs = System.currentTimeMillis()
                if (raw.indexOf("\"wxa_t\"") < 0 && !force) {
                    sp.edit().putString("wx_bg_res", "atlandı: widgette hava verisi yok, uygulamayı bir kez aç").apply()
                    fin()
                    return
                }
                if (!force && nowMs - sp.getLong("wx_bg_at", 0L) < 8 * 60 * 1000L) {
                    fin()
                    return
                }
                // 1.25.90: deneme zamanı ve sonucu kaydedilir (bitmeden kalırsa "yarım kaldı" görünür)
                sp.edit().putLong("wx_bg_at", nowMs).putString("wx_bg_res", "yarım kaldı (zaman aşımı?)").apply()
                val loader = io.flutter.FlutterInjector.instance().flutterLoader()
                loader.startInitialization(app)
                loader.ensureInitializationComplete(app, null)
                val e = io.flutter.embedding.engine.FlutterEngine(app)
                engine = e
                io.flutter.plugin.common.MethodChannel(e.dartExecutor.binaryMessenger, "gunluk/widget")
                    .setMethodCallHandler { call, result ->
                        if (call.method == "wxmerge") {
                            try {
                                val js = call.argument<String>("json")
                                if (js != null) {
                                    val old = try {
                                        org.json.JSONObject(sp.getString("data", "{}") ?: "{}")
                                    } catch (x: Exception) {
                                        org.json.JSONObject()
                                    }
                                    val nw = org.json.JSONObject(js)
                                    val keys = nw.keys()
                                    while (keys.hasNext()) {
                                        val k = keys.next()
                                        if (k.startsWith("wx") || k == "hr" || k == "wtemp") old.put(k, nw.get(k))
                                    }
                                    sp.edit().putString("data", old.toString()).apply()
                                    GunlukWidget.refresh(app)
                                }
                            } catch (x: Exception) {
                            }
                            result.success(true)
                        } else if (call.method == "stage") {
                            // 1.25.94: Dart hangi aşamada olduğunu bildirir; yarım kalırsa satırda görünür
                            try {
                                sp.edit().putString("wx_bg_res", "yarım kaldı – son aşama: " + (call.argument<String>("s") ?: "?")).apply()
                            } catch (x: Exception) {
                            }
                            result.success(true)
                        } else if (call.method == "done") {
                            try {
                                sp.edit().putString("wx_bg_res", call.argument<String>("res") ?: "ok").apply()
                            } catch (x: Exception) {
                            }
                            result.success(true)
                            handler.post { fin() }
                        } else {
                            result.success(null)
                        }
                    }
                e.dartExecutor.executeDartEntrypoint(
                    io.flutter.embedding.engine.dart.DartExecutor.DartEntrypoint(
                        loader.findAppBundlePath(), "package:gunluk/wxbg.dart", "wxBg"))
                handler.postDelayed({ fin() }, 55000L) // 1.25.94: 25 sn yetmiyordu
            } catch (e: Throwable) {
                fin()
            }
        }

        /// Uygulama kapalıyken de widget kendini yenilesin: bir sonraki olayda tek alarm kurulur
        /// (saat başı, her vakit, vakitten 1 sa önce: "dk kaldı" yazısına geçilir). Günde yaklaşık 30 alarm.
        fun scheduleTick(ctx: Context, d: org.json.JSONObject, now: Long) {
            try {
                val c = Calendar.getInstance()
                c.timeInMillis = now
                val m0 = c.get(Calendar.MINUTE)
                c.set(Calendar.MINUTE, 0)
                c.set(Calendar.SECOND, 0)
                c.set(Calendar.MILLISECOND, 0)
                // yarım saatte bir uyanır (saat başı ve :30); her uyanışta hava da yenilenir
                // 1.25.91: 30 dk yerine 10 dk: bir sonraki 10'luk dakikaya (:00 :10 :20 :30 :40 :50) kurulur
                c.set(Calendar.MINUTE, (m0 / 10) * 10)
                c.add(Calendar.MINUTE, 10)
                var at = c.timeInMillis
                val pa = d.optJSONArray("prl")
                if (pa != null) {
                    for (k in 0 until pa.length()) {
                        val ms = pa.optJSONArray(k)?.optLong(0) ?: continue
                        for (t in longArrayOf(ms, ms - 3600 * 1000L)) {
                            if (t > now + 1000L && t < at) at = t
                        }
                    }
                }
                at += 1500L
                val am = ctx.getSystemService(Context.ALARM_SERVICE) as android.app.AlarmManager
                val ii = Intent(ctx, GwWx::class.java)
                ii.action = "gw.tick"
                val pi = PendingIntent.getBroadcast(ctx, 901, ii,
                    PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE)
                try {
                    am.setExactAndAllowWhileIdle(android.app.AlarmManager.RTC_WAKEUP, at, pi)
                } catch (e: SecurityException) {
                    am.set(android.app.AlarmManager.RTC_WAKEUP, at, pi)
                }
                // 1.25.93: sıradaki namaz vaktine ÖZEL ayrı alarm (kod 903). Geri sayım saati vakitte 0'a inince
                // widget yenilenmezse "-08:40 dk kaldı" gibi negatif görünür; bu alarm tam vakitte (+2 sn) yeniler.
                try {
                    var nextP = Long.MAX_VALUE
                    val pl = d.optJSONArray("prl")
                    if (pl != null) {
                        for (k in 0 until pl.length()) {
                            val ms = pl.optJSONArray(k)?.optLong(0) ?: continue
                            if (ms > now + 1000L && ms < nextP) nextP = ms
                        }
                    }
                    if (nextP != Long.MAX_VALUE) {
                        val pp = PendingIntent.getBroadcast(ctx, 903, ii,
                            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE)
                        try {
                            am.setExactAndAllowWhileIdle(android.app.AlarmManager.RTC_WAKEUP, nextP + 2000L, pp)
                        } catch (e: SecurityException) {
                            am.setAndAllowWhileIdle(android.app.AlarmManager.RTC_WAKEUP, nextP + 2000L, pp)
                        }
                    }
                } catch (e: Exception) {
                }
                // 1.25.90: YEDEK alarm (farklı kod): asıl zincir koparsa 20 dk sonra aynı işi tetikler.
                // Zincir sağlamsa her tikte yeniden kurulduğu için hiç çalışmaz.
                try {
                    val pb = PendingIntent.getBroadcast(ctx, 902, ii,
                        PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE)
                    am.setAndAllowWhileIdle(android.app.AlarmManager.RTC_WAKEUP, at + 20 * 60 * 1000L, pb)
                } catch (e: Exception) {
                }
            } catch (e: Exception) {
            }
        }

        fun build(ctx: Context, wDp: Int = 300, hDp: Int = 220, mode: Int = 0): RemoteViews {
            val g = GunlukWidget
            val rv = RemoteViews(ctx.packageName, ctx.resources.getIdentifier("gwl_wx", "layout", ctx.packageName))
            val d = g.loadData(ctx)
            val white = 0xFFFFFFFF.toInt()
            val wet = 0xFFFFFFFF.toInt()
            // Arka plan: ANLIK hava durumuna göre sahne (yağmur, güneş, gece, kar...)
            var wsc = d.optString("wxs", "cloud")
            // 1.25.94: gece/gündüz, kayıtlı sahneye değil güneş doğuş ("sr") ve batış ("ss") saatine göre YERİNDE hesaplanır.
            // Böylece hava verisi yenilenmese bile akşam olunca gece sahnesine geçer.
            try {
                val sr = d.optString("sr", "")
                val ss = d.optString("ss", "")
                if (sr.length >= 4 && ss.length >= 4) {
                    fun mn(x: String): Int {
                        val p = x.split(":")
                        return p[0].trim().toInt() * 60 + p[1].trim().toInt()
                    }
                    val cal = Calendar.getInstance()
                    cal.timeInMillis = System.currentTimeMillis()
                    val cur = cal.get(Calendar.HOUR_OF_DAY) * 60 + cal.get(Calendar.MINUTE)
                    val night = cur < mn(sr) || cur >= mn(ss)
                    val base = if (wsc.endsWith("_n")) wsc.substring(0, wsc.length - 2) else wsc
                    if (night && g.rdraw(ctx, "gw_sc_" + base + "_n") != 0) wsc = base + "_n"
                    else if (!night) wsc = base
                }
            } catch (e: Exception) {
            }
            var sc = "gw_sc_" + wsc
            if (g.rdraw(ctx, sc) == 0) sc = "gw_sc_cloud"
            g.setBg(ctx, rv, "gw_root", sc)
            // Bulutlar ayrı katman (1.25.78): büyük bulutlar boş yerlerde, yazıların arkasında küçük ve soluk.
            // Her widget türünün (hava+imsak / yalnız hava / yalnız imsakiye) kendi yerleşimi var: gw_cm0..2
            // 1.25.85: bulutlar HAVAYA GÖRE gri tonlarda ve soluk (arka planda); açık havada hiç bulut yok.
            // Önceki sürümde beyaz ve opak olduğu için ekranın önüne geçmiş, çok büyük görünüyordu.
            val clTint = when {
                sc == "gw_sc_cloud" -> 0xFF9AA5B1.toInt() // açık gri: bulutlu
                sc == "gw_sc_cloud_n" -> 0xFF5C6676.toInt() // gece bulutlu: koyu gri
                sc.startsWith("gw_sc_rain") -> 0xFF6E7A89.toInt() // yağmur: orta gri
                sc == "gw_sc_storm" -> 0xFF4A5361.toInt() // fırtına: koyu gri
                sc == "gw_sc_fog" -> 0xFFB4BCC6.toInt() // sis: çok açık gri
                sc == "gw_sc_snow" -> 0xFFC8D0DA.toInt() // kar: açık gri-mavi
                else -> 0 // açık / yıldızlı gökyüzü: bulut yok
            }
            val clAlpha = when {
                sc == "gw_sc_storm" -> 130
                sc == "gw_sc_cloud_n" -> 105
                sc == "gw_sc_fog" || sc == "gw_sc_snow" -> 95
                else -> 115 // soluk: yazıların arkasında kalır
            }
            val clId = g.rid(ctx, "gw_clouds")
            if (clTint == 0 || g.rdraw(ctx, "gw_cm" + mode) == 0) {
                rv.setViewVisibility(clId, View.GONE)
            } else {
                rv.setViewVisibility(clId, View.VISIBLE)
                rv.setImageViewResource(clId, g.rdraw(ctx, "gw_cm" + mode))
                rv.setInt(clId, "setColorFilter", clTint)
                rv.setInt(clId, "setImageAlpha", clAlpha)
            }
            val n = GwPager.cells(wDp, 46, 56, 3, 8)
            // 4×2 gibi alçak hava widget'ında etiket satırı ve açıklama gizlenir; hücreler 3 satırda kalır
            val compact = mode == 1 && hDp < 135
            val now = System.currentTimeMillis()
            val todayKey = dayKey(now)
            val tomKey = dayKey(now + 24 * 3600 * 1000L)
            val tom = d.optString("wxtom", "Yarın")
            val openPi = g.launchPi(ctx, "open", 50)

            // Üst bloklar: Anlık ve Günlük
            val aT = d.optString("wxa_t", "")
            val blocks = aT.isNotEmpty()
            g.vis(ctx, rv, "gw_blocks", blocks)
            if (blocks) {
                g.txt(ctx, rv, "gw_a_lab", d.optString("wxa_lab", ""), white)
                g.txt(ctx, rv, "gw_a_ico", d.optString("wxa_ico", ""), white)
                g.txt(ctx, rv, "gw_a_temp", aT, white)
                g.txt(ctx, rv, "gw_a_desc", d.optString("wxa_d", ""), white)
                g.txt(ctx, rv, "gw_a_sub", d.optString("wxa_sub", ""), white)
                g.txt(ctx, rv, "gw_b_lab", d.optString("wxb_lab", ""), white)
                g.txt(ctx, rv, "gw_b_city", d.optString("wxcity", ""), white)
                g.txt(ctx, rv, "gw_b_ico", d.optString("wxb_ico", ""), white)
                g.txt(ctx, rv, "gw_b_temp", d.optString("wxb_t", ""), white)
                g.txt(ctx, rv, "gw_b_desc", d.optString("wxb_d", ""), white)
                // alçak (4×2) yalnız hava widget'ında etiket satırı gizlenir: saat şeridi tam sığsın
                g.vis(ctx, rv, "gw_a_lab", !compact)
                g.vis(ctx, rv, "gw_b_lab", !compact)
                g.vis(ctx, rv, "gw_b_city", !compact)
                g.vis(ctx, rv, "gw_blk_b", wDp >= 170)
                g.vis(ctx, rv, "gw_b_desc", !compact)
                g.vis(ctx, rv, "gw_a_sub", hDp >= 170)
                g.vis(ctx, rv, "gw_b_desc", hDp >= 170)
                rv.setOnClickPendingIntent(g.rid(ctx, "gw_blk_a"), openPi)
                rv.setOnClickPendingIntent(g.rid(ctx, "gw_blk_b"), openPi)
            }

            // Saatlik şerit (önümüzdeki 48 saat; geçmiş saatler elenir)
            val hrs = ArrayList<org.json.JSONArray>()
            val ha = d.optJSONArray("hr")
            if (ha != null) {
                for (k in 0 until ha.length()) {
                    val a = ha.optJSONArray(k) ?: continue
                    if (a.optLong(0) >= now - 30 * 60 * 1000L) hrs.add(a)
                }
            }
            val hoff = GwPager.offset(ctx, "hr", hrs.size, n)
            GwPager.setTotal(ctx, "hr", hrs.size)
            for (i in 1..8) {
                val id = "gw_h" + i
                if (i > n) {
                    g.vis(ctx, rv, id, false)
                    continue
                }
                val idx = hoff + i - 1
                if (idx >= hrs.size) {
                    rv.setViewVisibility(g.rid(ctx, id), View.INVISIBLE)
                    continue
                }
                val a = hrs[idx]
                val ms = a.optLong(0)
                // Gün değişen saatin üstüne "Yarın" (ya da gün adı) etiketi ve hafif kutu
                var tag = ""
                val dk = dayKey(ms)
                val newDay = idx > 0 && dayKey(hrs[idx - 1].optLong(0)) != dk
                if (newDay) tag = if (dk == tomKey) tom else a.optString(2)
                val pop = a.optInt(5)
                val isWet = a.optBoolean(6, false)
                val tmp = a.optString(4) + (if (pop >= 20) " %" + pop else "")
                // Şu anki saat: saat yazısının yerine "Şimdi" ve belirgin halka
                val isNow = idx == 0
                val timeTxt = if (isNow) d.optString("wxnow", "Şimdi") else a.optString(1)
                val body = timeTxt + "\n" + a.optString(3) + "\n" + tmp
                // 1.25.59: kutu yok; yalnız şu anki saatin yazısı altı çizili ve kalın
                // 1.25.67: "Yarın" etiketi kaldırıldı; tüm hücreler aynı yükseklikte (3 satır)
                val full = body
                rv.setTextViewText(g.rid(ctx, id), full)
                rv.setTextColor(g.rid(ctx, id), if (isWet) wet else white)
                // şu anki saatin altına kalın, yuvarlak beyaz çizgi
                // şimdiki saatin altı çizili; gün değişen saatin solunda dikey çizgi
                if (isNow) g.setBg(ctx, rv, id, "gw_ul_h")
                else if (newDay) g.setBg(ctx, rv, id, "gw_vl_h")
                else rv.setInt(g.rid(ctx, id), "setBackgroundResource", 0)
                rv.setViewVisibility(g.rid(ctx, id), View.VISIBLE)
                rv.setOnClickPendingIntent(g.rid(ctx, id), openPi)
            }
            GwPager.arrows(ctx, rv, "gw_hr_prev", "gw_hr_next", hoff, hrs.size, n, white)
            rv.setOnClickPendingIntent(g.rid(ctx, "gw_hr_prev"), GwPager.pi(ctx, GwWx::class.java, "hr", -1, n, 10))
            rv.setOnClickPendingIntent(g.rid(ctx, "gw_hr_next"), GwPager.pi(ctx, GwWx::class.java, "hr", 1, n, 11))

            // Namaz vakitleri şeridi: sıradaki vakitten başlar
            val prs = ArrayList<org.json.JSONArray>()
            val pa = d.optJSONArray("prl")
            if (pa != null) {
                for (k in 0 until pa.length()) {
                    val a = pa.optJSONArray(k) ?: continue
                    if (a.optLong(0) >= now) prs.add(a)
                }
            }
            val pn = if (n > 6) 6 else n
            val poff = GwPager.offset(ctx, "pr", prs.size, pn)
            GwPager.setTotal(ctx, "pr", prs.size)
            for (i in 1..8) {
                val id = "gw_p" + i
                if (i > pn) {
                    g.vis(ctx, rv, id, false)
                    continue
                }
                val idx = poff + i - 1
                if (idx >= prs.size) {
                    rv.setViewVisibility(g.rid(ctx, id), View.INVISIBLE)
                    continue
                }
                val a = prs[idx]
                val ms = a.optLong(0)
                // Yarının vakti: gün adı saatle aynı satırda ("Sal 06:26"), kutu 2 satır kalır
                // 1.25.67: gün adı yazılmaz; her kutu 2 satır (vakit adı + saat)
                val timeLine = a.optString(2)
                val pNewDay = idx > 0 && dayKey(prs[idx - 1].optLong(0)) != dayKey(ms)
                val txt = a.optString(1) + "\n" + timeLine
                rv.setTextViewText(g.rid(ctx, id), txt)
                rv.setTextColor(g.rid(ctx, id), white)
                // sıradaki vaktin altına çizgi (yazı 2 ya da 3 satır olabilir)
                if (idx == 0) g.setBg(ctx, rv, id, if (txt.count { it == '\n' } >= 2) "gw_ul_p3" else "gw_ul_p2")
                else if (pNewDay) g.setBg(ctx, rv, id, "gw_vl_p")
                else rv.setInt(g.rid(ctx, id), "setBackgroundResource", 0)
                rv.setViewVisibility(g.rid(ctx, id), View.VISIBLE)
                rv.setOnClickPendingIntent(g.rid(ctx, id), g.launchPi(ctx, "open", 70 + i))
            }
            GwPager.arrows(ctx, rv, "gw_pr_prev", "gw_pr_next", poff, prs.size, pn, white)
            rv.setOnClickPendingIntent(g.rid(ctx, "gw_pr_prev"), GwPager.pi(ctx, GwWx::class.java, "pr", -1, pn, 12))
            rv.setOnClickPendingIntent(g.rid(ctx, "gw_pr_next"), GwPager.pi(ctx, GwWx::class.java, "pr", 1, pn, 13))

            // Sıradaki vakte kalan süre: zaman damgalı listeden bulunur ve Android'in geri sayım saatiyle (Chronometer)
            // işletilir; uygulama kapalıyken de kendiliğinden ilerler (her telefonda aynı görünür):
            //  1 sa+ "Yatsıya 1:25:30 kaldı", altı "Yatsıya 25:30 dk kaldı"
            val pray = d.optString("pray", "")
            val nxt = if (prs.isNotEmpty()) prs[0] else null
            val live = nxt != null && nxt.optString(4).isNotEmpty() && Build.VERSION.SDK_INT >= 24
            val showPray = (hDp >= 150 || mode == 2) && (live || pray.isNotEmpty())
            g.vis(ctx, rv, "gw_w_row", showPray)
            for (cd in arrayOf("gw_cd1", "gw_cd_suf")) g.vis(ctx, rv, cd, false)
            if (live && nxt != null) {
                val rem = nxt.optLong(0) - now
                val cdId = "gw_cd1"
                g.txt(ctx, rv, "gw_w_pray", nxt.optString(4), white)
                rv.setChronometer(g.rid(ctx, cdId), SystemClock.elapsedRealtime() + rem, "%s", true)
                if (Build.VERSION.SDK_INT >= 24) rv.setChronometerCountDown(g.rid(ctx, cdId), true)
                g.vis(ctx, rv, cdId, true)
                g.txt(ctx, rv, "gw_cd_suf", d.optString(if (rem < 3600 * 1000L) "pr_m" else "pr_h", "kaldı"), white)
                g.vis(ctx, rv, "gw_cd_suf", true)
            } else {
                g.txt(ctx, rv, "gw_w_pray", pray, white)
            }
            scheduleTick(ctx, d, now)
            val note = d.optString("wnote", "")
            g.txt(ctx, rv, "gw_w_note", note, white)
            g.vis(ctx, rv, "gw_w_note", note.isNotEmpty() && hDp >= 200)
            rv.setOnClickPendingIntent(g.rid(ctx, "gw_w_row"), g.launchPi(ctx, "open", 52))
            // 1.25.64: yalnız hava ya da yalnız imsakiye araçları aynı görünümün parçalarını gizler
            if (mode == 1) {
                g.vis(ctx, rv, "gw_prow", false)
                g.vis(ctx, rv, "gw_w_row", false)
            } else if (mode == 2) {
                g.vis(ctx, rv, "gw_blocks", false)
                g.vis(ctx, rv, "gw_hrow", false)
                g.vis(ctx, rv, "gw_w_note", false)
            }
            return rv
        }
    }
}

/** Yalnız hava durumu aracı */
class GwWeather : GwWx() {
    override val mode: Int = 1
}

/** Yalnız imsakiye (namaz vakitleri) aracı */
class GwPrayer : GwWx() {
    override val mode: Int = 2
}
