package net.htkenterprises.shizuku.audio

import android.media.AudioAttributes
import android.media.AudioFormat
import android.media.AudioTrack
import net.htkenterprises.shizuku.model.SoundscapeMode
import kotlin.concurrent.thread
import kotlin.math.PI
import kotlin.math.abs
import kotlin.math.max
import kotlin.math.min
import kotlin.math.pow
import kotlin.math.sin
import kotlin.math.tanh
import kotlin.random.Random

/**
 * Procedural soothing audio engine using Android AudioTrack PCM streaming.
 * Zero bundled audio files required.
 */
object AmbientSoundEngine {
    private const val SAMPLE_RATE = 44100
    @Volatile private var isRunning = false
    @Volatile var mode: SoundscapeMode = SoundscapeMode.MORNING_BREEZE
        private set

    @Volatile private var rakeIntensity = 0f
    @Volatile private var smoothIntensity = 0f
    @Volatile private var targetSleepVolume = 1f

    // One-shot voices
    @Volatile private var chimeFreq = 392f
    @Volatile private var chimeEnv = 0f
    @Volatile private var chimeDecay = 0.99974f
    @Volatile private var kalimbaFreq = 523.25f
    @Volatile private var kalimbaEnv = 0f
    @Volatile private var dropFreq = 440f
    @Volatile private var dropTarget = 660f
    @Volatile private var dropEnv = 0f
    @Volatile private var stoneFreq = 165f
    @Volatile private var stoneEnv = 0f
    @Volatile private var gustEnv = 0f

    private var track: AudioTrack? = null
    private var worker: Thread? = null

    private val chimeScale = floatArrayOf(261.63f, 293.66f, 329.63f, 392.00f, 440.00f, 523.25f, 587.33f, 659.25f)
    private val kalimbaScale = floatArrayOf(329.63f, 392.00f, 440.00f, 523.25f, 587.33f, 659.25f)
    private val fluteScale = floatArrayOf(261.63f, 293.66f, 329.63f, 392.00f, 440.00f, 523.25f, 587.33f)
    private val musicBoxPattern = floatArrayOf(523.25f, 659.25f, 783.99f, 659.25f, 493.88f, 587.33f, 739.99f, 587.33f, 440.00f, 523.25f, 659.25f, 392.00f)

