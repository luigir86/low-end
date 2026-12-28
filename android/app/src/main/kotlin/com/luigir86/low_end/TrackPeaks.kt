package com.luigir86.low_end

import android.content.Context
import android.media.AudioFormat
import android.media.MediaCodec
import android.media.MediaExtractor
import android.media.MediaFormat
import android.net.Uri
import android.os.Handler
import android.os.Looper
import android.os.Process
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.EventChannel
import java.io.ByteArrayOutputStream
import java.io.File
import java.security.MessageDigest
import java.nio.ByteOrder
import java.util.concurrent.Executors
import java.util.concurrent.ThreadFactory
import java.util.concurrent.atomic.AtomicBoolean
import kotlin.math.abs
import kotlin.math.max
import kotlin.math.min

// The peaks of a track (see lib/audio/track_files.dart, RF-PLY-15): the
// strongest sample of every 10 ms, decoded with the system's own codecs in
// the background and sent in pieces while the file is read, as little-endian
// 16-bit values (0..32767); a long track first sends a sketch of its whole
// wave, as {"sketch": bytes}, 480 values spread evenly over it. One track at a time: a new request ends the
// previous one. It reads the file again from the start, apart from what the
// player has already opened: the player does not share its decoder.
object TrackPeaks {
    private const val FRAME_US = 10_000L
    private const val SEND_EVERY_MS = 250L
    private const val TIMEOUT_US = 10_000L
    // Below the screen and the sound, but not in Android's background group,
    // which keeps a thread to the slow cores and a small share of them: the
    // wave of a long track filled far too slowly there (Luigi, 27/12).
    private const val PRIORITY = 4

    private val main = Handler(Looper.getMainLooper())
    private val worker = Executors.newSingleThreadExecutor(ThreadFactory { job ->
        Thread({
            Process.setThreadPriority(PRIORITY)
            job.run()
        }, "track-peaks")
    })

    // How many samples (per channel) the 10 ms number [frame] holds. At rates
    // that 100 does not divide (22050, 11025 Hz) it changes from one to the
    // next, so that the wave does not drift from the sound: 1.4 s after ten
    // minutes, when every frame had the same.
    internal fun samplesIn(frame: Long, sampleRate: Int): Int =
        max(1, ((frame + 1) * sampleRate / 100 - frame * sampleRate / 100).toInt())

    // Set when the reading in progress must stop.
    private var stopCurrent: AtomicBoolean? = null

    fun attach(context: Context, messenger: BinaryMessenger) {
        val app = context.applicationContext
        EventChannel(messenger, "low_end/track_peaks").setStreamHandler(object : EventChannel.StreamHandler {
            override fun onListen(arguments: Any?, events: EventChannel.EventSink) {
                val args = arguments as? Map<*, *>
                val uri = args?.get("uri") as? String
                val size = (args?.get("size") as? Number)?.toLong()
                if (uri == null) {
                    events.error("unreadable", "No address given.", null)
                    return
                }
                stopCurrent?.set(true)
                val stop = AtomicBoolean(false)
                stopCurrent = stop
                worker.execute { read(app, Uri.parse(uri), cacheFile(app, uri, size), events, stop) }
            }

            override fun onCancel(arguments: Any?) {
                stopCurrent?.set(true)
                stopCurrent = null
            }
        })
    }

    // Finished peaks are kept in the cache folder, which the system may empty
    // at any time: then the file is read again. The key is the address and
    // the size of the file; with no size nothing is kept.
    private fun cacheFile(context: Context, uri: String, size: Long?): File? {
        if (size == null) return null
        val hash = MessageDigest.getInstance("SHA-1").digest(uri.toByteArray())
            .joinToString("") { "%02x".format(it) }
        return File(File(context.cacheDir, "peaks"), "$hash-$size.u16")
    }

    // A long track is read in up to this many pieces at once, each with its
    // own decoder: one decoder alone, kept full, still took too long on a
    // 9-minute M4A (Luigi, 27/12 evening). One piece a minute, so that a
    // short track starts no decoder it does not need.
    private const val PIECES = 4
    private const val PIECE_US = 60_000_000L
    // A piece starts decoding a little before its first frame, so that the
    // decoder has settled when its frames begin.
    private const val PRE_ROLL_US = 200_000L

