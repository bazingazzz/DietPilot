//
//  WeeklyReportGenerator.swift
//  DietPilot
//
//  Created by Claude Code on 2/22/26.
//

import Foundation
import SwiftData

/// 周报生成器 - 生成详细的周总结报告
actor WeeklyReportGenerator {

    private let modelContext: ModelContext
    private let contextBuilder: ContextBuilder

    init(modelContext: ModelContext) {
        self.modelContext = modelContext
        self.contextBuilder = ContextBuilder(modelContext: modelContext)
    }

    // MARK: - Public Methods

    /// 生成周报数据
    func generateWeeklyReport(for date: Date = Date()) async throws -> WeeklyReport {
        let calendar = Calendar.current

        // 计算本周和上周的时间范围
        let weekEnd = calendar.startOfDay(for: date)
        guard let weekStart = calendar.date(byAdding: .day, value: -6, to: weekEnd),
              let lastWeekStart = calendar.date(byAdding: .day, value: -7, to: weekStart),
              let lastWeekEnd = calendar.date(byAdding: .day, value: -1, to: weekStart) else {
            throw WeeklyReportError.dateCalculationFailed
        }

        // 获取本周数据
        let currentWeekData = try await fetchWeekData(start: weekStart, end: weekEnd)

        // 获取上周数据（用于对比）
        let lastWeekData = try await fetchWeekData(start: lastWeekStart, end: lastWeekEnd)

        // 获取用户目标
        guard let goal = try? modelContext.fetch(FetchDescriptor<DailyGoal>()).first,
              let profile = try? modelContext.fetch(FetchDescriptor<UserProfile>()).first else {
            throw WeeklyReportError.missingUserData
        }

        return WeeklyReport(
            weekStart: weekStart,
            weekEnd: weekEnd,
            currentWeek: currentWeekData,
            lastWeek: lastWeekData,
            goal: goal,
            userProfile: profile
        )
    }

    // MARK: - Private Methods

    /// 获取一周的数据
    private func fetchWeekData(start: Date, end: Date) async throws -> WeekData {
        // 获取食物记录
        let foodDescriptor = FetchDescriptor<FoodEntry>(
            predicate: #Predicate { entry in
                entry.date >= start && entry.date <= end
            },
            sortBy: [SortDescriptor(\.date)]
        )

        let foodEntries = try modelContext.fetch(foodDescriptor)

        // 获取体重记录
        let weightDescriptor = FetchDescriptor<WeightRecord>(
            predicate: #Predicate { record in
                record.date >= start && record.date <= end
            },
            sortBy: [SortDescriptor(\.date)]
        )

        let weightRecords = try modelContext.fetch(weightDescriptor)

        // 获取运动记录
        let exerciseDescriptor = FetchDescriptor<ExerciseRecord>(
            predicate: #Predicate { record in
                record.date >= start && record.date <= end
            },
            sortBy: [SortDescriptor(\.date)]
        )

        let exerciseRecords = try modelContext.fetch(exerciseDescriptor)

        // 计算统计数据
        let calendar = Calendar.current
        let daysWithFood = Set(foodEntries.map { calendar.startOfDay(for: $0.date) }).count

        let totalCalories = foodEntries.reduce(0.0) { $0 + $1.calories }
        let totalProtein = foodEntries.reduce(0.0) { $0 + $1.protein }
        let totalFat = foodEntries.reduce(0.0) { $0 + $1.fat }
        let totalCarb = foodEntries.reduce(0.0) { $0 + $1.carbohydrate }

        let avgCalories = daysWithFood > 0 ? totalCalories / Double(daysWithFood) : 0
        let avgProtein = daysWithFood > 0 ? totalProtein / Double(daysWithFood) : 0
        let avgFat = daysWithFood > 0 ? totalFat / Double(daysWithFood) : 0
        let avgCarb = daysWithFood > 0 ? totalCarb / Double(daysWithFood) : 0

        // 体重变化
        let startWeight = weightRecords.first?.weightKg ?? 0
        let endWeight = weightRecords.last?.weightKg ?? 0
        let weightChange = endWeight - startWeight

        // 运动统计
        let exerciseCount = exerciseRecords.count
        let totalCaloriesBurned = exerciseRecords.reduce(0.0) { $0 + $1.caloriesBurned }

        return WeekData(
            recordedDays: daysWithFood,
            totalCalories: totalCalories,
            avgCalories: avgCalories,
            avgProtein: avgProtein,
            avgFat: avgFat,
            avgCarb: avgCarb,
            startWeight: startWeight,
            endWeight: endWeight,
            weightChange: weightChange,
            exerciseCount: exerciseCount,
            totalCaloriesBurned: totalCaloriesBurned
        )
    }
}

// MARK: - Data Structures

/// 周数据
struct WeekData {
    let recordedDays: Int
    let totalCalories: Double
    let avgCalories: Double
    let avgProtein: Double
    let avgFat: Double
    let avgCarb: Double
    let startWeight: Double
    let endWeight: Double
    let weightChange: Double
    let exerciseCount: Int
    let totalCaloriesBurned: Double
}

/// 周报告
struct WeeklyReport {
    let weekStart: Date
    let weekEnd: Date
    let currentWeek: WeekData
    let lastWeek: WeekData
    let goal: DailyGoal
    let userProfile: UserProfile

