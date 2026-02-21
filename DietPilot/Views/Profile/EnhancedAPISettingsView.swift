//
//  EnhancedAPISettingsView.swift
//  DietPilot
//
//  Created by bruce on 2/20/26.
//

import SwiftUI

/// 增强的 API 设置视图
struct EnhancedAPISettingsView: View {
    @Environment(\.dismiss) private var dismiss
    @StateObject private var manager = APIConfigurationManager.shared

    @State private var selectedProvider: APIProvider?
    @State private var showProviderSelection = false

    var body: some View {
        NavigationStack {
            ZStack {
                Color(.systemGroupedBackground).ignoresSafeArea()

                ScrollView {
                    VStack(spacing: 24) {

                        // 当前提供商卡片
                        currentProviderCard

                        // 所有提供商列表
                        VStack(alignment: .leading, spacing: 16) {
                            Text("可用的 API 提供商")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                                .textCase(.uppercase)
                                .tracking(0.5)
                                .padding(.horizontal, 4)

                            VStack(spacing: 12) {
                                ForEach(APIProvider.allCases) { provider in
                                    ProviderCard(
                                        provider: provider,
                                        isActive: provider == manager.currentProvider,
                                        hasConfiguration: manager.configurations[provider] != nil,
                                        onTap: {
                                            selectedProvider = provider
                                            showProviderSelection = true
                                        }
                                    )
                                }
                            }
                        }
                    }
                    .padding()
                }
            }
            .navigationTitle("AI 视觉识别设置")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("完成") { dismiss() }
                        .fontWeight(.medium)
                }
            }
            .sheet(item: $selectedProvider) { provider in
                ProviderConfigurationView(provider: provider)
            }
        }
    }

    // MARK: - 当前提供商卡片

    private var currentProviderCard: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("当前使用")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .textCase(.uppercase)
                        .tracking(0.5)

                    Text(manager.currentProvider.displayName)
                        .font(.system(.title2, design: .rounded, weight: .bold))
                }

                Spacer()

                Image(systemName: manager.currentProvider.icon)
                    .font(.system(size: 32))
                    .foregroundStyle(.primary)
            }

            if let config = manager.currentConfiguration {
                // 配置状态
                HStack(spacing: 12) {
                    StatusBadge(
                        icon: config.isValid ? "checkmark.circle.fill" : "exclamationmark.circle.fill",
                        text: config.isValid ? "已配置" : "未配置",
                        color: config.isValid ? .green : .orange
                    )

                    StatusBadge(
                        icon: "cpu",
                        text: config.model,
                        color: .blue
                    )
                }

                // 描述
                Text(manager.currentProvider.description)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)

                // 操作按钮
                Button {
                    selectedProvider = manager.currentProvider
                    showProviderSelection = true
                } label: {
                    Text("修改配置")
                        .font(.system(.subheadline, design: .rounded, weight: .medium))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .foregroundStyle(.primary)
                        .background(Color(.tertiarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 12))
                }
                .buttonStyle(.plain)
            } else {
                Text("未配置")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(20)
        .background(
            RoundedRectangle(cornerRadius: 20)
                .fill(Color(.secondarySystemGroupedBackground))
        )
        .shadow(color: .black.opacity(0.05), radius: 10, y: 4)
    }
}

// MARK: - 提供商卡片

struct ProviderCard: View {
    let provider: APIProvider
    let isActive: Bool
    let hasConfiguration: Bool
    let onTap: () -> Void

    var body: some View {
        Button(action: onTap) {
            HStack(spacing: 16) {
                // 图标
                Image(systemName: provider.icon)
                    .font(.system(size: 24))
                    .foregroundStyle(isActive ? .white : .primary)
                    .frame(width: 48, height: 48)
                    .background(
                        Circle()
                            .fill(isActive ? Color.primary : Color(.tertiarySystemGroupedBackground))
                    )

                // 信息
                VStack(alignment: .leading, spacing: 4) {
                    Text(provider.displayName)
                        .font(.system(.body, design: .rounded, weight: .semibold))
                        .foregroundStyle(.primary)

                    Text(provider.description)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(2)
                }

                Spacer()

                // 状态指示
                VStack(alignment: .trailing, spacing: 4) {
                    if isActive {
                        Text("使用中")
                            .font(.caption2)
                            .fontWeight(.medium)
                            .foregroundStyle(.white)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                            .background(Capsule().fill(.green))
                    } else if hasConfiguration {
                        Image(systemName: "checkmark.circle.fill")
                            .foregroundStyle(.green)
                    }

                    Image(systemName: "chevron.right")
                        .font(.caption)
                        .foregroundStyle(.tertiary)
                }
            }
            .padding(16)
            .background(
                RoundedRectangle(cornerRadius: 16)
                    .fill(Color(.secondarySystemGroupedBackground))
            )
        }
        .buttonStyle(.plain)
    }
}

// MARK: - 状态徽章

struct StatusBadge: View {
    let icon: String
    let text: String
    let color: Color

    var body: some View {
        HStack(spacing: 4) {
            Image(systemName: icon)
                .font(.caption2)
            Text(text)
                .font(.caption2)
                .fontWeight(.medium)
        }
        .foregroundStyle(color)
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(
            Capsule()
                .fill(color.opacity(0.15))
        )
    }
}

// MARK: - Preview

#Preview {
    EnhancedAPISettingsView()
}
