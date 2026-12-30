import AppKit
import SwiftUI

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate, NSMenuDelegate {
    private let controller = PetController.shared
    private var petWindowController: PetWindowController!
    private var statusItem: NSStatusItem!
    private var openWindows: [String: NSWindow] = [:]

    private static let summonNotification = Notification.Name("com.applepiglab.baconpig.mac.summon")

    func applicationDidFinishLaunching(_ notification: Notification) {
        // Single-instance guard
        if let bundleId = Bundle.main.bundleIdentifier {
            let running = NSRunningApplication.runningApplications(withBundleIdentifier: bundleId)
            if running.count > 1 {
                DistributedNotificationCenter.default().post(name: Self.summonNotification, object: nil)
                NSApp.terminate(nil)
                return
            }
        }

        DistributedNotificationCenter.default().addObserver(
            forName: Self.summonNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor in
                self?.controller.summonPet()
            }
        }

        // Accessory app: lives on desktop & Menu Bar (no cluttering Dock icon unless desired)
        NSApp.setActivationPolicy(.accessory)

        setupStatusBarItem()
        setupPetWindow()
        wireControllerCallbacks()

        petWindowController.show()
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        false
    }

    // MARK: - Menu Bar (NSStatusItem)
    private func setupStatusBarItem() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        updateStatusItemAppearance()
        let menu = NSMenu()
        menu.delegate = self
        statusItem.menu = menu
    }

    private func updateStatusItemAppearance() {
        guard let button = statusItem?.button else { return }
        if let icon = AssetManager.shared.menuBarIcon() {
            button.image = icon
            button.imageScaling = .scaleProportionallyDown
            button.imagePosition = .imageLeading
        } else {
            button.title = "🐷"
        }
        if controller.store.settings.clickThrough {
            statusItem.length = NSStatusItem.variableLength
            button.title = " 穿透"
            button.toolTip = "猪培根桌宠（鼠标穿透中 - 点击取消）"
        } else {
            statusItem.length = NSStatusItem.squareLength
            button.title = ""
            button.toolTip = "猪培根桌宠"
        }
    }

    func menuNeedsUpdate(_ menu: NSMenu) {
        menu.removeAllItems()
        populateMenu(menu)
    }

    // MARK: - Floating Pet Window
    private func setupPetWindow() {
        petWindowController = PetWindowController(controller: controller) { [weak self] in
            let menu = NSMenu()
            self?.populateMenu(menu)
            return menu
        }
    }

    private func wireControllerCallbacks() {
        controller.onSettingsVisualChanged = { [weak self] in
            self?.petWindowController.applyWindowSettings()
            self?.updateStatusItemAppearance()
        }
        controller.onToggleHide = { [weak self] hidden in
            self?.petWindowController.setHidden(hidden)
        }
        controller.onResetPosition = { [weak self] in
            self?.petWindowController.resetToDefaultPosition()
        }
        controller.onOpenFocusSetup = { [weak self] in
            self?.openFocusSetupWindow()
        }
        controller.onOpenFocusAlbum = { [weak self] in
            self?.openFocusAlbumWindow()
        }
        controller.onShowFocusRewardCard = { [weak self] record in
            self?.openFocusRewardWindow(record: record)
        }
        controller.onOpenPlayground = { [weak self] tab in
            self?.openPlaygroundWindow(initialTab: PlaygroundTab(rawValue: tab) ?? .rps)
        }
        controller.onOpenGarden = { [weak self] in
            self?.openGardenWindow()
        }
        controller.onOpenNotebook = { [weak self] target in
            switch target {
            case "new":
                self?.openNotebookWindow(tab: .notes, createFreshNote: true)
            case "todos":
                self?.openNotebookWindow(tab: .todos, createFreshNote: false)
            case "calendar":
                self?.openNotebookWindow(tab: .moodCalendar, createFreshNote: false)
            default:
                self?.openNotebookWindow(tab: .notes, createFreshNote: false)
            }
        }
        controller.onOpenDiary = { [weak self] in
            self?.openDiaryWindow()
        }
        controller.onOpenSleepSettings = { [weak self] in
            self?.openSleepSettingsWindow()
        }
        controller.onOpenSoundSettings = { [weak self] in
            self?.openSoundSettingsWindow()
        }
        controller.onOpenExpressionPicker = { [weak self] in
            self?.openExpressionPickerWindow()
        }
        controller.onRequestQuitConfirm = { [weak self] in
            self?.confirmQuit()
        }
    }

    // MARK: - Complete Faithful Context & Status Menu
    private func populateMenu(_ menu: NSMenu) {
        let s = controller.store.settings

        // Status Header
        let header = NSMenuItem(title: "猪培根  ·  \(controller.statusDisplayText)", action: nil, keyEquivalent: "")
        header.isEnabled = false
        menu.addItem(header)
        if s.clickThrough {
            addItem(to: menu, title: "🔓 取消鼠标穿透（恢复右键与拖动）") { [weak self] in
                self?.controller.setClickThrough(false)
            }
        }
        menu.addItem(.separator())

        // 1. 陪伴模式
        let modeMenu = NSMenu()
        addItem(to: modeMenu, title: "自由陪伴", checked: s.mode == .free) { [weak self] in self?.controller.setMode(.free) }
        addItem(to: modeMenu, title: "工作陪伴", checked: s.mode == .work) { [weak self] in self?.controller.setMode(.work) }
        if s.mode == .work {
            addItem(to: modeMenu, title: "  办公联动", checked: s.workUsesOfficeSync) { [weak self] in
                self?.controller.setWorkOfficeSync(!s.workUsesOfficeSync)
            }
        }
        addItem(to: modeMenu, title: "学习陪伴", checked: s.mode == .study) { [weak self] in self?.controller.setMode(.study) }
        if s.mode == .relax {
            addItem(to: modeMenu, title: "回到原陪伴") { [weak self] in self?.controller.returnFromRelaxMode() }
        } else {
            addItem(to: modeMenu, title: "摸鱼模式", checked: false) { [weak self] in self?.controller.setMode(.relax) }
        }
        modeMenu.addItem(.separator())
        addItem(to: modeMenu, title: "切换表情…") { [weak self] in self?.openExpressionPickerWindow() }
        addItem(to: modeMenu, title: "睡眠与自动换表情…") { [weak self] in self?.openSleepSettingsWindow() }
        if controller.isSleeping || controller.isDozing {
            addItem(to: modeMenu, title: "唤醒培根") { [weak self] in self?.controller.wakeUp() }
        }
        addSubmenu(to: menu, title: "陪伴模式", submenu: modeMenu)

        // 2. 专注计时
        let focusMenu = NSMenu()
        addItem(to: focusMenu, title: "设置专注…") { [weak self] in self?.openFocusSetupWindow() }
        if controller.focusPhase == .focusing || controller.focusPhase == .paused {
            addItem(to: focusMenu, title: controller.focusPhase == .paused ? "继续专注" : "暂停专注") { [weak self] in
                self?.controller.toggleFocusPause()
            }
            addItem(to: focusMenu, title: "提前结束专注") { [weak self] in
                self?.controller.endFocusEarly()
            }
        }
        focusMenu.addItem(.separator())
        addItem(to: focusMenu, title: "专注纪念卡册…") { [weak self] in self?.openFocusAlbumWindow() }
        addSubmenu(to: menu, title: "专注计时", submenu: focusMenu)

        // 3. 培根游乐场
        let playMenu = NSMenu()
        addItem(to: playMenu, title: "人猪猜拳") { [weak self] in self?.openPlaygroundWindow(initialTab: .rps) }
        addItem(to: playMenu, title: "培根奶茶点单") { [weak self] in self?.openPlaygroundWindow(initialTab: .milkTea) }
        addItem(to: playMenu, title: "培根盲盒") { [weak self] in self?.openPlaygroundWindow(initialTab: .blindBox) }
        playMenu.addItem(.separator())
        addItem(to: playMenu, title: controller.isWoodFishActive ? "停止敲木鱼" : "敲木鱼", checked: controller.isWoodFishActive) { [weak self] in
            self?.controller.toggleWoodFish()
        }
        addSubmenu(to: menu, title: "培根游乐场", submenu: playMenu)

        // 4. 培根小花园
        addItem(to: menu, title: "培根小花园") { [weak self] in self?.openGardenWindow() }

        // 5. 培根便签
        let noteMenu = NSMenu()
        addItem(to: noteMenu, title: "新建便签") { [weak self] in self?.openNotebookWindow(tab: .notes, createFreshNote: true) }
        addItem(to: noteMenu, title: "历史便签") { [weak self] in self?.openNotebookWindow(tab: .notes, createFreshNote: false) }
        addItem(to: noteMenu, title: "待办事项") { [weak self] in self?.openNotebookWindow(tab: .todos, createFreshNote: false) }
        addItem(to: noteMenu, title: "心情月历") { [weak self] in self?.openNotebookWindow(tab: .moodCalendar, createFreshNote: false) }
        addSubmenu(to: menu, title: "培根便签", submenu: noteMenu)

        // 6. 培根日记
        addItem(to: menu, title: "培根日记") { [weak self] in self?.openDiaryWindow() }

        menu.addItem(.separator())

        // 7. 键鼠设置
        let inputMenu = NSMenu()
        addItem(to: inputMenu, title: "键盘联动", checked: s.keyboardSyncEnabled) { [weak self] in
            guard let self else { return }
            self.controller.store.settings.keyboardSyncEnabled.toggle()
            self.controller.store.saveSettings()
            self.controller.onSettingsVisualChanged?()
        }
        addItem(to: inputMenu, title: "鼠标联动", checked: s.mouseSyncEnabled) { [weak self] in
            guard let self else { return }
            self.controller.store.settings.mouseSyncEnabled.toggle()
            self.controller.store.saveSettings()
            self.controller.onSettingsVisualChanged?()
        }

        let sceneMenu = NSMenu()
        addItem(to: sceneMenu, title: "自由陪伴时显示键盘和鼠标", checked: s.officeInFreeMode) { [weak self] in
            guard let self else { return }
            self.controller.store.settings.officeInFreeMode.toggle()
            self.controller.store.saveSettings()
            self.controller.onSettingsVisualChanged?()
        }
        addItem(to: sceneMenu, title: "学习陪伴时显示键盘和鼠标", checked: s.officeInStudyMode) { [weak self] in
            guard let self else { return }
            self.controller.store.settings.officeInStudyMode.toggle()
            self.controller.store.saveSettings()
            self.controller.onSettingsVisualChanged?()
        }
        addItem(to: sceneMenu, title: "专注计时时显示键盘和鼠标", checked: s.officeInFocusMode) { [weak self] in
            guard let self else { return }
            self.controller.store.settings.officeInFocusMode.toggle()
            self.controller.store.saveSettings()
            self.controller.onSettingsVisualChanged?()
        }
        addSubmenu(to: inputMenu, title: "键鼠显示场景", submenu: sceneMenu)

        addItem(to: inputMenu, title: "键鼠连击计数", checked: s.showComboCounter) { [weak self] in
            guard let self else { return }
            self.controller.store.settings.showComboCounter.toggle()
            self.controller.store.saveSettings()
        }
        addItem(to: inputMenu, title: "键盘与鼠标音效…") { [weak self] in self?.openSoundSettingsWindow() }
        inputMenu.addItem(.separator())
        addItem(to: inputMenu, title: "鼠标穿透", checked: s.clickThrough) { [weak self] in
            self?.controller.setClickThrough(!s.clickThrough)
        }
        addItem(to: inputMenu, title: "查看本次计数") { [weak self] in self?.showSessionCountAlert() }
        addSubmenu(to: menu, title: "键鼠设置", submenu: inputMenu)

        // 8. 外观设置
        let lookMenu = NSMenu()
        let sizeMenu = NSMenu()
        for preset in PetSizePreset.allCases {
            addItem(to: sizeMenu, title: preset.title, checked: s.petSize == preset) { [weak self] in
                self?.controller.setPetSize(preset)
            }
        }
        addSubmenu(to: lookMenu, title: "桌宠大小", submenu: sizeMenu)

        let faceMenu = NSMenu()
        for face in OfficeFaceStyle.allCases {
            addItem(to: faceMenu, title: face.title, checked: s.officeFace == face) { [weak self] in
                self?.controller.setOfficeFace(face)
            }
        }
        addSubmenu(to: lookMenu, title: "办公形象", submenu: faceMenu)

        let themeMenu = NSMenu()
        for theme in OfficeTheme.allCases {
            addItem(to: themeMenu, title: theme.title, checked: s.officeTheme == theme) { [weak self] in
                self?.controller.setOfficeTheme(theme)
            }
        }
        addSubmenu(to: lookMenu, title: "键鼠配色", submenu: themeMenu)

        lookMenu.addItem(.separator())
        addItem(to: lookMenu, title: "始终置顶", checked: s.alwaysOnTop) { [weak self] in
            self?.controller.setAlwaysOnTop(!s.alwaysOnTop)
        }
        addItem(to: lookMenu, title: "悬停显示快捷栏", checked: s.showHoverQuickBar) { [weak self] in
            guard let self else { return }
            self.controller.store.settings.showHoverQuickBar.toggle()
            self.controller.store.saveSettings()
        }
        addItem(to: lookMenu, title: "恢复默认位置") { [weak self] in
            self?.petWindowController.resetToDefaultPosition()
        }
        addSubmenu(to: menu, title: "外观设置", submenu: lookMenu)

        // 9. 互动与音效设置
        let interactMenu = NSMenu()
        addItem(to: interactMenu, title: "允许培根主动互动", checked: s.allowProactiveInteraction) { [weak self] in
            guard let self else { return }
            self.controller.store.settings.allowProactiveInteraction.toggle()
            self.controller.store.saveSettings()
        }
        addItem(to: interactMenu, title: "允许悬停观察", checked: s.allowHoverObservation) { [weak self] in
            guard let self else { return }
            self.controller.store.settings.allowHoverObservation.toggle()
            self.controller.store.saveSettings()
        }
        addItem(to: interactMenu, title: "互动气泡与木鱼计数", checked: s.showInteractionBubblesAndWoodCount) { [weak self] in
            guard let self else { return }
            self.controller.store.settings.showInteractionBubblesAndWoodCount.toggle()
            self.controller.store.saveSettings()
        }
        addItem(to: interactMenu, title: "敲木鱼音效", checked: s.woodSoundEnabled) { [weak self] in
            guard let self else { return }
            self.controller.store.settings.woodSoundEnabled.toggle()
            self.controller.store.saveSettings()
        }
        addSubmenu(to: menu, title: "互动与音效设置", submenu: interactMenu)

        // 10. 软件设置
        let sysMenu = NSMenu()
        addItem(to: sysMenu, title: "开机自启动", checked: s.launchAtLogin) { [weak self] in
            guard let self else { return }
            let next = !self.controller.store.settings.launchAtLogin
            _ = self.controller.store.setLaunchAtLogin(next)
        }
        addItem(to: sysMenu, title: "打开存档目录…") { [weak self] in
            self?.controller.store.openDataFolderInFinder()
        }
        addItem(to: sysMenu, title: "备份个人存档…") { [weak self] in
            self?.controller.store.exportBackupFolder()
        }
        sysMenu.addItem(.separator())
        addItem(to: sysMenu, title: "关于猪培根桌宠 (macOS 原生版 V1.0.3)") { [weak self] in
            self?.showAboutAlert()
        }
        addSubmenu(to: menu, title: "软件设置", submenu: sysMenu)

        menu.addItem(.separator())

        // Hide / Show & Quit
        addItem(to: menu, title: controller.isHidden ? "显示猪培根" : "隐藏猪培根") { [weak self] in
            self?.controller.toggleHidden()
        }
        addItem(to: menu, title: "退出桌宠") { [weak self] in
            self?.confirmQuit()
        }
    }

    private func addItem(to menu: NSMenu, title: String, checked: Bool = false, action: @escaping () -> Void) {
        let item = ClosureMenuItem(title: title, handler: action)
        item.state = checked ? .on : .off
        menu.addItem(item)
    }

    private func addSubmenu(to menu: NSMenu, title: String, submenu: NSMenu) {
        let item = NSMenuItem(title: title, action: nil, keyEquivalent: "")
        item.submenu = submenu
        menu.addItem(item)
    }

    // MARK: - Native SwiftUI Windows Coordinator
    private func showOrFocusWindow<V: View>(
        key: String,
        title: String,
        size: NSSize,
        resizable: Bool = false,
        content: V
    ) {
        if let existing = openWindows[key] {
            existing.contentView = NSHostingView(rootView: content)
            existing.makeKeyAndOrderFront(nil)
            NSApp.activate(ignoringOtherApps: true)
            return
        }

        var style: NSWindow.StyleMask = [.titled, .closable, .miniaturizable]
        if resizable { style.insert(.resizable) }
        let win = NSWindow(
            contentRect: NSRect(origin: .zero, size: size),
            styleMask: style,
            backing: .buffered,
            defer: false
        )
        win.title = title
        win.center()
        win.isReleasedWhenClosed = false
        win.contentView = NSHostingView(rootView: content)
        win.backgroundColor = NSColor(red: 1.0, green: 0.98, blue: 0.96, alpha: 1.0)
        NotificationCenter.default.addObserver(
            forName: NSWindow.willCloseNotification,
            object: win,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor in
                self?.openWindows.removeValue(forKey: key)
            }
        }

        openWindows[key] = win
        win.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
    }

    private func closeWindow(key: String) {
        openWindows[key]?.close()
        openWindows.removeValue(forKey: key)
    }

    private func openFocusSetupWindow() {
        showOrFocusWindow(
            key: "focus_setup",
            title: "猪培根 · 专注计时",
            size: NSSize(width: 440, height: 470),
            content: FocusSetupView(controller: controller) { [weak self] in
                self?.closeWindow(key: "focus_setup")
            }
        )
    }

    private func openFocusRewardWindow(record: FocusCardRecord) {
        showOrFocusWindow(
            key: "focus_reward",
            title: "专注纪念卡",
            size: NSSize(width: 420, height: 590),
            content: FocusRewardView(
                record: record,
                onOpenAlbum: { [weak self] in
                    self?.closeWindow(key: "focus_reward")
                    self?.openFocusAlbumWindow()
                },
                onClose: { [weak self] in
                    self?.closeWindow(key: "focus_reward")
                }
            )
        )
    }

    private func openFocusAlbumWindow() {
        showOrFocusWindow(
            key: "focus_album",
            title: "猪培根 · 专注纪念卡册",
            size: NSSize(width: 820, height: 600),
            resizable: true,
            content: FocusAlbumView()
        )
    }

    private func openPlaygroundWindow(initialTab: PlaygroundTab) {
        showOrFocusWindow(
            key: "playground",
            title: "培根游乐场",
            size: NSSize(width: 520, height: 500),
            content: PlaygroundView(controller: controller, selectedTab: initialTab)
        )
    }

    private func openGardenWindow() {
        showOrFocusWindow(
            key: "garden",
            title: "培根的小花园",
            size: NSSize(width: 470, height: 540),
            content: GardenView(controller: controller)
        )
    }

    private func openNotebookWindow(tab: NotebookTab, createFreshNote: Bool) {
        showOrFocusWindow(
            key: "notebook",
            title: "培根便签",
            size: NSSize(width: 780, height: 560),
            resizable: true,
            content: NotebookView(initialTab: tab, createFreshNote: createFreshNote)
        )
    }

    private func openDiaryWindow() {
        showOrFocusWindow(
            key: "diary",
            title: "培根日记",
            size: NSSize(width: 520, height: 440),
            content: DiaryView()
        )
    }

    private func openSleepSettingsWindow() {
        showOrFocusWindow(
            key: "sleep_settings",
            title: "睡眠与自动换表情",
            size: NSSize(width: 420, height: 430),
            content: SleepSettingsView(controller: controller) { [weak self] in
                self?.closeWindow(key: "sleep_settings")
            }
        )
    }

    private func openSoundSettingsWindow() {
        showOrFocusWindow(
            key: "sound_settings",
            title: "键鼠联动与音效设置",
            size: NSSize(width: 480, height: 470),
            content: SoundAndInputSettingsView(controller: controller)
        )
    }

    private func openExpressionPickerWindow() {
        showOrFocusWindow(
            key: "expr_picker",
            title: "切换表情",
            size: NSSize(width: 640, height: 520),
            resizable: true,
            content: ExpressionPickerView(controller: controller)
        )
    }

    // MARK: - Native Alerts
    private func showSessionCountAlert() {
        NSApp.activate(ignoringOtherApps: true)
        let alert = NSAlert()
        alert.messageText = "猪培根 · 本次计数"
        alert.informativeText = """
        本次运行（开启联动期间）

        键盘：\(controller.sessionKeyboardCount) 次
        鼠标：\(controller.sessionMouseCount) 次

        键盘在松开时计一次。鼠标计左右键及滚轮事件。
        """
        alert.addButton(withTitle: "知道了")
        alert.runModal()
    }

    private func showAboutAlert() {
        NSApp.activate(ignoringOtherApps: true)
        let alert = NSAlert()
        alert.messageText = "猪培根桌宠 · 纯原生 macOS 版"
        alert.informativeText = """
        版本：V1.0.3 (macOS Native · Swift + AppKit/SwiftUI)
        数据存档位置：~/Library/Application Support/BaconPigMac/

        基于 ApplePig Lab 苹果猪实验室 Windows V1.0.3 完整复刻的纯原生 macOS 桌面宠物。
        原角色及相关素材版权归原权利人所有。
        """
        alert.addButton(withTitle: "好的")
        alert.runModal()
    }

    private func confirmQuit() {
        NSApp.activate(ignoringOtherApps: true)
        controller.setTemporaryExpression(["大哭", "心碎", "丧"].randomElement() ?? "心碎", seconds: 6)
        let alert = NSAlert()
        alert.messageText = "这就要走啦？培根还想再陪你一会儿。"
        alert.informativeText = "你的便签、专注纪念卡、花园和日记都会自动保存。"
        alert.addButton(withTitle: "再陪一会儿")
        alert.addButton(withTitle: "退出桌宠")
        if alert.runModal() == .alertSecondButtonReturn {
            NSApp.terminate(nil)
        } else {
            controller.setTemporaryExpression("喜欢", seconds: 3)
            controller.showTransientBubble("太好啦，本猪继续陪你！", seconds: 3)
        }
    }
}

private final class ClosureMenuItem: NSMenuItem {
    private let handler: () -> Void

    init(title: String, handler: @escaping () -> Void) {
        self.handler = handler
        super.init(title: title, action: #selector(invoke), keyEquivalent: "")
        target = self
    }

    @available(*, unavailable)
    required init(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    @objc private func invoke() {
        handler()
    }
}