    fun start() {
        if (isRunning) return
        val minBuf = AudioTrack.getMinBufferSize(
            SAMPLE_RATE,
            AudioFormat.CHANNEL_OUT_MONO,
            AudioFormat.ENCODING_PCM_16BIT
        )
        val bufferSamples = max(1024, minBuf / 2)
        val audioTrack = try {
            AudioTrack.Builder()
                .setAudioAttributes(
                    AudioAttributes.Builder()
                        .setUsage(AudioAttributes.USAGE_GAME)
                        .setContentType(AudioAttributes.CONTENT_TYPE_MUSIC)
                        .build()
                )
                .setAudioFormat(
                    AudioFormat.Builder()
                        .setEncoding(AudioFormat.ENCODING_PCM_16BIT)
                        .setSampleRate(SAMPLE_RATE)
                        .setChannelMask(AudioFormat.CHANNEL_OUT_MONO)
                        .build()
                )
                .setBufferSizeInBytes(bufferSamples * 2)
                .setTransferMode(AudioTrack.MODE_STREAM)
                .build()
        } catch (_: Throwable) {
            return
        }

        track = audioTrack
        isRunning = true
        try { audioTrack.play() } catch (_: Throwable) { isRunning = false; return }

        worker = thread(isDaemon = true, name = "ShizukuAudio") {
            val pcm = ShortArray(bufferSamples)
            val dt = 1f / SAMPLE_RATE
            val twoPi = (PI * 2.0).toFloat()

            var rng = -0x61C8_8646_80B5_83EBL
            var p0 = 0f; var p1 = 0f; var p2 = 0f
            var breezeFilter = 0f; var breezeLFO = 0f
            var curRake = 0f; var curSmooth = 0f; var sleepVol = 1f
            var breezeG = 0.045f; var rainG = 0f; var bowlG = 0f; var oceanG = 0f; var lullabyG = 0f
            var bowlP1 = 0f; var bowlP2 = 0f; var bowlP3 = 0f; var bowlLFO = 0f
            var oceanLFO = 0f; var oceanLP = 0f
            var lullabySubP = 0f; var cricketP = 0f; var cricketLFO = 0f
            var fluteP = 0f; var fluteF = 392f; var fluteTF = 392f; var fluteEnv = 0f; var fluteCool = 24000; var fluteVib = 0f; var fluteLP = 0f
            var boxP = 0f; var boxF = 523.25f; var boxEnv = 0f; var boxCool = 18000; var boxIdx = 0
            var sandLP1 = 0f; var sandLP2 = 0f; var masterLP = 0f
            var chimeP = 0f; var kalimbaP = 0f; var dropP = 0f; var stoneP = 0f
            var rainCool = 22000

            while (isRunning) {
                val m = mode
                val tBreeze = if (m == SoundscapeMode.MORNING_BREEZE || m == SoundscapeMode.FOREST_FLUTE || m == SoundscapeMode.MUSIC_BOX) 0.042f else 0f
                val tRain = if (m == SoundscapeMode.GENTLE_RAIN) 0.075f else 0f
                val tBowl = if (m == SoundscapeMode.SINGING_BOWL) 0.088f else 0f
                val tOcean = if (m == SoundscapeMode.OCEAN_TIDE) 0.145f else 0f
                val tLullaby = if (m == SoundscapeMode.EVENING_LULLABY) 0.068f else 0f
                val silent = m == SoundscapeMode.SILENT

                for (i in pcm.indices) {
                    curRake += (rakeIntensity - curRake) * 0.0045f
                    curSmooth += (smoothIntensity - curSmooth) * 0.0035f
                    sleepVol += (targetSleepVolume - sleepVol) * 0.000045f

                    breezeG += (tBreeze - breezeG) * 0.00028f
                    rainG += (tRain - rainG) * 0.00028f
                    bowlG += (tBowl - bowlG) * 0.00025f
                    oceanG += (tOcean - oceanG) * 0.00022f
                    lullabyG += (tLullaby - lullabyG) * 0.00025f

                    rng = rng xor (rng shl 13)
                    rng = rng xor (rng ushr 7)
                    rng = rng xor (rng shl 17)
                    val white = ((rng and 0xFFFFL).toFloat() / 32768f) - 1f

                    p0 = 0.997f * p0 + white * 0.029f
                    p1 = 0.985f * p1 + white * 0.032f
                    p2 = 0.950f * p2 + white * 0.048f
                    val pink = (p0 + p1 + p2 + white * 0.12f) * 0.55f

                    breezeLFO += dt * 0.11f
                    breezeFilter += (pink - breezeFilter) * 0.045f
                    val breezeOut = breezeFilter * breezeG * (0.62f + 0.38f * sin(breezeLFO * twoPi)) * 2.2f

                    val rainOut = pink * rainG * 1.45f
                    if (m == SoundscapeMode.GENTLE_RAIN && --rainCool <= 0) {
                        rainCool = max(8000, (SAMPLE_RATE * (0.45f + ((rng and 0xFFL).toFloat() / 255f) * 1.4f)).toInt())
                        val bf = 340f + ((rng ushr 8) and 0x7FL).toFloat() * 2.2f
                        dropFreq = bf; dropTarget = bf * 1.38f; dropEnv = 0.32f; dropP = 0f
                    }

                    bowlLFO += dt * 0.18f
                    val shimmer = 0.80f + 0.20f * sin(bowlLFO * twoPi)
                    bowlP1 += 130.81f * dt; bowlP2 += 196.00f * dt; bowlP3 += 293.66f * dt
                    val bowlOut = (sin(bowlP1 * twoPi) * 0.52f + sin(bowlP2 * twoPi) * 0.30f * shimmer + sin(bowlP3 * twoPi) * 0.14f * (1.15f - shimmer)) * bowlG

                    oceanLFO += dt * 0.105f
                    val tide = (0.5f + 0.5f * sin(oceanLFO * twoPi)).pow(1.7f)
                    oceanLP += (pink - oceanLP) * (0.02f + tide * 0.085f)
                    val oceanOut = oceanLP * (0.28f + tide * 0.95f) * oceanG * 2f

                    lullabySubP += 110f * dt; cricketP += 3120f * dt; cricketLFO += dt * 1.35f
                    val chirp = max(0f, sin(cricketLFO * twoPi)).pow(8f) * 0.025f
                    val lullabyOut = (sin(lullabySubP * twoPi) * 0.38f + sin(cricketP * twoPi) * chirp) * lullabyG

                    var fluteOut = 0f
                    if (m == SoundscapeMode.FOREST_FLUTE) {
                        if (--fluteCool <= 0) {
                            fluteTF = fluteScale[abs((rng ushr 16).toInt()) % fluteScale.size]
                            fluteEnv = 0.85f
                            fluteCool = (SAMPLE_RATE * (2.6f + ((rng and 0x7FL).toFloat() / 127f) * 2.2f)).toInt()
                        }
                        fluteF += (fluteTF - fluteF) * 0.0005f
                        fluteVib += dt * 4.4f
                        fluteP += fluteF * (1f + sin(fluteVib * twoPi) * 0.004f) * dt
                        fluteLP += (white - fluteLP) * 0.08f
                        fluteOut = (sin(fluteP * twoPi) * 0.78f + sin(fluteP * twoPi * 2f) * 0.14f + fluteLP * 0.14f) * fluteEnv * 0.16f
                        fluteEnv *= 0.999935f
                    } else if (fluteEnv > 0.001f) fluteEnv *= 0.9996f

                    var boxOut = 0f
                    if (m == SoundscapeMode.MUSIC_BOX) {
                        if (--boxCool <= 0) {
                            boxF = musicBoxPattern[boxIdx % musicBoxPattern.size]
                            boxIdx++; boxP = 0f; boxEnv = 0.88f
                            boxCool = (SAMPLE_RATE * (if (boxIdx % 4 == 0) 1.55f else 0.92f)).toInt()
                        }
                        boxP += boxF * dt
                        boxOut = (sin(boxP * twoPi) + sin(boxP * twoPi * 3f) * 0.16f * boxEnv) * boxEnv * 0.12f
                        boxEnv *= 0.99962f
                    } else if (boxEnv > 0.001f) boxEnv *= 0.9995f

                    sandLP1 += (pink - sandLP1) * 0.22f
                    sandLP2 += (sandLP1 - sandLP2) * 0.035f
                    val rakeWave = (sandLP1 - sandLP2) * 2.4f * curRake * 0.28f
                    val smoothWave = sandLP2 * 1.9f * curSmooth * 0.24f

                    var gustOut = 0f
                    if (gustEnv > 0.0005f) { gustOut = breezeFilter * gustEnv * 0.55f; gustEnv *= 0.99975f }

                    var chimeOut = 0f
                    if (chimeEnv > 0.0004f) {
                        chimeP += chimeFreq * dt
                        chimeOut = (sin(chimeP * twoPi) + sin(chimeP * twoPi * 2f) * 0.18f) * chimeEnv * 0.16f
                        chimeEnv *= chimeDecay
                    }
                    var kalimbaOut = 0f
                    if (kalimbaEnv > 0.0004f) {
                        kalimbaP += kalimbaFreq * dt
                        kalimbaOut = (sin(kalimbaP * twoPi) + sin(kalimbaP * twoPi * 3f) * 0.08f * kalimbaEnv) * kalimbaEnv * 0.20f
                        kalimbaEnv *= 0.99945f
                    }
                    var dropOut = 0f
                    if (dropEnv > 0.0004f) {
                        dropFreq += (dropTarget - dropFreq) * 0.0018f
                        dropP += dropFreq * dt
                        dropOut = sin(dropP * twoPi) * dropEnv * 0.20f
                        dropEnv *= 0.99952f
                    }
                    var stoneOut = 0f
                    if (stoneEnv > 0.0004f) {
                        stoneP += stoneFreq * dt
                        stoneOut = (sin(stoneP * twoPi) + sin(stoneP * twoPi * 2.6f) * 0.12f * stoneEnv) * stoneEnv * 0.28f
                        stoneEnv *= 0.9972f
                    }

                    val sum = if (silent) 0f else (
                        breezeOut + rainOut + bowlOut + oceanOut + lullabyOut +
                            fluteOut + boxOut + rakeWave + smoothWave + gustOut +
                            chimeOut + kalimbaOut + dropOut + stoneOut
                        ) * sleepVol

                    masterLP += (sum - masterLP) * 0.36f
                    val out = tanh(masterLP * 1.15f) * 0.85f
                    pcm[i] = (max(-1f, min(1f, out)) * Short.MAX_VALUE).toInt().toShort()
                }
                audioTrack.write(pcm, 0, pcm.size)
            }
        }
    }

