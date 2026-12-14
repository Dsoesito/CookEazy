//
//  RecipeStepsCell.swift
//  CookEazy
//
//  Created by Daniel Soesito on 2026-11-26.
//
//  Table view cell for displaying recipe steps in the single Recipe table.
//

import UIKit

class RecipeStepsCell: UITableViewCell {
    
    @IBOutlet weak var stepsLabel: UILabel!

    override func awakeFromNib() {
        super.awakeFromNib()
        // Initialization code
    }

    override func setSelected(_ selected: Bool, animated: Bool) {
        super.setSelected(selected, animated: animated)

        // Configure the view for the selected state
    }
}
