package com.example.health_monitor_app

import android.app.AlarmManager
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.os.Build
import androidx.core.app.NotificationCompat
import androidx.core.content.ContextCompat
import java.util.Calendar

/// Servicio nativo de notificaciones de Vitals.
///
/// Crea los canales, muestra avisos y programa recordatorios diarios con
/// AlarmManager (inexactos: respetan Doze y no piden permisos de alarma
/// exacta). Los recordatorios se guardan en SharedPreferences para poder
/// reprogramarlos después de reiniciar el teléfono.
object VitalsNotifications {
    const val CHANNEL_GOALS = "vitals_goals"
    const val CHANNEL_REMINDERS = "vitals_reminders"
    const val CHANNEL_UPDATES = "vitals_updates"

    /** Id fijo del aviso de version nueva (reutilizable al actualizar). */
    const val NOTIFICATION_UPDATE_ID = 6000

    private const val PREFS = "vitals_reminders"
    private const val REQUEST_CODE_BASE = 700

    fun ensureChannels(context: Context) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return
        val manager =
            context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        val specs = listOf(
            CHANNEL_GOALS to "Metas cumplidas",
            CHANNEL_REMINDERS to "Recordatorios de salud",
            CHANNEL_UPDATES to "Actualizaciones de la app",
        )
        for ((id, name) in specs) {
            val channel = NotificationChannel(
                id,
                name,
                NotificationManager.IMPORTANCE_HIGH,
            ).apply {
                description = "Avisos de la app Vitals"
                enableLights(true)
            }
            manager.createNotificationChannel(channel)
        }
    }

    private fun hasPermission(context: Context): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.TIRAMISU) return true
        return ContextCompat.checkSelfPermission(
            context,
            android.Manifest.permission.POST_NOTIFICATIONS,
        ) == android.content.pm.PackageManager.PERMISSION_GRANTED
    }

    fun show(
        context: Context,
        id: Int,
        title: String,
        body: String,
        channelId: String,
    ) {
        if (!hasPermission(context)) return
        ensureChannels(context)
        val launch = context.packageManager
            .getLaunchIntentForPackage(context.packageName)
        val pending = if (launch != null) {
            PendingIntent.getActivity(
                context,
                id,
                launch,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
            )
        } else {
            null
        }
        val notification = NotificationCompat.Builder(context, channelId)
            .setSmallIcon(android.R.drawable.ic_menu_day)
            .setContentTitle(title)
            .setContentText(body)
            .setStyle(NotificationCompat.BigTextStyle().bigText(body))
            .setPriority(NotificationCompat.PRIORITY_HIGH)
            .setCategory(NotificationCompat.CATEGORY_REMINDER)
            .setAutoCancel(true)
            .setContentIntent(pending)
            .build()
        val manager =
            context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        runCatching { manager.notify(id, notification) }
    }

    /// Programa un aviso diario a [hour]:[minute] (hora local del teléfono,
    /// p. ej. medianoche CDMX). Mismo [id] = misma alarma reprogramada.
    fun scheduleDaily(
        context: Context,
        id: Int,
        hour: Int,
        minute: Int,
        title: String,
        body: String,
    ) {
        val prefs = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
        prefs.edit()
            .putString("r$id", "$hour|$minute|$title|$body")
            .apply()
        reschedule(context, id, hour, minute, title, body)
    }

    fun cancelDaily(context: Context, id: Int) {
        val prefs = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
        prefs.edit().remove("r$id").apply()
        val alarmManager =
            context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        alarmManager.cancel(pendingIntent(context, id))
    }

    /// Reprograma todos los recordatorios tras un reinicio del teléfono.
    fun rescheduleAll(context: Context) {
        val prefs = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
        for ((key, value) in prefs.all) {
            val id = key.removePrefix("r").toIntOrNull() ?: continue
            val parts = (value as String).split("|", limit = 4)
            if (parts.size != 4) continue
            reschedule(context, id, parts[0].toInt(), parts[1].toInt(), parts[2], parts[3])
        }
    }

    private fun reschedule(
        context: Context,
        id: Int,
        hour: Int,
        minute: Int,
        title: String,
        body: String,
    ) {
        val alarmManager =
            context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        val next = Calendar.getInstance().apply {
            set(Calendar.HOUR_OF_DAY, hour)
            set(Calendar.MINUTE, minute)
            set(Calendar.SECOND, 0)
            if (timeInMillis <= System.currentTimeMillis()) add(Calendar.DAY_OF_YEAR, 1)
        }
        alarmManager.setInexactRepeating(
            AlarmManager.RTC,
            next.timeInMillis,
            AlarmManager.INTERVAL_DAY,
            pendingIntent(context, id),
        )
    }

    private fun pendingIntent(context: Context, id: Int): PendingIntent {
        val intent = Intent(context, ReminderReceiver::class.java).apply {
            action = ReminderReceiver.ACTION_SHOW
            putExtra("id", id)
        }
        return PendingIntent.getBroadcast(
            context,
            REQUEST_CODE_BASE + id,
            intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
    }
}
