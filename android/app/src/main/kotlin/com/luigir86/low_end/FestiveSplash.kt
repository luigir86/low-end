package com.luigir86.low_end

import android.app.Activity
import android.os.Build
import java.util.Calendar
import java.util.GregorianCalendar
import java.util.TimeZone

// The holidays on the lion, by the phone's own date: the same calendar as
// festivityOn in lib/app/festive.dart and web/index.html. Only inside the
// app: the launcher icon never changes, because swapping it can remove the
// app from the Home screen on some launchers.
object FestiveSplash {
    enum class Festivity { NEW_YEAR, CARNIVAL, VALENTINE, EASTER, HALLOWEEN, CHRISTMAS }

    // Western (Gregorian) Easter Sunday as (month 1-12, day): the anonymous
    // Gregorian algorithm, as easterSunday in festive.dart.
    fun easterSunday(year: Int): Pair<Int, Int> {
        val a = year % 19
        val b = year / 100
        val c = year % 100
        val d = b / 4
        val e = b % 4
        val f = (b + 8) / 25
        val g = (b - f + 1) / 3
        val h = (19 * a + b - d - g + 15) % 30
        val i = c / 4
        val k = c % 4
        val l = (32 + 2 * e + 2 * i - h - k) % 7
        val m = (a + 11 * h + 22 * l) / 451
        val n = h + l - 7 * m + 114
        return Pair(n / 31, n % 31 + 1)
    }

    private fun dayNumber(year: Int, month: Int, day: Int): Long {
        val calendar = GregorianCalendar(TimeZone.getTimeZone("UTC"))
        calendar.clear()
        calendar.set(year, month - 1, day)
        return calendar.timeInMillis / 86_400_000L
    }

    // month is 1-12, as on a calendar. On 13-14 February Carnival and
    // Valentine's Day can meet: the 14th goes to the heart, the 13th to the
    // mask.
    fun festivityOn(year: Int, month: Int, day: Int): Festivity? {
        val (easterMonth, easterDay) = easterSunday(year)
        val fromEaster = dayNumber(year, month, day) - dayNumber(year, easterMonth, easterDay)
        return when {
            (month == 12 && day == 31) || (month == 1 && day == 1) -> Festivity.NEW_YEAR
            month == 2 && day == 14 -> Festivity.VALENTINE
            fromEaster in -49L..-47L -> Festivity.CARNIVAL
            month == 2 && day == 13 -> Festivity.VALENTINE
            fromEaster == 0L || fromEaster == 1L -> Festivity.EASTER
            month == 10 && day >= 30 -> Festivity.HALLOWEEN
            month == 12 && day in 24..26 -> Festivity.CHRISTMAS
            else -> null
        }
    }

    // The splash theme of a date; the New Year's one with the number of the
    // coming year when its picture exists (newYearSplashYears in
    // festive.dart), the stars alone otherwise.
    fun themeFor(year: Int, month: Int, day: Int): Int =
        when (festivityOn(year, month, day)) {
            Festivity.NEW_YEAR -> when (if (month == 12) year + 1 else year) {
                2027 -> R.style.LaunchTheme_NewYear2027
                2028 -> R.style.LaunchTheme_NewYear2028
                else -> R.style.LaunchTheme_NewYear
            }
            Festivity.CARNIVAL -> R.style.LaunchTheme_Carnival
            Festivity.VALENTINE -> R.style.LaunchTheme_Valentine
            Festivity.EASTER -> R.style.LaunchTheme_Easter
            Festivity.HALLOWEEN -> R.style.LaunchTheme_Halloween
            Festivity.CHRISTMAS -> R.style.LaunchTheme_Christmas
            null -> R.style.LaunchTheme
        }

    fun themeFor(now: Calendar): Int = themeFor(
        now.get(Calendar.YEAR),
        now.get(Calendar.MONTH) + 1,
        now.get(Calendar.DAY_OF_MONTH),
    )

    // Android 13+ lets the app choose the splash of its NEXT opening: a
    // holiday shows from the second opening of its first day and goes at the
    // second opening of the day after. Older Android keeps the plain lion;
    // the Flutter reveal right after it wears the holiday in both cases.
    fun apply(activity: Activity, now: Calendar = Calendar.getInstance()) {
        if (Build.VERSION.SDK_INT < 33) return
        activity.splashScreen.setSplashScreenTheme(themeFor(now))
    }
}
