import AppKit
import SwiftUI

enum PlaygroundTab: String, CaseIterable, Identifiable {
    case rps = "rps"
    case milkTea = "milktea"
    case blindBox = "blindbox"

    var id: String { rawValue }

    var title: String {
        switch self {
        case .rps: return "人猪猜拳"
        case .milkTea: return "培根奶茶点单"
        case .blindBox: return "培根盲盒"
        }
    }
}

struct PlaygroundView: View {
    @ObservedObject var controller: PetController
    @State var selectedTab: PlaygroundTab

    var body: some View {
        VStack(spacing: 0) {
            // Top segmented header
            HStack(spacing: 8) {
                ForEach(PlaygroundTab.allCases) { tab in
                    Button(tab.title) {
                        selectedTab = tab
                    }
                    .buttonStyle(BaconPillButtonStyle(isPrimary: selectedTab == tab, compact: true))
                }
                Spacer()
                Button(controller.isWoodFishActive ? "停止敲木鱼" : "敲木鱼") {
                    controller.toggleWoodFish()
                }
                .buttonStyle(BaconPillButtonStyle(isPrimary: controller.isWoodFishActive, compact: true))
            }
            .padding(.horizontal, 18)
            .padding(.vertical, 12)
            .background(BaconThemeUI.surface)

            Divider()

            Group {
                switch selectedTab {
                case .rps:
                    RPSGameView(controller: controller)
                case .milkTea:
                    MilkTeaGameView(controller: controller)
                case .blindBox:
                    BlindBoxGameView(controller: controller)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(BaconThemeUI.canvas)
        }
        .frame(width: 520, height: 500)
        .onAppear {
            controller.isPlayingMiniGame = true
        }
        .onDisappear {
            controller.isPlayingMiniGame = false
        }
    }
}

// MARK: - 1. Rock-Paper-Scissors (人猪猜拳)
private enum RPSMove: Int, CaseIterable, Identifiable {
    case rock = 0
    case scissors = 1
    case paper = 2

    var id: Int { rawValue }
    var name: String {
        switch self {
        case .rock: return "石头"
        case .scissors: return "剪刀"
        case .paper: return "布"
        }
    }
    var emoji: String {
        switch self {
        case .rock: return "✊"
        case .scissors: return "✌"
        case .paper: return "✋"
        }
    }
}

private struct RPSGameView: View {
    @ObservedObject var controller: PetController

    @State private var round = 1
    @State private var playerScore = 0
    @State private var pigScore = 0
    @State private var playerMove: RPSMove? = nil
    @State private var pigMove: RPSMove? = nil
    @State private var pigExpression = "举手"
    @State private var statusText = "轮到你出拳啦\n三局两胜，平局重来。"
    @State private var matchFinished = false

    var body: some View {
        VStack(spacing: 16) {
            Text("第 \(round) 局    ·    三局两胜，平局重来")
                .font(.system(size: 13, weight: .medium))
                .foregroundColor(BaconThemeUI.textSecondary)

            // Scoreboard
            HStack(spacing: 28) {
                scoreCard(title: "你", score: playerScore, move: playerMove?.emoji ?? "?")
                Text(":")
                    .font(.system(size: 26, weight: .bold))
                    .foregroundColor(BaconThemeUI.accentDeep)
                scoreCard(title: "培根", score: pigScore, move: pigMove?.emoji ?? "?")
            }

            // Pig reaction sprite
            if let img = controller.assets.expressionImage(named: pigExpression) {
                Image(nsImage: img)
                    .resizable()
                    .interpolation(.high)
                    .aspectRatio(contentMode: .fit)
                    .frame(width: 136, height: 136)
            }

            Text(statusText)
                .font(.system(size: 14, weight: .medium))
                .foregroundColor(BaconThemeUI.textPrimary)
                .multilineTextAlignment(.center)
                .frame(minHeight: 44)

            if matchFinished {
                HStack(spacing: 12) {
                    Button("再来一局") {
                        resetMatch()
                    }
                    .buttonStyle(BaconPillButtonStyle(isPrimary: true))
                }
            } else {
                HStack(spacing: 14) {
                    ForEach(RPSMove.allCases) { move in
                        Button {
                            playRound(player: move)
                        } label: {
                            HStack(spacing: 6) {
                                Text(move.emoji).font(.system(size: 18))
                                Text(move.name)
                            }
                            .frame(width: 96)
                        }
                        .buttonStyle(BaconPillButtonStyle(isPrimary: false))
                    }
                }
            }

            if !matchFinished && (playerScore > 0 || pigScore > 0) {
                Button("结束比赛") {
                    resetMatch()
                    statusText = "先歇会儿，随时再战！"
                }
                .buttonStyle(MiniTextButtonStyle())
            }
        }
        .padding(22)
    }

    private func scoreCard(title: String, score: Int, move: String) -> some View {
        VStack(spacing: 4) {
            Text(title)
                .font(.system(size: 12, weight: .semibold))
                .foregroundColor(BaconThemeUI.textSecondary)
            Text("\(score)")
                .font(.system(size: 26, weight: .bold, design: .rounded))
                .foregroundColor(BaconThemeUI.textPrimary)
            Text(move)
                .font(.system(size: 22))
        }
        .frame(width: 96, height: 90)
        .background(
            RoundedRectangle(cornerRadius: 14)
                .fill(BaconThemeUI.card)
                .overlay(RoundedRectangle(cornerRadius: 14).stroke(BaconThemeUI.border, lineWidth: 1))
        )
    }

    private func playRound(player: RPSMove) {
        let pig = RPSMove.allCases.randomElement() ?? .rock
        playerMove = player
        pigMove = pig

        if player == pig {
            pigExpression = ["无语", "怎么了", "望"].randomElement() ?? "无语"
            let line = ["再来！", "你居然跟本猪想的一样。", "这局谁也别得意。"].randomElement() ?? "平局"
            statusText = "平局\n你出\(player.name)，培根出\(pig.name) · \(line)"
        } else if (player == .rock && pig == .scissors) ||
                    (player == .scissors && pig == .paper) ||
                    (player == .paper && pig == .rock) {
            playerScore += 1
            pigExpression = ["裂开", "无语", "不干了"].randomElement() ?? "裂开"
            let line = ["怎么可能？", "本猪不服！", "肯定是本猪没发挥好。"].randomElement() ?? "你赢了"
            if playerScore >= 2 {
                matchFinished = true
                pigExpression = "不干了"
                statusText = "你赢了整场比赛！\n你出\(player.name)，培根出\(pig.name) · 本猪不服，再来！"
            } else {
                round += 1
                statusText = "你赢了\n你出\(player.name)，培根出\(pig.name) · \(line)"
            }
        } else {
            pigScore += 1
            pigExpression = ["哈哈", "耶", "坏笑"].randomElement() ?? "哈哈"
            let line = ["哈哈哈，本猪赢啦！", "不愧是本猪。", "你还得练练。"].randomElement() ?? "培根赢了"
            if pigScore >= 2 {
                matchFinished = true
                pigExpression = "欢呼"
                statusText = "培根赢了整场比赛！\n你出\(player.name)，培根出\(pig.name) · \(line)"
            } else {
                round += 1
                statusText = "培根赢了\n你出\(player.name)，培根出\(pig.name) · \(line)"
            }
        }

        controller.setTemporaryExpression(pigExpression, seconds: 5)
    }

    private func resetMatch() {
        round = 1
        playerScore = 0
        pigScore = 0
        playerMove = nil
        pigMove = nil
        pigExpression = "举手"
        matchFinished = false
        statusText = "哼，再陪你玩一局。\n准备出拳。"
    }
}

// MARK: - 2. Milk Tea Ordering (培根奶茶点单)
private struct MilkTeaOption: Identifiable, Hashable {
    let id = UUID()
    let ice: String
    let topping: String
    var label: String { "\(ice) · 加\(topping)" }
}

private struct MilkTeaGameView: View {
    @ObservedObject var controller: PetController

    @State private var targetOrder = MilkTeaOption(ice: "少冰", topping: "珍珠")
    @State private var choices: [MilkTeaOption] = []
    @State private var pigExpression = "请喝茶"
    @State private var feedbackText = "看清培根想要的冰量和小料，选一杯递给它！"
    @State private var answered = false
    @State private var pickedId: UUID? = nil

    var body: some View {
        VStack(spacing: 14) {
            // Order bubble
            VStack(spacing: 4) {
                Text("本猪这杯要 \(targetOrder.ice) + \(targetOrder.topping)！")
                    .font(.system(size: 16, weight: .bold))
                    .foregroundColor(BaconThemeUI.accentDeep)
                Text("今日已喝 \(controller.store.diary[DateFormatting.dayKey(from: Date())]?.milkTeasDrunk ?? 0) 杯")
                    .font(.system(size: 12))
                    .foregroundColor(BaconThemeUI.textSecondary)
            }
            .padding(.horizontal, 18)
            .padding(.vertical, 10)
            .background(
                RoundedRectangle(cornerRadius: 14)
                    .fill(BaconThemeUI.surface)
                    .overlay(RoundedRectangle(cornerRadius: 14).stroke(BaconThemeUI.border, lineWidth: 1))
            )

            if let img = controller.assets.expressionImage(named: pigExpression) {
                Image(nsImage: img)
                    .resizable()
                    .interpolation(.high)
                    .aspectRatio(contentMode: .fit)
                    .frame(width: 132, height: 132)
            }

            Text(feedbackText)
                .font(.system(size: 13.5, weight: .medium))
                .foregroundColor(BaconThemeUI.textPrimary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 16)
                .frame(minHeight: 38)

            // 4 Drink Choices Grid
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
                ForEach(choices) { opt in
                    Button {
                        if !answered {
                            serve(opt)
                        }
                    } label: {
                        HStack(spacing: 8) {
                            Text("🧋").font(.system(size: 20))
                            VStack(alignment: .leading, spacing: 2) {
                                Text(opt.ice)
                                    .font(.system(size: 13, weight: .bold))
                                Text("加\(opt.topping)")
                                    .font(.system(size: 12))
                                    .foregroundColor(BaconThemeUI.textSecondary)
                            }
                            Spacer()
                        }
                        .padding(12)
                        .background(
                            RoundedRectangle(cornerRadius: 12)
                                .fill(cardColor(for: opt))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 12)
                                        .stroke(borderColor(for: opt), lineWidth: 1.5)
                                )
                        )
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 12)

            if answered {
                Button("再点一杯") {
                    generateOrder()
                }
                .buttonStyle(BaconPillButtonStyle(isPrimary: true))
            }
        }
        .padding(18)
        .onAppear {
            if choices.isEmpty {
                generateOrder()
            }
        }
    }

    private func cardColor(for opt: MilkTeaOption) -> Color {
        guard answered else { return BaconThemeUI.card }
        if opt.ice == targetOrder.ice && opt.topping == targetOrder.topping {
            return Color(hex: "#E3EFDB")
        }
        if pickedId == opt.id {
            return Color(hex: "#FFE4E6")
        }
        return BaconThemeUI.card.opacity(0.6)
    }

    private func borderColor(for opt: MilkTeaOption) -> Color {
        guard answered else { return BaconThemeUI.border }
        if opt.ice == targetOrder.ice && opt.topping == targetOrder.topping {
            return Color(hex: "#7BA566")
        }
        if pickedId == opt.id {
            return BaconThemeUI.accentDeep
        }
        return BaconThemeUI.border
    }

    private func generateOrder() {
        let ice = BaconCatalogs.milkTeaIceOptions.randomElement() ?? "少冰"
        let top = BaconCatalogs.milkTeaToppingOptions.randomElement() ?? "珍珠"
        let target = MilkTeaOption(ice: ice, topping: top)
        targetOrder = target

        var pool: [MilkTeaOption] = [target]
        while pool.count < 4 {
            let ri = BaconCatalogs.milkTeaIceOptions.randomElement() ?? "常温"
            let rt = BaconCatalogs.milkTeaToppingOptions.randomElement() ?? "芋圆"
            if !pool.contains(where: { $0.ice == ri && $0.topping == rt }) {
                pool.append(MilkTeaOption(ice: ri, topping: rt))
            }
        }
        choices = pool.shuffled()
        answered = false
        pickedId = nil
        pigExpression = "请喝茶"
        feedbackText = "选一杯递给培根"
    }

    private func serve(_ picked: MilkTeaOption) {
        answered = true
        pickedId = picked.id
        let isCorrect = (picked.ice == targetOrder.ice && picked.topping == targetOrder.topping)
        controller.todayMilkTeaSessionCount += 1
        controller.store.updateTodayDiary { $0.milkTeasDrunk += 1 }

        if isCorrect {
            pigExpression = ["喝奶茶", "喝奶茶2"].randomElement() ?? "喝奶茶"
            if controller.todayMilkTeaSessionCount >= 4 {
                feedbackText = [
                    "本猪才没胖！只是今天的奶茶都还没来得及消化。",
                    "第\(controller.todayMilkTeaSessionCount)杯了……这杯喝完，本猪就把吸管藏起来。",
                    "再喝就要变成胖猪了……那这杯可以加芋圆吗？"
                ].randomElement() ?? "这杯刚刚好，本猪开喝！"
            } else {
                feedbackText = "这杯刚刚好，本猪开喝！"
            }
        } else {
            pigExpression = ["嫌弃", "怎么了", "汗"].randomElement() ?? "嫌弃"
            feedbackText = "好像拿错啦！本猪点的是 \(targetOrder.ice) + \(targetOrder.topping)……算啦，这杯也能喝。"
        }
        controller.setTemporaryExpression(pigExpression, seconds: 5)
        controller.showTransientBubble(feedbackText, seconds: 4)
    }
}

// MARK: - 3. Expression Blind Box (培根盲盒)
private struct BlindBoxGameView: View {
    @ObservedObject var controller: PetController

