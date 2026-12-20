package net.htkenterprises.shizuku.game

import android.graphics.Bitmap
import android.graphics.Color
import net.htkenterprises.shizuku.model.GardenTheme
import kotlin.math.PI
import kotlin.math.abs
import kotlin.math.ceil
import kotlin.math.cos
import kotlin.math.floor
import kotlin.math.hypot
import kotlin.math.max
import kotlin.math.min
import kotlin.math.sin
import kotlin.math.sqrt

class SandField(val width: Int = 220, val height: Int = 420) {
    private val heights = FloatArray(width * height)
    private val grain = FloatArray(width * height)
    private val pixels = IntArray(width * height)
    private val bitmap: Bitmap = Bitmap.createBitmap(width, height, Bitmap.Config.ARGB_8888)
    private val undoStack = ArrayDeque<FloatArray>()

    private var baseR = 243f
    private var baseG = 237f
    private var baseB = 226f
    private var lightR = 255f
    private var lightG = 253f
    private var lightB = 247f
    private var shadowR = 186f
    private var shadowG = 183f
    private var shadowB = 169f

    private val sunX = -0.64f
    private val sunY = -0.60f
    private val sunZ = 0.48f

    @Volatile
    var isDirty = true
        private set

    init {
        generateMineralGrain()
        fillInitialZenPattern()
        rebuildBitmap()
    }

    private fun generateMineralGrain() {
        var seed = 0x5EED_B07A_41C1L
        fun nextRand(): Float {
            seed = seed * 6364136223846793005L + 1442695040888963407L
            val v = ((seed ushr 33) and 0xFFFFFFL).toFloat() / 0xFFFFFF.toFloat()
            return (v - 0.5f) * 2f
        }
        for (y in 0 until height) {
            for (x in 0 until width) {
                val idx = y * width + x
                val fine = nextRand() * 0.65f
                val ch = nextRand()
                val speckle = if (ch > 0.94f) -0.9f else if (ch < -0.95f) 0.6f else 0f
                val fiber = sin(x * 0.14f + y * 0.04f) * 0.08f
                grain[idx] = fine + speckle + fiber
            }
        }
    }

    fun fillInitialZenPattern() {
        val w = width.toFloat()
        val h = height.toFloat()
        val piF = PI.toFloat()
        for (y in 0 until height) {
            val ny = y / h
            for (x in 0 until width) {
                val nx = x / w
                val waveOffset = sin(nx * piF * 2.15f) * 0.032f + sin(nx * piF * 4.2f + 0.8f) * 0.008f
                heights[y * width + x] = sin((ny + waveOffset) * 32f * piF) * 0.48f
            }
        }
        isDirty = true
    }

    fun clearSmooth() {
        heights.fill(0f)
        isDirty = true
    }

    fun setTheme(theme: GardenTheme) {
        val p = theme.sandPalette
        baseR = p.baseR; baseG = p.baseG; baseB = p.baseB
        lightR = p.lightR; lightG = p.lightG; lightB = p.lightB
        shadowR = p.shadowR; shadowG = p.shadowG; shadowB = p.shadowB
        isDirty = true
    }

    fun pushUndoSnapshot() {
        undoStack.addLast(heights.copyOf())
        if (undoStack.size > 12) undoStack.removeFirst()
    }

    val canUndo: Boolean get() = undoStack.isNotEmpty()

    fun popUndoSnapshot(): Boolean {
        val prev = undoStack.removeLastOrNull() ?: return false
        prev.copyInto(heights)
        isDirty = true
        return true
    }

