package com.mycalendar.my_calendar

import android.app.AlarmManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import java.util.Calendar

/**
 * লঞ্চার আইকনে আজকের তারিখ: একটি activity-alias চালু থাকে। Day0 = সাধারণ আইকন।
 * স্টাইল (০–২) × রঙ (০–৫) × তারিখ (১–৩১) = ৫৫৮টি alias।
 * নাম: Day5 / DayF1_5 / DayF2_5 (ইংরেজি), BnDay…, ArDay… — রঙ ০-র নামে "F০_" থাকে না।
 */
object DateIcon {
    private const val PREFS = "date_icon"
    private const val KEY = "enabled"
    private const val KEY_STYLE = "style" // 0 = ইংরেজি, 1 = বাংলা, 2 = আরবি সংখ্যা
    private const val KEY_FONT = "font" // আইকনের রঙ (০–৫); কী-র নাম আগের মতোই "font"
    private const val FONTS = 6 // রঙের সংখ্যা
    private val PREFIX = arrayOf("Day", "BnDay", "ArDay")
    private const val TOTAL = 1 + 3 * FONTS * 31

    private fun prefs(ctx: Context) = ctx.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
    fun isEnabled(ctx: Context) = prefs(ctx).getBoolean(KEY, true)

    fun style(ctx: Context) = prefs(ctx).getInt(KEY_STYLE, 0).coerceIn(0, 2)

    fun font(ctx: Context) = prefs(ctx).getInt(KEY_FONT, 0).coerceIn(0, FONTS - 1)

    fun setEnabled(ctx: Context, on: Boolean, style: Int, font: Int) {
        prefs(ctx).edit()
            .putBoolean(KEY, on)
            .putInt(KEY_STYLE, style.coerceIn(0, 2))
            .putInt(KEY_FONT, font.coerceIn(0, FONTS - 1))
            .apply()
        apply(ctx)
    }

    /** index: 0 = সাধারণ আইকন; ১.. = (স্টাইল × ফন্ট) কম্বো × ৩১ + তারিখ */
    private fun name(index: Int): String {
        if (index == 0) return "Day0"
        val i = index - 1
        val day = i % 31 + 1
        val combo = i / 31
        val style = combo / FONTS
        val font = combo % FONTS
        return PREFIX[style] + (if (font == 0) "" else "F${font}_") + day
    }

    private fun comp(ctx: Context, index: Int) = ComponentName(ctx, "com.mycalendar.my_calendar." + name(index))

    private fun isOn(pm: PackageManager, c: ComponentName, n: Int): Boolean =
        when (pm.getComponentEnabledSetting(c)) {
            PackageManager.COMPONENT_ENABLED_STATE_ENABLED -> true
            PackageManager.COMPONENT_ENABLED_STATE_DISABLED -> false
            else -> n == 0 // ম্যানিফেস্টের ডিফল্ট
        }

    fun apply(ctx: Context) {
        try {
            val want = if (isEnabled(ctx)) {
                (style(ctx) * FONTS + font(ctx)) * 31 + Calendar.getInstance().get(Calendar.DAY_OF_MONTH)
            } else 0
            val pm = ctx.packageManager
            // আগে নতুনটা চালু, পরে বাকিগুলো বন্ধ — যাতে কখনো লঞ্চার-আইকন শূন্য না হয়
            val wc = comp(ctx, want)
            if (!isOn(pm, wc, want)) {
                pm.setComponentEnabledSetting(wc, PackageManager.COMPONENT_ENABLED_STATE_ENABLED, PackageManager.DONT_KILL_APP)
            }
            for (n in 0 until TOTAL) {
                if (n == want) continue
                val c = comp(ctx, n)
                if (isOn(pm, c, n)) {
                    pm.setComponentEnabledSetting(c, PackageManager.COMPONENT_ENABLED_STATE_DISABLED, PackageManager.DONT_KILL_APP)
                }
            }
        } catch (_: Exception) {
        }
        scheduleNext(ctx)
    }

    /** পরের মধ্যরাতের একটু পরে আবার চালানোর অ্যালার্ম (অ্যাপ বন্ধ থাকলেও কাজ করে) */
    fun scheduleNext(ctx: Context) {
        try {
            val am = ctx.getSystemService(Context.ALARM_SERVICE) as AlarmManager
            val cal = Calendar.getInstance().apply {
                add(Calendar.DAY_OF_MONTH, 1)
                set(Calendar.HOUR_OF_DAY, 0)
                set(Calendar.MINUTE, 0)
                set(Calendar.SECOND, 10)
                set(Calendar.MILLISECOND, 0)
            }
            val pi = PendingIntent.getBroadcast(
                ctx, 7, Intent(ctx, DateIconReceiver::class.java),
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )
            am.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, cal.timeInMillis, pi)
        } catch (_: Exception) {
        }
    }
}

class DateIconReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent?) {
        DateIcon.apply(context)
    }
}
