import AVFoundation
import Foundation

/// Warm procedural audio engine with 7 soothing soundscapes & generative tunes:
/// 1) Morning Breeze   — breathing low-pass pink noise + airy chimes
/// 2) Gentle Rain      — cozy rain hush + random water-drop plinks
/// 3) Singing Bowl     — resonant Tibetan harmonic fifth pad (C3 + G3 + D4)
/// 4) Forest Flute     — slow airy pentatonic bamboo flute melody
/// 5) Music Box        — delicate slow Lydian/pentatonic lullaby arpeggios
/// 6) Ocean Tide       — rolling low-frequency shore waves washing in and out
/// 7) Evening Lullaby  — warm night drone + gentle distant cricket shimmer
/// Plus: silky sand raking, river-stone taps, wooden kalimba moss notes, breeze gust whoosh, and sleep-timer fade.
final class AmbientSoundEngine {
    static let shared = AmbientSoundEngine()

    private let engine = AVAudioEngine()
    private var sourceNode: AVAudioSourceNode?
    private var isStarted = false
    private(set) var mode: SoundscapeMode = .morningBreeze

    // Master sleep-timer volume envelope (0...1)
    private var sleepVolume: Float = 1.0
    private var targetSleepVolume: Float = 1.0

    // Smooth gesture parameters
    private var rakeIntensity: Float = 0.0
    private var smoothIntensity: Float = 0.0
    private var currentRake: Float = 0.0
    private var currentSmooth: Float = 0.0

    // Ambient crossfade gains
    private var breezeGain: Float = 0.068
    private var rainGain: Float = 0.0
    private var bowlGain: Float = 0.0
    private var oceanGain: Float = 0.0
    private var lullabyGain: Float = 0.0

    // Singing bowl phases
    private var bowlPhase1: Float = 0.0
    private var bowlPhase2: Float = 0.0
    private var bowlPhase3: Float = 0.0
    private var bowlLFO: Float = 0.0

    // Ocean wave phase
    private var oceanLFO: Float = 0.0
    private var oceanLP: Float = 0.0

    // Evening lullaby cricket shimmer phase
    private var cricketPhase: Float = 0.0
    private var cricketLFO: Float = 0.0
    private var lullabySubPhase: Float = 0.0

    // Generative Forest Flute voice
    private var flutePhase: Float = 0.0
    private var fluteFreq: Float = 392.00
    private var fluteTargetFreq: Float = 392.00
    private var fluteEnv: Float = 0.0
    private var fluteCooldown: Int = 24000
    private var fluteVibrato: Float = 0.0
    private var fluteBreathLP: Float = 0.0

    // Generative Music Box voice
    private var boxPhase: Float = 0.0
    private var boxFreq: Float = 523.25
    private var boxEnv: Float = 0.0
    private var boxCooldown: Int = 18000
    private var boxNoteIndex: Int = 0

    // One-shot chime voice
    private var chimePhase: Float = 0.0
    private var chimeFreq: Float = 392.00
    private var chimeEnv: Float = 0.0
    private var chimeDecay: Float = 0.99974

    // One-shot wooden kalimba note
    private var kalimbaPhase: Float = 0.0
    private var kalimbaFreq: Float = 523.25
    private var kalimbaEnv: Float = 0.0

    // One-shot bamboo water-drop plink
    private var dropPhase: Float = 0.0
    private var dropFreq: Float = 440.0
    private var dropPitchTarget: Float = 660.0
    private var dropEnv: Float = 0.0

    // One-shot resonant river-stone tap
    private var stonePhase: Float = 0.0
    private var stoneFreq: Float = 165.0
    private var stoneEnv: Float = 0.0

    // One-shot gentle wind gust whoosh
    private var gustEnv: Float = 0.0

    // Rain drop timer
    private var rainDropCooldown: Int = 22000

    // Pink noise state
    private var rngState: UInt64 = 0x9E37_79B9_7F4A_7C15
    private var p0: Float = 0.0
    private var p1: Float = 0.0
    private var p2: Float = 0.0
    private var breezeFilter: Float = 0.0
    private var breezeLFO: Float = 0.0
    private var sandLP1: Float = 0.0
    private var sandLP2: Float = 0.0
    private var masterLP: Float = 0.0

    // Tuned scales
    private let chimeScale: [Float] = [261.63, 293.66, 329.63, 392.00, 440.00, 523.25, 587.33, 659.25]
    private let kalimbaScale: [Float] = [329.63, 392.00, 440.00, 523.25, 587.33, 659.25]
    private let fluteScale: [Float] = [261.63, 293.66, 329.63, 392.00, 440.00, 523.25, 587.33]
    // Dreamy Lydian-pentatonic music box pattern (C5, E5, F#5/G5, B4, D5, A5)
    private let musicBoxPattern: [Float] = [523.25, 659.25, 783.99, 659.25, 493.88, 587.33, 739.99, 587.33, 440.00, 523.25, 659.25, 392.00]

