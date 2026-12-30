import AppKit
import Foundation

@MainActor
final class DataStore: ObservableObject {
    static let shared = DataStore()

    let appSupportDir: URL
    let focusCardsDir: URL

    @Published var settings: AppSettings
    @Published var garden: GardenState
    @Published var diary: [String: DailyDiaryRecord]
    @Published var focusCards: [FocusCardRecord]
    @Published var notes: [BaconNote]
    @Published var todos: [BaconTodo]
    @Published var dayMoods: [String: DayMoodEntry]

    private let encoder: JSONEncoder = {
        let e = JSONEncoder()
        e.outputFormatting = [.prettyPrinted, .sortedKeys]
        e.dateEncodingStrategy = .iso8601
        return e
    }()

    private let decoder: JSONDecoder = {
        let d = JSONDecoder()
        d.dateDecodingStrategy = .iso8601
        return d
    }()

    private init() {
        let fm = FileManager.default
        let base = fm.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? URL(fileURLWithPath: NSHomeDirectory()).appendingPathComponent("Library/Application Support")
        appSupportDir = base.appendingPathComponent("BaconPigMac", isDirectory: true)
        focusCardsDir = appSupportDir.appendingPathComponent("FocusCards", isDirectory: true)
        try? fm.createDirectory(at: appSupportDir, withIntermediateDirectories: true)
        try? fm.createDirectory(at: focusCardsDir, withIntermediateDirectories: true)

        settings = DataStore.loadJSON(from: appSupportDir.appendingPathComponent("settings.json"), decoder: decoder) ?? AppSettings()
        garden = DataStore.loadJSON(from: appSupportDir.appendingPathComponent("garden.json"), decoder: decoder) ?? GardenState()
        diary = DataStore.loadJSON(from: appSupportDir.appendingPathComponent("diary.json"), decoder: decoder) ?? [:]
        focusCards = DataStore.loadJSON(from: appSupportDir.appendingPathComponent("focus-cards.json"), decoder: decoder) ?? []
        notes = DataStore.loadJSON(from: appSupportDir.appendingPathComponent("notes.json"), decoder: decoder) ?? []
        todos = DataStore.loadJSON(from: appSupportDir.appendingPathComponent("todos.json"), decoder: decoder) ?? []
        dayMoods = DataStore.loadJSON(from: appSupportDir.appendingPathComponent("day-moods.json"), decoder: decoder) ?? [:]
    }

    private static func loadJSON<T: Decodable>(from url: URL, decoder: JSONDecoder) -> T? {
        if let data = try? Data(contentsOf: url),
           let value = try? decoder.decode(T.self, from: data) {
            return value
        }
        let bak = url.appendingPathExtension("bak")
        if let data = try? Data(contentsOf: bak),
           let value = try? decoder.decode(T.self, from: data) {
            return value
        }
        return nil
    }

    private func writeJSON<T: Encodable>(_ value: T, to fileName: String) {
        let url = appSupportDir.appendingPathComponent(fileName)
        let bak = url.appendingPathExtension("bak")
        guard let data = try? encoder.encode(value) else { return }
        if FileManager.default.fileExists(atPath: url.path) {
            try? FileManager.default.removeItem(at: bak)
            try? FileManager.default.copyItem(at: url, to: bak)
        }
        try? data.write(to: url, options: .atomic)
    }

    func saveSettings() { writeJSON(settings, to: "settings.json") }
    func saveGarden() { writeJSON(garden, to: "garden.json") }
    func saveDiary() { writeJSON(diary, to: "diary.json") }
    func saveFocusCards() { writeJSON(focusCards, to: "focus-cards.json") }
    func saveNotes() { writeJSON(notes, to: "notes.json") }
    func saveTodos() { writeJSON(todos, to: "todos.json") }
    func saveDayMoods() { writeJSON(dayMoods, to: "day-moods.json") }

    // MARK: - Diary helpers
    func updateTodayDiary(_ mutate: (inout DailyDiaryRecord) -> Void) {
        let key = DateFormatting.dayKey(from: Date())
        var rec = diary[key] ?? DailyDiaryRecord(dateKey: key)
        mutate(&rec)
        diary[key] = rec
        saveDiary()
    }

    func clearAllDiary() {
        diary = [:]
        saveDiary()
    }

    // MARK: - Focus Card helpers
    func focusCardImageURL(for record: FocusCardRecord) -> URL {
        focusCardsDir.appendingPathComponent(record.imageFileName)
    }

    func addFocusCard(_ record: FocusCardRecord, pngData: Data) {
        let url = focusCardImageURL(for: record)
        try? pngData.write(to: url, options: .atomic)
        focusCards.insert(record, at: 0)
        saveFocusCards()
    }

