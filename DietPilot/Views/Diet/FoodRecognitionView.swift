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
    @EnvironmentObject var agentCoordinator: AgentCoordinator

    let image: UIImage
    var defaultMealType: MealType
    var onSaved: (() -> Void)? = nil

    @State private var state: RecognitionState = .analyzing
    @State private var selectedMealType: MealType
    @State private var editedWeight: String = "100"
    // 可编辑字段
    @State private var editedName: String = ""
    @State private var editedCalories: String = ""
    @State private var editedProtein: String = ""
    @State private var editedFat: String = ""
    @State private var editedCarb: String = ""

    init(image: UIImage, defaultMealType: MealType = .breakfast, onSaved: (() -> Void)? = nil) {
        self.image = image
        self.defaultMealType = defaultMealType
        self.onSaved = onSaved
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
        VStack(spacing: 0) {
            // 食物图片预览（带扫描动画）
            ZStack {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFill()
                    .frame(maxWidth: .infinity)
                    .frame(height: 320)
                    .clipped()
                    .overlay(
                        Color.black.opacity(0.15)
                    )

                // 扫描线动画
                AnalyzingScanLine()
                    .frame(maxWidth: .infinity)
                    .frame(height: 320)
                    .clipped()

                // AI 识别指示
                VStack(spacing: 16) {
                    // 动态加载点
                    HStack(spacing: 6) {
                        ForEach(0..<3) { i in
                            AnimatedDot(delay: Double(i) * 0.2)
                        }
                    }

                    Text("AI 正在识别食物...")
                        .font(.system(.title3, design: .rounded, weight: .semibold))
                        .foregroundColor(.white)

                    Text("分析热量与营养成分")
                        .font(.subheadline)
                        .foregroundColor(.white.opacity(0.7))
                }
                .padding(24)
                .background(
                    RoundedRectangle(cornerRadius: 20)
                        .fill(.ultraThinMaterial)
                        .shadow(color: .black.opacity(0.2), radius: 16, y: 4)
                )
            }

            Spacer()
        }
    }

    // MARK: - 识别结果状态

    private func resultView(result: FoodRecognitionResult) -> some View {
        ScrollView {
            VStack(spacing: 0) {
                // 食物图片
                ZStack(alignment: .topLeading) {
                    Image(uiImage: image)
                        .resizable()
                        .scaledToFill()
                        .frame(maxWidth: .infinity)
                        .frame(height: 260)
                        .clipped()

                    // 置信度徽章（右上角）
                    VStack {
                        HStack {
                            Spacer()
                            HStack(spacing: 4) {
                                Image(systemName: result.confidence >= 0.7 ? "checkmark.seal.fill" : "exclamationmark.triangle.fill")
                                    .font(.caption2)
                                Text(String(format: "%.0f%%", result.confidence * 100))
                                    .font(.system(.caption2, design: .rounded, weight: .bold))
                            }
                            .foregroundStyle(result.confidence >= 0.7 ? .green : .orange)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 5)
                            .background(.ultraThinMaterial, in: Capsule())
                            .padding(12)
                        }
                    }
                }

                // 内容区域
                VStack(spacing: 20) {
                    // 餐次标签 + 食物名称 + 份量
                    VStack(alignment: .leading, spacing: 12) {
                        // 餐次标签
                        Text(selectedMealType.displayName)
                            .font(.system(.caption, design: .rounded, weight: .bold))
                            .foregroundStyle(mealTypeColor(selectedMealType))
                            .textCase(.uppercase)
                            .tracking(0.8)

                        // 食物名称 + 重量
                        HStack(alignment: .center) {
                            TextField("食物名称", text: $editedName)
                                .font(.system(.title2, design: .rounded, weight: .bold))

                            Spacer()

                            // 重量输入胶囊
                            HStack(spacing: 2) {
                                TextField("100", text: $editedWeight)
                                    .font(.system(.body, design: .rounded, weight: .bold))
                                    .keyboardType(.numberPad)
                                    .multilineTextAlignment(.trailing)
                                    .frame(width: 44)
                                Text("g")
                                    .font(.system(.caption, design: .rounded, weight: .medium))
                                    .foregroundStyle(.secondary)
                            }
                            .padding(.horizontal, 12)
                            .padding(.vertical, 8)
                            .background(
                                Capsule()
                                    .fill(Color(.secondarySystemGroupedBackground))
                            )
                        }
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 20)

                    // 营养成分卡片（2x2 网格）
                    nutritionGrid
                        .padding(.horizontal, 20)

                    // 描述文字
                    if !result.description.isEmpty {
                        Text(result.description)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(.horizontal, 20)
                    }

                    // 餐次选择
                    mealTypePicker
                        .padding(.horizontal, 20)

                    // 操作按钮
                    actionButtons
                        .padding(.horizontal, 20)

                    Spacer(minLength: 20)
                }
            }
        }
    }

    // MARK: - 营养成分网格

    private var nutritionGrid: some View {
        VStack(spacing: 12) {
            HStack(spacing: 12) {
                NutritionCard(
                    icon: "flame.fill",
                    color: .orange,
                    value: $editedCalories,
                    unit: "kcal",
                    label: "热量"
                )

                NutritionCard(
                    icon: "figure.strengthtraining.traditional",
                    color: .blue,
                    value: $editedProtein,
                    unit: "g",
                    label: "蛋白质"
                )
            }

            HStack(spacing: 12) {
                NutritionCard(
                    icon: "leaf.fill",
                    color: Color(red: 0.2, green: 0.78, blue: 0.35),
                    value: $editedCarb,
                    unit: "g",
                    label: "碳水"
                )

                NutritionCard(
                    icon: "drop.fill",
                    color: Color(red: 0.97, green: 0.53, blue: 0.70),
                    value: $editedFat,
                    unit: "g",
                    label: "脂肪"
                )
            }
        }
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
                        withAnimation(.spring(duration: 0.3)) {
                            selectedMealType = type
                        }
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
                                ? AnyShapeStyle(
                                    LinearGradient(
                                        colors: [.blue, .cyan],
                                        startPoint: .leading,
                                        endPoint: .trailing
                                    )
                                )
                                : AnyShapeStyle(Color(.secondarySystemGroupedBackground)),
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
                Text("完成")
                    .font(.system(.body, design: .rounded, weight: .bold))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 16)
                    .foregroundStyle(.white)
                    .background(
                        LinearGradient(
                            colors: [.blue, .cyan],
                            startPoint: .leading,
                            endPoint: .trailing
                        ),
                        in: RoundedRectangle(cornerRadius: 16)
                    )
                    .shadow(color: .blue.opacity(0.3), radius: 12, y: 4)
            }
            .buttonStyle(.plain)

            Button {
                dismiss()
            } label: {
                Text("重新拍照")
                    .font(.system(.subheadline, design: .rounded))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                    .foregroundStyle(.secondary)
                    .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 16))
            }
            .buttonStyle(.plain)
        }
    }

    // MARK: - 错误状态

    private func errorView(message: String) -> some View {
        VStack(spacing: 28) {
            Spacer()

            // 显示拍摄的图片
            Image(uiImage: image)
                .resizable()
                .scaledToFill()
                .frame(width: 200, height: 200)
                .clipShape(RoundedRectangle(cornerRadius: 24))
                .shadow(color: .black.opacity(0.1), radius: 20, y: 8)

            Image(systemName: isNoAPIError(message) ? "brain.head.profile" : "exclamationmark.triangle")
                .font(.system(size: 56, weight: .ultraLight))
                .foregroundStyle(.secondary)

            VStack(spacing: 8) {
                Text(isNoAPIError(message) ? "暂无 AI 识别" : "识别失败")
                    .font(.system(.title2, design: .rounded, weight: .bold))
                Text(isNoAPIError(message)
                    ? "你可以手动输入营养信息\n或前往「我的」→「AI 设置」配置 AI 提供商"
                    : message)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }

            VStack(spacing: 12) {
                // 主要操作：手动输入
                Button {
                    editedName = "未知食物"
                    editedCalories = "200"
                    editedProtein = "8"
                    editedFat = "6"
                    editedCarb = "30"
                    state = .result(FoodRecognitionResult(
                        foodName: "未知食物",
                        calories: 200,
                        protein: 8,
                        fat: 6,
                        carbohydrate: 30,
                        confidence: 0,
                        description: "请手动编辑营养信息"
                    ))
                } label: {
                    Text("手动输入营养信息")
                        .font(.system(.body, design: .rounded, weight: .semibold))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 16)
                        .foregroundStyle(.white)
                        .background(
                            LinearGradient(
                                colors: [.blue, .cyan],
                                startPoint: .leading,
                                endPoint: .trailing
                            ),
                            in: RoundedRectangle(cornerRadius: 16)
                        )
                }
                .buttonStyle(.plain)

                // 次要操作
                HStack(spacing: 12) {
                    if !isNoAPIError(message) {
                        Button {
                            state = .analyzing
                            Task { await startRecognition() }
                        } label: {
                            Text("重试")
                                .font(.system(.subheadline, design: .rounded))
                                .foregroundStyle(.secondary)
                        }
                    }

                    Button {
                        dismiss()
                    } label: {
                        Text("重新拍照")
                            .font(.system(.subheadline, design: .rounded))
                            .foregroundStyle(.secondary)
                    }
                }
            }
            .padding(.horizontal)

            Spacer()
        }
        .padding()
    }

    // 判断是否是"未配置 API"错误
    private func isNoAPIError(_ message: String) -> Bool {
        message.contains("未配置") || message.contains("API Key") || message.contains("noAPIKey")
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
            editedWeight   = String(format: "%.0f", result.estimatedWeight)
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
        entry.servingWeight = Double(editedWeight) ?? 100.0
        entry.mealType     = selectedMealType.rawValue
        entry.date         = Date()
        entry.imageData    = ImageCompressor.compressThumbnail(image)
        modelContext.insert(entry)

        // 【新增】触发 Agent 餐后分析
        Task {
            await agentCoordinator.onMealRecorded(entry)
        }

        onSaved?()
        dismiss()
    }

    // 餐次颜色
    private func mealTypeColor(_ mealType: MealType) -> Color {
        switch mealType {
        case .breakfast: return Color.orange
        case .lunch:     return Color.green
        case .dinner:    return Color.purple
        case .snack:     return Color.pink
        }
    }
}

