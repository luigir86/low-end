package com.luigir86.low_end

import android.Manifest
import android.content.Intent
import android.content.pm.PackageManager
import android.media.AudioManager
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.provider.Settings
import androidx.core.app.NotificationManagerCompat
import com.ryanheise.audioservice.AudioServiceActivity
import com.ryanheise.audioservice.AudioServicePlugin
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.embedding.engine.FlutterEngineCache
import io.flutter.plugin.common.MethodChannel

// AudioServiceActivity shares the Flutter engine with the media notification,
// so that its buttons reach the app while the screen is off.
class MainActivity : AudioServiceActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        // An audio file opened or shared from another app ("Open with Low
        // End") goes to the Player, a picture shared with the QR code of a
        // song to the songs; Flutter must not take either for a link.
        // Nor may a link run again when the phone only brings the app back.
        if (savedInstanceState == null && takeFile(intent) ||
            OpenLinks.ownLink(intent) != null && OpenLinks.seenBefore(intent, savedInstanceState != null)
        ) {
            intent = Intent(Intent.ACTION_MAIN)
        }
        val link = OpenLinks.ownLink(intent)
        // The engine lives on while a sound plays with the screen gone (Back,
        // up to Android 11): it takes no first route then, the link is sent.
        val running = FlutterEngineCache.getInstance().contains(AudioServicePlugin.getFlutterEngineId())
        super.onCreate(savedInstanceState)
        if (running && link != null) flutterEngine?.navigationChannel?.pushRouteInformation(link)
        if (savedInstanceState == null) FestiveSplash.apply(this)
        // The volume buttons set the app's loudness (media volume), even
        // before it starts, rather than the ringer.
        volumeControlStream = AudioManager.STREAM_MUSIC
    }

    // The link the app is opened with (see OpenLinks.ownLink).
    override fun getInitialRoute(): String? = OpenLinks.ownLink(intent) ?: super.getInitialRoute()

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(if (takeFile(intent)) Intent(Intent.ACTION_MAIN) else intent)
    }

    private fun takeFile(intent: Intent?) = SongPictures.take(this, intent) || ReceivedTracks.take(this, intent)

    // The Player's file chooser and the songs' pictures answer here; the plugins get the rest.
    @Deprecated("Deprecated in Java")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        TrackFiles.onActivityResult(requestCode, resultCode, data)
        SongPictures.onActivityResult(this, requestCode, resultCode, data)
        TakeFiles.onResult(this, requestCode, resultCode, data)
        @Suppress("DEPRECATION")
        super.onActivityResult(requestCode, resultCode, data)
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        AudioRoute.attach(applicationContext, flutterEngine.dartExecutor.binaryMessenger)
        TrackFiles.attach(this, flutterEngine.dartExecutor.binaryMessenger)
        TakeFiles.attach(this, flutterEngine.dartExecutor.binaryMessenger)
        ReceivedTracks.attach(flutterEngine.dartExecutor.binaryMessenger)
        SongPictures.attach(this, flutterEngine.dartExecutor.binaryMessenger)
        TrackPeaks.attach(this, flutterEngine.dartExecutor.binaryMessenger)
        AppShare.attach(this, flutterEngine.dartExecutor.binaryMessenger)
        ScreenOn.attach(this, flutterEngine.dartExecutor.binaryMessenger)
        OpenLinks.attach(this, flutterEngine.dartExecutor.binaryMessenger)
        // Android 13+ shows the notification only if the user allows it.
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "low_end/notifications")
            .setMethodCallHandler { call, result ->
                if (call.method == "request") {
                    if (Build.VERSION.SDK_INT >= 33 &&
                        checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) !=
                        PackageManager.PERMISSION_GRANTED
                    ) {
                        requestPermissions(arrayOf(Manifest.permission.POST_NOTIFICATIONS), 1)
                    }
                    result.success(null)
                } else if (call.method == "cancel") {
                    // The media notification, once nothing plays (1124 is
                    // audio_service's id for it).
                    NotificationManagerCompat.from(applicationContext).cancel(1124)
                    result.success(null)
                } else {
                    result.notImplemented()
                }
            }
        // The app's page in the phone settings, to allow the microphone
        // after saying no.
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "low_end/app_settings")
            .setMethodCallHandler { call, result ->
                if (call.method == "open") {
                    startActivity(
                        Intent(
                            Settings.ACTION_APPLICATION_DETAILS_SETTINGS,
                            Uri.fromParts("package", packageName, null),
                        ),
                    )
                    result.success(null)
                } else {
                    result.notImplemented()
                }
            }
    }
}
