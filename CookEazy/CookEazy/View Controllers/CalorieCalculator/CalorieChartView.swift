//
//  CalorieChartView.swift
//  CookEazy
//
//  Created by Iskander Yelemes on 2026-11-30.
//  Author: Iskander Yelemes
//  Descriotion: Draws the donut chart on the Calorie Results page using Swift Charts
//  each slice shows how many calores one ingredient adds to the recipe with a colour legend next to the chart

import SwiftUI
import Charts

// One slice of the donut chart: one ingredient and its calories
struct CalorieSlice: Identifiable {

    // A unique id for each slice. The chart needs it to tell slices apart even if two ingredients have the same name
    let id = UUID()

    // The ingredient's name shown in the legend
    let name: String

    // How many calories this ingredient adds. Sets the size of the slice
    let calories: Double
}

// The donut chart view that shows how the recipe's calories are split between its ingredients
struct CalorieChartView: View {

    // The slices to draw, one for each ingredient in the recipe
    let slices: [CalorieSlice]

    // Builds the chart from the slices
    var body: some View {
        Chart(slices) { slice in
            SectorMark(
                angle: .value("Calories", slice.calories),
                
                // Leaves a hole in the middle to make it a donut chart which is easier to read than a full pie
                innerRadius: .ratio(0.5),
                
                // Small gaps between slices so small ingredients are still visible
                angularInset: 1.5
            )
            // Gives each ingredient its own colour and builds the legend automatically
            .foregroundStyle(by: .value("Ingredient", slice.name))
                       
            // Rounded corners to match the rounded style of the rest of the appp
            .cornerRadius(4)
        }
        // Puts the legend next to the chart so the chart can stay large
        .chartLegend(position: .trailing, alignment: .center)
        
        // To keep the chart away from the edges of its container
        .padding()
        
    }
}
