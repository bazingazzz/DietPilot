//
//  EditFoodEntryView.swift
//  DietPilot
//
//  Created by bruce on 2/20/26.
//

import SwiftUI
import SwiftData

struct EditFoodEntryView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    @Bindable var entry: FoodEntry

    @State private var foodName: String = ""
    @State private var calories: String = ""
    @State private var protein: String = ""
    @State private var fat: String = ""
    @State private var carbohydrate: String = ""
    @State private var weight: String = ""
    @State private var selectedMealType: MealType = .breakfast

    private var canSave: Bool {
        !foodName.trimmingCharacters(in: .whitespaces).isEmpty
    }

    var body: some View {
        NavigationStack {
            ZStack {
                Color(.systemGroupedBackground).ignoresSafeArea()
                ScrollView {
                    VStack(spacing: 20) {
                        // 食物图片预览（如有）
                        if let imageData = entry.imageData,
                           let uiImage = UIImage(data: imageData) {
                            Image(uiImage: uiImage)
                                .resizable()
                                .scaledToFill()
                                .frame(width: 120, height: 120)
                                .clipShape(RoundedRectangle(cornerRadius: 16))
                                .shadow(color: .black.opacity(0.08), radius: 8, y: 2)
                                .frame(maxWidth: .infinity)
                        }

                        // 食物名称 + 重量
                        HStack(spacing: 12) {
                            VStack(alignment: .leading, spacing: 6) {
                                Text("食物名称")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                    .textCase(.uppercase)
                                    .tracking(0.5)
                                TextField("食物名称", text: $foodName)
                                    .font(.system(.body, design: .rounded))
                                    .padding(14)
                                    .background(Color(.secondarySystemGroupedBackground),
                                                in: RoundedRectangle(cornerRadius: 12))
                            }

                            VStack(alignment: .leading, spacing: 6) {
                                Text("重量")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                    .textCase(.uppercase)
                                    .tracking(0.5)
                                HStack(spacing: 4) {
                                    TextField("100", text: $weight)
                                        .font(.system(.body, design: .rounded, weight: .medium))
                                        .keyboardType(.numberPad)
                                        .multilineTextAlignment(.trailing)
                                    Text("g")
                                        .font(.system(.caption, design: .rounded))
                                        .foregroundStyle(.secondary)
                                }
                                .padding(14)
                                .background(Color(.secondarySystemGroupedBackground),
                                            in: RoundedRectangle(cornerRadius: 12))
                            }
                            .frame(width: 100)
                        }

                        // 营养成分
                        VStack(alignment: .leading, spacing: 8) {
                            Text("营养成分")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                                .textCase(.uppercase)
                                .tracking(0.5)

                            VStack(spacing: 2) {
                                nutrientRow(label: "热量", unit: "kcal", color: .orange, value: $calories)
                                Divider().padding(.leading, 16)
                                nutrientRow(label: "蛋白质", unit: "g", color: .blue, value: $protein)
                                Divider().padding(.leading, 16)
                                nutrientRow(label: "脂肪", unit: "g", color: .orange, value: $fat)
                                Divider().padding(.leading, 16)
                                nutrientRow(label: "碳水", unit: "g", color: .green, value: $carbohydrate)
                            }
                            .background(Color(.secondarySystemGroupedBackground),
                                        in: RoundedRectangle(cornerRadius: 12))
                        }

                        // 餐次选择
                        VStack(alignment: .leading, spacing: 8) {
                            Text("餐次")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                                .textCase(.uppercase)
                                .tracking(0.5)

                            HStack(spacing: 8) {
                                ForEach(MealType.allCases, id: \.self) { type in
                                    Button {
                                        selectedMealType = type
                                    } label: {
                                        VStack(spacing: 4) {
                                            Image(systemName: type.systemImageName)
                                                .font(.system(size: 16))
                                            Text(type.displayName)
                                                .font(.caption2)
                                        }
                                        .frame(maxWidth: .infinity)
                                        .padding(.vertical, 10)
                                        .foregroundStyle(selectedMealType == type ? .white : .primary)
                                        .background(
                                            selectedMealType == type
                                                ? AnyShapeStyle(
                                                    LinearGradient(
                                                        colors: [.blue, .cyan],
                                                        startPoint: .leading,
                                                        endPoint: .trailing
                                                    )
                                                )
                                                : AnyShapeStyle(Color(.secondarySystemGroupedBackground)),
                                            in: RoundedRectangle(cornerRadius: 12)
                                        )
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                        }

                        // 保存按钮
                        Button {
                            saveChanges()
                        } label: {
                            Text("保存修改")
                                .font(.system(.body, design: .rounded, weight: .bold))
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 16)
                                .foregroundStyle(.white)
                                .background(
                                    LinearGradient(
                                        colors: [.blue, .cyan],
                                        startPoint: .leading,
                                        endPoint: .trailing
                                    ),
                                    in: RoundedRectangle(cornerRadius: 16)
                                )
                        }
                        .disabled(!canSave)
                        .buttonStyle(.plain)

                        // 删除按钮
                        Button(role: .destructive) {
                            modelContext.delete(entry)
                            dismiss()
                        } label: {
                            Text("删除此记录")
                                .font(.system(.subheadline, design: .rounded))
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 14)
                                .foregroundStyle(.red)
                                .background(Color(.secondarySystemGroupedBackground),
                                            in: RoundedRectangle(cornerRadius: 16))
                        }
                        .buttonStyle(.plain)

                        Spacer(minLength: 20)
                    }
                    .padding()
                }
            }
            .navigationTitle("编辑食物")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { dismiss() }
                        .foregroundStyle(.secondary)
                }
            }
            .onAppear {
                foodName = entry.foodName
                calories = String(format: "%.0f", entry.calories)
                protein = String(format: "%.1f", entry.protein)
                fat = String(format: "%.1f", entry.fat)
                carbohydrate = String(format: "%.1f", entry.carbohydrate)
                weight = String(format: "%.0f", entry.servingWeight)
                selectedMealType = entry.mealTypeEnum
            }
        }
    }

    private func nutrientRow(label: String, unit: String, color: Color, value: Binding<String>) -> some View {
        HStack {
            HStack(spacing: 4) {
                Circle()
                    .fill(color.opacity(0.6))
                    .frame(width: 6, height: 6)
                Text(label)
                    .font(.system(.subheadline, design: .rounded))
            }
            Spacer()
            TextField("0", text: value)
                .font(.system(.body, design: .rounded, weight: .medium))
                .keyboardType(.decimalPad)
                .multilineTextAlignment(.trailing)
                .frame(width: 80)
            Text(unit)
                .font(.caption)
                .foregroundStyle(.secondary)
                .frame(width: 32, alignment: .leading)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
    }

    private func saveChanges() {
        entry.foodName = foodName.trimmingCharacters(in: .whitespaces)
        entry.calories = Double(calories) ?? entry.calories
        entry.protein = Double(protein) ?? entry.protein
        entry.fat = Double(fat) ?? entry.fat
        entry.carbohydrate = Double(carbohydrate) ?? entry.carbohydrate
        entry.servingWeight = Double(weight) ?? entry.servingWeight
        entry.mealType = selectedMealType.rawValue
        dismiss()
    }
}
