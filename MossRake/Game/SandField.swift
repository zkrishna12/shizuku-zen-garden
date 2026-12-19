import CoreGraphics
import Foundation
import SpriteKit

final class SandField {
    let width: Int
    let height: Int

    private var heights: [Float]
    private var grain: [Float]
    private var pixels: [UInt8]
    private var texture: SKTexture?
    private var isDirtyAll: Bool = true
    private var dirtyMinX: Int = 0
    private var dirtyMinY: Int = 0
    private var dirtyMaxX: Int = 0
    private var dirtyMaxY: Int = 0

    // Dynamic theme sand palette
    private var baseR: Float = 243.0
    private var baseG: Float = 237.0
    private var baseB: Float = 226.0

    // Soft sunlit highlight tint
    private var lightR: Float = 255.0
    private var lightG: Float = 253.0
    private var lightB: Float = 247.0

    // Soft groove shadow tint
    private var shadowR: Float = 186.0
    private var shadowG: Float = 183.0
    private var shadowB: Float = 169.0

    // Undo history (capped at 12 snapshots to stay tiny in memory)
    private var undoStack: [[Float]] = []

    // Directional morning sunlight (from top-left)
    private let sunX: Float = -0.64
    private let sunY: Float = -0.60
    private let sunZ: Float = 0.48

    init(width: Int = 220, height: Int = 420) {
        self.width = max(64, width)
        self.height = max(64, height)
        let count = self.width * self.height
        self.heights = [Float](repeating: 0, count: count)
        self.grain = [Float](repeating: 0, count: count)
        self.pixels = [UInt8](repeating: 255, count: count * 4)

        generateMineralGrain()
        fillInitialZenPattern()
        rebuildDirtyPixels()
    }

    private func generateMineralGrain() {
        var seed: UInt64 = 0x5EED_B07A_41C1
        func nextRand() -> Float {
            seed = seed &* 6364136223846793005 &+ 1442695040888963407
            let val = Float((seed >> 33) & 0xFFFFFF) / Float(0xFFFFFF)
            return (val - 0.5) * 2.0
        }

        for y in 0..<height {
            for x in 0..<width {
                let idx = y * width + x
                // Mix fine paper grain with subtle quartz speckles
                let fine = nextRand() * 0.65
                let speckleChance = nextRand()
                let speckle: Float = speckleChance > 0.94 ? -0.9 : (speckleChance < -0.95 ? 0.6 : 0.0)
                // Gentle diagonal linen texture
                let fiber = sin(Float(x) * 0.14 + Float(y) * 0.04) * 0.08
                grain[idx] = fine + speckle + fiber
            }
        }
    }

    func fillInitialZenPattern() {
        let w = Float(width)
        let h = Float(height)
        for y in 0..<height {
            let ny = Float(y) / h
            for x in 0..<width {
                let nx = Float(x) / w
                // Gentle horizontal morning rake waves
                let waveOffset = sin(nx * Float.pi * 2.15) * 0.032 + sin(nx * Float.pi * 4.2 + 0.8) * 0.008
                let phase = (ny + waveOffset) * 32.0 * Float.pi
                let ridge = sin(phase) * 0.48
                heights[y * width + x] = ridge
            }
        }
        markAllDirty()
    }

    func clearSmooth() {
        for i in 0..<heights.count {
            heights[i] = 0
        }
        markAllDirty()
    }

    func setTheme(_ theme: GardenTheme) {
        let p = theme.sandPalette
        baseR = p.base.0; baseG = p.base.1; baseB = p.base.2
        lightR = p.light.0; lightG = p.light.1; lightB = p.light.2
        shadowR = p.shadow.0; shadowG = p.shadow.1; shadowB = p.shadow.2
        markAllDirty()
    }

    func pushUndoSnapshot() {
        undoStack.append(heights)
        if undoStack.count > 12 {
            undoStack.removeFirst()
        }
    }

    var canUndo: Bool { !undoStack.isEmpty }

    func popUndoSnapshot() -> Bool {
        guard let prev = undoStack.popLast() else { return false }
        heights = prev
        markAllDirty()
        return true
    }

