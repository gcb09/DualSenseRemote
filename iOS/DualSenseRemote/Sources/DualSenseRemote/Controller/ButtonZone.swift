//
//  ButtonZone.swift
//  DualSenseRemote
//
//  Reusable button zones: face buttons, shoulder buttons, system buttons, D-pad.
//

import SwiftUI

// MARK: - Face Buttons (△ ○ × □)

struct FaceButtonZone: View {
    let position: CGPoint
    let radius: CGFloat
    let onPress: (FaceButton) -> Void
    let onRelease: (FaceButton) -> Void

    @State private var pressedButton: FaceButton? = nil

    var body: some View {
        ZStack {
            ForEach(FaceButton.allCases, id: \.self) { button in
                let angle = button.angle
                let distance: CGFloat = radius * 1.3
                let x = cos(angle) * distance
                let y = sin(angle) * distance

                Button(action: {}) {
                    ZStack {
                        Circle()
                            .fill(buttonColor(button))
                            .frame(width: radius * 1.6, height: radius * 1.6)
                            .shadow(radius: pressedButton == button ? 8 : 3)

                        Text(button.symbol)
                            .font(.system(size: radius * 0.7, weight: .bold))
                            .foregroundColor(.white)
                            .scaleEffect(pressedButton == button ? 1.1 : 1.0)
                    }
                }
                .buttonStyle(PressableButtonStyle(
                    onPress: { onPress(button); pressedButton = button },
                    onRelease: { onRelease(button); pressedButton = nil }
                ))
                .position(x: position.x + x, y: position.y + y)
            }
        }
    }

    private func buttonColor(_ button: FaceButton) -> Color {
        if pressedButton == button {
            return button.color.opacity(0.9)
        }
        return button.color
    }
}

enum FaceButton: CaseIterable {
    case triangle, circle, cross, square

    var symbol: String {
        switch self {
        case .triangle: return "△"
        case .circle: return "○"
        case .cross: return "×"
        case .square: return "□"
        }
    }

    var angle: CGFloat {
        switch self {
        case .triangle: return -.pi / 2        // Top
        case .circle: return 0                 // Right
        case .cross: return .pi / 2            // Bottom
        case .square: return .pi               // Left
        }
    }

    var color: Color {
        switch self {
        case .triangle: return .green
        case .circle: return .red
        case .cross: return .blue
        case .square: return .pink
        }
    }
}

// MARK: - Shoulder Buttons (L1, R1)

struct ShoulderButtonZone: View {
    let position: CGPoint
    let isLeft: Bool
    let onPress: () -> Void
    let onRelease: () -> Void

    @State private var isPressed = false

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 16)
                .fill(isPressed ? Color.blue : Color(.systemGray4))
                .frame(width: 70, height: 40)
                .shadow(radius: isPressed ? 6 : 3)
                .overlay(
                    RoundedRectangle(cornerRadius: 16)
                        .stroke(Color(.systemGray2), lineWidth: 1)
                )

            Text(isLeft ? "L1" : "R1")
                .font(.system(size: 16, weight: .semibold))
                .foregroundColor(.white)
                .scaleEffect(isPressed ? 1.05 : 1.0)
        }
        .position(position)
        .gesture(
            DragGesture(minimumDistance: 0)
                .onChanged { _ in
                    if !isPressed {
                        isPressed = true
                        onPress()
                        HapticEngine.shared.lightImpact()
                    }
                }
                .onEnded { _ in
                    isPressed = false
                    onRelease()
                }
        )
    }
}

// MARK: - System Buttons (Options, Create, PS)

struct SystemButtonZone: View {
    let position: CGPoint
    let buttons: [SystemButton]
    let onPress: (SystemButton) -> Void
    let onRelease: (SystemButton) -> Void

    @State private var pressedButton: SystemButton? = nil

