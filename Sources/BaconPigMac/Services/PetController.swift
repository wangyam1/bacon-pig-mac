import AppKit
import Combine
import CoreGraphics
import Foundation

enum FocusPhase: Equatable {
    case idle
    case focusing
    case paused
    case breaking
}

@MainActor
final class PetController: ObservableObject {
    static let shared = PetController()

    let store = DataStore.shared
    let assets = AssetManager.shared
    let sound = SoundManager.shared
    private let inputMonitor = InputMonitor()

    // MARK: - Visual & Expression State
    @Published var baseExpressionName: String = "来啦"
    @Published var overrideExpressionName: String? = nil
    @Published var activeBubble: ActiveBubble? = nil
    @Published var isHoveringPet: Bool = false
    @Published var isHidden: Bool = false
    @Published var isDozing: Bool = false
    @Published var isSleeping: Bool = false
    @Published var isSulking: Bool = false
    @Published var bounceCounter: Int = 0
    @Published var isClickThroughTemporarilySuspended: Bool = false

    // Wood fish mode
    @Published var isWoodFishActive: Bool = false
    @Published var sessionWoodTaps: Int = 0
    @Published var woodFloatToken: Int = 0

    // Focus timer state
    @Published var focusPhase: FocusPhase = .idle
    @Published var focusTask: String = ""
    @Published var focusTotalMinutes: Int = 25
    @Published var breakTotalMinutes: Int = 5
    @Published var focusRemainingSeconds: Int = 0
    @Published var focusShowDesktopCountdown: Bool = true
    @Published var focusSoundEnabled: Bool = true
    @Published var latestGeneratedCard: FocusCardRecord? = nil

    // Office desk live input state
    @Published var pressedKeyCodes: Set<UInt16> = []
    @Published var leftHandKeyCode: UInt16? = nil
    @Published var rightHandKeyCode: UInt16? = nil
    @Published var leftHandPulse: Bool = false
    @Published var rightHandPulse: Bool = false
    @Published var mouseSpriteFrame: Int = 0 // 0=idle, 1=left, 2=right, 3=scrollDown, 4=scrollUp
    @Published var mouseSwayX: CGFloat = 0
    @Published var mouseSwayY: CGFloat = 0
    @Published var rightHandOnMouse: Bool = false
    @Published var sessionKeyboardCount: Int = 0
    @Published var sessionMouseCount: Int = 0
    @Published var comboCount: Int = 0
    @Published var showComboPill: Bool = false
    @Published var isAccessibilityTrusted: Bool = InputMonitor.isAccessibilityTrusted

    // Playground session trackers
    @Published var isPlayingMiniGame: Bool = false
    @Published var todayMilkTeaSessionCount: Int = 0

    // Callbacks wired by AppDelegate / WindowManager
    var onSettingsVisualChanged: (() -> Void)?
    var onOpenFocusSetup: (() -> Void)?
    var onOpenFocusAlbum: (() -> Void)?
    var onShowFocusRewardCard: ((FocusCardRecord) -> Void)?
    var onOpenPlayground: ((String) -> Void)?
    var onOpenGarden: (() -> Void)?
    var onOpenNotebook: ((String) -> Void)?
    var onOpenDiary: (() -> Void)?
    var onOpenSleepSettings: (() -> Void)?
    var onOpenSoundSettings: (() -> Void)?
    var onOpenExpressionPicker: (() -> Void)?
    var onRequestQuitConfirm: (() -> Void)?
    var onToggleHide: ((Bool) -> Void)?
    var onResetPosition: (() -> Void)?

    // Internal timers & state
    private var mainTimer: Timer?
    private var clickThroughOptionTimer: Timer?
    private var overrideClearWork: DispatchWorkItem?
    private var bubbleClearWork: DispatchWorkItem?
    private var comboHideWork: DispatchWorkItem?
    private var mouseResetWork: DispatchWorkItem?
    private var leftHandResetWork: DispatchWorkItem?
    private var rightHandResetWork: DispatchWorkItem?
    private var hoverObserveWork: DispatchWorkItem?

