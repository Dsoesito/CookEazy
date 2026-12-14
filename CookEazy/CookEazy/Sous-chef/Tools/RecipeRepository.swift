//
//  RecipeRepository.swift
//  CookEazy
//
//  Created by Ash Mohnani on 2026-12-13.
//

import UIKit

protocol RecipeRepository {
    func allRecipes() async -> [RecipeData]
    func recipe(id: Int) async -> RecipeData?
    func ingredientLibrary() async -> [IngredientData]
    func save(_ r: RecipeData) async throws -> Int
    func update(_ r: RecipeData) async throws
}

@MainActor
final class AppDelegateRecipeRepository: RecipeRepository {
    let mainDelegate = UIApplication.shared.delegate as! AppDelegate
    
    func allRecipes() async -> [RecipeData] {
        mainDelegate.readRecipeDataFromDatabase()
        return mainDelegate.recipes
    }
    func recipe(id: Int) async -> RecipeData? {
        await allRecipes().first { $0.id == id }
    }
    func ingredientLibrary() async -> [IngredientData] {
        mainDelegate.readIngredientLibrary()
    }
    func save(_ r: RecipeData) async throws -> Int {
        let id = mainDelegate.insertSousChefRecipe(r)
        if id == 0 { throw SaveError.failed }
        mainDelegate.readRecipeDataFromDatabase()
        return id                                 
    }
    func update(_ r: RecipeData) async throws {
        if !mainDelegate.updateSousChefRecipe(r) { throw SaveError.failed }
        mainDelegate.readRecipeDataFromDatabase()
    }
}

enum SaveError: Error { case failed }

final class InMemoryRecipeRepository: RecipeRepository {
    var recipes: [RecipeData] = []
    var library: [IngredientData] = []
    private var nextId = 100
    
    func allRecipes() async -> [RecipeData] { recipes }
    func recipe(id: Int) async -> RecipeData? { recipes.first { $0.id == id} }
    func ingredientLibrary() async -> [IngredientData] { library }
    func save(_ r: RecipeData) async throws -> Int {
        nextId += 1
        r.id = nextId
        recipes.append(r)
        return nextId
    }
    func update(_ r: RecipeData) async throws {}
}
