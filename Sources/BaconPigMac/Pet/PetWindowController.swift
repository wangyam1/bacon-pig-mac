import AppKit
import SwiftUI

final class PetFloatingPanel: NSPanel {
    override var canBecomeKey: Bool { false }
    override var canBecomeMain: Bool { false }
}

@MainActor
final class PetWindowController {
    let panel: PetFloatingPanel
    private let controller: PetController
    private var contextMenuBuilder: (() -> NSMenu)?

    init(controller: PetController, contextMenuBuilder: @escaping () -> NSMenu) {
        self.controller = controller
        self.contextMenuBuilder = contextMenuBuilder

        let initialSize = Self.panelSize(for: controller.store.settings.petSize)
        let origin = Self.initialOrigin(panelSize: initialSize, settings: controller.store.settings)
        let frame = NSRect(origin: origin, size: initialSize)

        panel = PetFloatingPanel(
            contentRect: frame,
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = false
        panel.hidesOnDeactivate = false
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .ignoresCycle]
        panel.isMovableByWindowBackground = false

        let overlay = PetOverlayView(
            controller: controller,
            onDragDelta: { [weak self] delta in
                self?.moveWindow(by: delta)
            },
            onDragEnded: { [weak self] in
                self?.persistWindowPosition()
            },
            onRightClick: { [weak self] event, view in
                self?.showContextMenu(with: event, for: view)
            }
        )

        let hosting = NSHostingView(rootView: overlay)
        hosting.wantsLayer = true
        hosting.layer?.backgroundColor = NSColor.clear.cgColor
        panel.contentView = hosting

        applyWindowSettings()
    }

    static func panelSize(for preset: PetSizePreset) -> NSSize {
        let officeW = 288 * preset.officeScale + 36
        let w = max(256, max(preset.petDimension + 68, officeW))
        let h = preset.petDimension + 164
        return NSSize(width: ceil(w), height: ceil(h))
    }

    private static func initialOrigin(panelSize: NSSize, settings: AppSettings) -> NSPoint {
        if let x = settings.windowOriginX, let y = settings.windowOriginY {
            return clampOrigin(NSPoint(x: x, y: y), panelSize: panelSize)
        }
        return defaultOrigin(panelSize: panelSize)
    }

    static func defaultOrigin(panelSize: NSSize) -> NSPoint {
        let screen = NSScreen.main?.visibleFrame ?? NSRect(x: 0, y: 0, width: 1440, height: 900)
        return NSPoint(
            x: screen.maxX - panelSize.width - 28,
            y: screen.minY + 24
        )
    }

    static func clampOrigin(_ origin: NSPoint, panelSize: NSSize) -> NSPoint {
        let screens = NSScreen.screens
        guard !screens.isEmpty else { return origin }
        let targetCenter = NSPoint(x: origin.x + panelSize.width / 2, y: origin.y + panelSize.height / 2)
        let screen = screens.first { $0.frame.contains(targetCenter) } ?? NSScreen.main ?? screens[0]
        let vf = screen.visibleFrame
        let minX = vf.minX - panelSize.width * 0.35
        let maxX = vf.maxX - panelSize.width * 0.65
        let minY = vf.minY - 30
        let maxY = vf.maxY - panelSize.height * 0.55
        return NSPoint(
            x: max(minX, min(maxX, origin.x)),
            y: max(minY, min(maxY, origin.y))
        )
    }

    func show() {
        panel.orderFrontRegardless()
    }

    func setHidden(_ hidden: Bool) {
        if hidden {
            panel.orderOut(nil)
        } else {
            panel.orderFrontRegardless()
        }
    }

    func applyWindowSettings() {
        let s = controller.store.settings
        panel.level = s.alwaysOnTop ? .floating : .normal
        panel.ignoresMouseEvents = controller.effectiveIgnoresMouseEvents

        let newSize = Self.panelSize(for: s.petSize)
        if panel.frame.size != newSize {
            // Anchor bottom-center when resizing
            let old = panel.frame
            let newOrigin = Self.clampOrigin(
                NSPoint(x: old.midX - newSize.width / 2, y: old.minY),
                panelSize: newSize
            )
            panel.setFrame(NSRect(origin: newOrigin, size: newSize), display: true, animate: false)
            persistWindowPosition()
        }
    }

    func resetToDefaultPosition() {
        let size = panel.frame.size
        let origin = Self.defaultOrigin(panelSize: size)
        panel.setFrameOrigin(origin)
        persistWindowPosition()
        panel.orderFrontRegardless()
    }

    private func moveWindow(by delta: CGSize) {
        var origin = panel.frame.origin
        origin.x += delta.width
        origin.y += delta.height
        panel.setFrameOrigin(origin)
    }

    private func persistWindowPosition() {
        let clamped = Self.clampOrigin(panel.frame.origin, panelSize: panel.frame.size)
        if clamped != panel.frame.origin {
            panel.setFrameOrigin(clamped)
        }
        controller.store.settings.windowOriginX = Double(clamped.x)
        controller.store.settings.windowOriginY = Double(clamped.y)
        controller.store.saveSettings()
    }

    private func showContextMenu(with event: NSEvent, for view: NSView) {
        guard let menu = contextMenuBuilder?() else { return }
        NSMenu.popUpContextMenu(menu, with: event, for: view)
    }
}
