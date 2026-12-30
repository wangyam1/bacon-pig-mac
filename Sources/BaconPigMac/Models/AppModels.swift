import Foundation
import SwiftUI

enum CompanionMode: String, Codable, CaseIterable, Identifiable {
    case free = "Free"
    case work = "Work"
    case study = "Study"
    case relax = "Relax"

    var id: String { rawValue }

    var title: String {
        switch self {
        case .free: return "自由陪伴"
        case .work: return "工作陪伴"
        case .study: return "学习陪伴"
        case .relax: return "摸鱼模式"
        }
    }

    var statusTitle: String {
        switch self {
        case .free: return "自由陪伴中"
        case .work: return "工作陪伴中"
        case .study: return "学习陪伴中"
        case .relax: return "摸鱼中"
        }
    }
}

enum PetSizePreset: String, Codable, CaseIterable, Identifiable {
    case mini
    case small
    case medium
    case large
    case extraLarge

    var id: String { rawValue }

    var title: String {
        switch self {
        case .mini: return "超小"
        case .small: return "小"
        case .medium: return "中"
        case .large: return "大"
        case .extraLarge: return "超大"
        }
    }

    var petDimension: CGFloat {
        switch self {
        case .mini: return 78
        case .small: return 98
        case .medium: return 118
        case .large: return 150
        case .extraLarge: return 188
        }
    }

    var officeScale: CGFloat {
        switch self {
        case .mini: return 0.42
        case .small: return 0.52
        case .medium: return 0.62
        case .large: return 0.78
        case .extraLarge: return 0.96
        }
    }
}

enum OfficeTheme: String, Codable, CaseIterable, Identifiable {
    case bacon
    case matcha
    case bear
    case prince
    case cream
    case blue
    case lavender
    case night

    var id: String { rawValue }

    var title: String {
        switch self {
        case .bacon: return "培根粉"
        case .matcha: return "抹茶旦旦绿"
        case .bear: return "暖暖熊棕"
        case .prince: return "大王子黄"
        case .cream: return "复古奶油"
        case .blue: return "静谧蓝"
        case .lavender: return "香芋紫"
        case .night: return "深夜黑"
        }
    }

    var swatchHex: String {
        switch self {
        case .bacon: return "#EDA1AE"
        case .matcha: return "#9CB884"
        case .bear: return "#B78F6B"
        case .prince: return "#EFCB68"
        case .cream: return "#E5D5C0"
        case .blue: return "#8BB1D6"
        case .lavender: return "#B69CD9"
        case .night: return "#3A3D4A"
        }
    }
}

enum OfficeFaceStyle: String, Codable, CaseIterable, Identifiable {
    case smile
    case oMouth

    var id: String { rawValue }

    var title: String {
        switch self {
        case .smile: return "微笑"
        case .oMouth: return "O 型嘴"
        }
    }

    var assetName: String {
        switch self {
        case .smile: return "body-smile.png"
        case .oMouth: return "body-o.png"
        }
    }
}

struct AppSettings: Codable {
    var mode: CompanionMode = .free
    var previousModeBeforeRelax: CompanionMode = .free
    var workUsesOfficeSync: Bool = true
    var petSize: PetSizePreset = .medium
    var alwaysOnTop: Bool = true
    var clickThrough: Bool = false
    var showHoverQuickBar: Bool = true
    var allowProactiveInteraction: Bool = true
    var allowHoverObservation: Bool = true
    var showInteractionBubblesAndWoodCount: Bool = true
    var woodSoundEnabled: Bool = true

    var keyboardSyncEnabled: Bool = true
    var mouseSyncEnabled: Bool = true
    var showComboCounter: Bool = true
    var officeInFreeMode: Bool = false
    var officeInStudyMode: Bool = false
    var officeInFocusMode: Bool = true
    var officeTheme: OfficeTheme = .bacon
    var officeFace: OfficeFaceStyle = .smile
    var keyboardSoundEnabled: Bool = false
    var mouseSoundEnabled: Bool = false
    var keyboardVolume: Double = 0.65
    var mouseVolume: Double = 0.65

    var autoSleepEnabled: Bool = true
    var autoSleepMinutes: Int = 15
    var lateNightSleepBubble: Bool = true
    var autoExpressionEnabled: Bool = true
    var autoExpressionMinSec: Int = 25
    var autoExpressionMaxSec: Int = 55

    var launchAtLogin: Bool = false
    var windowOriginX: Double? = nil
    var windowOriginY: Double? = nil

