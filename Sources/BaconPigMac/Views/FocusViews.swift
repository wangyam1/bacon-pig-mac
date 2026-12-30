import AppKit
import SwiftUI

// MARK: - Focus Setup Window
struct FocusSetupView: View {
    @ObservedObject var controller: PetController
    let onClose: () -> Void

    @State private var taskText: String = ""
    @State private var focusMinutes: Int = 25
    @State private var breakMinutes: Int = 5
    @State private var showDesktopCountdown: Bool = true
    @State private var soundEnabled: Bool = true

    private let focusPresets = [15, 25, 45, 60]
    private let breakPresets = [0, 5, 10, 15]

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            // Header
            HStack(spacing: 12) {
                if let img = controller.assets.expressionImage(named: "努力学习") {
                    Image(nsImage: img)
                        .resizable()
                        .aspectRatio(contentMode: .fit)
                        .frame(width: 52, height: 52)
                }
                VStack(alignment: .leading, spacing: 3) {
                    Text("专注陪伴")
                        .font(.system(size: 19, weight: .bold))
                        .foregroundColor(BaconThemeUI.textPrimary)
                    Text("完成后培根会送你一张专属纪念票，并给小花园 +20 成长值。")
                        .font(.system(size: 12.5))
                        .foregroundColor(BaconThemeUI.textSecondary)
                }
                Spacer()
            }

            // Active status banner if already focusing
            if controller.focusPhase != .idle {
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("当前正在专注：\(controller.focusTask)")
                            .font(.system(size: 13.5, weight: .semibold))
                            .foregroundColor(BaconThemeUI.textPrimary)
                        Text("剩余 \(controller.formattedFocusClock())")
                            .font(.system(size: 22, weight: .bold, design: .monospaced))
                            .foregroundColor(BaconThemeUI.accentDeep)
                    }
                    Spacer()
                    if controller.focusPhase == .focusing || controller.focusPhase == .paused {
                        Button(controller.focusPhase == .paused ? "继续" : "暂停") {
                            controller.toggleFocusPause()
                        }
                        .buttonStyle(BaconPillButtonStyle(isPrimary: false))
                    }
                    Button("提前结束") {
                        controller.endFocusEarly()
                    }
                    .buttonStyle(BaconPillButtonStyle(isPrimary: false))
                }
                .padding(14)
                .background(RoundedRectangle(cornerRadius: 14).fill(BaconThemeUI.surface))
            }

            // Task Input
            VStack(alignment: .leading, spacing: 6) {
                Text("本次任务")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundColor(BaconThemeUI.textPrimary)
                TextField("写下想完成的事", text: $taskText)
                    .textFieldStyle(.plain)
                    .font(.system(size: 14))
                    .padding(10)
                    .background(
                        RoundedRectangle(cornerRadius: 10)
                            .fill(BaconThemeUI.card)
                            .overlay(RoundedRectangle(cornerRadius: 10).stroke(BaconThemeUI.border, lineWidth: 1))
                    )
            }

            // Focus Duration
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text("专注时长")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundColor(BaconThemeUI.textPrimary)
                    Spacer()
                    Stepper(value: $focusMinutes, in: 1...180) {
                        Text("\(focusMinutes) 分")
                            .font(.system(size: 14, weight: .bold, design: .monospaced))
                            .foregroundColor(BaconThemeUI.accentDeep)
                    }
                }
                HStack(spacing: 8) {
                    ForEach(focusPresets, id: \.self) { m in
                        Button("\(m) 分钟") {
                            focusMinutes = m
                        }
                        .buttonStyle(BaconPillButtonStyle(isPrimary: focusMinutes == m, compact: true))
                    }
                    Spacer()
                }
            }

            // Break Duration
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text("休息时长")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundColor(BaconThemeUI.textPrimary)
                    Spacer()
                    Stepper(value: $breakMinutes, in: 0...60) {
                        Text("\(breakMinutes) 分")
                            .font(.system(size: 14, weight: .bold, design: .monospaced))
                            .foregroundColor(BaconThemeUI.textSecondary)
                    }
                }
                HStack(spacing: 8) {
                    ForEach(breakPresets, id: \.self) { m in
                        Button(m == 0 ? "不休息" : "\(m) 分钟") {
                            breakMinutes = m
                        }
                        .buttonStyle(BaconPillButtonStyle(isPrimary: breakMinutes == m, compact: true))
                    }
                    Spacer()
                }
            }

            // Options
            VStack(alignment: .leading, spacing: 8) {
                Toggle("桌面显示倒计时", isOn: $showDesktopCountdown)
                    .toggleStyle(.checkbox)
                HStack {
                    Toggle("完成提示音", isOn: $soundEnabled)
                        .toggleStyle(.checkbox)
                    Spacer()
                    Button("试听") {
                        SoundManager.shared.playFocusComplete()
                    }
                    .buttonStyle(BaconPillButtonStyle(isPrimary: false, compact: true))
                }
            }
            .font(.system(size: 13))
            .foregroundColor(BaconThemeUI.textPrimary)

            Spacer(minLength: 4)

            // Footer Actions
            HStack {
                Button("专注纪念卡册") {
                    controller.onOpenFocusAlbum?()
                }
                .buttonStyle(BaconPillButtonStyle(isPrimary: false))

                Spacer()

                Button("关闭") { onClose() }
                    .buttonStyle(BaconPillButtonStyle(isPrimary: false))

                Button("开始专注") {
                    controller.startFocus(
                        task: taskText,
                        focusMinutes: focusMinutes,
                        breakMinutes: breakMinutes,
                        showDesktopCountdown: showDesktopCountdown,
                        soundEnabled: soundEnabled
                    )
                    onClose()
                }
                .buttonStyle(BaconPillButtonStyle(isPrimary: true))
            }
        }
        .padding(22)
        .frame(width: 440, height: 470)
        .background(BaconThemeUI.canvas)
        .onAppear {
            let s = controller.store.settings
            focusMinutes = s.defaultFocusMinutes
            breakMinutes = s.defaultBreakMinutes
            showDesktopCountdown = s.showFocusDesktopCountdown
            soundEnabled = s.focusCompleteSoundEnabled
        }
    }
}

