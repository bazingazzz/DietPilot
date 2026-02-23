//
//  WeeklyReportView.swift
//  DietPilot
//
//  Created by Claude Code on 2/22/26.
//

import SwiftUI
import Charts

/// 周报视图 - 展示详细的周总结
struct WeeklyReportView: View {
    let report: WeeklyReport

    var body: some View {
        ScrollView {
            VStack(spacing: 24) {
                // 头部：总体评价
                headerSection

                // 营养摄入分析
                nutritionSection

                // 体重变化
                weightSection

                // 运动统计
                exerciseSection

                // 对比上周
                comparisonSection

                // 下周建议（TODO: 从 LLM 生成）
                suggestionSection
            }
            .padding()
        }
        .navigationTitle("本周总结")
        .navigationBarTitleDisplayMode(.large)
    }

    // MARK: - Header Section

    private var headerSection: some View {
        VStack(spacing: 16) {
            // 日期范围
            Text("\(formattedDate(report.weekStart)) - \(formattedDate(report.weekEnd))")
                .font(.subheadline)
                .foregroundStyle(.secondary)

            // 评分环形图
            ZStack {
                Circle()
                    .stroke(Color.gray.opacity(0.2), lineWidth: 20)
                    .frame(width: 150, height: 150)

                Circle()
                    .trim(from: 0, to: Double(report.overallScore) / 100)
                    .stroke(scoreColor, style: StrokeStyle(lineWidth: 20, lineCap: .round))
                    .frame(width: 150, height: 150)
                    .rotationEffect(.degrees(-90))
                    .animation(.easeInOut, value: report.overallScore)

                VStack(spacing: 4) {
                    Text("\(report.overallScore)")
                        .font(.system(size: 48, weight: .bold))
                    Text("分")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            .padding(.vertical)

            // 等级评价
            Text(report.grade)
                .font(.title2.bold())
                .foregroundStyle(scoreColor)

            // 记录完整性
            HStack(spacing: 4) {
                Image(systemName: "checkmark.circle.fill")
                    .foregroundStyle(.green)
                Text("记录了 \(report.currentWeek.recordedDays) / 7 天")
                    .font(.subheadline)
            }
        }
        .frame(maxWidth: .infinity)
        .padding()
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(Color(.secondarySystemGroupedBackground))
        )
    }

    // MARK: - Nutrition Section

    private var nutritionSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            sectionTitle("营养摄入", icon: "chart.bar.fill")

            // 热量
            ProgressRow(
                label: "热量",
                value: "\(Int(report.currentWeek.avgCalories)) kcal",
                target: "\(Int(report.goal.calorieTarget)) kcal",
                progress: report.calorieCompletionRate / 100,
                color: report.isCalorieOnTarget ? .green : .orange
            )

            // 蛋白质
            ProgressRow(
                label: "蛋白质",
                value: "\(Int(report.currentWeek.avgProtein))g",
                target: "\(Int(report.goal.proteinTarget))g",
                progress: report.proteinCompletionRate / 100,
                color: report.isProteinOnTarget ? .green : .orange
            )

            // 脂肪
            ProgressRow(
                label: "脂肪",
                value: "\(Int(report.currentWeek.avgFat))g",
                target: "\(Int(report.goal.fatTarget))g",
                progress: report.currentWeek.avgFat / report.goal.fatTarget,
                color: .blue
            )

            // 碳水化合物
            ProgressRow(
                label: "碳水",
                value: "\(Int(report.currentWeek.avgCarb))g",
                target: "\(Int(report.goal.carbTarget))g",
                progress: report.currentWeek.avgCarb / report.goal.carbTarget,
                color: .purple
            )
        }
        .padding()
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(Color(.secondarySystemGroupedBackground))
        )
    }

    // MARK: - Weight Section

    private var weightSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            sectionTitle("体重变化", icon: "scalemass.fill")

            HStack(spacing: 20) {
                VStack(alignment: .leading) {
                    Text("起始")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Text("\(String(format: "%.1f", report.currentWeek.startWeight)) kg")
                        .font(.title3.bold())
                }

                Image(systemName: "arrow.right")
                    .foregroundStyle(.secondary)

                VStack(alignment: .leading) {
                    Text("结束")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Text("\(String(format: "%.1f", report.currentWeek.endWeight)) kg")
                        .font(.title3.bold())
                }

                Spacer()

                VStack(alignment: .trailing) {
                    Text("变化")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    HStack(spacing: 4) {
                        Image(systemName: weightChangeIcon)
                        Text(String(format: "%.1f kg", abs(report.currentWeek.weightChange)))
                    }
                    .font(.title3.bold())
                    .foregroundStyle(weightChangeColor)
                }
            }

            if report.isWeightChangeHealthy {
                HStack {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundStyle(.green)
                    Text("体重变化符合健康目标")
                        .font(.subheadline)
                }
            } else {
                HStack {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .foregroundStyle(.orange)
                    Text("体重变化需要调整")
                        .font(.subheadline)
                }
            }
        }
        .padding()
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(Color(.secondarySystemGroupedBackground))
        )
    }

    // MARK: - Exercise Section

    private var exerciseSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            sectionTitle("运动统计", icon: "figure.run")

            HStack(spacing: 40) {
                VStack(alignment: .leading) {
                    Text("运动次数")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    HStack(spacing: 4) {
                        Text("\(report.currentWeek.exerciseCount)")
                            .font(.title2.bold())
                        Text("次")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                }

                VStack(alignment: .leading) {
                    Text("消耗热量")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    HStack(spacing: 4) {
                        Text("\(Int(report.currentWeek.totalCaloriesBurned))")
                            .font(.title2.bold())
                        Text("kcal")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                }

                Spacer()
            }
        }
        .padding()
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(Color(.secondarySystemGroupedBackground))
        )
    }

    // MARK: - Comparison Section

    private var comparisonSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            sectionTitle("对比上周", icon: "arrow.left.arrow.right")

            ComparisonRow(
                label: "热量",
                change: report.caloriesChange,
                unit: "kcal",
                isPositiveGood: false
            )

            ComparisonRow(
                label: "蛋白质",
                change: report.proteinChange,
                unit: "g",
                isPositiveGood: true
            )

            ComparisonRow(
                label: "体重变化",
                change: report.weightChangeVsLastWeek,
                unit: "kg",
                isPositiveGood: report.userProfile.dietGoalEnum == .gainMuscle
            )
        }
        .padding()
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(Color(.secondarySystemGroupedBackground))
        )
    }

    // MARK: - Suggestion Section

    private var suggestionSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            sectionTitle("下周建议", icon: "lightbulb.fill")

            Text(generateSuggestions())
                .font(.body)
                .foregroundStyle(.secondary)
        }
        .padding()
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(Color(.secondarySystemGroupedBackground))
        )
    }

    // MARK: - Helper Views

    private func sectionTitle(_ text: String, icon: String) -> some View {
        HStack(spacing: 8) {
            Image(systemName: icon)
                .foregroundStyle(.blue)
            Text(text)
                .font(.headline)
        }
    }

    // MARK: - Computed Properties

    private var scoreColor: Color {
        switch report.overallScore {
        case 90...100: return .green
        case 80..<90: return .blue
        case 70..<80: return .orange
        default: return .red
        }
    }

    private var weightChangeIcon: String {
        if report.currentWeek.weightChange > 0 {
            return "arrow.up.circle.fill"
        } else if report.currentWeek.weightChange < 0 {
            return "arrow.down.circle.fill"
        } else {
            return "minus.circle.fill"
        }
    }

    private var weightChangeColor: Color {
        switch report.userProfile.dietGoalEnum {
        case .loseFat:
            return report.currentWeek.weightChange < 0 ? .green : .orange
        case .gainMuscle:
            return report.currentWeek.weightChange > 0 ? .green : .orange
        case .maintain:
            return abs(report.currentWeek.weightChange) < 0.5 ? .green : .orange
        }
    }

    // MARK: - Helper Methods

    private func formattedDate(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "M月d日"
        return formatter.string(from: date)
    }

    private func generateSuggestions() -> String {
        var suggestions: [String] = []

        // 根据数据生成简单建议
        if !report.isCalorieOnTarget {
            if report.currentWeek.avgCalories > report.goal.calorieTarget {
                suggestions.append("热量摄入略高，建议减少油脂摄入")
            } else {
                suggestions.append("热量摄入不足，可适当增加健康食物")
            }
        }

        if !report.isProteinOnTarget {
            suggestions.append("蛋白质摄入不足，建议增加瘦肉、鱼类或豆制品")
        }

        if report.currentWeek.exerciseCount < 3 {
            suggestions.append("运动频率偏低，建议每周至少运动 3-4 次")
        }

        if report.currentWeek.recordedDays < 7 {
            suggestions.append("记录完整性有待提高，坚持每天记录效果更好")
        }

        if suggestions.isEmpty {
            suggestions.append("做得很棒！继续保持当前的健康习惯。")
        }

        return suggestions.joined(separator: "\n\n")
    }
}

