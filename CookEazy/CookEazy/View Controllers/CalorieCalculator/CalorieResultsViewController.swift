//
//  CalorieResultsViewController.swift
//  CookEazy
//
//  Created by Iskander Yelemes on 2026-11-30.
//  Author: Iskander Yelemes
//  Desciption: This is Calorie Results page. It uses the recipe and quantities sent from the Calorie Calculator page to show the total calories
//  Also a donut chart of calories per ingredients and a breakdown table

import UIKit
import SwiftUI

// Controls the Calorie Results page. The recipe name, total calories, the donut chart and the calorie breakdwn table
class CalorieResultsViewController: UIViewController, UITableViewDataSource, UITableViewDelegate {

        // The recipe chosen on the Calorie Calculator page 
        var recipe : RecipeData?

        // The quantities the user entered on the Calorie Calculator page in the same order as the recipes ingredients
        var quantities : [Double] = []

        // Connects to the label that shows the recipe's name
        @IBOutlet var lblRecipeName : UILabel!

        // Connects to the label that shows the recipe's total calories
        @IBOutlet var lblTotal : UILabel!

        // Connects to the table that shows the calories of each ingredient
        @IBOutlet var tblBreakdown : UITableView!
    
        // Connects to the empty view in the storyboard that holds the donut chart
        @IBOutlet var chartContainer : UIView!
        
    
        // Runs when the page loads. Shows the recipe name, total calories and chart
        override func viewDidLoad() {
            super.viewDidLoad()

            // The table asks this page for its rows    
            tblBreakdown.delegate = self
            tblBreakdown.dataSource = self

            lblRecipeName.text = recipe?.name

            // "%.0f" shows a whole number because "769 kcal looks better than "769.3 kcal"
            lblTotal.text = String(format: "%.0f kcal", totalCalories())
            
            showChart()
                
        }

        // Works out the calories ofthe ingredient at the given row   
        func caloriesFor(row : Int) -> Double
        {
            // Calories are stored per unit, so multiplying by the quantity works for both kinds of ingredients
            let caloriesPerUnit = recipe!.ingredients![row].ingredient!.caloriesPerUnit!
            return quantities[row] * caloriesPerUnit
        }

        // Adds up the calories of all ingredients in the recipe
        func totalCalories() -> Double
        {
            // Uses the user's edited quantities not the recipe's saved ones so the total matches what the user typed
            var total : Double = 0
            for row in 0..<quantities.count
            {
                total += caloriesFor(row: row)
            }
            return total
        }

        // Builds the donut chart and places it inside the chart container
        func showChart()
        {
        
            var slices : [CalorieSlice] = []
            for row in 0..<quantities.count
            {
                let calories = caloriesFor(row: row)

                // Skips ingredients with 0 calories because an empty slice cannot seen and would only clutter the legend
                if calories > 0
                {
                    let name = recipe!.ingredients![row].ingredient!.name!
                    slices.append(CalorieSlice(name: name, calories: calories))
                }
            }

            // The chart is made in SwiftUI but this page is UIKit so a hosting controller is needed to show the SwiftUI chart on this page    
            let chartController = UIHostingController(rootView: CalorieChartView(slices: slices))
            addChild(chartController)
            
             // Clear background so the page's colour shows behind the chart
            chartController.view.backgroundColor = UIColor.clear

            // Pins the chart to all four edges of the container so it resizes with the container on evey device
            chartController.view.translatesAutoresizingMaskIntoConstraints = false
            chartContainer.addSubview(chartController.view)
            NSLayoutConstraint.activate([
                chartController.view.topAnchor.constraint(equalTo: chartContainer.topAnchor),
                chartController.view.bottomAnchor.constraint(equalTo: chartContainer.bottomAnchor),
                chartController.view.leadingAnchor.constraint(equalTo: chartContainer.leadingAnchor),
                chartController.view.trailingAnchor.constraint(equalTo: chartContainer.trailingAnchor)
            ])

            // Tells the chart it is now part of this page so it updates correctly
            chartController.didMove(toParent: self)
        }

        //Tells the table how many ingredient rows to show
        func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
            return quantities.count
        }

        // Builds one breakdown row: the ingredient's name, quantity and calories
        func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {

            // Reuses rows that scrolled off screen instead of making new ones
            let tableCell = tableView.dequeueReusableCell(withIdentifier: "breakdownCell") as! CalorieBreakdownCell

            let rowNum = indexPath.row
            let ingredient = recipe!.ingredients![rowNum].ingredient!

            tableCell.lblName.text = ingredient.name

            // Shows the unit after the quantity so the user knows if it's grams or pieces
            tableCell.lblQuantity.text = String(format: "%g", quantities[rowNum]) + " " + ingredient.unit!
            tableCell.lblCalories.text = String(format: "%.0f kcal", caloriesFor(row: rowNum))

            return tableCell
        }
    
    
    
    

    /*
    // MARK: - Navigation

    // In a storyboard-based application, you will often want to do a little preparation before navigation
    override func prepare(for segue: UIStoryboardSegue, sender: Any?) {
        // Get the new view controller using segue.destination.
        // Pass the selected object to the new view controller.
    }
    */

}
