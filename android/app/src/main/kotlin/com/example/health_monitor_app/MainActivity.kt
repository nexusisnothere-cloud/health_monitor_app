package com.example.health_monitor_app

import android.Manifest
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.os.PowerManager
import android.provider.Settings
import androidx.core.app.ActivityCompat
import androidx.core.content.ContextCompat
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

/// FlutterFragmentActivity: requerido por local_auth para mostrar el
/// diálogo de huella dactilar de BiometricPrompt de AndroidX.
class MainActivity : FlutterFragmentActivity() {
    private val batteryChannelName = "health_monitor_app/battery"
    private val notificationsChannelName = "health_monitor_app/notifications"

    /// Resultado de requestPermissions pendiente del canal de notificaciones
    /// (POST_NOTIFICATIONS es en tiempo de ejecución desde Android 13).
    private var pendingPermissionResult: MethodChannel.Result? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, batteryChannelName)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "isIgnoringBatteryOptimizations" -> {
                        result.success(isIgnoringBatteryOptimizations())
                    }
                    "requestIgnoreBatteryOptimizations" -> {
                        requestIgnoreBatteryOptimizations()
                        result.success(true)
                    }
                    else -> result.notImplemented()
                }
            }
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, notificationsChannelName)
            .setMethodCallHandler { call, result ->
                VitalsNotifications.ensureChannels(this)
                when (call.method) {
                    "requestNotificationPermission" ->
                        requestNotificationPermission(result)
                    "showNotification" -> {
                        val title = call.argument<String>("title") ?: "Vitals"
                        val body = call.argument<String>("body") ?: ""
                        VitalsNotifications.show(
                            this,
                            5000,
                            title,
                            body,
                            VitalsNotifications.CHANNEL_GOALS,
                        )
                        result.success(true)
                    }
                    "showUpdateNotification" -> {
                        val version = call.argument<String>("version") ?: ""
                        val body = call.argument<String>("body") ?: ""
                        VitalsNotifications.show(
                            this,
                            VitalsNotifications.NOTIFICATION_UPDATE_ID,
                            "Nueva version de Vitals: v$version",
                            body,
                            VitalsNotifications.CHANNEL_UPDATES,
                        )
                        result.success(true)
                    }
                    "scheduleDailyReminder" -> {
                        val id = call.argument<Int>("id")
                        val hour = call.argument<Int>("hour")
                        val minute = call.argument<Int>("minute")
                        if (id == null || hour == null || minute == null) {
                            result.error("bad_args", "Faltan id, hour o minute", null)
                        } else {
                            VitalsNotifications.scheduleDaily(
                                this,
                                id,
                                hour,
                                minute,
                                call.argument<String>("title") ?: "Recordatorio",
                                call.argument<String>("body") ?: "",
                            )
                            result.success(true)
                        }
                    }
                    "cancelDailyReminder" -> {
                        val id = call.argument<Int>("id")
                        if (id == null) {
                            result.error("bad_args", "Falta id", null)
                        } else {
                            VitalsNotifications.cancelDaily(this, id)
                            result.success(true)
                        }
                    }
                    else -> result.notImplemented()
                }
            }
    }

    private fun requestNotificationPermission(result: MethodChannel.Result) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.TIRAMISU) {
            result.success(true)
            return
        }
        val granted = ContextCompat.checkSelfPermission(
            this,
            Manifest.permission.POST_NOTIFICATIONS,
        ) == PackageManager.PERMISSION_GRANTED
        if (granted) {
            result.success(true)
            return
        }
        pendingPermissionResult = result
        ActivityCompat.requestPermissions(
            this,
            arrayOf(Manifest.permission.POST_NOTIFICATIONS),
            REQUEST_NOTIFICATIONS,
        )
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray,
    ) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode == REQUEST_NOTIFICATIONS) {
            val granted = grantResults.isNotEmpty() &&
                grantResults[0] == PackageManager.PERMISSION_GRANTED
            pendingPermissionResult?.success(granted)
            pendingPermissionResult = null
        }
    }

    @Suppress("BatteryLife")
    private fun isIgnoringBatteryOptimizations(): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.M) return true
        val pm = getSystemService(POWER_SERVICE) as PowerManager
        return pm.isIgnoringBatteryOptimizations(packageName)
    }

    private fun requestIgnoreBatteryOptimizations() {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.M) return
        if (isIgnoringBatteryOptimizations()) return
        // Diálogo nativo para pasar de "Optimizado" a "Sin restricciones".
        val intent = Intent(Settings.ACTION_REQUEST_IGNORE_BATTERY_OPTIMIZATIONS).apply {
            data = Uri.parse("package:$packageName")
        }
        runCatching { ActivityCompat.startActivity(this, intent, null) }.onFailure {
            // Fallback: abrir la lista de apps con optimización de batería.
            runCatching {
                startActivity(
                    Intent(Settings.ACTION_IGNORE_BATTERY_OPTIMIZATION_SETTINGS)
                )
            }
        }
    }

    companion object {
        private const val REQUEST_NOTIFICATIONS = 4412
    }
}