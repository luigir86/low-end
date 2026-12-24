package com.luigir86.low_end

import android.app.Activity
import com.luigir86.low_end.FestiveSplash.Festivity
import java.util.Calendar
import org.junit.Assert.assertEquals
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.Robolectric
import org.robolectric.RobolectricTestRunner
import org.robolectric.annotation.Config

// The holidays on the splash: the same table as test/festive_test.dart.
@RunWith(RobolectricTestRunner::class)
@Config(sdk = [34])
class FestiveSplashTest {
    @Test
    fun easterMatchesTheCalendar() {
        assertEquals(Pair(3, 28), FestiveSplash.easterSunday(2027))
        assertEquals(Pair(4, 16), FestiveSplash.easterSunday(2028))
        assertEquals(Pair(4, 1), FestiveSplash.easterSunday(2029))
        assertEquals(Pair(4, 5), FestiveSplash.easterSunday(2026))
    }

    @Test
    fun datesMatchTheApp() {
        val table = listOf(
            Triple(Triple(2026, 12, 23), null, "Christmas Eve's eve"),
            Triple(Triple(2026, 12, 24), Festivity.CHRISTMAS, ""),
            Triple(Triple(2026, 12, 26), Festivity.CHRISTMAS, ""),
            Triple(Triple(2026, 12, 29), Festivity.CHRISTMAS, ""),
            Triple(Triple(2026, 12, 30), null, ""),
            Triple(Triple(2026, 12, 31), Festivity.NEW_YEAR, ""),
            Triple(Triple(2027, 1, 1), Festivity.NEW_YEAR, ""),
            Triple(Triple(2027, 1, 2), null, ""),
            Triple(Triple(2027, 2, 6), null, ""),
            Triple(Triple(2027, 2, 7), Festivity.CARNIVAL, "Sunday before Shrove Tuesday"),
            Triple(Triple(2027, 2, 9), Festivity.CARNIVAL, "Shrove Tuesday"),
            Triple(Triple(2027, 2, 10), null, "Ash Wednesday"),
            Triple(Triple(2027, 2, 13), Festivity.VALENTINE, ""),
            Triple(Triple(2027, 2, 14), Festivity.VALENTINE, ""),
            Triple(Triple(2029, 2, 11), Festivity.CARNIVAL, "Sunday"),
            Triple(Triple(2029, 2, 13), Festivity.CARNIVAL, "Shrove Tuesday on the 13th"),
            Triple(Triple(2029, 2, 14), Festivity.VALENTINE, ""),
            Triple(Triple(2027, 3, 28), Festivity.EASTER, ""),
            Triple(Triple(2027, 3, 29), Festivity.EASTER, "Easter Monday"),
            Triple(Triple(2027, 3, 30), null, ""),
            Triple(Triple(2029, 4, 1), Festivity.EASTER, "Easter on 1 April"),
            Triple(Triple(2027, 4, 1), null, "no April fool"),
            Triple(Triple(2027, 10, 29), null, ""),
            Triple(Triple(2027, 10, 30), Festivity.HALLOWEEN, ""),
            Triple(Triple(2027, 10, 31), Festivity.HALLOWEEN, ""),
            Triple(Triple(2027, 11, 1), null, ""),
        )
        for ((date, festivity, note) in table) {
            val (year, month, day) = date
            assertEquals("$day/$month/$year $note", festivity, FestiveSplash.festivityOn(year, month, day))
        }
    }

    @Test
    fun theNewYearShowsTheComingYear() {
        assertEquals(R.style.LaunchTheme_NewYear2027, FestiveSplash.themeFor(2026, 12, 31))
        assertEquals(R.style.LaunchTheme_NewYear2027, FestiveSplash.themeFor(2027, 1, 1))
        assertEquals(R.style.LaunchTheme_NewYear2028, FestiveSplash.themeFor(2027, 12, 31))
        assertEquals(R.style.LaunchTheme_NewYear, FestiveSplash.themeFor(2040, 1, 1))
        assertEquals(R.style.LaunchTheme, FestiveSplash.themeFor(2027, 7, 15))
    }

    @Test
    fun applyingOnAndroid14IsSafe() {
        val activity = Robolectric.buildActivity(Activity::class.java).setup().get()
        for ((month, day) in listOf(Pair(Calendar.DECEMBER, 24), Pair(Calendar.DECEMBER, 31), Pair(Calendar.JANUARY, 7))) {
            val now = Calendar.getInstance().apply { set(2026, month, day) }
            FestiveSplash.apply(activity, now)
        }
    }
}
