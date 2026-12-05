//
//  AllRecipesViewController.swift
//  CookEazy
//
//  Created by Daniel Soesito on 2026-11-09.
//
//  View controller to handle the All Recipes View, which displays a list of all recipes in the database.
//  This view allows users to browse through available recipes in a table form and select one to view its details.
//

import UIKit

class AllRecipesViewController: UIViewController, UITableViewDataSource, UITableViewDelegate {
    
    let mainDelegate = UIApplication.shared.delegate as! AppDelegate
    
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return mainDelegate.recipes.count
    }
    
    func tableView(_ tableView: UITableView, heightForRowAt indexPath: IndexPath) -> CGFloat {
        return 125
    }
    
    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let recipe = mainDelegate.recipes[indexPath.row]

        let tableCell: RecipeCell = tableView.dequeueReusableCell(withIdentifier: "recipecell") as? RecipeCell ?? RecipeCell(style: .default, reuseIdentifier: "recipecell")

        tableCell.nameLabel.text = recipe.name ?? ""
        tableCell.cookTimeLabel.text = String(recipe.cookTimeMinutes ?? 0) + " min"
        tableCell.servingsLabel.text = String(recipe.servings ?? 0) + " servings"

        return tableCell
    }
    
    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        let recipe = mainDelegate.recipes[indexPath.row]

        // Segue to the Recipe View Controller.
        performSegue(withIdentifier: "recipeSegue", sender: recipe)
    }

    override func viewDidLoad() {
        super.viewDidLoad()

        mainDelegate.readRecipeDataFromDatabase()
    }
    
    // Segue to the Recipe View Controller and send along the entire recipe to display.
    override func prepare(for segue: UIStoryboardSegue, sender: Any?) {
        if segue.identifier == "recipeSegue" {

            let destinationVC = segue.destination as! RecipeViewController

            destinationVC.recipe = sender as? RecipeData
        }
    }
    
    // Allows the user to segue and return to this view controller from the Recipe View Controller.
    @IBAction func unwindToAllRecipesVC(segue: UIStoryboardSegue) {
        // This method is intentionally left empty to serve as an unwind action.
    }

    /*
    // MARK: - Navigation

    // In a storyboard-based application, you will often want to do a little preparation before navigation
    */

}
