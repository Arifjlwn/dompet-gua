package com.dompetgua.dompet_gua

import android.app.Notification
import android.content.Context
import android.service.notification.NotificationListenerService
import android.service.notification.StatusBarNotification
import org.json.JSONArray
import org.json.JSONObject

class BankNotificationListener : NotificationListenerService() {

    companion object {
        private const val PREFS_NAME = "dompetgua_bank_notif_prefs"
        private const val KEY_PENDING = "pending_notifs"
        private const val KEY_LAST_SIG = "last_sig"
        private const val KEY_LAST_TIME = "last_time"

        var onLiveNotification: ((String) -> Unit)? = null

        private val TARGET_PACKAGES = setOf(
            "com.bca",
            "com.bca.mybca.omni.android",
            "id.co.bankmandiri.livin",
            "id.co.bri.brimo",
            "src.com.bni",
            "id.co.bni.wondr",
            "id.co.seabank.mobile",
            "com.jago.digitalBanking",
            "com.bcadigital.blu",
            "com.bankbsi.superapp",
            "id.co.cimbniaga.mobile.android",
            "com.btpn.dc",
            "com.gojek.app",
            "com.gopay.app",
            "ovo.id",
            "id.dana",
            "com.shopee.id",
            "com.shopeepay.id",
            "com.telkom.mwallet"
        )

        fun consumePending(context: Context): List<String> {
            val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            val raw = prefs.getString(KEY_PENDING, "[]") ?: "[]"
            val result = mutableListOf<String>()
            try {
                val arr = JSONArray(raw)
                for (i in 0 until arr.length()) {
                    result.add(arr.getJSONObject(i).toString())
                }
            } catch (_: Exception) {
            }
            prefs.edit().remove(KEY_PENDING).apply()
            return result
        }

        private fun enqueueNotification(context: Context, item: JSONObject) {
            val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            val raw = prefs.getString(KEY_PENDING, "[]") ?: "[]"
            val arr = try {
                JSONArray(raw)
            } catch (_: Exception) {
                JSONArray()
            }
            arr.put(item)
            val trimmed = JSONArray()
            val start = maxOf(0, arr.length() - 30)
            for (i in start until arr.length()) {
                trimmed.put(arr.getJSONObject(i))
            }
            prefs.edit().putString(KEY_PENDING, trimmed.toString()).apply()
        }
    }

    override fun onNotificationPosted(sbn: StatusBarNotification?) {
        val notification = sbn?.notification ?: return
        val pkg = sbn.packageName ?: return
        if (pkg == applicationContext.packageName) return

        val extras = notification.extras ?: return
        val title = extras.getCharSequence(Notification.EXTRA_TITLE)?.toString()?.trim().orEmpty()
        val bigText = extras.getCharSequence(Notification.EXTRA_BIG_TEXT)?.toString()?.trim().orEmpty()
        val normalText = extras.getCharSequence(Notification.EXTRA_TEXT)?.toString()?.trim().orEmpty()
        val body = if (bigText.isNotEmpty()) bigText else normalText

        if (title.isEmpty() && body.isEmpty()) return

        val combinedLower = "$title $body".lowercase()
        val hasCurrencyHint = combinedLower.contains("rp") || combinedLower.contains("idr")
        val isKnownBankPkg = TARGET_PACKAGES.contains(pkg)

        if (!isKnownBankPkg && !hasCurrencyHint) return

        val prefs = applicationContext.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        val sig = "$pkg|$title|$body"
        val now = System.currentTimeMillis()
        val lastSig = prefs.getString(KEY_LAST_SIG, "")
        val lastTime = prefs.getLong(KEY_LAST_TIME, 0L)
        if (sig == lastSig && (now - lastTime) < 10_000L) {
            return
        }
        prefs.edit().putString(KEY_LAST_SIG, sig).putLong(KEY_LAST_TIME, now).apply()

        val payload = JSONObject().apply {
            put("packageName", pkg)
            put("title", title)
            put("body", body)
            put("timestamp", now)
        }
        val jsonStr = payload.toString()

        val liveCallback = onLiveNotification
        if (liveCallback != null) {
            liveCallback.invoke(jsonStr)
        } else {
            enqueueNotification(applicationContext, payload)
        }
    }
}