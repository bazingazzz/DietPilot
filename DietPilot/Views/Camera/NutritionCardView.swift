//
//  NutritionCardView.swift
//  DietPilot
//
//  Created by bruce on 2/20/26.
//

import SwiftUI

/// 单个营养素卡片（参考图风格）
struct NutritionCardView: View {
    let icon: String
    let color: Color
    let value: String
    let unit: String
    let label: String

    var body: some View {
        VStack(spacing: 8) {
            // 图标
            Image(systemName: icon)
                .font(.system(size: 22, weight: .semibold))
                .foregroundColor(color)
                .frame(height: 28)

            // 数值
            HStack(alignment: .firstTextBaseline, spacing: 2) {
                Text(value)
                    .font(.system(.title2, design: .rounded, weight: .bold))
                    .foregroundStyle(.primary)
                Text(unit)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            // 标签
            Text(label)
                .font(.caption2)
                .foregroundStyle(.secondary)
                .textCase(.uppercase)
                .tracking(0.3)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 18)
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(Color(.secondarySystemGroupedBackground))
        )
    }
}

/// 2x2 营养网格（热量、蛋白质、碳水、脂肪）
struct NutritionGridView: View {
    let calories: Double
    let protein: Double
    let carbs: Double
    let fat: Double

    var body: some View {
        VStack(spacing: 12) {
            HStack(spacing: 12) {
                // 热量
                NutritionCardView(
                    icon: "flame.fill",
                    color: .orange,
                    value: String(format: "%.0f", calories),
                    unit: "kcal",
                    label: "Calories"
                )

                // 蛋白质
                NutritionCardView(
                    icon: "figure.strengthtraining.traditional",
                    color: .blue,
                    value: String(format: "%.0f", protein),
                    unit: "g",
                    label: "Protein"
                )
            }

            HStack(spacing: 12) {
                // 碳水
                NutritionCardView(
                    icon: "leaf.fill",
                    color: Color(red: 0.96, green: 0.65, blue: 0.14), // 橙色
                    value: String(format: "%.0f", carbs),
                    unit: "g",
                    label: "Carbs"
                )

                // 脂肪
                NutritionCardView(
                    icon: "drop.fill",
                    color: Color(red: 0.97, green: 0.53, blue: 0.70), // 粉色
                    value: String(format: "%.0f", fat),
                    unit: "g",
                    label: "Fat"
                )
            }
        }
    }
}

#Preview {
    VStack {
        NutritionGridView(
            calories: 450,
            protein: 20,
            carbs: 140,
            fat: 12
        )
        .padding()
    }
    .background(Color(.systemGroupedBackground))
}
