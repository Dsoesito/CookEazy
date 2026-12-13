//
//  RecipeCreatedViewController.swift
//  CookEazy
//
//  Created by Matteo Piraino on 2026-10-31.
//

import UIKit

class RecipeCreatedViewController: UIViewController {

    @IBOutlet var checkmarkImageView : UIImageView!
    @IBOutlet var recipeNameLabel : UILabel!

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
        if let recipe = savedRecipe {
            recipeStore.presentExport(recipe: recipe, viewController: self)
        }
    }
}
