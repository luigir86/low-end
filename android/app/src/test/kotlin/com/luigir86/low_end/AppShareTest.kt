package com.luigir86.low_end

import android.app.Activity
import android.content.Intent
import org.junit.Assert.assertEquals
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.Robolectric
import org.robolectric.RobolectricTestRunner
import org.robolectric.Shadows.shadowOf
import org.robolectric.annotation.Config

// "Share" in the settings: the message goes to the system's share sheet as
// plain text, untouched.
@RunWith(RobolectricTestRunner::class)
@Config(sdk = [34])
class AppShareTest {
    @Test
    fun shareOpensTheChooserWithTheMessage() {
        val host = Robolectric.buildActivity(Activity::class.java).setup().get()
        val dart = FakeMessenger()
        AppShare.attach(host, dart)
        val text = "Low End\n\nAndroid: https://play.google.com/x\niPhone: https://y/"
        assertEquals(true, dart.call("low_end/share", "text", text))
        val chooser = shadowOf(host).nextStartedActivity
        assertEquals(Intent.ACTION_CHOOSER, chooser.action)
        @Suppress("DEPRECATION")
        val send = chooser.getParcelableExtra<Intent>(Intent.EXTRA_INTENT)!!
        assertEquals(Intent.ACTION_SEND, send.action)
        assertEquals("text/plain", send.type)
        assertEquals(text, send.getStringExtra(Intent.EXTRA_TEXT))
    }

    @Test
    fun otherCallsAreNotImplemented() {
        val host = Robolectric.buildActivity(Activity::class.java).setup().get()
        val dart = FakeMessenger()
        AppShare.attach(host, dart)
        assertEquals("notImplemented", (dart.call("low_end/share", "other") as FakeMessenger.Failure).code)
    }
}
