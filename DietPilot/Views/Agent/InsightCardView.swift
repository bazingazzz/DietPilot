//
//  InsightCardView.swift
//  DietPilot
//
//  Created by Claude Code on 2/22/26.
//

import SwiftUI
import SwiftData

/// 智能建议卡片视图 - Agent 系统的核心 UI
struct InsightCardView: View {
    let insight: AgentInsight
    @EnvironmentObject var coordinator: AgentCoordinator

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            // 标题区域
            HStack(spacing: 12) {
                // 类型图标
                Image(systemName: iconName)
                    .font(.title2)
                    .foregroundStyle(priorityColor)

                VStack(alignment: .leading, spacing: 4) {
                    Text(insight.title)
                        .font(.headline)
                        .foregroundStyle(.primary)

                    Text(triggerDisplayName)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Spacer()

                // 优先级徽章
                PriorityBadge(priority: insight.priority)
            }

            // 内容区域
            Text(insight.content)
                .font(.body)
                .foregroundStyle(.secondary)
                .lineLimit(10)
                .fixedSize(horizontal: false, vertical: true)

            // 操作按钮区域
            if insight.actionable, let actionText = insight.actionText {
                Button {
                    handleAction()
                } label: {
                    HStack {
                        Text(actionText)
                        Image(systemName: "arrow.right.circle.fill")
                    }
                    .font(.subheadline.weight(.medium))
                }
                .buttonStyle(.bordered)
            }

            // 时间戳
            HStack {
                Text(insight.createdAt, style: .relative)
                    .font(.caption)
                    .foregroundStyle(.tertiary)

                Spacer()

                if !insight.read {
                    Circle()
                        .fill(.blue)
                        .frame(width: 6, height: 6)
                }
            }

            // 【新增】用户反馈按钮
            if !insight.dismissed {
                Divider()
                    .padding(.vertical, 4)

                HStack(spacing: 12) {
                    Text("这条建议有用吗？")
                        .font(.caption)
                        .foregroundStyle(.secondary)

                    Spacer()

                    Button {
                        coordinator.provideFeedback(for: insight, feedback: .helpful)
                    } label: {
                        HStack(spacing: 4) {
                            Image(systemName: "hand.thumbsup.fill")
                            Text("有用")
                        }
                        .font(.caption)
                    }
                    .buttonStyle(.bordered)
                    .tint(.green)

                    Button {
                        coordinator.provideFeedback(for: insight, feedback: .notHelpful)
                    } label: {
                        HStack(spacing: 4) {
                            Image(systemName: "hand.thumbsdown.fill")
                            Text("无用")
                        }
                        .font(.caption)
                    }
                    .buttonStyle(.bordered)
                    .tint(.orange)
                }
            }
        }
        .padding()
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(Color(.secondarySystemGroupedBackground))
                .shadow(color: priorityColor.opacity(0.1), radius: 4, x: 0, y: 2)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .strokeBorder(priorityColor.opacity(0.2), lineWidth: 1)
        )
        .onAppear {
            // 标记为已读
            if !insight.read {
                coordinator.markInsightAsRead(insight)
            }
        }
    }

    // MARK: - Computed Properties

    private var iconName: String {
        guard let type = InsightType(rawValue: insight.type) else {
            return "lightbulb.fill"
        }
        return type.iconName
    }

    private var priorityColor: Color {
        switch insight.priority {
        case 5: return .red        // 🔴 异常告警
        case 4: return .green      // 🟢 目标达成
        case 3: return .orange     // 🟠 重要提醒
        case 2: return .blue       // 🔵 周总结
        default: return .gray      // ⚪ 低优先级
        }
    }

    private var triggerDisplayName: String {
        guard let trigger = InsightTrigger(rawValue: insight.trigger) else {
            return "建议"
        }
        return trigger.displayName
    }

    // MARK: - Actions

    private func handleAction() {
        // TODO: 根据 actionData 执行具体操作
        // 例如：导航到详情页、打开设置等
        print("✨ 执行操作: \(insight.actionText ?? "未知")")
    }
}

// MARK: - Priority Badge

struct PriorityBadge: View {
    let priority: Int

    var body: some View {
        Text(priorityText)
            .font(.caption2.weight(.semibold))
            .foregroundStyle(.white)
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(
                Capsule()
                    .fill(priorityColor)
            )
    }

    private var priorityText: String {
        switch priority {
        case 5: return "紧急"
        case 4: return "重要"
        case 3: return "提醒"
        case 2: return "建议"
        default: return "一般"
        }
    }

    private var priorityColor: Color {
        switch priority {
        case 5: return .red
        case 4: return .green
        case 3: return .orange
        case 2: return .blue
        default: return .gray
        }
    }
}

// MARK: - Preview

#Preview("高优先级告警") {
    InsightCardView(
        insight: AgentInsight(
            type: InsightType.health.rawValue,
            priority: 5,
            trigger: InsightTrigger.patternDetected.rawValue,
            title: "⚠️ 热量持续超标",
            content: "最近 3 天热量持续超标，平均每天超 300 kcal。主要原因是晚餐高脂食物（炸鸡、炒菜）。建议：1. 晚餐改为清蒸或水煮 2. 增加蔬菜比例 3. 减少主食量。调整后预计 2 周可回到正轨！",
            actionable: true,
            actionText: "查看详情"
        )
    )
    .environmentObject(AgentCoordinator(modelContext: ModelContext(try! ModelContainer(for: AgentInsight.self))))
    .padding()
}

#Preview("餐后建议") {
    InsightCardView(
        insight: AgentInsight(
            type: InsightType.nutrition.rawValue,
            priority: 3,
            trigger: InsightTrigger.mealRecorded.rawValue,
            title: "餐后营养分析",
            content: "今日已摄入 1200 kcal，蛋白质 65g。晚餐建议控制在 700 kcal 内，增加蛋白质摄入（目标 40g），推荐鸡胸肉或豆腐。继续保持规律饮食！"
        )
    )
    .environmentObject(AgentCoordinator(modelContext: ModelContext(try! ModelContainer(for: AgentInsight.self))))
    .padding()
}

#Preview("周总结") {
    InsightCardView(
        insight: AgentInsight(
            type: InsightType.progress.rawValue,
            priority: 2,
            trigger: InsightTrigger.weeklyReview.rawValue,
            title: "本周总结",
            content: "本周平均每日 1820 kcal（目标 1800）✓。蛋白质 140g/天（达标 93%）。体重减少 0.6kg，符合预期。运动 5 次，消耗 2100 kcal。下周建议：继续保持当前结构，蛋白质略增加 5g/餐。你做得很棒！"
        )
    )
    .environmentObject(AgentCoordinator(modelContext: ModelContext(try! ModelContainer(for: AgentInsight.self))))
    .padding()
}
