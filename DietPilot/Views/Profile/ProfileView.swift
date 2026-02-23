//
//  ProfileView.swift
//  DietPilot
//
//  Created by bruce on 2/20/26.
//

import SwiftUI
import SwiftData

struct ProfileView: View {
    @Environment(\.modelContext) private var modelContext
    @Query private var profiles: [UserProfile]

    @State private var showingGoalSetting = false
    @State private var isEditingProfile = false
    @State private var showingAPISettings = false
    @State private var showingAgentSettings = false
    @State private var showingCostReport = false
    @State private var showingAgentChat = false

    // 编辑状态
    @State private var name: String = ""
    @State private var genderSelection: Gender = .male
    @State private var age: Int = 25
    @State private var heightCm: Double = 170
    @State private var weightKg: Double = 65

    private var profile: UserProfile? { profiles.first }

    private var bmi: Double? {
        guard let p = profile else { return nil }
        return CalorieCalculator.bmi(weightKg: p.weightKg, heightCm: p.heightCm)
    }

    var body: some View {
        ZStack {
            Color(.systemGroupedBackground).ignoresSafeArea()

            ScrollView {
                VStack(spacing: 24) {

                    if let p = profile {
                        // 个人档案卡片
                        profileCard(p)

                        // 健康指标卡片
                        healthMetricsCard(p)

                        // 目标设置
                        goalCard(p)

                        // API 设置
                        apiSettingsCard

                        // Agent 设置
                        agentSettingsCard

                        // 系统设置
                        systemSettingsCard
                    } else {
                        emptyProfileCard
                    }
                }
                .padding()
            }
        }
        .navigationTitle("我的")
        .navigationBarTitleDisplayMode(.large)
        .toolbar {
            if profile != nil {
                ToolbarItem(placement: .primaryAction) {
                    Button(isEditingProfile ? "完成" : "编辑") {
                        if isEditingProfile { saveProfile() }
                        else { loadProfileToState() }
                        withAnimation { isEditingProfile.toggle() }
                    }
                    .fontWeight(.medium)
                }
            }
        }
        .sheet(isPresented: $showingAPISettings) {
            EnhancedAPISettingsView()
        }
        .sheet(isPresented: $showingCostReport) {
            NavigationStack {
                CostReportView()
            }
        }
        .sheet(isPresented: $showingAgentChat) {
            AgentChatView()
        }
    }

    // MARK: - 个人档案卡片

