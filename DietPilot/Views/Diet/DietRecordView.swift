//
//  DietRecordView.swift
//  DietPilot
//
//  Created by bruce on 2/20/26.
//

import SwiftUI
import SwiftData

struct DietRecordView: View {
    @Environment(\.modelContext) private var modelContext
    @EnvironmentObject var agentCoordinator: AgentCoordinator
    @Query(sort: \FoodEntry.date, order: .reverse) private var allEntries: [FoodEntry]
    @Query private var allDailyGoals: [DailyGoal]

    @State private var pickerState = ImagePickerState()
    @State private var showManualInput = false
    @State private var defaultMealType: MealType = .breakfast
    @State private var selectedDate: Date = Date()
    @State private var editingEntry: FoodEntry? = nil
    @State private var floatingButtonsVisible = false
    @State private var showAllInsights = false

    // MARK: - 计算属性

    private var isToday: Bool {
        Calendar.current.isDateInToday(selectedDate)
    }

    private var selectedEntries: [FoodEntry] {
        allEntries.filter { Calendar.current.isDate($0.date, inSameDayAs: selectedDate) }
    }

    private var totalCalories: Double {
        selectedEntries.reduce(0) { $0 + $1.calories }
    }

    private var selectedGoal: DailyGoal? {
        allDailyGoals.first { Calendar.current.isDate($0.date, inSameDayAs: selectedDate) }
    }

    private var calorieTarget: Double {
        selectedGoal?.calorieTarget ?? 2000
    }

    private var totalProtein: Double {
        selectedEntries.reduce(0) { $0 + $1.protein }
    }

    private var totalFat: Double {
        selectedEntries.reduce(0) { $0 + $1.fat }
    }

    private var totalCarb: Double {
        selectedEntries.reduce(0) { $0 + $1.carbohydrate }
    }

    private var proteinTarget: Double {
        selectedGoal?.proteinTarget ?? 150
    }

    private var carbTarget: Double {
        selectedGoal?.carbTarget ?? 250
    }

    private var fatTarget: Double {
        selectedGoal?.fatTarget ?? 67
    }

    private var groupedEntries: [(MealType, [FoodEntry])] {
        MealType.allCases.map { type in
            (type, selectedEntries.filter { $0.mealTypeEnum == type })
        }
    }

