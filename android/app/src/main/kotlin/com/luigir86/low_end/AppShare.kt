package com.luigir86.low_end

import android.app.Activity
import android.content.Intent
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel

// "Share" in the settings (lib/app/share_app.dart): the system's share sheet
// with the message that recommends Low End, as plain text so that any chat
// app takes it, links included.
object AppShare {
    fun attach(host: Activity, messenger: BinaryMessenger) {
        MethodChannel(messenger, "low_end/share").setMethodCallHandler { call, result ->
            if (call.method == "text") {
                host.startActivity(Intent.createChooser(send(call.arguments as String), null))
                result.success(true)
            } else {
                result.notImplemented()
            }
        }
    }

    internal fun send(text: String) = Intent(Intent.ACTION_SEND).apply {
        type = "text/plain"
        putExtra(Intent.EXTRA_TEXT, text)
    }
}
