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
    @Query(sort: \FoodEntry.date, order: .reverse) private var allEntries: [FoodEntry]
    @Query private var allDailyGoals: [DailyGoal]

    @State private var pickerState = ImagePickerState()
    @State private var showManualInput = false
    @State private var defaultMealType: MealType = .breakfast
    @State private var selectedDate: Date = Date()
    @State private var editingEntry: FoodEntry? = nil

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

    private var calorieProgress: Double {
        min(totalCalories / max(calorieTarget, 1), 1.0)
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

    private var progressColor: Color {
        switch calorieProgress {
        case ..<0.5:  return .green
        case ..<0.85: return .blue
        case ..<1.0:  return .orange
        default:      return .red
        }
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
                        // 日期选择器
                        dateSelector
                            .padding(.top, 4)
                            .padding(.bottom, 16)

                        // 热量概览卡片
                        calorieCard
                            .padding(.horizontal, 20)
                            .padding(.bottom, 20)

                        // 饮食列表
                        VStack(spacing: 12) {
                            ForEach(groupedEntries, id: \.0) { mealType, entries in
                                MealSectionCard(
                                    mealType: mealType,
                                    entries: entries,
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

                        Spacer(minLength: 100)
                    }
                }

                // 底部浮动按钮（仅当天显示）
                if isToday {
                    floatingActions
                }
            }
            .navigationTitle("饮食记录")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    NavigationLink {
                        ProfileView()
                    } label: {
                        Image(systemName: "person.circle")
                            .foregroundStyle(.primary)
                    }
                }
            }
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

    // MARK: - 日期选择器

    private var dateSelector: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 6) {
                ForEach(0..<7, id: \.self) { daysAgo in
                    let date = Calendar.current.date(byAdding: .day, value: -daysAgo, to: Date())!
                    let isSelected = Calendar.current.isDate(date, inSameDayAs: selectedDate)

                    Button {
                        withAnimation(.spring(duration: 0.3)) {
                            selectedDate = date
                        }
                    } label: {
                        VStack(spacing: 4) {
                            Text(dayOfWeekShort(date))
                                .font(.system(size: 10, weight: .medium, design: .rounded))
                                .foregroundStyle(isSelected ? .white.opacity(0.8) : .secondary)
                            Text("\(Calendar.current.component(.day, from: date))")
                                .font(.system(.body, design: .rounded, weight: isSelected ? .bold : .medium))
                                .foregroundStyle(isSelected ? .white : .primary)
                        }
                        .frame(width: 44, height: 56)
                        .background(
                            isSelected
                                ? AnyShapeStyle(
                                    LinearGradient(
                                        colors: [.blue, .cyan],
                                        startPoint: .topLeading,
                                        endPoint: .bottomTrailing
                                    )
                                )
                                : AnyShapeStyle(Color(.secondarySystemGroupedBackground)),
                            in: RoundedRectangle(cornerRadius: 14)
                        )
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 20)
        }
    }

    // MARK: - 热量概览卡片

    private var calorieCard: some View {
        VStack(spacing: 16) {
            // 上半部分：圆环 + 摘要信息
            HStack(spacing: 20) {
                // 热量圆环
                ZStack {
                    Circle()
                        .stroke(Color(.systemFill), lineWidth: 8)
                    Circle()
                        .trim(from: 0, to: calorieProgress)
                        .stroke(
                            LinearGradient(
                                colors: [progressColor, progressColor.opacity(0.6)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            ),
                            style: StrokeStyle(lineWidth: 8, lineCap: .round)
                        )
                        .rotationEffect(.degrees(-90))
                        .animation(.spring(duration: 0.6), value: calorieProgress)

                    VStack(spacing: 1) {
                        Text("\(Int(totalCalories))")
                            .font(.system(size: 22, weight: .bold, design: .rounded))
                            .contentTransition(.numericText())
                            .animation(.spring(duration: 0.4), value: totalCalories)
                        Text("千卡")
                            .font(.system(size: 10, design: .rounded))
                            .foregroundStyle(.secondary)
                    }
                }
                .frame(width: 80, height: 80)

                // 右侧摘要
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
                                    .animation(.spring(duration: 0.4), value: remaining)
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
                                Text("千卡")
                                    .font(.system(size: 12, design: .rounded))
                                    .foregroundStyle(.red.opacity(0.7))
                            }
                        }
                    }

                    Text("目标 \(Int(calorieTarget)) 千卡 · \(selectedEntries.count) 条记录")
                        .font(.system(size: 11, design: .rounded))
                        .foregroundStyle(.tertiary)
                }

                Spacer()
            }

            // 宏量营养素进度条
            macroProgressBars
        }
        .padding(16)
        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 20))
        .shadow(color: .black.opacity(0.04), radius: 12, y: 4)
    }

    // MARK: - 宏量营养素进度条

    private var macroProgressBars: some View {
        HStack(spacing: 16) {
            MacroBarItem(name: "蛋白质", current: totalProtein, target: proteinTarget, color: .blue)
            MacroBarItem(name: "碳水", current: totalCarb, target: carbTarget, color: .green)
            MacroBarItem(name: "脂肪", current: totalFat, target: fatTarget, color: .orange)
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

    // MARK: - 辅助方法

    private func dayOfWeekShort(_ date: Date) -> String {
        if Calendar.current.isDateInToday(date) { return "今" }
        if Calendar.current.isDateInYesterday(date) { return "昨" }
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "zh_CN")
        formatter.dateFormat = "EEE"
        let s = formatter.string(from: date)
        return String(s.suffix(1))
    }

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

// MARK: - 宏量营养素条形项

struct MacroBarItem: View {
    let name: String
    let current: Double
    let target: Double
    let color: Color

    private var progress: Double {
        min(current / max(target, 1), 1.0)
    }

    private var remaining: Double { target - current }

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(name)
                    .font(.system(size: 11, weight: .medium, design: .rounded))
                    .foregroundStyle(.secondary)
                Spacer()
                Text("\(Int(current))/\(Int(target))g")
                    .font(.system(size: 10, weight: .semibold, design: .rounded))
                    .foregroundColor(remaining >= 0 ? .primary : .red)
            }

            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    RoundedRectangle(cornerRadius: 2)
                        .fill(color.opacity(0.12))
                        .frame(height: 4)
                    RoundedRectangle(cornerRadius: 2)
                        .fill(color)
                        .frame(width: geo.size.width * progress, height: 4)
                        .animation(.spring(duration: 0.5), value: progress)
                }
            }
            .frame(height: 4)
        }
        .frame(maxWidth: .infinity)
    }
}

