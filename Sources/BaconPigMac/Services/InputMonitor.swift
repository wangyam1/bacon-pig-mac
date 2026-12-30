import AppKit
import ApplicationServices
import Foundation

final class InputMonitor {
    var onKeyDown: ((UInt16) -> Void)?
    var onKeyUp: ((UInt16) -> Void)?
    var onMouseClick: ((Int) -> Void)? // 1 = left, 2 = right
    var onMouseUp: (() -> Void)?
    var onMouseScroll: ((CGFloat) -> Void)?
    var onMouseMove: ((NSPoint) -> Void)?

    private var globalKeyMonitor: Any?
    private var localKeyMonitor: Any?
    private var globalMouseMonitor: Any?
    private var localMouseMonitor: Any?
    private var lastModifierFlags: NSEvent.ModifierFlags = []

    static var isAccessibilityTrusted: Bool {
        AXIsProcessTrusted()
    }

    static func requestAccessibilityPermission(prompt: Bool = true) {
        let key = kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String
        let options = [key: prompt] as CFDictionary
        _ = AXIsProcessTrustedWithOptions(options)
    }

    static func openAccessibilitySettings() {
        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility") {
            NSWorkspace.shared.open(url)
        }
    }

    static func openInputMonitoringSettings() {
        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_ListenEvent") {
            NSWorkspace.shared.open(url)
        }
    }

    func start() {
        stop()

        let keyMask: NSEvent.EventTypeMask = [.keyDown, .keyUp, .flagsChanged]
        globalKeyMonitor = NSEvent.addGlobalMonitorForEvents(matching: keyMask) { [weak self] event in
            self?.handleKeyEvent(event)
        }
        localKeyMonitor = NSEvent.addLocalMonitorForEvents(matching: keyMask) { [weak self] event in
            self?.handleKeyEvent(event)
            return event
        }

        let mouseMask: NSEvent.EventTypeMask = [
            .leftMouseDown, .leftMouseUp,
            .rightMouseDown, .rightMouseUp,
            .scrollWheel, .mouseMoved, .leftMouseDragged
        ]
        globalMouseMonitor = NSEvent.addGlobalMonitorForEvents(matching: mouseMask) { [weak self] event in
            self?.handleMouseEvent(event)
        }
        localMouseMonitor = NSEvent.addLocalMonitorForEvents(matching: mouseMask) { [weak self] event in
            self?.handleMouseEvent(event)
            return event
        }
    }

    func stop() {
        if let m = globalKeyMonitor { NSEvent.removeMonitor(m); globalKeyMonitor = nil }
        if let m = localKeyMonitor { NSEvent.removeMonitor(m); localKeyMonitor = nil }
        if let m = globalMouseMonitor { NSEvent.removeMonitor(m); globalMouseMonitor = nil }
        if let m = localMouseMonitor { NSEvent.removeMonitor(m); localMouseMonitor = nil }
    }

    deinit {
        stop()
    }

    private func handleKeyEvent(_ event: NSEvent) {
        switch event.type {
        case .keyDown:
            if !event.isARepeat {
                onKeyDown?(event.keyCode)
            }
        case .keyUp:
            onKeyUp?(event.keyCode)
        case .flagsChanged:
            let newFlags = event.modifierFlags.intersection([.shift, .control, .option, .command, .capsLock])
            let isDown = newFlags.rawValue > lastModifierFlags.rawValue
            lastModifierFlags = newFlags
            if isDown {
                onKeyDown?(event.keyCode)
            } else {
                onKeyUp?(event.keyCode)
            }
        default:
            break
        }
    }

    private func handleMouseEvent(_ event: NSEvent) {
        switch event.type {
        case .leftMouseDown:
            onMouseClick?(1)
        case .rightMouseDown:
            onMouseClick?(2)
        case .leftMouseUp, .rightMouseUp:
            onMouseUp?()
        case .scrollWheel:
            if abs(event.scrollingDeltaY) > 0.1 {
                onMouseScroll?(event.scrollingDeltaY)
            }
        case .mouseMoved, .leftMouseDragged:
            onMouseMove?(NSEvent.mouseLocation)
        default:
            break
        }
    }
}
