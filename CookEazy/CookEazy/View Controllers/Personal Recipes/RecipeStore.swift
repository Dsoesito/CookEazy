//
//  RecipeStore.swift
//  CookEazy
//
//  Created by Matteo Piraino on 2026-11-23.
//
import UIKit
import SQLite3

// Tells SQLite to keep its own copy of each piece of text that is bound.
// Without it, Swift could free the text before SQLite has finished with it.
let SQLITE_TRANSIENT = unsafeBitCast(-1, to: sqlite3_destructor_type.self)

class RecipeStore: NSObject {

    // The AppDelegate knows where the database file is and reads every recipe.
    let mainDelegate = UIApplication.shared.delegate as! AppDelegate

    // Every recipe the user makes is saved with this source.
    let personalSource : String = "Personal"

    // Personal ingredients are stored in kcal, so the calories typed are the
    // quantity and calories_per_unit is always 1.
    let personalUnit : String = "kcal"

    // Returns the user's personal recipes, sorted by name.
    // Reads the database again first, so newly saved recipes are included.
    func readPersonalRecipes() -> [RecipeData] {
        mainDelegate.readRecipeDataFromDatabase()

        var personalRecipes : [RecipeData] = []
        for recipe in mainDelegate.recipes {
            if recipe.source == personalSource {
                personalRecipes.append(recipe)
            }
        }

        return personalRecipes
    }

    // Returns the team's starter recipes, which the "Use Our Template"
    // button offers as a starting point.
    func readTemplateRecipes() -> [RecipeData] {
        mainDelegate.readRecipeDataFromDatabase()

        var templateRecipes : [RecipeData] = []
        for recipe in mainDelegate.recipes {
            if recipe.isTemplate == true {
                templateRecipes.append(recipe)
            }
        }

        return templateRecipes
    }

    // Saves a new personal recipe and its ingredients, and gives the recipe
    // the id the database created for it. Returns true if everything saved.
    // The recipe and its ingredients are saved in one transaction, so if any
    // part fails nothing is saved.
    func insertRecipeIntoDatabase(recipe : RecipeData) -> Bool {
        var db : OpaquePointer? = nil
        var returnCode : Bool = true

        if sqlite3_open(mainDelegate.databasePath, &db) == SQLITE_OK {
            sqlite3_exec(db, "PRAGMA foreign_keys = ON;", nil, nil, nil)
            sqlite3_exec(db, "begin transaction;", nil, nil, nil)

            var insertStatement : OpaquePointer? = nil
            let insertStatementString : String = "insert into recipes (name, is_template, source) values (?, 0, ?)"

            if sqlite3_prepare_v2(db, insertStatementString, -1, &insertStatement, nil) == SQLITE_OK {
                sqlite3_bind_text(insertStatement, 1, recipe.name ?? "", -1, SQLITE_TRANSIENT)
                sqlite3_bind_text(insertStatement, 2, personalSource, -1, SQLITE_TRANSIENT)

                if sqlite3_step(insertStatement) == SQLITE_DONE {
                    let rowID = Int(sqlite3_last_insert_rowid(db))
                    recipe.id = rowID
                    print("Successfully inserted recipe \(rowID)")
                } else {
                    print("Could not insert recipe")
                    returnCode = false
                }

                sqlite3_finalize(insertStatement)

            } else {
                print("Recipe insert could not be prepared")
                returnCode = false
            }

            // The ingredient lines need the recipe's new id, so they are saved second.
            if returnCode == true {
                returnCode = insertIngredientLines(db: db, recipeId: recipe.id ?? 0, lines: recipe.ingredients ?? [])
            }

            if returnCode == true {
                sqlite3_exec(db, "commit;", nil, nil, nil)
            } else {
                sqlite3_exec(db, "rollback;", nil, nil, nil)
            }

            sqlite3_close(db)

        } else {
            print("Unable to open database")
            returnCode = false
        }

        return returnCode
    }

    // Saves changes to a personal recipe that is already in the database.
    // The name is updated, and the old ingredient lines are replaced with the
    // new ones. Returns true if everything saved.
    func updateRecipeInDatabase(recipe : RecipeData) -> Bool {
        var db : OpaquePointer? = nil
        var returnCode : Bool = true
        let recipeId : Int = recipe.id ?? 0

        if sqlite3_open(mainDelegate.databasePath, &db) == SQLITE_OK {
            sqlite3_exec(db, "PRAGMA foreign_keys = ON;", nil, nil, nil)
            sqlite3_exec(db, "begin transaction;", nil, nil, nil)

            var updateStatement : OpaquePointer? = nil
            let updateStatementString : String = "update recipes set name = ? where recipe_id = ?"

            if sqlite3_prepare_v2(db, updateStatementString, -1, &updateStatement, nil) == SQLITE_OK {
                sqlite3_bind_text(updateStatement, 1, recipe.name ?? "", -1, SQLITE_TRANSIENT)
                sqlite3_bind_int(updateStatement, 2, Int32(recipeId))

                if sqlite3_step(updateStatement) != SQLITE_DONE {
                    print("Could not update recipe")
                    returnCode = false
                }

                sqlite3_finalize(updateStatement)

            } else {
                print("Recipe update could not be prepared")
                returnCode = false
            }

            if returnCode == true {
                returnCode = runStatement(db: db, statementString: "delete from recipe_ingredients where recipe_id = ?", recipeId: recipeId)
            }

            if returnCode == true {
                returnCode = insertIngredientLines(db: db, recipeId: recipeId, lines: recipe.ingredients ?? [])
            }

            if returnCode == true {
                sqlite3_exec(db, "commit;", nil, nil, nil)
            } else {
                sqlite3_exec(db, "rollback;", nil, nil, nil)
            }

            sqlite3_close(db)

        } else {
            print("Unable to open database")
            returnCode = false
        }

        return returnCode
    }

