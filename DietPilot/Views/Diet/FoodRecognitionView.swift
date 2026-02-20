//
//  FoodRecognitionView.swift
//  DietPilot
//
//  Created by bruce on 2/20/26.
//

import SwiftUI
import SwiftData

// MARK: - 识别状态机

enum RecognitionState {
    case analyzing
    case result(FoodRecognitionResult)
    case error(String)
}

// MARK: - 识别流程主视图

struct FoodRecognitionView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    let image: UIImage
    var defaultMealType: MealType

    @State private var state: RecognitionState = .analyzing
    @State private var selectedMealType: MealType
    // 可编辑字段
    @State private var editedName: String = ""
    @State private var editedCalories: String = ""
    @State private var editedProtein: String = ""
    @State private var editedFat: String = ""
    @State private var editedCarb: String = ""

    init(image: UIImage, defaultMealType: MealType = .breakfast) {
        self.image = image
        self.defaultMealType = defaultMealType
        _selectedMealType = State(initialValue: defaultMealType)
    }

    var body: some View {
        NavigationStack {
            ZStack {
                Color(.systemGroupedBackground).ignoresSafeArea()

                switch state {
                case .analyzing:
                    analyzingView
                case .result(let result):
                    resultView(result: result)
                case .error(let message):
                    errorView(message: message)
                }
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { dismiss() }
                        .foregroundStyle(.secondary)
                }
            }
        }
        .task {
            await startRecognition()
        }
    }

    // MARK: - 识别中状态

    private var analyzingView: some View {
        VStack(spacing: 32) {
            Spacer()

            // 食物图片预览（模糊处理）
            Image(uiImage: image)
                .resizable()
                .scaledToFill()
                .frame(width: 200, height: 200)
                .clipShape(RoundedRectangle(cornerRadius: 24))
                .blur(radius: 2)
                .overlay(
                    RoundedRectangle(cornerRadius: 24)
                        .fill(.ultraThinMaterial)
                )
                .shadow(color: .black.opacity(0.1), radius: 20, y: 8)

            VStack(spacing: 12) {
                // 动态加载点
                HStack(spacing: 6) {
                    ForEach(0..<3) { i in
                        AnimatedDot(delay: Double(i) * 0.2)
                    }
                }

                Text("AI 正在识别食物...")
                    .font(.system(.title3, design: .rounded, weight: .medium))

                Text("分析热量与营养成分")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }

            Spacer()
        }
        .padding()
    }

    // MARK: - 识别结果状态

    private func resultView(result: FoodRecognitionResult) -> some View {
        ScrollView {
            VStack(spacing: 20) {

                // 食物图片 + 识别标签
                ZStack(alignment: .bottomLeading) {
                    Image(uiImage: image)
                        .resizable()
                        .scaledToFill()
                        .frame(maxWidth: .infinity)
                        .frame(height: 220)
                        .clipShape(RoundedRectangle(cornerRadius: 20))

                    // 置信度徽章
                    HStack(spacing: 4) {
                        Image(systemName: result.confidence >= 0.7 ? "checkmark.circle.fill" : "exclamationmark.circle.fill")
                            .font(.caption)
                        Text(result.confidence >= 0.7 ? "识别成功" : "建议核对")
                            .font(.caption)
                            .fontWeight(.medium)
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(.ultraThinMaterial, in: Capsule())
                    .padding(12)
                }

                // 食物名称（可编辑）
                VStack(alignment: .leading, spacing: 6) {
                    Text("食物名称")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .textCase(.uppercase)
                        .tracking(0.5)
                    TextField("食物名称", text: $editedName)
                        .font(.system(.title2, design: .rounded, weight: .bold))
                        .padding(.horizontal, 16)
                        .padding(.vertical, 12)
                        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 12))
                }

                // 描述文字
                if !result.description.isEmpty {
                    Text(result.description)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.horizontal, 4)
                }

                // 热量大数字卡片
                calorieEditCard

                // 三大营养素编辑
                macroEditGrid

                // 餐次选择
                mealTypePicker

                // 操作按钮
                actionButtons

                Spacer(minLength: 20)
            }
            .padding()
        }
    }

    // MARK: - 热量编辑卡片

    private var calorieEditCard: some View {
        VStack(spacing: 8) {
            Text("热量")
                .font(.caption)
                .foregroundStyle(.secondary)
                .textCase(.uppercase)
                .tracking(0.5)
                .frame(maxWidth: .infinity, alignment: .leading)

            HStack(alignment: .firstTextBaseline, spacing: 6) {
                TextField("0", text: $editedCalories)
                    .font(.system(size: 52, weight: .black, design: .rounded))
                    .keyboardType(.decimalPad)
                    .multilineTextAlignment(.center)
                    .minimumScaleFactor(0.5)
                Text("kcal")
                    .font(.system(.title3, design: .rounded))
                    .foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity)
        }
        .padding(20)
        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 20))
        .shadow(color: .black.opacity(0.04), radius: 8, y: 2)
    }

    // MARK: - 三大营养素编辑网格

    private var macroEditGrid: some View {
        HStack(spacing: 12) {
            macroCell(label: "蛋白质", unit: "g", color: .blue, value: $editedProtein)
            macroCell(label: "脂肪", unit: "g", color: .orange, value: $editedFat)
            macroCell(label: "碳水", unit: "g", color: .green, value: $editedCarb)
        }
    }

    private func macroCell(label: String, unit: String, color: Color, value: Binding<String>) -> some View {
        VStack(spacing: 6) {
            Text(label)
                .font(.caption2)
                .foregroundStyle(.secondary)
                .textCase(.uppercase)
                .tracking(0.3)
            HStack(alignment: .firstTextBaseline, spacing: 2) {
                TextField("0", text: value)
                    .font(.system(.title3, design: .rounded, weight: .bold))
                    .foregroundStyle(color)
                    .keyboardType(.decimalPad)
                    .multilineTextAlignment(.center)
                    .minimumScaleFactor(0.7)
                Text(unit)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 16)
        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 16))
    }

    // MARK: - 餐次选择器

    private var mealTypePicker: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("餐次")
                .font(.caption)
                .foregroundStyle(.secondary)
                .textCase(.uppercase)
                .tracking(0.5)

            HStack(spacing: 8) {
                ForEach(MealType.allCases, id: \.self) { type in
                    Button {
                        selectedMealType = type
                    } label: {
                        VStack(spacing: 4) {
                            Image(systemName: type.systemImageName)
                                .font(.system(size: 18))
                            Text(type.displayName)
                                .font(.caption2)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 10)
                        .foregroundStyle(selectedMealType == type ? .white : .primary)
                        .background(
                            selectedMealType == type
                                ? Color.primary
                                : Color(.secondarySystemGroupedBackground),
                            in: RoundedRectangle(cornerRadius: 12)
                        )
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    // MARK: - 操作按钮

    private var actionButtons: some View {
        VStack(spacing: 12) {
            Button {
                saveAndDismiss()
            } label: {
                Text("添加到\(selectedMealType.displayName)")
                    .font(.system(.body, design: .rounded, weight: .semibold))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 16)
                    .foregroundStyle(.white)
                    .background(Color.primary, in: RoundedRectangle(cornerRadius: 16))
            }
            .buttonStyle(.plain)

            Button {
                dismiss()
            } label: {
                Text("重新拍照")
                    .font(.system(.subheadline, design: .rounded))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                    .foregroundStyle(.primary)
                    .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 16))
            }
            .buttonStyle(.plain)
        }
    }

    // MARK: - 错误状态

    private func errorView(message: String) -> some View {
        VStack(spacing: 28) {
            Spacer()

            Image(systemName: "exclamationmark.triangle")
                .font(.system(size: 56, weight: .ultraLight))
                .foregroundStyle(.secondary)

            VStack(spacing: 8) {
                Text("识别失败")
                    .font(.system(.title2, design: .rounded, weight: .bold))
                Text(message)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }

            VStack(spacing: 12) {
                Button {
                    state = .analyzing
                    Task { await startRecognition() }
                } label: {
                    Text("重试")
                        .font(.system(.body, design: .rounded, weight: .semibold))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 16)
                        .foregroundStyle(.white)
                        .background(Color.primary, in: RoundedRectangle(cornerRadius: 16))
                }
                .buttonStyle(.plain)

                Button {
                    dismiss()
                } label: {
                    Text("手动输入")
                        .font(.system(.subheadline, design: .rounded))
                        .foregroundStyle(.secondary)
                }
            }
            .padding(.horizontal)

            Spacer()
        }
        .padding()
    }

    // MARK: - 逻辑

    private func startRecognition() async {
        state = .analyzing
        do {
            let result = try await ClaudeVisionService.shared.recognize(image: image)
            // 填入可编辑字段
            editedName     = result.foodName
            editedCalories = String(format: "%.0f", result.calories)
            editedProtein  = String(format: "%.1f", result.protein)
            editedFat      = String(format: "%.1f", result.fat)
            editedCarb     = String(format: "%.1f", result.carbohydrate)
            state = .result(result)
        } catch {
            state = .error(error.localizedDescription)
        }
    }

    private func saveAndDismiss() {
        let entry = FoodEntry()
        entry.foodName     = editedName.isEmpty ? "未知食物" : editedName
        entry.calories     = Double(editedCalories) ?? 0
        entry.protein      = Double(editedProtein) ?? 0
        entry.fat          = Double(editedFat) ?? 0
        entry.carbohydrate = Double(editedCarb) ?? 0
        entry.mealType     = selectedMealType.rawValue
        entry.date         = Date()
        modelContext.insert(entry)
        dismiss()
    }
}

// MARK: - 动态加载点动画

struct AnimatedDot: View {
    let delay: Double
    @State private var scale: CGFloat = 0.5
    @State private var opacity: Double = 0.3

    var body: some View {
        Circle()
            .fill(Color.primary)
            .frame(width: 8, height: 8)
            .scaleEffect(scale)
            .opacity(opacity)
            .onAppear {
                withAnimation(
                    .easeInOut(duration: 0.6)
                    .repeatForever(autoreverses: true)
                    .delay(delay)
                ) {
                    scale = 1.0
                    opacity = 1.0
                }
            }
    }
}
