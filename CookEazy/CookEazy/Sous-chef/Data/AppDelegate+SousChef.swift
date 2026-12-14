//
//  AppDelegate+SousChef.swift
//  CookEazy
//
//  Created by Ash Mohnani on 2026-12-13.
//

import SQLite3

extension AppDelegate {
    func readIngredientLibrary() -> [IngredientData] {
        // Reads all ingredients and turns them into IngredientData objects.
        var items: [IngredientData] = []
        var db: OpaquePointer? = nil
        guard sqlite3_open(databasePath, &db) == SQLITE_OK else { return items }
        defer { sqlite3_close(db) }
        var stmt: OpaquePointer? = nil
        let sql =
            "select ingredient_id, name, unit, calories_per_unit from ingredients order by name"
        if sqlite3_prepare_v2(db, sql, -1, &stmt, nil) == SQLITE_OK {
            while sqlite3_step(stmt) == SQLITE_ROW {
                guard let cname = sqlite3_column_text(stmt, 1),
                    let cunit = sqlite3_column_text(stmt, 2)
                else { continue }  // skip a row with a missing name or unit
                let ingredient: IngredientData = .init()
                ingredient.initWithData(
                    theId: Int(sqlite3_column_int(stmt, 0)),
                    theName: String(cString: cname),
                    theUnit: String(cString: cunit),
                    theCaloriesPerUnit: sqlite3_column_double(stmt, 3)
                )
                items.append(ingredient)
            }
        }
        sqlite3_finalize(stmt)
        return items
    }

    func findOrCreateSousChefIngredient(
        // Checks if an ingredient exists, and creates it if it doesn't.
        db: OpaquePointer?,
        name: String,
        unit: String,
        caloriesPerUnit: Double
    ) -> Int {
        var ingredientId: Int = 0

        var queryStatement: OpaquePointer? = nil
        let queryStatementString: String =
            "select ingredient_id from ingredients where lower(name) = lower(?) and unit = ?"

        if sqlite3_prepare_v2(db, queryStatementString, -1, &queryStatement, nil) == SQLITE_OK {
            sqlite3_bind_text(queryStatement, 1, name, -1, SQLITE_TRANSIENT)
            sqlite3_bind_text(queryStatement, 2, unit, -1, SQLITE_TRANSIENT)

            if sqlite3_step(queryStatement) == SQLITE_ROW {
                ingredientId = Int(sqlite3_column_int(queryStatement, 0))
            }
        } else {
            print("Ingredient select could not be prepared")
        }
        sqlite3_finalize(queryStatement)

        if ingredientId != 0 {
            return ingredientId
        }

        var insertStatement: OpaquePointer? = nil
        let insertStatementString: String =
            "insert into ingredients (name, unit, calories_per_unit) values (?, ?, ?)"

        if sqlite3_prepare_v2(db, insertStatementString, -1, &insertStatement, nil) == SQLITE_OK {
            sqlite3_bind_text(insertStatement, 1, name, -1, SQLITE_TRANSIENT)
            sqlite3_bind_text(insertStatement, 2, unit, -1, SQLITE_TRANSIENT)
            sqlite3_bind_double(insertStatement, 3, caloriesPerUnit)

            if sqlite3_step(insertStatement) == SQLITE_DONE {
                ingredientId = Int(sqlite3_last_insert_rowid(db))
            } else {
                print("Could not insert ingredient \(name)")
            }
        } else {
            print("Ingredient insert could not be prepared")
        }
        sqlite3_finalize(insertStatement)

        return ingredientId
    }

    func insertSousChefRecipe(_ recipe: RecipeData) -> Int {
        // Adds a sous-chef created recipe to the database.
        var db: OpaquePointer? = nil
        var recipeId: Int = 0
        var ok: Bool = true

        guard sqlite3_open(databasePath, &db) == SQLITE_OK else {
            print("Unable to open database")
            return 0
        }

        sqlite3_exec(db, "PRAGMA foreign_keys = ON;", nil, nil, nil)
        sqlite3_exec(db, "begin transaction;", nil, nil, nil)

        var insertStatement: OpaquePointer? = nil
        let insertStatementString: String =
            "insert into recipes (name, cook_time_min, servings, steps, is_template, source) values (?, ?, ?, ?, 0, ?)"

        if sqlite3_prepare_v2(db, insertStatementString, -1, &insertStatement, nil) == SQLITE_OK {
            sqlite3_bind_text(insertStatement, 1, recipe.name ?? "", -1, SQLITE_TRANSIENT)
            sqlite3_bind_int(insertStatement, 2, Int32(recipe.cookTimeMinutes ?? 0))
            sqlite3_bind_int(insertStatement, 3, Int32(max(recipe.servings ?? 1, 1)))
            sqlite3_bind_text(insertStatement, 4, recipe.steps ?? "", -1, SQLITE_TRANSIENT)
            sqlite3_bind_text(insertStatement, 5, recipe.source ?? "AI Sous-chef", -1, SQLITE_TRANSIENT)

            if sqlite3_step(insertStatement) == SQLITE_DONE {
                recipeId = Int(sqlite3_last_insert_rowid(db))
            } else {
                print("Could not insert recipe")
                ok = false
            }
        } else {
            print("Recipe insert could not be prepared")
            ok = false
        }
        sqlite3_finalize(insertStatement)

        if ok {
            ok = insertSousChefLines(db: db, recipeId: recipeId, lines: recipe.ingredients ?? [])
        }

        if ok {
            sqlite3_exec(db, "commit;", nil, nil, nil)
        } else {
            sqlite3_exec(db, "rollback;", nil, nil, nil)
            recipeId = 0
        }

        sqlite3_close(db)
        return recipeId
    }