    func markAllDirty() {
        isDirtyAll = true
        dirtyMinX = 0
        dirtyMinY = 0
        dirtyMaxX = width - 1
        dirtyMaxY = height - 1
    }

    private func expandDirty(minX: Int, minY: Int, maxX: Int, maxY: Int) {
        let cMinX = max(0, minX - 2)
        let cMinY = max(0, minY - 2)
        let cMaxX = min(width - 1, maxX + 2)
        let cMaxY = min(height - 1, maxY + 2)
        if isDirtyAll {
            return
        }
        if dirtyMaxX == 0 && dirtyMaxY == 0 {
            dirtyMinX = cMinX
            dirtyMinY = cMinY
            dirtyMaxX = cMaxX
            dirtyMaxY = cMaxY
        } else {
            dirtyMinX = min(dirtyMinX, cMinX)
            dirtyMinY = min(dirtyMinY, cMinY)
            dirtyMaxX = max(dirtyMaxX, cMaxX)
            dirtyMaxY = max(dirtyMaxY, cMaxY)
        }
    }

    /// Converts normalized scene coordinate [0, 1] (origin bottom-left) to buffer coordinates (origin top-left).
    private func toGrid(_ normalized: CGPoint) -> (x: Float, y: Float) {
        let gx = Float(normalized.x) * Float(width - 1)
        let gy = Float(1.0 - normalized.y) * Float(height - 1)
        return (gx, gy)
    }

    func rakeSegment(
        from startNorm: CGPoint,
        to endNorm: CGPoint,
        tines: Int = 5,
        tineSpacing: Float = 4.8,
        strength: Float = 0.72
    ) {
        let p0 = toGrid(startNorm)
        let p1 = toGrid(endNorm)
        let dx = p1.x - p0.x
        let dy = p1.y - p0.y
        let dist = hypot(dx, dy)
        guard dist > 0.25 else { return }

        // Perpendicular unit vector (direction across the rake head)
        let nx = -dy / dist
        let ny = dx / dist

        let halfWidth = Float(tines - 1) * 0.5 * tineSpacing
        let outerPad = tineSpacing * 1.15
        let boundRadius = Int(ceil(halfWidth + outerPad))

        let minX = max(0, Int(floor(min(p0.x, p1.x))) - boundRadius)
        let maxX = min(width - 1, Int(ceil(max(p0.x, p1.x))) + boundRadius)
        let minY = max(0, Int(floor(min(p0.y, p1.y))) - boundRadius)
        let maxY = min(height - 1, Int(ceil(max(p0.y, p1.y))) + boundRadius)

        let segLenSq = dx * dx + dy * dy
        let softEdge = tineSpacing * 0.9

        for y in minY...maxY {
            let fy = Float(y)
            for x in minX...maxX {
                let fx = Float(x)
                let rx = fx - p0.x
                let ry = fy - p0.y
                let t = max(0, min(1, (rx * dx + ry * dy) / segLenSq))
                let projX = p0.x + dx * t
                let projY = p0.y + dy * t

                // Signed perpendicular distance from stroke centerline
                let perp = (fx - projX) * nx + (fy - projY) * ny
                let absPerp = abs(perp)
                let maxEdge = halfWidth + softEdge
                if absPerp > maxEdge { continue }

                // Smooth fade at the edges of the rake head
                let edgeWeight: Float
                if absPerp <= halfWidth {
                    edgeWeight = 1.0
                } else {
                    let u = (absPerp - halfWidth) / softEdge
                    edgeWeight = max(0, 1.0 - u * u * (3.0 - 2.0 * u))
                }

                // Parallel ridges & troughs centered on tines
                let uPerp = perp / tineSpacing
                let profile = -cos(uPerp * Float.pi * 2.0) * 0.92
                let targetHeight = profile * 0.85

                let idx = y * width + x
                let current = heights[idx]
                let blend = edgeWeight * strength * 0.62
                heights[idx] = max(-1.0, min(1.0, current + (targetHeight - current) * blend))
            }
        }

        expandDirty(minX: minX, minY: minY, maxX: maxX, maxY: maxY)
    }