    private var activeProactiveRequest: ProactiveRequest? = nil
    private var proactiveCooldowns: [String: Date] = [:]
    private var nextProactiveCheckAt: Date = Date().addingTimeInterval(150)
    private var nextAutoExpressionAt: Date = Date().addingTimeInterval(35)
    private var pokeStreak: Int = 0
    private var lastPokeAt: Date = .distantPast
    private var dozeStartedAt: Date? = nil
    private var workStudySecondsAccum: Int = 0
    private var recentTicketIds: [Int] = []
    private var diaryFlushCounter: Int = 0

    private init() {
        applyInitialExpression()
        setupInputMonitor()
        startMainLoop()
        updateClickThroughOptionWatcher()
    }

    var currentExpressionName: String {
        if isSleeping { return "睡觉" }
        if isDozing { return "打盹" }
        if let ov = overrideExpressionName { return ov }
        if isWoodFishActive { return "敲木鱼" }
        return baseExpressionName
    }

    var shouldShowOfficeDesk: Bool {
        if isSleeping || isDozing || isWoodFishActive || isPlayingMiniGame {
            return false
        }
        if overrideExpressionName != nil {
            return false
        }
        let s = store.settings
        if !s.keyboardSyncEnabled && !s.mouseSyncEnabled {
            return false
        }
        if focusPhase == .focusing || focusPhase == .paused {
            return s.officeInFocusMode
        }
        switch s.mode {
        case .work:
            return s.workUsesOfficeSync
        case .free:
            return s.officeInFreeMode
        case .study:
            return s.officeInStudyMode
        case .relax:
            return false
        }
    }

    var statusDisplayText: String {
        if isSleeping { return "睡眠中" }
        if focusPhase == .focusing { return "专注中" }
        if focusPhase == .paused { return "已暂停" }
        if focusPhase == .breaking { return "休息中" }
        if isWoodFishActive { return "敲木鱼" }
        return store.settings.mode.statusTitle
    }

    var isBusyInActivity: Bool {
        focusPhase != .idle || isPlayingMiniGame
    }

    // MARK: - Startup & Timers
    private func applyInitialExpression() {
        let hour = Calendar.current.component(.hour, from: Date())
        switch store.settings.mode {
        case .work:
            baseExpressionName = "收到"
        case .study:
            baseExpressionName = "背书包"
        case .relax:
            baseExpressionName = BaconCatalogs.relaxExpressions.randomElement() ?? "摸鱼"
        case .free:
            if hour >= 6 && hour <= 10 {
                baseExpressionName = "早安"
            } else if hour >= 11 && hour <= 13 {
                baseExpressionName = "干饭"
            } else if hour >= 23 || hour < 5 {
                baseExpressionName = "晚安3"
            } else {
                baseExpressionName = "来啦"
            }
        }
        showTransientBubble("本猪来陪你啦～", seconds: 3.5)
    }

    private func startMainLoop() {
        mainTimer?.invalidate()
        mainTimer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { [weak self] _ in
            Task { @MainActor in
                self?.onOneSecondTick()
            }
        }
    }

    private func onOneSecondTick() {
        let now = Date()

        // Update Accessibility trust status periodically
        let trusted = InputMonitor.isAccessibilityTrusted
        if trusted != isAccessibilityTrusted {
            isAccessibilityTrusted = trusted
        }

        // Diary companion tracking (when visible & not sleeping)
        if !isHidden && !isSleeping {
            diaryFlushCounter += 1
            if store.settings.mode == .relax {
                if diaryFlushCounter % 5 == 0 {
                    store.updateTodayDiary {
                        $0.companionSeconds += 5
                        $0.relaxSeconds += 5
                    }
                }
            } else if diaryFlushCounter % 5 == 0 {
                store.updateTodayDiary { $0.companionSeconds += 5 }
            }

            // Work/Study 30-min garden reward
            if store.settings.mode == .work || store.settings.mode == .study {
                workStudySecondsAccum += 1
                if workStudySecondsAccum >= 1800 {
                    workStudySecondsAccum = 0
                    store.rewardGardenWorkStudy()
                }
            }
        }

        // Focus timer countdown
        if focusPhase == .focusing || focusPhase == .breaking {
            if focusRemainingSeconds > 0 {
                focusRemainingSeconds -= 1
            }
            if focusRemainingSeconds <= 0 {
                if focusPhase == .focusing {
                    completeFocusSession()
                } else {
                    completeBreakSession()
                }
            }
        }

        // Auto-sleep check via macOS HID idle time
        checkAutoSleep(now: now)

        // Auto expression switch (Free & Relax modes)
        checkAutoExpression(now: now)

        // Proactive interaction scheduler
        checkProactiveInteraction(now: now)
    }

