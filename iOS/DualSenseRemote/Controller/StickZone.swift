//
//  StickZone.swift
//  DualSenseRemote
//
//  Analog stick touch zone with visual feedback and haptic integration.
//

import SwiftUI
import CoreHaptics

struct StickZone: View {
    let position: CGPoint
    let radius: CGFloat
    let isLeft: Bool
    let onUpdate: (Int16, Int16) -> Void

    @State private var dragOffset: CGSize = .zero
    @State private var isActive = false
    @GestureState private var gestureOffset: CGSize = .zero

    private let haptics = HapticEngine.shared
    private let deadzone: CGFloat = 8
    private let maxDistance: CGFloat

    init(position: CGPoint, radius: CGFloat, isLeft: Bool, onUpdate: @escaping (Int16, Int16) -> Void) {
        self.position = position
        self.radius = radius
        self.isLeft = isLeft
        self.onUpdate = onUpdate
        self.maxDistance = radius - 20 // Inner travel area
    }

    var body: some View {
        ZStack {
            // Base ring
            Circle()
                .stroke(Color.gray.opacity(0.3), lineWidth: 3)
                .frame(width: radius * 2, height: radius * 2)

            // Active area indicator
            Circle()
                .fill(isActive ? (isLeft ? Color.blue.opacity(0.2) : Color.green.opacity(0.2)) : Color.clear)
                .frame(width: radius * 2, height: radius * 2)

            // Stick cap (follows finger)
            Circle()
                .fill(Color(.systemGray3))
                .frame(width: 50, height: 50)
                .shadow(radius: 4)
                .overlay(
                    Circle()
                        .stroke(Color(.systemGray), lineWidth: 1)
                )
                .offset(dragOffset + gestureOffset)
                .animation(.interactiveSpring(response: 0.15, dampingFraction: 0.8), value: dragOffset)
        }
        .position(position)
        .gesture(
            DragGesture(minimumDistance: 0, coordinateSpace: .global)
                .updating($gestureOffset) { value, state, _ in
                    state = calculateOffset(value.translation)
                }
                .onChanged { value in
                    if !isActive {
                        isActive = true
                        haptics.selectionChanged()
                    }
                    let offset = calculateOffset(value.translation)
                    dragOffset = offset
                    sendStickValue(offset)
                }
                .onEnded { _ in
                    isActive = false
                    dragOffset = .zero
                    sendStickValue(.zero)
                    haptics.selectionChanged()
                }
        )
    }

    private func calculateOffset(_ translation: CGSize) -> CGSize {
        let dx = translation.width
        let dy = translation.height
        let distance = sqrt(dx*dx + dy*dy)

        if distance <= deadzone { return .zero }

        let clampedDistance = min(distance, maxDistance)
        let ratio = clampedDistance / distance
        return CGSize(width: dx * ratio, height: dy * ratio)
    }

    private func sendStickValue(_ offset: CGSize) {
        let x = Int16((offset.width / maxDistance) * 32767)
        let y = Int16((-offset.height / maxDistance) * 32767) // Invert Y: up = positive
        onUpdate(x, y)

        // Light haptic feedback proportional to stick deflection
        let magnitude = sqrt(Double(x*x + y*y)) / 32767.0
        if magnitude > 0.1 {
            haptics.stickMove(Float(magnitude))
        }
    }
}