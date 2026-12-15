package com.dompetgua.dompet_gua

import android.content.Intent
import android.net.Uri
import android.os.Build
import android.os.Bundle
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import org.json.JSONObject
import java.io.File
import java.io.FileOutputStream

class MainActivity : FlutterFragmentActivity() {
    private val shareChannelName = "id.dompetgua.app/share_capture"
    private val widgetChannelName = "id.dompetgua.app/widgets"
    private var shareChannel: MethodChannel? = null
    private var widgetChannel: MethodChannel? = null
    private val pendingShares = mutableListOf<String>()
    private var pendingQuickAction: String? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        handleIncomingIntent(intent)
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        handleIncomingIntent(intent)
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val sChannel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, shareChannelName)
        shareChannel = sChannel

        sChannel.setMethodCallHandler { call, result ->
            when (call.method) {
                "consumePendingShares" -> {
                    val items = pendingShares.toList()
                    pendingShares.clear()
                    result.success(items)
                }
                else -> result.notImplemented()
            }
        }

        val wChannel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, widgetChannelName)
        widgetChannel = wChannel

        wChannel.setMethodCallHandler { call, result ->
            when (call.method) {
                "updateWidgets" -> {
                    val safeText = call.argument<String>("safeText") ?: "Rp 0"
                    val dailyText = call.argument<String>("dailyText") ?: "Rp 0/hr"
                    val balanceText = call.argument<String>("balanceText") ?: "Rp 0"
                    val taskbarEnabled = call.argument<Boolean>("taskbarEnabled") ?: true

                    DompetGuaHomeWidgetProvider.saveAndRefresh(
                        this,
                        safeText,
                        dailyText,
                        balanceText
                    )
                    if (taskbarEnabled) {
                        TaskbarNotificationHelper.showOrUpdate(this, safeText, dailyText)
                    } else {
                        TaskbarNotificationHelper.cancel(this)
                    }
                    result.success(true)
                }
                "cancelTaskbar" -> {
                    TaskbarNotificationHelper.cancel(this)
                    result.success(true)
                }
                "consumePendingQuickAction" -> {
                    val act = pendingQuickAction
                    pendingQuickAction = null
                    result.success(act)
                }
                else -> result.notImplemented()
            }
        }
    }

    private fun handleIncomingIntent(intent: Intent?) {
        if (intent == null) return

        val quickAction = intent.getStringExtra("dg_quick_action")
        if (!quickAction.isNullOrEmpty()) {
            intent.removeExtra("dg_quick_action")
            val ch = widgetChannel
            if (ch != null) {
                runOnUiThread {
                    ch.invokeMethod("onQuickAction", quickAction)
                }
            } else {
                pendingQuickAction = quickAction
            }
            return
        }

        if (intent.action != Intent.ACTION_SEND) return
        val mimeType = intent.type ?: return

        val payload = JSONObject()
        if (mimeType.startsWith("image/")) {
            val uri: Uri? = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                intent.getParcelableExtra(Intent.EXTRA_STREAM, Uri::class.java)
            } else {
                @Suppress("DEPRECATION")
                intent.getParcelableExtra(Intent.EXTRA_STREAM)
            }
            val copiedPath = uri?.let { copyUriToCache(it) } ?: return
            payload.put("kind", "image")
            payload.put("path", copiedPath)
        } else if (mimeType == "text/plain") {
            val sharedText = intent.getStringExtra(Intent.EXTRA_TEXT).orEmpty().trim()
            val subject = intent.getStringExtra(Intent.EXTRA_SUBJECT).orEmpty().trim()
            if (sharedText.isEmpty() && subject.isEmpty()) return
            payload.put("kind", "text")
            payload.put("title", subject)
            payload.put("body", sharedText)
        } else {
            return
        }

        val jsonStr = payload.toString()
        val ch = shareChannel
        if (ch != null) {
            runOnUiThread {
                ch.invokeMethod("onSharedPayload", jsonStr)
            }
        } else {
            pendingShares.add(jsonStr)
        }
        intent.action = Intent.ACTION_MAIN
    }

    private fun copyUriToCache(uri: Uri): String? {
        return try {
            val input = contentResolver.openInputStream(uri) ?: return null
            val outFile = File(cacheDir, "shared_receipt_${System.currentTimeMillis()}.jpg")
            input.use { inp ->
                FileOutputStream(outFile).use { out ->
                    inp.copyTo(out)
                }
            }
            outFile.absolutePath
        } catch (_: Exception) {
            null
        }
    }
}