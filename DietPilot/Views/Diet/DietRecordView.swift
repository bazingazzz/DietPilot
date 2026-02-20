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
    @State private var recognitionImage: UIImage? = nil
    @State private var showRecognition = false
    @State private var defaultMealType: MealType = .breakfast
    @State private var showAPIKeyAlert = false

    private var todayEntries: [FoodEntry] {
        allEntries.filter { Calendar.current.isDateInToday($0.date) }
    }

    private var totalCalories: Double {
        todayEntries.reduce(0) { $0 + $1.calories }
    }

    private var calorieTarget: Double {
        allDailyGoals.first { Calendar.current.isDateInToday($0.date) }?.calorieTarget ?? 2000
    }

    private var calorieProgress: Double {
        min(totalCalories / max(calorieTarget, 1), 1.0)
    }

    private var progressColor: Color {
        switch calorieProgress {
        case ..<0.5:  return .green
        case ..<0.85: return .primary
        case ..<1.0:  return .orange
        default:      return .red
        }
    }

    private var groupedEntries: [(MealType, [FoodEntry])] {
        MealType.allCases.map { type in
            (type, todayEntries.filter { $0.mealTypeEnum == type })
        }
    }

    var body: some View {
        NavigationStack {
            ZStack(alignment: .bottom) {
                Color(.systemGroupedBackground).ignoresSafeArea()

                ScrollView {
                    VStack(spacing: 0) {
                        // 顶部热量摘要
                        calorieHeader
                            .padding(.horizontal, 20)
                            .padding(.top, 8)
                            .padding(.bottom, 24)

                        // 饮食列表
                        VStack(spacing: 16) {
                            ForEach(groupedEntries, id: \.0) { mealType, entries in
                                MealSectionCard(
                                    mealType: mealType,
                                    entries: entries,
                                    onAddTapped: {
                                        defaultMealType = mealType
                                        handleCameraTap()
                                    },
                                    onDelete: { entry in
                                        modelContext.delete(entry)
                                    }
                                )
                            }
                        }
                        .padding(.horizontal, 20)

                        // 底部安全区占位（为浮动按钮留空间）
                        Spacer(minLength: 100)
                    }
                }

                // 底部浮动操作按钮
                floatingActions
            }
            .navigationTitle(formattedDate)
            .navigationBarTitleDisplayMode(.large)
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
        // 相机
        .sheet(isPresented: $pickerState.showCamera) {
            CameraPickerView(sourceType: .camera) { image in
                recognitionImage = image
                defaultMealType = currentMealType()
                showRecognition = true
            }
            .ignoresSafeArea()
        }
        // 相册
        .sheet(isPresented: $pickerState.showPhotoLibrary) {
            CameraPickerView(sourceType: .photoLibrary) { image in
                recognitionImage = image
                defaultMealType = currentMealType()
                showRecognition = true
            }
            .ignoresSafeArea()
        }
        // AI 识别页
        .sheet(isPresented: $showRecognition) {
            if let img = recognitionImage {
                FoodRecognitionView(image: img, defaultMealType: defaultMealType)
            }
        }
        // 手动输入
        .sheet(isPresented: $showManualInput) {
            AddFoodView(defaultMealType: defaultMealType)
        }
        // 来源选择
        .confirmationDialog("添加食物", isPresented: $pickerState.showActionSheet, titleVisibility: .visible) {
            Button("拍照识别") { pickerState.showCamera = true }
            Button("从相册选取") { pickerState.showPhotoLibrary = true }
            Button("手动输入") {
                defaultMealType = currentMealType()
                showManualInput = true
            }
            Button("取消", role: .cancel) {}
        }
        // 未配置 API Key 提示
        .alert("需要 API Key", isPresented: $showAPIKeyAlert) {
            Button("去设置") {
                // 导航到 Profile 页
            }
            Button("取消", role: .cancel) {}
        } message: {
            Text("请在「我的」→「API 设置」中填写 Claude API Key，才能使用 AI 识别功能。")
        }
    }

    // MARK: - 顶部热量 Header

    private var calorieHeader: some View {
        VStack(spacing: 16) {
            // 热量大数字
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Text("\(Int(totalCalories))")
                    .font(.system(size: 56, weight: .black, design: .rounded))
                    .contentTransition(.numericText())
                    .animation(.spring(duration: 0.4), value: totalCalories)
                VStack(alignment: .leading, spacing: 2) {
                    Text("kcal")
                        .font(.system(.title3, design: .rounded, weight: .medium))
                        .foregroundStyle(.secondary)
                    Text("/ \(Int(calorieTarget))")
                        .font(.system(.subheadline, design: .rounded))
                        .foregroundStyle(.secondary)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            // 进度条
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    RoundedRectangle(cornerRadius: 3)
                        .fill(Color(.systemFill))
                        .frame(height: 6)
                    RoundedRectangle(cornerRadius: 3)
                        .fill(progressColor)
                        .frame(width: geo.size.width * calorieProgress, height: 6)
                        .animation(.spring(duration: 0.6), value: calorieProgress)
                }
            }
            .frame(height: 6)

            // 剩余标签
            HStack {
                let remaining = calorieTarget - totalCalories
                if remaining > 0 {
                    Text("还可以摄入 \(Int(remaining)) kcal")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                } else {
                    Text("已超出 \(Int(-remaining)) kcal")
                        .font(.caption)
                        .foregroundStyle(.red)
                }
                Spacer()
                Text("\(todayEntries.count) 条记录")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
    }

    // MARK: - 底部浮动按钮

    private var floatingActions: some View {
        HStack(spacing: 16) {
            // 次要：手动输入
            Button {
                defaultMealType = currentMealType()
                showManualInput = true
            } label: {
                Image(systemName: "square.and.pencil")
                    .font(.system(size: 18, weight: .medium))
                    .foregroundStyle(.primary)
                    .frame(width: 52, height: 52)
                    .background(Color(.secondarySystemGroupedBackground), in: Circle())
                    .shadow(color: .black.opacity(0.08), radius: 12, y: 4)
            }

            // 主要：相机识别
            Button {
                handleCameraTap()
            } label: {
                HStack(spacing: 8) {
                    Image(systemName: "camera.fill")
                        .font(.system(size: 18, weight: .semibold))
                    Text("拍照识别")
                        .font(.system(.body, design: .rounded, weight: .semibold))
                }
                .foregroundStyle(.white)
                .padding(.horizontal, 28)
                .frame(height: 56)
                .background(Color.primary, in: Capsule())
                .shadow(color: .black.opacity(0.18), radius: 16, y: 6)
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

    // MARK: - 逻辑

    private var formattedDate: String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "zh_CN")
        let cal = Calendar.current
        if cal.isDateInToday(Date()) {
            formatter.dateFormat = "今天"
            return "今天"
        }
        formatter.dateFormat = "M月d日"
        return formatter.string(from: Date())
    }

    private func handleCameraTap() {
        if !ClaudeVisionService.shared.hasAPIKey() {
            showAPIKeyAlert = true
            return
        }
        pickerState.handleCameraTap()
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

// MARK: - 餐次卡片组件

struct MealSectionCard: View {
    let mealType: MealType
    let entries: [FoodEntry]
    let onAddTapped: () -> Void
    let onDelete: (FoodEntry) -> Void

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

                // 食物列表
                ForEach(entries) { entry in
                    FoodEntryRow(entry: entry)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 10)
                        .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                            Button(role: .destructive) {
                                withAnimation { onDelete(entry) }
                            } label: {
                                Label("删除", systemImage: "trash")
                            }
                        }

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

// MARK: - 食物行（精简版）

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
            Spacer()
            HStack(alignment: .firstTextBaseline, spacing: 2) {
                Text("\(Int(entry.calories))")
                    .font(.system(.body, design: .rounded, weight: .semibold))
                Text("kcal")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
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
