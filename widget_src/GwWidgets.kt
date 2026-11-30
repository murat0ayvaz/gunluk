package __PK__

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.Context
import android.content.Intent
import android.os.Build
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
            for (i in 1..5) {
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
                g.txt(ctx, rv, id, icon + "\n" + name, g.ink(dark))
                g.setBg(ctx, rv, id, if (active) "gw_t_blue" + sfx else "gw_card" + sfx)
                rv.setViewVisibility(g.rid(ctx, id), View.VISIBLE)
                rv.setOnClickPendingIntent(g.rid(ctx, id), g.launchPi(ctx, kind + ":" + fid, code + i))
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
            val n = GwPager.cells(wDp, 62, 56, 2, 5)
            g.txt(ctx, rv, "gw_rf_h", "\uD83D\uDCFB " + d.optString("mt_radio", "Radyo"), g.soft(dark))
            g.txt(ctx, rv, "gw_tf_h", "\uD83D\uDCFA " + d.optString("mt_tv", "TV"), g.soft(dark))
            tiles(ctx, rv, d, "radio", "gw_rf", "gw_rfa", n, dark, sfx, if (mkind == "radio") mid else "", 200)
            tiles(ctx, rv, d, "tv", "gw_tf", "gw_tfa", n, dark, sfx, d.optString("tvid", ""), 300)
            val kinds = arrayOf("podcast", "music")
            val icons = arrayOf("\uD83C\uDF99\uFE0F ", "\uD83C\uDFB5 ")
            for (i in 0 until 2) {
                val k = kinds[i]
                g.setBg(ctx, rv, "gw_m_" + k, "gw_card" + sfx)
                var title = d.optString("m_" + k, "")
                if (title.isEmpty()) title = d.optString("mt_" + k, k)
                g.txt(ctx, rv, "gw_m_" + k + "_t", icons[i] + title, g.ink(dark))
                g.vis(ctx, rv, "gw_m_" + k + "_s", false)
                val btn = g.rid(ctx, "gw_m_" + k + "_b")
                val activeThis = mkind == k
                rv.setImageViewResource(btn, g.rdraw(ctx, if (activeThis && playing) "gw_pause" else "gw_play"))
                rv.setInt(btn, "setColorFilter", g.ink(dark))
                val pi = if (activeThis) g.mediaPi(ctx, KeyEvent.KEYCODE_MEDIA_PLAY_PAUSE) else g.launchPi(ctx, k, 32 + i)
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

class GwRoutine : AppWidgetProvider() {
    override fun onUpdate(context: Context, mgr: AppWidgetManager, ids: IntArray) {
        for (id in ids) mgr.updateAppWidget(id, build(context))
        mgr.notifyAppWidgetViewDataChanged(ids, GunlukWidget.rid(context, "gw_list"))
    }

    companion object {
        fun build(ctx: Context): RemoteViews {
            val g = GunlukWidget
            val rv = RemoteViews(ctx.packageName, ctx.resources.getIdentifier("gwl_list", "layout", ctx.packageName))
            val d = g.loadData(ctx)
            val dark = d.optBoolean("dark", false)
            g.setBg(ctx, rv, "gw_root", "gw_g_rt" + (if (dark) "_d" else "_l"))
            rv.setRemoteAdapter(g.rid(ctx, "gw_list"), Intent(ctx, GwListService::class.java))
            val i = Intent(ctx, MainActivity::class.java)
            i.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP)
            i.putExtra("widget_action", "open")
            val flags = PendingIntent.FLAG_UPDATE_CURRENT or (if (Build.VERSION.SDK_INT >= 31) PendingIntent.FLAG_MUTABLE else 0)
            rv.setPendingIntentTemplate(g.rid(ctx, "gw_list"), PendingIntent.getActivity(ctx, 40, i, flags))
            return rv
        }
    }
}

class GwListService : RemoteViewsService() {
    override fun onGetViewFactory(intent: Intent): RemoteViewsFactory = GwListFactory(applicationContext)
}

class GwListFactory(private val ctx: Context) : RemoteViewsService.RemoteViewsFactory {
    private val kinds = ArrayList<String>()
    private val texts = ArrayList<String>()
    private val done = ArrayList<Boolean>()
    private var dark = false

    private fun load() {
        kinds.clear()
        texts.clear()
        done.clear()
        val d = GunlukWidget.loadData(ctx)
        dark = d.optBoolean("dark", false)
        val arr = d.optJSONArray("rl") ?: return
        for (k in 0 until arr.length()) {
            val a = arr.optJSONArray(k) ?: continue
            kinds.add(a.optString(0))
            texts.add(a.optString(1))
            done.add(a.optBoolean(2, false))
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
        rv.setOnClickFillInIntent(id, Intent())
        return rv
    }

    override fun getLoadingView(): RemoteViews? = null
    override fun getViewTypeCount(): Int = 2
    override fun getItemId(position: Int): Long = position.toLong()
    override fun hasStableIds(): Boolean = false
}

class GwWx : AppWidgetProvider() {
    override fun onUpdate(context: Context, mgr: AppWidgetManager, ids: IntArray) {
        for (id in ids) mgr.updateAppWidget(id, build(context, GwPager.widthOf(context, mgr, id), GwPager.heightOf(context, mgr, id)))
    }

    override fun onAppWidgetOptionsChanged(context: Context, mgr: AppWidgetManager, id: Int, newOptions: Bundle?) {
        mgr.updateAppWidget(id, build(context, GwPager.widthOf(context, mgr, id), GwPager.heightOf(context, mgr, id)))
    }

    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action == GwPager.ACTION) {
            GwPager.apply(context, intent)
            GunlukWidget.refresh(context)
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

        fun build(ctx: Context, wDp: Int = 300, hDp: Int = 220): RemoteViews {
            val g = GunlukWidget
            val rv = RemoteViews(ctx.packageName, ctx.resources.getIdentifier("gwl_wx", "layout", ctx.packageName))
            val d = g.loadData(ctx)
            val white = 0xFFFFFFFF.toInt()
            val wet = 0xFFFFFFFF.toInt()
            // Arka plan: ANLIK hava durumuna göre sahne (yağmur, güneş, gece, kar...)
            var sc = "gw_sc_" + d.optString("wxs", "cloud")
            if (g.rdraw(ctx, sc) == 0) sc = "gw_sc_cloud"
            g.setBg(ctx, rv, "gw_root", sc)
            val n = GwPager.cells(wDp, 46, 56, 3, 8)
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
                g.vis(ctx, rv, "gw_blk_b", wDp >= 170)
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
                val full = if (newDay) tag + "\n" + body else body
                rv.setTextViewText(g.rid(ctx, id), if (isNow) gwUnder(full) else full)
                rv.setTextColor(g.rid(ctx, id), if (isWet) wet else white)
                rv.setInt(g.rid(ctx, id), "setBackgroundResource", 0)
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
                var timeLine = a.optString(2)
                if (dayKey(ms) != todayKey && (idx == 0 || dayKey(prs[idx - 1].optLong(0)) != dayKey(ms))) {
                    timeLine = a.optString(3) + " " + timeLine
                }
                val txt = a.optString(1) + "\n" + timeLine
                rv.setTextViewText(g.rid(ctx, id), if (idx == 0) gwUnder(txt) else txt)
                rv.setTextColor(g.rid(ctx, id), white)
                rv.setInt(g.rid(ctx, id), "setBackgroundResource", 0)
                rv.setViewVisibility(g.rid(ctx, id), View.VISIBLE)
                rv.setOnClickPendingIntent(g.rid(ctx, id), g.launchPi(ctx, "open", 70 + i))
            }
            GwPager.arrows(ctx, rv, "gw_pr_prev", "gw_pr_next", poff, prs.size, pn, white)
            rv.setOnClickPendingIntent(g.rid(ctx, "gw_pr_prev"), GwPager.pi(ctx, GwWx::class.java, "pr", -1, pn, 12))
            rv.setOnClickPendingIntent(g.rid(ctx, "gw_pr_next"), GwPager.pi(ctx, GwWx::class.java, "pr", 1, pn, 13))

            val pray = d.optString("pray", "")
            g.txt(ctx, rv, "gw_w_pray", pray, white)
            g.vis(ctx, rv, "gw_w_pray", pray.isNotEmpty() && hDp >= 150)
            val note = d.optString("wnote", "")
            g.txt(ctx, rv, "gw_w_note", note, white)
            g.vis(ctx, rv, "gw_w_note", note.isNotEmpty() && hDp >= 200)
            rv.setOnClickPendingIntent(g.rid(ctx, "gw_w_pray"), g.launchPi(ctx, "open", 52))
            return rv
        }
    }
}