    // The 10 ms frame that sample number [sample] falls in: frame f holds the
    // samples from f * rate / 100 (rounded down) to the next one, as
    // [samplesIn] counts them.
    internal fun frameOf(sample: Long, sampleRate: Int): Long =
        ((sample + 1) * 100 - 1) / sampleRate

    // Where the [pieces] of a track of [frames] frames begin, the first at 0.
    internal fun starts(frames: Long, pieces: Int): LongArray =
        LongArray(pieces) { frames * it / pieces }

    internal fun piecesFor(durationUs: Long): Int =
        if (durationUs <= 0) 1 else (durationUs / PIECE_US).toInt().coerceIn(1, PIECES)

    // One piece of the track: the frames from [start] to [end] (the last
    // piece has no end), written by its decoder while the sender reads the
    // ones it has finished.
    internal class Piece(val start: Long, val end: Long) {
        @Volatile var data = ShortArray(if (end == Long.MAX_VALUE) 1 shl 16 else (end - start).toInt())
        // Frames finished, from [start]: written after the frames themselves.
        @Volatile var count = 0
        // Finished: all its frames, or the end of the file came first ([last]).
        @Volatile var done = false
        @Volatile var last = false
        @Volatile var error: String? = null

        fun put(frame: Long, peak: Int) {
            val at = (frame - start).toInt()
            var held = data
            if (at >= held.size) {
                held = held.copyOf(max(at + 1, held.size * 2))
                data = held
            }
            held[at] = peak.toShort()
            if (at + 1 > count) count = at + 1
        }
    }

    // How many frames from the start can be sent: every finished piece, and
    // what the first unfinished one has, up to the piece where the file ends.
    internal fun ready(pieces: List<Piece>): Long {
        var total = 0L
        for (piece in pieces) {
            total += piece.count
            if (!piece.done || piece.last) break
        }
        return total
    }

    // Frames [from, to) of the track, as little-endian 16-bit values.
    internal fun bytes(pieces: List<Piece>, from: Long, to: Long): ByteArray {
        val out = ByteArray(((to - from) * 2).toInt())
        var at = 0
        var offset = 0L
        for (piece in pieces) {
            val data = piece.data
            val size = piece.count.toLong()
            var frame = max(from, offset)
            while (frame < min(to, offset + size)) {
                val peak = data[(frame - offset).toInt()].toInt()
                out[at++] = (peak and 0xFF).toByte()
                out[at++] = ((peak shr 8) and 0xFF).toByte()
                frame++
            }
            offset += size
            if (offset >= to) break
        }
        return out
    }

    // A long track first gets a sketch of its whole wave, so that the ring
    // fills at once: a fifth of a second listened to at each of these
    // points, before the pieces read it all. Read in order from the start,
    // the wave grew slowly over its first quarter and then came all at once
    // (Luigi, 28/12).
    private const val SKETCH_POINTS = 480
    private const val SKETCH_LISTEN_US = 200_000L

    // The middle of each of the [points] equal slices of a track.
    internal fun sketchTimes(durationUs: Long, points: Int): LongArray =
        LongArray(points) { durationUs * (2L * it + 1) / (2L * points) }

