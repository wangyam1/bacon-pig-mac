import AppKit
import SwiftUI

struct DiaryView: View {
    @ObservedObject var store = DataStore.shared
    @State private var selectedDate: Date = Date()
    @State private var showClearConfirm = false

    private var dateKey: String {
        DateFormatting.dayKey(from: selectedDate)
    }

    private var isToday: Bool {
        dateKey == DateFormatting.dayKey(from: Date())
    }

    private var record: DailyDiaryRecord? {
        store.diary[dateKey]
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            // Header + Date Nav
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("培根日记")
                        .font(.system(size: 19, weight: .bold))
                        .foregroundColor(BaconThemeUI.textPrimary)
                    Text(isToday ? "今天 · \(dateKey)" : dateKey)
                        .font(.system(size: 12.5))
                        .foregroundColor(BaconThemeUI.textSecondary)
                }
                Spacer()
                HStack(spacing: 6) {
                    Button("‹") { shiftDay(-1) }
                        .buttonStyle(BaconPillButtonStyle(isPrimary: false, compact: true))
                    Button("今天") { selectedDate = Date() }
                        .buttonStyle(BaconPillButtonStyle(isPrimary: isToday, compact: true))
                    Button("›") { shiftDay(1) }
                        .buttonStyle(BaconPillButtonStyle(isPrimary: false, compact: true))
                        .disabled(isToday)
                }
            }

            if let rec = record {
                LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)], spacing: 12) {
                    diaryCard(
                        title: "陪伴",
                        icon: "💗",
                        rows: [
                            ("陪伴时长", DateFormatting.formatDuration(seconds: rec.companionSeconds)),
                            ("摸鱼时长", DateFormatting.formatDuration(seconds: rec.relaxSeconds)),
                            ("完成专注", "\(rec.focusCompletedCount) 次"),
                            ("专注时长", "\(rec.focusMinutes) 分钟")
                        ]
                    )

                    diaryCard(
                        title: "键鼠互动",
                        icon: "⌨️",
                        rows: [
                            ("键盘", "\(rec.keyboardCount) 次"),
                            ("鼠标", "\(rec.mouseCount) 次")
                        ]
                    )

                    diaryCard(
                        title: "休息与木鱼",
                        icon: "🫧",
                        rows: [
                            ("休息", "\(rec.breakCount) 次"),
                            ("敲木鱼", "\(rec.woodTapCount) 次")
                        ]
                    )

                    diaryCard(
                        title: "花花与奶茶",
                        icon: "🌸",
                        rows: [
                            ("收获花花", "\(rec.flowersHarvested) 朵"),
                            ("喝掉奶茶", "\(rec.milkTeasDrunk) 杯")
                        ]
                    )
                }
            } else {
                VStack(spacing: 12) {
                    if let img = AssetManager.shared.expressionImage(named: "呆") {
                        Image(nsImage: img)
                            .resizable()
                            .aspectRatio(contentMode: .fit)
                            .frame(width: 110, height: 110)
                    }
                    Text(isToday ? "今天的陪伴刚刚开始。" : "这一天没有陪伴记录。")
                        .font(.system(size: 14))
                        .foregroundColor(BaconThemeUI.textSecondary)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }

            Spacer(minLength: 0)

            HStack {
                Text("键盘与鼠标次数只计入已开启联动的操作。")
                    .font(.system(size: 11.5))
                    .foregroundColor(BaconThemeUI.textSecondary)
                Spacer()
                Button("清除日记记录") {
                    showClearConfirm = true
                }
                .buttonStyle(MiniTextButtonStyle(destructive: true))
            }
        }
        .padding(22)
        .frame(width: 520, height: 440)
        .background(BaconThemeUI.canvas)
        .alert("清除日记记录", isPresented: $showClearConfirm) {
            Button("取消", role: .cancel) {}
            Button("清除", role: .destructive) {
                store.clearAllDiary()
            }
        } message: {
            Text("清除所有日期的日记记录？")
        }
    }

    private func shiftDay(_ delta: Int) {
        if let next = Calendar.current.date(byAdding: .day, value: delta, to: selectedDate) {
            selectedDate = next
        }
    }

    private func diaryCard(title: String, icon: String, rows: [(String, String)]) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 6) {
                Text(icon)
                Text(title)
                    .font(.system(size: 14, weight: .bold))
                    .foregroundColor(BaconThemeUI.textPrimary)
            }
            Divider()
            ForEach(rows, id: \.0) { label, value in
                HStack {
                    Text(label)
                        .font(.system(size: 12.5))
                        .foregroundColor(BaconThemeUI.textSecondary)
                    Spacer()
                    Text(value)
                        .font(.system(size: 13.5, weight: .semibold, design: .rounded))
                        .foregroundColor(BaconThemeUI.textPrimary)
                }
            }
            Spacer(minLength: 0)
        }
        .padding(14)
        .frame(minHeight: 136, alignment: .topLeading)
        .background(
            RoundedRectangle(cornerRadius: 14)
                .fill(BaconThemeUI.card)
                .overlay(RoundedRectangle(cornerRadius: 14).stroke(BaconThemeUI.border, lineWidth: 1))
        )
    }
}
