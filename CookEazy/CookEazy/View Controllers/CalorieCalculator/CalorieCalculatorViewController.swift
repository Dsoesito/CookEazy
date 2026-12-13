//
//  CalorieCalculatorViewController.swift
//  ProjectDesign
//
//  Created by Iskander Yelemes on 2026-11-30.
//

import UIKit

class CalorieCalculatorViewController: UIViewController, UIPickerViewDelegate, UIPickerViewDataSource, UITableViewDataSource, UITableViewDelegate {

    let mainDelegate = UIApplication.shared.delegate as! AppDelegate

    @IBOutlet var pkRecipes : UIPickerView!
    @IBOutlet var lblRecipeName : UILabel!
    @IBOutlet var lblCookTime : UILabel!
    @IBOutlet var tblIngredients : UITableView!

    var selectedRecipe : RecipeData?
    
    var quantities : [Double] = []

    override func viewDidLoad() {
        super.viewDidLoad()

        pkRecipes.delegate = self
        pkRecipes.dataSource = self
        tblIngredients.delegate = self
        tblIngredients.dataSource = self

        if mainDelegate.recipes.count > 0
        {
            showRecipe(row: 0)
        }
    }

    func showRecipe(row : Int)
    {
        selectedRecipe = mainDelegate.recipes[row]

        lblRecipeName.text = selectedRecipe!.name
        lblCookTime.text = "Cook Time: " + String(selectedRecipe!.cookTimeMinutes!) + " mins"


        quantities.removeAll()
        for line in selectedRecipe!.ingredients!
        {
            quantities.append(line.quantity!)
        }

        tblIngredients.reloadData()
    }



    func numberOfComponents(in pickerView: UIPickerView) -> Int {
        return 1
    }

    func pickerView(_ pickerView: UIPickerView, numberOfRowsInComponent component: Int) -> Int {
        return mainDelegate.recipes.count
    }

    func pickerView(_ pickerView: UIPickerView, titleForRow row: Int, forComponent component: Int) -> String? {
        return mainDelegate.recipes[row].name
    }


    func pickerView(_ pickerView: UIPickerView, didSelectRow row: Int, inComponent component: Int) {
        showRecipe(row: row)
    }

    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return quantities.count
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {

        let tableCell = tableView.dequeueReusableCell(withIdentifier: "ingredientCell") as! CalorieIngredientCell

        let rowNum = indexPath.row
        let line = selectedRecipe!.ingredients![rowNum]

        tableCell.lblName.text = line.ingredient!.name! + " (" + line.ingredient!.unit! + ")"

  
        tableCell.tfQuantity.text = String(format: "%g", quantities[rowNum])


        tableCell.tfQuantity.tag = rowNum
        tableCell.tfQuantity.addTarget(self, action: #selector(quantityChanged(sender:)), for: .editingChanged)

        return tableCell
    }

    @objc func quantityChanged(sender : UITextField)
    {
        quantities[sender.tag] = Double(sender.text!) ?? 0
    }


    override func prepare(for segue: UIStoryboardSegue, sender: Any?) {

        view.endEditing(true)

        if let resultsPage = segue.destination as? CalorieResultsViewController
        {
            resultsPage.recipe = selectedRecipe
            resultsPage.quantities = quantities
        }
    }


    @IBAction func unwindToCalculator(segue : UIStoryboardSegue)
    {
        
    }
}
