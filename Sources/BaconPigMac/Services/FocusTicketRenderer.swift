import AppKit
import CoreGraphics
import Foundation

enum FocusTicketRenderer {
    static let ticketSize = CGSize(width: 680, height: 1320)

    static func renderPNG(record: FocusCardRecord) -> Data? {
        guard let image = renderImage(record: record),
              let tiff = image.tiffRepresentation,
              let rep = NSBitmapImageRep(data: tiff) else {
            return nil
        }
        return rep.representation(using: .png, properties: [:])
    }

    static func renderImage(record: FocusCardRecord) -> NSImage? {
        let width = Int(ticketSize.width)
        let height = Int(ticketSize.height)

        guard let rep = NSBitmapImageRep(
            bitmapDataPlanes: nil,
            pixelsWide: width,
            pixelsHigh: height,
            bitsPerSample: 8,
            samplesPerPixel: 4,
            hasAlpha: true,
            isPlanar: false,
            colorSpaceName: .deviceRGB,
            bytesPerRow: 0,
            bitsPerPixel: 0
        ) else {
            return nil
        }

        NSGraphicsContext.saveGraphicsState()
        defer { NSGraphicsContext.restoreGraphicsState() }

        guard let ctx = NSGraphicsContext(bitmapImageRep: rep) else { return nil }
        NSGraphicsContext.current = ctx
        ctx.imageInterpolation = .high

        // Flip coordinate system so (0, 0) is top-left matching our measured PNG coordinates
        let cg = ctx.cgContext
        cg.translateBy(x: 0, y: CGFloat(height))
        cg.scaleBy(x: 1, y: -1)

        // 1. Background ticket template (680x1320)
        if let bg = AssetManager.shared.ticketBackgroundImage(styleId: record.ticketStyleId),
           let bgCG = bg.cgImage(forProposedRect: nil, context: nil, hints: nil) {
            cg.saveGState()
            cg.translateBy(x: 0, y: CGFloat(height))
            cg.scaleBy(x: 1, y: -1)
            cg.draw(bgCG, in: CGRect(x: 0, y: 0, width: width, height: height))
            cg.restoreGState()
        } else {
            NSColor(red: 1.0, green: 0.96, blue: 0.95, alpha: 1.0).setFill()
            NSBezierPath(rect: NSRect(x: 0, y: 0, width: width, height: height)).fill()
        }

        // 2. Centered HD BaconPig expression inside y = 292..652
        if let pig = AssetManager.shared.expressionImage(named: record.expressionName, preferHD: true),
           let pigCG = pig.cgImage(forProposedRect: nil, context: nil, hints: nil) {
            let maxW: CGFloat = 376
            let maxH: CGFloat = 360
            let pw = CGFloat(pigCG.width)
            let ph = CGFloat(pigCG.height)
            let ratio = min(maxW / max(1, pw), maxH / max(1, ph))
            let drawW = pw * ratio
            let drawH = ph * ratio
            let drawX = (CGFloat(width) - drawW) * 0.5
            let drawY: CGFloat = 296 + (maxH - drawH) * 0.5

            cg.saveGState()
            // Flip locally to draw CGImage upright inside flipped context
            cg.translateBy(x: drawX, y: drawY + drawH)
            cg.scaleBy(x: 1, y: -1)
            cg.draw(pigCG, in: CGRect(x: 0, y: 0, width: drawW, height: drawH))
            cg.restoreGState()
        }

        let inkColor = NSColor(red: 0.34, green: 0.24, blue: 0.25, alpha: 1.0)
        let style = BaconCatalogs.ticketStyle(id: record.ticketStyleId)
        let accentColor = nsColor(hex: style.accentHex)

        // 3. Encouragement quote centered at y = 678..752
        let quotePara = NSMutableParagraphStyle()
        quotePara.alignment = .center
        quotePara.lineBreakMode = .byTruncatingTail
        let quoteAttrs: [NSAttributedString.Key: Any] = [
            .font: NSFont(name: "PingFangSC-Medium", size: 25) ?? NSFont.systemFont(ofSize: 25, weight: .medium),
            .foregroundColor: inkColor,
            .paragraphStyle: quotePara
        ]
        NSString(string: record.quote).draw(
            in: NSRect(x: 72, y: 684, width: 536, height: 68),
            withAttributes: quoteAttrs
        )

        // 4. Task title above divider (y = 856..918)
        let taskPara = NSMutableParagraphStyle()
        taskPara.alignment = .left
        taskPara.lineBreakMode = .byTruncatingTail
        let taskAttrs: [NSAttributedString.Key: Any] = [
            .font: NSFont(name: "PingFangSC-Semibold", size: 32) ?? NSFont.systemFont(ofSize: 32, weight: .semibold),
            .foregroundColor: inkColor,
            .paragraphStyle: taskPara
        ]
        NSString(string: record.task).draw(
            in: NSRect(x: 73, y: 862, width: 534, height: 54),
            withAttributes: taskAttrs
        )

        // 5. Duration & Completion Date values below labels (y = 1010..1080)
        let valAttrs: [NSAttributedString.Key: Any] = [
            .font: NSFont(name: "PingFangSC-Semibold", size: 38) ?? NSFont.systemFont(ofSize: 38, weight: .semibold),
            .foregroundColor: inkColor
        ]
        NSString(string: "\(record.focusMinutes) 分钟").draw(
            in: NSRect(x: 73, y: 1014, width: 250, height: 60),
            withAttributes: valAttrs
        )

        let dateStr = DateFormatting.ticketDateFormatter.string(from: record.completedAt)
        NSString(string: dateStr).draw(
            in: NSRect(x: 355, y: 1014, width: 260, height: 60),
            withAttributes: valAttrs
        )

        // Subtle style tag bottom-right above barcode
        let tagPara = NSMutableParagraphStyle()
        tagPara.alignment = .right
        let tagAttrs: [NSAttributedString.Key: Any] = [
            .font: NSFont(name: "PingFangSC-Regular", size: 17) ?? NSFont.systemFont(ofSize: 17),
            .foregroundColor: accentColor.withAlphaComponent(0.85),
            .paragraphStyle: tagPara
        ]
        NSString(string: "\(record.ticketName) · \(record.rarity.rawValue)").draw(
            in: NSRect(x: 350, y: 1104, width: 256, height: 28),
            withAttributes: tagAttrs
        )

        let out = NSImage(size: ticketSize)
        out.addRepresentation(rep)
        return out
    }

