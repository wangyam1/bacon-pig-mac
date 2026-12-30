import AppKit
import SwiftUI

struct OfficeDeskView: View {
    @ObservedObject var controller: PetController
    let scale: CGFloat

    private var theme: OfficeTheme { controller.store.settings.officeTheme }
    private var face: OfficeFaceStyle { controller.store.settings.officeFace }

    // Reference logical layout units (scaled by `scale`)
    private var kbWidth: CGFloat { 214 * scale }
    private var kbHeight: CGFloat { 64 * scale }
    private var mouseWidth: CGFloat { 56 * scale }
    private var mouseHeight: CGFloat { 66 * scale }
    private var bodyWidth: CGFloat { 120 * scale }
    private var bodyHeight: CGFloat { 136 * scale }
    private var handLeftSize: CGSize { CGSize(width: 34 * scale, height: 42 * scale) }
    private var handRightSize: CGSize { CGSize(width: 36 * scale, height: 46 * scale) }

    var body: some View {
        let totalW = kbWidth + mouseWidth + 18 * scale
        let totalH = bodyHeight + kbHeight * 0.56
        let kbOriginX: CGFloat = 0
        let kbOriginY: CGFloat = totalH - kbHeight

        ZStack(alignment: .topLeading) {
            // 1. Pig body peeking right behind the keyboard
            if let bodyImg = controller.assets.officeBodyImage(style: face) {
                Image(nsImage: bodyImg)
                    .resizable()
                    .interpolation(.high)
                    .frame(width: bodyWidth, height: bodyHeight)
                    .offset(
                        x: kbOriginX + (kbWidth - bodyWidth) * 0.5,
                        y: (controller.leftHandPulse || controller.rightHandPulse) ? 3 * scale : 0
                    )
                    .animation(.spring(response: 0.14, dampingFraction: 0.65), value: controller.leftHandPulse)
                    .animation(.spring(response: 0.14, dampingFraction: 0.65), value: controller.rightHandPulse)
            }

            // 2. Keyboard bed + keycaps + live pressed keycap depressions
            ZStack(alignment: .topLeading) {
                if let bedImg = controller.assets.officeKeyboardBedImage(theme: theme) {
                    Image(nsImage: bedImg)
                        .resizable()
                        .interpolation(.high)
                        .frame(width: kbWidth, height: kbHeight)
                }
                if let keysImg = controller.assets.officeKeyboardPositionsImage(theme: theme) {
                    Image(nsImage: keysImg)
                        .resizable()
                        .interpolation(.high)
                        .frame(width: kbWidth, height: kbHeight)
                }
                // Depressed key highlight overlay
                ForEach(Array(controller.pressedKeyCodes), id: \.self) { code in
                    let rect = BaconCatalogs.keycap(for: code)
                    let sx = kbWidth / BaconCatalogs.keyboardCanvasSize.width
                    let sy = kbHeight / BaconCatalogs.keyboardCanvasSize.height
                    RoundedRectangle(cornerRadius: 2.5 * scale)
                        .fill(Color(hex: theme.swatchHex).opacity(0.65))
                        .overlay(
                            RoundedRectangle(cornerRadius: 2.5 * scale)
                                .stroke(Color.white.opacity(0.75), lineWidth: 1)
                        )
                        .frame(width: rect.w * sx, height: rect.h * sy)
                        .offset(x: rect.x * sx, y: rect.y * sy + 1.5 * scale)
                }
            }
            .offset(x: kbOriginX, y: kbOriginY)

            // 3. Mouse sprite sheet (5 horizontal frames)
            if controller.store.settings.mouseSyncEnabled,
               let mouseSheet = controller.assets.officeMouseSpriteSheet(theme: theme) {
                MouseSpriteFrameView(sheet: mouseSheet, frameIndex: controller.mouseSpriteFrame)
                    .frame(width: mouseWidth, height: mouseHeight)
                    .offset(
                        x: kbOriginX + kbWidth + 12 * scale + controller.mouseSwayX * 0.55 * scale,
                        y: kbOriginY - 2 * scale + controller.mouseSwayY * 0.45 * scale
                    )
                    .animation(.easeOut(duration: 0.08), value: controller.mouseSwayX)
            }

            // 4. Left hoof tapping keyboard
            if let leftImg = controller.assets.officeLeftHandImage() {
                let target = leftHandOffset(kbOriginX: kbOriginX, kbOriginY: kbOriginY)
                Image(nsImage: leftImg)
                    .resizable()
                    .interpolation(.high)
                    .frame(width: handLeftSize.width, height: handLeftSize.height)
                    .rotationEffect(.degrees(controller.leftHandPulse ? -12 : 4))
                    .offset(x: target.x, y: target.y)
                    .animation(.spring(response: 0.12, dampingFraction: 0.62), value: controller.leftHandPulse)
                    .animation(.spring(response: 0.12, dampingFraction: 0.62), value: controller.leftHandKeyCode)
            }

            // 5. Right hoof tapping keyboard or clicking mouse
            if let rightImg = controller.assets.officeRightHandImage() {
                let target = rightHandOffset(kbOriginX: kbOriginX, kbOriginY: kbOriginY)
                Image(nsImage: rightImg)
                    .resizable()
                    .interpolation(.high)
                    .frame(width: handRightSize.width, height: handRightSize.height)
                    .rotationEffect(.degrees(controller.rightHandPulse || controller.mouseSpriteFrame > 0 ? 12 : -4))
                    .offset(x: target.x, y: target.y)
                    .animation(.spring(response: 0.12, dampingFraction: 0.62), value: controller.rightHandPulse)
                    .animation(.spring(response: 0.12, dampingFraction: 0.62), value: controller.rightHandKeyCode)
                    .animation(.spring(response: 0.12, dampingFraction: 0.62), value: controller.rightHandOnMouse)
                    .animation(.spring(response: 0.10, dampingFraction: 0.7), value: controller.mouseSpriteFrame)
            }
        }
        .frame(width: totalW, height: totalH)
    }

