//
//  RecipeCreatorViewController.swift
//  CookEazy
//
//  Created by Matteo Piraino on 2026-10-31.
//

import UIKit

class RecipeCreatorViewController: UIViewController, UITableViewDataSource, UITableViewDelegate {

    @IBOutlet var tableView : UITableView!

    // The "No Recipes Created" message.
    @IBOutlet var emptyStateView : UIView!

    let recipeStore : RecipeStore = RecipeStore.init()

    // The user's recipes, read from the database each time this page appears.
    var personalRecipes : [RecipeData] = []

    // What the form page should show next. Set just before opening the form,
    // then copied across in prepare(for:sender:).
    var nextRecipeName : String = ""
    var nextLines : [RecipeIngredientData] = []
    var nextExistingRecipe : RecipeData?

    // Keeps these pages in light mode so the black text and warm colours
    // always match the design.
    override func viewDidLoad() {
        super.viewDidLoad()

        navigationController?.overrideUserInterfaceStyle = .light
    }

    // Refreshes the list every time this page appears, including when coming
    // back from the form, so newly saved recipes show up.
    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)

        refreshRecipes()
    }

    // Reads the personal recipes again and redraws the list.
    // Shows the empty message instead of the list when there are no recipes.
    func refreshRecipes() {
        personalRecipes = recipeStore.readPersonalRecipes()
        tableView.reloadData()

        emptyStateView.isHidden = personalRecipes.isEmpty == false
        tableView.isHidden = personalRecipes.isEmpty
    }

    // Shows a pop-up message with an Ok button.
    func showAlert(title : String, message : String) {
        let alertController = UIAlertController(title: title, message: message, preferredStyle: .alert)
        let cancelAction = UIAlertAction(title: "Ok", style: .cancel, handler: nil)
        alertController.addAction(cancelAction)
        present(alertController, animated: true)
    }

    // Closes Personal Recipes and goes back to the home screen.
    @IBAction func backTapped(_ sender: Any) {
        dismiss(animated: true)
    }

    // Opens the form with a brand new, empty recipe.
    @IBAction func addRecipeTapped(_ sender: Any) {
        nextRecipeName = ""
        nextLines = []
        nextExistingRecipe = nil
        performSegue(withIdentifier: "showForm", sender: self)
    }

    // Shows a menu of the team's starter recipes with their calories. Picking
    // one opens the form filled in with a copy of it, which is saved as a new
    // personal recipe, so the starter recipe itself is never changed.
    @IBAction func useTemplateTapped(_ sender: Any) {
        let templates : [RecipeData] = recipeStore.readTemplateRecipes()

        if templates.isEmpty {
            showAlert(title: "No Templates", message: "There are no starter recipes to use yet.")
            return
        }

        let menu = UIAlertController(title: "Use Our Template", message: "Pick a recipe to start from", preferredStyle: .actionSheet)

        for template in templates {
            let title : String = "\(template.name ?? "") (\(recipeStore.totalCalories(recipe: template)) cal)"

            let pickAction = UIAlertAction(title: title, style: .default) { action in
                self.nextRecipeName = template.name ?? ""
                self.nextLines = self.recipeStore.makeEditableLines(recipe: template)
                self.nextExistingRecipe = nil
                self.performSegue(withIdentifier: "showForm", sender: self)
            }
            menu.addAction(pickAction)
        }

        let cancelAction = UIAlertAction(title: "Cancel", style: .cancel, handler: nil)
        menu.addAction(cancelAction)
        present(menu, animated: true)
    }

    // Lets "Back to Recipe Creator" on page 3 jump straight back here.
    // The storyboard finds this by its name, so do not rename it.
    @IBAction func unwindToRecipeCreator(_ segue: UIStoryboardSegue) {
    }

    // Tells the form which recipe to show before it opens.
    override func prepare(for segue: UIStoryboardSegue, sender: Any?) {
        if let formPage = segue.destination as? RecipeFormViewController {
            formPage.recipeName = nextRecipeName
            formPage.lines = nextLines
            formPage.existingRecipe = nextExistingRecipe
        }
    }

    // Returns how many rows the table shows, one per saved recipe.
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return personalRecipes.count
    }

    // Returns how tall each row is.
    func tableView(_ tableView: UITableView, heightForRowAt indexPath: IndexPath) -> CGFloat {
        return 54
    }

    // Returns the row for one recipe, with its name on the left and its total
    // calories on the right, both in black to match the design.
    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let tableCell = tableView.dequeueReusableCell(withIdentifier: "RecipeCell", for: indexPath)
        let recipe : RecipeData = personalRecipes[indexPath.row]

        var content = UIListContentConfiguration.valueCell()
        content.text = recipe.name
        content.secondaryText = "\(recipeStore.totalCalories(recipe: recipe)) cal"
        content.textProperties.color = .black
        content.secondaryTextProperties.color = .black

        tableCell.contentConfiguration = content
        return tableCell
    }

    // Opens the form to edit a recipe when its row is tapped.
    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)

        let recipe : RecipeData = personalRecipes[indexPath.row]
        nextRecipeName = recipe.name ?? ""
        nextLines = recipeStore.makeEditableLines(recipe: recipe)
        nextExistingRecipe = recipe
        performSegue(withIdentifier: "showForm", sender: self)
    }

    // Returns the Delete and Export buttons shown when a recipe row is swiped left.
    func tableView(_ tableView: UITableView, trailingSwipeActionsConfigurationForRowAt indexPath: IndexPath) -> UISwipeActionsConfiguration? {
        let recipe : RecipeData = personalRecipes[indexPath.row]

        let deleteAction = UIContextualAction(style: .destructive, title: "Delete") { action, view, completion in
            self.confirmDelete(recipe: recipe)
            completion(true)
        }

        let exportAction = UIContextualAction(style: .normal, title: "Export") { action, view, completion in
            self.recipeStore.presentExport(recipe: recipe, viewController: self)
            completion(true)
        }
        exportAction.backgroundColor = UIColor(named: "DustyTaupe")

        return UISwipeActionsConfiguration(actions: [deleteAction, exportAction])
    }

    // Asks the user to confirm, then deletes a recipe from the database and
    // refreshes the list. Shows a message if the delete fails.
    func confirmDelete(recipe : RecipeData) {
        let alertController = UIAlertController(title: "Delete Recipe?", message: "\"\(recipe.name ?? "")\" will be removed for good.", preferredStyle: .alert)

        let deleteAction = UIAlertAction(title: "Delete", style: .destructive) { action in
            let returnCode : Bool = self.recipeStore.deleteRecipeFromDatabase(recipe: recipe)
            if returnCode == false {
                self.showAlert(title: "Delete Failed", message: "Your recipe could not be deleted. Please try again.")
            }
            self.refreshRecipes()
        }

        let cancelAction = UIAlertAction(title: "Cancel", style: .cancel, handler: nil)
        alertController.addAction(deleteAction)
        alertController.addAction(cancelAction)
        present(alertController, animated: true)
    }
}
