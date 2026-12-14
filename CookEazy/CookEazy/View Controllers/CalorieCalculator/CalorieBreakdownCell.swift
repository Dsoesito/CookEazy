//
//  CalorieBreakdownCell.swift
//  CookEazy
//
//  Created by Iskander Yelemes on 2026-11-30.
// Author : Iskander Yelemes
// Description: This code shows one row of a Calorie Breakdown table for the Calorie Results page. 
// The purpose is to show each ingreadient's name, quantity and calories
//

import UIKit
// A table row to showing the calories of the ingredient added to the recipe
class CalorieBreakdownCell: UITableViewCell {

    // Conntects to the label and shows ingredients name
    @IBOutlet var lblName : UILabel!

    // Connects to the label and shows ingredients quantity
    @IBOutlet var lblQuantity : UILabel!
    
    // Connects to the label and shows ingredients calorie
    @IBOutlet var lblCalories : UILabel!
    
    
}
