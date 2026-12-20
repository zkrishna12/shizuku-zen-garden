package net.htkenterprises.shizuku.ui

import android.app.Activity
import android.content.Intent
import android.net.Uri
import androidx.compose.animation.AnimatedVisibility
import androidx.compose.animation.core.LinearEasing
import androidx.compose.animation.core.RepeatMode
import androidx.compose.animation.core.animateFloat
import androidx.compose.animation.core.animateFloatAsState
import androidx.compose.animation.core.infiniteRepeatable
import androidx.compose.animation.core.rememberInfiniteTransition
import androidx.compose.animation.core.tween
import androidx.compose.animation.fadeIn
import androidx.compose.animation.fadeOut
import androidx.compose.foundation.Canvas
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.gestures.detectDragGestures
import androidx.compose.foundation.gestures.detectTapGestures
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.navigationBarsPadding
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.statusBarsPadding
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.verticalScroll
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.automirrored.rounded.Undo
import androidx.compose.material.icons.rounded.Air
import androidx.compose.material.icons.rounded.Close
import androidx.compose.material.icons.rounded.Eco
import androidx.compose.material.icons.rounded.FormatQuote
import androidx.compose.material.icons.rounded.MoreHoriz
import androidx.compose.material.icons.rounded.MusicNote
import androidx.compose.material.icons.rounded.Person
import androidx.compose.material.icons.rounded.Refresh
import androidx.compose.material.icons.rounded.Reorder
import androidx.compose.material.icons.rounded.SelfImprovement
import androidx.compose.material.icons.rounded.AutoAwesome
import androidx.compose.material.icons.rounded.Visibility
import androidx.compose.material.icons.rounded.WaterDrop
import androidx.compose.material.icons.rounded.Circle
import androidx.compose.material3.Button
import androidx.compose.material3.ButtonDefaults
import androidx.compose.material3.DropdownMenu
import androidx.compose.material3.DropdownMenuItem
import androidx.compose.material3.ExperimentalMaterial3Api
import androidx.compose.material3.HorizontalDivider
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.ModalBottomSheet
import androidx.compose.material3.OutlinedTextField
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.collectAsState
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableFloatStateOf
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.mutableLongStateOf
import androidx.compose.runtime.mutableStateListOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.draw.scale
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.Path
import androidx.compose.ui.graphics.asImageBitmap
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.graphics.drawscope.rotate
import androidx.compose.ui.graphics.vector.ImageVector
import androidx.compose.ui.input.pointer.pointerInput
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.text.font.FontFamily
import androidx.compose.ui.text.font.FontStyle
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.text.style.TextDecoration
import androidx.compose.ui.unit.IntSize
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import kotlinx.coroutines.delay
import net.htkenterprises.shizuku.audio.AmbientSoundEngine
import net.htkenterprises.shizuku.audio.HapticsManager
import net.htkenterprises.shizuku.game.SandField
import net.htkenterprises.shizuku.model.BotanicalPalette
import net.htkenterprises.shizuku.model.GardenTheme
import net.htkenterprises.shizuku.model.GardenTool
import net.htkenterprises.shizuku.model.MindfulQuote
import net.htkenterprises.shizuku.model.MossRecord
import net.htkenterprises.shizuku.model.PlacementSize
import net.htkenterprises.shizuku.model.RakeStyle
import net.htkenterprises.shizuku.model.SleepTimerOption
import net.htkenterprises.shizuku.model.SoundscapeMode
import net.htkenterprises.shizuku.model.StoneRecord
import net.htkenterprises.shizuku.model.StoneVariant
import net.htkenterprises.shizuku.services.BillingManager
import net.htkenterprises.shizuku.services.GardenStorage
import kotlin.math.PI
import kotlin.math.cos
import kotlin.math.hypot
import kotlin.math.sin
import kotlin.random.Random

private data class ActiveRipple(val nx: Float, val ny: Float, val createdAt: Long)

private fun defaultStones(): List<StoneRecord> = listOf(
    StoneRecord(nx = 0.34f, ny = 0.40f, radiusRatio = 0.082f, rotation = -0.25f, variant = StoneVariant.RIVER_SLATE, aspectRatio = 1.24f),
    StoneRecord(nx = 0.48f, ny = 0.47f, radiusRatio = 0.052f, rotation = 0.45f, variant = StoneVariant.WARM_LIMESTONE, aspectRatio = 1.15f),
    StoneRecord(nx = 0.72f, ny = 0.66f, radiusRatio = 0.068f, rotation = 0.15f, variant = StoneVariant.MOSSY_GRANITE, aspectRatio = 1.32f)
)

