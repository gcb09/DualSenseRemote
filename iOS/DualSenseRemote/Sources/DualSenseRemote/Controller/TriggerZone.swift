//
//  TriggerZone.swift
//  DualSenseRemote
//
//  Analog trigger (L2/R2) touch zone with visual feedback.
//

import SwiftUI

struct TriggerZone: View {
    let position: CGPoint
    let isLeft: Bool
    let onUpdate: (UInt8) -> Void

    @State private var pressDepth: CGFloat = 0
    private let maxTravel: CGFloat = 60
    private let haptics = HapticEngine.shared

    var body: some View {
        ZStack {
            // Trigger housing
            RoundedRectangle(cornerRadius: 12)
                .fill(Color(.systemGray5))
                .frame(width: 50, height: 100)
                .shadow(color: .black.opacity(0.2), radius: 3, y: 2)

            // Trigger blade
            RoundedRectangle(cornerRadius: 10)
                .fill(LinearGradient(
                    colors: [Color.blue.opacity(0.6), Color.blue],
                    startPoint: .top, endPoint: .bottom
                ))
                .frame(width: 40, height: 70)
                .offset(y: -15 + pressDepth)
                .shadow(radius: 3)
                .animation(.interactiveSpring(response: 0.1, dampingFraction: 0.9), value: pressDepth)

            // Subtle highlight when pressed
            if pressDepth > 0 {
                RoundedRectangle(cornerRadius: 10)
                    .stroke(Color.white.opacity(0.3), lineWidth: 1)
                    .frame(width: 40, height: 70)
                    .offset(y: -15 + pressDepth)
            }
        }
        .position(position)
        .gesture(
            DragGesture(minimumDistance: 0, coordinateSpace: .global)
                .onChanged { value in
                    let localY = value.location.y - position.y + 50
                    pressDepth = max(0, min(maxTravel, localY))
                    let normalized = UInt8((pressDepth / maxTravel) * 255)
                    onUpdate(normalized)

                    // Haptic feedback for trigger press
                    if pressDepth > 5 {
                        haptics.triggerPress(Float(pressDepth / maxTravel))
                    }
                }
                .onEnded { _ in
                    pressDepth = 0
                    onUpdate(0)
                }
        )
    }
}