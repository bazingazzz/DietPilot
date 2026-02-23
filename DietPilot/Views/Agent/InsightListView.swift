//
//  InsightListView.swift
//  DietPilot
//
//  Created by Claude Code on 2/22/26.
//

import SwiftUI
import SwiftData

/// 智能建议列表视图 - 展示所有建议的完整页面
struct InsightListView: View {
    @Environment(\.modelContext) private var modelContext
    @EnvironmentObject var coordinator: AgentCoordinator

    @Query(
        filter: #Predicate<AgentInsight> { insight in
            !insight.dismissed
        },
        sort: [
            SortDescriptor(\AgentInsight.priority, order: .reverse),
            SortDescriptor(\AgentInsight.createdAt, order: .reverse)
        ]
    ) private var allInsights: [AgentInsight]

    @State private var showingDismissedOnly = false

    var body: some View {
        NavigationStack {
            Group {
                if allInsights.isEmpty {
                    emptyStateView
                } else {
                    insightListView
                }
            }
            .navigationTitle("智能建议")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Menu {
                        Button {
                            showingDismissedOnly.toggle()
                        } label: {
                            Label(
                                showingDismissedOnly ? "显示所有" : "显示已忽略",
                                systemImage: showingDismissedOnly ? "eye" : "eye.slash"
                            )
                        }

                        Button(role: .destructive) {
                            clearAllDismissed()
                        } label: {
                            Label("清除已忽略", systemImage: "trash")
                        }
                    } label: {
                        Image(systemName: "ellipsis.circle")
                    }
                }
            }
        }
    }

    // MARK: - Views

    private var insightListView: some View {
        ScrollView {
            LazyVStack(spacing: 16) {
                ForEach(displayedInsights) { insight in
                    InsightCardView(insight: insight)
                        .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                            Button(role: .destructive) {
                                dismissInsight(insight)
                            } label: {
                                Label("忽略", systemImage: "xmark")
                            }
                        }
                        .swipeActions(edge: .leading, allowsFullSwipe: false) {
                            if !insight.read {
                                Button {
                                    markAsRead(insight)
                                } label: {
                                    Label("已读", systemImage: "checkmark")
                                }
                                .tint(.blue)
                            }
                        }
                }
            }
            .padding()
        }
    }

    private var emptyStateView: some View {
        ContentUnavailableView {
            Label("暂无建议", systemImage: "lightbulb.slash")
        } description: {
            Text("当前没有待查看的智能建议。\n系统会在合适的时机为您生成个性化建议。")
        }
    }

    private var displayedInsights: [AgentInsight] {
        if showingDismissedOnly {
            return allInsights.filter { $0.dismissed }
        } else {
            return allInsights.filter { !$0.dismissed }
        }
    }

    // MARK: - Actions

    private func dismissInsight(_ insight: AgentInsight) {
        withAnimation {
            coordinator.dismissInsight(insight)
        }
    }

    private func markAsRead(_ insight: AgentInsight) {
        withAnimation {
            coordinator.markInsightAsRead(insight)
        }
    }

    private func clearAllDismissed() {
        let dismissedInsights = allInsights.filter { $0.dismissed }
        for insight in dismissedInsights {
            modelContext.delete(insight)
        }
        try? modelContext.save()
    }
}

// MARK: - Preview

#Preview {
    InsightListView()
        .environmentObject(AgentCoordinator(modelContext: ModelContext(try! ModelContainer(for: AgentInsight.self))))
        .modelContainer(for: [AgentInsight.self])
}
