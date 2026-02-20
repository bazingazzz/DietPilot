//
//  ExerciseRecordView.swift
//  DietPilot
//
//  Created by bruce on 2/20/26.
//

import SwiftUI
import SwiftData

struct ExerciseRecordView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \ExerciseRecord.date, order: .reverse) private var allRecords: [ExerciseRecord]
    @Query private var allDailyGoals: [DailyGoal]

    @State private var showingAddExercise = false

    private var todayRecords: [ExerciseRecord] {
        allRecords.filter { Calendar.current.isDateInToday($0.date) }
    }

    private var todayCaloriesBurned: Double {
        todayRecords.reduce(0) { $0 + $1.caloriesBurned }
    }

    private var exerciseTarget: Double {
        allDailyGoals.first { Calendar.current.isDateInToday($0.date) }?.exerciseCalorieTarget ?? 300
    }

    private var todayTotalMinutes: Int {
        todayRecords.reduce(0) { $0 + $1.durationMinutes }
    }

    var body: some View {
        NavigationStack {
            List {
                // 今日汇总
                Section {
                    HStack(spacing: 24) {
                        VStack(spacing: 4) {
                            Text("\(Int(todayCaloriesBurned))")
                                .font(.title2)
                                .fontWeight(.semibold)
                                .foregroundStyle(.orange)
                            Text("已消耗 kcal")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        Divider()
                        VStack(spacing: 4) {
                            Text("\(Int(exerciseTarget))")
                                .font(.title2)
                                .fontWeight(.semibold)
                                .foregroundStyle(.secondary)
                            Text("目标 kcal")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        Divider()
                        VStack(spacing: 4) {
                            Text("\(todayTotalMinutes)")
                                .font(.title2)
                                .fontWeight(.semibold)
                            Text("总时长 min")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 8)

                    ProgressView(
                        value: min(todayCaloriesBurned / max(exerciseTarget, 1), 1.0)
                    )
                    .tint(.orange)
                    .scaleEffect(x: 1, y: 2, anchor: .center)
                }

                // 今日运动列表
                if !todayRecords.isEmpty {
                    Section("今日运动") {
                        ForEach(todayRecords) { record in
                            ExerciseRecordRow(record: record)
                        }
                        .onDelete(perform: deleteRecords)
                    }
                } else {
                    Section {
                        ContentUnavailableView(
                            "暂无运动记录",
                            systemImage: "figure.run",
                            description: Text("点击右上角 + 添加今日运动")
                        )
                    }
                }
            }
            .navigationTitle("运动记录")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button {
                        showingAddExercise = true
                    } label: {
                        Image(systemName: "plus")
                    }
                }
            }
            .sheet(isPresented: $showingAddExercise) {
                AddExerciseView()
            }
        }
    }

    private func deleteRecords(at offsets: IndexSet) {
        let records = todayRecords
        for index in offsets {
            modelContext.delete(records[index])
        }
    }
}

// MARK: - 运动记录行
struct ExerciseRecordRow: View {
    let record: ExerciseRecord

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: record.exerciseTypeEnum.systemImageName)
                .font(.title2)
                .foregroundStyle(Color.accentColor)
                .frame(width: 36)

            VStack(alignment: .leading, spacing: 2) {
                Text(record.displayName)
                    .font(.subheadline)
                Text("\(record.durationMinutes) 分钟")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Spacer()

            VStack(alignment: .trailing, spacing: 2) {
                Text("\(Int(record.caloriesBurned))")
                    .font(.subheadline)
                    .fontWeight(.medium)
                    .foregroundStyle(.orange)
                Text("kcal")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
        }
    }
}

#Preview {
    ExerciseRecordView()
        .modelContainer(for: [ExerciseRecord.self, DailyGoal.self, UserProfile.self], inMemory: true)
}
