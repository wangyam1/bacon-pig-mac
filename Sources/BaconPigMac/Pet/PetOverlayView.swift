import AppKit
import SwiftUI

struct PetOverlayView: View {
    @ObservedObject var controller: PetController
    let onDragDelta: (CGSize) -> Void
    let onDragEnded: () -> Void
    let onRightClick: (NSEvent, NSView) -> Void

    @State private var meritPopVisible = false
    @State private var meritPopOffset: CGFloat = 0

    private var petDim: CGFloat {
        controller.store.settings.petSize.petDimension
    }

    private var officeScale: CGFloat {
        controller.store.settings.petSize.officeScale
    }

    var body: some View {
        VStack(spacing: 6) {
            Spacer(minLength: 0)

            // 1. Speech Bubble (proactive / interactive / status)
            if let bubble = controller.activeBubble {
                speechBubbleView(bubble)
                    .transition(.scale(scale: 0.92).combined(with: .opacity))
            }

            // 2. Woodfish +1 floating merit indicator
            ZStack(alignment: .top) {
                petBodyInteractiveArea

                if meritPopVisible {
                    Text("功德 +1")
                        .font(.system(size: 13, weight: .bold, design: .rounded))
                        .foregroundColor(BaconThemeUI.accentDeep)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 3)
                        .background(
                            Capsule()
                                .fill(BaconThemeUI.canvas.opacity(0.95))
                                .shadow(color: .black.opacity(0.1), radius: 4, y: 2)
                        )
                        .offset(y: meritPopOffset)
                        .transition(.opacity)
                }
            }

            // 3. Contextual bottom pill(s)
            bottomControlStrip
        }
        .padding(.horizontal, 14)
        .padding(.bottom, 10)
        .padding(.top, 8)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom)
        .background(Color.clear)
        .onChange(of: controller.woodFloatToken) { _ in
            meritPopOffset = 6
            meritPopVisible = true
            withAnimation(.easeOut(duration: 0.65)) {
                meritPopOffset = -28
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.65) {
                withAnimation(.easeOut(duration: 0.15)) {
                    meritPopVisible = false
                }
            }
        }
        .onHover { hovering in
            controller.handleHoverChanged(hovering)
        }
    }

    @ViewBuilder
    private var petBodyInteractiveArea: some View {
        ZStack {
            if controller.shouldShowOfficeDesk {
                OfficeDeskView(controller: controller, scale: officeScale)
            } else {
                if let img = controller.assets.expressionImage(named: controller.currentExpressionName) {
                    Image(nsImage: img)
                        .resizable()
                        .interpolation(.high)
                        .aspectRatio(contentMode: .fit)
                        .frame(maxWidth: petDim, maxHeight: petDim)
                } else {
                    Text("🐷")
                        .font(.system(size: petDim * 0.5))
                }
            }
        }
        .scaleEffect(bounceScale)
        .opacity(controller.effectiveIgnoresMouseEvents ? 0.78 : 1.0)
        .animation(.easeInOut(duration: 0.15), value: controller.effectiveIgnoresMouseEvents)
        .animation(.spring(response: 0.22, dampingFraction: 0.55), value: controller.bounceCounter)
        .overlay(
            PetInteractionOverlay(
                onClick: {
                    controller.pokePet()
                },
                onDragDelta: onDragDelta,
                onDragEnded: onDragEnded,
                onRightClick: onRightClick
            )
        )
    }

    private var bounceScale: CGFloat {
        controller.bounceCounter.isMultiple(of: 2) ? 1.0 : 1.04
    }

    @ViewBuilder
    private func speechBubbleView(_ bubble: ActiveBubble) -> some View {
        VStack(spacing: 8) {
            Text(bubble.text)
                .font(.system(size: 13, weight: .medium))
                .foregroundColor(BaconThemeUI.textPrimary)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)

            if !bubble.actions.isEmpty {
                HStack(spacing: 8) {
                    ForEach(bubble.actions) { action in
                        Button(action.title) {
                            controller.handleBubbleAction(action.id)
                        }
                        .buttonStyle(BaconPillButtonStyle(isPrimary: action.isPrimary, compact: true))
                    }
                }
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 9)
        .frame(maxWidth: 230)
        .background(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(BaconThemeUI.card.opacity(0.97))
                .overlay(
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .stroke(BaconThemeUI.border, lineWidth: 1.2)
                )
                .shadow(color: Color.black.opacity(0.11), radius: 8, y: 3)
        )
    }

    @ViewBuilder
    private var bottomControlStrip: some View {
        VStack(spacing: 5) {
            // Instant escape pill when Option is held during click-through mode
            if controller.store.settings.clickThrough && controller.isClickThroughTemporarilySuspended {
                Button("🔓 点击取消鼠标穿透（松开 ⌥ 恢复）") {
                    controller.setClickThrough(false)
                }
                .buttonStyle(BaconPillButtonStyle(isPrimary: true, compact: true))
            }

            // Wake button when sleeping
            if controller.isSleeping || controller.isDozing {
                Button("唤醒培根") {
                    controller.wakeUp()
                }
                .buttonStyle(BaconPillButtonStyle(isPrimary: true, compact: true))
            }

            // Focus desktop countdown pill
            if controller.focusPhase != .idle && controller.focusShowDesktopCountdown {
                HStack(spacing: 8) {
                    Circle()
                        .fill(controller.focusPhase == .paused ? Color.orange : BaconThemeUI.accentDeep)
                        .frame(width: 7, height: 7)
                    Text(controller.focusPhase == .breaking ? "休息 \(controller.formattedFocusClock())" : (controller.focusPhase == .paused ? "已暂停 \(controller.formattedFocusClock())" : controller.formattedFocusClock()))
                        .font(.system(size: 13, weight: .semibold, design: .monospaced))
                        .foregroundColor(BaconThemeUI.textPrimary)

                    if controller.focusPhase == .focusing || controller.focusPhase == .paused {
                        Button(controller.focusPhase == .paused ? "继续" : "暂停") {
                            controller.toggleFocusPause()
                        }
                        .buttonStyle(MiniTextButtonStyle())
                    }
                    Button("结束") {
                        controller.endFocusEarly()
                    }
                    .buttonStyle(MiniTextButtonStyle(destructive: true))
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 5)
                .background(
                    Capsule()
                        .fill(BaconThemeUI.card.opacity(0.95))
                        .overlay(Capsule().stroke(BaconThemeUI.border, lineWidth: 1))
                        .shadow(color: .black.opacity(0.1), radius: 5, y: 2)
                )
            }

            // Woodfish counter badge
            if controller.isWoodFishActive && controller.store.settings.showInteractionBubblesAndWoodCount {
                HStack(spacing: 8) {
                    Text("木鱼 × \(controller.sessionWoodTaps)")
                        .font(.system(size: 12, weight: .semibold, design: .rounded))
                        .foregroundColor(BaconThemeUI.textPrimary)
                    Button("停止") {
                        controller.toggleWoodFish()
                    }
                    .buttonStyle(MiniTextButtonStyle())
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 4)
                .background(
                    Capsule()
                        .fill(BaconThemeUI.card.opacity(0.94))
                        .overlay(Capsule().stroke(BaconThemeUI.border, lineWidth: 1))
                        .shadow(color: .black.opacity(0.08), radius: 4, y: 2)
                )
            }

            // Keyboard / Mouse combo pill
            if controller.showComboPill && controller.comboCount > 1 && controller.shouldShowOfficeDesk {
                Text("连击 × \(controller.comboCount)")
                    .font(.system(size: 12, weight: .bold, design: .rounded))
                    .foregroundColor(BaconThemeUI.accentDeep)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 3)
                    .background(
                        Capsule()
                            .fill(BaconThemeUI.surface.opacity(0.96))
                            .overlay(Capsule().stroke(BaconThemeUI.accent, lineWidth: 1))
                            .shadow(color: .black.opacity(0.08), radius: 4, y: 2)
                    )
            }

            // Hover Quick Action Bar
            if controller.isHoveringPet && controller.store.settings.showHoverQuickBar && !controller.isSleeping && !controller.store.settings.clickThrough {
                HStack(spacing: 5) {
                    quickBarButton("戳戳") { controller.pokePet() }
                    quickBarButton("抱抱") { controller.hugPet() }
                    quickBarButton("玩耍") { controller.onOpenPlayground?("rps") }
                    quickBarButton("专注") { controller.onOpenFocusSetup?() }
                    quickBarButton(controller.store.settings.mode == .relax ? "收心" : "摸鱼") {
                        controller.toggleRelaxMode()
                    }
                }
                .padding(.horizontal, 8)
                .padding(.vertical, 5)
                .background(
                    Capsule()
                        .fill(BaconThemeUI.card.opacity(0.96))
                        .overlay(Capsule().stroke(BaconThemeUI.border, lineWidth: 1))
                        .shadow(color: .black.opacity(0.12), radius: 8, y: 3)
                )
                .transition(.opacity.combined(with: .move(edge: .bottom)))
            }
        }
        .animation(.easeInOut(duration: 0.16), value: controller.isHoveringPet)
        .animation(.easeInOut(duration: 0.16), value: controller.showComboPill)
    }

    private func quickBarButton(_ title: String, action: @escaping () -> Void) -> some View {
        Button(title, action: action)
            .buttonStyle(QuickBarPillStyle())
    }
}

