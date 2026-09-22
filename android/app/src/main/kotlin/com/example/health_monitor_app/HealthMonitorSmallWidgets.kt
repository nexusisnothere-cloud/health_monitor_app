package com.example.health_monitor_app

import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.SharedPreferences
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetProvider

private fun updateWidget(
    context: Context,
    manager: AppWidgetManager,
    ids: IntArray,
    data: SharedPreferences,
    layout: Int,
    valueId: Int,
    value: String,
    labelId: Int,
    label: String,
) {
    ids.forEach { id ->
        val views = RemoteViews(context.packageName, layout).apply {
            setTextViewText(valueId, value)
            setTextViewText(labelId, label)
        }
        manager.updateAppWidget(id, views)
    }
}

class HealthMonitorStepsWidgetProvider : HomeWidgetProvider() {
    override fun onUpdate(context: Context, manager: AppWidgetManager, ids: IntArray, data: SharedPreferences) {
        updateWidget(context, manager, ids, data, R.layout.health_steps_widget, R.id.widget_value, "${data.getInt("steps", 0)}", R.id.widget_label, "pasos · ${data.getString("kilometers", "0.0")} km")
    }
}

class HealthMonitorCaloriesWidgetProvider : HomeWidgetProvider() {
    override fun onUpdate(context: Context, manager: AppWidgetManager, ids: IntArray, data: SharedPreferences) {
        updateWidget(context, manager, ids, data, R.layout.health_calories_widget, R.id.widget_value, data.getString("calories", "0") ?: "0", R.id.widget_label, "kcal quemadas")
    }
}

class HealthMonitorWaterWidgetProvider : HomeWidgetProvider() {
    override fun onUpdate(context: Context, manager: AppWidgetManager, ids: IntArray, data: SharedPreferences) {
        updateWidget(context, manager, ids, data, R.layout.health_water_widget, R.id.widget_value, data.getString("waterLiters", "0.0") ?: "0.0", R.id.widget_label, "litros de agua")
    }
}

class HealthMonitorMotivationWidgetProvider : HomeWidgetProvider() {
    override fun onUpdate(context: Context, manager: AppWidgetManager, ids: IntArray, data: SharedPreferences) {
        updateWidget(context, manager, ids, data, R.layout.health_motivation_widget, R.id.widget_value, data.getString("motivation", "Cada paso cuenta.") ?: "Cada paso cuenta.", R.id.widget_label, "Health Monitor")
    }
}
