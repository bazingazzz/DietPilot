//
//  DashboardView.swift
//  DietPilot
//
//  Created by bruce on 2/20/26.
//

import SwiftUI
import SwiftData

struct DashboardView: View {
    @Query private var allFoodEntries: [FoodEntry]
    @Query private var allExerciseRecords: [ExerciseRecord]
    @Query(sort: \WeightRecord.date) private var allWeightRecords: [WeightRecord]
    @Query private var allDailyGoals: [DailyGoal]
    @Query private var allProfiles: [UserProfile]

    private var todayFoodEntries: [FoodEntry] {
        allFoodEntries.filter { Calendar.current.isDateInToday($0.date) }
    }

    private var todayExerciseRecords: [ExerciseRecord] {
        allExerciseRecords.filter { Calendar.current.isDateInToday($0.date) }
    }

    private var todayCaloriesConsumed: Double {
        todayFoodEntries.reduce(0) { $0 + $1.calories }
    }

    private var todayCaloriesBurned: Double {
        todayExerciseRecords.reduce(0) { $0 + $1.caloriesBurned }
    }

    private var todayProtein: Double { todayFoodEntries.reduce(0) { $0 + $1.protein } }
    private var todayFat: Double    { todayFoodEntries.reduce(0) { $0 + $1.fat } }
    private var todayCarb: Double   { todayFoodEntries.reduce(0) { $0 + $1.carbohydrate } }

    private var todayGoal: DailyGoal? {
        allDailyGoals.first { Calendar.current.isDateInToday($0.date) }
    }

    private var recentWeights: [WeightRecord] {
        Array(allWeightRecords.suffix(7))
    }

    private var calorieTarget: Double { todayGoal?.calorieTarget ?? 2000 }
    private var netCalories: Double { todayCaloriesConsumed - todayCaloriesBurned }
    private var calorieProgress: Double { min(netCalories / max(calorieTarget, 1), 1.0) }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {

                    // 热量摘要卡片
                    calorieSummaryCard

                    // 三大营养素环形图
                    NutritionRingView(
                        protein: todayProtein,
                        fat: todayFat,
                        carb: todayCarb,
                        proteinGoal: todayGoal?.proteinTarget ?? 150,
                        fatGoal: todayGoal?.fatTarget ?? 67,
                        carbGoal: todayGoal?.carbTarget ?? 250
                    )

                    // 体重趋势
                    if recentWeights.count >= 2 {
                        WeightTrendView(records: recentWeights)
                    }

                    // 今日运动摘要
                    if !todayExerciseRecords.isEmpty {
                        exerciseSummaryCard
                    }
                }
                .padding()
            }
            .navigationTitle("今日概览")
            .navigationBarTitleDisplayMode(.large)
        }
    }

    // MARK: - 热量摘要卡片
    private var calorieSummaryCard: some View {
        VStack(spacing: 12) {
            HStack {
                Text("今日热量")
                    .font(.headline)
                Spacer()
                Text(Date(), format: .dateTime.month().day().weekday())
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            HStack(alignment: .bottom, spacing: 4) {
                Text("\(Int(netCalories))")
                    .font(.system(size: 48, weight: .bold, design: .rounded))
                    .foregroundStyle(netCalories > calorieTarget ? .red : .primary)
                Text("/ \(Int(calorieTarget)) kcal")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .padding(.bottom, 8)
            }

            ProgressView(value: calorieProgress)
                .tint(calorieProgress > 1.0 ? .red : .accentColor)
                .scaleEffect(x: 1, y: 2, anchor: .center)

            HStack {
                Label("\(Int(todayCaloriesConsumed)) 摄入", systemImage: "fork.knife")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Spacer()
                Label("\(Int(todayCaloriesBurned)) 消耗", systemImage: "flame.fill")
                    .font(.caption)
                    .foregroundStyle(.orange)
            }
        }
        .padding()
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 16))
    }

    // MARK: - 运动摘要卡片
    private var exerciseSummaryCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("今日运动")
                .font(.headline)
            ForEach(todayExerciseRecords) { record in
                HStack {
                    Image(systemName: record.exerciseTypeEnum.systemImageName)
                        .foregroundStyle(Color.accentColor)
                        .frame(width: 24)
                    Text(record.displayName)
                        .font(.subheadline)
                    Spacer()
                    Text("\(record.durationMinutes) 分钟")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Text("\(Int(record.caloriesBurned)) kcal")
                        .font(.caption)
                        .foregroundStyle(.orange)
                }
            }
        }
        .padding()
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 16))
    }
}

#Preview {
    DashboardView()
        .modelContainer(for: [UserProfile.self, FoodEntry.self, WeightRecord.self, ExerciseRecord.self, DailyGoal.self], inMemory: true)
}
