package com.abdullahkhaled.quranapp

import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.Context
import android.widget.RemoteViews

class PrayerTimesWidgetProvider : AppWidgetProvider() {
    override fun onUpdate(context: Context, manager: AppWidgetManager, ids: IntArray) {
        update(context, manager, ids)
    }

    companion object {
        private const val PREFS = "quran_home_widget"

        fun updateAll(context: Context, manager: AppWidgetManager) {
            val component = android.content.ComponentName(context, PrayerTimesWidgetProvider::class.java)
            update(context, manager, manager.getAppWidgetIds(component))
        }

        private fun update(context: Context, manager: AppWidgetManager, ids: IntArray) {
            if (ids.isEmpty()) return
            val prefs = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
            val next = prefs.getString("prayerNext", "لم يتم تحديث المواقيت") ?: "لم يتم تحديث المواقيت"
            ids.forEach { id ->
                val views = RemoteViews(context.packageName, R.layout.prayer_times_widget)
                views.setTextViewText(R.id.prayer_widget_next, next)
                views.setTextViewText(R.id.prayer_fajr, prefs.getString("prayerFajr", "الفجر\n--") ?: "الفجر\n--")
                views.setTextViewText(R.id.prayer_dhuhr, prefs.getString("prayerDhuhr", "الظهر\n--") ?: "الظهر\n--")
                views.setTextViewText(R.id.prayer_asr, prefs.getString("prayerAsr", "العصر\n--") ?: "العصر\n--")
                views.setTextViewText(R.id.prayer_maghrib, prefs.getString("prayerMaghrib", "المغرب\n--") ?: "المغرب\n--")
                views.setTextViewText(R.id.prayer_isha, prefs.getString("prayerIsha", "العشاء\n--") ?: "العشاء\n--")
                manager.updateAppWidget(id, views)
            }
        }
    }
}
