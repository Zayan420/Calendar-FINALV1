package com.mycalendar.my_calendar

import android.content.Intent
import android.net.Uri
import android.os.Build
import android.os.PowerManager
import android.provider.Settings
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "com.mycalendar/date_icon")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "set" -> {
                        DateIcon.setEnabled(
                            this,
                            call.argument<Boolean>("on") ?: true,
                            call.argument<Int>("style") ?: 0,
                            call.argument<Int>("font") ?: 0
                        )
                        result.success(true)
                    }
                    "refresh" -> {
                        DateIcon.apply(this)
                        result.success(true)
                    }
                    else -> result.notImplemented()
                }
            }
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "com.mycalendar/refresh_rate")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "supported" -> result.success(RefreshRate.supported(this))
                    "set" -> result.success(RefreshRate.set(this, call.argument<Double>("hz") ?: 0.0))
                    else -> result.notImplemented()
                }
            }
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "com.mycalendar/power")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "isIgnoring" -> {
                        val pm = getSystemService(POWER_SERVICE) as PowerManager
                        result.success(Build.VERSION.SDK_INT < 23 || pm.isIgnoringBatteryOptimizations(packageName))
                    }
                    "requestIgnore" -> {
                        try {
                            startActivity(Intent(Settings.ACTION_REQUEST_IGNORE_BATTERY_OPTIMIZATIONS, Uri.parse("package:$packageName")))
                            result.success(true)
                        } catch (e: Exception) {
                            try {
                                startActivity(Intent(Settings.ACTION_IGNORE_BATTERY_OPTIMIZATION_SETTINGS))
                                result.success(true)
                            } catch (e2: Exception) { result.success(false) }
                        }
                    }
                    "openAppSettings" -> {
                        try {
                            startActivity(Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS, Uri.parse("package:$packageName")))
                            result.success(true)
                        } catch (e: Exception) { result.success(false) }
                    }
                    else -> result.notImplemented()
                }
            }
    }
}
