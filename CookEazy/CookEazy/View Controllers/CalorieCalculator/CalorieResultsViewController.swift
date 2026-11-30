//
//  CalorieResultsViewController.swift
//  ProjectDesign
//
//  Created by Default User on 11/10/26.
//

import UIKit

class CalorieResultsViewController: UIViewController, UITableViewDataSource, UITableViewDelegate {
    
    
    
    var recipe : RecipeData?


    var quantities : [Double] = []

    @IBOutlet var lblRecipeName : UILabel!

    
    @IBOutlet var lblTotal : UILabel!

    
    @IBOutlet var tblBreakdown : UITableView!

    override func viewDidLoad() {
        super.viewDidLoad()

            
            tblBreakdown.delegate = self
            tblBreakdown.dataSource = self

            lblRecipeName.text = recipe?.name

            // %.0f rounds to a whole number - nobody needs 359.67 kcal
            lblTotal.text = String(format: "%.0f kcal", totalCalories())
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