// MARK: - Focus Reward Modal
struct FocusRewardView: View {
    let record: FocusCardRecord
    let onOpenAlbum: () -> Void
    let onClose: () -> Void

    @State private var savedHint = false

    private var renderedImage: NSImage? {
        let url = DataStore.shared.focusCardImageURL(for: record)
        if let img = NSImage(contentsOf: url) { return img }
        return FocusTicketRenderer.renderImage(record: record)
    }

    var body: some View {
        VStack(spacing: 14) {
            VStack(spacing: 4) {
                Text(record.rarity == .hidden ? "获得专注纪念卡 · 彩虹隐藏款" : "获得专注纪念卡")
                    .font(.system(size: 18, weight: .bold))
                    .foregroundColor(record.rarity == .hidden ? Color(hex: "#B86B22") : BaconThemeUI.textPrimary)

                Text("\(record.ticketName) · \(record.rarity.rawValue)  ·  已收藏至纪念卡册")
                    .font(.system(size: 12.5))
                    .foregroundColor(BaconThemeUI.textSecondary)
            }

            if let img = renderedImage {
                Image(nsImage: img)
                    .resizable()
                    .interpolation(.high)
                    .aspectRatio(contentMode: .fit)
                    .frame(maxHeight: 430)
                    .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                    .shadow(color: .black.opacity(0.14), radius: 12, y: 5)
            }

            HStack(spacing: 10) {
                Button(savedHint ? "已保存，再存一份" : "保存纪念卡") {
                    FocusTicketRenderer.exportPNGDialog(for: record)
                    savedHint = true
                }
                .buttonStyle(BaconPillButtonStyle(isPrimary: true))

                Button("查看卡册") {
                    onOpenAlbum()
                }
                .buttonStyle(BaconPillButtonStyle(isPrimary: false))

                Button("关闭") {
                    onClose()
                }
                .buttonStyle(BaconPillButtonStyle(isPrimary: false))
            }
        }
        .padding(22)
        .frame(width: 420, height: 590)
        .background(BaconThemeUI.canvas)
    }
}