    @State private var selectedThemeId: String = "random"
    @State private var isShaking = false
    @State private var openedExpression: String? = nil

    private var selectedThemeTitle: String {
        BaconCatalogs.blindBoxThemes.first { $0.id == selectedThemeId }?.title ?? "随机"
    }

    var body: some View {
        VStack(spacing: 16) {
            if let revealed = openedExpression {
                // Revealed View
                VStack(spacing: 12) {
                    Text("拆到一张培根！")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundColor(BaconThemeUI.accentDeep)

                    if let img = controller.assets.expressionImage(named: revealed) {
                        Image(nsImage: img)
                            .resizable()
                            .interpolation(.high)
                            .aspectRatio(contentMode: .fit)
                            .frame(width: 190, height: 190)
                            .padding(14)
                            .background(
                                RoundedRectangle(cornerRadius: 20)
                                    .fill(BaconThemeUI.card)
                                    .overlay(RoundedRectangle(cornerRadius: 20).stroke(BaconThemeUI.accent, lineWidth: 2))
                                    .shadow(color: .black.opacity(0.08), radius: 10, y: 4)
                            )
                    }

                    Text("「\(revealed)」")
                        .font(.system(size: 17, weight: .bold))
                        .foregroundColor(BaconThemeUI.textPrimary)

                    HStack(spacing: 12) {
                        Button("再拆一盒") {
                            unbox()
                        }
                        .buttonStyle(BaconPillButtonStyle(isPrimary: true))

                        Button("返回选盒") {
                            openedExpression = nil
                        }
                        .buttonStyle(BaconPillButtonStyle(isPrimary: false))
                    }
                }
            } else {
                // Theme Picker View
                Text("挑一个心情主题，或让培根随机选")
                    .font(.system(size: 14, weight: .medium))
                    .foregroundColor(BaconThemeUI.textSecondary)

                // Theme pills
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 84), spacing: 8)], spacing: 8) {
                    ForEach(BaconCatalogs.blindBoxThemes, id: \.id) { theme in
                        Button(theme.title) {
                            selectedThemeId = theme.id
                        }
                        .buttonStyle(BaconPillButtonStyle(isPrimary: selectedThemeId == theme.id, compact: true))
                    }
                }
                .padding(.horizontal, 14)

