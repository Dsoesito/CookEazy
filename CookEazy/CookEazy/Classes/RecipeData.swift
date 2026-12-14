//
//  RecipeData.swift
//  CookEazy
//
//  Author: Daniel Soesito
//  Created on 2026-11-16.
//
//  Model for one recipe. Holds data only.
//

import UIKit

class RecipeData : NSObject {

    var id: Int?
    var name: String?
    var cookTimeMinutes: Int? // in minutes
    var servings: Int?
    var steps: String?
    var isTemplate: Bool? // users can use templates for their modiofied recipes
    var source: String?
    var createdAt: String?
    var ingredients: [RecipeIngredientData]?

    func initWithData(
        theId: Int = 0,
        theName: String = "",
        theCookTimeMinutes: Int = 0,
        theServings: Int = 0,
        theSteps: String = "",
        theIsTemplate: Bool = false,
        theSource: String = "",
        theCreatedAt: String = "",
        theIngredients: [RecipeIngredientData] = []
    ) {
        self.id = theId
        self.name = theName
        self.cookTimeMinutes = theCookTimeMinutes
        self.servings = theServings
        self.steps = theSteps
        self.isTemplate = theIsTemplate
        self.source = theSource
        self.createdAt = theCreatedAt
        self.ingredients = theIngredients
    }
}
