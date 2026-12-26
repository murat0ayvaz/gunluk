package __PK__

import android.app.AlarmManager
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.os.Build
import android.os.SystemClock
import android.widget.RemoteViews

// 1.25.94: Namaz geri sayım bildirimi (özel tasarım). Standart bildirimde sayaç sistemin küçük başlık satırına
// yapışıyordu ve büyütülemiyordu. Burada kendi yerleşimimiz (gwl_pn): kırmızı büyük başlık + altta BÜYÜK sayaç.
// Dart (notify.dart syncPrayer) "pnSet" ile liste yollar; her biri kendi alarmıyla vaktinde bu alıcıya düşer.
class GwNotif : BroadcastReceiver() {
    override fun onReceive(ctx: Context, intent: Intent) {
        if (intent.action != "gw.pn") return
        try {
            show(
                ctx, intent.getIntExtra("id", 0), intent.getStringExtra("title") ?: "",
                intent.getStringExtra("line") ?: "", intent.getLongExtra("end", 0L),
                intent.getLongExtra("timeout", 0L)
            )
        } catch (e: Throwable) {
        }
    }

    companion object {
        private const val CH = "reminders" // eski bildirimlerle aynı kanal: ses / önem ayarı korunur

        fun show(ctx: Context, id: Int, title: String, line: String, endMs: Long, timeoutMs: Long) {
            val nm = ctx.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
            if (Build.VERSION.SDK_INT >= 26) {
                nm.createNotificationChannel(NotificationChannel(CH, "Reminders", NotificationManager.IMPORTANCE_HIGH))
            }
            val pk = ctx.packageName
            val rv = RemoteViews(pk, ctx.resources.getIdentifier("gwl_pn", "layout", pk))
            fun rid(n: String) = ctx.resources.getIdentifier(n, "id", pk)
            // 1.25.95: büyük ve KIRMIZI olan SAYAÇ (48sp); başlık küçük kırmızı, alt satır orta gri (her temada okunur).
            // Zemin rengi verilmez: kırmızı sayaç koyu ve açık kartta da görünür.
            rv.setTextViewText(rid("gw_pn_title"), title)
            rv.setTextViewText(rid("gw_pn_line"), line)
            val remain = endMs - System.currentTimeMillis()
            // geri sayım: Android'in Chronometer'ı; uygulama kapalıyken de kendiliğinden ilerler
            rv.setChronometer(rid("gw_pn_cd"), SystemClock.elapsedRealtime() + remain, null, true)
            if (Build.VERSION.SDK_INT >= 24) rv.setChronometerCountDown(rid("gw_pn_cd"), true)
            val open = ctx.packageManager.getLaunchIntentForPackage(pk)
            val pi = if (open != null) PendingIntent.getActivity(ctx, 0, open,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE) else null
            val b = if (Build.VERSION.SDK_INT >= 26) Notification.Builder(ctx, CH) else Notification.Builder(ctx)
            b.setSmallIcon(ctx.applicationInfo.icon)
                .setCustomContentView(rv)
                .setCustomBigContentView(rv)
                .setStyle(Notification.DecoratedCustomViewStyle())
                .setAutoCancel(true)
                .setOnlyAlertOnce(true)
                .setCategory(Notification.CATEGORY_REMINDER)
            if (pi != null) b.setContentIntent(pi)
            if (Build.VERSION.SDK_INT >= 26 && timeoutMs > 0) b.setTimeoutAfter(timeoutMs)
            nm.notify(id, b.build())
        }

        /// Eski kurulan alarmları iptal eder, listeyi yeniden kurar. items: [{id, at, end, title, line, timeout}]
        fun set(ctx: Context, json: String) {
            val am = ctx.getSystemService(Context.ALARM_SERVICE) as AlarmManager
            val sp = ctx.getSharedPreferences("gunluk_widget", Context.MODE_PRIVATE)
            // eskileri iptal et (kimlik: istek kodu + aynı bileşen/eylem)
            for (s in (sp.getString("pn_ids", "") ?: "").split(",")) {
                val c = s.toIntOrNull() ?: continue
                val old = PendingIntent.getBroadcast(ctx, 880000 + c, Intent(ctx, GwNotif::class.java).setAction("gw.pn"),
                    PendingIntent.FLAG_NO_CREATE or PendingIntent.FLAG_IMMUTABLE)
                if (old != null) {
                    am.cancel(old)
                    old.cancel()
                }
            }
            val arr = org.json.JSONArray(if (json.isEmpty()) "[]" else json)
            val ids = StringBuilder()
            val now = System.currentTimeMillis()
            for (i in 0 until arr.length()) {
                val o = arr.optJSONObject(i) ?: continue
                val id = o.optInt("id")
                val at = o.optLong("at")
                if (at <= now) continue
                val ii = Intent(ctx, GwNotif::class.java).setAction("gw.pn")
                ii.putExtra("id", id)
                ii.putExtra("title", o.optString("title"))
                ii.putExtra("line", o.optString("line"))
                ii.putExtra("end", o.optLong("end"))
                ii.putExtra("timeout", o.optLong("timeout"))
                val pi = PendingIntent.getBroadcast(ctx, 880000 + id, ii,
                    PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE)
                try {
                    am.setExactAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, at, pi)
                } catch (e: SecurityException) {
                    am.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, at, pi)
                }
                if (ids.isNotEmpty()) ids.append(",")
                ids.append(id)
            }
            sp.edit().putString("pn_ids", ids.toString()).apply()
        }
    }
}
