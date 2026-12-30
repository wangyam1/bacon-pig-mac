import AppKit
import SwiftUI

// MARK: - 1. Sleep & Auto-Expression Settings
struct SleepSettingsView: View {
    @ObservedObject var controller: PetController
    let onClose: () -> Void

    @State private var autoSleepEnabled: Bool = true
    @State private var autoSleepMinutes: Int = 15
    @State private var lateNightSleepBubble: Bool = true
    @State private var autoExprEnabled: Bool = true
    @State private var minSec: Int = 25
    @State private var maxSec: Int = 55
    @State private var validationError: String? = nil

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("睡眠与自动换表情")
                .font(.system(size: 18, weight: .bold))
                .foregroundColor(BaconThemeUI.textPrimary)

            // Auto Sleep Section
            VStack(alignment: .leading, spacing: 10) {
                Toggle("自动睡眠", isOn: $autoSleepEnabled)
                    .font(.system(size: 14, weight: .semibold))
                HStack {
                    Text("无操作后休息")
                    Spacer()
                    Stepper(value: $autoSleepMinutes, in: 1...180) {
                        Text("\(autoSleepMinutes) 分钟")
                            .font(.system(size: 13.5, weight: .semibold, design: .monospaced))
                    }
                }
                .disabled(!autoSleepEnabled)
                Text("达到设定时间后，培根会先打盹，约 20 秒后入睡。")
                    .font(.system(size: 12))
                    .foregroundColor(BaconThemeUI.textSecondary)
                Toggle("深夜睡眠气泡", isOn: $lateNightSleepBubble)
                    .disabled(!autoSleepEnabled)
            }
            .padding(14)
            .background(RoundedRectangle(cornerRadius: 14).fill(BaconThemeUI.card).overlay(RoundedRectangle(cornerRadius: 14).stroke(BaconThemeUI.border)))

            // Auto Expression Section
            VStack(alignment: .leading, spacing: 10) {
                Toggle("自由陪伴时自动换表情", isOn: $autoExprEnabled)
                    .font(.system(size: 14, weight: .semibold))

                HStack {
                    Text("最短间隔")
                    Spacer()
                    TextField("", value: $minSec, format: .number)
                        .frame(width: 74)
                        .textFieldStyle(.roundedBorder)
                    Text("秒")
                }
                .disabled(!autoExprEnabled)

                HStack {
                    Text("最长间隔")
                    Spacer()
                    TextField("", value: $maxSec, format: .number)
                        .frame(width: 74)
                        .textFieldStyle(.roundedBorder)
                    Text("秒")
                }
                .disabled(!autoExprEnabled)

                Text("睡眠 1–180 分钟   ·   换表情 1–86400 秒")
                    .font(.system(size: 11.5))
                    .foregroundColor(BaconThemeUI.textSecondary)
            }
            .padding(14)
            .background(RoundedRectangle(cornerRadius: 14).fill(BaconThemeUI.card).overlay(RoundedRectangle(cornerRadius: 14).stroke(BaconThemeUI.border)))

            if let err = validationError {
                Text(err)
                    .font(.system(size: 12.5, weight: .medium))
                    .foregroundColor(.red)
            }

            Spacer()

            HStack {
                Spacer()
                Button("关闭") { onClose() }
                    .buttonStyle(BaconPillButtonStyle(isPrimary: false))
                Button("保存设置") {
                    save()
                }
                .buttonStyle(BaconPillButtonStyle(isPrimary: true))
            }
        }
        .padding(20)
        .frame(width: 420, height: 430)
        .background(BaconThemeUI.canvas)
        .onAppear {
            let s = controller.store.settings
            autoSleepEnabled = s.autoSleepEnabled
            autoSleepMinutes = s.autoSleepMinutes
            lateNightSleepBubble = s.lateNightSleepBubble
            autoExprEnabled = s.autoExpressionEnabled
            minSec = s.autoExpressionMinSec
            maxSec = s.autoExpressionMaxSec
        }
    }

    private func save() {
        if minSec < 1 || maxSec > 86400 || maxSec < minSec {
            validationError = "请检查时间范围，最长间隔不能小于最短间隔"
            return
        }
        validationError = nil
        controller.store.settings.autoSleepEnabled = autoSleepEnabled
        controller.store.settings.autoSleepMinutes = max(1, min(180, autoSleepMinutes))
        controller.store.settings.lateNightSleepBubble = lateNightSleepBubble
        controller.store.settings.autoExpressionEnabled = autoExprEnabled
        controller.store.settings.autoExpressionMinSec = minSec
        controller.store.settings.autoExpressionMaxSec = maxSec
        controller.store.saveSettings()
        onClose()
    }
}

