//
//  CalorieIngredientCell.swift
//  CookEazy
//
//  Created by Iskander Yelemes on 2026-11-30.
// Author: Iskander Yelemes
//  Description: One row of ingredients table on Calorie Calculator Page that shows the ingredients name and unit and
//  the box where the user can change its quantity

import UIKit

// table row that shows one ingredien and lets the user edit its quantity
class CalorieIngredientCell: UITableViewCell {
    
    // Connects to the label that shows the ingredient's name and unit
    @IBOutlet var lblName : UILabel!

    // Connects to the box where the user types the ingredient's quantity
    @IBOutlet var tfQuantity : UITextField!
    
    
}