    var body: some View {
        NavigationStack {
            ZStack(alignment: .bottom) {
                Color(.systemGroupedBackground).ignoresSafeArea()

                ScrollView {
                    VStack(spacing: 0) {
                        // 【新增】智能建议区域
                        if isToday && !agentCoordinator.activeInsights.isEmpty {
                            insightSection
                                .padding(.top, 8)
                                .padding(.bottom, 16)
                        }

                        // 14 天历史记录轮播
                        HistoricalRecordsCarousel(
                            allEntries: allEntries,
                            allDailyGoals: allDailyGoals,
                            selectedDate: $selectedDate
                        )
                        .padding(.top, 4)
                        .padding(.bottom, 16)

                        // 今日目标卡片
                        TodayGoalsCard(
                            totalCalories: totalCalories,
                            calorieTarget: calorieTarget,
                            totalProtein: totalProtein,
                            proteinTarget: proteinTarget,
                            totalCarb: totalCarb,
                            carbTarget: carbTarget,
                            totalFat: totalFat,
                            fatTarget: fatTarget,
                            entryCount: selectedEntries.count
                        )
                        .padding(.horizontal, 20)
                        .padding(.bottom, 20)

                        // 饮食列表
                        VStack(spacing: 12) {
                            ForEach(groupedEntries, id: \.0) { mealType, entries in
                                MealSectionCard(
                                    mealType: mealType,
                                    entries: entries,
                                    selectedDate: selectedDate,
                                    onAddTapped: {
                                        defaultMealType = mealType
                                        handleCameraTap()
                                    },
                                    onDelete: { entry in
                                        withAnimation { modelContext.delete(entry) }
                                    },
                                    onEdit: { entry in
                                        editingEntry = entry
                                    }
                                )
                            }
                        }
                        .padding(.horizontal, 20)
                        .animation(.easeInOut(duration: 0.25), value: selectedDate)

                        Spacer(minLength: 100)
                    }
                }

                // 底部浮动按钮（仅当天显示）
                if isToday {
                    floatingActions
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                        .opacity(floatingButtonsVisible ? 1 : 0)
                        .offset(y: floatingButtonsVisible ? 0 : 40)
                }
            }
            .navigationTitle("饮食记录")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    // 【新增】查看所有建议按钮
                    if !agentCoordinator.activeInsights.isEmpty {
                        Button {
                            showAllInsights = true
                        } label: {
                            HStack(spacing: 4) {
                                Image(systemName: "lightbulb.fill")
                                    .foregroundStyle(.yellow)
                                Text("\(agentCoordinator.activeInsights.count)")
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(.primary)
                            }
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                            .background(
                                Capsule()
                                    .fill(Color.yellow.opacity(0.2))
                            )
                        }
                    }
                }

                ToolbarItem(placement: .primaryAction) {
                    NavigationLink {
                        ProfileView()
                    } label: {
                        Image(systemName: "person.circle")
                            .foregroundStyle(.primary)
                    }
                }
            }
            .onAppear {
                withAnimation(.spring(duration: 0.5).delay(0.2)) {
                    floatingButtonsVisible = true
                }
                // 【新增】检查是否需要生成建议
                Task {
                    await agentCoordinator.checkAndGenerateInsights()
                }
            }
        }
        .sheet(isPresented: $showAllInsights) {
            InsightListView()
        }
        .fullScreenCover(isPresented: $pickerState.showCamera) {
            CustomCameraView(onImageCaptured: { _ in }, defaultMealType: defaultMealType)
        }
        .sheet(isPresented: $showManualInput) {
            AddFoodView(defaultMealType: defaultMealType)
        }
        .sheet(item: $editingEntry) { entry in
            EditFoodEntryView(entry: entry)
        }
    }

    // MARK: - 底部浮动按钮

    private var floatingActions: some View {
        HStack(spacing: 16) {
            Button {
                defaultMealType = currentMealType()
                showManualInput = true
            } label: {
                Image(systemName: "fork.knife")
                    .font(.system(size: 18, weight: .medium))
                    .foregroundStyle(.primary)
                    .frame(width: 52, height: 52)
                    .background(Color(.secondarySystemGroupedBackground), in: Circle())
                    .shadow(color: .black.opacity(0.08), radius: 12, y: 4)
            }

            Button {
                defaultMealType = currentMealType()
                handleCameraTap()
            } label: {
                HStack(spacing: 8) {
                    Image(systemName: "sparkles")
                        .font(.system(size: 18, weight: .semibold))
                    Text("AI 识别")
                        .font(.system(.body, design: .rounded, weight: .semibold))
                }
                .foregroundStyle(.white)
                .padding(.horizontal, 28)
                .frame(height: 56)
                .background(
                    LinearGradient(
                        colors: [Color.blue, Color.cyan],
                        startPoint: .leading,
                        endPoint: .trailing
                    ),
                    in: Capsule()
                )
                .shadow(color: .blue.opacity(0.3), radius: 16, y: 6)
            }
        }
        .padding(.bottom, 32)
        .padding(.top, 12)
        .frame(maxWidth: .infinity)
        .background(
            LinearGradient(
                colors: [
                    Color(.systemGroupedBackground).opacity(0),
                    Color(.systemGroupedBackground)
                ],
                startPoint: .top,
                endPoint: UnitPoint(x: 0.5, y: 0.4)
            )
            .ignoresSafeArea()
        )
    }

    // MARK: - 智能建议区域

    private var insightSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Image(systemName: "brain")
                    .foregroundStyle(.blue)
                Text("智能建议")
                    .font(.title3.weight(.semibold))
                Spacer()
                Button("查看全部") {
                    showAllInsights = true
                }
                .font(.subheadline)
                .foregroundStyle(.blue)
            }
            .padding(.horizontal, 20)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 16) {
                    // 最多显示前 3 条高优先级建议
                    ForEach(agentCoordinator.activeInsights.prefix(3)) { insight in
                        InsightCardView(insight: insight)
                            .frame(width: 320)
                    }
                }
                .padding(.horizontal, 20)
            }
        }
    }

    // MARK: - 辅助方法

    private func handleCameraTap() {
        pickerState.showCamera = true
    }

    private func currentMealType() -> MealType {
        let hour = Calendar.current.component(.hour, from: Date())
        switch hour {
        case 6..<10:  return .breakfast
        case 11..<14: return .lunch
        case 17..<21: return .dinner
        default:      return .snack
        }
    }
}

// MARK: - 餐次颜色

private func mealTypeColor(_ mealType: MealType) -> Color {
    switch mealType {
    case .breakfast: return .orange
    case .lunch:     return .green
    case .dinner:    return .purple
    case .snack:     return .pink
    }
}

// MARK: - 餐次卡片组件

struct MealSectionCard: View {
    let mealType: MealType
    let entries: [FoodEntry]
    let selectedDate: Date
    let onAddTapped: () -> Void
    let onDelete: (FoodEntry) -> Void
    var onEdit: ((FoodEntry) -> Void)? = nil

    @State private var isExpanded: Bool = true

    private var sectionCalories: Double {
        entries.reduce(0) { $0 + $1.calories }
    }

    private var color: Color { mealTypeColor(mealType) }