    func smoothSegment(from startNorm: CGPoint, to endNorm: CGPoint, radius: Float = 18.0, strength: Float = 0.28) {
        let p0 = toGrid(startNorm)
        let p1 = toGrid(endNorm)
        let dx = p1.x - p0.x
        let dy = p1.y - p0.y
        let segLenSq = max(0.001, dx * dx + dy * dy)
        let rInt = Int(ceil(radius))

        let minX = max(0, Int(floor(min(p0.x, p1.x))) - rInt)
        let maxX = min(width - 1, Int(ceil(max(p0.x, p1.x))) + rInt)
        let minY = max(0, Int(floor(min(p0.y, p1.y))) - rInt)
        let maxY = min(height - 1, Int(ceil(max(p0.y, p1.y))) + rInt)

        for y in minY...maxY {
            let fy = Float(y)
            for x in minX...maxX {
                let fx = Float(x)
                let rx = fx - p0.x
                let ry = fy - p0.y
                let t = max(0, min(1, (rx * dx + ry * dy) / segLenSq))
                let projX = p0.x + dx * t
                let projY = p0.y + dy * t
                let d = hypot(fx - projX, fy - projY)
                if d > radius { continue }

                let falloff = 1.0 - (d / radius)
                let smoothW = falloff * falloff * strength
                let idx = y * width + x
                heights[idx] *= (1.0 - smoothW)
            }
        }

        expandDirty(minX: minX, minY: minY, maxX: maxX, maxY: maxY)
    }

    func stampStoneRing(at normalized: CGPoint, radiusNorm: CGFloat, ringCount: Int = 3) {
        let center = toGrid(normalized)
        let stoneRadius = Float(radiusNorm) * Float(width)
        let outerRadius = stoneRadius + Float(ringCount) * 8.2 + 5.0
        let rInt = Int(ceil(outerRadius))

        let minX = max(0, Int(floor(center.x)) - rInt)
        let maxX = min(width - 1, Int(ceil(center.x)) + rInt)
        let minY = max(0, Int(floor(center.y)) - rInt)
        let maxY = min(height - 1, Int(ceil(center.y)) + rInt)

        for y in minY...maxY {
            let dy = Float(y) - center.y
            for x in minX...maxX {
                let dx = Float(x) - center.x
                let d = hypot(dx, dy)
                if d < stoneRadius * 0.65 || d > outerRadius { continue }

                let distFromEdge = d - stoneRadius
                let span = outerRadius - stoneRadius
                let env = max(0, min(1, 1.0 - max(0, distFromEdge) / span))
                let smoothEnv = env * env * (3.0 - 2.0 * env)
                let wave = cos((distFromEdge / 8.0) * Float.pi * 2.0) * 0.78

                let idx = y * width + x
                heights[idx] = heights[idx] * (1.0 - smoothEnv * 0.78) + wave * smoothEnv * 0.78
            }
        }

        expandDirty(minX: minX, minY: minY, maxX: maxX, maxY: maxY)
    }

    func stampRippleWave(at normalized: CGPoint, radiusNorm: CGFloat, amplitude: Float = 0.55) {
        let center = toGrid(normalized)
        let r = Float(radiusNorm) * Float(width)
        let bandWidth: Float = 13.0
        let outer = r + bandWidth
        let rInt = Int(ceil(outer))

        let minX = max(0, Int(floor(center.x)) - rInt)
        let maxX = min(width - 1, Int(ceil(center.x)) + rInt)
        let minY = max(0, Int(floor(center.y)) - rInt)
        let maxY = min(height - 1, Int(ceil(center.y)) + rInt)

        for y in minY...maxY {
            let dy = Float(y) - center.y
            for x in minX...maxX {
                let dx = Float(x) - center.x
                let d = hypot(dx, dy)
                let delta = d - r
                if abs(delta) > bandWidth { continue }

                let u = delta / bandWidth
                let env = cos(u * Float.pi * 0.5)
                let ripple = sin(u * Float.pi * 2.0) * env * env * amplitude

                let idx = y * width + x
                heights[idx] = max(-1.0, min(1.0, heights[idx] * 0.88 + ripple * 0.55))
            }
        }

        expandDirty(minX: minX, minY: minY, maxX: maxX, maxY: maxY)
    }