    fun stop() {
        isRunning = false
        try { track?.stop(); track?.release() } catch (_: Throwable) {}
        track = null
    }

    fun setMode(newMode: SoundscapeMode) {
        mode = newMode
        if (newMode != SoundscapeMode.SILENT) {
            targetSleepVolume = 1f
            if (!isRunning) start()
        }
    }

    fun setSleepFade(active: Boolean) { targetSleepVolume = if (active) 0f else 1f }
    fun updateRakeVelocity(speed: Float) { rakeIntensity = min(1f, max(0f, speed / 1200f)) }
    fun updateSmoothVelocity(speed: Float) { smoothIntensity = min(1f, max(0f, speed / 1100f)) }
    fun stopRake() { rakeIntensity = 0f; smoothIntensity = 0f }

    fun playWindGust() { gustEnv = 0.85f; playChime(Random.nextInt(3, chimeScale.size)) }
    fun playStoneTap() { stoneFreq = 140f + Random.nextFloat() * 50f; stoneEnv = 0.95f }
    fun playMossKalimba(seed: Int = 0) { kalimbaFreq = kalimbaScale[abs(seed) % kalimbaScale.size]; kalimbaEnv = 0.82f }
    fun playChime(pitchIndex: Int? = null) {
        val idx = pitchIndex?.let { abs(it) % chimeScale.size } ?: Random.nextInt(chimeScale.size)
        chimeFreq = chimeScale[idx]; chimeEnv = 0.80f; chimeDecay = 0.99974f
    }
    fun playRippleChime() {
        val b = 360f + Random.nextFloat() * 160f
        dropFreq = b; dropTarget = b * 1.42f; dropEnv = 0.72f
        playChime(Random.nextInt(2, chimeScale.size))
    }
    fun playButterflySparkle() { chimeFreq = 587f + Random.nextFloat() * 197f; chimeEnv = 0.65f; chimeDecay = 0.99962f }
    fun playBreathCue(inhale: Boolean) { chimeFreq = if (inhale) 329.63f else 261.63f; chimeEnv = 0.55f; chimeDecay = 0.99982f }
}
