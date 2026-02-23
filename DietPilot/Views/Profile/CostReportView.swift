//
//  CostReportView.swift
//  DietPilot
//
//  Created by Claude Code on 2/22/26.
//

import SwiftUI
import Charts

/// API 成本报告视图
struct CostReportView: View {
    @State private var todayStats: UsageStatistics?
    @State private var monthStats: UsageStatistics?
    @State private var isLoading = true

    var body: some View {
        List {
            if isLoading {
                Section {
                    ProgressView("加载中...")
                        .frame(maxWidth: .infinity)
                }
            } else {
                // 今日统计
                if let today = todayStats {
                    Section("今日使用") {
                        StatRow(label: "API 调用次数", value: "\(today.totalCalls) 次")
                        StatRow(label: "Token 使用量", value: formatTokens(today.totalTokens))
                        StatRow(label: "预估成本", value: today.formattedCost, highlight: true)
                        StatRow(label: "平均成本/次", value: today.formattedAverageCost)
                    }

                    // 今日各提供商统计
                    Section("提供商分布（今日）") {
                        ForEach(APIProvider.allCases, id: \.self) { provider in
                            if let stats = today.byProvider[provider], stats.callCount > 0 {
                                ProviderRow(stats: stats)
                            }
                        }
                    }
                }

                // 本月统计
                if let month = monthStats {
                    Section("本月累计") {
                        StatRow(label: "API 调用次数", value: "\(month.totalCalls) 次")
                        StatRow(label: "Token 使用量", value: formatTokens(month.totalTokens))
                        StatRow(label: "预估成本", value: month.formattedCost, highlight: true)
                        StatRow(label: "平均成本/次", value: month.formattedAverageCost)
                    }

                    // 本月各提供商统计
                    Section("提供商分布（本月）") {
                        ForEach(APIProvider.allCases, id: \.self) { provider in
                            if let stats = month.byProvider[provider], stats.callCount > 0 {
                                ProviderRow(stats: stats)
                            }
                        }
                    }

                    // 饼图展示
                    if !month.byProvider.isEmpty {
                        Section("成本占比（本月）") {
                            costPieChart(for: month)
                                .frame(height: 250)
                        }
                    }
                }

                // 说明
                Section {
                    Text("成本根据各 AI 提供商的官方定价估算。实际费用以提供商账单为准。")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .navigationTitle("API 使用报告")
        .navigationBarTitleDisplayMode(.inline)
        .refreshable {
            await loadStatistics()
        }
        .task {
            await loadStatistics()
        }
    }

    // MARK: - Cost Pie Chart

    @ViewBuilder
    private func costPieChart(for stats: UsageStatistics) -> some View {
        let chartData = stats.byProvider.values
            .filter { $0.totalCost > 0 }
            .sorted { $0.totalCost > $1.totalCost }

        if chartData.isEmpty {
            Text("暂无成本数据")
                .font(.caption)
                .foregroundStyle(.secondary)
                .frame(maxWidth: .infinity, alignment: .center)
        } else {
            Chart(chartData, id: \.provider) { providerStats in
                SectorMark(
                    angle: .value("成本", providerStats.totalCost),
                    innerRadius: .ratio(0.5),
                    angularInset: 2
                )
                .foregroundStyle(by: .value("提供商", providerStats.provider.displayName))
                .annotation(position: .overlay) {
                    VStack(spacing: 4) {
                        Text(providerStats.provider.displayName)
                            .font(.caption2.bold())
                        Text(String(format: "$%.4f", providerStats.totalCost))
                            .font(.caption2)
                    }
                    .foregroundStyle(.white)
                }
            }
            .padding()
        }
    }

    // MARK: - Actions

    private func loadStatistics() async {
        isLoading = true

        let tracker = CostTracker.shared

        todayStats = await tracker.getTodayStatistics()
        monthStats = await tracker.getCurrentMonthStatistics()

        isLoading = false
    }

    private func formatTokens(_ tokens: Int) -> String {
        if tokens >= 1_000_000 {
            return String(format: "%.2fM", Double(tokens) / 1_000_000)
        } else if tokens >= 1_000 {
            return String(format: "%.1fK", Double(tokens) / 1_000)
        } else {
            return "\(tokens)"
        }
    }
}

// MARK: - Supporting Views

struct StatRow: View {
    let label: String
    let value: String
    var highlight: Bool = false

    var body: some View {
        HStack {
            Text(label)
                .font(.subheadline)
            Spacer()
            Text(value)
                .font(highlight ? .headline.bold() : .subheadline)
                .foregroundStyle(highlight ? .blue : .primary)
        }
    }
}

struct ProviderRow: View {
    let stats: ProviderStatistics

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(stats.provider.displayName)
                    .font(.subheadline.bold())
                Spacer()
                Text(String(format: "$%.4f", stats.totalCost))
                    .font(.subheadline.bold())
                    .foregroundStyle(.blue)
            }

            HStack(spacing: 16) {
                Label("\(stats.callCount) 次", systemImage: "phone")
                    .font(.caption)
                    .foregroundStyle(.secondary)

                Label(formatTokens(stats.totalTokens), systemImage: "textformat")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            // Token 分布
            HStack(spacing: 8) {
                Text("输入: \(formatTokens(stats.totalInputTokens))")
                    .font(.caption2)
                    .foregroundStyle(.secondary)

                Text("•")
                    .font(.caption2)
                    .foregroundStyle(.tertiary)

                Text("输出: \(formatTokens(stats.totalOutputTokens))")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.vertical, 4)
    }

    private func formatTokens(_ tokens: Int) -> String {
        if tokens >= 1_000_000 {
            return String(format: "%.2fM", Double(tokens) / 1_000_000)
        } else if tokens >= 1_000 {
            return String(format: "%.1fK", Double(tokens) / 1_000)
        } else {
            return "\(tokens)"
        }
    }
}

// MARK: - Preview

#Preview {
    NavigationStack {
        CostReportView()
    }
}
