package app.beam.beam

import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.SharedPreferences
import android.net.Uri
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetBackgroundIntent
import es.antonborri.home_widget.HomeWidgetProvider

class HabitWidgetProvider : HomeWidgetProvider() {
    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
        widgetData: SharedPreferences
    ) {
        appWidgetIds.forEach { widgetId ->
            val views = RemoteViews(context.packageName, R.layout.habit_widget).apply {
                val habitName = widgetData.getString("habit_name", "No habits today")
                val habitStats = widgetData.getString("habit_stats", "Stay consistent!")
                val isDone = widgetData.getBoolean("habit_done", false)

                setTextViewText(R.id.habit_name, habitName)
                setTextViewText(R.id.habit_stats, habitStats)

                if (isDone) {
                    // Update UI for done state
                    setTextViewText(R.id.widget_title, "Well done!")
                    setViewVisibility(R.id.complete_button, android.view.View.GONE)
                } else {
                    setTextViewText(R.id.widget_title, "Next Habit")
                    setViewVisibility(R.id.complete_button, android.view.View.VISIBLE)
                    
                    val backgroundIntent = HomeWidgetBackgroundIntent.getBroadcast(
                        context,
                        Uri.parse("beam://complete?id=${widgetData.getInt("habit_id", -1)}")
                    )
                    setOnClickPendingIntent(R.id.complete_button, backgroundIntent)
                }
            }
            appWidgetManager.updateAppWidget(widgetId, views)
        }
    }
}
