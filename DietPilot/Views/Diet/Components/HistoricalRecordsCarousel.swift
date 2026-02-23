//
//  HistoricalRecordsCarousel.swift
//  DietPilot
//
//  Created by bruce on 2/20/26.
//

import SwiftUI
import SwiftData

struct DaySummary: Identifiable {
    let date: Date
    let totalCalories: Double
    let calorieTarget: Double
    let entryCount: Int
    let isToday: Bool
    var progress: Double { min(totalCalories / max(calorieTarget, 1), 1.0) }
    var id: Date { date }
}

struct HistoricalRecordsCarousel: View {
    let allEntries: [FoodEntry]
    let allDailyGoals: [DailyGoal]
    @Binding var selectedDate: Date

    private var daySummaries: [DaySummary] {
        let calendar = Calendar.current
        // 14 days, from oldest (left) to newest (right)
        return (0..<14).reversed().map { daysAgo in
            let date = calendar.date(byAdding: .day, value: -daysAgo, to: Date())!
            let dayEntries = allEntries.filter { calendar.isDate($0.date, inSameDayAs: date) }
            let goal = allDailyGoals.first { calendar.isDate($0.date, inSameDayAs: date) }
            let target = goal?.calorieTarget ?? 2000
            return DaySummary(
                date: date,
                totalCalories: dayEntries.reduce(0) { $0 + $1.calories },
                calorieTarget: target,
                entryCount: dayEntries.count,
                isToday: calendar.isDateInToday(date)
            )
        }
    }

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(daySummaries) { summary in
                        let isSelected = Calendar.current.isDate(summary.date, inSameDayAs: selectedDate)
                        DayCard(summary: summary, isSelected: isSelected)
                            .id(summary.date)
                            .onTapGesture {
                                withAnimation(.spring(duration: 0.35)) {
                                    selectedDate = summary.date
                                }
                            }
                    }
                }
                .padding(.horizontal, 20)
            }
            .onAppear {
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
                    withAnimation(.spring(duration: 0.4)) {
                        proxy.scrollTo(selectedDate, anchor: .center)
                    }
                }
            }
            .onChange(of: selectedDate) { _, newDate in
                withAnimation(.spring(duration: 0.4)) {
                    proxy.scrollTo(newDate, anchor: .center)
                }
            }
        }
    }

    private func dayOfWeekShort(_ date: Date) -> String {
        if Calendar.current.isDateInToday(date) { return "今天" }
        if Calendar.current.isDateInYesterday(date) { return "昨天" }
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "zh_CN")
        formatter.dateFormat = "EEE"
        let s = formatter.string(from: date)
        return "周" + String(s.suffix(1))
    }
}

// MARK: - Day Card

private struct DayCard: View {
    let summary: DaySummary
    let isSelected: Bool

    private var progressColor: Color {
        switch summary.progress {
        case ..<0.5:  return .green
        case ..<0.85: return .blue
        case ..<1.0:  return .orange
        default:      return .red
        }
    }

    var body: some View {
        VStack(spacing: 4) {
            // Day of week
            Text(dayOfWeekShort(summary.date))
                .font(.system(size: 10, weight: .medium, design: .rounded))
                .foregroundStyle(isSelected ? .white.opacity(0.8) : .secondary)

            // Day number
            Text("\(Calendar.current.component(.day, from: summary.date))")
                .font(.system(size: 18, weight: .bold, design: .rounded))
                .foregroundStyle(isSelected ? .white : .primary)

            // Mini calorie ring
            ZStack {
                Circle()
                    .stroke(isSelected ? Color.white.opacity(0.3) : Color(.systemFill), lineWidth: 2.5)
                Circle()
                    .trim(from: 0, to: summary.progress)
                    .stroke(
                        isSelected ? Color.white : progressColor,
                        style: StrokeStyle(lineWidth: 2.5, lineCap: .round)
                    )
                    .rotationEffect(.degrees(-90))
            }
            .frame(width: 24, height: 24)

            // Calorie count
            if summary.entryCount > 0 {
                Text("\(Int(summary.totalCalories))")
                    .font(.system(size: 9, weight: .medium, design: .rounded))
                    .foregroundStyle(isSelected ? Color.white.opacity(0.7) : Color.secondary.opacity(0.6))
            } else {
                Text("--")
                    .font(.system(size: 9, weight: .medium, design: .rounded))
                    .foregroundStyle(isSelected ? Color.white.opacity(0.7) : Color.secondary.opacity(0.6))
            }
        }
        .frame(width: 72, height: 88)
        .background(
            isSelected
                ? AnyShapeStyle(
                    LinearGradient(
                        colors: [.blue, .cyan],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                : AnyShapeStyle(Color(.secondarySystemGroupedBackground)),
            in: RoundedRectangle(cornerRadius: 14)
        )
        .shadow(color: isSelected ? .blue.opacity(0.2) : .clear, radius: 8, y: 2)
    }

    private func dayOfWeekShort(_ date: Date) -> String {
        if Calendar.current.isDateInToday(date) { return "今天" }
        if Calendar.current.isDateInYesterday(date) { return "昨天" }
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "zh_CN")
        formatter.dateFormat = "EEE"
        let s = formatter.string(from: date)
        return "周" + String(s.suffix(1))
    }
}