    private func profileCard(_ p: UserProfile) -> some View {
        VStack(alignment: .leading, spacing: 16) {
            sectionHeader("个人信息")

            if isEditingProfile {
                VStack(spacing: 12) {
                    TextField("姓名", text: $name)
                        .font(.system(.body, design: .rounded))
                        .padding(12)
                        .background(Color(.tertiarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 10))

                    HStack(spacing: 12) {
                        Picker("性别", selection: $genderSelection) {
                            ForEach(Gender.allCases, id: \.self) {
                                Text($0.displayName).tag($0)
                            }
                        }
                        .pickerStyle(.segmented)
                    }

                    Stepper("年龄：\(age) 岁", value: $age, in: 10...100)
                        .font(.system(.body, design: .rounded))

                    HStack {
                        Text("身高")
                            .font(.system(.body, design: .rounded))
                        Spacer()
                        TextField("170", value: $heightCm, format: .number)
                            .keyboardType(.decimalPad)
                            .multilineTextAlignment(.trailing)
                            .frame(width: 60)
                            .font(.system(.body, design: .rounded, weight: .medium))
                        Text("cm").foregroundStyle(.secondary).font(.subheadline)
                    }

                    HStack {
                        Text("体重")
                            .font(.system(.body, design: .rounded))
                        Spacer()
                        TextField("65", value: $weightKg, format: .number)
                            .keyboardType(.decimalPad)
                            .multilineTextAlignment(.trailing)
                            .frame(width: 60)
                            .font(.system(.body, design: .rounded, weight: .medium))
                        Text("kg").foregroundStyle(.secondary).font(.subheadline)
                    }
                }
            } else {
                VStack(spacing: 0) {
                    infoRow("姓名", value: p.name.isEmpty ? "未设置" : p.name)
                    Divider().padding(.leading)
                    infoRow("性别", value: p.genderEnum.displayName)
                    Divider().padding(.leading)
                    infoRow("年龄", value: "\(p.age) 岁")
                    Divider().padding(.leading)
                    infoRow("身高", value: String(format: "%.0f cm", p.heightCm))
                    Divider().padding(.leading)
                    infoRow("体重", value: String(format: "%.1f kg", p.weightKg))
                }
                .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 12))
            }
        }
    }

    // MARK: - 健康指标卡片

    private func healthMetricsCard(_ p: UserProfile) -> some View {
        VStack(alignment: .leading, spacing: 16) {
            sectionHeader("健康指标")

            HStack(spacing: 12) {
                if let bmiVal = bmi {
                    metricCell(
                        value: String(format: "%.1f", bmiVal),
                        unit: CalorieCalculator.bmiCategory(bmi: bmiVal),
                        label: "BMI",
                        color: bmiColor(bmiVal)
                    )
                }

                let bmr = CalorieCalculator.bmr(
                    gender: p.genderEnum,
                    weightKg: p.weightKg,
                    heightCm: p.heightCm,
                    age: p.age
                )
                let tdeeVal = CalorieCalculator.tdee(bmr: bmr, activityLevel: p.activityLevelEnum)

                metricCell(
                    value: "\(Int(bmr))",
                    unit: "kcal",
                    label: "基础代谢",
                    color: .primary
                )

                metricCell(
                    value: "\(Int(tdeeVal))",
                    unit: "kcal",
                    label: "每日消耗",
                    color: .primary
                )
            }
        }
    }

    // MARK: - 目标卡片

    private func goalCard(_ p: UserProfile) -> some View {
        VStack(alignment: .leading, spacing: 16) {
            sectionHeader("目标与活动")

            VStack(spacing: 0) {
                infoRow("减脂目标", value: p.dietGoalEnum.displayName)
                Divider().padding(.leading)
                infoRow("活动水平", value: p.activityLevelEnum.displayName)
                Divider().padding(.leading)

                NavigationLink {
                    GoalSettingView(profile: p)
                } label: {
                    HStack {
                        Text("修改目标设置")
                            .font(.system(.subheadline, design: .rounded))
                            .foregroundStyle(.primary)
                        Spacer()
                        Image(systemName: "chevron.right")
                            .font(.caption)
                            .foregroundStyle(.tertiary)
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 14)
                }
                .buttonStyle(.plain)
            }
            .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 12))
        }
    }

    // MARK: - API 设置卡片

    private var apiSettingsCard: some View {
        VStack(alignment: .leading, spacing: 16) {
            sectionHeader("AI 设置")

            VStack(spacing: 0) {
                Button {
                    showingAPISettings = true
                } label: {
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("AI 视觉识别")
                                .font(.system(.subheadline, design: .rounded))
                                .foregroundStyle(.primary)

                            let manager = APIConfigurationManager.shared
                            if let config = manager.currentConfiguration, config.isValid {
                                Text("\(manager.currentProvider.displayName) · 已配置 ✓")
                                    .font(.caption)
                                    .foregroundStyle(.green)
                            } else {
                                Text("未配置，点击设置")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                        }
                        Spacer()
                        Image(systemName: "chevron.right")
                            .font(.caption)
                            .foregroundStyle(.tertiary)
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 14)
                }
                .buttonStyle(.plain)
            }
            .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 12))
        }
    }

    // MARK: - Agent 设置卡片

    private var agentSettingsCard: some View {
        VStack(alignment: .leading, spacing: 16) {
            sectionHeader("智能助手")

            VStack(spacing: 0) {
                // AI 营养师对话
                Button {
                    showingAgentChat = true
                } label: {
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("AI 营养师对话")
                                .font(.system(.subheadline, design: .rounded))
                                .foregroundStyle(.primary)

                            Text("询问任何关于饮食、营养的问题")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                        Image(systemName: "chevron.right")
                            .font(.caption)
                            .foregroundStyle(.tertiary)
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 14)
                }
                .buttonStyle(.plain)

                Divider()
                    .padding(.leading, 16)

                // 成本报告
                Button {
                    showingCostReport = true
                } label: {
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("API 使用报告")
                                .font(.system(.subheadline, design: .rounded))
                                .foregroundStyle(.primary)

                            Text("查看 AI 调用统计和成本")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                        Image(systemName: "chevron.right")
                            .font(.caption)
                            .foregroundStyle(.tertiary)
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 14)
                }
                .buttonStyle(.plain)
            }
            .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 12))
        }
    }

    // MARK: - 系统设置卡片

    private var systemSettingsCard: some View {
        VStack(alignment: .leading, spacing: 16) {
            sectionHeader("系统")

            VStack(spacing: 0) {
                // 关于
                Button {} label: {
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("关于 DietPilot")
                                .font(.system(.subheadline, design: .rounded))
                                .foregroundStyle(.primary)

                            Text("版本 1.0.0")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                        Image(systemName: "chevron.right")
                            .font(.caption)
                            .foregroundStyle(.tertiary)
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 14)
                }
                .buttonStyle(.plain)
            }
            .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 12))
        }
    }

    // MARK: - 空状态卡片

    private var emptyProfileCard: some View {
        VStack(spacing: 20) {
            Image(systemName: "person.crop.circle.badge.plus")
                .font(.system(size: 52, weight: .ultraLight))
                .foregroundStyle(.secondary)

            VStack(spacing: 6) {
                Text("创建个人档案")
                    .font(.system(.title3, design: .rounded, weight: .semibold))
                Text("填写基本信息以获得精准的\n热量和营养建议")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }

            Button {
                let p = UserProfile()
                modelContext.insert(p)
                loadProfileToState()
                withAnimation { isEditingProfile = true }
            } label: {
                Text("开始设置")
                    .font(.system(.body, design: .rounded, weight: .semibold))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                    .foregroundStyle(.white)
                    .background(Color.primary, in: RoundedRectangle(cornerRadius: 14))
            }
            .buttonStyle(.plain)
            .padding(.horizontal, 40)

            // API 设置也放在空状态下
            apiSettingsCard
        }
        .padding(.top, 40)
    }

    // MARK: - 子视图

    private func sectionHeader(_ title: String) -> some View {
        Text(title)
            .font(.caption)
            .foregroundStyle(.secondary)
            .textCase(.uppercase)
            .tracking(0.5)
    }

    private func infoRow(_ label: String, value: String) -> some View {
        HStack {
            Text(label)
                .font(.system(.subheadline, design: .rounded))
            Spacer()
            Text(value)
                .font(.system(.subheadline, design: .rounded))
                .foregroundStyle(.secondary)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 14)
    }

    private func metricCell(value: String, unit: String, label: String, color: Color) -> some View {
        VStack(spacing: 4) {
            Text(label)
                .font(.caption2)
                .foregroundStyle(.secondary)
                .textCase(.uppercase)
            Text(value)
                .font(.system(.title3, design: .rounded, weight: .bold))
                .foregroundStyle(color)
            Text(unit)
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 14)
        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 12))
    }

    private func bmiColor(_ bmi: Double) -> Color {
        switch bmi {
        case ..<18.5: return .blue
        case 18.5..<24.0: return .green
        case 24.0..<28.0: return .orange
        default: return .red
        }
    }

    // MARK: - 逻辑

    private func loadProfileToState() {
        guard let p = profile else { return }
        name            = p.name
        genderSelection = p.genderEnum
        age             = p.age
        heightCm        = p.heightCm
        weightKg        = p.weightKg
    }

    private func saveProfile() {
        guard let p = profile else { return }
        p.name      = name
        p.gender    = genderSelection.rawValue
        p.age       = age
        p.heightCm  = heightCm
        p.weightKg  = weightKg
        p.updatedAt = Date()

        let g = CalorieCalculator.generateDailyGoal(from: p)
        let daily = DailyGoal()
        daily.date                  = Calendar.current.startOfDay(for: Date())
        daily.calorieTarget         = g.calorieTarget
        daily.proteinTarget         = g.proteinTarget
        daily.fatTarget             = g.fatTarget
        daily.carbTarget            = g.carbTarget
        daily.exerciseCalorieTarget = g.exerciseCalorieTarget
        daily.isAutoGenerated       = true
        daily.userProfile           = p
        modelContext.insert(daily)
    }
}

