import SwiftUI

enum GardenTool: String, CaseIterable, Identifiable {
    case rake
    case smooth
    case stone
    case moss
    case ripple

    var id: String { rawValue }

    var label: String {
        switch self {
        case .rake: return "Rake"
        case .smooth: return "Smooth"
        case .stone: return "Stone"
        case .moss: return "Moss"
        case .ripple: return "Ripple"
        }
    }

    var systemImage: String {
        switch self {
        case .rake: return "line.3.horizontal"
        case .smooth: return "wind"
        case .stone: return "oval.fill"
        case .moss: return "leaf.fill"
        case .ripple: return "drop.fill"
        }
    }

    var tintColor: Color {
        switch self {
        case .rake: return Color(red: 0.48, green: 0.43, blue: 0.36)
        case .smooth: return Color(red: 0.56, green: 0.52, blue: 0.45)
        case .stone: return Color(red: 0.42, green: 0.49, blue: 0.52)
        case .moss: return Color(red: 0.43, green: 0.56, blue: 0.39)
        case .ripple: return Color(red: 0.44, green: 0.65, blue: 0.74)
        }
    }
}

enum RakeStyle: Int, CaseIterable, Identifiable {
    case fine = 5
    case wide = 3
    case rippleComb = 7

    var id: Int { rawValue }

    var label: String {
        switch self {
        case .fine: return "5-Tine"
        case .wide: return "3-Tine"
        case .rippleComb: return "7-Tine"
        }
    }
}

enum StoneVariant: Int, Codable, CaseIterable {
    case riverSlate
    case warmLimestone
    case mossyGranite
    case creamQuartz
}

struct StoneRecord: Codable, Identifiable {
    let id: UUID
    /// Normalized coordinates [0, 1] inside the garden canvas
    var nx: Double
    var ny: Double
    var radiusRatio: Double
    var rotation: Double
    var variant: StoneVariant
    var aspectRatio: Double
}

struct MossRecord: Codable, Identifiable {
    let id: UUID
    /// Normalized coordinates [0, 1] inside the garden canvas
    var nx: Double
    var ny: Double
    var scale: Double
    var rotation: Double
    var hasBlossom: Bool
    var colorSeed: Int
}

struct GardenSnapshot: Codable {
    var stones: [StoneRecord]
    var mosses: [MossRecord]
}

enum BotanicalPalette {
    static let creamBackground = Color(red: 0.957, green: 0.937, blue: 0.902) // #F4EFE6
    static let ink = Color(red: 0.25, green: 0.28, blue: 0.24)
    static let subtleInk = Color(red: 0.44, green: 0.47, blue: 0.41)
    static let mossGreen = Color(red: 0.43, green: 0.56, blue: 0.39)
    static let dewyBlue = Color(red: 0.52, green: 0.70, blue: 0.77)
}

enum SoundscapeMode: String, CaseIterable, Identifiable {
    case morningBreeze
    case gentleRain
    case singingBowl
    case forestFlute
    case musicBox
    case oceanTide
    case eveningLullaby
    case silent

    var id: String { rawValue }

    var label: String {
        switch self {
        case .morningBreeze: return "Morning Breeze"
        case .gentleRain: return "Gentle Rain"
        case .singingBowl: return "Singing Bowl"
        case .forestFlute: return "Forest Flute"
        case .musicBox: return "Music Box"
        case .oceanTide: return "Ocean Tide"
        case .eveningLullaby: return "Evening Lullaby"
        case .silent: return "Silent"
        }
    }

    var systemImage: String {
        switch self {
        case .morningBreeze: return "wind"
        case .gentleRain: return "cloud.drizzle.fill"
        case .singingBowl: return "sparkles"
        case .forestFlute: return "music.note"
        case .musicBox: return "bell.fill"
        case .oceanTide: return "water.waves"
        case .eveningLullaby: return "moon.stars.fill"
        case .silent: return "speaker.slash.fill"
        }
    }
}

enum GardenTheme: String, CaseIterable, Identifiable {
    case morning
    case goldenHour
    case softMist
    case twilight

    var id: String { rawValue }

    var label: String {
        switch self {
        case .morning: return "Morning"
        case .goldenHour: return "Golden Hour"
        case .softMist: return "Soft Mist"
        case .twilight: return "Twilight"
        }
    }

    var systemImage: String {
        switch self {
        case .morning: return "sun.max.fill"
        case .goldenHour: return "sunset.fill"
        case .softMist: return "cloud.fog.fill"
        case .twilight: return "moon.fill"
        }
    }

    var isDark: Bool { self == .twilight }

    var sandPalette: (base: (Float, Float, Float), light: (Float, Float, Float), shadow: (Float, Float, Float)) {
        switch self {
        case .morning:
            return ((243, 237, 226), (255, 253, 247), (186, 183, 169))
        case .goldenHour:
            return ((241, 226, 204), (255, 246, 226), (185, 160, 134))
        case .softMist:
            return ((228, 233, 231), (246, 250, 248), (171, 182, 179))
        case .twilight:
            return ((62, 68, 86), (96, 106, 130), (34, 38, 52))
        }
    }

