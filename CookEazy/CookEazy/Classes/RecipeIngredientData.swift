//
//  RecipeIngredientData.swift
//  CookEazy
//
//  Author: Daniel Soesito
//  Created on 2026-11-18.
//
//  Model for one ingredient line inside a recipe: an ingredient plus how much of it.
//

import UIKit

class RecipeIngredientData : NSObject {

    var ingredient: IngredientData?
    var quantity: Double?
    var position: Int?

    // Method to get calories
    var calories: Double {
        return (quantity ?? 0) * (ingredient?.caloriesPerUnit ?? 0)
    }

    func initWithData(
        theIngredient: IngredientData? = nil,
        theQuantity: Double = 0.0,
        thePosition: Int = 0
    ) {
        self.ingredient = theIngredient
        self.quantity = theQuantity
        self.position = thePosition
    }
}