// MARK: - Focus Commemorative Card Album
struct FocusAlbumView: View {
    @ObservedObject var store = DataStore.shared
    @State private var selectedMonth: String = "ALL"
    @State private var selectedRarity: String = "ALL"
    @State private var selectedCardId: String? = nil
    @State private var zoomingCard: FocusCardRecord? = nil

    private var availableMonths: [String] {
        Array(Set(store.focusCards.map(\.monthKey))).sorted(by: >)
    }

    private var filteredCards: [FocusCardRecord] {
        store.focusCards.filter { card in
            let okMonth = (selectedMonth == "ALL") || (card.monthKey == selectedMonth)
            let okRarity = (selectedRarity == "ALL") || (card.rarity.rawValue == selectedRarity)
            return okMonth && okRarity
        }
    }

    private var selectedCard: FocusCardRecord? {
        if let id = selectedCardId, let found = filteredCards.first(where: { $0.id == id }) {
            return found
        }
        return filteredCards.first
    }

    private var uniqueStyleCount: Int {
        Set(store.focusCards.map(\.ticketStyleId)).count
    }

    private var hiddenCount: Int {
        store.focusCards.filter { $0.rarity == .hidden }.count
    }

    var body: some View {
        ZStack {
            VStack(spacing: 0) {
                // Top bar
                HStack(spacing: 12) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("专注纪念卡册")
                            .font(.system(size: 18, weight: .bold))
                            .foregroundColor(BaconThemeUI.textPrimary)
                        Text("已收藏 \(store.focusCards.count) 张  ·  \(uniqueStyleCount) 种配色  ·  彩虹隐藏款 \(hiddenCount) 张")
                            .font(.system(size: 12))
                            .foregroundColor(BaconThemeUI.textSecondary)
                    }
                    Spacer()

                    Picker("月份", selection: $selectedMonth) {
                        Text("全部月份").tag("ALL")
                        ForEach(availableMonths, id: \.self) { m in
                            Text(m).tag(m)
                        }
                    }
                    .frame(width: 125)

                    Picker("款式", selection: $selectedRarity) {
                        Text("全部").tag("ALL")
                        ForEach(TicketRarity.allCases) { r in
                            Text(r.rawValue).tag(r.rawValue)
                        }
                    }
                    .frame(width: 105)
                }
                .padding(.horizontal, 20)
                .padding(.vertical, 14)
                .background(BaconThemeUI.surface)

                Divider()

                if store.focusCards.isEmpty {
                    VStack(spacing: 14) {
                        if let img = AssetManager.shared.expressionImage(named: "花花") {
                            Image(nsImage: img)
                                .resizable()
                                .aspectRatio(contentMode: .fit)
                                .frame(width: 120, height: 120)
                        }
                        Text("完成一次专注，就能收藏属于你的第一张纪念卡。")
                            .font(.system(size: 14))
                            .foregroundColor(BaconThemeUI.textSecondary)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else if filteredCards.isEmpty {
                    VStack(spacing: 10) {
                        Text("这个筛选范围内还没有收藏。")
                            .font(.system(size: 14))
                            .foregroundColor(BaconThemeUI.textSecondary)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else {
                    HStack(spacing: 0) {
                        // Left grid
                        ScrollView {
                            LazyVGrid(columns: [GridItem(.adaptive(minimum: 128), spacing: 14)], spacing: 14) {
                                ForEach(filteredCards) { card in
                                    albumGridCell(card)
                                }
                            }
                            .padding(18)
                        }
                        .frame(maxWidth: .infinity)

                        Divider()

                        // Right detail inspector
                        if let card = selectedCard {
                            inspectorView(card)
                                .frame(width: 280)
                                .background(BaconThemeUI.card)
                        }
                    }
                }
            }
            .background(BaconThemeUI.canvas)

            // Full-resolution overlay when zoomed
            if let zoomed = zoomingCard {
                ZStack {
                    Color.black.opacity(0.65)
                        .ignoresSafeArea()
                        .onTapGesture { zoomingCard = nil }

                    VStack(spacing: 14) {
                        if let img = loadCardImage(zoomed) {
                            Image(nsImage: img)
                                .resizable()
                                .interpolation(.high)
                                .aspectRatio(contentMode: .fit)
                                .frame(maxHeight: 540)
                                .clipShape(RoundedRectangle(cornerRadius: 14))
                                .shadow(radius: 18)
                        }
                        HStack(spacing: 12) {
                            Button("保存图片") {
                                FocusTicketRenderer.exportPNGDialog(for: zoomed)
                            }
                            .buttonStyle(BaconPillButtonStyle(isPrimary: true))
                            Button("返回卡册") {
                                zoomingCard = nil
                            }
                            .buttonStyle(BaconPillButtonStyle(isPrimary: false))
                        }
                    }
                    .padding(24)
                }
            }
        }
        .frame(minWidth: 780, minHeight: 580)
    }

    private func loadCardImage(_ card: FocusCardRecord) -> NSImage? {
        let url = store.focusCardImageURL(for: card)
        if let img = NSImage(contentsOf: url) { return img }
        return FocusTicketRenderer.renderImage(record: card)
    }

    @ViewBuilder
    private func albumGridCell(_ card: FocusCardRecord) -> some View {
        let isSel = selectedCard?.id == card.id
        VStack(spacing: 6) {
            if let img = loadCardImage(card) {
                Image(nsImage: img)
                    .resizable()
                    .interpolation(.high)
                    .aspectRatio(contentMode: .fit)
                    .frame(height: 180)
                    .clipShape(RoundedRectangle(cornerRadius: 10))
            }
            Text(card.task)
                .font(.system(size: 12, weight: .semibold))
                .foregroundColor(BaconThemeUI.textPrimary)
                .lineLimit(1)
            Text("\(card.ticketName) · \(card.focusMinutes)分")
                .font(.system(size: 11))
                .foregroundColor(BaconThemeUI.textSecondary)
                .lineLimit(1)
        }
        .padding(8)
        .background(
            RoundedRectangle(cornerRadius: 14)
                .fill(isSel ? BaconThemeUI.surface : BaconThemeUI.card)
                .overlay(
                    RoundedRectangle(cornerRadius: 14)
                        .stroke(isSel ? BaconThemeUI.accentDeep : BaconThemeUI.border, lineWidth: isSel ? 2 : 1)
                )
        )
        .onTapGesture {
            selectedCardId = card.id
        }
    }

    @ViewBuilder
    private func inspectorView(_ card: FocusCardRecord) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                if let img = loadCardImage(card) {
                    VStack(spacing: 6) {
                        Image(nsImage: img)
                            .resizable()
                            .interpolation(.high)
                            .aspectRatio(contentMode: .fit)
                            .frame(maxHeight: 280)
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                            .shadow(color: .black.opacity(0.1), radius: 8, y: 3)
                            .onTapGesture { zoomingCard = card }

                        Text("点击票面查看原图")
                            .font(.system(size: 11))
                            .foregroundColor(BaconThemeUI.textSecondary)
                    }
                    .frame(maxWidth: .infinity)
                }

                Divider()

                metaRow("专注任务", card.task)
                metaRow("专注时长", "\(card.focusMinutes) 分钟")
                metaRow("获得时间", DateFormatting.fullTimestampFormatter.string(from: card.completedAt))
                metaRow("纪念卡款式", "\(card.ticketName) · \(card.rarity.rawValue)")
                metaRow("培根表情", card.expressionName)

                HStack(spacing: 8) {
                    Button("保存图片") {
                        FocusTicketRenderer.exportPNGDialog(for: card)
                    }
                    .buttonStyle(BaconPillButtonStyle(isPrimary: true))
                    .frame(maxWidth: .infinity)
                }
                .padding(.top, 4)
            }
            .padding(18)
        }
    }

    private func metaRow(_ label: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(label)
                .font(.system(size: 11))
                .foregroundColor(BaconThemeUI.textSecondary)
            Text(value)
                .font(.system(size: 13.5, weight: .medium))
                .foregroundColor(BaconThemeUI.textPrimary)
        }
    }
}