    var backgroundColor: Color {
        switch self {
        case .morning: return Color(red: 0.957, green: 0.937, blue: 0.902)
        case .goldenHour: return Color(red: 0.945, green: 0.886, blue: 0.800)
        case .softMist: return Color(red: 0.894, green: 0.914, blue: 0.906)
        case .twilight: return Color(red: 0.243, green: 0.267, blue: 0.337)
        }
    }

    var inkColor: Color {
        isDark ? Color(red: 0.94, green: 0.92, blue: 0.86) : BotanicalPalette.ink
    }

    var subtleInkColor: Color {
        isDark ? Color(red: 0.72, green: 0.74, blue: 0.80) : BotanicalPalette.subtleInk
    }

    var pillTint: Color {
        isDark ? Color.white.opacity(0.18) : Color.white.opacity(0.85)
    }
}

enum PlacementSize: String, CaseIterable, Identifiable {
    case small
    case medium
    case large

    var id: String { rawValue }

    var label: String {
        switch self {
        case .small: return "Small"
        case .medium: return "Medium"
        case .large: return "Large"
        }
    }

    var stoneRadiusRange: ClosedRange<Double> {
        switch self {
        case .small: return 0.036...0.050
        case .medium: return 0.052...0.072
        case .large: return 0.074...0.098
        }
    }

    var mossScaleRange: ClosedRange<Double> {
        switch self {
        case .small: return 0.56...0.78
        case .medium: return 0.82...1.08
        case .large: return 1.12...1.42
        }
    }
}

enum SleepTimerOption: Int, CaseIterable, Identifiable {
    case off = 0
    case fiveMin = 5
    case fifteenMin = 15
    case thirtyMin = 30

    var id: Int { rawValue }

    var label: String {
        switch self {
        case .off: return "Off"
        case .fiveMin: return "5 min"
        case .fifteenMin: return "15 min"
        case .thirtyMin: return "30 min"
        }
    }
}

struct MindfulQuote: Identifiable, Equatable {
    let id: Int
    let text: String
    let author: String
    let meditation: String

    static let library: [MindfulQuote] = [
        MindfulQuote(
            id: 0,
            text: "Feelings come and go like clouds in a windy sky. Conscious breathing is my anchor.",
            author: "Thich Nhat Hanh",
            meditation: "Take one slow breath in through the nose, and let the shoulders soften."
        ),
        MindfulQuote(
            id: 1,
            text: "Nature does not hurry, yet everything is accomplished.",
            author: "Lao Tzu",
            meditation: "Trace a single unhurried line across the sand and stay with its motion."
        ),
        MindfulQuote(
            id: 2,
            text: "Be where you are; otherwise you will miss your life.",
            author: "Buddha",
            meditation: "Notice the warmth of the light and the quiet sound around you right now."
        ),
        MindfulQuote(
            id: 3,
            text: "Quiet the mind, and the soul will speak.",
            author: "Ma Jaya Sati Bhagavati",
            meditation: "Pause your fingers for three seconds and simply listen to the breeze."
        ),
        MindfulQuote(
            id: 4,
            text: "You have power over your mind—not outside events. Realize this, and you will find strength.",
            author: "Marcus Aurelius",
            meditation: "Exhale gently and release one thing that does not belong to this moment."
        ),
        MindfulQuote(
            id: 5,
            text: "Live in the sunshine, swim the sea, drink the wild air.",
            author: "Ralph Waldo Emerson",
            meditation: "Imagine crisp morning air filling your chest with calm, steady clarity."
        ),
        MindfulQuote(
            id: 6,
            text: "Silence is the language of God, all else is poor translation.",
            author: "Rumi",
            meditation: "Let a ripple drift outward and watch it dissolve back into stillness."
        ),
        MindfulQuote(
            id: 7,
            text: "In the midst of winter, I found there was, within me, an invincible summer.",
            author: "Albert Camus",
            meditation: "Place a small stone in the sand to mark one quiet strength you carry today."
        ),
        MindfulQuote(
            id: 8,
            text: "Keep your face always toward the sunshine—and shadows will fall behind you.",
            author: "Walt Whitman",
            meditation: "Smile softly at the corners of your eyes as you smooth the sand."
        ),
        MindfulQuote(
            id: 9,
            text: "No matter how long the winter, spring is sure to follow.",
            author: "Proverb",
            meditation: "Plant a tiny tuft of moss and give yourself permission to grow gently."
        ),
        MindfulQuote(
            id: 10,
            text: "True happiness is to enjoy the present, without anxious dependence upon the future.",
            author: "Seneca",
            meditation: "There is no score here, no rush—only this breath and this calm stroke."
        ),
        MindfulQuote(
            id: 11,
            text: "Try to be a rainbow in someone's cloud.",
            author: "Maya Angelou",
            meditation: "Hold one warm, grateful thought for someone who brings you peace."
        ),
        MindfulQuote(
            id: 12,
            text: "It does not matter how slowly you go as long as you do not stop.",
            author: "Confucius",
            meditation: "Move at the speed of calm water—gentle, steady, and kind to yourself."
        ),
        MindfulQuote(
            id: 13,
            text: "Although the world is full of suffering, it is also full of the overcoming of it.",
            author: "Helen Keller",
            meditation: "Breathe in steadiness, breathe out tension, and rest in this quiet space."
        )
    ]
}
