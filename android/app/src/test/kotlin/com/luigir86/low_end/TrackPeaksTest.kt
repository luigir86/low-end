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
}
