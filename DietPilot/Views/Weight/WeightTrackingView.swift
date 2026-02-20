//
//  WeightTrackingView.swift
//  DietPilot
//
//  Created by bruce on 2/20/26.
//

import SwiftUI
import SwiftData
import Charts

struct WeightTrackingView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \WeightRecord.date) private var records: [WeightRecord]
    @Query private var profiles: [UserProfile]

    @State private var showingAddWeight = false

    private var latestWeight: WeightRecord? { records.last }
    private var heightCm: Double { profiles.first?.heightCm ?? 170 }

    private var bmiValue: Double? {
        guard let w = latestWeight?.weightKg else { return nil }
        return CalorieCalculator.bmi(weightKg: w, heightCm: heightCm)
    }

    private var weightChange: Double? {
        guard records.count >= 2 else { return nil }
        return records.last!.weightKg - records[records.count - 2].weightKg
    }

    var body: some View {
        NavigationStack {
            List {
                // 最新数据摘要
                Section {
                    HStack(spacing: 20) {
                        if let latest = latestWeight {
                            statCell(
                                title: "当前体重",
                                value: String(format: "%.1f", latest.weightKg),
                                unit: "kg",
                                color: .accentColor
                            )

                            if let change = weightChange {
                                statCell(
                                    title: "较上次",
                                    value: String(format: "%+.1f", change),
                                    unit: "kg",
                                    color: change < 0 ? .green : .red
                                )
                            }

                            if let bmi = bmiValue {
                                statCell(
                                    title: "BMI",
                                    value: String(format: "%.1f", bmi),
                                    unit: CalorieCalculator.bmiCategory(bmi: bmi),
                                    color: .secondary
                                )
                            }

                            if let fat = latest.bodyFatPercentage {
                                statCell(
                                    title: "体脂率",
                                    value: String(format: "%.1f", fat),
                                    unit: "%",
                                    color: .orange
                                )
                            }
                        } else {
                            Text("暂无记录，点击 + 添加体重")
                                .foregroundStyle(.secondary)
                                .font(.subheadline)
                        }
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 8)
                }

                // 体重趋势图
                if records.count >= 2 {
                    Section("趋势图") {
                        WeightChartView(records: records)
                            .frame(height: 200)
                            .listRowInsets(EdgeInsets(top: 8, leading: 8, bottom: 8, trailing: 8))
                    }
                }

                // 历史记录列表
                if !records.isEmpty {
                    Section("记录历史") {
                        ForEach(records.reversed()) { record in
                            WeightRecordRow(record: record)
                        }
                        .onDelete { indexSet in
                            let reversed = records.reversed()
                            let array = Array(reversed)
                            for index in indexSet {
                                modelContext.delete(array[index])
                            }
                        }
                    }
                }
            }
            .navigationTitle("体重追踪")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button {
                        showingAddWeight = true
                    } label: {
                        Image(systemName: "plus")
                    }
                }
            }
            .sheet(isPresented: $showingAddWeight) {
                AddWeightView()
            }
        }
    }

    private func statCell(title: String, value: String, unit: String, color: Color) -> some View {
        VStack(spacing: 4) {
            Text(title)
                .font(.caption2)
                .foregroundStyle(.secondary)
            Text(value)
                .font(.title3)
                .fontWeight(.semibold)
                .foregroundStyle(color)
            Text(unit)
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
    }
}

// MARK: - 体重折线图
struct WeightChartView: View {
    let records: [WeightRecord]

    private var minY: Double { (records.map(\.weightKg).min() ?? 60) - 0.5 }
    private var maxY: Double { (records.map(\.weightKg).max() ?? 70) + 0.5 }

    var body: some View {
        Chart(records) { record in
            LineMark(
                x: .value("日期", record.date, unit: .day),
                y: .value("体重", record.weightKg)
            )
            .interpolationMethod(.catmullRom)
            .foregroundStyle(Color.accentColor)

            AreaMark(
                x: .value("日期", record.date, unit: .day),
                yStart: .value("底部", minY),
                yEnd: .value("体重", record.weightKg)
            )
            .interpolationMethod(.catmullRom)
            .foregroundStyle(
                LinearGradient(
                    colors: [Color.accentColor.opacity(0.25), .clear],
                    startPoint: .top,
                    endPoint: .bottom
                )
            )

            PointMark(
                x: .value("日期", record.date, unit: .day),
                y: .value("体重", record.weightKg)
            )
            .foregroundStyle(Color.accentColor)
            .symbolSize(40)
            .annotation(position: .top) {
                Text(String(format: "%.1f", record.weightKg))
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
        }
        .chartYScale(domain: minY...maxY)
        .chartXAxis {
            AxisMarks(values: .stride(by: .day)) { _ in
                AxisValueLabel(format: .dateTime.month(.abbreviated).day())
                    .font(.caption2)
            }
        }
    }
}

// MARK: - 体重记录行
struct WeightRecordRow: View {
    let record: WeightRecord

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(record.date, format: .dateTime.year().month().day())
                    .font(.subheadline)
                if let fat = record.bodyFatPercentage {
                    Text(String(format: "体脂率 %.1f%%", fat))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            Spacer()
            Text(String(format: "%.1f kg", record.weightKg))
                .font(.subheadline)
                .fontWeight(.medium)
        }
    }
}

#Preview {
    WeightTrackingView()
        .modelContainer(for: [WeightRecord.self, UserProfile.self], inMemory: true)
}
