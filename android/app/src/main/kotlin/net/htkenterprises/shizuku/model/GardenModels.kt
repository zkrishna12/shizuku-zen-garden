package net.htkenterprises.shizuku.model

import androidx.compose.ui.graphics.Color
import java.util.UUID

enum class GardenTool(val label: String, val tintColor: Color) {
    RAKE("Rake", Color(0xFF7A6E5C)),
    SMOOTH("Smooth", Color(0xFF8F8573)),
    STONE("Stone", Color(0xFF6B7D85)),
    MOSS("Moss", Color(0xFF6E8F64)),
    RIPPLE("Ripple", Color(0xFF70A6BD))
}

enum class RakeStyle(val tines: Int, val label: String) {
    FINE(5, "5-Tine"),
    WIDE(3, "3-Tine"),
    RIPPLE_COMB(7, "7-Tine")
}

enum class PlacementSize(
    val label: String,
    val stoneMin: Float,
    val stoneMax: Float,
    val mossMin: Float,
    val mossMax: Float
) {
    SMALL("Small", 0.036f, 0.050f, 0.56f, 0.78f),
    MEDIUM("Medium", 0.052f, 0.072f, 0.82f, 1.08f),
    LARGE("Large", 0.074f, 0.098f, 1.12f, 1.42f)
}

enum class StoneVariant {
    RIVER_SLATE,
    WARM_LIMESTONE,
    MOSSY_GRANITE,
    CREAM_QUARTZ
}

data class StoneRecord(
    val id: String = UUID.randomUUID().toString(),
    val nx: Float,
    val ny: Float,
    val radiusRatio: Float,
    val rotation: Float,
    val variant: StoneVariant,
    val aspectRatio: Float
)

data class MossRecord(
    val id: String = UUID.randomUUID().toString(),
    val nx: Float,
    val ny: Float,
    val scale: Float,
    val rotation: Float,
    val hasBlossom: Boolean,
    val colorSeed: Int
)

enum class SoundscapeMode(val label: String) {
    MORNING_BREEZE("Morning Breeze"),
    GENTLE_RAIN("Gentle Rain"),
    SINGING_BOWL("Singing Bowl"),
    FOREST_FLUTE("Forest Flute"),
    MUSIC_BOX("Music Box"),
    OCEAN_TIDE("Ocean Tide"),
    EVENING_LULLABY("Evening Lullaby"),
    SILENT("Silent")
}

enum class SleepTimerOption(val minutes: Int, val label: String) {
    OFF(0, "Off"),
    FIVE_MIN(5, "5 min"),
    FIFTEEN_MIN(15, "15 min"),
    THIRTY_MIN(30, "30 min")
}

data class SandPalette(
    val baseR: Float, val baseG: Float, val baseB: Float,
    val lightR: Float, val lightG: Float, val lightB: Float,
    val shadowR: Float, val shadowG: Float, val shadowB: Float
)

enum class GardenTheme(
    val label: String,
    val isDark: Boolean,
    val backgroundColor: Color,
    val sandPalette: SandPalette
) {
    MORNING(
        label = "Morning",
        isDark = false,
        backgroundColor = Color(0xFFF4EFE6),
        sandPalette = SandPalette(243f, 237f, 226f, 255f, 253f, 247f, 186f, 183f, 169f)
    ),
    GOLDEN_HOUR(
        label = "Golden Hour",
        isDark = false,
        backgroundColor = Color(0xFFF1E2CC),
        sandPalette = SandPalette(241f, 226f, 204f, 255f, 246f, 226f, 185f, 160f, 134f)
    ),
    SOFT_MIST(
        label = "Soft Mist",
        isDark = false,
        backgroundColor = Color(0xFFE4E9E7),
        sandPalette = SandPalette(228f, 233f, 231f, 246f, 250f, 248f, 171f, 182f, 179f)
    ),
    TWILIGHT(
        label = "Twilight",
        isDark = true,
        backgroundColor = Color(0xFF3E4456),
        sandPalette = SandPalette(62f, 68f, 86f, 96f, 106f, 130f, 34f, 38f, 52f)
    );

    val inkColor: Color
        get() = if (isDark) Color(0xFFF0EBDB) else BotanicalPalette.ink

    val subtleInkColor: Color
        get() = if (isDark) Color(0xFFB8BDCC) else BotanicalPalette.subtleInk

    val pillTint: Color
        get() = if (isDark) Color.White.copy(alpha = 0.18f) else Color.White.copy(alpha = 0.85f)
}

object BotanicalPalette {
    val creamBackground = Color(0xFFF4EFE6)
    val ink = Color(0xFF40473D)
    val subtleInk = Color(0xFF707869)
    val mossGreen = Color(0xFF6E8F64)
    val dewyBlue = Color(0xFF85B3C4)
}

data class MindfulQuote(
    val id: Int,
    val text: String,
    val author: String,
    val meditation: String
) {
    companion object {
        val library: List<MindfulQuote> = listOf(
            MindfulQuote(0, "Feelings come and go like clouds in a windy sky. Conscious breathing is my anchor.", "Thich Nhat Hanh", "Take one slow breath in through the nose, and let the shoulders soften."),
            MindfulQuote(1, "Nature does not hurry, yet everything is accomplished.", "Lao Tzu", "Trace a single unhurried line across the sand and stay with its motion."),
            MindfulQuote(2, "Be where you are; otherwise you will miss your life.", "Buddha", "Notice the warmth of the light and the quiet sound around you right now."),
            MindfulQuote(3, "Quiet the mind, and the soul will speak.", "Ma Jaya Sati Bhagavati", "Pause your fingers for three seconds and simply listen to the breeze."),
            MindfulQuote(4, "You have power over your mind—not outside events. Realize this, and you will find strength.", "Marcus Aurelius", "Exhale gently and release one thing that does not belong to this moment."),
            MindfulQuote(5, "Live in the sunshine, swim the sea, drink the wild air.", "Ralph Waldo Emerson", "Imagine crisp morning air filling your chest with calm, steady clarity."),
            MindfulQuote(6, "Silence is the language of God, all else is poor translation.", "Rumi", "Let a ripple drift outward and watch it dissolve back into stillness."),
            MindfulQuote(7, "In the midst of winter, I found there was, within me, an invincible summer.", "Albert Camus", "Place a small stone in the sand to mark one quiet strength you carry today."),
            MindfulQuote(8, "Keep your face always toward the sunshine—and shadows will fall behind you.", "Walt Whitman", "Smile softly at the corners of your eyes as you smooth the sand."),
            MindfulQuote(9, "No matter how long the winter, spring is sure to follow.", "Proverb", "Plant a tiny tuft of moss and give yourself permission to grow gently."),
            MindfulQuote(10, "True happiness is to enjoy the present, without anxious dependence upon the future.", "Seneca", "There is no score here, no rush—only this breath and this calm stroke."),
            MindfulQuote(11, "Try to be a rainbow in someone's cloud.", "Maya Angelou", "Hold one warm, grateful thought for someone who brings you peace."),
            MindfulQuote(12, "It does not matter how slowly you go as long as you do not stop.", "Confucius", "Move at the speed of calm water—gentle, steady, and kind to yourself."),
            MindfulQuote(13, "Although the world is full of suffering, it is also full of the overcoming of it.", "Helen Keller", "Breathe in steadiness, breathe out tension, and rest in this quiet space.")
        )
    }
}