// MARK: - API Key 设置页

struct APISettingsView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var apiKey: String = ""
    @State private var isKeyVisible: Bool = false

    var body: some View {
        NavigationStack {
            ZStack {
                Color(.systemGroupedBackground).ignoresSafeArea()
                VStack(spacing: 24) {
                    VStack(alignment: .leading, spacing: 16) {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Claude API Key")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                                .textCase(.uppercase)
                                .tracking(0.5)

                            HStack {
                                Group {
                                    if isKeyVisible {
                                        TextField("sk-ant-...", text: $apiKey)
                                    } else {
                                        SecureField("sk-ant-...", text: $apiKey)
                                    }
                                }
                                .font(.system(.body, design: .monospaced))
                                .autocorrectionDisabled()
                                .textInputAutocapitalization(.never)

                                Button {
                                    isKeyVisible.toggle()
                                } label: {
                                    Image(systemName: isKeyVisible ? "eye.slash" : "eye")
                                        .foregroundStyle(.secondary)
                                }
                            }
                            .padding(14)
                            .background(Color(.secondarySystemGroupedBackground),
                                        in: RoundedRectangle(cornerRadius: 12))
                        }

                        Text("API Key 仅保存在本设备，不会上传到任何服务器。\n前往 console.anthropic.com 获取你的 API Key。")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }

                    Button {
                        ClaudeVisionService.shared.saveAPIKey(apiKey.trimmingCharacters(in: .whitespaces))
                        dismiss()
                    } label: {
                        Text("保存")
                            .font(.system(.body, design: .rounded, weight: .semibold))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 16)
                            .foregroundStyle(.white)
                            .background(apiKey.isEmpty ? Color.secondary : Color.primary,
                                        in: RoundedRectangle(cornerRadius: 16))
                    }
                    .disabled(apiKey.isEmpty)
                    .buttonStyle(.plain)

                    if !apiKey.isEmpty {
                        Button {
                            ClaudeVisionService.shared.saveAPIKey("")
                            apiKey = ""
                        } label: {
                            Text("清除 API Key")
                                .font(.subheadline)
                                .foregroundStyle(.red)
                        }
                    }

                    Spacer()
                }
                .padding()
            }
            .navigationTitle("API 设置")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { dismiss() }
                        .foregroundStyle(.secondary)
                }
            }
            .onAppear {
                apiKey = ClaudeVisionService.shared.apiKeyFromStorage()
            }
        }
    }
}

#Preview {
    ProfileView()
        .modelContainer(for: [UserProfile.self, DailyGoal.self], inMemory: true)
}