    fun rakeSegment(x0Norm: Float, y0Norm: Float, x1Norm: Float, y1Norm: Float, tines: Int, tineSpacing: Float, strength: Float = 0.78f) {
        val x0 = x0Norm * (width - 1)
        val y0 = y0Norm * (height - 1)
        val x1 = x1Norm * (width - 1)
        val y1 = y1Norm * (height - 1)
        val dx = x1 - x0
        val dy = y1 - y0
        val dist = hypot(dx, dy)
        if (dist < 0.25f) return

        val nx = -dy / dist
        val ny = dx / dist
        val halfWidth = (tines - 1) * 0.5f * tineSpacing
        val softEdge = tineSpacing * 0.9f
        val maxEdge = halfWidth + softEdge
        val pad = ceil(halfWidth + tineSpacing * 1.15f).toInt()

        val minX = max(0, floor(min(x0, x1)).toInt() - pad)
        val maxX = min(width - 1, ceil(max(x0, x1)).toInt() + pad)
        val minY = max(0, floor(min(y0, y1)).toInt() - pad)
        val maxY = min(height - 1, ceil(max(y0, y1)).toInt() + pad)
        val segLenSq = dx * dx + dy * dy
        val twoPi = (PI * 2.0).toFloat()

        for (y in minY..maxY) {
            val fy = y.toFloat()
            for (x in minX..maxX) {
                val fx = x.toFloat()
                val t = max(0f, min(1f, ((fx - x0) * dx + (fy - y0) * dy) / segLenSq))
                val projX = x0 + dx * t
                val projY = y0 + dy * t
                val perp = (fx - projX) * nx + (fy - projY) * ny
                val absPerp = abs(perp)
                if (absPerp > maxEdge) continue

                val edgeW = if (absPerp <= halfWidth) 1f else {
                    val u = (absPerp - halfWidth) / softEdge
                    max(0f, 1f - u * u * (3f - 2f * u))
                }
                val profile = -cos((perp / tineSpacing) * twoPi) * 0.92f * 0.85f
                val idx = y * width + x
                val cur = heights[idx]
                heights[idx] = max(-1f, min(1f, cur + (profile - cur) * edgeW * strength * 0.62f))
            }
        }
        isDirty = true
    }

    fun smoothSegment(x0Norm: Float, y0Norm: Float, x1Norm: Float, y1Norm: Float, radius: Float = 20f, strength: Float = 0.34f) {
        val x0 = x0Norm * (width - 1)
        val y0 = y0Norm * (height - 1)
        val x1 = x1Norm * (width - 1)
        val y1 = y1Norm * (height - 1)
        val dx = x1 - x0
        val dy = y1 - y0
        val segLenSq = max(0.001f, dx * dx + dy * dy)
        val pad = ceil(radius).toInt()
        val minX = max(0, floor(min(x0, x1)).toInt() - pad)
        val maxX = min(width - 1, ceil(max(x0, x1)).toInt() + pad)
        val minY = max(0, floor(min(y0, y1)).toInt() - pad)
        val maxY = min(height - 1, ceil(max(y0, y1)).toInt() + pad)

        for (y in minY..maxY) {
            val fy = y.toFloat()
            for (x in minX..maxX) {
                val fx = x.toFloat()
                val t = max(0f, min(1f, ((fx - x0) * dx + (fy - y0) * dy) / segLenSq))
                val d = hypot(fx - (x0 + dx * t), fy - (y0 + dy * t))
                if (d > radius) continue
                val f = 1f - d / radius
                heights[y * width + x] *= (1f - f * f * strength)
            }
        }
        isDirty = true
    }

    fun stampStoneRing(nx: Float, ny: Float, radiusNorm: Float, ringCount: Int = 3) {
        val cx = nx * (width - 1)
        val cy = ny * (height - 1)
        val sr = radiusNorm * width
        val outer = sr + ringCount * 8.2f + 5f
        val pad = ceil(outer).toInt()
        val minX = max(0, floor(cx).toInt() - pad)
        val maxX = min(width - 1, ceil(cx).toInt() + pad)
        val minY = max(0, floor(cy).toInt() - pad)
        val maxY = min(height - 1, ceil(cy).toInt() + pad)
        val span = outer - sr
        val twoPi = (PI * 2.0).toFloat()

        for (y in minY..maxY) {
            val dy = y - cy
            for (x in minX..maxX) {
                val dx = x - cx
                val d = hypot(dx, dy)
                if (d < sr * 0.65f || d > outer) continue
                val distEdge = d - sr
                val env = max(0f, min(1f, 1f - max(0f, distEdge) / span))
                val smoothEnv = env * env * (3f - 2f * env)
                val wave = cos((distEdge / 8f) * twoPi) * 0.78f
                val idx = y * width + x
                heights[idx] = heights[idx] * (1f - smoothEnv * 0.78f) + wave * smoothEnv * 0.78f
            }
        }
        isDirty = true
    }

