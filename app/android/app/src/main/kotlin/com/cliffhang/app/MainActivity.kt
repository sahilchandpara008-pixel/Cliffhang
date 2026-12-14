package com.cliffhang.app

import android.app.Activity
import android.content.ActivityNotFoundException
import android.content.Intent
import android.net.Uri
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

/**
 * UPI Intent bridge (used only by the direct-APK build with PAYMENT_MODE=upi).
 * Opens the phone's UPI app chooser and hands the UPI app's reply back to Flutter.
 * The reply is also saved on the phone first, so it is not lost if Flutter restarts.
 */
class MainActivity : FlutterActivity() {
    private val channelName = "cliffhang/upi"
    private val requestCode = 4021
    private var pending: MethodChannel.Result? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName).setMethodCallHandler { call, result ->
            when (call.method) {
                "pay" -> startUpi(call.argument<String>("uri"), result)
                "lastResponse" -> result.success(
                    getSharedPreferences("cliffhang_upi", MODE_PRIVATE).getString("last", null)
                )
                else -> result.notImplemented()
            }
        }
    }

    private fun startUpi(uri: String?, result: MethodChannel.Result) {
        if (uri == null || !uri.startsWith("upi://pay")) {
            result.error("bad_uri", "Not a UPI payment link", null)
            return
        }
        val intent = Intent(Intent.ACTION_VIEW, Uri.parse(uri))
        val chooser = Intent.createChooser(intent, "Pay with")
        if (intent.resolveActivity(packageManager) == null) {
            result.success(mapOf("status" to "no_app", "response" to ""))
            return
        }
        pending?.success(mapOf("status" to "replaced", "response" to ""))
        pending = result
        try {
            @Suppress("DEPRECATION")
            startActivityForResult(chooser, requestCode)
        } catch (e: ActivityNotFoundException) {
            pending = null
            result.success(mapOf("status" to "no_app", "response" to ""))
        }
    }

    @Deprecated("Deprecated in Java")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        @Suppress("DEPRECATION")
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode != this.requestCode) return
        val response = data?.getStringExtra("response") ?: ""
        getSharedPreferences("cliffhang_upi", MODE_PRIVATE).edit().putString("last", response).apply()
        pending?.success(
            mapOf("status" to if (resultCode == Activity.RESULT_OK) "ok" else "cancelled", "response" to response)
        )
        pending = null
    }
}
