import AppKit
import SwiftUI

struct GardenView: View {
    @ObservedObject var controller: PetController
    @ObservedObject var store = DataStore.shared

    @State private var selectedSeed: GardenSeedType = .spring
    @State private var now = Date()
    @State private var showResowConfirm = false

    private let ticker = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

    private var cooldownRemaining: TimeInterval {
        store.waterCooldownRemaining(now: now)
    }

    private var activeSeed: GardenSeedType? {
        store.garden.activeSeed
    }

    var body: some View {
        VStack(spacing: 16) {
            // Header
            HStack {
                VStack(alignment: .leading, spacing: 3) {
                    Text("培根的小花园")
                        .font(.system(size: 19, weight: .bold))
                        .foregroundColor(BaconThemeUI.textPrimary)
                    Text("完成一次专注 +20｜有效工作或学习每满 30 分钟 +5")
                        .font(.system(size: 12))
                        .foregroundColor(BaconThemeUI.textSecondary)
                }
                Spacer()
                Text("已收获 \(store.garden.totalHarvested) 朵")
                    .font(.system(size: 12.5, weight: .semibold))
                    .foregroundColor(BaconThemeUI.accentDeep)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    .background(Capsule().fill(BaconThemeUI.surface))
            }

            // Pot Artwork Card
            VStack(spacing: 10) {
                let displaySeed = activeSeed ?? selectedSeed
                let displayStage = activeSeed == nil ? 0 : store.garden.stageIndex

                if let img = controller.assets.gardenImage(seed: displaySeed, stage: displayStage) {
                    Image(nsImage: img)
                        .resizable()
                        .interpolation(.high)
                        .aspectRatio(contentMode: .fit)
                        .frame(width: 190, height: 220)
                }

                // Progress & Stage Text
                if let seed = activeSeed {
                    VStack(spacing: 6) {
                        HStack {
                            Text("\(seed.title) · \(store.garden.stageName)\(store.garden.harvestedCurrent ? " · 已收下" : "")")
                                .font(.system(size: 14, weight: .semibold))
                                .foregroundColor(BaconThemeUI.textPrimary)
                            Spacer()
                            Text("\(store.garden.progress)/100")
                                .font(.system(size: 13, weight: .bold, design: .monospaced))
                                .foregroundColor(BaconThemeUI.accentDeep)
                        }

                        ProgressView(value: Double(store.garden.progress), total: 100)
                            .tint(BaconThemeUI.accentDeep)

                        if let recent = store.garden.recentRewardText, !recent.isEmpty {
                            Text(recent)
                                .font(.system(size: 12))
                                .foregroundColor(BaconThemeUI.textSecondary)
                        }
                    }
                    .padding(.horizontal, 16)
                } else {
                    Text("待播种 · 0/100（选好种子后点「播种」）")
                        .font(.system(size: 13))
                        .foregroundColor(BaconThemeUI.textSecondary)
                }
            }
            .padding(.vertical, 14)
            .frame(maxWidth: .infinity)
            .background(
                RoundedRectangle(cornerRadius: 18)
                    .fill(BaconThemeUI.card)
                    .overlay(RoundedRectangle(cornerRadius: 18).stroke(BaconThemeUI.border, lineWidth: 1))
            )

            // Seed selection cards
            HStack(spacing: 10) {
                ForEach(GardenSeedType.allCases) { seed in
                    let isSelected = (activeSeed ?? selectedSeed) == seed
                    Button {
                        selectedSeed = seed
                    } label: {
                        HStack(spacing: 8) {
                            if let thumb = controller.assets.gardenImage(seed: seed, stage: 5) {
                                Image(nsImage: thumb)
                                    .resizable()
                                    .aspectRatio(contentMode: .fit)
                                    .frame(width: 34, height: 40)
                            }
                            VStack(alignment: .leading, spacing: 2) {
                                Text(seed.title)
                                    .font(.system(size: 13, weight: .semibold))
                                    .foregroundColor(BaconThemeUI.textPrimary)
                                Text(seed == .spring ? "温柔粉嫩小花" : "元气小太阳花")
                                    .font(.system(size: 11))
                                    .foregroundColor(BaconThemeUI.textSecondary)
                            }
                            Spacer()
                        }
                        .padding(10)
                        .background(
                            RoundedRectangle(cornerRadius: 12)
                                .fill(selectedSeed == seed ? BaconThemeUI.surface : BaconThemeUI.card)
                                .overlay(
                                    RoundedRectangle(cornerRadius: 12)
                                        .stroke(isSelected ? BaconThemeUI.accentDeep : BaconThemeUI.border, lineWidth: isSelected ? 1.8 : 1)
                                )
                        )
                    }
                    .buttonStyle(.plain)
                }
            }

            // Action Buttons
            HStack(spacing: 10) {
                if activeSeed == nil {
                    Button("播种") {
                        store.sowSeed(selectedSeed)
                        controller.setTemporaryExpression("花花", seconds: 4)
                        controller.showTransientBubble("种下啦，给它浇一点水吧。", seconds: 3.5)
                    }
                    .buttonStyle(BaconPillButtonStyle(isPrimary: true))
                } else if store.garden.harvestedCurrent {
                    Button("再种一盆") {
                        store.sowSeed(selectedSeed)
                        controller.showTransientBubble("新的一盆花种好啦！", seconds: 3)
                    }
                    .buttonStyle(BaconPillButtonStyle(isPrimary: true))
                } else if store.garden.progress >= 100 {
                    Button("收下花花") {
                        if store.harvestGarden() {
                            controller.setTemporaryExpression("送花", seconds: 5)
                            controller.showTransientBubble("这朵小猪花送给你。", seconds: 4.5)
                        }
                    }
                    .buttonStyle(BaconPillButtonStyle(isPrimary: true))
                } else {
                    if cooldownRemaining > 0 {
                        let mins = Int(cooldownRemaining) / 60
                        let secs = Int(cooldownRemaining) % 60
                        Button("\(mins)分\(secs)秒后可浇水") {}
                            .buttonStyle(BaconPillButtonStyle(isPrimary: false))
                            .disabled(true)
                    } else {
                        Button("浇水 (+10)") {
                            if store.waterGarden(now: now) {
                                if store.garden.stageIndex == 4 {
                                    controller.showTransientBubble("诶，好像有东西在盆后面。", seconds: 4)
                                } else {
                                    controller.showTransientBubble("咕噜咕噜，喝饱啦！", seconds: 3.5)
                                }
                            }
                        }
                        .buttonStyle(BaconPillButtonStyle(isPrimary: true))
                    }

                    Button("换种重播") {
                        showResowConfirm = true
                    }
                    .buttonStyle(BaconPillButtonStyle(isPrimary: false))
                }
            }

            Text("浇水间隔 10 分钟，完成专注也能让花长大。")
                .font(.system(size: 11.5))
                .foregroundColor(BaconThemeUI.textSecondary)
        }
        .padding(22)
        .frame(width: 470, height: 540)
        .background(BaconThemeUI.canvas)
        .onReceive(ticker) { t in
            now = t
        }
        .onAppear {
            if let s = store.garden.activeSeed {
                selectedSeed = s
            }
        }
        .alert("换种重播", isPresented: $showResowConfirm) {
            Button("取消", role: .cancel) {}
            Button("确定换种", role: .destructive) {
                store.sowSeed(selectedSeed)
            }
        } message: {
            Text("换种会把这盆花的成长值清零。确定换种？")
        }
    }
}