// MARK: - AppKit Mouse/Drag/Right-Click Overlay (so window dragging is 100% native and glitch-free)
private struct PetInteractionOverlay: NSViewRepresentable {
    let onClick: () -> Void
    let onDragDelta: (CGSize) -> Void
    let onDragEnded: () -> Void
    let onRightClick: (NSEvent, NSView) -> Void

    func makeNSView(context: Context) -> PetDragNSView {
        let view = PetDragNSView()
        view.onClick = onClick
        view.onDragDelta = onDragDelta
        view.onDragEnded = onDragEnded
        view.onRightClick = onRightClick
        return view
    }

    func updateNSView(_ nsView: PetDragNSView, context: Context) {
        nsView.onClick = onClick
        nsView.onDragDelta = onDragDelta
        nsView.onDragEnded = onDragEnded
        nsView.onRightClick = onRightClick
    }
}

private final class PetDragNSView: NSView {
    var onClick: (() -> Void)?
    var onDragDelta: ((CGSize) -> Void)?
    var onDragEnded: (() -> Void)?
    var onRightClick: ((NSEvent, NSView) -> Void)?

    private var dragStartScreenPoint: NSPoint?
    private var lastScreenPoint: NSPoint?
    private var didDrag = false

    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }

    override func mouseDown(with event: NSEvent) {
        if event.modifierFlags.contains(.control) {
            onRightClick?(event, self)
            return
        }
        let loc = NSEvent.mouseLocation
        dragStartScreenPoint = loc
        lastScreenPoint = loc
        didDrag = false
    }

    override func mouseDragged(with event: NSEvent) {
        let loc = NSEvent.mouseLocation
        guard let start = dragStartScreenPoint, let prev = lastScreenPoint else { return }
        if !didDrag {
            let totalDist = hypot(loc.x - start.x, loc.y - start.y)
            if totalDist >= 4 {
                didDrag = true
            }
        }
        if didDrag {
            onDragDelta?(CGSize(width: loc.x - prev.x, height: loc.y - prev.y))
        }
        lastScreenPoint = loc
    }

    override func mouseUp(with event: NSEvent) {
        if didDrag {
            onDragEnded?()
        } else {
            onClick?()
        }
        dragStartScreenPoint = nil
        lastScreenPoint = nil
        didDrag = false
    }

    override func rightMouseDown(with event: NSEvent) {
        onRightClick?(event, self)
    }
}

