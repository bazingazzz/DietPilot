//
//  WeightRecord.swift
//  DietPilot
//
//  Created by bruce on 2/20/26.
//

import Foundation
import SwiftData

@Model
final class WeightRecord {
    var weightKg: Double = 0.0
    var bodyFatPercentage: Double? = nil
    var date: Date = Date()
    var note: String = ""

    init() {}
}
