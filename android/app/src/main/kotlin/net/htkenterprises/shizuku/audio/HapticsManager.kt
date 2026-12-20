package net.htkenterprises.shizuku.audio

import android.content.Context
import android.os.Build
import android.os.VibrationEffect
import android.os.Vibrator
import android.os.VibratorManager

class HapticsManager(context: Context) {
    private val vibrator: Vibrator? = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
        (context.getSystemService(Context.VIBRATOR_MANAGER_SERVICE) as? VibratorManager)?.defaultVibrator
    } else {
        @Suppress("DEPRECATION")
        context.getSystemService(Context.VIBRATOR_SERVICE) as? Vibrator
    }

    var isEnabled: Boolean = true
    private var lastRakeTick = 0L

    private fun pulse(ms: Long, amplitude: Int) {
        if (!isEnabled || vibrator == null || !vibrator.hasVibrator()) return
        try {
            vibrator.vibrate(VibrationEffect.createOneShot(ms, amplitude.coerceIn(1, 255)))
        } catch (_: Throwable) {}
    }

    fun playToolSelect() = pulse(12, 48)
    fun playStonePlace() = pulse(28, 125)
    fun playMossPlace() = pulse(16, 62)
    fun playRipple() = pulse(18, 56)

    fun playRakeGrain(speed: Float) {
        val now = System.currentTimeMillis()
        val interval = (85 - ((speed / 1200f).coerceIn(0f, 1f) * 50)).toLong().coerceAtLeast(32)
        if (now - lastRakeTick < interval) return
        lastRakeTick = now
        val amp = (36 + (speed / 1200f).coerceIn(0f, 1f) * 85).toInt()
        pulse(10, amp)
    }
}