// MARK: - Shared Warm Bacon Button Styles
struct BaconPillButtonStyle: ButtonStyle {
    var isPrimary: Bool = true
    var compact: Bool = false

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: compact ? 12 : 13, weight: .semibold))
            .foregroundColor(isPrimary ? Color(hex: "#572F38") : BaconThemeUI.textPrimary)
            .padding(.horizontal, compact ? 12 : 16)
            .padding(.vertical, compact ? 5 : 8)
            .background(
                Capsule()
                    .fill(isPrimary ? BaconThemeUI.accent : BaconThemeUI.card)
                    .overlay(
                        Capsule()
                            .stroke(isPrimary ? BaconThemeUI.accentDeep.opacity(0.22) : BaconThemeUI.border, lineWidth: 1)
                    )
            )
            .scaleEffect(configuration.isPressed ? 0.96 : 1.0)
            .opacity(configuration.isPressed ? 0.88 : 1.0)
    }
}

struct QuickBarPillStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 11.5, weight: .medium))
            .foregroundColor(BaconThemeUI.textPrimary)
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(
                Capsule()
                    .fill(configuration.isPressed ? BaconThemeUI.accent.opacity(0.5) : BaconThemeUI.surface)
            )
    }
}

struct MiniTextButtonStyle: ButtonStyle {
    var destructive: Bool = false

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 11, weight: .semibold))
            .foregroundColor(destructive ? Color(hex: "#B8475B") : BaconThemeUI.accentDeep)
            .padding(.horizontal, 7)
            .padding(.vertical, 2)
            .background(
                Capsule()
                    .fill(BaconThemeUI.surface)
            )
            .opacity(configuration.isPressed ? 0.7 : 1)
    }
}
