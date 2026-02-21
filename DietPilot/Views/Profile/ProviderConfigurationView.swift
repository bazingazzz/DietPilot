//
//  ProviderConfigurationView.swift
//  DietPilot
//
//  Created by bruce on 2/20/26.
//

import SwiftUI

/// 单个 API 提供商的配置视图
struct ProviderConfigurationView: View {
    @Environment(\.dismiss) private var dismiss
    @StateObject private var manager = APIConfigurationManager.shared

    let provider: APIProvider

    @State private var apiKey: String = ""
    @State private var baseURL: String = ""
    @State private var selectedModel: String = ""
    @State private var isKeyVisible: Bool = false
    @State private var isTesting: Bool = false
    @State private var testResult: TestResult?
    @State private var showSaveSuccess: Bool = false

    enum TestResult {
        case success
        case failure(String)
    }

    var body: some View {
        NavigationStack {
            ZStack {
                Color(.systemGroupedBackground).ignoresSafeArea()

                ScrollView {
                    VStack(spacing: 24) {

                        // 提供商信息
                        providerInfoCard

                        // 配置表单
                        VStack(alignment: .leading, spacing: 20) {

                            // API Key 输入（如果需要）
                            if provider.requiresAPIKey {
                                VStack(alignment: .leading, spacing: 8) {
                                    Text("API Key")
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
                                    .background(
                                        RoundedRectangle(cornerRadius: 12)
                                            .fill(Color(.secondarySystemGroupedBackground))
                                    )

                                    // 帮助链接
                                    if !provider.documentationURL.isEmpty {
                                        Link(destination: URL(string: provider.documentationURL)!) {
                                            HStack(spacing: 4) {
                                                Image(systemName: "questionmark.circle")
                                                Text("如何获取 API Key？")
                                            }
                                            .font(.caption)
                                            .foregroundStyle(.blue)
                                        }
                                    }
                                }
                            }

                            // Base URL 输入
                            VStack(alignment: .leading, spacing: 8) {
                                Text("API 端点")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                    .textCase(.uppercase)
                                    .tracking(0.5)

                                TextField(provider.defaultBaseURL, text: $baseURL)
                                    .font(.system(.body, design: .monospaced))
                                    .autocorrectionDisabled()
                                    .textInputAutocapitalization(.never)
                                    .padding(14)
                                    .background(
                                        RoundedRectangle(cornerRadius: 12)
                                            .fill(Color(.secondarySystemGroupedBackground))
                                    )

                                Text("自定义 API 端点 URL（可选）")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }

                            // 模型选择
                            if !provider.supportedModels.isEmpty {
                                VStack(alignment: .leading, spacing: 8) {
                                    Text("模型")
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                        .textCase(.uppercase)
                                        .tracking(0.5)

                                    Picker("模型", selection: $selectedModel) {
                                        ForEach(provider.supportedModels, id: \.self) { model in
                                            Text(model).tag(model)
                                        }
                                    }
                                    .pickerStyle(.menu)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    .padding(14)
                                    .background(
                                        RoundedRectangle(cornerRadius: 12)
                                            .fill(Color(.secondarySystemGroupedBackground))
                                    )
                                }
                            } else {
                                VStack(alignment: .leading, spacing: 8) {
                                    Text("模型名称")
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                        .textCase(.uppercase)
                                        .tracking(0.5)

                                    TextField("输入模型名称", text: $selectedModel)
                                        .font(.system(.body, design: .monospaced))
                                        .padding(14)
                                        .background(
                                            RoundedRectangle(cornerRadius: 12)
                                                .fill(Color(.secondarySystemGroupedBackground))
                                        )
                                }
                            }
                        }

                        // 测试连接
                        testConnectionSection

                        // 操作按钮
                        actionButtons
                    }
                    .padding()
                }
            }
            .navigationTitle(provider.displayName)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { dismiss() }
                        .foregroundStyle(.secondary)
                }
            }
            .onAppear {
                loadConfiguration()
            }
            .alert("保存成功", isPresented: $showSaveSuccess) {
                Button("确定", role: .cancel) {
                    dismiss()
                }
            } message: {
                Text("配置已保存并设为当前使用的提供商")
            }
        }
    }

    // MARK: - 提供商信息卡片

    private var providerInfoCard: some View {
        HStack(spacing: 16) {
            Image(systemName: provider.icon)
                .font(.system(size: 40))
                .foregroundStyle(.primary)
                .frame(width: 64, height: 64)
                .background(
                    Circle()
                        .fill(Color(.tertiarySystemGroupedBackground))
                )

            VStack(alignment: .leading, spacing: 4) {
                Text(provider.displayName)
                    .font(.system(.title3, design: .rounded, weight: .bold))

                Text(provider.description)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(20)
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(Color(.secondarySystemGroupedBackground))
        )
    }

    // MARK: - 测试连接

    private var testConnectionSection: some View {
        VStack(spacing: 12) {
            Button {
                Task {
                    await testConnection()
                }
            } label: {
                HStack {
                    if isTesting {
                        ProgressView()
                            .tint(.white)
                    } else {
                        Image(systemName: "network")
                    }
                    Text(isTesting ? "测试中..." : "测试连接")
                }
                .font(.system(.body, design: .rounded, weight: .semibold))
                .frame(maxWidth: .infinity)
                .padding(.vertical, 14)
                .foregroundStyle(.white)
                .background(
                    RoundedRectangle(cornerRadius: 12)
                        .fill(isTesting ? Color.secondary : Color.blue)
                )
            }
            .disabled(isTesting || !isConfigValid)
            .buttonStyle(.plain)

            // 测试结果
            if let result = testResult {
                HStack(spacing: 8) {
                    Image(systemName: result.isSuccess ? "checkmark.circle.fill" : "xmark.circle.fill")
                    Text(result.message)
                        .font(.subheadline)
                }
                .foregroundStyle(result.isSuccess ? .green : .red)
                .padding(12)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(
                    RoundedRectangle(cornerRadius: 12)
                        .fill((result.isSuccess ? Color.green : Color.red).opacity(0.1))
                )
            }
        }
    }

    // MARK: - 操作按钮

    private var actionButtons: some View {
        VStack(spacing: 12) {
            // 保存并使用
            Button {
                saveAndActivate()
            } label: {
                Text("保存并使用")
                    .font(.system(.body, design: .rounded, weight: .semibold))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 16)
                    .foregroundStyle(.white)
                    .background(
                        RoundedRectangle(cornerRadius: 14)
                            .fill(isConfigValid ? Color.primary : Color.secondary)
                    )
            }
            .disabled(!isConfigValid)
            .buttonStyle(.plain)

            // 仅保存
            Button {
                saveConfiguration()
            } label: {
                Text("仅保存配置")
                    .font(.system(.subheadline, design: .rounded))
                    .foregroundStyle(.primary)
            }
            .disabled(!isConfigValid)

            // 删除配置
            if manager.configurations[provider] != nil {
                Button(role: .destructive) {
                    deleteConfiguration()
                } label: {
                    Text("删除此配置")
                        .font(.subheadline)
                }
            }
        }
    }

    // MARK: - 逻辑

    private var isConfigValid: Bool {
        if provider.requiresAPIKey && apiKey.isEmpty {
            return false
        }
        if baseURL.isEmpty {
            return false
        }
        if selectedModel.isEmpty {
            return false
        }
        return true
    }

    private func loadConfiguration() {
        if let config = manager.configurations[provider] {
            apiKey = config.apiKey
            baseURL = config.baseURL
            selectedModel = config.model
        } else {
            baseURL = provider.defaultBaseURL
            selectedModel = provider.defaultModel
        }
    }

    private func saveConfiguration() {
        let config = APIConfiguration(
            provider: provider,
            apiKey: apiKey,
            baseURL: baseURL.isEmpty ? provider.defaultBaseURL : baseURL,
            model: selectedModel
        )
        manager.saveConfiguration(config)
    }

    private func saveAndActivate() {
        saveConfiguration()
        manager.setCurrentProvider(provider)
        showSaveSuccess = true
    }

    private func deleteConfiguration() {
        manager.deleteConfiguration(for: provider)
        dismiss()
    }

    private func testConnection() async {
        isTesting = true
        testResult = nil

        let config = APIConfiguration(
            provider: provider,
            apiKey: apiKey,
            baseURL: baseURL.isEmpty ? provider.defaultBaseURL : baseURL,
            model: selectedModel
        )

        do {
            let service = VisionServiceFactory.createService(for: config)
            let success = try await service.testConnection()
            testResult = success ? .success : .failure("连接失败")
        } catch {
            testResult = .failure(error.localizedDescription)
        }

        isTesting = false
    }
}

// MARK: - TestResult Extension

extension ProviderConfigurationView.TestResult {
    var isSuccess: Bool {
        if case .success = self {
            return true
        }
        return false
    }

    var message: String {
        switch self {
        case .success:
            return "连接成功！API 工作正常"
        case .failure(let error):
            return "连接失败：\(error)"
        }
    }
}

#Preview {
    ProviderConfigurationView(provider: .claude)
}