    var body: some View {
        HStack(spacing: 20) {
            ForEach(buttons, id: \.self) { button in
                ZStack {
                    Circle()
                        .fill(buttonColor(button))
                        .frame(width: button.size, height: button.size)
                        .shadow(radius: pressedButton == button ? 6 : 2)
                        .overlay(
                            Circle()
                                .stroke(Color(.systemGray3), lineWidth: 0.5)
                        )

                    Image(systemName: button.icon)
                        .font(.system(size: button.size * 0.45, weight: .medium))
                        .foregroundColor(.white)
                        .scaleEffect(pressedButton == button ? 1.1 : 1.0)
                }
                .gesture(
                    DragGesture(minimumDistance: 0)
                        .onChanged { _ in
                            if pressedButton != button {
                                pressedButton = button
                                onPress(button)
                                if button == .ps { HapticEngine.shared.heavyImpact() }
                                else { HapticEngine.shared.lightImpact() }
                            }
                        }
                        .onEnded { _ in
                            if pressedButton == button {
                                pressedButton = nil
                                onRelease(button)
                            }
                        }
                )
            }
        }
        .position(position)
    }

    private func buttonColor(_ button: SystemButton) -> Color {
        if pressedButton == button {
            return button.color.opacity(0.9)
        }
        return button.color
    }
}

enum SystemButton: CaseIterable {
    case options, create, ps

    var icon: String {
        switch self {
        case .options: return "line.3.horizontal"
        case .create: return "square.on.square"
        case .ps: return "playstation.logo"
        }
    }

    var size: CGFloat {
        switch self {
        case .options, .create: return 36
        case .ps: return 44
        }
    }

    var color: Color {
        switch self {
        case .options, .create: return Color(.systemGray3)
        case .ps: return Color.blue
        }
    }
}

// MARK: - D-Pad

struct DPadZone: View {
    let position: CGPoint
    let size: CGFloat
    let onPress: (DPadDirection) -> Void
    let onRelease: (DPadDirection) -> Void

    @State private var pressedDirection: DPadDirection? = nil

    var body: some View {
        ZStack {
            // Background cross shape
            RoundedRectangle(cornerRadius: 4)
                .fill(Color(.systemGray5))
                .frame(width: size, height: size / 3)
            RoundedRectangle(cornerRadius: 4)
                .fill(Color(.systemGray5))
                .frame(width: size / 3, height: size)

            // Directional buttons
            ForEach(DPadDirection.allCases, id: \.self) { direction in
                let offset = direction.offset(size: size / 3)
                RoundedRectangle(cornerRadius: 4)
                    .fill(pressedDirection == direction ? Color.blue : Color(.systemGray4))
                    .frame(width: direction.isHorizontal ? size * 0.6 : size / 3,
                           height: direction.isHorizontal ? size / 3 : size * 0.6)
                    .shadow(radius: pressedDirection == direction ? 4 : 1)
                    .overlay(
                        Image(systemName: direction.icon)
                            .font(.system(size: 16, weight: .bold))
                            .foregroundColor(.white)
                    )
                    .offset(x: offset.x, y: offset.y)
                    .gesture(
                        DragGesture(minimumDistance: 0, coordinateSpace: .local)
                            .onChanged { _ in
                                if pressedDirection != direction {
                                    pressedDirection = direction
                                    onPress(direction)
                                    HapticEngine.shared.lightImpact()
                                }
                            }
                            .onEnded { _ in
                                if pressedDirection == direction {
                                    pressedDirection = nil
                                    onRelease(direction)
                                }
                            }
                    )
            }
        }
        .position(position)
    }
}

enum DPadDirection: CaseIterable {
    case up, down, left, right

    var icon: String {
        switch self {
        case .up: return "chevron.up"
        case .down: return "chevron.down"
        case .left: return "chevron.left"
        case .right: return "chevron.right"
        }
    }

    var isHorizontal: Bool {
        self == .left || self == .right
    }

    func offset(size: CGFloat) -> CGSize {
        let spacing = size * 1.1
        switch self {
        case .up: return CGSize(width: 0, height: -spacing)
        case .down: return CGSize(width: 0, height: spacing)
        case .left: return CGSize(width: -spacing, height: 0)
        case .right: return CGSize(width: spacing, height: 0)
        }
    }
}

// MARK: - Pressable Button Style

struct PressableButtonStyle: ButtonStyle {
    let onPress: () -> Void
    let onRelease: () -> Void

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .onChange(of: configuration.isPressed) { _, pressed in
                if pressed { onPress() } else { onRelease() }
            }
    }
}