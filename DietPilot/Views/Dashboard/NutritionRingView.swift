//
//  NutritionRingView.swift
//  DietPilot
//
//  Created by bruce on 2/20/26.
//

import SwiftUI

struct CircularProgressView: View {
    let progress: Double
    let color: Color
    let lineWidth: CGFloat
    let size: CGFloat

    var body: some View {
        ZStack {
            Circle()
                .stroke(color.opacity(0.2), lineWidth: lineWidth)
                .frame(width: size, height: size)
            Circle()
                .trim(from: 0, to: progress)
                .stroke(color, style: StrokeStyle(lineWidth: lineWidth, lineCap: .round))
                .frame(width: size, height: size)
                .rotationEffect(.degrees(-90))
                .animation(.easeInOut(duration: 0.8), value: progress)
        }
    }
}

struct NutritionRingView: View {
    let protein: Double
    let fat: Double
    let carb: Double
    let proteinGoal: Double
    let fatGoal: Double
    let carbGoal: Double

    private struct NutrientInfo: Identifiable {
        let id = UUID()
        let label: String
        let unit: String
        let value: Double
        let goal: Double
        let color: Color
    }

    private var nutrients: [NutrientInfo] {
        [
            NutrientInfo(label: "蛋白质", unit: "g", value: protein, goal: proteinGoal, color: .blue),
            NutrientInfo(label: "脂肪",   unit: "g", value: fat,     goal: fatGoal,     color: .orange),
            NutrientInfo(label: "碳水",   unit: "g", value: carb,    goal: carbGoal,    color: .green),
        ]
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("营养素")
                .font(.headline)

            HStack(spacing: 24) {
                ZStack {
                    ForEach(Array(nutrients.enumerated()), id: \.offset) { index, nutrient in
                        let size = CGFloat(88 - index * 22)
                        CircularProgressView(
                            progress: min(nutrient.value / max(nutrient.goal, 1), 1.0),
                            color: nutrient.color,
                            lineWidth: 9,
                            size: size
                        )
                    }
                }
                .frame(width: 100, height: 100)

                VStack(alignment: .leading, spacing: 8) {
                    ForEach(nutrients) { nutrient in
                        HStack(spacing: 8) {
                            RoundedRectangle(cornerRadius: 3)
                                .fill(nutrient.color)
                                .frame(width: 10, height: 10)
                            Text(nutrient.label)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                            Spacer()
                            Text("\(Int(nutrient.value))/\(Int(nutrient.goal))\(nutrient.unit)")
                                .font(.caption)
                                .monospacedDigit()
                                .foregroundStyle(nutrient.value > nutrient.goal ? .red : .primary)
                        }
                    }
                }
            }
        }
        .padding()
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 16))
    }
}

#Preview {
    NutritionRingView(
        protein: 80, fat: 40, carb: 150,
        proteinGoal: 150, fatGoal: 67, carbGoal: 250
    )
    .padding()
}
