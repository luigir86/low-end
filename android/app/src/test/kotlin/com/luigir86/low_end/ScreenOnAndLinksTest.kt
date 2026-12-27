package com.luigir86.low_end

import android.app.Activity
import android.content.Intent
import android.net.Uri
import android.view.WindowManager
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.Robolectric
import org.robolectric.RobolectricTestRunner
import org.robolectric.Shadows.shadowOf
import org.robolectric.annotation.Config

// The screen kept on while something plays, and the links in the settings,
// done by the app itself (no plugin).
@RunWith(RobolectricTestRunner::class)
@Config(sdk = [34])
class ScreenOnAndLinksTest {
    private val keepOn = WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON

    @Test
    fun theScreenIsKeptOnAndLetGo() {
        val host = Robolectric.buildActivity(Activity::class.java).setup().get()
        val dart = FakeMessenger()
        ScreenOn.attach(host, dart)
        dart.call("low_end/screen", "keepOn", true)
        assertEquals(keepOn, host.window.attributes.flags and keepOn)
        dart.call("low_end/screen", "keepOn", false)
        assertEquals(0, host.window.attributes.flags and keepOn)
    }

    @Test
    fun aLinkOpensInTheBrowser() {
        val host = Robolectric.buildActivity(Activity::class.java).setup().get()
        val dart = FakeMessenger()
        OpenLinks.attach(host, dart)
        val url = "https://play.google.com/store/apps/details?id=com.luigir86.low_end"
        assertEquals(true, dart.call("low_end/links", "open", url))
        val view = shadowOf(host).nextStartedActivity
        assertEquals(Intent.ACTION_VIEW, view.action)
        assertEquals(Uri.parse(url), view.data)
    }

    @Test
    fun onlyWebAddressesAreOpened() {
        val host = Robolectric.buildActivity(Activity::class.java).setup().get()
        val dart = FakeMessenger()
        OpenLinks.attach(host, dart)
        assertEquals(false, dart.call("low_end/links", "open", "file:///sdcard/x"))
        assertNull(shadowOf(host).nextStartedActivity)
    }

    @Test
    fun theLinkThatOpensTheAppIsPassedOnWhole() {
        // A song in F sharp minor, with an "&" in its title: nothing of it is
        // decoded on the way (lib/features/songs/song_link.dart reads it).
        val song = "lowend://song?title=Rock%20%26%20Roll&key=F%23m&chords=i-bVI-iv-V7&bpm=90"
        assertEquals(song, OpenLinks.ownLink(Intent(Intent.ACTION_VIEW, Uri.parse(song))))
        assertNull(OpenLinks.ownLink(Intent(Intent.ACTION_VIEW, Uri.parse("content://a/b.mp3"))))
        assertNull(OpenLinks.ownLink(Intent(Intent.ACTION_MAIN)))
        assertNull(OpenLinks.ownLink(null))
    }

    @Test
    fun aLinkIsNotOpenedAgainWithTheApp() {
        val link = Intent(Intent.ACTION_VIEW, Uri.parse("lowend://song?title=X"))
        assertEquals(false, OpenLinks.seenBefore(link, restored = false))
        assertEquals(true, OpenLinks.seenBefore(link, restored = true))
        link.addFlags(Intent.FLAG_ACTIVITY_LAUNCHED_FROM_HISTORY)
        assertEquals(true, OpenLinks.seenBefore(link, restored = false))
    }

    @Test
    fun otherCallsAreNotImplemented() {
        val host = Robolectric.buildActivity(Activity::class.java).setup().get()
        val dart = FakeMessenger()
        ScreenOn.attach(host, dart)
        OpenLinks.attach(host, dart)
        assertEquals("notImplemented", (dart.call("low_end/screen", "other") as FakeMessenger.Failure).code)
        assertEquals("notImplemented", (dart.call("low_end/links", "other") as FakeMessenger.Failure).code)
    }
}
