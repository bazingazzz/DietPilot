//
//  WeightTrendView.swift
//  DietPilot
//
//  Created by bruce on 2/20/26.
//

import SwiftUI
import Charts

struct WeightTrendView: View {
    let records: [WeightRecord]

    private var minWeight: Double {
        (records.map(\.weightKg).min() ?? 60) - 1
    }

    private var maxWeight: Double {
        (records.map(\.weightKg).max() ?? 70) + 1
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("体重趋势")
                    .font(.headline)
                Spacer()
                if let latest = records.last {
                    Text(String(format: "%.1f kg", latest.weightKg))
                        .font(.subheadline)
                        .foregroundStyle(Color.accentColor)
                        .fontWeight(.semibold)
                }
            }

            Chart(records) { record in
                LineMark(
                    x: .value("日期", record.date, unit: .day),
                    y: .value("体重", record.weightKg)
                )
                .interpolationMethod(.catmullRom)
                .foregroundStyle(Color.accentColor)

                AreaMark(
                    x: .value("日期", record.date, unit: .day),
                    yStart: .value("底部", minWeight),
                    yEnd: .value("体重", record.weightKg)
                )
                .interpolationMethod(.catmullRom)
                .foregroundStyle(
                    LinearGradient(
                        colors: [Color.accentColor.opacity(0.3), Color.accentColor.opacity(0.05)],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )

                PointMark(
                    x: .value("日期", record.date, unit: .day),
                    y: .value("体重", record.weightKg)
                )
                .foregroundStyle(Color.accentColor)
                .symbolSize(30)
            }
            .chartYScale(domain: minWeight...maxWeight)
            .chartXAxis {
                AxisMarks(values: .stride(by: .day)) { _ in
                    AxisValueLabel(format: .dateTime.day())
                        .font(.caption2)
                }
            }
            .chartYAxis {
                AxisMarks { value in
                    AxisValueLabel {
                        if let v = value.as(Double.self) {
                            Text(String(format: "%.0f", v))
                                .font(.caption2)
                        }
                    }
                }
            }
            .frame(height: 130)
        }
        .padding()
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 16))
    }
}
