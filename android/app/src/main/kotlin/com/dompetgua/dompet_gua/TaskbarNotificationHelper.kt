package com.dompetgua.dompet_gua

import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.os.Build
import android.widget.RemoteViews
import androidx.core.app.NotificationCompat
import androidx.core.app.NotificationManagerCompat

object TaskbarNotificationHelper {
    private const val CHANNEL_ID = "dompetgua_taskbar_quick_v3"
    private const val CHANNEL_NAME = "Widget Taskbar Cepat"
    private const val NOTIF_ID = 880002

    private fun buildActionIntent(
        context: Context,
        action: String,
        reqCode: Int
    ): PendingIntent {
        val intent = Intent(context, MainActivity::class.java).apply {
            flags = Intent.FLAG_ACTIVITY_SINGLE_TOP or Intent.FLAG_ACTIVITY_CLEAR_TOP
            putExtra("dg_quick_action", action)
        }
        val mutability = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        } else {
            PendingIntent.FLAG_UPDATE_CURRENT
        }
        return PendingIntent.getActivity(context, reqCode, intent, mutability)
    }

    fun showOrUpdate(context: Context, safeText: String, dailyText: String) {
        val manager = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val channel = NotificationChannel(
                CHANNEL_ID,
                CHANNEL_NAME,
                NotificationManager.IMPORTANCE_DEFAULT
            ).apply {
                description = "Akses cepat Mutasi, Scan Struk, Cicilan, dan Catat Transaksi"
                setShowBadge(false)
                setSound(null, null)
                enableVibration(false)
            }
            manager.createNotificationChannel(channel)
        }

        val remoteViews = RemoteViews(context.packageName, R.layout.notification_taskbar_widget).apply {
            setTextViewText(R.id.tv_notif_safe, "Sisa Aman: $safeText • $dailyText")
            setOnClickPendingIntent(
                R.id.btn_notif_history,
                buildActionIntent(context, "quick_history", 401)
            )
            setOnClickPendingIntent(
                R.id.btn_notif_scan,
                buildActionIntent(context, "quick_scan_receipt", 402)
            )
            setOnClickPendingIntent(
                R.id.btn_notif_bills,
                buildActionIntent(context, "quick_bills", 403)
            )
            setOnClickPendingIntent(
                R.id.btn_notif_add,
                buildActionIntent(context, "quick_add_tx", 404)
            )
        }

        val notification = NotificationCompat.Builder(context, CHANNEL_ID)
            .setSmallIcon(R.mipmap.launcher_icon)
            .setCustomContentView(remoteViews)
            .setCustomBigContentView(remoteViews)
            .setStyle(NotificationCompat.DecoratedCustomViewStyle())
            .setOngoing(true)
            .setOnlyAlertOnce(true)
            .setShowWhen(false)
            .setSilent(true)
            .setPriority(NotificationCompat.PRIORITY_DEFAULT)
            .setContentIntent(buildActionIntent(context, "quick_add_tx", 400))
            .build()

        try {
            NotificationManagerCompat.from(context).notify(NOTIF_ID, notification)
        } catch (_: SecurityException) {
        }
    }

    fun cancel(context: Context) {
        try {
            NotificationManagerCompat.from(context).cancel(NOTIF_ID)
        } catch (_: Exception) {
        }
    }
}