    func hasPendingChanges() -> Bool {
        return isDirtyAll || dirtyMaxX > 0 || dirtyMaxY > 0
    }

    func updatedTexture() -> SKTexture {
        if hasPendingChanges() || texture == nil {
            rebuildDirtyPixels()
            let colorSpace = CGColorSpaceCreateDeviceRGB()
            let bytesPerRow = width * 4
            let data = Data(pixels)
            if let provider = CGDataProvider(data: data as CFData),
               let cgImage = CGImage(
                   width: width,
                   height: height,
                   bitsPerComponent: 8,
                   bitsPerPixel: 32,
                   bytesPerRow: bytesPerRow,
                   space: colorSpace,
                   bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.premultipliedLast.rawValue),
                   provider: provider,
                   decode: nil,
                   shouldInterpolate: true,
                   intent: .defaultIntent
               ) {
                let tex = SKTexture(cgImage: cgImage)
                tex.filteringMode = .linear
                texture = tex
            }
        }
        return texture ?? SKTexture()
    }

    private func rebuildDirtyPixels() {
        let minX = isDirtyAll ? 0 : dirtyMinX
        let minY = isDirtyAll ? 0 : dirtyMinY
        let maxX = isDirtyAll ? width - 1 : dirtyMaxX
        let maxY = isDirtyAll ? height - 1 : dirtyMaxY

        for y in minY...maxY {
            let ym = max(0, y - 1)
            let yp = min(height - 1, y + 1)
            let rowOffset = y * width
            let rowM = ym * width
            let rowP = yp * width

            for x in minX...maxX {
                let xm = max(0, x - 1)
                let xp = min(width - 1, x + 1)

                let hVal = heights[rowOffset + x]
                let hL = heights[rowOffset + xm]
                let hR = heights[rowOffset + xp]
                let hU = heights[rowM + x]
                let hD = heights[rowP + x]

                // Surface gradient (amplified for crisp embossed morning light)
                let gx = (hR - hL) * 2.55
                let gy = (hD - hU) * 2.55

                // Approximate surface normal
                var nx = -gx
                var ny = -gy
                var nz: Float = 1.0
                let invLen = 1.0 / sqrt(nx * nx + ny * ny + nz * nz)
                nx *= invLen
                ny *= invLen
                nz *= invLen

                let ndotl = max(0, min(1, nx * sunX + ny * sunY + nz * sunZ))
                let ambient = 0.56 + hVal * 0.10
                let lighting = ambient + ndotl * 0.44 - 0.21

                // Blend between soft shadow and warm ivory highlight
                var r: Float
                var g: Float
                var b: Float

                if lighting >= 0.52 {
                    let t = min(1, (lighting - 0.52) / 0.48)
                    r = baseR + (lightR - baseR) * t
                    g = baseG + (lightG - baseG) * t
                    b = baseB + (lightB - baseB) * t
                } else {
                    let t = min(1, (0.52 - lighting) / 0.52)
                    r = baseR + (shadowR - baseR) * t * 0.85
                    g = baseG + (shadowG - baseG) * t * 0.85
                    b = baseB + (shadowB - baseB) * t * 0.85
                }

                // Subtle mineral grain
                let gNoise = grain[rowOffset + x] * 6.5
                // Gentle vignette around the tray edges for paper warmth
                let edgeX = abs(Float(x) / Float(width - 1) - 0.5) * 2.0
                let edgeY = abs(Float(y) / Float(height - 1) - 0.5) * 2.0
                let vig = max(0, (edgeX * edgeX * 0.65 + edgeY * edgeY * 0.65) - 0.45) * 14.0

                let pIdx = (rowOffset + x) * 4
                pixels[pIdx] = UInt8(max(0, min(255, r + gNoise - vig)))
                pixels[pIdx + 1] = UInt8(max(0, min(255, g + gNoise - vig * 0.92)))
                pixels[pIdx + 2] = UInt8(max(0, min(255, b + gNoise - vig * 0.78)))
                pixels[pIdx + 3] = 255
            }
        }

        isDirtyAll = false
        dirtyMinX = 0
        dirtyMinY = 0
        dirtyMaxX = 0
        dirtyMaxY = 0
    }
}
