//
//  ToolRegistry.swift
//  CookEazy
//
//  Created by Ash Mohnani on 2026-12-13.
//

import Foundation

class ToolRegistry {
    let repo: RecipeRepository
    init(repo: RecipeRepository) { self.repo = repo }

    var confirm: ((String, String) async -> Bool)?

    func run(name: String, input: JSONValue) async -> (String, Bool) {
        // Runs the tool registry with its various tools.
        switch name {
        case "list_recipes":
            let list = await repo.allRecipes().map {
                ["id": $0.id ?? 0, "name": $0.name ?? ""]
            }
            return (jsonText(list), false)

        case "get_recipe":
            // Asks the AI to fetch a recipe from the database.
            guard case .object(let args) = input,
                  case .number(let n)? = args["recipe_id"] else {
                return ("get_recipe needs an integer recipe_id", true)
            }
            guard let r = await repo.recipe(id: Int(n)) else {
                return ("No recipe with id \(Int(n))", true)
            }
            return (jsonText(toolJSON(r)), false)

        case "list_ingredients":
            // Asks the AI to list the ingredients from an existing recipe.
            let library = await repo.ingredientLibrary().map {
                ["name": $0.name ?? "", "unit": $0.unit ?? "",
                 "calories_per_unit": $0.caloriesPerUnit ?? 0]
            }
            return (jsonText(library), false)

        case "create_recipe":
            // Asks the AI to create a new recipe.
            guard case .object(let args) = input else {
                return ("create_recipe needs name, ingredients and steps", true)
            }
            let (parsed, readError) = readRecipeInput(args)
            guard let proposed = parsed else {
                return ("create_recipe " + readError, true)
            }

            let library = await repo.ingredientLibrary()
            let issues = RecipeValidator.problems(name: proposed.name, ingredients: proposed.drafts,
                                                  steps: proposed.steps, cookTime: proposed.cookTime,
                                                  servings: proposed.servings, library: library)
            if !issues.isEmpty {
                return ("Fix these and call create_recipe again: " + issues.joined(separator: "; "), true)
            }

            let summary = proposed.drafts.map { d in
                let isNew = !library.contains { $0.name?.lowercased() == d.name.lowercased() && $0.unit == d.unit }
                return "• \(d.quantity) \(d.unit) \(d.name)" + (isNew ? " (new, calories estimated)" : "")
            }.joined(separator: "\n")

            guard await confirm?("Save “\(proposed.name)”?", summary) ?? false else {
                return ("User declined to save.", false)     // not an error
            }

            let recipe = makeRecipe(proposed, library: library, source: "AI Sous-chef")
            do {
                let id = try await repo.save(recipe)
                return ("Saved as recipe id \(id).", false)
            } catch {
                return ("Saving failed, so nothing was saved.", true)
            }

        case "update_recipe":
            // Asks the AI to update an existing recipe.
            guard case .object(let args) = input,
                  case .number(let n)? = args["recipe_id"] else {
                return ("update_recipe needs an integer recipe_id", true)
            }
            guard let existing = await repo.recipe(id: Int(n)) else {
                return ("No recipe with id \(Int(n))", true)
            }

            let (parsed, readError) = readRecipeInput(args)
            guard let proposed = parsed else {
                return ("update_recipe " + readError, true)
            }

            let library = await repo.ingredientLibrary()
            let issues = RecipeValidator.problems(name: proposed.name, ingredients: proposed.drafts,
                                                  steps: proposed.steps, cookTime: proposed.cookTime,
                                                  servings: proposed.servings, library: library)
            if !issues.isEmpty {
                return ("Fix these and call update_recipe again: " + issues.joined(separator: "; "), true)
            }

            let inPlace = existing.source == "AI Sous-chef"

            let before = (existing.ingredients ?? []).map {
                "• \($0.quantity ?? 0) \($0.ingredient?.unit ?? "") \($0.ingredient?.name ?? "")"
            }.joined(separator: "\n")
            let after = proposed.drafts.map { "• \($0.quantity) \($0.unit) \($0.name)" }.joined(separator: "\n")
            let title = inPlace ? "Update “\(existing.name ?? "")”?"
                                : "Save a changed copy of “\(existing.name ?? "")”?"

            guard await confirm?(title, "Before:\n\(before)\n\nAfter:\n\(after)") ?? false else {
                return ("User declined the change.", false)    // not an error
            }

            let updated = makeRecipe(proposed, library: library, source: "AI Sous-chef")
            do {
                if inPlace {
                    updated.id = existing.id
                    try await repo.update(updated)
                    return ("Updated recipe id \(existing.id ?? 0).", false)
                } else {
                    if updated.name == existing.name {
                        updated.name = (updated.name ?? "") + " (modified)"
                    }
                    let newId = try await repo.save(updated)
                    return ("The original is kept as-is, so I saved a copy as recipe id \(newId), “\(updated.name ?? "")”.", false)
                }
            } catch {
                return ("Saving failed, so nothing was changed.", true)
            }

        default:
            // For if it calls an unknown tool.
            return ("Unknown tool \(name)", true)
        }
    }

