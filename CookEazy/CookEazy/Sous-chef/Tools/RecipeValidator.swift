//
//  RecipeValidator.swift
//  CookEazy
//
//  Created by Ash Mohnani on 2026-12-13.
//


import Foundation
enum RecipeValidator {
    static func problems(name: String, ingredients: [DraftIngredient], steps: [String],
                         cookTime: Int?, servings: Int?, library: [IngredientData]) -> [String] {
        // Returns a list of issues for the AI to validate in case its tool use output generates any issues. The AI fixes these before sending a response to the chat.
        var p: [String] = []
        
        if name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty { p.append("Recipe name cannot be empty") }
        if ingredients.isEmpty { p.append("Recipe must have at least one ingredient") }
        if steps.isEmpty { p.append("Recipe must have at least one step") }
        
        var seen: Set<String> = []
        for d in ingredients {
            if d.quantity <= 0 { p.append("\(d.name): quantity must be more than 0") }
            
            let key = d.name.lowercased() + "|" + d.unit
            if seen.contains(key) { p.append("\(d.name) (\(d.unit)) is listed twice; combine the quantities") }
            seen.insert(key)
            
            let inLibrary = library.contains { $0.name?.lowercased() == d.name.lowercased() && $0.unit == d.unit }
            if !inLibrary && d.caloriesPerUnit == nil {
                p.append("\(d.name) (\(d.unit)) isn't in list_ingredients, so it needs calories_per_unit")
            }
        }
        
        return p
    }
}