    private func checkAutoSleep(now: Date) {
        guard store.settings.autoSleepEnabled, !isHidden, !isBusyInActivity, !isWoodFishActive else {
            return
        }
        let idle = CGEventSource.secondsSinceLastEventType(.combinedSessionState, eventType: CGEventType(rawValue: ~0)!)
        let threshold = Double(max(1, min(180, store.settings.autoSleepMinutes))) * 60.0

        if isSleeping {
            return
        }
        if isDozing {
            if idle < 5.0 {
                isDozing = false
                dozeStartedAt = nil
            } else if let start = dozeStartedAt, now.timeIntervalSince(start) >= 20.0 {
                isDozing = false
                isSleeping = true
                dozeStartedAt = nil
                let hour = Calendar.current.component(.hour, from: now)
                if store.settings.lateNightSleepBubble && (hour >= 22 || hour < 6) {
                    showTransientBubble("晚安～", seconds: 6)
                }
            }
            return
        }
        if idle >= threshold {
            isDozing = true
            dozeStartedAt = now
            clearActiveBubble()
        }
    }

    private func checkAutoExpression(now: Date) {
        guard !isSleeping, !isDozing, !isBusyInActivity, !isWoodFishActive, !isSulking, overrideExpressionName == nil, activeProactiveRequest == nil else {
            return
        }
        let mode = store.settings.mode
        let shouldAuto = (mode == .free && store.settings.autoExpressionEnabled) || mode == .relax
        guard shouldAuto, now >= nextAutoExpressionAt else { return }

        let pool = assets.autoExpressions(for: mode)
        if let picked = pool.randomElement() {
            baseExpressionName = picked.name
        }
        let minSec = max(1, store.settings.autoExpressionMinSec)
        let maxSec = max(minSec, store.settings.autoExpressionMaxSec)
        let delta = mode == .relax ? Int.random(in: 18...35) : Int.random(in: minSec...maxSec)
        nextAutoExpressionAt = now.addingTimeInterval(TimeInterval(delta))
    }

    private func checkProactiveInteraction(now: Date) {
        guard store.settings.allowProactiveInteraction,
              !isHidden, !isSleeping, !isDozing, !isBusyInActivity, !isWoodFishActive,
              !isSulking, activeProactiveRequest == nil, now >= nextProactiveCheckAt else {
            return
        }
        // Schedule next check window (3 to 7 minutes)
        nextProactiveCheckAt = now.addingTimeInterval(TimeInterval(Int.random(in: 180...420)))

        let modeStr = store.settings.mode.rawValue
        let eligible = assets.proactiveRequests.filter { req in
            guard req.automatic != false else { return false }
            guard req.modes.contains(modeStr) else { return false }
            if let last = proactiveCooldowns[req.id] {
                let cd = Double(req.cooldownMinutes ?? 90) * 60.0
                if now.timeIntervalSince(last) < cd { return false }
            }
            return true
        }

        if let picked = eligible.randomElement() {
            triggerProactiveRequest(picked)
        }
    }

    func triggerProactiveRequest(_ req: ProactiveRequest) {
        activeProactiveRequest = req
        proactiveCooldowns[req.id] = Date()
        let timeout = Double(req.timeoutSeconds ?? 18)
        setTemporaryExpression(req.initial, seconds: timeout + 1)

        let actions = req.options.enumerated().map { idx, opt in
            BubbleAction(id: "proactive:\(idx)", title: opt.title, isPrimary: idx == 0)
        }
        presentBubble(text: req.caption, actions: actions, autoDismissAfter: timeout) { [weak self] in
            guard let self else { return }
            if self.activeProactiveRequest?.id == req.id {
                self.activeProactiveRequest = nil
                if let tc = req.timeoutCaption, !tc.isEmpty {
                    self.showTransientBubble(tc, seconds: 3.5)
                }
            }
        }
    }

