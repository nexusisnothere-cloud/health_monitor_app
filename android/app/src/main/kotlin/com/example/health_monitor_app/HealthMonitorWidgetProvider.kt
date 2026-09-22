package com.example.health_monitor_app

import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.SharedPreferences
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetProvider

class HealthMonitorWidgetProvider : HomeWidgetProvider() {
    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
        widgetData: SharedPreferences,
    ) {
        appWidgetIds.forEach { widgetId ->
            val views = RemoteViews(context.packageName, R.layout.health_monitor_widget).apply {
                setTextViewText(R.id.widget_steps, "${widgetData.getInt("steps", 0)} pasos")
                setTextViewText(
                    R.id.widget_distance,
                    "${widgetData.getString("kilometers", "0.0")} km",
                )
                setTextViewText(
                    R.id.widget_calories,
                    "${widgetData.getString("calories", "0")} kcal",
                )
                setTextViewText(
                    R.id.widget_water,
                    "${widgetData.getString("waterLiters", "0.0")} L agua",
                )
                setTextViewText(
                    R.id.widget_motivation,
                    widgetData.getString(
                        "motivation",
                        "Cada paso cuenta.",
                    ),
                )
            }
            appWidgetManager.updateAppWidget(widgetId, views)
        }
    }
}
