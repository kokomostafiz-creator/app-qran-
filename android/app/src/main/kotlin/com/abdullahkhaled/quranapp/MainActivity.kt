package com.abdullahkhaled.quranapp

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import android.appwidget.AppWidgetManager
import android.content.ComponentName
import android.os.Build
import android.speech.tts.TextToSpeech
import android.speech.tts.UtteranceProgressListener
import java.util.Locale

class MainActivity : FlutterActivity() {
    private var azkarTts: TextToSpeech? = null
    private var azkarTtsReady = false
    private var azkarVoiceChannel: MethodChannel? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "quran_app/home_widget")
            .setMethodCallHandler { call, result ->
                try {
                    when (call.method) {
                        "update" -> {
                            val data = call.arguments as Map<*, *>
                            val prefs = getSharedPreferences(QuranWidgetBaseProvider.PREFS, MODE_PRIVATE)
                            val editor = prefs.edit()
                                .putInt("page", (data["page"] as Number).toInt())
                                .putString("surah", data["surah"] as? String ?: "القرآن الكريم")
                                .putInt("progress", (data["progress"] as Number).toInt())
                                .putBoolean("khatmaActive", data["khatmaActive"] as? Boolean ?: false)
                            (data["darkMode"] as? Boolean)?.let { editor.putBoolean("darkMode", it) }
                            (data["amoled"] as? Boolean)?.let { editor.putBoolean("amoled", it) }
                            editor.apply()
                            val manager = AppWidgetManager.getInstance(this)
                            QuranWidgetBaseProvider.updateAll(this, manager)
                            result.success(null)
                        }
                        "updatePrayer" -> {
                            val data = call.arguments as Map<*, *>
                            val prefs = getSharedPreferences(QuranWidgetBaseProvider.PREFS, MODE_PRIVATE)
                            prefs.edit()
                                .putString("prayerNext", data["next"] as? String ?: "مواقيت الصلاة")
                                .putString("prayerFajr", data["fajr"] as? String ?: "الفجر\n--")
                                .putString("prayerDhuhr", data["dhuhr"] as? String ?: "الظهر\n--")
                                .putString("prayerAsr", data["asr"] as? String ?: "العصر\n--")
                                .putString("prayerMaghrib", data["maghrib"] as? String ?: "المغرب\n--")
                                .putString("prayerIsha", data["isha"] as? String ?: "العشاء\n--")
                                .apply()
                            PrayerTimesWidgetProvider.updateAll(this, AppWidgetManager.getInstance(this))
                            result.success(null)
                        }
                        "requestPin" -> {
                            if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) {
                                result.success(false)
                            } else {
                                val manager = AppWidgetManager.getInstance(this)
                                val data = call.arguments as? Map<*, *>
                                val size = data?.get("size") as? String ?: "small"
                                val providerClass = QuranWidgetBaseProvider.providerFor(size)
                                val provider = ComponentName(this, providerClass)
                                result.success(manager.isRequestPinAppWidgetSupported &&
                                    manager.requestPinAppWidget(provider, null, null))
                            }
                        }
                        "requestPrayerPin" -> {
                            if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) {
                                result.success(false)
                            } else {
                                val manager = AppWidgetManager.getInstance(this)
                                val provider = ComponentName(this, PrayerTimesWidgetProvider::class.java)
                                result.success(manager.isRequestPinAppWidgetSupported &&
                                    manager.requestPinAppWidget(provider, null, null))
                            }
                        }
                        else -> result.notImplemented()
                    }
                } catch (error: Exception) {
                    result.error("home_widget_error", error.message, null)
                }
            }

        azkarVoiceChannel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "quran_app/azkar_voice")
        azkarVoiceChannel?.setMethodCallHandler { call, result ->
            when (call.method) {
                "speak" -> {
                    val text = call.arguments as? String
                    if (!azkarTtsReady || text.isNullOrBlank()) {
                        result.error("azkar_tts_unavailable", "Arabic speech voice is unavailable", null)
                    } else {
                        val status = azkarTts?.speak(text, TextToSpeech.QUEUE_FLUSH, null, "azkar_current")
                        if (status == TextToSpeech.ERROR) result.error("azkar_tts_error", "Speech failed", null)
                        else result.success(null)
                    }
                }
                "stop" -> {
                    azkarTts?.stop()
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        }
        azkarTts = TextToSpeech(this) { status ->
            if (status == TextToSpeech.SUCCESS) {
                val languageStatus = azkarTts?.setLanguage(Locale("ar"))
                azkarTtsReady = languageStatus != TextToSpeech.LANG_MISSING_DATA &&
                    languageStatus != TextToSpeech.LANG_NOT_SUPPORTED
                azkarTts?.setSpeechRate(0.86f)
                azkarTts?.setOnUtteranceProgressListener(object : UtteranceProgressListener() {
                    override fun onStart(utteranceId: String?) = Unit
                    override fun onDone(utteranceId: String?) = notifyAzkarSpeechFinished()
                    @Deprecated("Deprecated in Java")
                    override fun onError(utteranceId: String?) = notifyAzkarSpeechFinished()
                    override fun onError(utteranceId: String?, errorCode: Int) = notifyAzkarSpeechFinished()
                })
            }
        }
    }

    private fun notifyAzkarSpeechFinished() {
        runOnUiThread { azkarVoiceChannel?.invokeMethod("completed", null) }
    }

    override fun onDestroy() {
        azkarTts?.stop()
        azkarTts?.shutdown()
        azkarTts = null
        super.onDestroy()
    }
}