private fun defaultMosses(): List<MossRecord> = listOf(
    MossRecord(nx = 0.25f, ny = 0.35f, scale = 1.05f, rotation = 0.2f, hasBlossom = true, colorSeed = 0),
    MossRecord(nx = 0.29f, ny = 0.33f, scale = 0.78f, rotation = -0.4f, hasBlossom = false, colorSeed = 1),
    MossRecord(nx = 0.79f, ny = 0.62f, scale = 0.92f, rotation = 0.6f, hasBlossom = true, colorSeed = 2),
    MossRecord(nx = 0.76f, ny = 0.71f, scale = 0.68f, rotation = 0.1f, hasBlossom = false, colorSeed = 3)
)

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun ShizukuApp(billingManager: BillingManager, storage: GardenStorage, haptics: HapticsManager) {
    val context = LocalContext.current
    val sandField = remember { SandField(220, 420) }
    var sandTick by remember { mutableIntStateOf(0) }

    val stones = remember { mutableStateListOf<StoneRecord>() }
    val mosses = remember { mutableStateListOf<MossRecord>() }
    val ripples = remember { mutableStateListOf<ActiveRipple>() }

    var activeTool by remember { mutableStateOf(GardenTool.RAKE) }
    var rakeStyle by remember { mutableStateOf(RakeStyle.FINE) }
    var placementSize by remember { mutableStateOf(PlacementSize.MEDIUM) }
    var theme by remember { mutableStateOf(GardenTheme.MORNING) }
    var soundMode by remember { mutableStateOf(SoundscapeMode.MORNING_BREEZE) }
    var sleepTimer by remember { mutableStateOf(SleepTimerOption.OFF) }
    var hapticsOn by remember { mutableStateOf(true) }
    var showWelcome by remember { mutableStateOf(true) }
    var showQuote by remember { mutableStateOf(true) }
    var quoteIndex by remember { mutableIntStateOf(Random.nextInt(MindfulQuote.library.size)) }
    var isZenFullscreen by remember { mutableStateOf(false) }
    var canUndo by remember { mutableStateOf(false) }

    var showSoundMenu by remember { mutableStateOf(false) }
    var showMoreMenu by remember { mutableStateOf(false) }
    var showAccountSheet by remember { mutableStateOf(false) }
    var showPaywallSheet by remember { mutableStateOf(false) }

    var isSignedIn by remember { mutableStateOf(storage.isSignedIn()) }
    var accountName by remember { mutableStateOf(storage.accountName()) }
    var accountEmail by remember { mutableStateOf(storage.accountEmail()) }
    val isSubscribed by billingManager.isSubscribed.collectAsState()
    val billingMessage by billingManager.statusMessage.collectAsState()

    // Guided 4-7-8 Breathing
    var breathingOn by remember { mutableStateOf(false) }
    var breathLabel by remember { mutableStateOf("inhale") }
    var breathTargetScale by remember { mutableFloatStateOf(0.75f) }
    val breathScale by animateFloatAsState(
        targetValue = breathTargetScale,
        animationSpec = tween(durationMillis = if (breathLabel == "inhale") 4000 else if (breathLabel == "exhale") 8000 else 600),
        label = "breath"
    )

    // Initialize garden on first composition
    LaunchedEffect(Unit) {
        val loadedStones = storage.loadStones()
        val loadedMosses = storage.loadMosses()
        if (loadedStones.isEmpty() && loadedMosses.isEmpty()) {
            stones.addAll(defaultStones())
            mosses.addAll(defaultMosses())
        } else {
            stones.addAll(loadedStones)
            mosses.addAll(loadedMosses)
        }
        stones.forEach { sandField.stampStoneRing(it.nx, it.ny, it.radiusRatio, 3) }
        sandTick++
    }

    // Breathing loop
    LaunchedEffect(breathingOn) {
        if (!breathingOn) return@LaunchedEffect
        var step = 0
        while (breathingOn) {
            when (step % 3) {
                0 -> {
                    breathLabel = "inhale"
                    breathTargetScale = 1.18f
                    AmbientSoundEngine.playBreathCue(true)
                    ripples.add(ActiveRipple(0.5f, 0.48f, System.currentTimeMillis()))
                    delay(4000)
                }
                1 -> {
                    breathLabel = "hold"
                    delay(7000)
                }
                else -> {
                    breathLabel = "exhale"
                    breathTargetScale = 0.68f
                    AmbientSoundEngine.playBreathCue(false)
                    delay(8000)
                }
            }
            step++
        }
    }

    // Sleep timer fade
    LaunchedEffect(sleepTimer) {
        AmbientSoundEngine.setSleepFade(false)
        if (sleepTimer != SleepTimerOption.OFF) {
            delay(sleepTimer.minutes * 60_000L)
            AmbientSoundEngine.setSleepFade(true)
            sleepTimer = SleepTimerOption.OFF
        }
    }

    // Ripple animation ticker
    var animNow by remember { mutableLongStateOf(System.currentTimeMillis()) }
    LaunchedEffect(ripples.size) {
        while (ripples.isNotEmpty()) {
            animNow = System.currentTimeMillis()
            ripples.removeAll { animNow - it.createdAt > 1800L }
            delay(32)
        }
    }

    // Gentle butterfly & sway transition
    val infinite = rememberInfiniteTransition(label = "garden")
    val swayPhase by infinite.animateFloat(
        initialValue = -1f, targetValue = 1f,
        animationSpec = infiniteRepeatable(tween(4600, easing = LinearEasing), RepeatMode.Reverse),
        label = "sway"
    )
    val wingFlap by infinite.animateFloat(
        initialValue = 0.25f, targetValue = 1f,
        animationSpec = infiniteRepeatable(tween(220, easing = LinearEasing), RepeatMode.Reverse),
        label = "wing"
    )

    val pillBg = if (theme.isDark) Color(0xCC2C3140) else Color(0xCCF7F3EC)
    val borderStroke = Color.White.copy(alpha = if (theme.isDark) 0.22f else 0.65f)

    Box(
        modifier = Modifier
            .fillMaxSize()
            .background(theme.backgroundColor)
    ) {
        // Full-bleed interactive Sand Canvas
        var lastNorm by remember { mutableStateOf<Offset?>(null) }
        var draggedStoneId by remember { mutableStateOf<String?>(null) }
        var canvasSize by remember { mutableStateOf(IntSize(1, 1)) }

        Canvas(
            modifier = Modifier
                .fillMaxSize()
                .pointerInput(activeTool, rakeStyle, placementSize) {
                    detectTapGestures(
                        onTap = { pt ->
                            showWelcome = false
                            val nx = (pt.x / size.width).coerceIn(0f, 1f)
                            val ny = (pt.y / size.height).coerceIn(0f, 1f)
                            when (activeTool) {
                                GardenTool.STONE -> {
                                    if (stones.size < 28) {
                                        val r = Random.nextFloat() * (placementSize.stoneMax - placementSize.stoneMin) + placementSize.stoneMin
                                        val rec = StoneRecord(
                                            nx = nx, ny = ny, radiusRatio = r,
                                            rotation = Random.nextFloat() * 1.4f - 0.7f,
                                            variant = StoneVariant.entries.random(),
                                            aspectRatio = 1.08f + Random.nextFloat() * 0.28f
                                        )
                                        stones.add(rec)
                                        sandField.stampStoneRing(nx, ny, r, 3)
                                        sandTick++
                                        storage.saveGarden(stones, mosses)
                                        AmbientSoundEngine.playStoneTap()
                                        haptics.playStonePlace()
                                    }
                                }
                                GardenTool.MOSS -> {
                                    if (mosses.size < 85) {
                                        val sc = Random.nextFloat() * (placementSize.mossMax - placementSize.mossMin) + placementSize.mossMin
                                        val rec = MossRecord(
                                            nx = nx, ny = ny, scale = sc,
                                            rotation = Random.nextFloat() * 6.28f,
                                            hasBlossom = Random.nextFloat() < 0.42f,
                                            colorSeed = Random.nextInt(4)
                                        )
                                        mosses.add(rec)
                                        storage.saveGarden(stones, mosses)
                                        AmbientSoundEngine.playMossKalimba(rec.colorSeed + mosses.size)
                                        haptics.playMossPlace()
                                    }
                                }
                                GardenTool.RIPPLE -> {
                                    ripples.add(ActiveRipple(nx, ny, System.currentTimeMillis()))
                                    sandField.stampRippleWave(nx, ny, 0.14f, 0.55f)
                                    sandTick++
                                    AmbientSoundEngine.playRippleChime()
                                    haptics.playRipple()
                                }
                                else -> {}
                            }
                        },
                        onDoubleTap = { pt ->
                            if (activeTool == GardenTool.STONE) {
                                val nx = pt.x / size.width
                                val ny = pt.y / size.height
                                val hit = stones.lastOrNull {
                                    hypot((it.nx - nx) * size.width, (it.ny - ny) * size.height) < (it.radiusRatio * size.width * 1.2f).coerceAtLeast(60f)
                                }
                                if (hit != null) {
                                    stones.remove(hit)
                                    storage.saveGarden(stones, mosses)
                                    AmbientSoundEngine.playChime(1)
                                    haptics.playMossPlace()
                                }
                            }
                        }
                    )
                }
                .pointerInput(activeTool, rakeStyle, placementSize) {
                    detectDragGestures(
                        onDragStart = { pt ->
                            showWelcome = false
                            val nx = (pt.x / size.width).coerceIn(0f, 1f)
                            val ny = (pt.y / size.height).coerceIn(0f, 1f)
                            lastNorm = Offset(nx, ny)
                            if (activeTool == GardenTool.RAKE || activeTool == GardenTool.SMOOTH) {
                                sandField.pushUndoSnapshot()
                                canUndo = sandField.canUndo
                            } else if (activeTool == GardenTool.STONE) {
                                draggedStoneId = stones.lastOrNull {
                                    hypot((it.nx - nx) * size.width, (it.ny - ny) * size.height) < (it.radiusRatio * size.width * 1.25f).coerceAtLeast(60f)
                                }?.id
                            }
                        },
                        onDrag = { change, dragAmount ->
                            change.consume()
                            val nx = (change.position.x / size.width).coerceIn(0f, 1f)
                            val ny = (change.position.y / size.height).coerceIn(0f, 1f)
                            val prev = lastNorm ?: Offset(nx, ny)
                            val speed = hypot(dragAmount.x, dragAmount.y) * 55f
                            when (activeTool) {
                                GardenTool.RAKE -> {
                                    val spacing = if (rakeStyle == RakeStyle.WIDE) 7.2f else if (rakeStyle == RakeStyle.RIPPLE_COMB) 3.8f else 5.0f
                                    sandField.rakeSegment(prev.x, prev.y, nx, ny, rakeStyle.tines, spacing, 0.78f)
                                    sandTick++
                                    AmbientSoundEngine.updateRakeVelocity(speed)
                                    haptics.playRakeGrain(speed)
                                }
                                GardenTool.SMOOTH -> {
                                    sandField.smoothSegment(prev.x, prev.y, nx, ny, 20f, 0.36f)
                                    sandTick++
                                    AmbientSoundEngine.updateSmoothVelocity(speed)
                                    haptics.playRakeGrain(speed * 0.5f)
                                }
                                GardenTool.STONE -> {
                                    val id = draggedStoneId
                                    if (id != null) {
                                        val idx = stones.indexOfFirst { it.id == id }
                                        if (idx >= 0) stones[idx] = stones[idx].copy(nx = nx, ny = ny)
                                    }
                                }
                                else -> {}
                            }
                            lastNorm = Offset(nx, ny)
                        },
                        onDragEnd = {
                            AmbientSoundEngine.stopRake()
                            val id = draggedStoneId
                            if (id != null) {
                                val st = stones.firstOrNull { it.id == id }
                                if (st != null) {
                                    sandField.stampStoneRing(st.nx, st.ny, st.radiusRatio, 3)
                                    sandTick++
                                    storage.saveGarden(stones, mosses)
                                    AmbientSoundEngine.playStoneTap()
                                    haptics.playStonePlace()
                                }
                            }
                            draggedStoneId = null
                            lastNorm = null
                        },
                        onDragCancel = {
                            AmbientSoundEngine.stopRake()
                            draggedStoneId = null
                            lastNorm = null
                        }
                    )
                }
        ) {
            canvasSize = IntSize(size.width.toInt(), size.height.toInt())
            // Force redraw when sandTick increments
            @Suppress("UNUSED_EXPRESSION") sandTick
            drawImage(
                image = sandField.getUpdatedBitmap().asImageBitmap(),
                dstSize = IntSize(size.width.toInt(), size.height.toInt())
            )

            // Draw swaying moss tufts & blossoms
            val mossPalette = listOf(Color(0xFF6E8F64), Color(0xFF85A678), Color(0xFF5C7D54), Color(0xFF99B88C))
            mosses.forEachIndexed { idx, m ->
                val cx = m.nx * size.width
                val cy = m.ny * size.height
                val s = m.scale * (size.width / 390f).coerceAtLeast(0.85f)
                val baseColor = mossPalette[kotlin.math.abs(m.colorSeed) % mossPalette.size]
                val swayDeg = swayPhase * (2.5f + (idx % 3))
                rotate(swayDeg + (m.rotation * 57.3f), pivot = Offset(cx, cy)) {
                    drawCircle(Color(0x24424E3C), radius = 16f * s, center = Offset(cx + 2.5f * s, cy + 3.2f * s))
                    val offsets = listOf(Offset(-7f, -2f), Offset(6f, -4f), Offset(0f, 5f), Offset(2f, -7f), Offset(0f, 0f))
                    offsets.forEachIndexed { i, off ->
                        val r = (if (i == 4) 10.5f else 7.5f + (i % 2) * 2f) * s
                        drawCircle(baseColor, radius = r, center = Offset(cx + off.x * s, cy + off.y * s))
                    }
                    if (m.hasBlossom) {
                        val fc = if (m.colorSeed % 2 == 0) Color(0xFFFAF5EB) else Color(0xFFBDDEEB)
                        for (p in 0 until 5) {
                            val a = (p * 2.0 * PI / 5.0).toFloat()
                            drawCircle(fc, radius = 3.2f * s, center = Offset(cx + 3f * s + cos(a) * 3.8f * s, cy - 4f * s + sin(a) * 3.8f * s))
                        }
                        drawCircle(Color(0xFFE3C773), radius = 2.2f * s, center = Offset(cx + 3f * s, cy - 4f * s))
                    } else {
                        drawCircle(Color(0xCCBDDFF0), radius = 2.4f * s, center = Offset(cx - 3.8f * s, cy - 2.8f * s))
                    }
                }
            }

            // Draw mineral-speckled river stones
            stones.forEach { st ->
                val cx = st.nx * size.width
                val cy = st.ny * size.height
                val baseR = (st.radiusRatio * size.width).coerceAtLeast(36f)
                val rx = baseR * st.aspectRatio
                val ry = baseR * 0.88f
                val fill = when (st.variant) {
                    StoneVariant.RIVER_SLATE -> Color(0xFF7A8A8F)
                    StoneVariant.WARM_LIMESTONE -> Color(0xFFB8B0A1)
                    StoneVariant.MOSSY_GRANITE -> Color(0xFF8F948C)
                    StoneVariant.CREAM_QUARTZ -> Color(0xFFD9D4C7)
                }
                rotate(st.rotation * 57.3f, pivot = Offset(cx, cy)) {
                    drawOval(Color(0x38575C52), topLeft = Offset(cx - rx + baseR * 0.18f, cy - ry + baseR * 0.22f), size = Size(rx * 2, ry * 2))
                    drawOval(fill, topLeft = Offset(cx - rx, cy - ry), size = Size(rx * 2, ry * 2))
                    drawOval(Color.White.copy(alpha = 0.18f), topLeft = Offset(cx - rx * 0.65f, cy - ry * 0.65f), size = Size(rx * 0.85f, ry * 0.52f))
                    if (st.variant == StoneVariant.MOSSY_GRANITE) {
                        drawOval(Color(0xB8739669), topLeft = Offset(cx, cy - ry * 0.35f), size = Size(rx * 0.72f, ry * 0.50f))
                    }
                }
            }

            // Draw expanding dewy ripples
            ripples.forEach { rp ->
                val p = ((animNow - rp.createdAt) / 1700f).coerceIn(0f, 1f)
                val alpha = (1f - p) * 0.55f
                val rad = 24f + p * 260f
                val c = if (theme.isDark) Color(0xFFEBE0B8).copy(alpha = alpha) else BotanicalPalette.dewyBlue.copy(alpha = alpha)
                drawCircle(c, radius = rad, center = Offset(rp.nx * size.width, rp.ny * size.height), style = Stroke(width = 4f))
            }

            // Gentle fluttering morning butterfly
            val bx = size.width * (0.28f + 0.18f * swayPhase)
            val by = size.height * (0.42f + 0.04f * cos(swayPhase * 3f))
            drawOval(Color(0x224D594D), topLeft = Offset(bx + 8f, by + 12f), size = Size(16f, 10f))
            drawOval(Color(0xEBD6EBF2), topLeft = Offset(bx - 16f * wingFlap, by - 12f), size = Size(16f * wingFlap, 24f))
            drawOval(Color(0xEBFAF5E6), topLeft = Offset(bx, by - 12f), size = Size(16f * wingFlap, 24f))
            drawOval(Color(0xE057665C), topLeft = Offset(bx - 2.5f, by - 9f), size = Size(5f, 18f))

            // Soft sunlit wash
            if (!theme.isDark) {
                drawRect(
                    brush = Brush.linearGradient(
                        colors = listOf(Color(0x38FFFDF2), Color(0x0AD9EDF2), Color(0x0FB8CCB5)),
                        start = Offset.Zero, end = Offset(size.width, size.height)
                    )
                )
            }
        }

        // Guided 4-7-8 Breathing Overlay
        AnimatedVisibility(
            visible = breathingOn,
            enter = fadeIn(), exit = fadeOut(),
            modifier = Modifier.align(Alignment.Center)
        ) {
            Box(
                contentAlignment = Alignment.Center,
                modifier = Modifier
                    .size(160.dp)
                    .scale(breathScale)
                    .clip(CircleShape)
                    .background(if (theme.isDark) Color(0x24D9CCA3) else BotanicalPalette.dewyBlue.copy(alpha = 0.18f))
                    .border(1.5.dp, if (theme.isDark) Color.White.copy(alpha = 0.45f) else BotanicalPalette.dewyBlue.copy(alpha = 0.75f), CircleShape)
            ) {
                Text(breathLabel, fontFamily = FontFamily.Serif, fontSize = 18.sp, color = theme.inkColor)
            }
        }

        // Floating HUD Overlay
        if (!isZenFullscreen) {
            Column(
                modifier = Modifier
                    .fillMaxSize()
                    .statusBarsPadding()
                    .navigationBarsPadding()
                    .padding(horizontal = 16.dp, vertical = 10.dp)
            ) {
                // Top Bar
                Row(
                    modifier = Modifier.fillMaxWidth(),
                    verticalAlignment = Alignment.CenterVertically
                ) {
                    Row(
                        verticalAlignment = Alignment.CenterVertically,
                        modifier = Modifier
                            .clip(CircleShape)
                            .background(pillBg)
                            .border(0.8.dp, borderStroke, CircleShape)
                            .padding(horizontal = 14.dp, vertical = 8.dp)
                    ) {
                        Box(
                            modifier = Modifier
                                .size(8.dp)
                                .clip(CircleShape)
                                .background(if (theme.isDark) Color(0xFFEBD99E) else BotanicalPalette.mossGreen)
                        )
                        Spacer(Modifier.width(7.dp))
                        Text("Shizuku", fontFamily = FontFamily.Serif, fontWeight = FontWeight.SemiBold, fontSize = 15.sp, color = theme.inkColor)
                    }

                    if (canUndo) {
                        Spacer(Modifier.width(8.dp))
                        HudCircleButton(Icons.AutoMirrored.Rounded.Undo, pillBg, borderStroke, theme.inkColor) {
                            if (sandField.popUndoSnapshot()) {
                                canUndo = sandField.canUndo
                                sandTick++
                                AmbientSoundEngine.playChime(2)
                                haptics.playToolSelect()
                            }
                        }
                    }

                    Spacer(Modifier.weight(1f))

                    // Soundscape & Sleep Timer menu
                    Box {
                        HudCircleButton(Icons.Rounded.MusicNote, pillBg, borderStroke, if (soundMode == SoundscapeMode.SILENT) theme.subtleInkColor else BotanicalPalette.dewyBlue) {
                            showSoundMenu = true
                        }
                        DropdownMenu(expanded = showSoundMenu, onDismissRequest = { showSoundMenu = false }) {
                            SoundscapeMode.entries.forEach { m ->
                                DropdownMenuItem(
                                    text = { Text((if (soundMode == m) "✓ " else "") + m.label) },
                                    onClick = {
                                        soundMode = m
                                        AmbientSoundEngine.setMode(m)
                                        haptics.playToolSelect()
                                        showSoundMenu = false
                                    }
                                )
                            }
                            HorizontalDivider()
                            SleepTimerOption.entries.forEach { opt ->
                                DropdownMenuItem(
                                    text = { Text((if (sleepTimer == opt) "✓ " else "") + "Sleep: ${opt.label}") },
                                    onClick = {
                                        sleepTimer = opt
                                        haptics.playToolSelect()
                                        showSoundMenu = false
                                    }
                                )
                            }
                        }
                    }

                    Spacer(Modifier.width(7.dp))
                    HudCircleButton(Icons.Rounded.FormatQuote, pillBg, borderStroke, if (showQuote) BotanicalPalette.mossGreen else theme.inkColor) {
                        showQuote = !showQuote
                        haptics.playToolSelect()
                    }
                    Spacer(Modifier.width(7.dp))
                    HudCircleButton(Icons.Rounded.SelfImprovement, pillBg, borderStroke, if (breathingOn) BotanicalPalette.mossGreen else theme.inkColor) {
                        breathingOn = !breathingOn
                        haptics.playToolSelect()
                    }
                    Spacer(Modifier.width(7.dp))

                    // More Menu
                    Box {
                        HudCircleButton(Icons.Rounded.MoreHoriz, pillBg, borderStroke, theme.inkColor) {
                            showMoreMenu = true
                        }
                        DropdownMenu(expanded = showMoreMenu, onDismissRequest = { showMoreMenu = false }) {
                            DropdownMenuItem(
                                leadingIcon = { Icon(Icons.Rounded.Person, null) },
                                text = { Text(if (isSignedIn) accountName else "Sign In / Account") },
                                onClick = { showMoreMenu = false; showAccountSheet = true }
                            )
                            DropdownMenuItem(
                                leadingIcon = { Icon(Icons.Rounded.AutoAwesome, null) },
                                text = { Text(if (isSubscribed) "Shizuku+ Active" else "New Year Offer · \$10/yr") },
                                onClick = { showMoreMenu = false; showPaywallSheet = true }
                            )
                            HorizontalDivider()
                            GardenTheme.entries.forEach { t ->
                                DropdownMenuItem(
                                    text = { Text((if (theme == t) "✓ " else "") + t.label) },
                                    onClick = {
                                        theme = t
                                        sandField.setTheme(t)
                                        sandTick++
                                        showMoreMenu = false
                                    }
                                )
                            }
                            HorizontalDivider()
                            DropdownMenuItem(
                                text = { Text("Hide Controls (Zen Mode)") },
                                onClick = { isZenFullscreen = true; showMoreMenu = false }
                            )
                            DropdownMenuItem(
                                text = { Text(if (hapticsOn) "Haptics: On" else "Haptics: Off") },
                                onClick = { hapticsOn = !hapticsOn; haptics.isEnabled = hapticsOn; showMoreMenu = false }
                            )
                            DropdownMenuItem(
                                text = { Text("Smooth Sand") },
                                onClick = {
                                    sandField.pushUndoSnapshot()
                                    canUndo = sandField.canUndo
                                    sandField.clearSmooth()
                                    stones.forEach { sandField.stampStoneRing(it.nx, it.ny, it.radiusRatio, 2) }
                                    sandTick++
                                    AmbientSoundEngine.playChime(0)
                                    showMoreMenu = false
                                }
                            )
                            DropdownMenuItem(
                                text = { Text("Restore Morning Garden") },
                                onClick = {
                                    stones.clear(); mosses.clear()
                                    stones.addAll(defaultStones()); mosses.addAll(defaultMosses())
                                    sandField.fillInitialZenPattern()
                                    stones.forEach { sandField.stampStoneRing(it.nx, it.ny, it.radiusRatio, 3) }
                                    sandTick++
                                    storage.saveGarden(stones, mosses)
                                    AmbientSoundEngine.playChime(4)
                                    showMoreMenu = false
                                }
                            )
                        }
                    }
                }

                // Mindful Quote Card
                AnimatedVisibility(visible = showQuote && !breathingOn) {
                    val q = MindfulQuote.library[quoteIndex % MindfulQuote.library.size]
                    Column(
                        modifier = Modifier
                            .padding(top = 12.dp)
                            .fillMaxWidth()
                            .clip(RoundedCornerShape(20.dp))
                            .background(pillBg)
                            .border(0.9.dp, borderStroke, RoundedCornerShape(20.dp))
                            .padding(horizontal = 16.dp, vertical = 12.dp)
                    ) {
                        Row(verticalAlignment = Alignment.CenterVertically) {
                            Icon(Icons.Rounded.Eco, null, tint = BotanicalPalette.mossGreen, modifier = Modifier.size(12.dp))
                            Spacer(Modifier.width(5.dp))
                            Text("MINDFUL MOMENT", fontSize = 9.5.sp, fontWeight = FontWeight.SemiBold, letterSpacing = 1.1.sp, color = theme.subtleInkColor)
                            Spacer(Modifier.weight(1f))
                            Icon(
                                Icons.Rounded.Refresh, "Next quote", tint = theme.subtleInkColor,
                                modifier = Modifier.size(16.dp).clickable {
                                    quoteIndex = (quoteIndex + 1) % MindfulQuote.library.size
                                    AmbientSoundEngine.playChime(quoteIndex)
                                    haptics.playToolSelect()
                                }
                            )
                            Spacer(Modifier.width(12.dp))
                            Icon(
                                Icons.Rounded.Close, "Hide quote", tint = theme.subtleInkColor,
                                modifier = Modifier.size(16.dp).clickable { showQuote = false }
                            )
                        }
                        Spacer(Modifier.height(6.dp))
                        Text("\u201C${q.text}\u201D", fontFamily = FontFamily.Serif, fontSize = 14.sp, lineHeight = 19.sp, color = theme.inkColor)
                        Spacer(Modifier.height(4.dp))
                        Text("— ${q.author}", fontFamily = FontFamily.Serif, fontStyle = FontStyle.Italic, fontWeight = FontWeight.SemiBold, fontSize = 12.sp, color = BotanicalPalette.mossGreen)
                        HorizontalDivider(modifier = Modifier.padding(vertical = 6.dp), color = theme.subtleInkColor.copy(alpha = 0.22f))
                        Text(q.meditation, fontSize = 11.5.sp, lineHeight = 15.sp, color = theme.subtleInkColor)
                    }
                }

                Spacer(Modifier.weight(1f))

                // Welcome whisper
                AnimatedVisibility(visible = showWelcome, modifier = Modifier.align(Alignment.CenterHorizontally)) {
                    Text(
                        "drag gently to rake the morning sand",
                        fontSize = 13.sp,
                        color = theme.inkColor.copy(alpha = 0.85f),
                        modifier = Modifier
                            .padding(bottom = 12.dp)
                            .clip(CircleShape)
                            .background(pillBg)
                            .border(0.8.dp, borderStroke, CircleShape)
                            .padding(horizontal = 18.dp, vertical = 9.dp)
                    )
                }

                // Contextual Rake / Size Pill
                if (activeTool == GardenTool.RAKE) {
                    Row(
                        modifier = Modifier
                            .align(Alignment.CenterHorizontally)
                            .padding(bottom = 10.dp)
                            .clip(CircleShape)
                            .background(pillBg)
                            .border(0.8.dp, borderStroke, CircleShape)
                            .padding(4.dp)
                    ) {
                        RakeStyle.entries.forEach { st ->
                            val sel = rakeStyle == st
                            Text(
                                st.label,
                                fontSize = 11.sp,
                                fontWeight = if (sel) FontWeight.SemiBold else FontWeight.Medium,
                                color = if (sel) theme.inkColor else theme.subtleInkColor,
                                modifier = Modifier
                                    .clip(CircleShape)
                                    .background(if (sel) theme.pillTint else Color.Transparent)
                                    .clickable { rakeStyle = st; haptics.playToolSelect() }
                                    .padding(horizontal = 12.dp, vertical = 5.dp)
                            )
                        }
                    }
                } else if (activeTool == GardenTool.STONE || activeTool == GardenTool.MOSS) {
                    Row(
                        modifier = Modifier
                            .align(Alignment.CenterHorizontally)
                            .padding(bottom = 10.dp)
                            .clip(CircleShape)
                            .background(pillBg)
                            .border(0.8.dp, borderStroke, CircleShape)
                            .padding(4.dp)
                    ) {
                        PlacementSize.entries.forEach { sz ->
                            val sel = placementSize == sz
                            Text(
                                sz.label,
                                fontSize = 11.sp,
                                fontWeight = if (sel) FontWeight.SemiBold else FontWeight.Medium,
                                color = if (sel) theme.inkColor else theme.subtleInkColor,
                                modifier = Modifier
                                    .clip(CircleShape)
                                    .background(if (sel) theme.pillTint else Color.Transparent)
                                    .clickable { placementSize = sz; haptics.playToolSelect() }
                                    .padding(horizontal = 12.dp, vertical = 5.dp)
                            )
                        }
                    }
                }

                // Bottom Tool Dock
                Row(
                    modifier = Modifier
                        .align(Alignment.CenterHorizontally)
                        .clip(RoundedCornerShape(24.dp))
                        .background(pillBg)
                        .border(1.dp, borderStroke, RoundedCornerShape(24.dp))
                        .padding(6.dp),
                    horizontalArrangement = Arrangement.spacedBy(4.dp)
                ) {
                    GardenTool.entries.forEach { tool ->
                        val sel = activeTool == tool
                        val icon = when (tool) {
                            GardenTool.RAKE -> Icons.Rounded.Reorder
                            GardenTool.SMOOTH -> Icons.Rounded.Air
                            GardenTool.STONE -> Icons.Rounded.Circle
                            GardenTool.MOSS -> Icons.Rounded.Eco
                            GardenTool.RIPPLE -> Icons.Rounded.WaterDrop
                        }
                        Column(
                            horizontalAlignment = Alignment.CenterHorizontally,
                            modifier = Modifier
                                .width(62.dp)
                                .clip(RoundedCornerShape(18.dp))
                                .background(if (sel) theme.pillTint else Color.Transparent)
                                .clickable { activeTool = tool; haptics.playToolSelect() }
                                .padding(vertical = 8.dp)
                        ) {
                            Icon(icon, tool.label, tint = if (sel) tool.tintColor else theme.subtleInkColor, modifier = Modifier.size(20.dp))
                            Spacer(Modifier.height(3.dp))
                            Text(tool.label, fontSize = 10.sp, fontWeight = if (sel) FontWeight.SemiBold else FontWeight.Medium, color = if (sel) theme.inkColor else theme.subtleInkColor)
                        }
                    }
                }
            }
        } else {
            // Exit Zen Mode button
            Box(
                modifier = Modifier
                    .align(Alignment.TopEnd)
                    .statusBarsPadding()
                    .padding(16.dp)
            ) {
                HudCircleButton(Icons.Rounded.Visibility, pillBg, borderStroke, theme.inkColor) {
                    isZenFullscreen = false
                }
            }
        }
    }

    // Account Bottom Sheet
    if (showAccountSheet) {
        var nameInput by remember { mutableStateOf("") }
        var emailInput by remember { mutableStateOf("") }
        ModalBottomSheet(onDismissRequest = { showAccountSheet = false }, containerColor = theme.backgroundColor) {
            Column(modifier = Modifier.padding(24.dp).fillMaxWidth(), horizontalAlignment = Alignment.CenterHorizontally) {
                Text(if (isSignedIn) accountName else "Welcome to Shizuku", fontFamily = FontFamily.Serif, fontSize = 22.sp, fontWeight = FontWeight.SemiBold, color = theme.inkColor)
                Spacer(Modifier.height(4.dp))
                Text(if (isSignedIn) (accountEmail ?: "Signed in") else "Sign in to save your calm profile", fontSize = 13.sp, color = theme.subtleInkColor)
                Spacer(Modifier.height(16.dp))
                if (!isSignedIn) {
                    OutlinedTextField(value = nameInput, onValueChange = { nameInput = it }, label = { Text("Your name") }, modifier = Modifier.fillMaxWidth())
                    Spacer(Modifier.height(8.dp))
                    OutlinedTextField(value = emailInput, onValueChange = { emailInput = it }, label = { Text("Email (optional)") }, modifier = Modifier.fillMaxWidth())
                    Spacer(Modifier.height(14.dp))
                    Button(
                        onClick = {
                            val cleanName = nameInput.trim().ifEmpty { "Morning Gardener" }
                            val cleanEmail = emailInput.trim().ifEmpty { null }
                            storage.saveAccount(cleanName, cleanEmail)
                            isSignedIn = true; accountName = cleanName; accountEmail = cleanEmail
                        },
                        colors = ButtonDefaults.buttonColors(containerColor = BotanicalPalette.mossGreen),
                        modifier = Modifier.fillMaxWidth().height(48.dp)
                    ) { Text("Sign In", color = Color.White) }
                } else {
                    Button(
                        onClick = {
                            storage.signOut(); isSignedIn = false; accountName = "Guest Gardener"; accountEmail = null
                        },
                        colors = ButtonDefaults.buttonColors(containerColor = BotanicalPalette.mossGreen),
                        modifier = Modifier.fillMaxWidth().height(48.dp)
                    ) { Text("Sign Out", color = Color.White) }
                    TextButton(onClick = {
                        storage.deleteAccountAndData()
                        stones.clear(); mosses.clear()
                        stones.addAll(defaultStones()); mosses.addAll(defaultMosses())
                        isSignedIn = false; accountName = "Guest Gardener"; accountEmail = null
                    }) { Text("Delete Account & Local Data", color = Color(0xFFC04848)) }
                }
                Spacer(Modifier.height(20.dp))
            }
        }
    }

    // Paywall Bottom Sheet (Google Play Billing: $10/yr New Year Offer & $50/yr Annual)
    if (showPaywallSheet) {
        var selectedId by remember { mutableStateOf(BillingManager.NEW_YEAR_PRODUCT_ID) }
        val activity = context as? Activity
        ModalBottomSheet(onDismissRequest = { showPaywallSheet = false }, containerColor = theme.backgroundColor) {
            Column(
                modifier = Modifier
                    .padding(horizontal = 22.dp, vertical = 10.dp)
                    .verticalScroll(rememberScrollState())
                    .fillMaxWidth(),
                horizontalAlignment = Alignment.CenterHorizontally
            ) {
                Text(
                    "NEW YEAR OFFER · SAVE 80%",
                    fontSize = 10.sp, fontWeight = FontWeight.Bold, color = Color.White, letterSpacing = 1.sp,
                    modifier = Modifier.clip(CircleShape).background(BotanicalPalette.mossGreen).padding(horizontal = 12.dp, vertical = 5.dp)
                )
                Spacer(Modifier.height(8.dp))
                Text("Shizuku+", fontFamily = FontFamily.Serif, fontSize = 28.sp, fontWeight = FontWeight.SemiBold, color = theme.inkColor)
                Text("Unwind deeper with every soundscape, theme, and mindful ritual.", fontSize = 13.sp, color = theme.subtleInkColor, textAlign = TextAlign.Center)
                Spacer(Modifier.height(16.dp))

                PlanCard(
                    title = "New Year Offer", subtitle = "Limited-time annual price",
                    price = "\$10.00", strikethrough = "\$50.00", badge = "BEST VALUE · 80% OFF",
                    selected = selectedId == BillingManager.NEW_YEAR_PRODUCT_ID, theme = theme
                ) { selectedId = BillingManager.NEW_YEAR_PRODUCT_ID }

                Spacer(Modifier.height(10.dp))

                PlanCard(
                    title = "Annual Membership", subtitle = "Standard yearly calm access",
                    price = "\$50.00", strikethrough = null, badge = null,
                    selected = selectedId == BillingManager.REGULAR_PRODUCT_ID, theme = theme
                ) { selectedId = BillingManager.REGULAR_PRODUCT_ID }

                Spacer(Modifier.height(16.dp))

                Button(
                    onClick = { if (activity != null) billingManager.launchPurchase(activity, selectedId) },
                    colors = ButtonDefaults.buttonColors(containerColor = BotanicalPalette.mossGreen),
                    shape = RoundedCornerShape(16.dp),
                    modifier = Modifier.fillMaxWidth().height(52.dp)
                ) {
                    Text(
                        if (selectedId == BillingManager.NEW_YEAR_PRODUCT_ID) "Claim New Year Offer — \$10/yr" else "Continue — \$50/yr",
                        fontSize = 15.sp, fontWeight = FontWeight.SemiBold, color = Color.White
                    )
                }

                billingMessage?.let {
                    Spacer(Modifier.height(8.dp))
                    Text(it, fontSize = 12.sp, color = theme.inkColor, textAlign = TextAlign.Center)
                }

                TextButton(onClick = { billingManager.restorePurchases() }) {
                    Text("Restore Purchases", color = BotanicalPalette.mossGreen, fontWeight = FontWeight.SemiBold)
                }

                Text(
                    "Subscriptions renew automatically unless canceled at least 24 hours before the end of the period in Google Play Account Settings.",
                    fontSize = 10.sp, color = theme.subtleInkColor, textAlign = TextAlign.Center
                )
                Spacer(Modifier.height(8.dp))
                Text(
                    "Privacy Policy",
                    fontSize = 11.sp, color = BotanicalPalette.mossGreen, textDecoration = TextDecoration.Underline,
                    modifier = Modifier.clickable {
                        context.startActivity(Intent(Intent.ACTION_VIEW, Uri.parse("https://zkrishna12.github.io/shizuku-zen-garden/privacy-policy.html")))
                    }
                )
                Spacer(Modifier.height(22.dp))
            }
        }
    }
}

