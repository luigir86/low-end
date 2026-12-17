package com.luigir86.low_end

import android.app.Activity
import android.content.ActivityNotFoundException
import android.content.Intent
import android.net.Uri
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel

// The links in the settings and in About (lib/app/about.dart): each address
// goes to the app that opens it, the browser or Google Play. False if the
// phone has none.
object OpenLinks {
    fun attach(host: Activity, messenger: BinaryMessenger) {
        MethodChannel(messenger, "low_end/links").setMethodCallHandler { call, result ->
            if (call.method == "open") {
                val url = call.arguments as String
                if (!url.startsWith("https://")) {
                    result.success(false)
                    return@setMethodCallHandler
                }
                try {
                    host.startActivity(view(url))
                    result.success(true)
                } catch (_: ActivityNotFoundException) {
                    result.success(false)
                }
            } else {
                result.notImplemented()
            }
        }
    }

    internal fun view(url: String) = Intent(Intent.ACTION_VIEW, Uri.parse(url))
        .addCategory(Intent.CATEGORY_BROWSABLE)
}