    var defaultFocusMinutes: Int = 25
    var defaultBreakMinutes: Int = 5
    var showFocusDesktopCountdown: Bool = true
    var focusCompleteSoundEnabled: Bool = true
}

struct ExpressionItem: Codable, Identifiable, Hashable {
    let id: String
    let name: String
    let source: String?
    let processed: String
    let category: String?
    let tags: [String]?
    let allowedModes: [String]?
    let weight: Double?
    let durationMs: Int?
    let cooldownMs: Int?
    let autoEnabled: Bool?
    let manualEnabled: Bool?
    let anchorX: Double?
    let anchorY: Double?
    let scale: Double?
    let caption: String?
    let reviewStatus: String?

    var hdFileName: String {
        URL(fileURLWithPath: processed).lastPathComponent
    }
}

struct ProactiveOption: Codable, Identifiable, Hashable {
    var id: String { title }
    let title: String
    let expressions: [String]
    let captions: [String]
    let seconds: Int?
    let rest: Bool?
}

struct ProactiveRequest: Codable, Identifiable, Hashable {
    let id: String
    let caption: String
    let initial: String
    let modes: [String]
    let automatic: Bool?
    let cooldownMinutes: Int?
    let timeoutSeconds: Int?
    let timeoutCaption: String?
    let options: [ProactiveOption]
}

enum TicketRarity: String, Codable, CaseIterable, Identifiable {
    case common = "普通款"
    case special = "特别款"
    case rare = "稀有款"
    case hidden = "隐藏款"

    var id: String { rawValue }

    var badgeColorHex: String {
        switch self {
        case .common: return "#8C7676"
        case .special: return "#D4728A"
        case .rare: return "#6D79C8"
        case .hidden: return "#D98E32"
        }
    }
}

struct TicketStyle: Identifiable, Hashable {
    let id: Int
    let name: String
    let rarity: TicketRarity
    let accentHex: String
}

struct FocusCardRecord: Codable, Identifiable, Hashable {
    let id: String
    let task: String
    let focusMinutes: Int
    let completedAt: Date
    let ticketStyleId: Int
    let ticketName: String
    let rarity: TicketRarity
    let expressionName: String
    let quote: String
    let imageFileName: String

    var monthKey: String {
        DateFormatting.monthKey(from: completedAt)
    }
}

enum GardenSeedType: String, Codable, CaseIterable, Identifiable {
    case spring
    case sun

    var id: String { rawValue }

    var title: String {
        switch self {
        case .spring: return "小春花种子"
        case .sun: return "太阳花种子"
        }
    }

    var subtitle: String {
        switch self {
        case .spring: return "温柔粉嫩的小春花，培根最爱藏在后面。"
        case .sun: return "元气满满的小太阳花，带来一整天好心情。"
        }
    }
}

struct GardenState: Codable {
    var activeSeed: GardenSeedType? = nil
    var progress: Int = 0
    var lastWateredAt: Date? = nil
    var harvestedCurrent: Bool = false
    var totalHarvested: Int = 0
    var recentRewardText: String? = nil

    var stageIndex: Int {
        guard activeSeed != nil else { return 0 }
        switch progress {
        case ..<20: return 1
        case 20..<45: return 2
        case 45..<70: return 3
        case 70..<100: return 4
        default: return 5
        }
    }

    var stageName: String {
        switch stageIndex {
        case 0: return "待播种"
        case 1: return "发芽"
        case 2: return "长叶"
        case 3: return "开小花"
        case 4: return "培根探头"
        default: return "完整体"
        }
    }
}

struct DailyDiaryRecord: Codable, Identifiable {
    var id: String { dateKey }
    var dateKey: String
    var companionSeconds: Int = 0
    var relaxSeconds: Int = 0
    var keyboardCount: Int = 0
    var mouseCount: Int = 0
    var focusCompletedCount: Int = 0
    var focusMinutes: Int = 0
    var breakCount: Int = 0
    var woodTapCount: Int = 0
    var flowersHarvested: Int = 0
    var milkTeasDrunk: Int = 0
}

enum NotePaperStyle: String, Codable, CaseIterable, Identifiable {
    case solid
    case lined
    case star
    case vintage

    var id: String { rawValue }

    var title: String {
        switch self {
        case .solid: return "纯色纸"
        case .lined: return "横线纸"
        case .star: return "星星纸"
        case .vintage: return "复古纸"
        }
    }
}

enum MoodKind: String, Codable, CaseIterable, Identifiable {
    case bigLaugh
    case relaxed
    case flushed
    case calm
    case tired
    case down
    case angry

