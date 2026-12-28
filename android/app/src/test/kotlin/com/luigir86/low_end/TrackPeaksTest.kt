package com.luigir86.low_end

import org.junit.Assert.assertEquals
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.annotation.Config

// The wave of a track (TrackPeaks.kt) stays in time with its sound: every
// hundredth of a second has its own samples, whatever the file's rate.
@RunWith(RobolectricTestRunner::class)
@Config(sdk = [34])
class TrackPeaksTest {
    @Test
    fun `ten minutes of frames hold ten minutes of samples at every rate`() {
        for (rate in listOf(8000, 11025, 22050, 32000, 44100, 48000)) {
            val samples = (0 until 60_000L).sumOf { TrackPeaks.samplesIn(it, rate).toLong() }
            assertEquals("$rate Hz", rate * 600L, samples)
        }
    }

    @Test
    fun `every sample falls in the frame that samplesIn counts it in`() {
        for (rate in listOf(8000, 11025, 22050, 44100, 48000)) {
            var sample = 0L
            for (frame in 0 until 3000L) {
                repeat(TrackPeaks.samplesIn(frame, rate)) {
                    assertEquals("$rate Hz, sample $sample", frame, TrackPeaks.frameOf(sample, rate))
                    sample++
                }
            }
        }
    }

    @Test
    fun `a long track is read in up to four pieces, a short one in one`() {
        assertEquals(1, TrackPeaks.piecesFor(0))
        assertEquals(1, TrackPeaks.piecesFor(90_000_000L))
        assertEquals(2, TrackPeaks.piecesFor(150_000_000L))
        assertEquals(4, TrackPeaks.piecesFor(570_000_000L))
        assertEquals(listOf(0L, 14_250L, 28_500L, 42_750L), TrackPeaks.starts(57_000L, 4).toList())
    }

    @Test
    fun `the wave is sent from the start, a piece only once the one before is finished`() {
        val first = TrackPeaks.Piece(0, 3)
        val second = TrackPeaks.Piece(3, Long.MAX_VALUE)
        val pieces = listOf(first, second)
        second.put(3, 7)
        second.put(4, 8)
        first.put(0, 1)
        first.put(1, 2)
        assertEquals(2L, TrackPeaks.ready(pieces))
        first.put(2, 3)
        first.done = true
        assertEquals(5L, TrackPeaks.ready(pieces))
        val bytes = TrackPeaks.bytes(pieces, 1, 5)
        assertEquals(listOf<Byte>(2, 0, 3, 0, 7, 0, 8, 0), bytes.toList())
        // The file ended in the first piece: nothing after it is sent.
        first.last = true
        assertEquals(3L, TrackPeaks.ready(pieces))
    }

    @Test
    fun `the last piece grows as far as the file goes`() {
        val piece = TrackPeaks.Piece(10, Long.MAX_VALUE)
        piece.put(10 + 70_000, 300)
        assertEquals(70_001, piece.count)
        assertEquals(300.toShort(), piece.data[70_000])
    }

    @Test
    fun `the sketch listens in the middle of every slice, sent as the peaks are`() {
        assertEquals(listOf(50L, 150L, 250L, 350L), TrackPeaks.sketchTimes(400, 4).toList())
        assertEquals(
            listOf<Byte>(1, 0, 0xFF.toByte(), 0x7F),
            TrackPeaks.littleEndian(shortArrayOf(1, 32767)).toList(),
        )
    }
}
