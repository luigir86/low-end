package com.luigir86.low_end

import android.app.Activity
import android.os.Build
import java.util.Calendar

// The lion wears a Santa hat from 20 December to 6 January inclusive, by the
// phone's own date: the same dates as isChristmasTime in lib/app/festive.dart.
// Only inside the app: the launcher icon never changes, because swapping it
// can remove the app from the Home screen on some launchers.
object ChristmasSplash {
    // month is 1-12, as on a calendar.
    fun isChristmasTime(month: Int, day: Int): Boolean =
        (month == 12 && day >= 20) || (month == 1 && day <= 6)

    fun isChristmasTime(now: Calendar): Boolean =
        isChristmasTime(now.get(Calendar.MONTH) + 1, now.get(Calendar.DAY_OF_MONTH))

    // Android 13+ lets the app choose the splash of its NEXT opening: the hat
    // shows from the second opening on 20 December and goes at the second
    // opening on 7 January. Older Android keeps the plain lion; the Flutter
    // reveal right after it wears the hat in both cases.
    fun apply(activity: Activity, now: Calendar = Calendar.getInstance()) {
        if (Build.VERSION.SDK_INT < 33) return
        activity.splashScreen.setSplashScreenTheme(
            if (isChristmasTime(now)) R.style.LaunchTheme_Christmas else R.style.LaunchTheme,
        )
    }
}