    // MARK: - Computed Properties

    /// 本周与上周的对比
    var caloriesChange: Double {
        currentWeek.avgCalories - lastWeek.avgCalories
    }

    var proteinChange: Double {
        currentWeek.avgProtein - lastWeek.avgProtein
    }

    var weightChangeVsLastWeek: Double {
        currentWeek.weightChange - lastWeek.weightChange
    }

    /// 目标达成情况
    var calorieCompletionRate: Double {
        guard goal.calorieTarget > 0 else { return 0 }
        return (currentWeek.avgCalories / goal.calorieTarget) * 100
    }

    var proteinCompletionRate: Double {
        guard goal.proteinTarget > 0 else { return 0 }
        return (currentWeek.avgProtein / goal.proteinTarget) * 100
    }

    /// 是否达标
    var isCalorieOnTarget: Bool {
        abs(currentWeek.avgCalories - goal.calorieTarget) < goal.calorieTarget * 0.1
    }

    var isProteinOnTarget: Bool {
        currentWeek.avgProtein >= goal.proteinTarget * 0.9
    }

    var isWeightChangeHealthy: Bool {
        // 根据用户目标判断体重变化是否健康
        switch userProfile.dietGoalEnum {
        case .loseFat:
            return currentWeek.weightChange < 0 && currentWeek.weightChange >= -1.0  // 每周减重 0-1kg
        case .gainMuscle:
            return currentWeek.weightChange > 0 && currentWeek.weightChange <= 0.5  // 每周增重 0-0.5kg
        case .maintain:
            return abs(currentWeek.weightChange) < 0.5  // 体重波动 < 0.5kg
        }
    }

    /// 总体评分（0-100）
    var overallScore: Int {
        var score = 0

        // 饮食记录完整性（30分）
        score += min(30, currentWeek.recordedDays * 4)

        // 热量达标（25分）
        if isCalorieOnTarget {
            score += 25
        } else {
            let deviation = abs(currentWeek.avgCalories - goal.calorieTarget) / goal.calorieTarget
            score += max(0, Int(25 * (1 - deviation)))
        }

        // 蛋白质达标（25分）
        if isProteinOnTarget {
            score += 25
        } else {
            let rate = min(1.0, currentWeek.avgProtein / goal.proteinTarget)
            score += Int(25 * rate)
        }

        // 体重变化健康（20分）
        if isWeightChangeHealthy {
            score += 20
        }

        return min(100, score)
    }

    /// 等级评价
    var grade: String {
        switch overallScore {
        case 90...100: return "优秀 🌟"
        case 80..<90: return "良好 👍"
        case 70..<80: return "及格 ✓"
        case 60..<70: return "需努力 💪"
        default: return "待改进 📈"
        }
    }

    /// 生成摘要文本（用于 LLM 生成详细建议）
    func toSummaryText() -> String {
        let dateFormatter = DateFormatter()
        dateFormatter.dateStyle = .short

        return """
        ## 周报摘要（\(dateFormatter.string(from: weekStart)) - \(dateFormatter.string(from: weekEnd))）

        ### 营养摄入
        - 记录天数：\(currentWeek.recordedDays) / 7 天
        - 平均热量：\(Int(currentWeek.avgCalories)) kcal/天（目标 \(Int(goal.calorieTarget))）
        - 平均蛋白质：\(Int(currentWeek.avgProtein))g/天（目标 \(Int(goal.proteinTarget))g）
        - 平均脂肪：\(Int(currentWeek.avgFat))g/天（目标 \(Int(goal.fatTarget))g）
        - 平均碳水：\(Int(currentWeek.avgCarb))g/天（目标 \(Int(goal.carbTarget))g）

        ### 体重变化
        - 本周变化：\(String(format: "%.1f", currentWeek.weightChange))kg
        - 起始体重：\(String(format: "%.1f", currentWeek.startWeight))kg
        - 结束体重：\(String(format: "%.1f", currentWeek.endWeight))kg

        ### 运动情况
        - 运动次数：\(currentWeek.exerciseCount) 次
        - 消耗热量：\(Int(currentWeek.totalCaloriesBurned)) kcal

        ### 对比上周
        - 热量变化：\(caloriesChange > 0 ? "+" : "")\(Int(caloriesChange)) kcal/天
        - 蛋白质变化：\(proteinChange > 0 ? "+" : "")\(Int(proteinChange))g/天
        - 体重变化趋势：\(weightChangeVsLastWeek > 0 ? "减速" : "加速")

        ### 目标达成
        - 热量达标率：\(String(format: "%.0f", calorieCompletionRate))%
        - 蛋白质达标率：\(String(format: "%.0f", proteinCompletionRate))%
        - 体重变化健康：\(isWeightChangeHealthy ? "是" : "否")

        ### 总体评价
        - 评分：\(overallScore) / 100
        - 等级：\(grade)
        """
    }
}

// MARK: - Errors

enum WeeklyReportError: LocalizedError {
    case dateCalculationFailed
    case missingUserData
    case insufficientData

    var errorDescription: String? {
        switch self {
        case .dateCalculationFailed:
            return "日期计算失败"
        case .missingUserData:
            return "缺少用户数据"
        case .insufficientData:
            return "数据不足，无法生成周报"
        }
    }
}