    var id: String { rawValue }

    var title: String {
        switch self {
        case .bigLaugh: return "开怀大笑"
        case .relaxed: return "放松"
        case .flushed: return "红温"
        case .calm: return "平静"
        case .tired: return "有点累"
        case .down: return "低落"
        case .angry: return "生气"
        }
    }

    var expressionName: String {
        switch self {
        case .bigLaugh: return "开怀大笑"
        case .relaxed: return "放松"
        case .flushed: return "红温"
        case .calm: return "悠闲"
        case .tired: return "累了"
        case .down: return "丧"
        case .angry: return "生气了"
        }
    }

    var emojiFallback: String {
        switch self {
        case .bigLaugh: return "😆"
        case .relaxed: return "😌"
        case .flushed: return "🥵"
        case .calm: return "🙂"
        case .tired: return "😮‍💨"
        case .down: return "🥺"
        case .angry: return "😤"
        }
    }
}

struct BaconNote: Codable, Identifiable, Hashable {
    var id: UUID = UUID()
    var title: String = ""
    var body: String = ""
    var colorHex: String = "#ffe4e6"
    var paperStyle: NotePaperStyle = .solid
    var isPinned: Bool = false
    var mood: MoodKind? = nil
    var createdAt: Date = Date()
    var updatedAt: Date = Date()

    var createdDateKey: String {
        DateFormatting.dayKey(from: createdAt)
    }

    var createdMonthKey: String {
        DateFormatting.monthKey(from: createdAt)
    }
}

struct BaconTodo: Codable, Identifiable, Hashable {
    var id: UUID = UUID()
    var title: String
    var isCompleted: Bool = false
    var dateKey: String = DateFormatting.dayKey(from: Date())
    var createdAt: Date = Date()
}

struct DayMoodEntry: Codable, Hashable {
    var dateKey: String
    var mood: MoodKind
    var updatedAt: Date
}

struct BubbleAction: Identifiable, Hashable {
    let id: String
    let title: String
    let isPrimary: Bool
}

struct ActiveBubble: Equatable {
    let id: UUID
    let text: String
    let actions: [BubbleAction]
}

enum DateFormatting {
    static let dayFormatter: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "yyyy-MM-dd"
        f.locale = Locale(identifier: "zh_CN")
        return f
    }()

    static let monthFormatter: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "yyyy.MM"
        f.locale = Locale(identifier: "zh_CN")
        return f
    }()

    static let ticketDateFormatter: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "yyyy.MM.dd"
        f.locale = Locale(identifier: "zh_CN")
        return f
    }()

    static let fullTimestampFormatter: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "yyyy.MM.dd  HH:mm:ss"
        f.locale = Locale(identifier: "zh_CN")
        return f
    }()

    static let exportStampFormatter: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "yyyyMMdd-HHmmss"
        f.locale = Locale(identifier: "en_US_POSIX")
        return f
    }()

    static func dayKey(from date: Date) -> String {
        dayFormatter.string(from: date)
    }

    static func monthKey(from date: Date) -> String {
        monthFormatter.string(from: date)
    }

    static func formatDuration(seconds: Int) -> String {
        let totalMin = max(0, seconds / 60)
        let hours = totalMin / 60
        let mins = totalMin % 60
        if hours > 0 {
            return "\(hours) 小时 \(mins) 分钟"
        }
        return "\(mins) 分钟"
    }
}

extension Color {
    init(hex: String) {
        let cleaned = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: cleaned).scanHexInt64(&int)
        let r, g, b: UInt64
        if cleaned.count == 6 {
            (r, g, b) = ((int >> 16) & 0xFF, (int >> 8) & 0xFF, int & 0xFF)
        } else {
            (r, g, b) = (255, 250, 245)
        }
        self.init(
            .sRGB,
            red: Double(r) / 255.0,
            green: Double(g) / 255.0,
            blue: Double(b) / 255.0,
            opacity: 1.0
        )
    }
}

enum BaconThemeUI {
    static let canvas = Color(hex: "#FFFAF5")
    static let surface = Color(hex: "#FDF0EE")
    static let card = Color(hex: "#FFFDFB")
    static let border = Color(hex: "#EFD5D5")
    static let accent = Color(hex: "#EDA1AE")
    static let accentDeep = Color(hex: "#A65563")
    static let textPrimary = Color(hex: "#60484A")
    static let textSecondary = Color(hex: "#84686A")
    static let noteColors = ["#ffe4e6", "#fff9ec", "#e3efdb", "#eee6fa", "#ffefbd"]
}