    // Deletes a personal recipe. Its ingredient lines are deleted with it
    // because recipe_ingredients uses "on delete cascade".
    // Only rows with the source 'Personal' can be deleted, so the team's
    // starter recipes are never removed by mistake.
    func deleteRecipeFromDatabase(recipe : RecipeData) -> Bool {
        var db : OpaquePointer? = nil
        var returnCode : Bool = true

        if sqlite3_open(mainDelegate.databasePath, &db) == SQLITE_OK {
            sqlite3_exec(db, "PRAGMA foreign_keys = ON;", nil, nil, nil)

            returnCode = runStatement(db: db, statementString: "delete from recipes where recipe_id = ? and source = 'Personal'", recipeId: recipe.id ?? 0)

            sqlite3_close(db)

        } else {
            print("Unable to open database")
            returnCode = false
        }

        return returnCode
    }

    // Runs one statement whose only ? is a recipe id, such as a delete,
    // on a database that is already open. Returns true if it worked.
    func runStatement(db : OpaquePointer?, statementString : String, recipeId : Int) -> Bool {
        var statement : OpaquePointer? = nil
        var returnCode : Bool = true

        if sqlite3_prepare_v2(db, statementString, -1, &statement, nil) == SQLITE_OK {
            sqlite3_bind_int(statement, 1, Int32(recipeId))

            if sqlite3_step(statement) != SQLITE_DONE {
                print("Could not run: \(statementString)")
                returnCode = false
            }

            sqlite3_finalize(statement)

        } else {
            print("Statement could not be prepared: \(statementString)")
            returnCode = false
        }

        return returnCode
    }

    // Saves each ingredient line of a recipe, on a database that is already
    // open. Rows with no name are skipped, and positions are counted only for
    // saved rows so they stay in screen order. Returns true if every line saved.
    func insertIngredientLines(db : OpaquePointer?, recipeId : Int, lines : [RecipeIngredientData]) -> Bool {
        var position : Int = 0

        for line in lines {
            let name : String = (line.ingredient?.name ?? "").trimmingCharacters(in: .whitespaces)
            if name.isEmpty {
                continue
            }

            let ingredientId : Int = findOrCreateIngredient(db: db, name: name)
            if ingredientId == 0 {
                return false
            }

            // The same ingredient can only appear once per recipe, so if it is
            // typed twice its calories are added together.
            var insertStatement : OpaquePointer? = nil
            let insertStatementString : String = "insert into recipe_ingredients (recipe_id, ingredient_id, quantity, position) values (?, ?, ?, ?) on conflict(recipe_id, ingredient_id) do update set quantity = quantity + excluded.quantity"

            if sqlite3_prepare_v2(db, insertStatementString, -1, &insertStatement, nil) == SQLITE_OK {
                sqlite3_bind_int(insertStatement, 1, Int32(recipeId))
                sqlite3_bind_int(insertStatement, 2, Int32(ingredientId))
                sqlite3_bind_double(insertStatement, 3, line.quantity ?? 0)
                sqlite3_bind_int(insertStatement, 4, Int32(position))

                let result = sqlite3_step(insertStatement)
                sqlite3_finalize(insertStatement)

                if result != SQLITE_DONE {
                    print("Could not insert ingredient line \(name)")
                    return false
                }

            } else {
                print("Ingredient line insert could not be prepared")
                return false
            }

            position += 1
        }

        return true
    }

