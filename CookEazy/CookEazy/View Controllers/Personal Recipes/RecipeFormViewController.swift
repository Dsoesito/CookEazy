//
//  RecipeFormViewController.swift
//  CookEazy
//
//  Created by Matteo Piraino on 2026-10-31.
//

import UIKit

// Controls the Your Recipe form page, where the user names a recipe,
// adds its ingredients and calories, and saves it to the database.
class RecipeFormViewController: UIViewController, UITableViewDataSource, UITableViewDelegate {

    // Connects to the box the recipe's name is typed into.
    @IBOutlet var nameField : UITextField!

    // Connects to the list of ingredient rows.
    @IBOutlet var tableView : UITableView!

    // Connects to the label that shows the recipe's total calories.
    @IBOutlet var totalLabel : UILabel!

    // The Add Ingredient, Total and Save area, kept above the keyboard.
    @IBOutlet var bottomStack : UIStackView!

    // The red Delete button at the top right, only shown when editing a
    // recipe the user created.
    @IBOutlet var deleteButton : UIBarButtonItem!

    // Saves, updates and deletes the recipe in the database.
    let recipeStore : RecipeStore = RecipeStore.init()

    // Stores the saved recipe being edited, or nil for a new one.
    // Set by the Recipe Creator page before this page opens.
    var existingRecipe : RecipeData?

    // Stores the recipe's name, kept up to date as the user types.
    // Set by the Recipe Creator page before this page opens.
    var recipeName : String = ""

    // Stores the ingredient rows shown in the list.
    // Set by the Recipe Creator page before this page opens.
    var lines : [RecipeIngredientData] = []

    // The recipe that was just saved, passed to the Recipe Created page.
    var savedRecipe : RecipeData?

    // Fills in the page and gives a new recipe one empty row to type in.
    override func viewDidLoad() {
        super.viewDidLoad()

        // Gives a new recipe one empty row so the user has somewhere to start typing.
        if lines.isEmpty {
            lines.append(recipeStore.makeBlankLine())
        }

        nameField.text = recipeName
        updateTotal()
        updateDeleteButton()

        // Keeps Total and Save above the keyboard while typing. Set in code
        // because the storyboard's keyboard guide squashed the table.
        view.keyboardLayoutGuide.topAnchor.constraint(greaterThanOrEqualTo: bottomStack.bottomAnchor, constant: 16).isActive = true
    }

    // Adds up every row's calories and shows the total.
    // Each IngredientCell also calls this when its calories change.
    func updateTotal() {
        var total : Double = 0
        for line in lines {
            total += line.quantity ?? 0
        }

        // Shows a whole number because calories are typed as whole numbers.
        totalLabel.text = "\(Int(total)) cal"
    }

    // Shows the Delete button only when editing a saved recipe the user
    // created. New recipes and starter templates have nothing to delete yet.
    func updateDeleteButton() {
        if existingRecipe != nil && existingRecipe?.source == recipeStore.personalSource {
            navigationItem.rightBarButtonItem = deleteButton
        } else {
            navigationItem.rightBarButtonItem = nil
        }
    }

    // Shows a pop-up message with an Ok button.
    func showAlert(title : String, message : String) {
        let alertController = UIAlertController(title: title, message: message, preferredStyle: .alert)
        let cancelAction = UIAlertAction(title: "Ok", style: .cancel, handler: nil)
        alertController.addAction(cancelAction)
        present(alertController, animated: true)
    }

    // Goes back to the Recipe Creator page without saving.
    @IBAction func backTapped(_ sender: Any) {
        navigationController?.popViewController(animated: true)
    }

    // Asks the user to confirm, then deletes this recipe from the database
    // and goes back to the Recipe Creator list.
    @IBAction func deleteTapped(_ sender: Any) {

        // Checks again here so a template can never be deleted, even if
        // the button were shown by mistake.
        guard let recipe = existingRecipe, recipe.source == recipeStore.personalSource else {
            return
        }

        let alertController = UIAlertController(title: "Delete Recipe?", message: "\"\(recipe.name ?? "")\" will be removed for good.", preferredStyle: .alert)

        let deleteAction = UIAlertAction(title: "Delete", style: .destructive) { action in
            let returnCode : Bool = self.recipeStore.deleteRecipeFromDatabase(recipe: recipe)
            if returnCode == false {
                self.showAlert(title: "Delete Failed", message: "Your recipe could not be deleted. Please try again.")
                return
            }

            // Goes back because this page would otherwise show a recipe that no longer exists.
            self.navigationController?.popViewController(animated: true)
        }

        let cancelAction = UIAlertAction(title: "Cancel", style: .cancel, handler: nil)
        alertController.addAction(deleteAction)
        alertController.addAction(cancelAction)
        present(alertController, animated: true)
    }