    @MainActor
    static func exportPNGDialog(for record: FocusCardRecord) {
        let panel = NSSavePanel()
        panel.allowedContentTypes = [.png]
        let stamp = DateFormatting.exportStampFormatter.string(from: record.completedAt)
        panel.nameFieldStringValue = "培根专注纪念-\(stamp).png"
        panel.prompt = "保存纪念卡"
        guard panel.runModal() == .OK, let dest = panel.url else { return }

        let srcURL = DataStore.shared.focusCardImageURL(for: record)
        do {
            if FileManager.default.fileExists(atPath: srcURL.path) {
                let data = try Data(contentsOf: srcURL)
                try data.write(to: dest, options: .atomic)
            } else if let data = renderPNG(record: record) {
                try data.write(to: dest, options: .atomic)
            }
        } catch {
            let alert = NSAlert()
            alert.messageText = "保存失败"
            alert.informativeText = "保存失败。请检查原图和磁盘空间，并选择卡册目录以外的可写位置。"
            alert.runModal()
        }
    }

    private static func nsColor(hex: String) -> NSColor {
        let cleaned = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: cleaned).scanHexInt64(&int)
        let r = CGFloat((int >> 16) & 0xFF) / 255.0
        let g = CGFloat((int >> 8) & 0xFF) / 255.0
        let b = CGFloat(int & 0xFF) / 255.0
        return NSColor(red: r, green: g, blue: b, alpha: 1.0)
    }
}
