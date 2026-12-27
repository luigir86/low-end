package com.luigir86.low_end

import android.app.Activity
import android.content.ActivityNotFoundException
import android.content.ClipData
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.provider.MediaStore
import android.util.Log
import androidx.core.content.FileProvider
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel
import java.io.ByteArrayOutputStream
import java.io.File
import java.util.concurrent.Executors

// The QR code of a song as a picture (lib/features/songs/song_pictures_io.dart):
// sent through the share sheet, chosen in the phone's photo window, which
// needs no permission, or shared to Low End from a chat. The code itself is
// written and read in Dart.
object SongPictures {
    internal const val PICK = 4603

    /** Longer than any photo of a phone; the whole picture is read in memory. */
    internal const val MAX_BYTES = 40 * 1024 * 1024

    internal val worker = Executors.newSingleThreadExecutor()
    private val main = Handler(Looper.getMainLooper())
    private var pending: MethodChannel.Result? = null
    private var channel: MethodChannel? = null
    private var ready = false
    private val waiting = mutableListOf<ByteArray?>()

    fun attach(host: Activity, messenger: BinaryMessenger) {
        // A new engine has nobody listening yet, and a window left over from
        // a screen that is gone can no longer answer.
        ready = false
        pending?.success(null)
        pending = null
        val pictures = MethodChannel(messenger, "low_end/song_pictures")
        pictures.setMethodCallHandler { call, result ->
            when (call.method) {
                "ready" -> {
                    ready = true
                    result.success(waiting.toList())
                    waiting.clear()
                }
                "pick" -> pick(host, result)
                "share" -> share(
                    host,
                    call.argument<ByteArray>("picture")!!,
                    call.argument<String>("name")!!,
                    call.argument<String>("text")!!,
                    result,
                )
                else -> result.notImplemented()
            }
        }
        channel = pictures
    }

    private fun pick(host: Activity, result: MethodChannel.Result) {
        if (pending != null) {
            result.error("busy", "The photo window is already open.", null)
            return
        }
        try {
            try {
                host.startActivityForResult(chooser(), PICK)
            } catch (e: ActivityNotFoundException) {
                // A phone without the photo window: its documents.
                host.startActivityForResult(documents(), PICK)
            }
            pending = result
        } catch (e: Exception) {
            result.error("pick", e.message, null)
        }
    }

    /** Android 13's photo window, which shows the app only what is chosen; the
     * documents of the phone before it. */
    internal fun chooser(): Intent =
        if (Build.VERSION.SDK_INT >= 33) {
            Intent(MediaStore.ACTION_PICK_IMAGES).setType("image/*")
        } else {
            documents()
        }

    private fun documents() =
        Intent(Intent.ACTION_OPEN_DOCUMENT)
            .addCategory(Intent.CATEGORY_OPENABLE)
            .setType("image/*")

    fun onActivityResult(host: Activity, requestCode: Int, resultCode: Int, data: Intent?) {
        if (requestCode != PICK) return
        val result = pending ?: return
        pending = null
        val uri = data?.data
        if (resultCode != Activity.RESULT_OK || uri == null) {
            result.success(null)
            return
        }
        // No bytes is a picture that could not be read: the app says so.
        worker.execute {
            val picture = read(host, uri) ?: ByteArray(0)
            main.post { result.success(picture) }
        }
    }

    /** The picture [intent] shares, if it shares one. */
    fun pictureOf(intent: Intent?): Uri? =
        if (intent?.action == Intent.ACTION_SEND && intent.type?.startsWith("image/") == true) {
            ReceivedTracks.audioOf(intent)
        } else {
            null
        }

    /** Takes the picture [intent] shares, if it shares one; the activity then
     * hands it to nobody else. */
    fun take(host: Activity, intent: Intent?): Boolean {
        val uri = pictureOf(intent) ?: return false
        worker.execute {
            val picture = read(host, uri)
            main.post {
                val open = channel
                if (ready && open != null) open.invokeMethod("open", picture) else waiting += picture
            }
        }
        return true
    }

    /** The bytes of [uri], or null if it cannot be read or is too large. */
    private fun read(host: Activity, uri: Uri): ByteArray? = try {
        host.contentResolver.openInputStream(uri)?.use { input ->
            val out = ByteArrayOutputStream()
            val piece = ByteArray(64 * 1024)
            while (true) {
                val n = input.read(piece)
                if (n < 0) break
                check(out.size() + n <= MAX_BYTES) { "Too large" }
                out.write(piece, 0, n)
            }
            out.toByteArray()
        }
    } catch (e: Exception) {
        Log.w("LowEnd", "A picture could not be read: $uri", e)
        null
    }

    // The receiving app opens the picture when it likes: it stays with the
    // shared takes, which are let go a day later (TakeFiles).
    private fun share(host: Activity, picture: ByteArray, name: String, text: String, result: MethodChannel.Result) {
        worker.execute {
            try {
                val folder = File(host.cacheDir, "shared-takes").apply { mkdirs() }
                val file = File(folder, TakeFiles.fileName(name, "song.png"))
                file.writeBytes(picture)
                val uri = FileProvider.getUriForFile(host, host.packageName + ".takes", file)
                main.post {
                    try {
                        host.startActivity(Intent.createChooser(send(uri, text), null))
                        result.success(true)
                    } catch (e: Exception) {
                        result.error("share", e.message, null)
                    }
                }
            } catch (e: Exception) {
                main.post { result.error("share", e.message, null) }
            }
        }
    }

    /** The picture, with the message as its caption where the app takes one. */
    internal fun send(picture: Uri, text: String) = Intent(Intent.ACTION_SEND).apply {
        type = "image/png"
        putExtra(Intent.EXTRA_STREAM, picture)
        putExtra(Intent.EXTRA_TEXT, text)
        clipData = ClipData.newRawUri(null, picture)
        addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
    }
}
