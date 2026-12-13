package com.homeworkout.home_workout

import android.content.ActivityNotFoundException
import android.content.Intent
import android.provider.CalendarContract
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    companion object {
        private const val CALENDAR_CHANNEL = "com.homeworkout.home_workout/calendar"
        private const val BACKUP_CHANNEL = "com.homeworkout.home_workout/backup"
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            CALENDAR_CHANNEL
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "insertEvent" -> {
                    val title = call.argument<String>("title") ?: ""
                    val description = call.argument<String>("description") ?: ""
                    val startMillis = call.argument<Number>("startMillis")?.toLong()
                    val endMillis = call.argument<Number>("endMillis")?.toLong()

                    if (startMillis == null || endMillis == null) {
                        result.success(false)
                        return@setMethodCallHandler
                    }

                    val intent = Intent(Intent.ACTION_INSERT).apply {
                        data = CalendarContract.Events.CONTENT_URI
                        putExtra(CalendarContract.EXTRA_EVENT_BEGIN_TIME, startMillis)
                        putExtra(CalendarContract.EXTRA_EVENT_END_TIME, endMillis)
                        putExtra(CalendarContract.Events.TITLE, title)
                        putExtra(CalendarContract.Events.DESCRIPTION, description)
                    }

                    val launched = try {
                        startActivity(intent)
                        true
                    } catch (_: ActivityNotFoundException) {
                        false
                    } catch (_: SecurityException) {
                        false
                    }
                    result.success(launched)
                }

                "shareIcs" -> {
                    val icsContent = call.argument<String>("icsContent") ?: ""
                    val subject = call.argument<String>("subject") ?: "Jadwal Latihan Workin"

                    if (icsContent.isEmpty()) {
                        result.success(false)
                        return@setMethodCallHandler
                    }

                    val sendIntent = Intent(Intent.ACTION_SEND).apply {
                        type = "text/plain"
                        putExtra(Intent.EXTRA_SUBJECT, subject)
                        putExtra(Intent.EXTRA_TEXT, icsContent)
                    }
                    val chooser = Intent.createChooser(sendIntent, subject)

                    val launched = try {
                        startActivity(chooser)
                        true
                    } catch (_: ActivityNotFoundException) {
                        false
                    } catch (_: SecurityException) {
                        false
                    }
                    result.success(launched)
                }

                else -> result.notImplemented()
            }
        }

        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            BACKUP_CHANNEL
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "shareBackup" -> {
                    val content = call.argument<String>("content") ?: ""
                    val subject = call.argument<String>("subject") ?: "Cadangan Data Workin"

                    if (content.isEmpty()) {
                        result.success(false)
                        return@setMethodCallHandler
                    }

                    val sendIntent = Intent(Intent.ACTION_SEND).apply {
                        type = "text/plain"
                        putExtra(Intent.EXTRA_SUBJECT, subject)
                        putExtra(Intent.EXTRA_TEXT, content)
                    }
                    val chooser = Intent.createChooser(sendIntent, subject)

                    val launched = try {
                        startActivity(chooser)
                        true
                    } catch (_: ActivityNotFoundException) {
                        false
                    } catch (_: SecurityException) {
                        false
                    }
                    result.success(launched)
                }

                else -> result.notImplemented()
            }
        }
    }
}
