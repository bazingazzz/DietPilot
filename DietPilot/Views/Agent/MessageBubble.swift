//
//  MessageBubble.swift
//  DietPilot
//
//  Created by Claude Code on 2/22/26.
//

import SwiftUI

/// 消息气泡组件 - 展示对话消息
struct MessageBubble: View {
    let message: ConversationMessage

    var body: some View {
        HStack(alignment: .bottom, spacing: 8) {
            if isUser {
                Spacer()
            }

            VStack(alignment: isUser ? .trailing : .leading, spacing: 4) {
                // 消息内容
                Text(message.content)
                    .font(.body)
                    .foregroundStyle(isUser ? .white : .primary)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 12)
                    .background(
                        RoundedRectangle(cornerRadius: 18)
                            .fill(isUser ? Color.blue : Color(.secondarySystemGroupedBackground))
                    )

                // 时间戳
                Text(message.timestamp, style: .time)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 4)
            }
            .frame(maxWidth: UIScreen.main.bounds.width * 0.75, alignment: isUser ? .trailing : .leading)

            if !isUser {
                Spacer()
            }
        }
    }

    private var isUser: Bool {
        message.role == "user"
    }
}

// MARK: - Preview

#Preview("用户消息") {
    MessageBubble(
        message: ConversationMessage(
            role: "user",
            content: "我今天吃了鸡胸肉和西兰花，热量是多少？",
            timestamp: Date()
        )
    )
    .padding()
}

#Preview("AI 消息") {
    MessageBubble(
        message: ConversationMessage(
            role: "assistant",
            content: "根据您的描述，鸡胸肉（100g）约 165 kcal，西兰花（100g）约 34 kcal。如果您提供具体的份量，我可以给出更精确的计算。另外，这是一份非常健康的低脂高蛋白搭配！",
            timestamp: Date()
        )
    )
    .padding()
}

#Preview("对话列表") {
    ScrollView {
        VStack(spacing: 12) {
            MessageBubble(
                message: ConversationMessage(
                    role: "user",
                    content: "早上好！今天我的热量目标是多少？",
                    timestamp: Date().addingTimeInterval(-300)
                )
            )

            MessageBubble(
                message: ConversationMessage(
                    role: "assistant",
                    content: "早上好！根据您的个人档案，今天的热量目标是 1800 kcal。建议分配：早餐 450 kcal，午餐 600 kcal，晚餐 600 kcal，加餐 150 kcal。",
                    timestamp: Date().addingTimeInterval(-280)
                )
            )

            MessageBubble(
                message: ConversationMessage(
                    role: "user",
                    content: "我刚跑步 30 分钟，消耗了多少热量？",
                    timestamp: Date().addingTimeInterval(-60)
                )
            )

            MessageBubble(
                message: ConversationMessage(
                    role: "assistant",
                    content: "太棒了！根据您的体重和跑步强度，30 分钟跑步大约消耗 300-400 kcal。这意味着今天您可以多摄入这部分热量，或者保持原计划以加快减脂进度。",
                    timestamp: Date()
                )
            )
        }
        .padding()
    }
}