    // Returns the ingredient_id of a personal ingredient, adding it to the
    // ingredients table the first time it is used. Returns 0 if it fails.
    func findOrCreateIngredient(db : OpaquePointer?, name : String) -> Int {

        // "insert or ignore" does nothing if this name and unit already exist.
        var insertStatement : OpaquePointer? = nil
        let insertStatementString : String = "insert or ignore into ingredients (name, unit, calories_per_unit) values (?, ?, 1)"

        if sqlite3_prepare_v2(db, insertStatementString, -1, &insertStatement, nil) == SQLITE_OK {
            sqlite3_bind_text(insertStatement, 1, name, -1, SQLITE_TRANSIENT)
            sqlite3_bind_text(insertStatement, 2, personalUnit, -1, SQLITE_TRANSIENT)
            sqlite3_step(insertStatement)
        }
        sqlite3_finalize(insertStatement)

        var ingredientId : Int = 0
        var queryStatement : OpaquePointer? = nil
        let queryStatementString : String = "select ingredient_id from ingredients where name = ? and unit = ?"

        if sqlite3_prepare_v2(db, queryStatementString, -1, &queryStatement, nil) == SQLITE_OK {
            sqlite3_bind_text(queryStatement, 1, name, -1, SQLITE_TRANSIENT)
            sqlite3_bind_text(queryStatement, 2, personalUnit, -1, SQLITE_TRANSIENT)

            if sqlite3_step(queryStatement) == SQLITE_ROW {
                ingredientId = Int(sqlite3_column_int(queryStatement, 0))
            }
        } else {
            print("Ingredient select could not be prepared")
        }
        sqlite3_finalize(queryStatement)

        return ingredientId
    }

    // Returns one empty ingredient row for the form, measured in kcal.
    func makeBlankLine() -> RecipeIngredientData {
        let ingredient : IngredientData = .init()
        ingredient.initWithData(theName: "", theUnit: personalUnit, theCaloriesPerUnit: 1)

        let line : RecipeIngredientData = .init()
        line.initWithData(theIngredient: ingredient, theQuantity: 0, thePosition: 0)
        return line
    }

    // Returns copies of a recipe's ingredients that the form can edit, so the
    // original recipe is never changed. Template ingredients get their amount
    // added to the name, e.g. "Chicken breast (150 g)", and their total
    // calories become the quantity. Always returns at least one row.
    func makeEditableLines(recipe : RecipeData) -> [RecipeIngredientData] {
        var editableLines : [RecipeIngredientData] = []

        for line in recipe.ingredients ?? [] {
            let editableLine : RecipeIngredientData = makeBlankLine()
            let name : String = line.ingredient?.name ?? ""
            let unit : String = line.ingredient?.unit ?? ""

            if unit == personalUnit {
                editableLine.ingredient?.name = name
            } else {
                editableLine.ingredient?.name = "\(name) (\(formatNumber(line.quantity ?? 0)) \(unit))"
            }

            editableLine.quantity = line.calories.rounded()
            editableLine.position = editableLines.count
            editableLines.append(editableLine)
        }

        if editableLines.isEmpty {
            editableLines.append(makeBlankLine())
        }

        return editableLines
    }

    // Returns the total calories of a recipe, rounded to a whole number.
    func totalCalories(recipe : RecipeData) -> Int {
        var total : Double = 0
        for line in recipe.ingredients ?? [] {
            total += line.calories
        }
        return Int(total.rounded())
    }

    // Returns a number as text without ".0" when it is whole, e.g. 150 instead of 150.0.
    func formatNumber(_ number : Double) -> String {
        if number == number.rounded() {
            return String(Int(number))
        }
        return String(number)
    }

    // Writes a recipe to a .txt file and returns where it was saved, or nil
    // if it could not be written. The file lists the recipe's name, its total
    // and each ingredient's calories.
    func exportRecipeToFile(recipe : RecipeData) -> URL? {
        var name : String = recipe.name ?? ""
        if name.isEmpty {
            name = "Untitled Recipe"
        }

        var text : String = name + "\n"
        text += "Total: \(totalCalories(recipe: recipe)) cal\n\n"
        text += "Ingredients\n"

        for line in recipe.ingredients ?? [] {
            let ingredientName : String = line.ingredient?.name ?? ""
            text += "- \(ingredientName): \(Int(line.calories.rounded())) cal\n"
        }

        text += "\nExported from CookEazy\n"

        // File names cannot contain "/" or ":", so they are swapped for "-".
        let fileName : String = name.replacingOccurrences(of: "/", with: "-").replacingOccurrences(of: ":", with: "-")

        // The file only needs to exist until the Files app copies it, so it
        // goes in the app's temporary folder.
        let fileURL : URL = FileManager.default.temporaryDirectory.appendingPathComponent(fileName + ".txt")

        do {
            try text.write(to: fileURL, atomically: true, encoding: .utf8)
            return fileURL
        } catch {
            print("Could not write export file: \(error)")
            return nil
        }
    }

    // Writes a recipe to a file and opens the Files app's Save screen, where
    // the user picks a folder such as On My iPhone or iCloud Drive.
    // Shows an error message if the file could not be written.
    func presentExport(recipe : RecipeData, viewController : UIViewController) {
        guard let fileURL = exportRecipeToFile(recipe: recipe) else {
            let alertController = UIAlertController(title: "Export Failed", message: "Your recipe could not be exported. Please try again.", preferredStyle: .alert)
            let cancelAction = UIAlertAction(title: "Ok", style: .cancel, handler: nil)
            alertController.addAction(cancelAction)
            viewController.present(alertController, animated: true)
            return
        }

        let documentPicker = UIDocumentPickerViewController(forExporting: [fileURL], asCopy: true)
        viewController.present(documentPicker, animated: true)
    }
}