    // MARK: - Input Monitoring & Office Desk Sync
    private func setupInputMonitor() {
        inputMonitor.onKeyDown = { [weak self] keyCode in
            Task { @MainActor in
                self?.handleKeyDown(keyCode)
            }
        }
        inputMonitor.onKeyUp = { [weak self] keyCode in
            Task { @MainActor in
                self?.handleKeyUp(keyCode)
            }
        }
        inputMonitor.onMouseClick = { [weak self] button in
            Task { @MainActor in
                self?.handleMouseClick(button: button)
            }
        }
        inputMonitor.onMouseUp = { [weak self] in
            Task { @MainActor in
                self?.handleMouseUp()
            }
        }
        inputMonitor.onMouseScroll = { [weak self] deltaY in
            Task { @MainActor in
                self?.handleMouseScroll(deltaY: deltaY)
            }
        }
        inputMonitor.onMouseMove = { [weak self] loc in
            Task { @MainActor in
                self?.handleMouseMove(loc)
            }
        }
        inputMonitor.start()
    }

    private func handleKeyDown(_ keyCode: UInt16) {
        guard store.settings.keyboardSyncEnabled else { return }
        if isDozing { isDozing = false; dozeStartedAt = nil }
        pressedKeyCodes.insert(keyCode)

        let cap = BaconCatalogs.keycap(for: keyCode)
        if cap.isLeftHand {
            leftHandKeyCode = keyCode
            leftHandPulse = true
            leftHandResetWork?.cancel()
            let work = DispatchWorkItem { [weak self] in
                self?.leftHandPulse = false
            }
            leftHandResetWork = work
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.14, execute: work)
        } else {
            rightHandOnMouse = false
            rightHandKeyCode = keyCode
            rightHandPulse = true
            rightHandResetWork?.cancel()
            let work = DispatchWorkItem { [weak self] in
                self?.rightHandPulse = false
            }
            rightHandResetWork = work
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.14, execute: work)
        }

        if store.settings.keyboardSoundEnabled {
            sound.playKeyboard(volume: store.settings.keyboardVolume)
        }
    }

    private func handleKeyUp(_ keyCode: UInt16) {
        guard store.settings.keyboardSyncEnabled else { return }
        pressedKeyCodes.remove(keyCode)
        sessionKeyboardCount += 1
        store.updateTodayDiary { $0.keyboardCount += 1 }
        bumpCombo()
    }

    private func handleMouseClick(button: Int) {
        guard store.settings.mouseSyncEnabled else { return }
        if isDozing { isDozing = false; dozeStartedAt = nil }
        mouseSpriteFrame = (button == 2) ? 2 : 1
        rightHandOnMouse = true
        sessionMouseCount += 1
        store.updateTodayDiary { $0.mouseCount += 1 }
        bumpCombo()

        if store.settings.mouseSoundEnabled {
            sound.playMouse(volume: store.settings.mouseVolume)
        }

        mouseResetWork?.cancel()
        let work = DispatchWorkItem { [weak self] in
            self?.mouseSpriteFrame = 0
        }
        mouseResetWork = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.16, execute: work)
    }

    private func handleMouseUp() {
        mouseSpriteFrame = 0
    }

    private func handleMouseScroll(deltaY: CGFloat) {
        guard store.settings.mouseSyncEnabled else { return }
        mouseSpriteFrame = deltaY > 0 ? 4 : 3
        rightHandOnMouse = true
        sessionMouseCount += 1
        store.updateTodayDiary { $0.mouseCount += 1 }
        bumpCombo()

        mouseResetWork?.cancel()
        let work = DispatchWorkItem { [weak self] in
            self?.mouseSpriteFrame = 0
        }
        mouseResetWork = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.18, execute: work)
    }

    private func handleMouseMove(_ screenPoint: NSPoint) {
        guard store.settings.mouseSyncEnabled, shouldShowOfficeDesk else { return }
        guard let screen = NSScreen.main else { return }
        let nx = (screenPoint.x / max(1, screen.frame.width)) * 2.0 - 1.0
        let ny = (screenPoint.y / max(1, screen.frame.height)) * 2.0 - 1.0
        mouseSwayX = max(-1, min(1, nx)) * 6.0
        mouseSwayY = max(-1, min(1, -ny)) * 4.0
    }

    private func bumpCombo() {
        guard store.settings.showComboCounter else {
            showComboPill = false
            return
        }
        comboCount += 1
        showComboPill = true
        comboHideWork?.cancel()
        let work = DispatchWorkItem { [weak self] in
            self?.showComboPill = false
            self?.comboCount = 0
        }
        comboHideWork = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.4, execute: work)
    }

    // MARK: - Pet Interactions
    func wakeUp() {
        guard isSleeping || isDozing else { return }
        isSleeping = false
        isDozing = false
        dozeStartedAt = nil
        bounceCounter += 1
        setTemporaryExpression("来啦", seconds: 3.5)
        showTransientBubble("本猪醒啦！继续陪你～", seconds: 3.0)
    }

    func pokePet() {
        if isSleeping || isDozing {
            wakeUp()
            return
        }
        if isWoodFishActive {
            tapWoodFish()
            return
        }
        bounceCounter += 1
        let now = Date()
        if now.timeIntervalSince(lastPokeAt) > 12 {
            pokeStreak = 0
        }
        lastPokeAt = now
        pokeStreak += 1

        if isSulking {
            presentBubble(
                text: "哼，不理你了",
                actions: [BubbleAction(id: "soothe", title: "哄哄培根", isPrimary: true)],
                autoDismissAfter: 12
            )
            return
        }

        switch pokeStreak {
        case 1:
            setTemporaryExpression("怎么了", seconds: 4)
            showTransientBubble("干嘛呀～", seconds: 3.5)
        case 2:
            setTemporaryExpression("怎么了", seconds: 4)
            showTransientBubble("你找本猪有事吗", seconds: 3.5)
        case 3:
            setTemporaryExpression("翻旧账", seconds: 5)
            showTransientBubble("又戳本猪，记在小本本上啦！", seconds: 4)
        case 4:
            setTemporaryExpression("掀桌子", seconds: 5)
            showTransientBubble("差不多得了！", seconds: 4)
        default:
            isSulking = true
            overrideClearWork?.cancel()
            overrideExpressionName = "背对"
            presentBubble(
                text: "哼，不理你了",
                actions: [BubbleAction(id: "soothe", title: "哄哄培根", isPrimary: true)],
                autoDismissAfter: 20
            )
        }
    }

    func hugPet() {
        if isSleeping || isDozing {
            wakeUp()
        }
        bounceCounter += 1
        if isSulking {
            soothePet()
            return
        }
        pokeStreak = 0
        let expr = BaconCatalogs.hugExpressions.randomElement() ?? "心"
        setTemporaryExpression(expr, seconds: 5)
        showTransientBubble("抱一下，今天也辛苦啦。", seconds: 4.5)
    }

    func soothePet() {
        isSulking = false
        pokeStreak = 0
        let expr = BaconCatalogs.hugExpressions.randomElement() ?? "喜欢"
        setTemporaryExpression(expr, seconds: 4.5)
        showTransientBubble("好啦，原谅你了", seconds: 4)
    }

    func handleHoverChanged(_ hovering: Bool) {
        isHoveringPet = hovering
        hoverObserveWork?.cancel()
        guard hovering, store.settings.allowHoverObservation,
              !isSleeping, !isDozing, !isBusyInActivity, !isWoodFishActive, !isSulking,
              activeBubble == nil else {
            return
        }
        let work = DispatchWorkItem { [weak self] in
            guard let self, self.isHoveringPet, self.activeBubble == nil, !self.isBusyInActivity else { return }
            if Int.random(in: 0..<100) < 35 {
                let expr = BaconCatalogs.observeExpressions.randomElement() ?? "望"
                self.setTemporaryExpression(expr, seconds: 3.5)
                let line = ["本猪偷偷看一眼。", "让本猪看看～", "你怎么还在看本猪？"].randomElement() ?? "让本猪看看～"
                self.showTransientBubble(line, seconds: 3.0)
            }
        }
        hoverObserveWork = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.5, execute: work)
    }

    func handleBubbleAction(_ actionId: String) {
        if actionId == "soothe" {
            soothePet()
            return
        }
        if actionId.hasPrefix("proactive:"), let req = activeProactiveRequest {
            let idxStr = String(actionId.dropFirst("proactive:".count))
            if let idx = Int(idxStr), idx >= 0, idx < req.options.count {
                let opt = req.options[idx]
                activeProactiveRequest = nil
                let expr = opt.expressions.randomElement() ?? req.initial
                let cap = opt.captions.randomElement() ?? "好呀，本猪陪着你！"
                let sec = Double(opt.seconds ?? 4)
                setTemporaryExpression(expr, seconds: min(sec, 10))
                showTransientBubble(cap, seconds: 4.5)
                if opt.rest == true {
                    enterRelaxMode()
                }
                return
            }
        }
        clearActiveBubble()
    }

    // MARK: - Wood Fish Mode
    func toggleWoodFish() {
        if isWoodFishActive {
            isWoodFishActive = false
            showTransientBubble("今天敲了 \(sessionWoodTaps) 下木鱼，心静啦～", seconds: 3.5)
        } else {
            if isSleeping || isDozing { wakeUp() }
            isWoodFishActive = true
            bounceCounter += 1
            showTransientBubble("点木鱼敲一下", seconds: 3.0)
        }
    }

    func tapWoodFish() {
        guard isWoodFishActive else { return }
        sessionWoodTaps += 1
        woodFloatToken += 1
        bounceCounter += 1
        store.updateTodayDiary { $0.woodTapCount += 1 }
        if store.settings.woodSoundEnabled {
            sound.playWoodTap()
        }
    }

    // MARK: - Mode & Expression Control
    func setMode(_ mode: CompanionMode) {
        if isSleeping || isDozing { wakeUp() }
        if mode == .relax && store.settings.mode != .relax {
            store.settings.previousModeBeforeRelax = store.settings.mode
        }
        store.settings.mode = mode
        store.saveSettings()
        overrideExpressionName = nil
        isSulking = false

        switch mode {
        case .free:
            baseExpressionName = "来啦"
            showTransientBubble("自由陪伴模式，本猪随时待命！", seconds: 3)
        case .work:
            baseExpressionName = "收到"
            showTransientBubble("工作陪伴开始！本猪陪你一起敲键盘。", seconds: 3)
        case .study:
            baseExpressionName = "背书包"
            showTransientBubble("背上小书包，一起认真学习吧！", seconds: 3)
        case .relax:
            baseExpressionName = BaconCatalogs.relaxExpressions.randomElement() ?? "摸鱼"
            showTransientBubble("光明正大摸鱼时间到！", seconds: 3)
            nextAutoExpressionAt = Date().addingTimeInterval(20)
        }
        onSettingsVisualChanged?()
    }

    func enterRelaxMode() {
        setMode(.relax)
    }

    func toggleRelaxMode() {
        if store.settings.mode == .relax {
            returnFromRelaxMode()
        } else {
            enterRelaxMode()
        }
    }

    func returnFromRelaxMode() {
        let prev = store.settings.previousModeBeforeRelax
        setMode(prev == .relax ? .free : prev)
    }

    func selectManualExpression(_ name: String) {
        if isBusyInActivity {
            showTransientBubble("请先结束专注或游戏，再切换表情。", seconds: 3.5)
            return
        }
        if isSleeping || isDozing { wakeUp() }
        if isWoodFishActive { isWoodFishActive = false }
        if store.settings.mode == .work {
            store.settings.workUsesOfficeSync = false
            store.saveSettings()
        }
        isSulking = false
        overrideExpressionName = nil
        baseExpressionName = name
        bounceCounter += 1
        onSettingsVisualChanged?()
    }

    func setWorkOfficeSync(_ enabled: Bool) {
        store.settings.mode = .work
        store.settings.workUsesOfficeSync = enabled
        store.saveSettings()
        overrideExpressionName = nil
        onSettingsVisualChanged?()
    }

    func setTemporaryExpression(_ name: String, seconds: TimeInterval) {
        overrideClearWork?.cancel()
        overrideExpressionName = name
        let work = DispatchWorkItem { [weak self] in
            self?.overrideExpressionName = nil
        }
        overrideClearWork = work
        DispatchQueue.main.asyncAfter(deadline: .now() + seconds, execute: work)
    }

    func showTransientBubble(_ text: String, seconds: TimeInterval = 4.0) {
        presentBubble(text: text, actions: [], autoDismissAfter: seconds)
    }

    func presentBubble(text: String, actions: [BubbleAction], autoDismissAfter: TimeInterval? = nil, onTimeout: (() -> Void)? = nil) {
        guard store.settings.showInteractionBubblesAndWoodCount || !actions.isEmpty else { return }
        bubbleClearWork?.cancel()
        let bubble = ActiveBubble(id: UUID(), text: text, actions: actions)
        activeBubble = bubble
        if let delay = autoDismissAfter {
            let work = DispatchWorkItem { [weak self] in
                guard let self, self.activeBubble?.id == bubble.id else { return }
                self.activeBubble = nil
                onTimeout?()
            }
            bubbleClearWork = work
            DispatchQueue.main.asyncAfter(deadline: .now() + delay, execute: work)
        }
    }

    func clearActiveBubble() {
        bubbleClearWork?.cancel()
        activeBubble = nil
        activeProactiveRequest = nil
    }

    // MARK: - Focus Timer & Commemorative Ticket Generation
    func startFocus(task: String, focusMinutes: Int, breakMinutes: Int, showDesktopCountdown: Bool, soundEnabled: Bool) {
        if isSleeping || isDozing { wakeUp() }
        if isWoodFishActive { isWoodFishActive = false }

        let cleanTask = task.trimmingCharacters(in: .whitespacesAndNewlines)
        focusTask = cleanTask.isEmpty ? "完成一次专注" : cleanTask
        focusTotalMinutes = max(1, min(180, focusMinutes))
        breakTotalMinutes = max(0, min(60, breakMinutes))
        focusRemainingSeconds = focusTotalMinutes * 60
        focusShowDesktopCountdown = showDesktopCountdown
        focusSoundEnabled = soundEnabled
        focusPhase = .focusing

        store.settings.defaultFocusMinutes = focusTotalMinutes
        store.settings.defaultBreakMinutes = breakTotalMinutes
        store.settings.showFocusDesktopCountdown = showDesktopCountdown
        store.settings.focusCompleteSoundEnabled = soundEnabled
        store.saveSettings()

        baseExpressionName = "努力学习"
        overrideExpressionName = nil
        showTransientBubble("专注开始！本猪安静陪着你～", seconds: 3.5)
        onSettingsVisualChanged?()
    }

    func toggleFocusPause() {
        switch focusPhase {
        case .focusing:
            focusPhase = .paused
            showTransientBubble("已暂停，回来继续加油！", seconds: 3)
        case .paused:
            focusPhase = .focusing
            showTransientBubble("继续专注！", seconds: 2.5)
        default:
            break
        }
    }

    func endFocusEarly() {
        guard focusPhase != .idle else { return }
        focusPhase = .idle
        focusRemainingSeconds = 0
        setTemporaryExpression("放松", seconds: 4)
        showTransientBubble("辛苦啦！下次小猪再陪你专注！", seconds: 4)
        onSettingsVisualChanged?()
    }

    private func completeFocusSession() {
        if focusSoundEnabled {
            sound.playFocusComplete()
        }

        // Update diary & garden
        store.updateTodayDiary {
            $0.focusCompletedCount += 1
            $0.focusMinutes += focusTotalMinutes
        }
        store.rewardGardenFocus()

        // Pick ticket style & expression & quote
        let style = BaconCatalogs.pickRandomTicket(recentIds: recentTicketIds)
        recentTicketIds.append(style.id)
        if recentTicketIds.count > 8 { recentTicketIds.removeFirst() }

        let celeb = BaconCatalogs.focusCelebrationEntries.randomElement() ?? ("欢呼", ["今天的掌声，全部送给你！"])
        let quote: String
        if style.rarity == .hidden {
            quote = BaconCatalogs.rainbowSecretQuotes.randomElement() ?? "偷偷把今天的彩虹留给你。"
        } else {
            quote = celeb.quotes.randomElement() ?? "今天的掌声，全部送给你！"
        }

        let now = Date()
        let cardId = UUID().uuidString
        let fileName = "card-\(DateFormatting.exportStampFormatter.string(from: now))-\(cardId.prefix(6)).png"
        let record = FocusCardRecord(
            id: cardId,
            task: focusTask,
            focusMinutes: focusTotalMinutes,
            completedAt: now,
            ticketStyleId: style.id,
            ticketName: style.name,
            rarity: style.rarity,
            expressionName: celeb.expression,
            quote: quote,
            imageFileName: fileName
        )

        if let pngData = FocusTicketRenderer.renderPNG(record: record) {
            store.addFocusCard(record, pngData: pngData)
            latestGeneratedCard = record
            onShowFocusRewardCard?(record)
        }

        setTemporaryExpression(celeb.expression, seconds: 6)
        if style.rarity == .hidden {
            showTransientBubble("抽到彩虹隐藏款啦！", seconds: 6)
        } else {
            showTransientBubble("专注完成，辛苦啦！", seconds: 5)
        }

        // Transition to break if configured
        if breakTotalMinutes > 0 {
            focusPhase = .breaking
            focusRemainingSeconds = breakTotalMinutes * 60
            store.updateTodayDiary { $0.breakCount += 1 }
        } else {
            focusPhase = .idle
            focusRemainingSeconds = 0
        }
        onSettingsVisualChanged?()
    }

    private func completeBreakSession() {
        focusPhase = .idle
        focusRemainingSeconds = 0
        setTemporaryExpression("来啦", seconds: 4)
        showTransientBubble("休息结束啦，随时开始下一轮！", seconds: 4)
        onSettingsVisualChanged?()
    }

    func formattedFocusClock() -> String {
        let m = focusRemainingSeconds / 60
        let s = focusRemainingSeconds % 60
        return String(format: "%02d:%02d", m, s)
    }

    // MARK: - Settings Mutators
    func setPetSize(_ preset: PetSizePreset) {
        store.settings.petSize = preset
        store.saveSettings()
        onSettingsVisualChanged?()
    }

    func setAlwaysOnTop(_ value: Bool) {
        store.settings.alwaysOnTop = value
        store.saveSettings()
        onSettingsVisualChanged?()
    }

    func setClickThrough(_ value: Bool) {
        store.settings.clickThrough = value
        store.saveSettings()
        if !value {
            isClickThroughTemporarilySuspended = false
        }
        updateClickThroughOptionWatcher()
        onSettingsVisualChanged?()
        if value {
            presentBubble(
                text: "已开启鼠标穿透！按住 ⌥(Option) 键即可右键或拖动培根，也可点顶部菜单栏「取消鼠标穿透」～",
                actions: [],
                autoDismissAfter: 6.5
            )
        } else {
            showTransientBubble("已取消鼠标穿透，可以正常右键和互动啦！", seconds: 3.5)
        }
    }

    var effectiveIgnoresMouseEvents: Bool {
        store.settings.clickThrough && !isClickThroughTemporarilySuspended
    }

    private func updateClickThroughOptionWatcher() {
        clickThroughOptionTimer?.invalidate()
        clickThroughOptionTimer = nil
        guard store.settings.clickThrough else {
            if isClickThroughTemporarilySuspended {
                isClickThroughTemporarilySuspended = false
                onSettingsVisualChanged?()
            }
            return
        }
        clickThroughOptionTimer = Timer.scheduledTimer(withTimeInterval: 0.1, repeats: true) { [weak self] _ in
            Task { @MainActor in
                guard let self, self.store.settings.clickThrough else { return }
                let optionHeld = CGEventSource.flagsState(.combinedSessionState).contains(.maskAlternate)
                if optionHeld != self.isClickThroughTemporarilySuspended {
                    self.isClickThroughTemporarilySuspended = optionHeld
                    self.onSettingsVisualChanged?()
                }
            }
        }
    }

    func setOfficeTheme(_ theme: OfficeTheme) {
        store.settings.officeTheme = theme
        store.saveSettings()
        onSettingsVisualChanged?()
    }

    func setOfficeFace(_ face: OfficeFaceStyle) {
        store.settings.officeFace = face
        store.saveSettings()
        onSettingsVisualChanged?()
    }

    func toggleHidden() {
        isHidden.toggle()
        onToggleHide?(isHidden)
    }

    func summonPet() {
        isHidden = false
        onToggleHide?(false)
        if store.settings.clickThrough {
            setClickThrough(false)
        }
        if isSleeping || isDozing { wakeUp() }
        bounceCounter += 1
    }
}
