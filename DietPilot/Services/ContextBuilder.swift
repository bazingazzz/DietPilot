//
//  ContextBuilder.swift
//  DietPilot
//
//  Created by Claude Code on 2/22/26.
//

import Foundation
import SwiftData

/// Context 构建器 - 从 SwiftData 聚合数据，构建传递给 LLM 的 Context
actor ContextBuilder {

    private let modelContext: ModelContext
    private let optimizer: ContextOptimizer
    private let store: ContextStore

    init(modelContext: ModelContext) {
        self.modelContext = modelContext
        self.optimizer = ContextOptimizer(modelContext: modelContext)
        self.store = ContextStore(modelContext: modelContext)
    }

    // MARK: - Public Methods

    /// 构建餐后分析 Context（优化版）
    func buildMealAnalysisContext(for entry: FoodEntry) async -> String {
        // 检查是否有缓存的快照
        if let snapshot = await store.getValidSnapshot(for: .mealAnalysis, maxAge: 1) {
            print("✅ 使用缓存的 Context 快照（\(snapshot.tokenCount) tokens）")
            return snapshot.compressedContext
        }

        var context = ""

        // 1. 用户基础信息
        context += await buildUserProfileSection()

        // 2. 今日营养摄入
        context += await buildTodayNutritionSection(currentEntry: entry)

        // 3. 最近 3 天营养历史（压缩版）
        context += await buildCompressedNutritionHistory(days: 3)

        // 4. 目标与计算数据
        context += await buildGoalsSection()

        // 5. 保存快照
        let tokenCount = await optimizer.estimateTokenCount(context)
        _ = await store.saveSnapshot(
            context: context,
            scenario: .mealAnalysis,
            tokenCount: tokenCount
        )

        print("✅ 构建餐后分析 Context（\(tokenCount) tokens）")

        return context
    }

    /// 构建周总结 Context
    func buildWeeklyReviewContext() async -> String {
        // 检查是否有缓存的快照
        if let snapshot = await store.getValidSnapshot(for: .weeklyReview, maxAge: 24) {
            print("✅ 使用缓存的周总结 Context 快照（\(snapshot.tokenCount) tokens）")
            return snapshot.compressedContext
        }

        var context = ""

        // 1. 用户基础信息
        context += await buildUserProfileSection()

        // 2. 本周营养数据（7 天）
        context += await buildWeeklyNutritionSection()

        // 3. 本周运动数据
        context += await buildWeeklyExerciseSection()

        // 4. 本周体重变化
        context += await buildWeeklyWeightSection()

        // 5. 目标完成度
        context += await buildGoalCompletionSection()

        // 6. 上周对比
        context += await buildWeeklyComparisonSection()

        // 7. 保存快照
        let tokenCount = await optimizer.estimateTokenCount(context)
        _ = await store.saveSnapshot(
            context: context,
            scenario: .weeklyReview,
            tokenCount: tokenCount
        )

        print("✅ 构建周总结 Context（\(tokenCount) tokens）")

        return context
    }

    /// 构建异常检测 Context
    func buildPatternDetectionContext() async -> String {
        // 检查是否有缓存的快照
        if let snapshot = await store.getValidSnapshot(for: .patternDetection, maxAge: 12) {
            print("✅ 使用缓存的异常检测 Context 快照（\(snapshot.tokenCount) tokens）")
            return snapshot.compressedContext
        }

        var context = ""

        // 1. 用户基础信息
        context += await buildUserProfileSection()

        // 2. 最近 7 天营养趋势（检测异常模式）
        context += await buildNutritionTrendSection(days: 7)

        // 3. 目标对比
        context += await buildGoalsSection()

        // 4. 保存快照
        let tokenCount = await optimizer.estimateTokenCount(context)
        _ = await store.saveSnapshot(
            context: context,
            scenario: .patternDetection,
            tokenCount: tokenCount
        )

        print("✅ 构建异常检测 Context（\(tokenCount) tokens）")

        return context
    }

    // MARK: - Private Methods

    /// 构建用户档案部分
    private func buildUserProfileSection() async -> String {
        let descriptor = FetchDescriptor<UserProfile>()
        guard let profile = try? modelContext.fetch(descriptor).first else {
            return "## 用户信息\n未设置用户档案\n\n"
        }

        let bmr = CalorieCalculator.bmr(
            gender: profile.genderEnum,
            weightKg: profile.weightKg,
            heightCm: profile.heightCm,
            age: profile.age
        )

        let tdee = CalorieCalculator.tdee(
            bmr: bmr,
            activityLevel: profile.activityLevelEnum
        )

        return """
        ## 用户信息
        年龄 \(profile.age) 岁，\(profile.genderEnum.displayName)，身高 \(Int(profile.heightCm))cm，体重 \(String(format: "%.1f", profile.weightKg))kg
        目标：\(profile.dietGoalEnum.displayName)
        活动水平：\(profile.activityLevelEnum.displayName)
        BMR: \(Int(bmr)) kcal/天
        TDEE: \(Int(tdee)) kcal/天

        """
    }

    /// 构建今日营养摄入部分
    private func buildTodayNutritionSection(currentEntry: FoodEntry) async -> String {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())

        let descriptor = FetchDescriptor<FoodEntry>(
            predicate: #Predicate { entry in
                entry.date >= today
            }
        )

        guard let entries = try? modelContext.fetch(descriptor) else {
            return "## 今日已摄入\n暂无数据\n\n"
        }

        let totalCalories = entries.reduce(0.0) { $0 + $1.calories }
        let totalProtein = entries.reduce(0.0) { $0 + $1.protein }
        let totalFat = entries.reduce(0.0) { $0 + $1.fat }
        let totalCarb = entries.reduce(0.0) { $0 + $1.carbohydrate }

        var section = """
        ## 今日已摄入（截至目前）
        总热量：\(Int(totalCalories)) kcal
        蛋白质：\(Int(totalProtein))g
        脂肪：\(Int(totalFat))g
        碳水：\(Int(totalCarb))g

        详细记录：
        """

        for entry in entries.sorted(by: { $0.date < $1.date }) {
            section += "\n- \(entry.mealTypeEnum.displayName)：\(entry.foodName)，\(Int(entry.calories)) kcal，P\(Int(entry.protein))g/F\(Int(entry.fat))g/C\(Int(entry.carbohydrate))g"
        }

        section += "\n\n"
        return section
    }

    /// 构建最近几天营养历史部分
    private func buildRecentNutritionSection(days: Int) async -> String {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        let startDate = calendar.date(byAdding: .day, value: -days, to: today)!

        let descriptor = FetchDescriptor<FoodEntry>(
            predicate: #Predicate { entry in
                entry.date >= startDate && entry.date < today
            }
        )

        guard let entries = try? modelContext.fetch(descriptor) else {
            return "## 最近 \(days) 天营养历史\n暂无数据\n\n"
        }

        // 按日期分组
        let groupedByDate = Dictionary(grouping: entries) { entry in
            calendar.startOfDay(for: entry.date)
        }

        var section = "## 最近 \(days) 天营养历史\n"

        let sortedDates = groupedByDate.keys.sorted(by: >)
        for date in sortedDates.prefix(days) {
            guard let dayEntries = groupedByDate[date] else { continue }

            let totalCalories = dayEntries.reduce(0.0) { $0 + $1.calories }
            let totalProtein = dayEntries.reduce(0.0) { $0 + $1.protein }

            let formatter = DateFormatter()
            formatter.dateFormat = "M月d日"
            let dateString = formatter.string(from: date)

            section += "- \(dateString)：\(Int(totalCalories)) kcal，蛋白质 \(Int(totalProtein))g\n"
        }

        section += "\n"
        return section
    }

    /// 构建目标部分
    private func buildGoalsSection() async -> String {
        let descriptor = FetchDescriptor<DailyGoal>()
        guard let goal = try? modelContext.fetch(descriptor).first else {
            return "## 目标\n未设置目标\n\n"
        }

        return """
        ## 每日目标
        热量目标：\(Int(goal.calorieTarget)) kcal
        蛋白质目标：\(Int(goal.proteinTarget))g
        脂肪目标：\(Int(goal.fatTarget))g
        碳水目标：\(Int(goal.carbTarget))g

        """
    }

    // MARK: - New Context Sections (Phase 2)

    /// 构建压缩的营养历史（使用优化器）
    private func buildCompressedNutritionHistory(days: Int) async -> String {
        let calendar = Calendar.current
        let startDate = calendar.date(byAdding: .day, value: -days, to: Date())!

        let descriptor = FetchDescriptor<FoodEntry>(
            predicate: #Predicate { entry in
                entry.date >= startDate
            }
        )

        guard let entries = try? modelContext.fetch(descriptor) else {
            return "## 最近 \(days) 天营养历史\n暂无数据\n\n"
        }

        let compressed = await optimizer.compressFoodHistory(
            entries: entries,
            currentDate: Date()
        )

        return compressed
    }

    /// 构建本周营养数据
    private func buildWeeklyNutritionSection() async -> String {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        let weekStart = calendar.date(byAdding: .day, value: -7, to: today)!

        let descriptor = FetchDescriptor<FoodEntry>(
            predicate: #Predicate { entry in
                entry.date >= weekStart
            }
        )

        guard let entries = try? modelContext.fetch(descriptor) else {
            return "## 本周营养数据\n暂无数据\n\n"
        }

        // 按日期分组
        let groupedByDate = Dictionary(grouping: entries) { entry in
            calendar.startOfDay(for: entry.date)
        }

        var section = "## 本周营养数据（最近 7 天）\n"

        let sortedDates = groupedByDate.keys.sorted()
        for date in sortedDates {
            guard let dayEntries = groupedByDate[date] else { continue }

            let formatter = DateFormatter()
            formatter.dateFormat = "M月d日"
            let dateString = formatter.string(from: date)

            let summary = dayEntries.dailySummary()
            section += "- \(dateString): \(summary.toContextString())\n"
        }

        // 计算本周平均值
        let totalCalories = entries.reduce(0.0) { $0 + $1.calories }
        let totalProtein = entries.reduce(0.0) { $0 + $1.protein }
        let dayCount = groupedByDate.keys.count

        if dayCount > 0 {
            section += "\n本周平均: \(Int(totalCalories / Double(dayCount))) kcal/天, 蛋白质 \(Int(totalProtein / Double(dayCount)))g/天\n"
        }

        section += "\n"
        return section
    }

    /// 构建本周运动数据
    private func buildWeeklyExerciseSection() async -> String {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        let weekStart = calendar.date(byAdding: .day, value: -7, to: today)!

        let descriptor = FetchDescriptor<ExerciseRecord>(
            predicate: #Predicate { record in
                record.date >= weekStart
            }
        )

        guard let records = try? modelContext.fetch(descriptor) else {
            return "## 本周运动数据\n暂无数据\n\n"
        }

        if records.isEmpty {
            return "## 本周运动数据\n本周未记录运动\n\n"
        }

        let summary = records.dailySummary()

        return """
        ## 本周运动数据
        \(summary.toContextString())

        """
    }

    /// 构建本周体重变化
    private func buildWeeklyWeightSection() async -> String {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        let weekStart = calendar.date(byAdding: .day, value: -7, to: today)!

        let descriptor = FetchDescriptor<WeightRecord>(
            predicate: #Predicate { record in
                record.date >= weekStart
            },
            sortBy: [SortDescriptor(\.date)]
        )

        guard let records = try? modelContext.fetch(descriptor) else {
            return "## 本周体重变化\n暂无数据\n\n"
        }

        if records.isEmpty {
            return "## 本周体重变化\n本周未记录体重\n\n"
        }

        if let first = records.first, let last = records.last {
            let change = last.weightKg - first.weightKg
            let changeText = change >= 0
                ? "增加 \(String(format: "%.1f", change))kg"
                : "减少 \(String(format: "%.1f", abs(change)))kg"

            return """
            ## 本周体重变化
            周初: \(String(format: "%.1f", first.weightKg))kg
            周末: \(String(format: "%.1f", last.weightKg))kg
            变化: \(changeText)

            """
        }

        return "## 本周体重变化\n数据不完整\n\n"
    }

    /// 构建目标完成度
    private func buildGoalCompletionSection() async -> String {
        guard let goal = try? modelContext.fetch(FetchDescriptor<DailyGoal>()).first else {
            return "## 目标完成度\n未设置目标\n\n"
        }

        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        let weekStart = calendar.date(byAdding: .day, value: -7, to: today)!

        let foodDescriptor = FetchDescriptor<FoodEntry>(
            predicate: #Predicate { entry in
                entry.date >= weekStart
            }
        )

        guard let entries = try? modelContext.fetch(foodDescriptor) else {
            return "## 目标完成度\n暂无数据\n\n"
        }

        // 按日期分组
        let groupedByDate = Dictionary(grouping: entries) { entry in
            calendar.startOfDay(for: entry.date)
        }

        var achievedDays = 0
        let totalDays = groupedByDate.keys.count

        for (_, dayEntries) in groupedByDate {
            let summary = dayEntries.dailySummary()
            // 热量目标达成率 90%-110% 算达标
            let calorieRate = summary.totalCalories / goal.calorieTarget
            if calorieRate >= 0.9 && calorieRate <= 1.1 {
                achievedDays += 1
            }
        }

        let achievementRate = totalDays > 0
            ? Double(achievedDays) / Double(totalDays) * 100
            : 0

        return """
        ## 目标完成度
        本周达标天数: \(achievedDays)/\(totalDays) 天
        达标率: \(Int(achievementRate))%

        """
    }

    /// 构建周对比
    private func buildWeeklyComparisonSection() async -> String {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())

        // 本周数据
        let thisWeekStart = calendar.date(byAdding: .day, value: -7, to: today)!
        let thisWeekDescriptor = FetchDescriptor<FoodEntry>(
            predicate: #Predicate { entry in
                entry.date >= thisWeekStart
            }
        )

        // 上周数据
        let lastWeekStart = calendar.date(byAdding: .day, value: -14, to: today)!
        let lastWeekEnd = thisWeekStart
        let lastWeekDescriptor = FetchDescriptor<FoodEntry>(
            predicate: #Predicate { entry in
                entry.date >= lastWeekStart && entry.date < lastWeekEnd
            }
        )

        guard let thisWeekEntries = try? modelContext.fetch(thisWeekDescriptor),
              let lastWeekEntries = try? modelContext.fetch(lastWeekDescriptor) else {
            return "## 上周对比\n数据不足\n\n"
        }

        if thisWeekEntries.isEmpty || lastWeekEntries.isEmpty {
            return "## 上周对比\n数据不足\n\n"
        }

        let thisWeekCalories = thisWeekEntries.reduce(0.0) { $0 + $1.calories } / Double(max(1, thisWeekEntries.count))
        let lastWeekCalories = lastWeekEntries.reduce(0.0) { $0 + $1.calories } / Double(max(1, lastWeekEntries.count))

        let calorieChange = thisWeekCalories - lastWeekCalories
        let changeText = calorieChange >= 0
            ? "增加 \(Int(calorieChange)) kcal/天"
            : "减少 \(Int(abs(calorieChange))) kcal/天"

        return """
        ## 上周对比
        上周平均: \(Int(lastWeekCalories)) kcal/天
        本周平均: \(Int(thisWeekCalories)) kcal/天
        变化: \(changeText)

        """
    }

    /// 构建营养趋势（用于异常检测）
    private func buildNutritionTrendSection(days: Int) async -> String {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        let startDate = calendar.date(byAdding: .day, value: -days, to: today)!

        let descriptor = FetchDescriptor<FoodEntry>(
            predicate: #Predicate { entry in
                entry.date >= startDate
            }
        )

        guard let entries = try? modelContext.fetch(descriptor) else {
            return "## 最近 \(days) 天营养趋势\n暂无数据\n\n"
        }

        // 按日期分组
        let groupedByDate = Dictionary(grouping: entries) { entry in
            calendar.startOfDay(for: entry.date)
        }

        var section = "## 最近 \(days) 天营养趋势\n"

        let sortedDates = groupedByDate.keys.sorted()
        for date in sortedDates {
            guard let dayEntries = groupedByDate[date] else { continue }

            let formatter = DateFormatter()
            formatter.dateFormat = "M月d日"
            let dateString = formatter.string(from: date)

            let summary = dayEntries.dailySummary()
            section += "- \(dateString): \(summary.toContextString())\n"
        }

        section += "\n"
        return section
    }
}
