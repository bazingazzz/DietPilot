//
//  EffectEvaluator.swift
//  DietPilot
//
//  Created by Claude Code on 2/22/26.
//

import Foundation
import SwiftData

/// 效果评估器 - 评估建议的实际效果
actor EffectEvaluator {

    private let modelContext: ModelContext

    init(modelContext: ModelContext) {
        self.modelContext = modelContext
    }

    // MARK: - Public Methods

    /// 评估建议效果（7 天后自动调用）
    func evaluateInsight(_ execution: InsightExecution) async {
        print("🔍 开始评估建议效果: \(execution.insightSummary)")

        // 根据建议类型选择评估策略
        guard let insightType = InsightType(rawValue: execution.insightType) else {
            execution.setEffectRating(.unknown, details: "未知建议类型")
            try? modelContext.save()
            return
        }

        switch insightType {
        case .nutrition:
            await evaluateNutritionInsight(execution)
        case .exercise:
            await evaluateExerciseInsight(execution)
        case .health:
            await evaluateHealthInsight(execution)
        case .progress:
            await evaluateProgressInsight(execution)
        }

        try? modelContext.save()
        print("✅ 评估完成: \(execution.effectRating ?? "unknown")")
    }

    /// 批量评估待评估的建议
    func evaluatePendingInsights() async {
        let descriptor = FetchDescriptor<InsightExecution>(
            predicate: #Predicate { execution in
                execution.status == "executed" &&
                execution.evaluatedAt == nil
            }
        )

        guard let executions = try? modelContext.fetch(descriptor) else {
            return
        }

        let pendingEvaluations = executions.filter { $0.shouldEvaluate }

        print("📊 待评估建议数: \(pendingEvaluations.count)")

        for execution in pendingEvaluations {
            await evaluateInsight(execution)
        }
    }

    // MARK: - Private Evaluation Methods

    /// 评估营养建议效果
    private func evaluateNutritionInsight(_ execution: InsightExecution) async {
        guard let executedAt = execution.executedAt else {
            execution.setEffectRating(.unknown, details: "执行时间未知")
            return
        }

        // 获取执行前 7 天和执行后 7 天的数据
        let calendar = Calendar.current
        let beforeStart = calendar.date(byAdding: .day, value: -7, to: executedAt)!
        let afterEnd = calendar.date(byAdding: .day, value: 7, to: executedAt)!

        // 获取食物记录
        let foodDescriptor = FetchDescriptor<FoodEntry>(
            predicate: #Predicate { entry in
                entry.date >= beforeStart && entry.date <= afterEnd
            },
            sortBy: [SortDescriptor(\.date)]
        )

        guard let entries = try? modelContext.fetch(foodDescriptor) else {
            execution.setEffectRating(.unknown, details: "数据不足")
            return
        }

        // 分组：执行前 vs 执行后
        let beforeEntries = entries.filter { $0.date < executedAt }
        let afterEntries = entries.filter { $0.date >= executedAt }

        if beforeEntries.isEmpty || afterEntries.isEmpty {
            execution.setEffectRating(.unknown, details: "数据不足")
            return
        }

        // 计算平均值
        let beforeAvgCalories = beforeEntries.reduce(0.0) { $0 + $1.calories } / Double(beforeEntries.count)
        let afterAvgCalories = afterEntries.reduce(0.0) { $0 + $1.calories } / Double(afterEntries.count)

        let beforeAvgProtein = beforeEntries.reduce(0.0) { $0 + $1.protein } / Double(beforeEntries.count)
        let afterAvgProtein = afterEntries.reduce(0.0) { $0 + $1.protein } / Double(afterEntries.count)

        // 获取目标
        guard let goal = try? modelContext.fetch(FetchDescriptor<DailyGoal>()).first else {
            execution.setEffectRating(.unknown, details: "未设置目标")
            return
        }

        // 评估改善情况
        let calorieImprovement = evaluateTargetAlignment(
            beforeValue: beforeAvgCalories,
            afterValue: afterAvgCalories,
            target: goal.calorieTarget
        )

        let proteinImprovement = evaluateTargetAlignment(
            beforeValue: beforeAvgProtein,
            afterValue: afterAvgProtein,
            target: goal.proteinTarget
        )

        // 综合评分
        let details = """
        执行前平均: \(Int(beforeAvgCalories)) kcal, 蛋白质 \(Int(beforeAvgProtein))g
        执行后平均: \(Int(afterAvgCalories)) kcal, 蛋白质 \(Int(afterAvgProtein))g
        目标: \(Int(goal.calorieTarget)) kcal, 蛋白质 \(Int(goal.proteinTarget))g
        """

        if calorieImprovement && proteinImprovement {
            execution.setEffectRating(.improved, details: details)
        } else if !calorieImprovement && !proteinImprovement {
            execution.setEffectRating(.worsened, details: details)
        } else {
            execution.setEffectRating(.noChange, details: details)
        }
    }

    /// 评估运动建议效果
    private func evaluateExerciseInsight(_ execution: InsightExecution) async {
        guard let executedAt = execution.executedAt else {
            execution.setEffectRating(.unknown, details: "执行时间未知")
            return
        }

        let calendar = Calendar.current
        let beforeStart = calendar.date(byAdding: .day, value: -7, to: executedAt)!
        let afterEnd = calendar.date(byAdding: .day, value: 7, to: executedAt)!

        // 获取运动记录
        let exerciseDescriptor = FetchDescriptor<ExerciseRecord>(
            predicate: #Predicate { record in
                record.date >= beforeStart && record.date <= afterEnd
            }
        )

        guard let records = try? modelContext.fetch(exerciseDescriptor) else {
            execution.setEffectRating(.unknown, details: "数据不足")
            return
        }

        let beforeRecords = records.filter { $0.date < executedAt }
        let afterRecords = records.filter { $0.date >= executedAt }

        let beforeCount = beforeRecords.count
        let afterCount = afterRecords.count

        let beforeCalories = beforeRecords.reduce(0.0) { $0 + $1.caloriesBurned }
        let afterCalories = afterRecords.reduce(0.0) { $0 + $1.caloriesBurned }

        let details = """
        执行前: \(beforeCount) 次运动, 消耗 \(Int(beforeCalories)) kcal
        执行后: \(afterCount) 次运动, 消耗 \(Int(afterCalories)) kcal
        """

        if afterCount > beforeCount || afterCalories > beforeCalories {
            execution.setEffectRating(.improved, details: details)
        } else if afterCount < beforeCount && afterCalories < beforeCalories {
            execution.setEffectRating(.worsened, details: details)
        } else {
            execution.setEffectRating(.noChange, details: details)
        }
    }

    /// 评估健康建议效果
    private func evaluateHealthInsight(_ execution: InsightExecution) async {
        guard let executedAt = execution.executedAt else {
            execution.setEffectRating(.unknown, details: "执行时间未知")
            return
        }

        let calendar = Calendar.current
        let beforeDate = calendar.date(byAdding: .day, value: -1, to: executedAt)!
        let afterDate = calendar.date(byAdding: .day, value: 7, to: executedAt)!

        // 获取体重记录
        let weightDescriptor = FetchDescriptor<WeightRecord>(
            predicate: #Predicate { record in
                record.date >= beforeDate && record.date <= afterDate
            },
            sortBy: [SortDescriptor(\.date)]
        )

        guard let records = try? modelContext.fetch(weightDescriptor),
              records.count >= 2 else {
            execution.setEffectRating(.unknown, details: "体重数据不足")
            return
        }

        let beforeWeight = records.first!.weightKg
        let afterWeight = records.last!.weightKg
        let change = afterWeight - beforeWeight

        // 获取用户目标
        guard let profile = try? modelContext.fetch(FetchDescriptor<UserProfile>()).first else {
            execution.setEffectRating(.unknown, details: "未设置用户档案")
            return
        }

        let details = "体重变化: \(String(format: "%.1f", beforeWeight))kg → \(String(format: "%.1f", afterWeight))kg"

        // 根据用户目标评估
        switch profile.dietGoalEnum {
        case .loseFat:
            if change < 0 {
                execution.setEffectRating(.improved, details: details)
            } else if change > 0 {
                execution.setEffectRating(.worsened, details: details)
            } else {
                execution.setEffectRating(.noChange, details: details)
            }
        case .gainMuscle:
            if change > 0 {
                execution.setEffectRating(.improved, details: details)
            } else if change < 0 {
                execution.setEffectRating(.worsened, details: details)
            } else {
                execution.setEffectRating(.noChange, details: details)
            }
        case .maintain:
            if abs(change) < 0.5 {
                execution.setEffectRating(.improved, details: details)
            } else {
                execution.setEffectRating(.worsened, details: details)
            }
        }
    }

    /// 评估进度建议效果（周总结等）
    private func evaluateProgressInsight(_ execution: InsightExecution) async {
        // 进度报告本身不需要效果评估，但可以统计查看率
        execution.setEffectRating(.improved, details: "进度报告已查看")
    }

    // MARK: - Helper Methods

    /// 评估数值是否更接近目标
    private func evaluateTargetAlignment(
        beforeValue: Double,
        afterValue: Double,
        target: Double
    ) -> Bool {
        let beforeDiff = abs(beforeValue - target)
        let afterDiff = abs(afterValue - target)

        return afterDiff < beforeDiff
    }
}
