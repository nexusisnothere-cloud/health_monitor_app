package com.example.health_monitor_app

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent

/// Recibe el disparo diario de AlarmManager y la señal de reinicio del
/// teléfono. Los recordatorios de agua, sueño y metas vuelven a programarse
/// solos después de apagar y encender el dispositivo.
class ReminderReceiver : BroadcastReceiver() {
    companion object {
        const val ACTION_SHOW = "com.example.health_monitor_app.SHOW_REMINDER"
    }

    override fun onReceive(context: Context, intent: Intent) {
        when (intent.action) {
            ACTION_SHOW -> {
                val id = intent.getIntExtra("id", 0)
                val prefs =
                    context.getSharedPreferences("vitals_reminders", Context.MODE_PRIVATE)
                val raw = prefs.getString("r$id", null) ?: return
                val parts = raw.split("|", limit = 4)
                if (parts.size != 4) return
                VitalsNotifications.show(
                    context,
                    1000 + id,
                    parts[2],
                    parts[3],
                    VitalsNotifications.CHANNEL_REMINDERS,
                )
            }
            Intent.ACTION_BOOT_COMPLETED ->
                VitalsNotifications.rescheduleAll(context)
        }
    }
}