// MARK: - 餐次卡片组件

struct MealSectionCard: View {
    let mealType: MealType
    let entries: [FoodEntry]
    let onAddTapped: () -> Void
    let onDelete: (FoodEntry) -> Void
    var onEdit: ((FoodEntry) -> Void)? = nil

    private var sectionCalories: Double {
        entries.reduce(0) { $0 + $1.calories }
    }

    var body: some View {
        VStack(spacing: 0) {
            // Section Header
            HStack {
                HStack(spacing: 6) {
                    Image(systemName: mealType.systemImageName)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Text(mealType.displayName)
                        .font(.system(.caption, design: .rounded, weight: .semibold))
                        .foregroundStyle(.secondary)
                        .textCase(.uppercase)
                        .tracking(0.5)
                }
                Spacer()
                if sectionCalories > 0 {
                    Text("\(Int(sectionCalories)) kcal")
                        .font(.system(.caption, design: .rounded, weight: .medium))
                        .foregroundStyle(.secondary)
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 14)
            .padding(.bottom, entries.isEmpty ? 14 : 10)

            if !entries.isEmpty {
                Divider().padding(.horizontal, 16)

                ForEach(entries) { entry in
                    Button {
                        onEdit?(entry)
                    } label: {
                        FoodEntryRow(entry: entry)
                            .padding(.horizontal, 16)
                            .padding(.vertical, 10)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)

                    if entry.id != entries.last?.id {
                        Divider()
                            .padding(.leading, 16)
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
        }
        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 16))
        .shadow(color: .black.opacity(0.04), radius: 8, y: 2)
    }
}

// MARK: - 食物行

struct FoodEntryRow: View {
    let entry: FoodEntry

    var body: some View {
        HStack(spacing: 0) {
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
