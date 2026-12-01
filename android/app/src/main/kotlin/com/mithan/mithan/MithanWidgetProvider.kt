package com.mithan.mithan

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.Intent
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetProvider
import android.content.SharedPreferences

class MithanWidgetProvider : HomeWidgetProvider() {
    override fun onUpdate(context: Context, appWidgetManager: AppWidgetManager, appWidgetIds: IntArray, widgetData: SharedPreferences) {
        for (id in appWidgetIds) {
            val v = RemoteViews(context.packageName, R.layout.mithan_widget)
            v.setTextViewText(R.id.w_next_name, widgetData.getString("next_name", "مِئذان") ?: "مِئذان")
            v.setTextViewText(R.id.w_next_time, widgetData.getString("next_time", "--:--") ?: "--:--")
            v.setTextViewText(R.id.w_city, widgetData.getString("city", "") ?: "")
            val ids = intArrayOf(R.id.w_t0, R.id.w_t2, R.id.w_t3, R.id.w_t4, R.id.w_t5)
            val keys = arrayOf("t0", "t2", "t3", "t4", "t5")
            val names = arrayOf("F", "D", "A", "M", "I")
            for (k in ids.indices) {
                v.setTextViewText(ids[k], names[k] + "\n" + (widgetData.getString(keys[k], "-") ?: "-"))
            }
            val launch = context.packageManager.getLaunchIntentForPackage(context.packageName)
            if (launch != null) {
                val pi = PendingIntent.getActivity(context, 0, launch, PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT)
                v.setOnClickPendingIntent(R.id.w_root, pi)
            }
            appWidgetManager.updateAppWidget(id, v)
        }
    }
}
