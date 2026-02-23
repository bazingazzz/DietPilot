//
//  AgentChatView.swift
//  DietPilot
//
//  Created by Claude Code on 2/22/26.
//

import SwiftUI
import SwiftData

/// AI 营养师对话界面
struct AgentChatView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject var coordinator: AgentCoordinator

    @Query(sort: \ConversationMessage.timestamp) private var allMessages: [ConversationMessage]

    @State private var messageText = ""
    @State private var isLoading = false
    @State private var errorMessage: String?
    @State private var showError = false

    @FocusState private var isInputFocused: Bool

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                // 对话历史
                ScrollViewReader { proxy in
                    ScrollView {
                        LazyVStack(spacing: 12) {
                            if allMessages.isEmpty {
                                emptyStateView
                            } else {
                                ForEach(allMessages) { message in
                                    MessageBubble(message: message)
                                        .id(message.id)
                                }
                            }

                            // 加载指示器
                            if isLoading {
                                HStack {
                                    ProgressView()
                                        .padding(.horizontal, 16)
                                        .padding(.vertical, 12)
                                        .background(
                                            RoundedRectangle(cornerRadius: 18)
                                                .fill(Color(.secondarySystemGroupedBackground))
                                        )
                                    Spacer()
                                }
                            }
                        }
                        .padding()
                    }
                    .onChange(of: allMessages.count) { _, _ in
                        // 自动滚动到最新消息
                        if let lastMessage = allMessages.last {
                            withAnimation {
                                proxy.scrollTo(lastMessage.id, anchor: .bottom)
                            }
                        }
                    }
                }

                Divider()

                // 输入框
                inputBar
            }
            .navigationTitle("AI 营养师")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("关闭") {
                        dismiss()
                    }
                }

                ToolbarItem(placement: .primaryAction) {
                    Menu {
                        Button {
                            clearHistory()
                        } label: {
                            Label("清空对话", systemImage: "trash")
                        }

                        Button {
                            showQuickQuestions()
                        } label: {
                            Label("常见问题", systemImage: "questionmark.circle")
                        }
                    } label: {
                        Image(systemName: "ellipsis.circle")
                    }
                }
            }
            .alert("错误", isPresented: $showError) {
                Button("确定", role: .cancel) {}
            } message: {
                Text(errorMessage ?? "未知错误")
            }
        }
    }

    // MARK: - Empty State

    private var emptyStateView: some View {
        VStack(spacing: 16) {
            Image(systemName: "bubble.left.and.bubble.right.fill")
                .font(.system(size: 60))
                .foregroundStyle(.blue)

            Text("AI 营养师在线")
                .font(.title2.bold())

            Text("您可以询问任何关于饮食、营养、运动的问题")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)

            // 快捷问题
            VStack(alignment: .leading, spacing: 12) {
                Text("试试这些问题：")
                    .font(.caption.weight(.medium))
                    .foregroundStyle(.secondary)

                QuickQuestionButton("今天我的营养摄入如何？") {
                    sendQuickMessage("今天我的营养摄入如何？")
                }

                QuickQuestionButton("如何提高蛋白质摄入？") {
                    sendQuickMessage("如何提高蛋白质摄入？")
                }

                QuickQuestionButton("减脂期间可以吃零食吗？") {
                    sendQuickMessage("减脂期间可以吃零食吗？")
                }
            }
            .padding()
        }
        .padding()
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    // MARK: - Input Bar

    private var inputBar: some View {
        HStack(spacing: 12) {
            TextField("输入您的问题...", text: $messageText, axis: .vertical)
                .textFieldStyle(.plain)
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
                .background(
                    RoundedRectangle(cornerRadius: 20)
                        .fill(Color(.secondarySystemGroupedBackground))
                )
                .focused($isInputFocused)
                .lineLimit(1...5)

            Button {
                sendMessage()
            } label: {
                Image(systemName: isLoading ? "hourglass" : "arrow.up.circle.fill")
                    .font(.title2)
                    .foregroundStyle(canSend ? .blue : .gray)
            }
            .disabled(!canSend)
        }
        .padding(.horizontal)
        .padding(.vertical, 12)
        .background(Color(.systemGroupedBackground))
    }

    // MARK: - Computed Properties

    private var canSend: Bool {
        !messageText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && !isLoading
    }

    // MARK: - Actions

    private func sendMessage() {
        let trimmedText = messageText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedText.isEmpty else { return }

        // 保存用户消息
        let userMessage = ConversationMessage(
            role: "user",
            content: trimmedText,
            timestamp: Date()
        )
        modelContext.insert(userMessage)

        // 清空输入框
        messageText = ""
        isInputFocused = false
        isLoading = true

        // 调用 AI
        Task {
            do {
                let response = try await coordinator.handleUserMessage(trimmedText)

                // 保存 AI 回复
                let assistantMessage = ConversationMessage(
                    role: "assistant",
                    content: response,
                    timestamp: Date()
                )
                modelContext.insert(assistantMessage)

                try? modelContext.save()
            } catch {
                errorMessage = error.localizedDescription
                showError = true
            }

            isLoading = false
        }
    }

    private func sendQuickMessage(_ text: String) {
        messageText = text
        sendMessage()
    }

    private func clearHistory() {
        for message in allMessages {
            modelContext.delete(message)
        }
        try? modelContext.save()
    }

    private func showQuickQuestions() {
        // TODO: 展示常见问题列表
    }
}

// MARK: - Quick Question Button

struct QuickQuestionButton: View {
    let text: String
    let action: () -> Void

    init(_ text: String, action: @escaping () -> Void) {
        self.text = text
        self.action = action
    }

    var body: some View {
        Button(action: action) {
            HStack {
                Image(systemName: "bubble.left")
                    .font(.caption)
                Text(text)
                    .font(.subheadline)
                Spacer()
                Image(systemName: "arrow.right")
                    .font(.caption)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .background(
                RoundedRectangle(cornerRadius: 12)
                    .fill(Color(.tertiarySystemGroupedBackground))
            )
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Preview

#Preview {
    let config = ModelConfiguration(isStoredInMemoryOnly: true)
    let container = try! ModelContainer(
        for: ConversationMessage.self, AgentInsight.self,
        configurations: config
    )

    let coordinator = AgentCoordinator(modelContext: container.mainContext)

    return AgentChatView()
        .environmentObject(coordinator)
        .modelContainer(container)
}
