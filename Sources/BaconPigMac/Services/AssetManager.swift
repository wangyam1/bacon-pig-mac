import AppKit
import Foundation

final class AssetManager {
    static let shared = AssetManager()

    let assetsRoot: URL
    private(set) var expressions: [ExpressionItem] = []
    private(set) var expressionsByName: [String: ExpressionItem] = [:]
    private(set) var proactiveRequests: [ProactiveRequest] = []
    private var imageCache = NSCache<NSString, NSImage>()

    private init() {
        imageCache.countLimit = 220
        assetsRoot = AssetManager.locateAssetsRoot()
        loadCatalogs()
    }

    private static func locateAssetsRoot() -> URL {
        let fm = FileManager.default
        if let resURL = Bundle.main.resourceURL {
            let bundled = resURL.appendingPathComponent("assets", isDirectory: true)
            if fm.fileExists(atPath: bundled.appendingPathComponent("manifest.json").path) {
                return bundled
            }
        }
        // Dev fallback: walk up from executable or cwd
        var candidates: [URL] = []
        let cwd = URL(fileURLWithPath: fm.currentDirectoryPath)
        candidates.append(cwd.appendingPathComponent("Resources/assets"))
        candidates.append(cwd.appendingPathComponent("bacon-pig-mac/Resources/assets"))
        let execDir = URL(fileURLWithPath: CommandLine.arguments[0]).deletingLastPathComponent()
        candidates.append(execDir.appendingPathComponent("../Resources/assets"))
        candidates.append(execDir.appendingPathComponent("../../Resources/assets"))
        candidates.append(execDir.appendingPathComponent("../../../Resources/assets"))
        for url in candidates {
            let resolved = url.standardizedFileURL
            if fm.fileExists(atPath: resolved.appendingPathComponent("manifest.json").path) {
                return resolved
            }
        }
        return cwd.appendingPathComponent("Resources/assets")
    }

    private func loadCatalogs() {
        let manifestURL = assetsRoot.appendingPathComponent("manifest.json")
        if let data = try? Data(contentsOf: manifestURL),
           let decoded = try? JSONDecoder().decode([ExpressionItem].self, from: data) {
            expressions = decoded
            var map: [String: ExpressionItem] = [:]
            for item in decoded {
                map[item.name] = item
            }
            expressionsByName = map
        }

        let reqURL = assetsRoot.appendingPathComponent("playground-requests.json")
        if let data = try? Data(contentsOf: reqURL),
           let decoded = try? JSONDecoder().decode([ProactiveRequest].self, from: data) {
            proactiveRequests = decoded
        }
    }

    func expressionImage(named name: String, preferHD: Bool = true) -> NSImage? {
        if let item = expressionsByName[name] {
            if preferHD {
                let hdPath = "HD/\(item.hdFileName)"
                if let img = image(relativePath: hdPath) {
                    return img
                }
            }
            let rel = item.processed.hasPrefix("assets/")
                ? String(item.processed.dropFirst("assets/".count))
                : item.processed
            if let img = image(relativePath: rel) {
                return img
            }
        }
        // Direct filename lookup fallback
        if preferHD, let img = image(relativePath: "HD/\(name).png") {
            return img
        }
        return image(relativePath: "\(name).png")
            ?? image(relativePath: "v82/\(name).png")
            ?? image(relativePath: "R7/\(name).png")
    }

    func officeBodyImage(style: OfficeFaceStyle) -> NSImage? {
        image(relativePath: "office/\(style.assetName)")
    }

    func officeLeftHandImage() -> NSImage? {
        image(relativePath: "office/hand-left.png")
    }

    func officeRightHandImage() -> NSImage? {
        image(relativePath: "office/hand-right.png")
    }

    func officeKeyboardBedImage(theme: OfficeTheme) -> NSImage? {
        image(relativePath: "office/\(theme.rawValue)/keyboard-bed.png")
    }

    func officeKeyboardPositionsImage(theme: OfficeTheme) -> NSImage? {
        image(relativePath: "office/\(theme.rawValue)/keyboard-positions.png")
    }

    func officeMouseSpriteSheet(theme: OfficeTheme) -> NSImage? {
        image(relativePath: "office/\(theme.rawValue)/mouse.png")
    }

    func gardenImage(seed: GardenSeedType, stage: Int) -> NSImage? {
        let clamped = max(0, min(5, stage))
        return image(relativePath: "garden/\(seed.rawValue)-\(clamped).png")
    }

    func ticketBackgroundImage(styleId: Int) -> NSImage? {
        image(relativePath: "tickets/\(styleId).png")
    }

    func menuBarIcon() -> NSImage? {
        let key = "__menubar_icon__" as NSString
        if let cached = imageCache.object(forKey: key) {
            return cached
        }
        let parent = assetsRoot.deletingLastPathComponent().appendingPathComponent("menubar_icon.png")
        if let img = NSImage(contentsOf: parent) {
            img.size = NSSize(width: 20, height: 20)
            imageCache.setObject(img, forKey: key)
            return img
        }
        if let img = officeBodyImage(style: .smile)?.copy() as? NSImage {
            img.size = NSSize(width: 20, height: 20)
            imageCache.setObject(img, forKey: key)
            return img
        }
        return nil
    }

    func soundURL(named filename: String) -> URL? {
        let url = assetsRoot.appendingPathComponent(filename)
        return FileManager.default.fileExists(atPath: url.path) ? url : nil
    }

    func image(relativePath: String) -> NSImage? {
        let key = relativePath as NSString
        if let cached = imageCache.object(forKey: key) {
            return cached
        }
        let url = assetsRoot.appendingPathComponent(relativePath)
        guard let img = NSImage(contentsOf: url) else {
            return nil
        }
        imageCache.setObject(img, forKey: key)
        return img
    }

    func expressions(allowedIn mode: CompanionMode) -> [ExpressionItem] {
        let list = expressions.filter { item in
            if item.manualEnabled == false { return false }
            if let modes = item.allowedModes, !modes.isEmpty {
                return modes.contains(mode.rawValue)
            }
            return true
        }
        return list.isEmpty ? expressions : list
    }

    func autoExpressions(for mode: CompanionMode) -> [ExpressionItem] {
        if mode == .relax {
            let preferred = BaconCatalogs.relaxExpressions.compactMap { expressionsByName[$0] }
            if !preferred.isEmpty { return preferred }
        }
        if mode == .study {
            let preferred = BaconCatalogs.studyExpressions.compactMap { expressionsByName[$0] }
            if !preferred.isEmpty { return preferred }
        }
        let list = expressions.filter { item in
            (item.autoEnabled ?? true) && (item.allowedModes?.contains(mode.rawValue) ?? true)
        }
        return list.isEmpty ? expressions : list
    }
}