    private init() {
        configureSessionIfPossible()
    }

    private func configureSessionIfPossible() {
        #if os(iOS)
        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.ambient, options: [.mixWithOthers])
            try session.setActive(true)
        } catch {
            // Stay silent gracefully if audio session is unavailable
        }
        #endif
    }

    func setMode(_ newMode: SoundscapeMode) {
        mode = newMode
        if newMode != .silent {
            targetSleepVolume = 1.0
            sleepVolume = max(sleepVolume, 0.25)
            if !isStarted { start() }
        }
    }

    func setMuted(_ muted: Bool) {
        setMode(muted ? .silent : .morningBreeze)
    }

    func setSleepFade(active: Bool) {
        targetSleepVolume = active ? 0.0 : 1.0
    }

    var isMuted: Bool { mode == .silent }

    func start() {
        guard !isStarted else { return }
        let rawSR = Float(engine.outputNode.outputFormat(forBus: 0).sampleRate)
        let sr = rawSR > 8000 ? rawSR : 44100.0
        let format = AVAudioFormat(standardFormatWithSampleRate: Double(sr), channels: 1)

        let node = AVAudioSourceNode { [weak self] _, _, frameCount, audioBufferList -> OSStatus in
            guard let self = self else { return noErr }
            let ablPointer = UnsafeMutableAudioBufferListPointer(audioBufferList)
            let dt = 1.0 / sr

            let tBreeze: Float = (self.mode == .morningBreeze || self.mode == .forestFlute || self.mode == .musicBox) ? 0.042 : 0.0
            let tRain: Float = self.mode == .gentleRain ? 0.075 : 0.0
            let tBowl: Float = self.mode == .singingBowl ? 0.088 : 0.0
            let tOcean: Float = self.mode == .oceanTide ? 0.145 : 0.0
            let tLullaby: Float = self.mode == .eveningLullaby ? 0.068 : 0.0
            let isSilent = self.mode == .silent

            for frame in 0..<Int(frameCount) {
                self.currentRake += (self.rakeIntensity - self.currentRake) * 0.0045
                self.currentSmooth += (self.smoothIntensity - self.currentSmooth) * 0.0035
                self.sleepVolume += (self.targetSleepVolume - self.sleepVolume) * 0.000045

                self.breezeGain += (tBreeze - self.breezeGain) * 0.00028
                self.rainGain += (tRain - self.rainGain) * 0.00028
                self.bowlGain += (tBowl - self.bowlGain) * 0.00025
                self.oceanGain += (tOcean - self.oceanGain) * 0.00022
                self.lullabyGain += (tLullaby - self.lullabyGain) * 0.00025

                // Fast xorshift -> warm pink noise
                self.rngState ^= self.rngState << 13
                self.rngState ^= self.rngState >> 7
                self.rngState ^= self.rngState << 17
                let white = (Float(self.rngState & 0xFFFF) / 32768.0) - 1.0

                self.p0 = 0.997 * self.p0 + white * 0.029
                self.p1 = 0.985 * self.p1 + white * 0.032
                self.p2 = 0.950 * self.p2 + white * 0.048
                let pink = (self.p0 + self.p1 + self.p2 + white * 0.12) * 0.55

                // 1) Morning Breeze bed
                self.breezeLFO += dt * 0.11
                let breezeBreath = 0.62 + 0.38 * sin(self.breezeLFO * Float.pi * 2.0)
                self.breezeFilter += (pink - self.breezeFilter) * 0.045
                let breezeOut = self.breezeFilter * self.breezeGain * breezeBreath * 2.2

                // 2) Gentle Rain + random water drops
                let rainOut = pink * self.rainGain * 1.45
                if self.mode == .gentleRain {
                    self.rainDropCooldown -= 1
                    if self.rainDropCooldown <= 0 {
                        let span = Int(sr * (0.45 + Float(self.rngState & 0xFF) / 255.0 * 1.4))
                        self.rainDropCooldown = max(8000, span)
                        let baseF = 340.0 + Float((self.rngState >> 8) & 0x7F) * 2.2
                        self.dropPhase = 0.0
                        self.dropFreq = baseF
                        self.dropPitchTarget = baseF * 1.38
                        self.dropEnv = 0.32
                    }
                }

                // 3) Tibetan Singing Bowl harmonic pad
                self.bowlLFO += dt * 0.18
                let shimmer = 0.80 + 0.20 * sin(self.bowlLFO * Float.pi * 2.0)
                self.bowlPhase1 += 130.81 * dt
                self.bowlPhase2 += 196.00 * dt
                self.bowlPhase3 += 293.66 * dt
                let bowlOut = (
                    sin(self.bowlPhase1 * Float.pi * 2.0) * 0.52 +
                    sin(self.bowlPhase2 * Float.pi * 2.0) * 0.30 * shimmer +
                    sin(self.bowlPhase3 * Float.pi * 2.0) * 0.14 * (1.15 - shimmer)
                ) * self.bowlGain

                // 4) Ocean Tide (slow ~9-second rolling shore swell)
                self.oceanLFO += dt * 0.105
                let tideWave = powf(0.5 + 0.5 * sin(self.oceanLFO * Float.pi * 2.0), 1.7)
                let surfCutoff: Float = 0.02 + tideWave * 0.085
                self.oceanLP += (pink - self.oceanLP) * surfCutoff
                let oceanOut = self.oceanLP * (0.28 + tideWave * 0.95) * self.oceanGain * 2.0

                // 5) Evening Lullaby (warm low hum + soft distant cricket pulse)
                self.lullabySubPhase += 110.0 * dt
                self.cricketPhase += 3120.0 * dt
                self.cricketLFO += dt * 1.35
                let chirp = max(0, sin(self.cricketLFO * Float.pi * 2.0))
                let chirpPulse = powf(chirp, 8.0) * 0.025
                let lullabyOut = (
                    sin(self.lullabySubPhase * Float.pi * 2.0) * 0.38 +
                    sin(self.cricketPhase * Float.pi * 2.0) * chirpPulse
                ) * self.lullabyGain

                // 6) Generative Forest Flute
                var fluteOut: Float = 0.0
                if self.mode == .forestFlute {
                    self.fluteCooldown -= 1
                    if self.fluteCooldown <= 0 {
                        let idx = Int((self.rngState >> 16) % UInt64(self.fluteScale.count))
                        self.fluteTargetFreq = self.fluteScale[idx]
                        self.fluteEnv = 0.85
                        self.fluteCooldown = Int(sr * (2.6 + Float(self.rngState & 0x7F) / 127.0 * 2.2))
                    }
                    self.fluteFreq += (self.fluteTargetFreq - self.fluteFreq) * 0.0005
                    self.fluteVibrato += dt * 4.4
                    let vib = 1.0 + sin(self.fluteVibrato * Float.pi * 2.0) * 0.004
                    self.flutePhase += self.fluteFreq * vib * dt
                    self.fluteBreathLP += (white - self.fluteBreathLP) * 0.08
                    let tone = sin(self.flutePhase * Float.pi * 2.0) * 0.78 + sin(self.flutePhase * Float.pi * 4.0) * 0.14
                    let breath = self.fluteBreathLP * 0.14
                    fluteOut = (tone + breath) * self.fluteEnv * 0.16
                    self.fluteEnv *= 0.999935
                } else if self.fluteEnv > 0.001 {
                    self.fluteEnv *= 0.9996
                }

                // 7) Generative Music Box lullaby arpeggio
                var boxOut: Float = 0.0
                if self.mode == .musicBox {
                    self.boxCooldown -= 1
                    if self.boxCooldown <= 0 {
                        self.boxFreq = self.musicBoxPattern[self.boxNoteIndex % self.musicBoxPattern.count]
                        self.boxNoteIndex += 1
                        self.boxPhase = 0.0
                        self.boxEnv = 0.88
                        let pauseFactor: Float = (self.boxNoteIndex % 4 == 0) ? 1.55 : 0.92
                        self.boxCooldown = Int(sr * pauseFactor)
                    }
                    self.boxPhase += self.boxFreq * dt
                    let bell = sin(self.boxPhase * Float.pi * 2.0) + sin(self.boxPhase * Float.pi * 6.0) * 0.16 * self.boxEnv
                    boxOut = bell * self.boxEnv * 0.12
                    self.boxEnv *= 0.99962
                } else if self.boxEnv > 0.001 {
                    self.boxEnv *= 0.9995
                }

                // Tactile foley: sand raking & wind gust
                self.sandLP1 += (pink - self.sandLP1) * 0.22
                self.sandLP2 += (self.sandLP1 - self.sandLP2) * 0.035
                let rakeWave = (self.sandLP1 - self.sandLP2) * 2.4 * self.currentRake * 0.28
                let smoothWave = self.sandLP2 * 1.9 * self.currentSmooth * 0.24

                var gustOut: Float = 0.0
                if self.gustEnv > 0.0005 {
                    gustOut = self.breezeFilter * self.gustEnv * 0.55
                    self.gustEnv *= 0.99975
                }

                // One-shot chimes / kalimba / water drop / stone
                var chimeOut: Float = 0.0
                if self.chimeEnv > 0.0004 {
                    self.chimePhase += self.chimeFreq * dt
                    chimeOut = (sin(self.chimePhase * Float.pi * 2.0) + sin(self.chimePhase * Float.pi * 4.0) * 0.18) * self.chimeEnv * 0.16
                    self.chimeEnv *= self.chimeDecay
                }

                var kalimbaOut: Float = 0.0
                if self.kalimbaEnv > 0.0004 {
                    self.kalimbaPhase += self.kalimbaFreq * dt
                    kalimbaOut = (sin(self.kalimbaPhase * Float.pi * 2.0) + sin(self.kalimbaPhase * Float.pi * 6.0) * 0.08 * self.kalimbaEnv) * self.kalimbaEnv * 0.20
                    self.kalimbaEnv *= 0.99945
                }

                var dropOut: Float = 0.0
                if self.dropEnv > 0.0004 {
                    self.dropFreq += (self.dropPitchTarget - self.dropFreq) * 0.0018
                    self.dropPhase += self.dropFreq * dt
                    dropOut = sin(self.dropPhase * Float.pi * 2.0) * self.dropEnv * 0.20
                    self.dropEnv *= 0.99952
                }

                var stoneOut: Float = 0.0
                if self.stoneEnv > 0.0004 {
                    self.stonePhase += self.stoneFreq * dt
                    stoneOut = (sin(self.stonePhase * Float.pi * 2.0) + sin(self.stonePhase * Float.pi * 5.2) * 0.12 * self.stoneEnv) * self.stoneEnv * 0.28
                    self.stoneEnv *= 0.9972
                }

                let rawSum = isSilent ? 0.0 : (
                    breezeOut + rainOut + bowlOut + oceanOut + lullabyOut +
                    fluteOut + boxOut + rakeWave + smoothWave + gustOut +
                    chimeOut + kalimbaOut + dropOut + stoneOut
                ) * self.sleepVolume

                self.masterLP += (rawSum - self.masterLP) * 0.36
                let out = tanhf(self.masterLP * 1.15) * 0.85

                for buffer in ablPointer {
                    if let buf = buffer.mData?.assumingMemoryBound(to: Float.self) {
                        buf[frame] = out
                    }
                }
            }
            return noErr
        }

        sourceNode = node
        engine.attach(node)
        engine.connect(node, to: engine.mainMixerNode, format: format)

        do {
            try engine.start()
            isStarted = true
        } catch {
            isStarted = false
        }
    }

    func updateRakeVelocity(_ speed: CGFloat) {
        rakeIntensity = Float(min(1.0, max(0.0, speed / 880.0)))
    }

    func updateSmoothVelocity(_ speed: CGFloat) {
        smoothIntensity = Float(min(1.0, max(0.0, speed / 850.0)))
    }

    func stopRake() {
        rakeIntensity = 0.0
        smoothIntensity = 0.0
    }

    func playWindGust() {
        gustEnv = 0.85
        playChime(pitchIndex: Int.random(in: 3..<chimeScale.count))
    }

    func playStoneTap() {
        stonePhase = 0.0
        stoneFreq = Float.random(in: 140...190)
        stoneEnv = 0.95
    }

    func playMossKalimba(seed: Int = 0) {
        let idx = abs(seed) % kalimbaScale.count
        kalimbaPhase = 0.0
        kalimbaFreq = kalimbaScale[idx]
        kalimbaEnv = 0.82
    }

    func playChime(pitchIndex: Int? = nil) {
        let idx = pitchIndex.map { abs($0) % chimeScale.count } ?? Int.random(in: 0..<chimeScale.count)
        chimePhase = 0.0
        chimeFreq = chimeScale[idx]
        chimeEnv = 0.80
        chimeDecay = 0.99974
    }

    func playRippleChime() {
        let base = Float.random(in: 360...520)
        dropPhase = 0.0
        dropFreq = base
        dropPitchTarget = base * 1.42
        dropEnv = 0.72
        playChime(pitchIndex: Int.random(in: 2..<chimeScale.count))
    }

    func playButterflySparkle() {
        let base = Float.random(in: 587...784)
        chimePhase = 0.0
        chimeFreq = base
        chimeEnv = 0.65
        chimeDecay = 0.99962
    }

    func playBreathCue(inhale: Bool) {
        chimePhase = 0.0
        chimeFreq = inhale ? 329.63 : 261.63
        chimeEnv = 0.55
        chimeDecay = 0.99982
    }
}
