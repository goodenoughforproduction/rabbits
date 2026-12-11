package com.goodenoughforproduction.rabbits

import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.SharedPreferences
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetLaunchIntent
import es.antonborri.home_widget.HomeWidgetProvider
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale

/**
 * Shows today's tasks that are not done yet.
 *
 * The app writes `pending_0..pending_6`, one per upcoming day. Each value is
 * the date (yyyy-MM-dd) on the first line, then one task title per line. The
 * widget picks the slot matching the device date, so it shows the right day
 * after midnight even if the app has not run.
 */
class PendingTasksWidget : HomeWidgetProvider() {

    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
        widgetData: SharedPreferences,
    ) {
        val today = SimpleDateFormat("yyyy-MM-dd", Locale.US).format(Date())
        val titles = pendingFor(widgetData, today)

        val open = HomeWidgetLaunchIntent.getActivity(context, MainActivity::class.java)

        for (id in appWidgetIds) {
            val views = RemoteViews(context.packageName, R.layout.pending_widget)
            when {
                titles == null -> {
                    views.setTextViewText(R.id.widget_title, "Today")
                    views.setTextViewText(R.id.widget_body, "Open Rabbits to refresh")
                }
                titles.isEmpty() -> {
                    views.setTextViewText(R.id.widget_title, "Today")
                    views.setTextViewText(R.id.widget_body, "All done")
                }
                else -> {
                    views.setTextViewText(R.id.widget_title, "Today · ${titles.size} to do")
                    val shown = titles.take(MAX_LINES).joinToString("\n") { "• $it" }
                    val extra = titles.size - MAX_LINES
                    views.setTextViewText(
                        R.id.widget_body,
                        if (extra > 0) "$shown\n+$extra more" else shown,
                    )
                }
            }
            views.setOnClickPendingIntent(R.id.widget_root, open)
            appWidgetManager.updateAppWidget(id, views)
        }
    }

    /** Pending titles for [day], or null if the app has no data for it. */
    private fun pendingFor(prefs: SharedPreferences, day: String): List<String>? {
        for (i in 0 until SLOTS) {
            val lines = prefs.getString("pending_$i", null)?.split("\n") ?: continue
            if (lines.firstOrNull() == day) return lines.drop(1).filter { it.isNotBlank() }
        }
        return null
    }

    private companion object {
        const val SLOTS = 7
        const val MAX_LINES = 8
    }
}
