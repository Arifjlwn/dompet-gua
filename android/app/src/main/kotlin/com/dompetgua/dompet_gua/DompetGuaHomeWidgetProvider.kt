package com.dompetgua.dompet_gua

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.os.Build
import android.widget.RemoteViews

class DompetGuaHomeWidgetProvider : AppWidgetProvider() {

    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray
    ) {
        for (appWidgetId in appWidgetIds) {
            updateSingleWidget(context, appWidgetManager, appWidgetId)
        }
    }

    companion object {
        private const val PREFS_NAME = "dg_home_widget_prefs"

        fun saveAndRefresh(
            context: Context,
            safeText: String,
            dailyText: String,
            balanceText: String
        ) {
            context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
                .edit()
                .putString("safe_text", safeText)
                .putString("daily_text", dailyText)
                .putString("balance_text", balanceText)
                .apply()

            val manager = AppWidgetManager.getInstance(context)
            val ids = manager.getAppWidgetIds(
                ComponentName(context, DompetGuaHomeWidgetProvider::class.java)
            )
            for (id in ids) {
                updateSingleWidget(context, manager, id)
            }
        }

        private fun buildIntent(
            context: Context,
            action: String?,
            reqCode: Int
        ): PendingIntent {
            val intent = Intent(context, MainActivity::class.java).apply {
                flags = Intent.FLAG_ACTIVITY_SINGLE_TOP or Intent.FLAG_ACTIVITY_CLEAR_TOP
                if (action != null) {
                    putExtra("dg_quick_action", action)
                }
            }
            val flags = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            } else {
                PendingIntent.FLAG_UPDATE_CURRENT
            }
            return PendingIntent.getActivity(context, reqCode, intent, flags)
        }

        private fun updateSingleWidget(
            context: Context,
            manager: AppWidgetManager,
            appWidgetId: Int
        ) {
            val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            val safeText = prefs.getString("safe_text", "Rp 0") ?: "Rp 0"
            val dailyText = prefs.getString("daily_text", "Rp 0/hr") ?: "Rp 0/hr"
            val balanceText = prefs.getString("balance_text", "Rp 0") ?: "Rp 0"

            val views = RemoteViews(context.packageName, R.layout.dompetgua_home_widget).apply {
                setTextViewText(R.id.tv_widget_safe, safeText)
                setTextViewText(R.id.tv_widget_daily, dailyText)
                setTextViewText(R.id.tv_widget_balance, balanceText)
                setOnClickPendingIntent(R.id.widget_root, buildIntent(context, null, 500))
                setOnClickPendingIntent(
                    R.id.btn_widget_add,
                    buildIntent(context, "quick_add_tx", 501)
                )
                setOnClickPendingIntent(
                    R.id.btn_widget_scan,
                    buildIntent(context, "quick_scan_receipt", 502)
                )
            }
            manager.updateAppWidget(appWidgetId, views)
        }
    }
}