//
//  IngredientCell.swift
//  CookEazy
//
//  Created by Matteo Piraino on 2026-10-31.
//





import UIKit

// Shows one ingredient row on the recipe form, with a box for the
// ingredient's name and a box for its calories.
class IngredientCell: UITableViewCell {

    // Connects to the box the ingredient's name is typed into.
    @IBOutlet var nameField : UITextField!

    // Connects to the box the ingredient's calories are typed into.
    @IBOutlet var caloriesField : UITextField!

    // The ingredient line this row shows. Typing changes this line directly,
    // so the form page always has the latest values.
    var ingredientLine : RecipeIngredientData?

    // The form page that owns this row, told to update its total when the
    // calories change. Weak so the row and the page don't keep each other alive.
    weak var formPage : RecipeFormViewController?

    // Shows an ingredient line's name and calories in the two boxes.
    // The calories box is left empty when there are none, so the "0" hint shows.
    func showLine(line : RecipeIngredientData) {
        ingredientLine = line

        nameField.text = line.ingredient?.name

        // Shows a whole number because "120" reads better than "120.0".
        let calories : Int = Int(line.quantity ?? 0)
        if calories == 0 {
            caloriesField.text = ""
        } else {
            caloriesField.text = String(calories)
        }
    }

    // Runs each time a letter or number is typed in either box.
    // Keeps only digits in the calories box, saves both values into the
    // ingredient line, and updates the form's total. An empty box counts as 0.
    @IBAction func fieldChanged(_ sender: UITextField) {

        // Removes anything that isn't a digit, because pasted text can still
        // contain letters even with the number pad.
        caloriesField.text = caloriesField.text?.filter { $0.isNumber }

        // Saves on every key press so nothing is lost if the row scrolls off
        // screen and is reused for another ingredient.
        ingredientLine?.ingredient?.name = nameField.text ?? ""
        ingredientLine?.quantity = Double(caloriesField.text ?? "") ?? 0

        // Updates the total while typing so the user sees it change right away.
        formPage?.updateTotal()
    }

    // Hides the keyboard when Done is pressed on the ingredient name.
    @IBAction func returnTapped(_ sender: UITextField) {
        sender.resignFirstResponder()
    }
}