    private func leftHandOffset(kbOriginX: CGFloat, kbOriginY: CGFloat) -> CGPoint {
        if controller.leftHandPulse, let code = controller.leftHandKeyCode {
            let cap = BaconCatalogs.keycap(for: code)
            let sx = kbWidth / BaconCatalogs.keyboardCanvasSize.width
            let sy = kbHeight / BaconCatalogs.keyboardCanvasSize.height
            return CGPoint(
                x: kbOriginX + cap.center.x * sx - handLeftSize.width * 0.5,
                y: kbOriginY + cap.center.y * sy - handLeftSize.height * 0.62
            )
        }
        // Rest slightly raised above left keyboard side
        return CGPoint(
            x: kbOriginX + kbWidth * 0.24 - handLeftSize.width * 0.5,
            y: kbOriginY - handLeftSize.height * 0.48
        )
    }

    private func rightHandOffset(kbOriginX: CGFloat, kbOriginY: CGFloat) -> CGPoint {
        if controller.rightHandOnMouse && controller.store.settings.mouseSyncEnabled {
            let mx = kbOriginX + kbWidth + 12 * scale + mouseWidth * 0.44 + controller.mouseSwayX * 0.55 * scale
            let my = kbOriginY + mouseHeight * 0.22 + controller.mouseSwayY * 0.45 * scale
            let pressDy: CGFloat = controller.mouseSpriteFrame > 0 ? 4 * scale : 0
            return CGPoint(
                x: mx - handRightSize.width * 0.5,
                y: my - handRightSize.height * 0.55 + pressDy
            )
        }
        if controller.rightHandPulse, let code = controller.rightHandKeyCode {
            let cap = BaconCatalogs.keycap(for: code)
            let sx = kbWidth / BaconCatalogs.keyboardCanvasSize.width
            let sy = kbHeight / BaconCatalogs.keyboardCanvasSize.height
            return CGPoint(
                x: kbOriginX + cap.center.x * sx - handRightSize.width * 0.5,
                y: kbOriginY + cap.center.y * sy - handRightSize.height * 0.62
            )
        }
        // Rest slightly raised above right keyboard side
        return CGPoint(
            x: kbOriginX + kbWidth * 0.74 - handRightSize.width * 0.5,
            y: kbOriginY - handRightSize.height * 0.48
        )
    }
}

private struct MouseSpriteFrameView: View {
    let sheet: NSImage
    let frameIndex: Int

    var body: some View {
        if let cropped = cropFrame() {
            Image(nsImage: cropped)
                .resizable()
                .interpolation(.high)
        }
    }

    private func cropFrame() -> NSImage? {
        guard let cg = sheet.cgImage(forProposedRect: nil, context: nil, hints: nil) else {
            return nil
        }
        let frameCount = 5
        let clamped = max(0, min(frameCount - 1, frameIndex))
        let fw = cg.width / frameCount
        let rect = CGRect(x: clamped * fw, y: 0, width: fw, height: cg.height)
        guard let sub = cg.cropping(to: rect) else { return nil }
        return NSImage(cgImage: sub, size: NSSize(width: fw, height: cg.height))
    }
}