// MARK: - 2. Keyboard & Mouse Sound + macOS Permissions Panel
struct SoundAndInputSettingsView: View {
    @ObservedObject var controller: PetController
    @ObservedObject var store = DataStore.shared

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("键鼠联动与音效设置")
                .font(.system(size: 18, weight: .bold))
                .foregroundColor(BaconThemeUI.textPrimary)

            // macOS Global Input Permission Banner
            HStack(spacing: 12) {
                Image(systemName: controller.isAccessibilityTrusted ? "checkmark.seal.fill" : "exclamationmark.triangle.fill")
                    .font(.system(size: 20))
                    .foregroundColor(controller.isAccessibilityTrusted ? Color(hex: "#5F9B5A") : Color.orange)

                VStack(alignment: .leading, spacing: 2) {
                    Text(controller.isAccessibilityTrusted ? "已获得 macOS 全局键鼠监听权限" : "开启全局键盘联动需授予「辅助功能」权限")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundColor(BaconThemeUI.textPrimary)
                    Text(controller.isAccessibilityTrusted
                         ? "在其他软件打字和点击鼠标时，培根都会同步敲键盘。"
                         : "未授权时仅鼠标联动可用；授权后在所有 App 打字培根都会同步响应。")
                        .font(.system(size: 11.5))
                        .foregroundColor(BaconThemeUI.textSecondary)
                }
                Spacer()
                if !controller.isAccessibilityTrusted {
                    Button("前往授权") {
                        InputMonitor.requestAccessibilityPermission(prompt: true)
                        InputMonitor.openAccessibilitySettings()
                    }
                    .buttonStyle(BaconPillButtonStyle(isPrimary: true, compact: true))
                }
            }
            .padding(12)
            .background(RoundedRectangle(cornerRadius: 12).fill(BaconThemeUI.surface).overlay(RoundedRectangle(cornerRadius: 12).stroke(BaconThemeUI.border)))

            // Keyboard Sound Card
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Toggle("键盘音效", isOn: Binding(
                        get: { store.settings.keyboardSoundEnabled },
                        set: { store.settings.keyboardSoundEnabled = $0; store.saveSettings() }
                    ))
                    .font(.system(size: 14, weight: .semibold))
                    Spacer()
                    Button("试听") {
                        SoundManager.shared.playKeyboard(volume: store.settings.keyboardVolume)
                    }
                    .buttonStyle(BaconPillButtonStyle(isPrimary: false, compact: true))
                }
                HStack {
                    Text("键盘音量")
                        .font(.system(size: 12.5))
                        .foregroundColor(BaconThemeUI.textSecondary)
                    Slider(value: Binding(
                        get: { store.settings.keyboardVolume },
                        set: { store.settings.keyboardVolume = $0; store.saveSettings() }
                    ), in: 0...1)
                    Text("\(Int(store.settings.keyboardVolume * 100))%")
                        .font(.system(size: 12, design: .monospaced))
                        .frame(width: 38, alignment: .trailing)
                }
            }
            .padding(14)
            .background(RoundedRectangle(cornerRadius: 14).fill(BaconThemeUI.card).overlay(RoundedRectangle(cornerRadius: 14).stroke(BaconThemeUI.border)))

            // Mouse Sound Card
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Toggle("鼠标音效", isOn: Binding(
                        get: { store.settings.mouseSoundEnabled },
                        set: { store.settings.mouseSoundEnabled = $0; store.saveSettings() }
                    ))
                    .font(.system(size: 14, weight: .semibold))
                    Spacer()
                    Button("试听") {
                        SoundManager.shared.playMouse(volume: store.settings.mouseVolume)
                    }
                    .buttonStyle(BaconPillButtonStyle(isPrimary: false, compact: true))
                }
                HStack {
                    Text("鼠标音量")
                        .font(.system(size: 12.5))
                        .foregroundColor(BaconThemeUI.textSecondary)
                    Slider(value: Binding(
                        get: { store.settings.mouseVolume },
                        set: { store.settings.mouseVolume = $0; store.saveSettings() }
                    ), in: 0...1)
                    Text("\(Int(store.settings.mouseVolume * 100))%")
                        .font(.system(size: 12, design: .monospaced))
                        .frame(width: 38, alignment: .trailing)
                }
            }
            .padding(14)
            .background(RoundedRectangle(cornerRadius: 14).fill(BaconThemeUI.card).overlay(RoundedRectangle(cornerRadius: 14).stroke(BaconThemeUI.border)))

            // Office Theme Picker preview
            VStack(alignment: .leading, spacing: 8) {
                Text("办公配色（\(store.settings.officeTheme.title)）")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundColor(BaconThemeUI.textPrimary)
                HStack(spacing: 8) {
                    ForEach(OfficeTheme.allCases) { t in
                        Button {
                            controller.setOfficeTheme(t)
                        } label: {
                            Circle()
                                .fill(Color(hex: t.swatchHex))
                                .frame(width: 26, height: 26)
                                .overlay(
                                    Circle()
                                        .stroke(store.settings.officeTheme == t ? BaconThemeUI.textPrimary : Color.white, lineWidth: store.settings.officeTheme == t ? 2.5 : 1.5)
                                )
                        }
                        .buttonStyle(.plain)
                        .help(t.title)
                    }
                }
            }

            // Session Counter Footer
            HStack {
                Text("本次运行：键盘 \(controller.sessionKeyboardCount) 次 · 鼠标 \(controller.sessionMouseCount) 次")
                    .font(.system(size: 12))
                    .foregroundColor(BaconThemeUI.textSecondary)
                Spacer()
            }
        }
        .padding(22)
        .frame(width: 480, height: 470)
        .background(BaconThemeUI.canvas)
    }
}

