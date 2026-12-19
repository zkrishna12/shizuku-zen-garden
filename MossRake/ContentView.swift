import SpriteKit
import SwiftUI
import UIKit

struct ContentView: View {
    @State private var scene: ZenGardenScene = {
        let s = ZenGardenScene()
        s.size = CGSize(width: 393, height: 852)
        s.scaleMode = .resizeFill
        return s
    }()

    @State private var activeTool: GardenTool = .rake
    @State private var rakeStyle: RakeStyle = .fine
    @State private var placementSize: PlacementSize = .medium
    @State private var soundscapeMode: SoundscapeMode = .morningBreeze
    @State private var activeTheme: GardenTheme = .morning
    @State private var hapticsEnabled: Bool = true
    @State private var showWelcomeWhisper: Bool = true
    @State private var canUndo: Bool = false
    @State private var isZenFullscreen: Bool = false

    // Guided 4-7-8 Breathing State
    @State private var isBreathingActive: Bool = false
    @State private var breathLabel: String = "inhale"
    @State private var breathScale: CGFloat = 0.72
    @State private var breathTimer: Timer?
    @State private var breathStep: Int = 0

    // Sleep Timer State
    @State private var sleepTimerOption: SleepTimerOption = .off
    @State private var sleepTimerWorkItem: DispatchWorkItem?

    // Share Snapshot Sheet
    @State private var sharedImage: UIImage?
    @State private var showShareSheet: Bool = false

    // Mindful Quote State
    @State private var showQuoteCard: Bool = true
    @State private var currentQuoteIndex: Int = Int.random(in: 0..<MindfulQuote.library.count)

    // Account & Subscription State
    @StateObject private var authManager = AuthManager.shared
    @StateObject private var subscriptionManager = SubscriptionManager.shared
    @State private var showAccountSheet: Bool = false
    @State private var showPaywallSheet: Bool = false