    // The strongest sample near each of the sketch's points, or null when the
    // file cannot be read that way: then the pieces alone fill the ring.
    private fun sketch(context: Context, uri: Uri, track: Int, durationUs: Long, stopped: () -> Boolean): ShortArray? {
        var extractor: MediaExtractor? = null
        var codec: MediaCodec? = null
        try {
            extractor = MediaExtractor()
            extractor.setDataSource(context, uri, null)
            extractor.selectTrack(track)
            val format = extractor.getTrackFormat(track)
            val decoder = MediaCodec.createDecoderByType(format.getString(MediaFormat.KEY_MIME)!!)
            codec = decoder
            decoder.configure(format, null, null, 0)
            decoder.start()
            var encoding = AudioFormat.ENCODING_PCM_16BIT
            val out = ShortArray(SKETCH_POINTS)
            val info = MediaCodec.BufferInfo()
            for ((point, at) in sketchTimes(durationUs, SKETCH_POINTS).withIndex()) {
                if (stopped()) return null
                extractor.seekTo(at, MediaExtractor.SEEK_TO_PREVIOUS_SYNC)
                decoder.flush()
                var peak = 0
                var inputDone = false
                var tries = 0
                // Until a fifth of a second from the point has been heard;
                // a buffer before it (the decoder settling) does not count.
                listen@ while (tries++ < 400) {
                    while (!inputDone) {
                        val index = decoder.dequeueInputBuffer(0)
                        if (index < 0) break
                        val size = extractor.readSampleData(decoder.getInputBuffer(index)!!, 0)
                        if (size < 0) {
                            decoder.queueInputBuffer(index, 0, 0, 0, MediaCodec.BUFFER_FLAG_END_OF_STREAM)
                            inputDone = true
                        } else {
                            decoder.queueInputBuffer(index, 0, size, extractor.sampleTime, 0)
                            extractor.advance()
                        }
                    }
                    val index = decoder.dequeueOutputBuffer(info, TIMEOUT_US)
                    if (index == MediaCodec.INFO_OUTPUT_FORMAT_CHANGED) {
                        val f = decoder.outputFormat
                        encoding = if (f.containsKey(MediaFormat.KEY_PCM_ENCODING)) {
                            f.getInteger(MediaFormat.KEY_PCM_ENCODING)
                        } else {
                            AudioFormat.ENCODING_PCM_16BIT
                        }
                    } else if (index >= 0) {
                        val time = info.presentationTimeUs
                        if (info.size > 0 && time >= at) {
                            val buffer = decoder.getOutputBuffer(index)!!
                            buffer.position(info.offset)
                            buffer.limit(info.offset + info.size)
                            buffer.order(ByteOrder.LITTLE_ENDIAN)
                            peak = max(peak, strongest(buffer, encoding))
                        }
                        decoder.releaseOutputBuffer(index, false)
                        val end = info.flags and MediaCodec.BUFFER_FLAG_END_OF_STREAM != 0
                        if (end || time >= at + SKETCH_LISTEN_US) break@listen
                    }
                }
                out[point] = peak.toShort()
            }
            return out
        } catch (e: Exception) {
            return null
        } finally {
            try { codec?.stop() } catch (_: Exception) {}
            try { codec?.release() } catch (_: Exception) {}
            try { extractor?.release() } catch (_: Exception) {}
        }
    }

    // The strongest sample of a decoded buffer, 0 to 32767.
    private fun strongest(buffer: java.nio.ByteBuffer, encoding: Int): Int {
        var peak = 0
        if (encoding == AudioFormat.ENCODING_PCM_FLOAT) {
            val samples = buffer.asFloatBuffer()
            while (samples.hasRemaining()) peak = max(peak, min(32767, (abs(samples.get()) * 32767f).toInt()))
        } else if (encoding == AudioFormat.ENCODING_PCM_16BIT) {
            val samples = buffer.asShortBuffer()
            while (samples.hasRemaining()) peak = max(peak, min(32767, abs(samples.get().toInt())))
        }
        return peak
    }

    // 16-bit values as little-endian bytes, as the peaks are sent.
    internal fun littleEndian(values: ShortArray): ByteArray {
        val out = ByteArray(values.size * 2)
        for ((i, v) in values.withIndex()) {
            out[2 * i] = (v.toInt() and 0xFF).toByte()
            out[2 * i + 1] = ((v.toInt() shr 8) and 0xFF).toByte()
        }
        return out
    }

