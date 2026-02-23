//
//  AnimatedMacroBarItem.swift
//  DietPilot
//
//  Created by bruce on 2/20/26.
//

import SwiftUI

struct AnimatedMacroBarItem: View {
    let name: String
    let current: Double
    let target: Double
    let color: Color
    let icon: String

    private var progress: Double {
        min(current / max(target, 1), 1.0)
    }

    private var remaining: Double { max(target - current, 0) }

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            // Icon + name
            HStack(spacing: 4) {
                Image(systemName: icon)
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundStyle(color)
                Text(name)
                    .font(.system(size: 11, weight: .medium, design: .rounded))
                    .foregroundStyle(.secondary)
            }

            // Bold value
            HStack(alignment: .firstTextBaseline, spacing: 2) {
                Text("\(Int(current))")
                    .font(.system(size: 16, weight: .bold, design: .rounded))
                    .contentTransition(.numericText())
                    .animation(.spring(duration: 0.4), value: current)
                Text("g")
                    .font(.system(size: 11, design: .rounded))
                    .foregroundStyle(.secondary)
            }

            // Progress bar
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    RoundedRectangle(cornerRadius: 3)
                        .fill(color.opacity(0.12))
                        .frame(height: 5)
                    RoundedRectangle(cornerRadius: 3)
                        .fill(color)
                        .frame(width: geo.size.width * progress, height: 5)
                        .animation(.spring(duration: 0.6, bounce: 0.15), value: progress)
                }
            }
            .frame(height: 5)

            // Remaining
            Text("剩余 \(Int(remaining))g")
                .font(.system(size: 9, design: .rounded))
                .foregroundStyle(.tertiary)
        }
        .frame(maxWidth: .infinity)
    }
}