class GwNotes : AppWidgetProvider() {
    override fun onUpdate(context: Context, mgr: AppWidgetManager, ids: IntArray) {
        for (id in ids) mgr.updateAppWidget(id, build(context))
    }

    companion object {
        fun build(ctx: Context): RemoteViews {
            val g = GunlukWidget
            val rv = RemoteViews(ctx.packageName, ctx.resources.getIdentifier("gwl_notes", "layout", ctx.packageName))
            val d = g.loadData(ctx)
            val dark = d.optBoolean("dark", false)
            g.setBg(ctx, rv, "gw_root", "gw_g_nt" + (if (dark) "_d" else "_l"))
            g.txt(ctx, rv, "gw_n_head", d.optString("nlhead", "Bildirimler"), g.soft(dark))
            val arr = d.optJSONArray("nl")
            var shown = 0
            for (i in 1..5) {
                val id = "gw_n" + i
                val t = if (arr != null && i - 1 < arr.length()) arr.optString(i - 1) else ""
                if (t.isNotEmpty()) {
                    g.txt(ctx, rv, id, t, g.ink(dark))
                    g.vis(ctx, rv, id, true)
                    shown++
                } else {
                    g.vis(ctx, rv, id, false)
                }
            }
            if (shown == 0) {
                g.txt(ctx, rv, "gw_n1", d.optString("nlnone", ""), g.soft(dark))
                g.vis(ctx, rv, "gw_n1", true)
            }
            rv.setOnClickPendingIntent(g.rid(ctx, "gw_root"), g.launchPi(ctx, "open", 51))
            return rv
        }
    }
}

/** Şu anki saat / sıradaki vakit: yazı kalın ve altı çizili (kutu yerine) */
fun gwUnder(s: String): CharSequence {
    val sp = android.text.SpannableString(s)
    sp.setSpan(android.text.style.UnderlineSpan(), 0, s.length, 0)
    sp.setSpan(android.text.style.StyleSpan(android.graphics.Typeface.BOLD), 0, s.length, 0)
    return sp
}