// MARK: - 3. Expression Picker Window (切换表情)
struct ExpressionPickerView: View {
    @ObservedObject var controller: PetController
    @State private var searchText: String = ""
    @State private var selectedCategory: String = "全部"

    private var allowedExpressions: [ExpressionItem] {
        controller.assets.expressions(allowedIn: controller.store.settings.mode)
    }

    private var categories: [String] {
        let raw = Array(Set(allowedExpressions.compactMap(\.category))).sorted()
        return ["全部"] + raw
    }

    private var filtered: [ExpressionItem] {
        allowedExpressions.filter { item in
            let okCat = (selectedCategory == "全部") || (item.category == selectedCategory)
            let okSearch = searchText.trimmingCharacters(in: .whitespaces).isEmpty
                || item.name.localizedCaseInsensitiveContains(searchText)
                || (item.category?.localizedCaseInsensitiveContains(searchText) ?? false)
            return okCat && okSearch
        }
    }

    var body: some View {
        VStack(spacing: 0) {
            // Top bar
            VStack(spacing: 10) {
                HStack {
                    Text("切换表情 · \(controller.store.settings.mode.title)")
                        .font(.system(size: 17, weight: .bold))
                        .foregroundColor(BaconThemeUI.textPrimary)
                    Spacer()
                    if controller.store.settings.mode == .work {
                        Button("恢复办公联动") {
                            controller.setWorkOfficeSync(true)
                        }
                        .buttonStyle(BaconPillButtonStyle(isPrimary: controller.store.settings.workUsesOfficeSync, compact: true))
                    }
                    TextField("搜索表情名称...", text: $searchText)
                        .textFieldStyle(.roundedBorder)
                        .frame(width: 170)
                }

                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 6) {
                        ForEach(categories, id: \.self) { cat in
                            Button(cat) {
                                selectedCategory = cat
                            }
                            .buttonStyle(BaconPillButtonStyle(isPrimary: selectedCategory == cat, compact: true))
                        }
                    }
                }
            }
            .padding(14)
            .background(BaconThemeUI.surface)

            Divider()

            ScrollView {
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 94), spacing: 10)], spacing: 10) {
                    ForEach(filtered) { item in
                        let isCur = controller.baseExpressionName == item.name && !controller.shouldShowOfficeDesk
                        Button {
                            controller.selectManualExpression(item.name)
                        } label: {
                            VStack(spacing: 5) {
                                if let img = controller.assets.expressionImage(named: item.name, preferHD: false) {
                                    Image(nsImage: img)
                                        .resizable()
                                        .interpolation(.high)
                                        .aspectRatio(contentMode: .fit)
                                        .frame(width: 64, height: 64)
                                }
                                Text(item.name)
                                    .font(.system(size: 11.5, weight: isCur ? .bold : .medium))
                                    .foregroundColor(BaconThemeUI.textPrimary)
                                    .lineLimit(1)
                            }
                            .padding(8)
                            .frame(maxWidth: .infinity)
                            .background(
                                RoundedRectangle(cornerRadius: 12)
                                    .fill(isCur ? BaconThemeUI.surface : BaconThemeUI.card)
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 12)
                                            .stroke(isCur ? BaconThemeUI.accentDeep : BaconThemeUI.border, lineWidth: isCur ? 1.8 : 1)
                                    )
                            )
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(16)
            }
            .background(BaconThemeUI.canvas)
        }
        .frame(width: 640, height: 520)
    }
}