    func insertSousChefLines(db: OpaquePointer?, recipeId: Int, lines: [RecipeIngredientData]) -> Bool {
        // Saves each ingredient into an already open database; used by insert and update recipe.
        let lineStatementString: String =
            "insert into recipe_ingredients (recipe_id, ingredient_id, quantity, position) values (?, ?, ?, ?)"

        for (position, line) in lines.enumerated() {
            let ingredientId = findOrCreateSousChefIngredient(
                db: db,
                name: line.ingredient?.name ?? "",
                unit: line.ingredient?.unit ?? "",
                caloriesPerUnit: line.ingredient?.caloriesPerUnit ?? 0
            )
            if ingredientId == 0 {
                return false
            }

            var lineStatement: OpaquePointer? = nil
            guard sqlite3_prepare_v2(db, lineStatementString, -1, &lineStatement, nil) == SQLITE_OK else {
                print("Ingredient line insert could not be prepared")
                sqlite3_finalize(lineStatement)
                return false
            }
            sqlite3_bind_int(lineStatement, 1, Int32(recipeId))
            sqlite3_bind_int(lineStatement, 2, Int32(ingredientId))
            sqlite3_bind_double(lineStatement, 3, line.quantity ?? 0)
            sqlite3_bind_int(lineStatement, 4, Int32(position))

            let result = sqlite3_step(lineStatement)
            sqlite3_finalize(lineStatement)

            if result != SQLITE_DONE {
                print("Could not insert ingredient line \(line.ingredient?.name ?? "")")
                return false
            }
        }

        return true
    }

    func updateSousChefRecipe(_ recipe: RecipeData) -> Bool {
        // Updates an existing recipe in the database.
        var db: OpaquePointer? = nil
        var ok: Bool = true
        let recipeId: Int = recipe.id ?? 0

        guard sqlite3_open(databasePath, &db) == SQLITE_OK else {
            print("Unable to open database")
            return false
        }

        sqlite3_exec(db, "PRAGMA foreign_keys = ON;", nil, nil, nil)
        sqlite3_exec(db, "begin transaction;", nil, nil, nil)

        var updateStatement: OpaquePointer? = nil
        let updateStatementString: String =
            "update recipes set name = ?, cook_time_min = ?, servings = ?, steps = ? where recipe_id = ? and source = 'AI Sous-chef'"

        if sqlite3_prepare_v2(db, updateStatementString, -1, &updateStatement, nil) == SQLITE_OK {
            sqlite3_bind_text(updateStatement, 1, recipe.name ?? "", -1, SQLITE_TRANSIENT)
            sqlite3_bind_int(updateStatement, 2, Int32(recipe.cookTimeMinutes ?? 0))
            sqlite3_bind_int(updateStatement, 3, Int32(max(recipe.servings ?? 1, 1)))
            sqlite3_bind_text(updateStatement, 4, recipe.steps ?? "", -1, SQLITE_TRANSIENT)
            sqlite3_bind_int(updateStatement, 5, Int32(recipeId))

            if sqlite3_step(updateStatement) != SQLITE_DONE || sqlite3_changes(db) != 1 {
                print("Could not update recipe \(recipeId)")
                ok = false
            }
        } else {
            print("Recipe update could not be prepared")
            ok = false
        }
        sqlite3_finalize(updateStatement)

        if ok {
            var deleteStatement: OpaquePointer? = nil
            if sqlite3_prepare_v2(db, "delete from recipe_ingredients where recipe_id = ?", -1, &deleteStatement, nil) == SQLITE_OK {
                sqlite3_bind_int(deleteStatement, 1, Int32(recipeId))
                if sqlite3_step(deleteStatement) != SQLITE_DONE {
                    print("Could not delete old ingredient lines")
                    ok = false
                }
            } else {
                print("Ingredient line delete could not be prepared")
                ok = false
            }
            sqlite3_finalize(deleteStatement)
        }

        if ok {
            ok = insertSousChefLines(db: db, recipeId: recipeId, lines: recipe.ingredients ?? [])
        }

        if ok {
            sqlite3_exec(db, "commit;", nil, nil, nil)
        } else {
            sqlite3_exec(db, "rollback;", nil, nil, nil)
        }

        sqlite3_close(db)
        return ok
    }
}