    private fun read(context: Context, uri: Uri, cache: File?, events: EventChannel.EventSink, stop: AtomicBoolean) {
        if (cache != null && cache.isFile && cache.length() > 0 && cache.length() % 2 == 0L) {
            try {
                val data = cache.readBytes()
                main.post {
                    if (!stop.get()) {
                        events.success(data)
                        events.endOfStream()
                    }
                }
                return
            } catch (e: Exception) {
                // Unreadable: read the file again.
            }
        }
        val track: Int
        val durationUs: Long
        try {
            if (stop.get()) return
            val probe = MediaExtractor()
            try {
                probe.setDataSource(context, uri, null)
                track = (0 until probe.trackCount).firstOrNull {
                    probe.getTrackFormat(it).getString(MediaFormat.KEY_MIME)?.startsWith("audio/") == true
                } ?: -1
                durationUs = if (track < 0) 0 else probe.getTrackFormat(track).let {
                    if (it.containsKey(MediaFormat.KEY_DURATION)) it.getLong(MediaFormat.KEY_DURATION) else 0
                }
            } finally {
                probe.release()
            }
        } catch (e: Exception) {
            fail(events, stop, e.message ?: e.javaClass.simpleName)
            return
        }
        if (track < 0) {
            fail(events, stop, "No audio track.")
            return
        }
        val count = piecesFor(durationUs)
        val from = starts(durationUs / FRAME_US, count)
        val pieces = List(count) { Piece(from[it], if (it + 1 < count) from[it + 1] else Long.MAX_VALUE) }
        // Set when the pieces still decoding are no longer wanted.
        val abandon = AtomicBoolean(false)
        val decoders = Executors.newFixedThreadPool(count, ThreadFactory { job ->
            Thread({
                Process.setThreadPriority(PRIORITY)
                job.run()
            }, "track-peaks-piece")
        })
        try {
            if (count > 1) {
                val drawn = sketch(context, uri, track, durationUs) { stop.get() }
                if (drawn != null) {
                    val data = littleEndian(drawn)
                    main.post { if (!stop.get()) events.success(mapOf("sketch" to data)) }
                }
            }
            for (piece in pieces) decoders.execute { decode(context, uri, track, piece) { stop.get() || abandon.get() } }
            var sent = 0L
            val all = ByteArrayOutputStream()   // everything, to keep in the cache
            while (!stop.get()) {
                val finished = pieces.all { it.done || it.error != null }
                val problem = pieces.firstNotNullOfOrNull { it.error }
                if (problem != null) {
                    fail(events, stop, problem)
                    return
                }
                val upTo = ready(pieces)
                if (upTo > sent) {
                    val data = bytes(pieces, sent, upTo)
                    sent = upTo
                    all.write(data)
                    main.post { if (!stop.get()) events.success(data) }
                }
                if (finished) break
                Thread.sleep(SEND_EVERY_MS)
            }
            if (stop.get()) return
            keep(cache, all)
            main.post { if (!stop.get()) events.endOfStream() }
        } finally {
            // A piece still decoding sees the stop, or the error, and ends.
            abandon.set(true)
            decoders.shutdown()
        }
    }