                // Blind box illustration
                VStack(spacing: 8) {
                    ZStack {
                        RoundedRectangle(cornerRadius: 22, style: .continuous)
                            .fill(
                                LinearGradient(
                                    colors: [Color(hex: "#FFE3E8"), Color(hex: "#FDF0EE")],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                )
                            )
                            .overlay(
                                RoundedRectangle(cornerRadius: 22, style: .continuous)
                                    .stroke(BaconThemeUI.accent, lineWidth: 2)
                            )
                            .frame(width: 150, height: 150)

                        VStack(spacing: 6) {
                            Text("🎁")
                                .font(.system(size: 56))
                            Text(selectedThemeId == "random" ? "随机盲盒" : "\(selectedThemeTitle)盲盒")
                                .font(.system(size: 13, weight: .bold))
                                .foregroundColor(BaconThemeUI.accentDeep)
                        }
                    }
                    .rotationEffect(.degrees(isShaking ? -7 : 0))
                    .animation(isShaking ? .easeInOut(duration: 0.09).repeatCount(5, autoreverses: true) : .default, value: isShaking)

                    Text(isShaking ? "沙沙……这盒会是什么？" : "选好啦 · \(selectedThemeId == "random" ? "随机盲盒" : selectedThemeTitle)")
                        .font(.system(size: 13))
                        .foregroundColor(BaconThemeUI.textSecondary)
                }

                Button("拆开盲盒") {
                    unbox()
                }
                .buttonStyle(BaconPillButtonStyle(isPrimary: true))
                .disabled(isShaking)
            }
        }
        .padding(22)
    }

    private func unbox() {
        openedExpression = nil
        isShaking = true
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.45) {
            isShaking = false
            let theme = BaconCatalogs.blindBoxThemes.first { $0.id == selectedThemeId }
            let picked: String
            if let list = theme?.expressions, !list.isEmpty {
                picked = list.randomElement() ?? "快乐"
            } else {
                picked = controller.assets.expressions.randomElement()?.name ?? "快乐"
            }
            openedExpression = picked
            controller.setTemporaryExpression(picked, seconds: 6)
            controller.showTransientBubble("本猪亲自出场！抽到「\(picked)」啦～", seconds: 4)
        }
    }
}
