//
//  RecipeCreatedViewController.swift
//  CookEazy
//
//  Created by Matteo Piraino on 2026-10-31.
//

import UIKit

// Controls the Recipe Created page, shown after a recipe is saved.
// Confirms the save and lets the user export the recipe as a text file.
class RecipeCreatedViewController: UIViewController {

    // Connects to the large tick shown in the middle of the page.
    @IBOutlet var checkmarkImageView : UIImageView!

    // Connects to the label that shows the name of the recipe that was just saved.
    @IBOutlet var recipeNameLabel : UILabel!

    // Writes the recipe to a text file when Export to Files is tapped.
    let recipeStore : RecipeStore = RecipeStore.init()

    // The recipe that was just saved, set by the form page before this page opens.
    var savedRecipe : RecipeData?

    // Shows the recipe's name and draws a black tick on a Light Caramel circle.
    // Two-colour symbols can't be set in the storyboard, so the tick is coloured here.
    override func viewDidLoad() {
        super.viewDidLoad()

        recipeNameLabel.text = savedRecipe?.name

        let sizeConfiguration = UIImage.SymbolConfiguration(pointSize: 96)
        let colourConfiguration = UIImage.SymbolConfiguration(paletteColors: [.black, UIColor(named: "LightCaramel") ?? .black])
        checkmarkImageView.preferredSymbolConfiguration = sizeConfiguration.applying(colourConfiguration)
    }

    // Goes back to the Your Recipe page.
    @IBAction func backTapped(_ sender: Any) {
        navigationController?.popViewController(animated: true)
    }

    // Saves the recipe as a text file in the Files app.
    @IBAction func exportTapped(_ sender: Any) {

        // Checks there is a recipe first so the app never exports an empty file.
        if let recipe = savedRecipe {
            recipeStore.presentExport(recipe: recipe, viewController: self)
        }
    }
}