    // Decodes one [piece] of the file: from a little before its first frame
    // to its last one, or to the end of the file.
    private fun decode(context: Context, uri: Uri, track: Int, piece: Piece, stopped: () -> Boolean) {
        var extractor: MediaExtractor? = null
        var codec: MediaCodec? = null
        try {
            extractor = MediaExtractor()
            extractor.setDataSource(context, uri, null)
            extractor.selectTrack(track)
            val format = extractor.getTrackFormat(track)
            if (piece.start > 0) {
                extractor.seekTo(max(0, piece.start * FRAME_US - PRE_ROLL_US), MediaExtractor.SEEK_TO_PREVIOUS_SYNC)
            }
            val decoder = MediaCodec.createDecoderByType(format.getString(MediaFormat.KEY_MIME)!!)
            codec = decoder
            decoder.configure(format, null, null, 0)
            decoder.start()

            var sampleRate = format.getInteger(MediaFormat.KEY_SAMPLE_RATE)
            var channels = max(1, format.getInteger(MediaFormat.KEY_CHANNEL_COUNT))
            var encoding = AudioFormat.ENCODING_PCM_16BIT

            var next = -1L          // the number of the next sample (per channel)
            var frame = -1L         // the frame being filled
            var framePeak = 0       // its strongest sample so far
            var reachedEnd = false  // the piece's last frame is passed
            var shorts = ShortArray(0)
            var floats = FloatArray(0)

            // One sample of every channel, at its strongest, into its frame.
            fun take(v: Int) {
                val f = frameOf(next++, sampleRate)
                if (f != frame) {
                    if (frame >= piece.start) piece.put(frame, framePeak)
                    frame = f
                    framePeak = 0
                    if (f >= piece.end) reachedEnd = true
                }
                if (v > framePeak) framePeak = v
            }

            val info = MediaCodec.BufferInfo()
            var inputDone = false
            var outputDone = false
            while (!outputDone && !reachedEnd && !stopped()) {
                // The decoder is kept full: every free input buffer is
                // filled, and every decoded one is read, without waiting;
                // only when neither moved is there a short wait. One input
                // and one wait at a time left the decoder idle between
                // them: a 9-minute M4A took far too long (Luigi, 27/12).
                var moved = false
                while (!inputDone) {
                    val index = decoder.dequeueInputBuffer(0)
                    if (index < 0) break
                    val buffer = decoder.getInputBuffer(index)!!
                    val size = extractor.readSampleData(buffer, 0)
                    if (size < 0) {
                        decoder.queueInputBuffer(index, 0, 0, 0, MediaCodec.BUFFER_FLAG_END_OF_STREAM)
                        inputDone = true
                    } else {
                        decoder.queueInputBuffer(index, 0, size, extractor.sampleTime, 0)
                        extractor.advance()
                    }
                    moved = true
                }
                val index = decoder.dequeueOutputBuffer(info, if (moved) 0 else TIMEOUT_US)
                if (index == MediaCodec.INFO_OUTPUT_FORMAT_CHANGED) {
                    val f = decoder.outputFormat
                    sampleRate = f.getInteger(MediaFormat.KEY_SAMPLE_RATE)
                    channels = max(1, f.getInteger(MediaFormat.KEY_CHANNEL_COUNT))
                    encoding = if (f.containsKey(MediaFormat.KEY_PCM_ENCODING)) {
                        f.getInteger(MediaFormat.KEY_PCM_ENCODING)
                    } else {
                        AudioFormat.ENCODING_PCM_16BIT
                    }
                    if (encoding != AudioFormat.ENCODING_PCM_16BIT && encoding != AudioFormat.ENCODING_PCM_FLOAT) {
                        piece.error = "Unsupported PCM encoding $encoding."
                        return
                    }
                    // Counted again from the next buffer's own time.
                    next = -1
                } else if (index >= 0) {
                    if (info.size > 0) {
                        // Follow the file's own clock: the first buffer, and
                        // one that starts later than the count says (the
                        // decoder skipped a piece, left silent), are placed
                        // by their time.
                        val at = info.presentationTimeUs * sampleRate / 1_000_000L
                        if (next < 0 || at - next > sampleRate / 100) next = max(0, at)
                        val buffer = decoder.getOutputBuffer(index)!!
                        buffer.position(info.offset)
                        buffer.limit(info.offset + info.size)
                        buffer.order(ByteOrder.LITTLE_ENDIAN)
                        // Copied out at once: a value at a time from the
                        // buffer is far slower.
                        if (encoding == AudioFormat.ENCODING_PCM_FLOAT) {
                            val samples = buffer.asFloatBuffer()
                            val n = samples.remaining()
                            if (floats.size < n) floats = FloatArray(n)
                            samples.get(floats, 0, n)
                            var i = 0
                            while (i + channels <= n && !reachedEnd) {
                                var v = 0f
                                for (c in 0 until channels) v = max(v, abs(floats[i + c]))
                                take(min(32767, (v * 32767f).toInt()))
                                i += channels
                            }
                        } else {
                            val samples = buffer.asShortBuffer()
                            val n = samples.remaining()
                            if (shorts.size < n) shorts = ShortArray(n)
                            samples.get(shorts, 0, n)
                            var i = 0
                            while (i + channels <= n && !reachedEnd) {
                                var v = 0
                                for (c in 0 until channels) v = max(v, abs(shorts[i + c].toInt()))
                                take(min(32767, v))
                                i += channels
                            }
                        }
                    }
                    decoder.releaseOutputBuffer(index, false)
                    if (info.flags and MediaCodec.BUFFER_FLAG_END_OF_STREAM != 0) outputDone = true
                }
            }
            if (stopped()) return
            if (reachedEnd) {
                // Every frame of the piece, a silent last one too.
                piece.count = (piece.end - piece.start).toInt()
            } else {
                if (frame >= piece.start) piece.put(frame, framePeak)
                piece.last = true
            }
            piece.done = true
        } catch (e: Exception) {
            piece.error = e.message ?: e.javaClass.simpleName
        } finally {
            try { codec?.stop() } catch (_: Exception) {}
            try { codec?.release() } catch (_: Exception) {}
            try { extractor?.release() } catch (_: Exception) {}
        }
    }

    // Writes the whole of the peaks, whole or not at all.
    private fun keep(cache: File?, all: ByteArrayOutputStream) {
        if (cache == null || all.size() == 0) return
        try {
            cache.parentFile?.mkdirs()
            val temporary = File(cache.parentFile, cache.name + ".tmp")
            temporary.writeBytes(all.toByteArray())
            if (!temporary.renameTo(cache)) temporary.delete()
        } catch (e: Exception) {
            // The cache is only a help.
        }
    }

    private fun fail(events: EventChannel.EventSink, stop: AtomicBoolean, message: String) {
        main.post { if (!stop.get()) events.error("unreadable", message, null) }
    }
}