// MARK: - Supporting Views

struct ProgressRow: View {
    let label: String
    let value: String
    let target: String
    let progress: Double
    let color: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(label)
                    .font(.subheadline)
                Spacer()
                Text(value)
                    .font(.subheadline.bold())
                Text("/ \(target)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            GeometryReader { geometry in
                ZStack(alignment: .leading) {
                    RoundedRectangle(cornerRadius: 4)
                        .fill(Color.gray.opacity(0.2))
                        .frame(height: 8)

                    RoundedRectangle(cornerRadius: 4)
                        .fill(color)
                        .frame(width: geometry.size.width * min(1.0, progress), height: 8)
                        .animation(.easeInOut, value: progress)
                }
            }
            .frame(height: 8)
        }
    }
}

struct ComparisonRow: View {
    let label: String
    let change: Double
    let unit: String
    let isPositiveGood: Bool

    var body: some View {
        HStack {
            Text(label)
                .font(.subheadline)

            Spacer()

            HStack(spacing: 4) {
                Image(systemName: iconName)
                    .foregroundStyle(changeColor)
                Text("\(change > 0 ? "+" : "")\(String(format: "%.1f", change)) \(unit)")
                    .font(.subheadline.bold())
                    .foregroundStyle(changeColor)
            }
        }
    }

