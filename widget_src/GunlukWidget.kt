package __PK__

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.view.KeyEvent
import android.view.View
import android.widget.RemoteViews
import java.util.Calendar
import org.json.JSONObject

// Ana ekran aracı: hava, radyo (doğrudan denetim), TV ve rutinler.
// Veriyi uygulama (lib/widget.dart) "gunluk_widget" tercihlerine yazar; burası yalnızca çizer.
class GunlukWidget : AppWidgetProvider() {
    override fun onUpdate(context: Context, appWidgetManager: AppWidgetManager, appWidgetIds: IntArray) {
        for (id in appWidgetIds) {
            appWidgetManager.updateAppWidget(id, build(context))
        }
    }

    companion object {
        /// Veri değişince tüm araç türlerini yeniler
        fun refresh(ctx: Context) {
            val mgr = AppWidgetManager.getInstance(ctx)
            val all = arrayOf<Class<*>>(GwMedia::class.java,
                GwRoutine::class.java, GwTodo::class.java, GwWx::class.java, GwWeather::class.java, GwPrayer::class.java)
            for (cls in all) {
                val ids = mgr.getAppWidgetIds(ComponentName(ctx, cls))
                if (ids.isEmpty()) continue
                for (id in ids) {
                    val rv = when (cls) {
                        GwMedia::class.java -> GwMedia.build(ctx, GwPager.widthOf(ctx, mgr, id))
                        GwRoutine::class.java -> GwRoutine.build(ctx, 0)
                        GwTodo::class.java -> GwRoutine.build(ctx, 1)
                        GwWx::class.java -> GwWx.build(ctx, GwPager.widthOf(ctx, mgr, id), GwPager.heightOf(ctx, mgr, id))
                        GwWeather::class.java -> GwWx.build(ctx, GwPager.widthOf(ctx, mgr, id), GwPager.heightOf(ctx, mgr, id), 1)
                        GwPrayer::class.java -> GwWx.build(ctx, GwPager.widthOf(ctx, mgr, id), GwPager.heightOf(ctx, mgr, id), 2)
                        else -> build(ctx)
                    }
                    mgr.updateAppWidget(id, rv)
                }
                if (cls == GwRoutine::class.java || cls == GwTodo::class.java) {
                    mgr.notifyAppWidgetViewDataChanged(ids, rid(ctx, "gw_list"))
                }
            }
        }

        /// Uygulamanın yazdığı veri (JSON)
        fun loadData(ctx: Context): JSONObject {
            try {
                val raw = ctx.getSharedPreferences("gunluk_widget", Context.MODE_PRIVATE).getString("data", null)
                if (raw != null) return JSONObject(raw)
            } catch (e: Exception) {
            }
            return JSONObject()
        }

        fun ink(dark: Boolean): Int = if (dark) 0xFFE8E6E1.toInt() else 0xFF2E3238.toInt()
        fun soft(dark: Boolean): Int = if (dark) 0xFFA7ABB3.toInt() else 0xFF7A7F88.toInt()

        // 1.25.109: ay evresi (0=yeni ay, 4=dolunay); sinodik ay 29.530588853 gün, referans yeni ay 2000-01-06 18:14 UTC
        fun moonAge(): Double {
            val days = (System.currentTimeMillis() - 947182440000L) / 86400000.0
            val a = days % 29.530588853
            return if (a < 0) a + 29.530588853 else a
        }

        fun moonPhase(): Int = ((moonAge() / 29.530588853 * 8.0) + 0.5).toInt() % 8

        // 1.25.109: hava sahnesi adı (gw_sc_...) — hava widget'ı ve ana widget'ın "hava durumu sahnesi" arka planı ortak kullanır
        fun wxScene(ctx: Context, d: JSONObject): String {
            var wsc = d.optString("wxs", "cloud")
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
                    if (night && rdraw(ctx, "gw_sc_" + base + "_n") != 0) wsc = base + "_n"
                    else if (!night) wsc = base
                }
            } catch (e: Exception) {
            }
            var sc = "gw_sc_" + wsc
            if (rdraw(ctx, sc) == 0) sc = "gw_sc_cloud"
            if (sc == "gw_sc_clear_n") {
                val mv = "gw_sc_clear_n" + moonPhase()
                if (rdraw(ctx, mv) != 0) sc = mv
            }
            return sc
        }

        fun rid(ctx: Context, name: String): Int {
            return ctx.resources.getIdentifier(name, "id", ctx.packageName)
        }

        fun rdraw(ctx: Context, name: String): Int {
            return ctx.resources.getIdentifier(name, "drawable", ctx.packageName)
        }

        // Uygulamayı açar ve isteği (radio / tv / open) iletir
        fun launchPi(ctx: Context, action: String, code: Int): PendingIntent {
            val i = Intent(ctx, MainActivity::class.java)
            i.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP)
            i.putExtra("widget_action", action)
            return PendingIntent.getActivity(
                ctx, code, i, PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )
        }

        // Çalan medyaya düğme olayı gönderir (bildirimdeki düğmelerle aynı yol)
        fun mediaPi(ctx: Context, key: Int): PendingIntent {
            val i = Intent(Intent.ACTION_MEDIA_BUTTON)
            i.component = ComponentName(ctx, "com.ryanheise.audioservice.MediaButtonReceiver")
            i.putExtra(Intent.EXTRA_KEY_EVENT, KeyEvent(KeyEvent.ACTION_DOWN, key))
            return PendingIntent.getBroadcast(
                ctx, 100 + key, i, PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )
        }

        fun setBg(ctx: Context, rv: RemoteViews, id: String, drawable: String) {
            rv.setInt(rid(ctx, id), "setBackgroundResource", rdraw(ctx, drawable))
        }

        fun vis(ctx: Context, rv: RemoteViews, id: String, on: Boolean) {
            rv.setViewVisibility(rid(ctx, id), if (on) View.VISIBLE else View.GONE)
        }

        fun txt(ctx: Context, rv: RemoteViews, id: String, text: String, color: Int) {
            rv.setTextViewText(rid(ctx, id), text)
            rv.setTextColor(rid(ctx, id), color)
        }

        fun build(ctx: Context): RemoteViews {
            val layout = ctx.resources.getIdentifier("gunluk_widget", "layout", ctx.packageName)
            val rv = RemoteViews(ctx.packageName, layout)
            var d = JSONObject()
            try {
                val raw = ctx.getSharedPreferences("gunluk_widget", Context.MODE_PRIVATE).getString("data", null)
                if (raw != null) d = JSONObject(raw)
            } catch (e: Exception) {
            }
            // 1.25.109: arka plan seçimi — "wx" ise hava durumu sahnesi (koyu yazı paleti)
            val wxBg = d.optString("wbg", "") == "wx" && d.optString("wxs", "").isNotEmpty()
            val dark = d.optBoolean("dark", false) || wxBg
            val sfx = if (dark) "_d" else "_l"
            val ink = if (dark) 0xFFE8E6E1.toInt() else 0xFF2E3238.toInt()
            val soft = if (dark) 0xFFA7ABB3.toInt() else 0xFF7A7F88.toInt()

            if (wxBg) setBg(ctx, rv, "gw_root", wxScene(ctx, d)) else setBg(ctx, rv, "gw_root", "gw_bg" + sfx)
            for (id in arrayOf("gw_radio", "gw_tvrow", "gw_pray", "gw_wxl")) setBg(ctx, rv, id, "gw_card" + sfx)
            setBg(ctx, rv, "gw_rt", "gw_t_blue" + sfx)
            setBg(ctx, rv, "gw_todo", "gw_t_green" + sfx)
            setBg(ctx, rv, "gw_note", "gw_t_purple" + sfx)

            // Hangi bölümler görünsün (uygulamada Ayarlar > Ana ekran > Ana ekran aracı)
            val showRadio = d.optBoolean("s_radio", true)
            val showTv = d.optBoolean("s_tv", true)
            val showRt = d.optBoolean("s_rt", true)
            val showTodo = d.optBoolean("s_todo", true)
            val showNote = d.optBoolean("s_note", true)
            val showPray = d.optBoolean("s_pray", true) && d.optString("pray", "").isNotEmpty()
            val showWx = d.optBoolean("s_wx", true) && d.optString("wx", "").isNotEmpty()
            val showDate = d.optBoolean("s_date", true)
            vis(ctx, rv, "gw_radio", showRadio)
            vis(ctx, rv, "gw_tvrow", showTv)
            vis(ctx, rv, "gw_rt", showRt)
            vis(ctx, rv, "gw_todo", showTodo)
            vis(ctx, rv, "gw_note", showNote)
            vis(ctx, rv, "gw_pray", showPray)
            vis(ctx, rv, "gw_wxl", showWx)
            vis(ctx, rv, "gw_foot", showDate)

            // Radyo
            val active = d.optBoolean("ractive", false)
            val playing = d.optBoolean("rplaying", false)
            var rname = d.optString("rname", "")
            if (rname.isEmpty()) rname = d.optString("radiodef", "Radyo")
            val rsong = d.optString("rsong", "")
            txt(ctx, rv, "gw_rname", "\uD83D\uDCFB " + rname, ink)
            txt(ctx, rv, "gw_rsong", rsong, soft)
            vis(ctx, rv, "gw_rsong", rsong.isNotEmpty())
            rv.setImageViewResource(rid(ctx, "gw_play"), rdraw(ctx, if (playing) "gw_pause" else "gw_play"))
            for (b in arrayOf("gw_prev", "gw_play", "gw_next", "gw_tvbtn")) {
                rv.setInt(rid(ctx, b), "setColorFilter", ink)
            }
            if (active) {
                rv.setOnClickPendingIntent(rid(ctx, "gw_prev"), mediaPi(ctx, KeyEvent.KEYCODE_MEDIA_PREVIOUS))
                rv.setOnClickPendingIntent(rid(ctx, "gw_play"), mediaPi(ctx, KeyEvent.KEYCODE_MEDIA_PLAY_PAUSE))
                rv.setOnClickPendingIntent(rid(ctx, "gw_next"), mediaPi(ctx, KeyEvent.KEYCODE_MEDIA_NEXT))
            } else {
                // hiçbir şey çalmıyor: uygulama açılır ve son radyo çalınır
                rv.setOnClickPendingIntent(rid(ctx, "gw_prev"), launchPi(ctx, "radio", 11))
                rv.setOnClickPendingIntent(rid(ctx, "gw_play"), launchPi(ctx, "radio", 12))
                rv.setOnClickPendingIntent(rid(ctx, "gw_next"), launchPi(ctx, "radio", 13))
            }

            // TV
            var tv = d.optString("tv", "")
            if (tv.isEmpty()) tv = d.optString("tvdef", "TV")
            txt(ctx, rv, "gw_tv", "\uD83D\uDCFA " + tv, ink)
            rv.setOnClickPendingIntent(rid(ctx, "gw_tvrow"), launchPi(ctx, "tv", 14))
            rv.setOnClickPendingIntent(rid(ctx, "gw_tvbtn"), launchPi(ctx, "tv", 14))

            // Rutinler: başlık, tamamlanan/toplam ve yapılmayan ilk üç rutin
            val met = d.optInt("rtmet", 0)
            val total = d.optInt("rttotal", 0)
            val tone = intArrayOf(0xFF3A6FD0.toInt(), 0xFF1F8F6C.toInt(), 0xFF7B4FD0.toInt(), 0xFFC96F22.toInt())
            val toneD = intArrayOf(0xFFB8D0F5.toInt(), 0xFFA6E0CC.toInt(), 0xFFD3C1F2.toInt(), 0xFFF2CBA3.toInt())
            val tc = if (dark) toneD else tone
            txt(ctx, rv, "gw_rt_t", d.optString("rthead", "Rutinler"), tc[0])
            txt(ctx, rv, "gw_rt_b", if (total > 0) met.toString() + "/" + total else "", tc[0])
            val names = ArrayList<String>()
            val arr = d.optJSONArray("rt")
            if (arr != null) {
                for (k in 0 until arr.length()) names.add(arr.optString(k))
            }
            val lines = ArrayList<String>()
            if (total == 0) {
                lines.add(d.optString("rtnone", ""))
            } else if (names.isEmpty()) {
                lines.add(d.optString("rtall", ""))
            } else {
                for (n in names) lines.add("\u2022 " + n)
            }
            for (k in 0 until 3) {
                val vid = "gw_rt_l" + (k + 1)
                if (k < lines.size && lines[k].isNotEmpty()) {
                    txt(ctx, rv, vid, lines[k], ink)
                    vis(ctx, rv, vid, true)
                } else {
                    vis(ctx, rv, vid, false)
                }
            }

            // Yapılacaklar, Günlük, Hatırlatıcı
            txt(ctx, rv, "gw_todo_t", d.optString("tttodo", "Yapılacaklar"), tc[1])
            txt(ctx, rv, "gw_todo_b", d.optString("todon", ""), tc[1])
            txt(ctx, rv, "gw_note_t", d.optString("ttnote", "Günlük"), tc[2])
            txt(ctx, rv, "gw_note_b", d.optString("noteb", ""), tc[2])

            // Namaz, hava, tarih
            txt(ctx, rv, "gw_pray", d.optString("pray", ""), ink)
            txt(ctx, rv, "gw_wxl", d.optString("wx", ""), ink)
            txt(ctx, rv, "gw_date", d.optString("date", ""), ink)
            txt(ctx, rv, "gw_temp", d.optString("wtemp", ""), soft)

            // Dokununca uygulama açılır
            rv.setOnClickPendingIntent(rid(ctx, "gw_rt"), launchPi(ctx, "open", 15))
            rv.setOnClickPendingIntent(rid(ctx, "gw_todo"), launchPi(ctx, "open", 17))
            rv.setOnClickPendingIntent(rid(ctx, "gw_note"), launchPi(ctx, "open", 18))
            rv.setOnClickPendingIntent(rid(ctx, "gw_pray"), launchPi(ctx, "open", 20))
            rv.setOnClickPendingIntent(rid(ctx, "gw_wxl"), launchPi(ctx, "open", 16))
            rv.setOnClickPendingIntent(rid(ctx, "gw_foot"), launchPi(ctx, "open", 21))
            return rv
        }
    }
}
