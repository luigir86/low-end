package com.luigir86.low_end

import android.app.Activity
import java.util.Calendar
import org.junit.Assert.assertEquals
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.Robolectric
import org.robolectric.RobolectricTestRunner
import org.robolectric.annotation.Config

// The Santa hat on the splash: 20 December to 6 January inclusive, the same
// table as test/festive_test.dart.
@RunWith(RobolectricTestRunner::class)
@Config(sdk = [34])
class ChristmasSplashTest {
    @Test
    fun datesMatchTheApp() {
        val table = listOf(
            Triple(12, 19, false),
            Triple(12, 20, true),
            Triple(12, 31, true),
            Triple(1, 1, true),
            Triple(1, 6, true),
            Triple(1, 7, false),
            Triple(7, 15, false),
        )
        for ((month, day, hat) in table) {
            assertEquals("$day/$month", hat, ChristmasSplash.isChristmasTime(month, day))
        }
    }

    @Test
    fun applyingOnAndroid14IsSafe() {
        val activity = Robolectric.buildActivity(Activity::class.java).setup().get()
        for (day in listOf(20, 7)) {
            val now = Calendar.getInstance().apply {
                set(2026, if (day == 20) Calendar.DECEMBER else Calendar.JANUARY, day)
            }
            ChristmasSplash.apply(activity, now)
        }
    }
}
