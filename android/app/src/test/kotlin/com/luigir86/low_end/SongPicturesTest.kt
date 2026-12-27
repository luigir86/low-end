package com.luigir86.low_end

import android.app.Activity
import android.content.Intent
import android.net.Uri
import android.os.Looper
import android.provider.MediaStore
import androidx.core.content.FileProvider
import java.io.File
import org.junit.Assert.assertArrayEquals
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Before
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.Robolectric
import org.robolectric.RobolectricTestRunner
import org.robolectric.Shadows.shadowOf
import org.robolectric.annotation.Config

// The QR code of a song as a picture: what Share sends is what Low End takes
// when the picture is shared to it (SongPictures, TakeProvider).
@RunWith(RobolectricTestRunner::class)
@Config(sdk = [34])
class SongPicturesTest {
    private lateinit var host: Activity
    private lateinit var dart: FakeMessenger
    private val picture = ByteArray(3000) { (it * 7).toByte() }

    @Before
    fun setUp() {
        forgetProviderFolders()
        host = Robolectric.buildActivity(Activity::class.java).setup().get()
        dart = FakeMessenger()
        SongPictures.attach(host, dart)
        serveTakes(host)
    }

    private fun finish() {
        SongPictures.worker.submit {}.get()
        shadowOf(Looper.getMainLooper()).idle()
    }

    private fun lend(name: String): Uri {
        val folder = File(host.cacheDir, "shared-takes").apply { mkdirs() }
        File(folder, name).writeBytes(picture)
        return FileProvider.getUriForFile(host, host.packageName + ".takes", File(folder, name))
    }

    @Test
    fun aSharedPictureGoesWithItsMessageAndComesBack() {
        val message = mapOf("picture" to picture, "name" to "Blue: Bossa", "text" to "chords and link")
        assertEquals(true, dart.call("low_end/song_pictures", "share", message))
        @Suppress("DEPRECATION")
        val send = shadowOf(host).nextStartedActivity.getParcelableExtra<Intent>(Intent.EXTRA_INTENT)!!
        assertEquals("image/png", send.type)
        assertEquals("chords and link", send.getStringExtra(Intent.EXTRA_TEXT))
        val uri = SongPictures.pictureOf(send)!!
        assertEquals("image/png", host.contentResolver.getType(uri))
        assertTrue(uri.toString().endsWith("Blue_%20Bossa.png"))

        // Before the app listens it waits; then it goes straight there.
        assertTrue(SongPictures.take(host, send))
        finish()
        val waiting = dart.call("low_end/song_pictures", "ready") as List<*>
        assertArrayEquals(picture, waiting.single() as ByteArray)
        assertTrue(SongPictures.take(host, send))
        finish()
        assertArrayEquals(picture, dart.sent.single { it.second == "open" }.third as ByteArray)
    }

    @Test
    fun onlyASharedPictureIsTaken() {
        val uri = Uri.parse("content://chat/1")
        val audio = Intent(Intent.ACTION_SEND).setType("audio/mpeg").putExtra(Intent.EXTRA_STREAM, uri)
        assertFalse(SongPictures.take(host, audio))
        assertFalse(SongPictures.take(host, Intent(Intent.ACTION_SEND).setType("image/png")))
        assertFalse(SongPictures.take(host, Intent(Intent.ACTION_VIEW, Uri.parse("lowend://song?title=X"))))
        assertFalse(SongPictures.take(host, null))
    }

    @Test
    fun aPictureThatCannotBeReadIsSaid() {
        dart.call("low_end/song_pictures", "ready")
        val send = Intent(Intent.ACTION_SEND).setType("image/png")
            .putExtra(Intent.EXTRA_STREAM, Uri.parse("content://nobody.here/a.png"))
        assertTrue(SongPictures.take(host, send))
        finish()
        assertNull(dart.sent.single { it.second == "open" }.third)
    }

    @Test
    fun thePhotoWindowNeedsNoPermission() {
        assertEquals(MediaStore.ACTION_PICK_IMAGES, SongPictures.chooser().action)
        assertEquals("image/*", SongPictures.chooser().type)
    }

    @Test
    @Config(sdk = [30])
    fun beforeAndroid13TheDocumentsAreUsed() {
        assertEquals(Intent.ACTION_OPEN_DOCUMENT, SongPictures.chooser().action)
    }
}