    // MARK: - Garden helpers
    func sowSeed(_ seed: GardenSeedType) {
        garden.activeSeed = seed
        garden.progress = 5
        garden.harvestedCurrent = false
        garden.lastWateredAt = nil
        garden.recentRewardText = "种下啦，给它浇一点水吧。"
        saveGarden()
    }

    func waterCooldownRemaining(now: Date = Date()) -> TimeInterval {
        guard let last = garden.lastWateredAt else { return 0 }
        let elapsed = now.timeIntervalSince(last)
        return max(0, 600 - elapsed)
    }

    @discardableResult
    func waterGarden(now: Date = Date()) -> Bool {
        guard garden.activeSeed != nil, !garden.harvestedCurrent, garden.progress < 100 else { return false }
        guard waterCooldownRemaining(now: now) <= 0 else { return false }
        garden.progress = min(100, garden.progress + 10)
        garden.lastWateredAt = now
        garden.recentRewardText = "咕噜咕噜，喝饱啦！"
        saveGarden()
        return true
    }

    func rewardGardenFocus() {
        guard garden.activeSeed != nil, !garden.harvestedCurrent, garden.progress < 100 else { return }
        garden.progress = min(100, garden.progress + 20)
        garden.recentRewardText = "最近专注 +20"
        saveGarden()
    }

    func rewardGardenWorkStudy() {
        guard garden.activeSeed != nil, !garden.harvestedCurrent, garden.progress < 100 else { return }
        garden.progress = min(100, garden.progress + 5)
        garden.recentRewardText = "最近有效工作或学习 +5"
        saveGarden()
    }

    @discardableResult
    func harvestGarden() -> Bool {
        guard garden.activeSeed != nil, garden.progress >= 100, !garden.harvestedCurrent else { return false }
        garden.harvestedCurrent = true
        garden.totalHarvested += 1
        garden.recentRewardText = "这朵小猪花送给你。"
        saveGarden()
        updateTodayDiary { $0.flowersHarvested += 1 }
        return true
    }

    // MARK: - Launch at Login (macOS LaunchAgent)
    private var launchAgentURL: URL {
        let dir = URL(fileURLWithPath: NSHomeDirectory()).appendingPathComponent("Library/LaunchAgents", isDirectory: true)
        return dir.appendingPathComponent("com.applepiglab.baconpig.mac.plist")
    }

    func setLaunchAtLogin(_ enabled: Bool) -> Bool {
        let fm = FileManager.default
        let dir = launchAgentURL.deletingLastPathComponent()
        try? fm.createDirectory(at: dir, withIntermediateDirectories: true)

        if !enabled {
            try? fm.removeItem(at: launchAgentURL)
            settings.launchAtLogin = false
            saveSettings()
            return true
        }

        let execPath: String
        if Bundle.main.bundlePath.hasSuffix(".app") {
            execPath = Bundle.main.executablePath ?? CommandLine.arguments[0]
        } else if fm.fileExists(atPath: "/Applications/猪培根桌宠.app/Contents/MacOS/BaconPigMac") {
            execPath = "/Applications/猪培根桌宠.app/Contents/MacOS/BaconPigMac"
        } else {
            execPath = CommandLine.arguments[0]
        }

        let plist: [String: Any] = [
            "Label": "com.applepiglab.baconpig.mac",
            "ProgramArguments": [execPath],
            "RunAtLoad": true,
            "KeepAlive": false
        ]
        guard let data = try? PropertyListSerialization.data(fromPropertyList: plist, format: .xml, options: 0) else {
            return false
        }
        do {
            try data.write(to: launchAgentURL, options: .atomic)
            settings.launchAtLogin = true
            saveSettings()
            return true
        } catch {
            return false
        }
    }

    func openDataFolderInFinder() {
        NSWorkspace.shared.activateFileViewerSelecting([appSupportDir])
    }

    func exportBackupFolder() {
        let panel = NSOpenPanel()
        panel.canChooseDirectories = true
        panel.canChooseFiles = false
        panel.canCreateDirectories = true
        panel.prompt = "选择备份位置"
        panel.message = "把猪培根的便签、纪念卡、花园和日记备份到此文件夹"
        if panel.runModal() == .OK, let destDir = panel.url {
            let stamp = DateFormatting.exportStampFormatter.string(from: Date())
            let target = destDir.appendingPathComponent("BaconPigMac-Backup-\(stamp)", isDirectory: true)
            do {
                try FileManager.default.copyItem(at: appSupportDir, to: target)
                NSWorkspace.shared.activateFileViewerSelecting([target])
            } catch {
                let alert = NSAlert()
                alert.messageText = "备份失败"
                alert.informativeText = error.localizedDescription
                alert.runModal()
            }
        }
    }
}
