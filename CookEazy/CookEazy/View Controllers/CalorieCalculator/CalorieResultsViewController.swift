//
//  CalorieResultsViewController.swift
//  ProjectDesign
//
//  Created by Iskander Yelemes on 2026-11-30.
//

import UIKit
import SwiftUI

class CalorieResultsViewController: UIViewController, UITableViewDataSource, UITableViewDelegate {
    
        var recipe : RecipeData?


        var quantities : [Double] = []

        @IBOutlet var lblRecipeName : UILabel!

        @IBOutlet var lblTotal : UILabel!

        @IBOutlet var tblBreakdown : UITableView!
        
        @IBOutlet var chartContainer : UIView!
        
    

        override func viewDidLoad() {
            super.viewDidLoad()

                
            tblBreakdown.delegate = self
            tblBreakdown.dataSource = self

            lblRecipeName.text = recipe?.name

            lblTotal.text = String(format: "%.0f kcal", totalCalories())
            
            showChart()
                
        }

   
        func caloriesFor(row : Int) -> Double
        {
            let caloriesPerUnit = recipe!.ingredients![row].ingredient!.caloriesPerUnit!
            return quantities[row] * caloriesPerUnit
        }

       
        func totalCalories() -> Double
        {
            var total : Double = 0
            for row in 0..<quantities.count
            {
                total += caloriesFor(row: row)
            }
            return total
        }
    
        func showChart()
        {
        
            var slices : [CalorieSlice] = []
            for row in 0..<quantities.count
            {
                let calories = caloriesFor(row: row)
                if calories > 0
                {
                    let name = recipe!.ingredients![row].ingredient!.name!
                    slices.append(CalorieSlice(name: name, calories: calories))
                }
            }

   
            let chartController = UIHostingController(rootView: CalorieChartView(slices: slices))
            addChild(chartController)
            chartController.view.backgroundColor = UIColor.clear

            chartController.view.translatesAutoresizingMaskIntoConstraints = false
            chartContainer.addSubview(chartController.view)
            NSLayoutConstraint.activate([
                chartController.view.topAnchor.constraint(equalTo: chartContainer.topAnchor),
                chartController.view.bottomAnchor.constraint(equalTo: chartContainer.bottomAnchor),
                chartController.view.leadingAnchor.constraint(equalTo: chartContainer.leadingAnchor),
                chartController.view.trailingAnchor.constraint(equalTo: chartContainer.trailingAnchor)
            ])

            chartController.didMove(toParent: self)
        }

     
        func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
            return quantities.count
        }


        func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {

            let tableCell = tableView.dequeueReusableCell(withIdentifier: "breakdownCell") as! CalorieBreakdownCell

            let rowNum = indexPath.row
            let ingredient = recipe!.ingredients![rowNum].ingredient!

            tableCell.lblName.text = ingredient.name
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