    func toolJSON(_ r: RecipeData) -> [String: Any] {
        // Turns a RecipeData object into a dictionary for it to print into text.
        let lines = (r.ingredients ?? []).map { line -> [String: Any] in
            ["name": line.ingredient?.name ?? "",
             "quantity": line.quantity ?? 0,
             "unit": line.ingredient?.unit ?? "",
             "calories": line.calories]
        }
        return ["id": r.id ?? 0, "name": r.name ?? "",
                "cook_time_minutes": r.cookTimeMinutes ?? 0,
                "servings": r.servings ?? 0,
                "source": r.source ?? "",
                "steps": r.steps ?? "",
                "ingredients": lines,
                "total_calories": (r.ingredients ?? []).reduce(0) { $0 + $1.calories }]
    }

    func jsonText(_ value: Any) -> String {
        // Opposite of toolJSON; goes from dictionary to a JSONified string for a tool result.
        guard let data = try? JSONSerialization.data(withJSONObject: value),
              let text = String(data: data, encoding: .utf8) else {
            return "{}"
        }
        return text
    }

    func readRecipeInput(_ args: [String: JSONValue]) -> (RecipeInput?, String) {
        // Reads a JSONified recipe input.
        guard case .string(let name)? = args["name"],
              case .array(let rawIngredients)? = args["ingredients"],
              case .array(let rawSteps)? = args["steps"] else {
            return (nil, "needs name, ingredients and steps")
        }
        var cookTime: Int? = nil
        if case .number(let n)? = args["cook_time_minutes"] { cookTime = Int(n) }
        var servings: Int? = nil
        if case .number(let n)? = args["servings"] { servings = Int(n) }

        var drafts: [DraftIngredient] = []
        for raw in rawIngredients {
            guard case .object(let item) = raw,
                  case .string(let ingredientName)? = item["name"],
                  case .number(let quantity)? = item["quantity"],
                  case .string(let unit)? = item["unit"] else {
                return (nil, "each ingredient needs name, quantity and unit")
            }
            var calories: Double? = nil
            if case .number(let c)? = item["calories_per_unit"] { calories = c }
            drafts.append(DraftIngredient(name: ingredientName, quantity: quantity,
                                          unit: unit, caloriesPerUnit: calories))
        }

        var steps: [String] = []
        for raw in rawSteps {
            guard case .string(let step) = raw else { return (nil, "each step must be text") }
            steps.append(step)
        }

        return (RecipeInput(name: name, cookTime: cookTime, servings: servings,
                            drafts: drafts, steps: steps), "")
    }

    func makeRecipe(_ proposed: RecipeInput, library: [IngredientData], source: String) -> RecipeData {
        // Creates a RecipeData object. Uses existing ingredients from the database.
        let stepsText = proposed.steps
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .map { $0.hasSuffix(".") ? $0 : $0 + "." }
            .joined(separator: " ")

        var lines: [RecipeIngredientData] = []
        for (i, d) in proposed.drafts.enumerated() {
            let known = library.first { $0.name?.lowercased() == d.name.lowercased() && $0.unit == d.unit }
            let ingredient = IngredientData()
            ingredient.initWithData(theId: known?.id ?? 0,
                                    theName: known?.name ?? d.name,
                                    theUnit: d.unit,
                                    theCaloriesPerUnit: known?.caloriesPerUnit ?? d.caloriesPerUnit ?? 0)
            let line = RecipeIngredientData()
            line.initWithData(theIngredient: ingredient, theQuantity: d.quantity, thePosition: i)
            lines.append(line)
        }

        let recipe = RecipeData()
        recipe.initWithData(theName: proposed.name,
                            theCookTimeMinutes: proposed.cookTime ?? 0,
                            theServings: proposed.servings ?? 0,
                            theSteps: stepsText,
                            theSource: source,
                            theIngredients: lines)
        return recipe
    }
}
