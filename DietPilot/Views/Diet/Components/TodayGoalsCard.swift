//
//  TodayGoalsCard.swift
//  DietPilot
//
//  Created by bruce on 2/20/26.
//

import SwiftUI

struct TodayGoalsCard: View {
    let totalCalories: Double
    let calorieTarget: Double
    let totalProtein: Double
    let proteinTarget: Double
    let totalCarb: Double
    let carbTarget: Double
    let totalFat: Double
    let fatTarget: Double
    let entryCount: Int

    private var calorieProgress: Double {
        min(totalCalories / max(calorieTarget, 1), 1.0)
    }

    private var progressColor: Color {
        switch calorieProgress {
        case ..<0.5:  return .green
        case ..<0.85: return .blue
        case ..<1.0:  return .orange
        default:      return .red
        }
    }

    var body: some View {
        VStack(spacing: 16) {
            // Top half: Ring + Summary
            HStack(spacing: 20) {
                // Calorie ring - 96×96 with AngularGradient
                ZStack {
                    Circle()
                        .stroke(Color(.systemFill), lineWidth: 10)

                    Circle()
                        .trim(from: 0, to: calorieProgress)
                        .stroke(
                            AngularGradient(
                                colors: [progressColor, progressColor.opacity(0.6), progressColor],
                                center: .center,
                                startAngle: .degrees(-90),
                                endAngle: .degrees(-90 + 360 * calorieProgress)
                            ),
                            style: StrokeStyle(lineWidth: 10, lineCap: .round)
                        )
                        .rotationEffect(.degrees(-90))
                        .animation(.spring(duration: 0.8, bounce: 0.2), value: calorieProgress)

                    VStack(spacing: 1) {
                        Text("\(Int(totalCalories))")
                            .font(.system(size: 22, weight: .bold, design: .rounded))
                            .contentTransition(.numericText())
                            .animation(.spring(duration: 0.5), value: totalCalories)
                        Text("千卡")
                            .font(.system(size: 10, design: .rounded))
                            .foregroundStyle(.secondary)
                    }
                }
                .frame(width: 96, height: 96)

                // Right side summary
                VStack(alignment: .leading, spacing: 8) {
                    let remaining = calorieTarget - totalCalories
                    if remaining > 0 {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("剩余")
                                .font(.system(size: 11, design: .rounded))
                                .foregroundStyle(.secondary)
                            HStack(alignment: .firstTextBaseline, spacing: 3) {
                                Text("\(Int(remaining))")
                                    .font(.system(size: 28, weight: .bold, design: .rounded))
                                    .contentTransition(.numericText())
                                    .animation(.spring(duration: 0.5), value: remaining)
                                Text("千卡")
                                    .font(.system(size: 12, design: .rounded))
                                    .foregroundStyle(.secondary)
                            }
                        }
                    } else {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("已超出")
                                .font(.system(size: 11, design: .rounded))
                                .foregroundStyle(.red)
                            HStack(alignment: .firstTextBaseline, spacing: 3) {
                                Text("\(Int(-remaining))")
                                    .font(.system(size: 28, weight: .bold, design: .rounded))
                                    .foregroundStyle(.red)
                                    .contentTransition(.numericText())
                                    .animation(.spring(duration: 0.5), value: remaining)
                                Text("千卡")
                                    .font(.system(size: 12, design: .rounded))
                                    .foregroundStyle(.red.opacity(0.7))
                            }
                        }
                    }

                    Text("目标 \(Int(calorieTarget)) 千卡 · \(entryCount) 条记录")
                        .font(.system(size: 11, design: .rounded))
                        .foregroundStyle(.tertiary)
                }

                Spacer()
            }

            // Macro bars
            HStack(spacing: 16) {
                AnimatedMacroBarItem(
                    name: "蛋白质",
                    current: totalProtein,
                    target: proteinTarget,
                    color: .blue,
                    icon: "figure.strengthtraining.traditional"
                )
                AnimatedMacroBarItem(
                    name: "碳水",
                    current: totalCarb,
                    target: carbTarget,
                    color: .green,
                    icon: "leaf.fill"
                )
                AnimatedMacroBarItem(
                    name: "脂肪",
                    current: totalFat,
                    target: fatTarget,
                    color: .orange,
                    icon: "drop.fill"
                )
            }
        }
        .padding(16)
        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 20))
        .shadow(color: .black.opacity(0.04), radius: 12, y: 4)
    }
}