    // Stores the recipe name each time a letter is typed.
    @IBAction func nameChanged(_ sender: UITextField) {
        recipeName = sender.text ?? ""
    }

    // Hides the keyboard when Done is pressed on the name box.
    @IBAction func dismissKeyboard(_ sender: Any) {
        view.endEditing(true)
    }

    // Adds an empty ingredient row to the bottom of the list and scrolls to it.
    @IBAction func addIngredientTapped(_ sender: Any) {
        lines.append(recipeStore.makeBlankLine())

        // Inserts and scrolls to only the new row so the rows already typed in
        // keep their place on screen.
        let newRow = IndexPath(row: lines.count - 1, section: 0)
        tableView.insertRows(at: [newRow], with: .automatic)
        tableView.scrollToRow(at: newRow, at: .bottom, animated: true)
    }

    // Checks the form, saves the recipe to the database and opens the Recipe
    // Created page. Shows a message instead if the recipe has no name, has no
    // named ingredients, or could not be saved.
    @IBAction func saveTapped(_ sender: Any) {

        // Closing the keyboard first makes sure the last typed value is kept.
        view.endEditing(true)

        // Trims spaces so a name of only spaces doesn't count as a name.
        let trimmedName : String = recipeName.trimmingCharacters(in: .whitespaces)
        if trimmedName.isEmpty {
            showAlert(title: "Missing Name", message: "Please give your recipe a name.")
            return
        }

        // Counts the named ingredients, because empty rows are skipped when
        // saving and the recipe would have nothing in it.
        var namedIngredients : Int = 0
        for line in lines {
            let name : String = (line.ingredient?.name ?? "").trimmingCharacters(in: .whitespaces)
            if name.isEmpty == false {
                namedIngredients += 1
            }
        }
        if namedIngredients == 0 {
            showAlert(title: "No Ingredients", message: "Please add at least one ingredient.")
            return
        }

        // When editing, the id is kept so the saved recipe is updated instead of copied.
        let recipe : RecipeData = .init()
        recipe.initWithData(
            theId: existingRecipe?.id ?? 0,
            theName: trimmedName,
            theIsTemplate: false,
            theSource: recipeStore.personalSource,
            theCreatedAt: existingRecipe?.createdAt ?? "",
            theIngredients: lines
        )

        // Inserts a new recipe, but updates an edited one so the user doesn't
        // end up with two copies.
        var returnCode : Bool = false
        if existingRecipe == nil {
            returnCode = recipeStore.insertRecipeIntoDatabase(recipe: recipe)
        } else {
            returnCode = recipeStore.updateRecipeInDatabase(recipe: recipe)
        }

        if returnCode == false {
            showAlert(title: "Save Failed", message: "Your recipe could not be saved. Please try again.")
            return
        }

        // Remembering the saved recipe means coming Back and saving again
        // updates it instead of making a second copy.
        existingRecipe = recipe
        updateDeleteButton()

        // Keeps the recipe so prepare(for:sender:) can pass it to the Recipe Created page.
        savedRecipe = recipe
        performSegue(withIdentifier: "showCreated", sender: nil)
    }

    // Passes the saved recipe to the Recipe Created page before it opens.
    override func prepare(for segue: UIStoryboardSegue, sender: Any?) {
        if let createdPage = segue.destination as? RecipeCreatedViewController {
            createdPage.savedRecipe = savedRecipe
        }
    }

    // Returns how many rows the table shows, one per ingredient.
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return lines.count
    }

    // Returns how tall each row is.
    func tableView(_ tableView: UITableView, heightForRowAt indexPath: IndexPath) -> CGFloat {
        return 54
    }

    // Returns the row for one ingredient, filled in and linked to this page
    // so it can update the total.
    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let tableCell = tableView.dequeueReusableCell(withIdentifier: "IngredientCell", for: indexPath) as! IngredientCell

        tableCell.showLine(line: lines[indexPath.row])

        // Links the row to this page so it can update the total when its calories change.
        tableCell.formPage = self

        return tableCell
    }

    // Deletes an ingredient when its row is swiped left, and updates the total.
    func tableView(_ tableView: UITableView, commit editingStyle: UITableViewCell.EditingStyle, forRowAt indexPath: IndexPath) {
        // Ignores any edit other than delete, because only swipe-to-delete is supported.
        if editingStyle != .delete {
            return
        }

        // Removes the line before the row so the table and the list stay
        // the same length, which the table needs to avoid crashing.
        lines.remove(at: indexPath.row)
        tableView.deleteRows(at: [indexPath], with: .automatic)
        updateTotal()
    }
}
