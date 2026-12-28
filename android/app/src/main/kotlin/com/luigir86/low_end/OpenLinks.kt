package com.luigir86.low_end

import android.app.Activity
import android.content.ActivityNotFoundException
import android.content.Intent
import android.net.Uri
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel

// The links in the settings and in About (lib/app/about.dart): each address
// goes to the app that opens it, the browser or Google Play. False if the
// phone has none. And the links that open the app (MainActivity).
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

    /**
     * The app's own link in [intent] (lowend://action/..., lowend://song?...),
     * whole, or null. audio_service, which starts the Flutter engine, would
     * pass on only its path and its query already decoded: a song's link has
     * no path, and "F#m" or an "&" in its title would cut it.
     */
    internal fun ownLink(intent: Intent?): String? =
        intent?.data?.takeIf { it.scheme == "lowend" }?.toString()

    /**
     * Whether the phone opens the app again with an [intent] already dealt
     * with: from the recent apps, or with the screen it had put away
     * ([restored]).
     */
    internal fun seenBefore(intent: Intent?, restored: Boolean) =
        restored || (intent?.flags ?: 0) and Intent.FLAG_ACTIVITY_LAUNCHED_FROM_HISTORY != 0

    internal fun view(url: String) = Intent(Intent.ACTION_VIEW, Uri.parse(url))
        .addCategory(Intent.CATEGORY_BROWSABLE)
}
