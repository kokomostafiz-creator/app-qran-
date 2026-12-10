package com.abdullahkhaled.quranapp

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.view.View
import android.widget.RemoteViews

abstract class QuranWidgetBaseProvider : AppWidgetProvider() {
    protected abstract val layoutId: Int

    override fun onUpdate(context: Context, manager: AppWidgetManager, ids: IntArray) {
        updateProvider(context, manager, ids, layoutId)
    }

    companion object {
        const val PREFS = "quran_home_widget"

        fun providerFor(size: String): Class<out QuranWidgetBaseProvider> = when (size) {
            "medium" -> QuranMediumWidgetProvider::class.java
            "wide" -> QuranWideWidgetProvider::class.java
            else -> QuranWidgetProvider::class.java
        }

        fun updateAll(context: Context, manager: AppWidgetManager) {
            val providers = listOf(
                QuranWidgetProvider::class.java to R.layout.quran_home_widget_small,
                QuranMediumWidgetProvider::class.java to R.layout.quran_home_widget_medium,
                QuranWideWidgetProvider::class.java to R.layout.quran_home_widget_wide,
            )
            providers.forEach { (providerClass, layout) ->
                val component = ComponentName(context, providerClass)
                val ids = manager.getAppWidgetIds(component)
                updateProvider(context, manager, ids, layout)
            }
        }

        private fun updateProvider(
            context: Context,
            manager: AppWidgetManager,
            ids: IntArray,
            layout: Int,
        ) {
            if (ids.isEmpty()) return
            val prefs = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
            val page = prefs.getInt("page", 1).coerceIn(1, 604)
            val surah = prefs.getString("surah", "القرآن الكريم") ?: "القرآن الكريم"
            val progress = prefs.getInt("progress", 0).coerceIn(0, 604)
            val khatmaActive = prefs.getBoolean("khatmaActive", false)
            val darkMode = prefs.getBoolean("darkMode", false)
            val amoled = prefs.getBoolean("amoled", false)
            val theme = when {
                !darkMode -> WidgetTheme.LIGHT
                amoled -> WidgetTheme.AMOLED
                else -> WidgetTheme.DARK
            }
            val openIntent = Intent(context, MainActivity::class.java).apply {
                flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
                putExtra("route", "/widget_mushaf")
            }
            val pendingIntent = PendingIntent.getActivity(
                context,
                layout,
                openIntent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
            )

            ids.forEach { id ->
                val views = RemoteViews(context.packageName, layout)
                views.setInt(R.id.widget_root, "setBackgroundResource", theme.background)
                views.setTextColor(R.id.widget_title, theme.title)
                views.setTextColor(R.id.widget_surah, theme.surah)
                views.setTextColor(R.id.widget_page, theme.secondary)
                views.setTextColor(R.id.widget_action, theme.actionText)
                views.setInt(R.id.widget_action, "setBackgroundResource", theme.actionBackground)
                views.setTextViewText(R.id.widget_surah, surah)
                views.setTextViewText(R.id.widget_page, "الصفحة $page من 604")
                views.setTextViewText(
                    R.id.widget_action,
                    if (layout == R.layout.quran_home_widget_wide) "افتح المصحف" else "متابعة القراءة",
                )

                if (layout == R.layout.quran_home_widget_medium) {
                    views.setTextColor(R.id.widget_khatma_label, theme.title)
                    views.setViewVisibility(
                        R.id.widget_khatma_container,
                        if (khatmaActive) View.VISIBLE else View.GONE,
                    )
                    views.setProgressBar(R.id.widget_khatma_progress, 604, progress, false)
                    views.setTextViewText(
                        R.id.widget_khatma_label,
                        "تقدم الختمة  $progress / 604",
                    )
                }
                views.setOnClickPendingIntent(R.id.widget_root, pendingIntent)
                manager.updateAppWidget(id, views)
            }
        }
    }
}

class QuranWidgetProvider : QuranWidgetBaseProvider() {
    override val layoutId: Int = R.layout.quran_home_widget_small
}

class QuranMediumWidgetProvider : QuranWidgetBaseProvider() {
    override val layoutId: Int = R.layout.quran_home_widget_medium
}

class QuranWideWidgetProvider : QuranWidgetBaseProvider() {
    override val layoutId: Int = R.layout.quran_home_widget_wide
}

private data class WidgetTheme(
    val background: Int,
    val actionBackground: Int,
    val title: Int,
    val surah: Int,
    val secondary: Int,
    val actionText: Int,
) {
    companion object {
        val LIGHT = WidgetTheme(
            R.drawable.quran_widget_background_light,
            R.drawable.quran_widget_action_green,
            0xFF164D3B.toInt(),
            0xFF29251F.toInt(),
            0xFF6D685E.toInt(),
            0xFFFFFFFF.toInt(),
        )
        val DARK = WidgetTheme(
            R.drawable.quran_widget_background_dark,
            R.drawable.quran_widget_action_gold,
            0xFFE4C878.toInt(),
            0xFFFFFFFF.toInt(),
            0xFFD6D3CE.toInt(),
            0xFF17130B.toInt(),
        )
        val AMOLED = WidgetTheme(
            R.drawable.quran_widget_background_black,
            R.drawable.quran_widget_action_gold,
            0xFFE4C878.toInt(),
            0xFFF4F0E7.toInt(),
            0xFFB7B1A7.toInt(),
            0xFF17130B.toInt(),
        )
    }
}
