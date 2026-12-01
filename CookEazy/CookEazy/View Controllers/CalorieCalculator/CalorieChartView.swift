//
//  CalorieChartView.swift
//  CookEazy
//
//  Created by Iskander Yelemes on 2026-11-30.
//

import SwiftUI
import Charts


struct CalorieSlice: Identifiable {

    let id = UUID()

    let name: String

    let calories: Double
}

struct CalorieChartView: View {

    let slices: [CalorieSlice]

    var body: some View {
        Chart(slices) { slice in
            SectorMark(
                angle: .value("Calories", slice.calories),
                innerRadius: .ratio(0.5),
                angularInset: 1.5
            )
            .foregroundStyle(by: .value("Ingredient", slice.name))
            .cornerRadius(4)
        }
        .chartLegend(position: .trailing, alignment: .center)
        .padding()
        
    }
}
