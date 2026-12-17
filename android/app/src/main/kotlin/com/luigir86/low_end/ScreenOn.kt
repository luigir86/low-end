package com.luigir86.low_end

import android.app.Activity
import android.view.WindowManager
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel

// Keeps the screen on while something plays or the tuner listens
// (lib/app/screen_awake.dart): with the phone on the music stand, the ring of
// beats and the strobe must not go dark. The window's own flag needs no
// permission and ends with the app's window.
object ScreenOn {
    fun attach(host: Activity, messenger: BinaryMessenger) {
        MethodChannel(messenger, "low_end/screen").setMethodCallHandler { call, result ->
            if (call.method == "keepOn") {
                val flag = WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON
                if (call.arguments == true) host.window.addFlags(flag) else host.window.clearFlags(flag)
                result.success(null)
            } else {
                result.notImplemented()
            }
        }
    }
}
