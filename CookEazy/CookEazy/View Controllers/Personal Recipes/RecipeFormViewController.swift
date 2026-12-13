//
//  RecipeFormViewController.swift
//  CookEazy
//
//  Created by Matteo Piraino on 2026-10-31.
//

import UIKit

class RecipeFormViewController: UIViewController, UITableViewDataSource, UITableViewDelegate {

    @IBOutlet var nameField : UITextField!
    @IBOutlet var tableView : UITableView!
    @IBOutlet var totalLabel : UILabel!

    // The Add Ingredient, Total and Save area, kept above the keyboard.
    @IBOutlet var bottomStack : UIStackView!

    // The red Delete button at the top right, only shown when editing a
    // recipe the user created.
    @IBOutlet var deleteButton : UIBarButtonItem!

    let recipeStore : RecipeStore = RecipeStore.init()

    // These are set by the Recipe Creator page before this page opens.
    //   existingRecipe  The saved recipe being edited, or nil for a new one.
    //   recipeName      The name to show in the name box.
    //   lines           The ingredient rows to show.
    var existingRecipe : RecipeData?
    var recipeName : String = ""
    var lines : [RecipeIngredientData] = []

    // The recipe that was just saved, passed to the Recipe Created page.
    var savedRecipe : RecipeData?

    // Fills in the page and gives a new recipe one empty row to type in.
    override func viewDidLoad() {
        super.viewDidLoad()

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

        let trimmedName : String = recipeName.trimmingCharacters(in: .whitespaces)
        if trimmedName.isEmpty {
            showAlert(title: "Missing Name", message: "Please give your recipe a name.")
            return
        }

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
        tableCell.formPage = self

        return tableCell
    }

    // Deletes an ingredient when its row is swiped left, and updates the total.
    func tableView(_ tableView: UITableView, commit editingStyle: UITableViewCell.EditingStyle, forRowAt indexPath: IndexPath) {
        if editingStyle != .delete {
            return
        }

        lines.remove(at: indexPath.row)
        tableView.deleteRows(at: [indexPath], with: .automatic)
        updateTotal()
    }
}