    var body: some View {
        VStack(spacing: 0) {
            // Section Header — tap to expand/collapse
            Button {
                withAnimation(.spring(duration: 0.35)) {
                    isExpanded.toggle()
                }
            } label: {
                HStack(spacing: 10) {
                    // Meal icon in colored circle
                    Image(systemName: mealType.systemImageName)
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(color)
                        .frame(width: 28, height: 28)
                        .background(color.opacity(0.12), in: Circle())

                    // Meal name
                    Text(mealType.displayName)
                        .font(.system(.subheadline, design: .rounded, weight: .bold))
                        .foregroundStyle(.primary)

                    // Entry count badge
                    if !entries.isEmpty {
                        Text("\(entries.count)")
                            .font(.system(size: 11, weight: .semibold, design: .rounded))
                            .foregroundStyle(color)
                            .padding(.horizontal, 7)
                            .padding(.vertical, 2)
                            .background(color.opacity(0.1), in: Capsule())
                    }

                    Spacer()

                    // Section calories
                    if sectionCalories > 0 {
                        Text("\(Int(sectionCalories)) kcal")
                            .font(.system(.caption, design: .rounded, weight: .medium))
                            .foregroundStyle(.secondary)
                    }

                    // Chevron
                    Image(systemName: "chevron.down")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(.tertiary)
                        .rotationEffect(.degrees(isExpanded ? 0 : -90))
                        .animation(.spring(duration: 0.3), value: isExpanded)
                }
                .padding(.horizontal, 16)
                .padding(.top, 14)
                .padding(.bottom, (!entries.isEmpty && isExpanded) ? 10 : 14)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)

            if isExpanded {
                if !entries.isEmpty {
                    Divider().padding(.horizontal, 16)

                    ForEach(Array(entries.enumerated()), id: \.element.id) { index, entry in
                        Button {
                            onEdit?(entry)
                        } label: {
                            FoodEntryRow(entry: entry, mealType: mealType)
                                .padding(.horizontal, 16)
                                .padding(.vertical, 10)
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .animation(
                            .spring(duration: 0.4).delay(Double(index) * 0.05),
                            value: selectedDate
                        )

                        if entry.id != entries.last?.id {
                            Divider()
                                .padding(.leading, 76) // Align with text after thumbnail
                        }
                    }

                    Divider().padding(.horizontal, 16)
                }

                // 添加按钮行
                Button(action: onAddTapped) {
                    HStack(spacing: 6) {
                        Image(systemName: "plus")
                            .font(.system(size: 12, weight: .semibold))
                        Text(entries.isEmpty ? "添加\(mealType.displayName)" : "继续添加")
                            .font(.system(.subheadline, design: .rounded))
                    }
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
                }
                .buttonStyle(.plain)
                .transition(.opacity.combined(with: .move(edge: .top)))
            }
        }
        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 16))
        .shadow(color: .black.opacity(0.04), radius: 8, y: 2)
    }
}

// MARK: - 食物行

struct FoodEntryRow: View {
    let entry: FoodEntry
    var mealType: MealType = .breakfast

    var body: some View {
        HStack(spacing: 12) {
            // Thumbnail
            if let uiImage = entry.thumbnailImage {
                Image(uiImage: uiImage)
                    .resizable()
                    .scaledToFill()
                    .frame(width: 48, height: 48)
                    .clipShape(RoundedRectangle(cornerRadius: 10))
            } else {
                // Placeholder with meal type icon
                ZStack {
                    RoundedRectangle(cornerRadius: 10)
                        .fill(Color(.tertiarySystemGroupedBackground))
                    Image(systemName: mealType.systemImageName)
                        .font(.system(size: 18))
                        .foregroundStyle(.tertiary)
                }
                .frame(width: 48, height: 48)
            }

            VStack(alignment: .leading, spacing: 3) {
                Text(entry.foodName)
                    .font(.system(.subheadline, design: .rounded, weight: .medium))
                    .lineLimit(1)
                HStack(spacing: 10) {
                    macroTag(value: entry.protein, label: "蛋白", color: .blue)
                    macroTag(value: entry.fat, label: "脂肪", color: .orange)
                    macroTag(value: entry.carbohydrate, label: "碳水", color: .green)
                }
            }

            Spacer(minLength: 8)

            VStack(alignment: .trailing, spacing: 2) {
                HStack(alignment: .firstTextBaseline, spacing: 2) {
                    Text("\(Int(entry.calories))")
                        .font(.system(.body, design: .rounded, weight: .semibold))
                    Text("kcal")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
                if entry.servingWeight > 0 {
                    Text("\(Int(entry.servingWeight))g")
                        .font(.system(size: 10, design: .rounded))
                        .foregroundStyle(.tertiary)
                }
            }
        }
    }

    private func macroTag(value: Double, label: String, color: Color) -> some View {
        HStack(spacing: 2) {
            Text(label)
                .foregroundStyle(color.opacity(0.8))
            Text(String(format: "%.0fg", value))
                .foregroundStyle(.secondary)
        }
        .font(.caption2)
    }
}

#Preview {
    DietRecordView()
        .modelContainer(for: [FoodEntry.self, DailyGoal.self, UserProfile.self], inMemory: true)
}
