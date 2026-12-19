package com.mycalendar.my_calendar

import android.app.Activity
import android.os.Build

/** স্ক্রিন রিফ্রেশ রেট বাছাই: ফোনের সমর্থিত মোডগুলোর মধ্যে সবচেয়ে কাছেরটি (একই রেজোলিউশনে) চাওয়া হয়। */
object RefreshRate {
    @Suppress("DEPRECATION")
    private fun display(a: Activity) = a.windowManager.defaultDisplay

    /** ফোন যে রিফ্রেশ রেটগুলো সমর্থন করে (বর্তমান রেজোলিউশনে), ছোট থেকে বড় */
    fun supported(a: Activity): List<Double> {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.M) return emptyList()
        val d = display(a)
        val cur = d.mode
        return d.supportedModes
            .filter { it.physicalWidth == cur.physicalWidth && it.physicalHeight == cur.physicalHeight }
            .map { Math.round(it.refreshRate).toDouble() }
            .distinct()
            .sorted()
    }

    /** hz <= 0 মানে অটো (সিস্টেম নিজে ঠিক করে)। ফেরত দেয় আসলে যে রেট চাওয়া হয়েছে (অটো হলে ০) */
    fun set(a: Activity, hz: Double): Double {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.M) return 0.0
        val d = display(a)
        val cur = d.mode
        val lp = a.window.attributes
        if (hz <= 0.0) {
            lp.preferredDisplayModeId = 0
            a.window.attributes = lp
            return 0.0
        }
        val best = d.supportedModes
            .filter { it.physicalWidth == cur.physicalWidth && it.physicalHeight == cur.physicalHeight }
            .minByOrNull { Math.abs(it.refreshRate - hz) } ?: return 0.0
        lp.preferredDisplayModeId = best.modeId
        a.window.attributes = lp
        return Math.round(best.refreshRate).toDouble()
    }
}