    fun stampRippleWave(nx: Float, ny: Float, radiusNorm: Float, amplitude: Float = 0.55f) {
        val cx = nx * (width - 1)
        val cy = ny * (height - 1)
        val r = radiusNorm * width
        val band = 13f
        val pad = ceil(r + band).toInt()
        val minX = max(0, floor(cx).toInt() - pad)
        val maxX = min(width - 1, ceil(cx).toInt() + pad)
        val minY = max(0, floor(cy).toInt() - pad)
        val maxY = min(height - 1, ceil(cy).toInt() + pad)
        val halfPi = (PI * 0.5).toFloat()
        val twoPi = (PI * 2.0).toFloat()

        for (y in minY..maxY) {
            val dy = y - cy
            for (x in minX..maxX) {
                val delta = hypot(x - cx, dy) - r
                if (abs(delta) > band) continue
                val u = delta / band
                val env = cos(u * halfPi)
                val ripple = sin(u * twoPi) * env * env * amplitude
                val idx = y * width + x
                heights[idx] = max(-1f, min(1f, heights[idx] * 0.88f + ripple * 0.55f))
            }
        }
        isDirty = true
    }

    fun getUpdatedBitmap(): Bitmap {
        if (isDirty) rebuildBitmap()
        return bitmap
    }

    private fun rebuildBitmap() {
        val wm1 = (width - 1).toFloat()
        val hm1 = (height - 1).toFloat()
        for (y in 0 until height) {
            val ym = max(0, y - 1)
            val yp = min(height - 1, y + 1)
            val row = y * width
            val rowM = ym * width
            val rowP = yp * width
            val ey = abs(y / hm1 - 0.5f) * 2f

            for (x in 0 until width) {
                val xm = max(0, x - 1)
                val xp = min(width - 1, x + 1)
                val h = heights[row + x]
                val gx = (heights[row + xp] - heights[row + xm]) * 2.55f
                val gy = (heights[rowP + x] - heights[rowM + x]) * 2.55f
                val invLen = 1f / sqrt(gx * gx + gy * gy + 1f)
                val ndotl = max(0f, min(1f, (-gx * sunX - gy * sunY + sunZ) * invLen))
                val light = (0.56f + h * 0.10f) + ndotl * 0.44f - 0.21f

                val r: Float; val g: Float; val b: Float
                if (light >= 0.52f) {
                    val t = min(1f, (light - 0.52f) / 0.48f)
                    r = baseR + (lightR - baseR) * t
                    g = baseG + (lightG - baseG) * t
                    b = baseB + (lightB - baseB) * t
                } else {
                    val t = min(1f, (0.52f - light) / 0.52f) * 0.85f
                    r = baseR + (shadowR - baseR) * t
                    g = baseG + (shadowG - baseG) * t
                    b = baseB + (shadowB - baseB) * t
                }

                val gn = grain[row + x] * 6.5f
                val ex = abs(x / wm1 - 0.5f) * 2f
                val vig = max(0f, (ex * ex * 0.65f + ey * ey * 0.65f) - 0.45f) * 14f

                val ri = max(0, min(255, (r + gn - vig).toInt()))
                val gi = max(0, min(255, (g + gn - vig * 0.92f).toInt()))
                val bi = max(0, min(255, (b + gn - vig * 0.78f).toInt()))
                pixels[row + x] = Color.rgb(ri, gi, bi)
            }
        }
        bitmap.setPixels(pixels, 0, width, 0, 0, width, height)
        isDirty = false
    }
}
