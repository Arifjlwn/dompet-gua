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
    private val channelName = "id.dompetgua.app/share_capture"
    private var methodChannel: MethodChannel? = null
    private val pendingShares = mutableListOf<String>()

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
        val channel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName)
        methodChannel = channel

        channel.setMethodCallHandler { call, result ->
            when (call.method) {
                "consumePendingShares" -> {
                    val items = pendingShares.toList()
                    pendingShares.clear()
                    result.success(items)
                }
                else -> result.notImplemented()
            }
        }
    }

    private fun handleIncomingIntent(intent: Intent?) {
        if (intent == null || intent.action != Intent.ACTION_SEND) return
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
        val ch = methodChannel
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