// MARK: - 营养卡片组件（带 Edit 标签）

struct NutritionCard: View {
    let icon: String
    let color: Color
    @Binding var value: String
    let unit: String
    let label: String

    @FocusState private var isFocused: Bool

    var body: some View {
        Button {
            isFocused = true
        } label: {
            VStack(spacing: 6) {
                // 顶部行：图标 + 标签
                HStack(spacing: 4) {
                    Image(systemName: icon)
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundColor(color)
                    Text(label)
                        .font(.system(.caption2, design: .rounded, weight: .medium))
                        .foregroundStyle(.secondary)
                }

                // 数值
                HStack(alignment: .firstTextBaseline, spacing: 3) {
                    TextField("0", text: $value)
                        .font(.system(.title, design: .rounded, weight: .bold))
                        .foregroundStyle(.primary)
                        .keyboardType(.decimalPad)
                        .multilineTextAlignment(.leading)
                        .focused($isFocused)
                        .minimumScaleFactor(0.6)

                    Text(unit)
                        .font(.system(.caption, design: .rounded, weight: .medium))
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(14)
            .background(
                RoundedRectangle(cornerRadius: 16)
                    .fill(Color(.secondarySystemGroupedBackground))
                    .overlay(
                        RoundedRectangle(cornerRadius: 16)
                            .stroke(isFocused ? color.opacity(0.5) : Color.clear, lineWidth: 2)
                    )
            )
        }
        .buttonStyle(.plain)
    }
}

// MARK: - 识别中扫描线动画

struct AnalyzingScanLine: View {
    @State private var offset: CGFloat = -1

    var body: some View {
        GeometryReader { geo in
            ZStack {
                // 扫描线
                Rectangle()
                    .fill(
                        LinearGradient(
                            colors: [
                                Color.cyan.opacity(0),
                                Color.cyan.opacity(0.5),
                                Color.white.opacity(0.8),
                                Color.cyan.opacity(0.5),
                                Color.cyan.opacity(0)
                            ],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )
                    .frame(height: 3)
                    .blur(radius: 1)
                    .offset(y: offset * (geo.size.height / 2 - 20))

                // 扫描线下方的光晕
                Rectangle()
                    .fill(
                        LinearGradient(
                            colors: [
                                Color.cyan.opacity(0),
                                Color.cyan.opacity(0.1),
                                Color.cyan.opacity(0)
                            ],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )
                    .frame(height: 40)
                    .blur(radius: 12)
                    .offset(y: offset * (geo.size.height / 2 - 20) + 15)
            }
        }
        .onAppear {
            withAnimation(
                .easeInOut(duration: 2.0)
                .repeatForever(autoreverses: true)
            ) {
                offset = 1
            }
        }
    }
}

// MARK: - 动态加载点动画

struct AnimatedDot: View {
    let delay: Double
    @State private var scale: CGFloat = 0.5
    @State private var opacity: Double = 0.3

    var body: some View {
        Circle()
            .fill(Color.white)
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