@Composable
private fun HudCircleButton(icon: ImageVector, bg: Color, border: Color, tint: Color, onClick: () -> Unit) {
    Box(
        contentAlignment = Alignment.Center,
        modifier = Modifier
            .size(36.dp)
            .clip(CircleShape)
            .background(bg)
            .border(0.8.dp, border, CircleShape)
            .clickable(onClick = onClick)
    ) {
        Icon(icon, null, tint = tint, modifier = Modifier.size(18.dp))
    }
}

@Composable
private fun PlanCard(
    title: String,
    subtitle: String,
    price: String,
    strikethrough: String?,
    badge: String?,
    selected: Boolean,
    theme: GardenTheme,
    onClick: () -> Unit
) {
    Column(
        modifier = Modifier
            .fillMaxWidth()
            .clip(RoundedCornerShape(16.dp))
            .background(if (theme.isDark) Color(0x33FFFFFF) else Color(0xB3FFFFFF))
            .border(if (selected) 2.dp else 1.dp, if (selected) BotanicalPalette.mossGreen else Color.White.copy(alpha = 0.55f), RoundedCornerShape(16.dp))
            .clickable(onClick = onClick)
            .padding(14.dp)
    ) {
        if (badge != null) {
            Text(badge, fontSize = 9.5.sp, fontWeight = FontWeight.Bold, color = BotanicalPalette.mossGreen, letterSpacing = 0.8.sp)
            Spacer(Modifier.height(4.dp))
        }
        Row(verticalAlignment = Alignment.CenterVertically) {
            Column(Modifier.weight(1f)) {
                Text(title, fontFamily = FontFamily.Serif, fontSize = 16.sp, fontWeight = FontWeight.SemiBold, color = theme.inkColor)
                Text(subtitle, fontSize = 11.5.sp, color = theme.subtleInkColor)
            }
            Column(horizontalAlignment = Alignment.End) {
                if (strikethrough != null) {
                    Text(strikethrough, fontSize = 11.sp, textDecoration = TextDecoration.LineThrough, color = theme.subtleInkColor)
                }
                Row(verticalAlignment = Alignment.Bottom) {
                    Text(price, fontSize = 18.sp, fontWeight = FontWeight.Bold, color = theme.inkColor)
                    Text(" / yr", fontSize = 11.sp, color = theme.subtleInkColor)
                }
            }
        }
    }
}