    var body: some View {
        ZStack {
            activeTheme.backgroundColor
                .ignoresSafeArea()

            // Full-bleed tactile SpriteKit garden
            SpriteView(
                scene: scene,
                preferredFramesPerSecond: 60,
                options: [.allowsTransparency]
            )
            .ignoresSafeArea()
            .onAppear {
                scene.activeTool = activeTool
                scene.rakeStyle = rakeStyle
                scene.placementSize = placementSize
                scene.applyTheme(activeTheme)
                scene.onFirstInteraction = {
                    withAnimation(.easeOut(duration: 0.45)) {
                        showWelcomeWhisper = false
                    }
                }
                scene.onUndoAvailabilityChanged = { available in
                    canUndo = available
                }
            }

            // Subtle inner botanical frame
            RoundedRectangle(cornerRadius: 34, style: .continuous)
                .strokeBorder(
                    LinearGradient(
                        colors: [
                            Color.white.opacity(activeTheme.isDark ? 0.18 : 0.55),
                            Color(red: 0.72, green: 0.67, blue: 0.59).opacity(0.28)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: 2
                )
                .padding(6)
                .ignoresSafeArea()
                .allowsHitTesting(false)

            // Guided 4-7-8 Breathing Overlay
            if isBreathingActive {
                VStack(spacing: 14) {
                    ZStack {
                        Circle()
                            .fill(activeTheme.isDark ? Color(red: 0.85, green: 0.80, blue: 0.64).opacity(0.14) : BotanicalPalette.dewyBlue.opacity(0.16))
                            .frame(width: 146, height: 146)
                            .scaleEffect(breathScale)
                        Circle()
                            .strokeBorder(activeTheme.isDark ? Color.white.opacity(0.45) : BotanicalPalette.dewyBlue.opacity(0.75), lineWidth: 1.5)
                            .frame(width: 146, height: 146)
                            .scaleEffect(breathScale)
                        Text(breathLabel)
                            .font(.system(size: 16, weight: .medium, design: .serif))
                            .foregroundStyle(activeTheme.inkColor.opacity(0.92))
                    }
                }
                .allowsHitTesting(false)
                .transition(.opacity)
            }

            // Floating HUD Overlay (hidden in Fullscreen Zen Mode)
            if !isZenFullscreen {
                VStack {
                    topBar
                        .padding(.horizontal, 16)
                        .padding(.top, 8)

                    if showQuoteCard && !isBreathingActive {
                        MindfulQuoteCardView(
                            quote: MindfulQuote.library[currentQuoteIndex % MindfulQuote.library.count],
                            theme: activeTheme,
                            onNext: {
                                withAnimation(.easeInOut(duration: 0.28)) {
                                    currentQuoteIndex = (currentQuoteIndex + 1) % MindfulQuote.library.count
                                }
                                AmbientSoundEngine.shared.playChime(pitchIndex: currentQuoteIndex)
                                HapticsManager.shared.playToolSelect()
                            },
                            onClose: {
                                withAnimation(.easeOut(duration: 0.25)) {
                                    showQuoteCard = false
                                }
                                HapticsManager.shared.playToolSelect()
                            }
                        )
                        .padding(.horizontal, 18)
                        .padding(.top, 10)
                        .transition(.move(edge: .top).combined(with: .opacity))
                    }

                    Spacer()

                    if showWelcomeWhisper {
                        Text("drag gently to rake the morning sand")
                            .font(.system(size: 13, weight: .medium, design: .rounded))
                            .foregroundStyle(activeTheme.inkColor.opacity(0.84))
                            .padding(.horizontal, 18)
                            .padding(.vertical, 9)
                            .background(.ultraThinMaterial, in: Capsule())
                            .overlay(
                                Capsule()
                                    .strokeBorder(Color.white.opacity(activeTheme.isDark ? 0.22 : 0.6), lineWidth: 0.8)
                            )
                            .padding(.bottom, 14)
                            .transition(.opacity.combined(with: .scale(scale: 0.96)))
                            .allowsHitTesting(false)
                    }

                    ToolDockView(
                        activeTool: $activeTool,
                        rakeStyle: $rakeStyle,
                        placementSize: $placementSize,
                        theme: activeTheme,
                        onSelectTool: { tool in
                            scene.activeTool = tool
                            HapticsManager.shared.playToolSelect()
                        },
                        onSelectRakeStyle: { style in
                            scene.rakeStyle = style
                            HapticsManager.shared.playToolSelect()
                        },
                        onSelectSize: { size in
                            scene.placementSize = size
                            HapticsManager.shared.playToolSelect()
                        }
                    )
                    .padding(.bottom, 14)
                }
                .transition(.opacity)
            } else {
                // Tiny unobtrusive exit-zen pill in top-right corner
                VStack {
                    HStack {
                        Spacer()
                        Button {
                            withAnimation(.easeInOut(duration: 0.35)) {
                                isZenFullscreen = false
                            }
                        } label: {
                            Image(systemName: "eye")
                                .font(.system(size: 14, weight: .medium))
                                .foregroundStyle(activeTheme.inkColor.opacity(0.65))
                                .frame(width: 34, height: 34)
                                .background(.ultraThinMaterial, in: Circle())
                        }
                        .padding(.trailing, 18)
                        .padding(.top, 10)
                    }
                    Spacer()
                }
                .transition(.opacity)
            }
        }
        .preferredColorScheme(activeTheme.isDark ? .dark : .light)
        .sheet(isPresented: $showShareSheet) {
            if let img = sharedImage {
                ShareSheet(items: [img])
            }
        }
        .sheet(isPresented: $showAccountSheet) {
            AccountSheetView(
                auth: authManager,
                subscription: subscriptionManager,
                theme: activeTheme,
                onOpenPaywall: {
                    showAccountSheet = false
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                        showPaywallSheet = true
                    }
                }
            )
        }
        .sheet(isPresented: $showPaywallSheet) {
            PaywallSheetView(
                subscription: subscriptionManager,
                theme: activeTheme
            )
        }
        .onDisappear {
            stopBreathingGuide()
            sleepTimerWorkItem?.cancel()
        }
    }

    private var topBar: some View {
        HStack(spacing: 8) {
            // Minimal wordmark pill
            HStack(spacing: 7) {
                Circle()
                    .fill(activeTheme.isDark ? Color(red: 0.92, green: 0.85, blue: 0.62) : BotanicalPalette.mossGreen)
                    .frame(width: 8, height: 8)
                Text("MossRake")
                    .font(.system(size: 15, weight: .semibold, design: .serif))
                    .foregroundStyle(activeTheme.inkColor)
            }
            .padding(.horizontal, 13)
            .padding(.vertical, 8)
            .background(.ultraThinMaterial, in: Capsule())
            .overlay(
                Capsule()
                    .strokeBorder(Color.white.opacity(activeTheme.isDark ? 0.22 : 0.6), lineWidth: 0.8)
            )
            .shadow(color: Color.black.opacity(0.05), radius: 8, x: 0, y: 3)

            if canUndo {
                Button {
                    scene.undoLastAction()
                } label: {
                    Image(systemName: "arrow.uturn.backward")
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(activeTheme.inkColor)
                        .frame(width: 34, height: 34)
                        .background(.ultraThinMaterial, in: Circle())
                        .overlay(
                            Circle()
                                .strokeBorder(Color.white.opacity(activeTheme.isDark ? 0.22 : 0.6), lineWidth: 0.8)
                        )
                }
                .accessibilityLabel("Undo")
                .transition(.scale.combined(with: .opacity))
            }

            Spacer()

            HStack(spacing: 7) {
                // Soundscape & Tunes Menu (8 options)
                Menu {
                    Section("Soothing Tunes & Soundscapes") {
                        ForEach(SoundscapeMode.allCases) { mode in
                            Button {
                                soundscapeMode = mode
                                AmbientSoundEngine.shared.setMode(mode)
                                HapticsManager.shared.playToolSelect()
                            } label: {
                                Label(
                                    soundscapeMode == mode ? "✓ \(mode.label)" : mode.label,
                                    systemImage: mode.systemImage
                                )
                            }
                        }
                    }
                    Section("Sleep Timer") {
                        ForEach(SleepTimerOption.allCases) { opt in
                            Button {
                                setSleepTimer(opt)
                            } label: {
                                Label(
                                    sleepTimerOption == opt ? "✓ \(opt.label)" : opt.label,
                                    systemImage: opt == .off ? "timer" : "moon.zzz"
                                )
                            }
                        }
                    }
                } label: {
                    Image(systemName: soundscapeMode.systemImage)
                        .font(.system(size: 14, weight: .medium))
                        .foregroundStyle(soundscapeMode == .silent ? activeTheme.subtleInkColor.opacity(0.6) : (activeTheme.isDark ? Color(red: 0.90, green: 0.86, blue: 0.68) : BotanicalPalette.dewyBlue))
                        .frame(width: 35, height: 35)
                        .background(.ultraThinMaterial, in: Circle())
                        .overlay(
                            Circle()
                                .strokeBorder(Color.white.opacity(activeTheme.isDark ? 0.22 : 0.6), lineWidth: 0.8)
                        )
                }
                .accessibilityLabel("Tunes and Sleep Timer")

                // Mindful Quote toggle
                Button {
                    withAnimation(.spring(response: 0.32, dampingFraction: 0.80)) {
                        showQuoteCard.toggle()
                    }
                    HapticsManager.shared.playToolSelect()
                } label: {
                    Image(systemName: "quote.opening")
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(showQuoteCard ? BotanicalPalette.mossGreen : activeTheme.inkColor)
                        .frame(width: 35, height: 35)
                        .background(.ultraThinMaterial, in: Circle())
                        .overlay(
                            Circle()
                                .strokeBorder(Color.white.opacity(activeTheme.isDark ? 0.22 : 0.6), lineWidth: 0.8)
                        )
                }
                .accessibilityLabel("Toggle Mindful Quote")

                // Guided Breathing toggle
                Button {
                    toggleBreathingGuide()
                } label: {
                    Image(systemName: isBreathingActive ? "lungs.fill" : "lungs")
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(isBreathingActive ? BotanicalPalette.mossGreen : activeTheme.inkColor)
                        .frame(width: 35, height: 35)
                        .background(.ultraThinMaterial, in: Circle())
                        .overlay(
                            Circle()
                                .strokeBorder(Color.white.opacity(activeTheme.isDark ? 0.22 : 0.6), lineWidth: 0.8)
                        )
                }
                .accessibilityLabel("Guided Breathing")

                // More Features Menu (Account, Offer, Themes, Wind Gust, Haptics, Share, Zen Mode, Reset)
                Menu {
                    Section("Account & MossRake+") {
                        Button {
                            showAccountSheet = true
                        } label: {
                            Label(authManager.isSignedIn ? authManager.displayName : "Sign In / Account", systemImage: "person.crop.circle")
                        }
                        Button {
                            showPaywallSheet = true
                        } label: {
                            Label(
                                subscriptionManager.isSubscribed ? "MossRake+ Active" : "New Year Offer · $10/yr (80% off)",
                                systemImage: "sparkles"
                            )
                        }
                    }

                    Section("Lighting Theme") {
                        ForEach(GardenTheme.allCases) { theme in
                            Button {
                                withAnimation(.easeInOut(duration: 0.45)) {
                                    activeTheme = theme
                                    scene.applyTheme(theme)
                                }
                            } label: {
                                Label(
                                    activeTheme == theme ? "✓ \(theme.label)" : theme.label,
                                    systemImage: theme.systemImage
                                )
                            }
                        }
                    }

                    Section("Garden Moments") {
                        Button {
                            scene.triggerWindGust()
                        } label: {
                            Label("Gentle Wind Gust", systemImage: "wind")
                        }
                        Button {
                            if let img = scene.captureSnapshot() {
                                sharedImage = img
                                showShareSheet = true
                            }
                        } label: {
                            Label("Save Garden Photo", systemImage: "camera")
                        }
                        Button {
                            withAnimation(.easeInOut(duration: 0.35)) {
                                isZenFullscreen = true
                            }
                        } label: {
                            Label("Hide Controls (Zen Mode)", systemImage: "eye.slash")
                        }
                        Button {
                            hapticsEnabled.toggle()
                            HapticsManager.shared.isEnabled = hapticsEnabled
                            if hapticsEnabled { HapticsManager.shared.playToolSelect() }
                        } label: {
                            Label(hapticsEnabled ? "Haptics: On" : "Haptics: Off", systemImage: "waveform.path")
                        }
                    }

                    Section("Reset") {
                        Button {
                            scene.smoothEntireGarden()
                        } label: {
                            Label("Smooth Sand", systemImage: "scribble.variable")
                        }
                        Button {
                            scene.resetToMorningGarden()
                        } label: {
                            Label("Restore Morning Garden", systemImage: "sparkles")
                        }
                        Button(role: .destructive) {
                            scene.clearItemsOnly()
                        } label: {
                            Label("Clear Stones & Moss", systemImage: "leaf")
                        }
                    }
                } label: {
                    Image(systemName: "ellipsis")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(activeTheme.inkColor)
                        .frame(width: 35, height: 35)
                        .background(.ultraThinMaterial, in: Circle())
                        .overlay(
                            Circle()
                                .strokeBorder(Color.white.opacity(activeTheme.isDark ? 0.22 : 0.6), lineWidth: 0.8)
                        )
                }
                .accessibilityLabel("Garden Features")
            }
            .shadow(color: Color.black.opacity(0.05), radius: 8, x: 0, y: 3)
        }
    }

    // MARK: - Guided 4-7-8 Breathing

    private func toggleBreathingGuide() {
        HapticsManager.shared.playToolSelect()
        if isBreathingActive {
            stopBreathingGuide()
        } else {
            withAnimation(.easeInOut(duration: 0.35)) {
                isBreathingActive = true
            }
            breathStep = 0
            runBreathPhase()
        }
    }

    private func runBreathPhase() {
        guard isBreathingActive else { return }
        switch breathStep % 3 {
        case 0: // Inhale (4s)
            breathLabel = "inhale"
            AmbientSoundEngine.shared.playBreathCue(inhale: true)
            scene.emitGentleBreathRipple()
            withAnimation(.easeInOut(duration: 4.0)) { breathScale = 1.18 }
            scheduleNextBreath(after: 4.0)
        case 1: // Hold (7s)
            breathLabel = "hold"
            scheduleNextBreath(after: 7.0)
        default: // Exhale (8s)
            breathLabel = "exhale"
            AmbientSoundEngine.shared.playBreathCue(inhale: false)
            withAnimation(.easeInOut(duration: 8.0)) { breathScale = 0.68 }
            scheduleNextBreath(after: 8.0)
        }
        breathStep += 1
    }

    private func scheduleNextBreath(after seconds: TimeInterval) {
        breathTimer?.invalidate()
        breathTimer = Timer.scheduledTimer(withTimeInterval: seconds, repeats: false) { _ in
            runBreathPhase()
        }
    }

    private func stopBreathingGuide() {
        breathTimer?.invalidate()
        breathTimer = nil
        withAnimation(.easeOut(duration: 0.3)) {
            isBreathingActive = false
            breathScale = 0.72
        }
    }

    // MARK: - Sleep Timer

    private func setSleepTimer(_ option: SleepTimerOption) {
        sleepTimerOption = option
        sleepTimerWorkItem?.cancel()
        AmbientSoundEngine.shared.setSleepFade(active: false)
        HapticsManager.shared.playToolSelect()

        guard option != .off else { return }
        let work = DispatchWorkItem {
            AmbientSoundEngine.shared.setSleepFade(active: true)
            sleepTimerOption = .off
        }
        sleepTimerWorkItem = work
        DispatchQueue.main.asyncAfter(deadline: .now() + Double(option.rawValue * 60), execute: work)
    }
}

struct ShareSheet: UIViewControllerRepresentable {
    var items: [Any]
    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: items, applicationActivities: nil)
    }
    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}

#Preview {
    ContentView()
}