    private var iconName: String {
        if change > 0 {
            return "arrow.up"
        } else if change < 0 {
            return "arrow.down"
        } else {
            return "minus"
        }
    }

    private var changeColor: Color {
        if change == 0 { return .gray }

        let isPositive = change > 0
        return (isPositive && isPositiveGood) || (!isPositive && !isPositiveGood) ? .green : .orange
    }
}

// MARK: - Preview

#Preview {
    let goal = DailyGoal()
    goal.calorieTarget = 1800
    goal.proteinTarget = 150
    goal.fatTarget = 50
    goal.carbTarget = 200

    let profile = UserProfile()

    return NavigationStack {
        WeeklyReportView(
            report: WeeklyReport(
                weekStart: Date().addingTimeInterval(-6 * 24 * 3600),
                weekEnd: Date(),
                currentWeek: WeekData(
                    recordedDays: 6,
                    totalCalories: 12600,
                    avgCalories: 1800,
                    avgProtein: 140,
                    avgFat: 60,
                    avgCarb: 200,
                    startWeight: 72.5,
                    endWeight: 71.9,
                    weightChange: -0.6,
                    exerciseCount: 5,
                    totalCaloriesBurned: 2100
                ),
                lastWeek: WeekData(
                    recordedDays: 7,
                    totalCalories: 13300,
                    avgCalories: 1900,
                    avgProtein: 130,
                    avgFat: 65,
                    avgCarb: 220,
                    startWeight: 73.1,
                    endWeight: 72.5,
                    weightChange: -0.6,
                    exerciseCount: 4,
                    totalCaloriesBurned: 1800
                ),
                goal: goal,
                userProfile: profile
            )
        )
    }
}
