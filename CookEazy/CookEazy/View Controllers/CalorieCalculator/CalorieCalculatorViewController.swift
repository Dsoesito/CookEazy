//
//  CalorieCalculatorViewController.swift
//  CookEazy
//
//  Created by Iskander Yelemes on 2026-11-30.
//  Author: Iskander Yelemes
//  Description: This code is for Calorie Calculator Page. The picker helps to pick a recipe from database
//  it is showing its ingredietns and user can also change the quanitity of each ingredient. Then it sends
//  the recipe and quanities to the Calorie Results page

import UIKit

// Controls the Calorie Calculator Page. The recipe picker, the recipe's name and cook time,
// and the table of ingredients and quantities.
class CalorieCalculatorViewController: UIViewController, UIPickerViewDelegate, UIPickerViewDataSource, UITableViewDataSource, UITableViewDelegate {

    // Shared AppDelegate is to get the list of recipes loaded from the database
    let mainDelegate = UIApplication.shared.delegate as! AppDelegate

    // Connects to the picker the user scrolls to choose a recipe
    @IBOutlet var pkRecipes : UIPickerView!

    // Connects to the label that shows the chosen recipe's name
    @IBOutlet var lblRecipeName : UILabel!

    // Connects to the label that shows the chosen recipe's cook time
    @IBOutlet var lblCookTime : UILabel!

    // Connects to the table that lists the chosen recipe's ingredients
    @IBOutlet var tblIngredients : UITableView!

    // The recipe currently chosen in the picker
    var selectedRecipe : RecipeData?

    // The quantity of each ingredient, in the same order as the recipe's ingredients.
    // Holds the user's  edited valus for the calculation
    var quantities : [Double] = []

    // Runs when the page loads. Connects the picker and table to this page and shows the first recipe
    override func viewDidLoad() {
        super.viewDidLoad()

        // The picker and table ask this page for their rows and report the
        // user's choices back to it
        pkRecipes.delegate = self
        pkRecipes.dataSource = self
        tblIngredients.delegate = self
        tblIngredients.dataSource = self

        // Shows the first recipe right away so the page isn't empty but only if the database has recipes
        // to avoid a crash on an empty list
        if mainDelegate.recipes.count > 0
        {
            showRecipe(row: 0)
        }
    }

    // Shows the recipe at the given picker row: its name cook time and
    // ingredients and resets the quantities to that recipe's own values
    func showRecipe(row : Int)
    {
        selectedRecipe = mainDelegate.recipes[row]

        lblRecipeName.text = selectedRecipe!.name
        lblCookTime.text = "Cook Time: " + String(selectedRecipe!.cookTimeMinutes!) + " mins"

        // Clearing the old recipe's quantities so they don't mix with the new one
        quantities.removeAll()

        // Copies the quantities into a separate list, so the user's edits don't change the saved recipe itself
        for line in selectedRecipe!.ingredients!
        {
            quantities.append(line.quantity!)
        }

        // Redraws the table so it shows the new recipe's ingredients
        tblIngredients.reloadData()
    }


    // Tells the picker it has one column (the recipe names)
    func numberOfComponents(in pickerView: UIPickerView) -> Int {
        return 1
    }

    // Tells the picker how many recipes there are to choose from
    func pickerView(_ pickerView: UIPickerView, numberOfRowsInComponent component: Int) -> Int {
        return mainDelegate.recipes.count
    }

    // Gives the picker the recipe name to show on each row
    func pickerView(_ pickerView: UIPickerView, titleForRow row: Int, forComponent component: Int) -> String? {
        return mainDelegate.recipes[row].name
    }

    // Runs when the user stops on a recipe in the picker and shows that recipe
    func pickerView(_ pickerView: UIPickerView, didSelectRow row: Int, inComponent component: Int) {
        showRecipe(row: row)
    }

    // Tells the table how many ingredient rows to show
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return quantities.count
    }
    
    // Builds one ingredient row. Its name with unit and a box with its quantity
    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {

        // Reuses rows that scrolled off screen instead of making new ones
        let tableCell = tableView.dequeueReusableCell(withIdentifier: "ingredientCell") as! CalorieIngredientCell

        let rowNum = indexPath.row
        let line = selectedRecipe!.ingredients![rowNum]

        // Show the unit next to the name so he user knows whether to type grams or pieces
        tableCell.lblName.text = line.ingredient!.name! + " (" + line.ingredient!.unit! + ")"

        // "%g" shows "150" instead of "150.0" which reads better
        tableCell.tfQuantity.text = String(format: "%g", quantities[rowNum])

        // Stores the row number in the box so we know which ingredient changed when the user types in it
        tableCell.tfQuantity.tag = rowNum

        // Save the quantity  on every key press so the value isnt lost when the row is scrolled off screen and reused
        tableCell.tfQuantity.addTarget(self, action: #selector(quantityChanged(sender:)), for: .editingChanged)

        return tableCell
    }

    // Runs each time the user types in a quantity box and saves the new value for that ingredient
    @objc func quantityChanged(sender : UITextField)
    {
        // An empty or invalid box counts as 0 so the app doesn;t crash
        quantities[sender.tag] = Double(sender.text!) ?? 0
    }

    // Runs just before going to the Calorie  Results page and passes it the chosen recipe and the user's quantities
    override func prepare(for segue: UIStoryboardSegue, sender: Any?) {
        
        // Hides the keyboard so it doesn't stay open over the next page
        view.endEditing(true)

        // Only passes data when the next page is the Calorie Results page
        if let resultsPage = segue.destination as? CalorieResultsViewController
        {
            resultsPage.recipe = selectedRecipe
            resultsPage.quantities = quantities
        }
    }

    // Go the back and Edit Quantities buttons on the Calorie Results page come back here. Empty because nothing needs to happen on return
    @IBAction func unwindToCalculator(segue : UIStoryboardSegue)
    {
        
    }
}
