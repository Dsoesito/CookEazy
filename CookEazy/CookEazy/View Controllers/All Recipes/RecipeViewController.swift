//
//  RecipeViewController.swift
//  CookEazy
//
//  Created by Daniel Soesito on 2026-11-26.
//
//  View controller to handle the Recipe View, which displays the details of a single recipe.
//  This view allows users to view the recipe in detail and read the recipe aloud using text-to-speech functionality.
//

import UIKit
import AVFoundation

class RecipeViewController: UIViewController, UITableViewDataSource, UITableViewDelegate, AVSpeechSynthesizerDelegate {

    let mainDelegate = UIApplication.shared.delegate as! AppDelegate

    // Incoming Recipe from the All Recipes View Controller.
    var recipe: RecipeData?

    // Text-to-speech synthesizer for the read aloud button.
    let synthesizer = AVSpeechSynthesizer()
    var lastUtterance: AVSpeechUtterance?
    
    @IBOutlet weak var readAloudButton: UIButton!
    @IBOutlet weak var tableView: UITableView!

    func numberOfSections(in tableView: UITableView) -> Int {
        return 3
    }

    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        // Determine the number of rows in each section.
        switch section {
        case 0:
            return 1
        case 1:
            return recipe?.ingredients?.count ?? 0 // Ingredients section will have a row for each ingredient, while the other sections will have a single row.
        case 2:
            return 1
        default:
            return 0
        }
    }
    
    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        // Determine the cell for each section and row based on the recipe data.
        switch indexPath.section {
        // First Section - Recipe Information
        case 0:
            let cell = tableView.dequeueReusableCell(withIdentifier: "recipeInfoCell", for: indexPath) as! RecipeInfoCell

            cell.nameLabel.text = recipe?.name ?? ""
            cell.cookTimeLabel.text = "\(recipe?.cookTimeMinutes ?? 0) min"
            cell.servingsLabel.text = "\(recipe?.servings ?? 0) servings"

            cell.templateLabel.text = recipe?.isTemplate == true ? "Yes" : "No"
            cell.createdAtLabel.text = formatDate(dateString: recipe?.createdAt ?? "")

            return cell
        // Second Section - Ingredients
        case 1:
            let cell = tableView.dequeueReusableCell(withIdentifier: "recipeIngredientCell", for: indexPath) as! RecipeIngredientCell

            let ingredientLine = recipe?.ingredients?[indexPath.row]

            cell.ingredientNameLabel.text = ingredientLine?.ingredient?.name ?? ""

            cell.quantityLabel.text = String(format: "%g", ingredientLine?.quantity ?? 0)

            cell.unitLabel.text = ingredientLine?.ingredient?.unit ?? ""

            return cell
        // Third Section - Instructions (Steps)
        case 2:
            let cell = tableView.dequeueReusableCell(withIdentifier: "recipeStepsCell", for: indexPath) as! RecipeStepsCell

            // new line for each step
            cell.stepsLabel.text = (recipe?.steps ?? "").replacingOccurrences(of: ". ", with: ".\n")
            
            // hide the separator for this cell (grey line)
            cell.separatorInset = UIEdgeInsets(top: 0, left: tableView.bounds.width, bottom: 0, right: 0)

            return cell
        default:
            return UITableViewCell()
        }
    }

    func tableView(_ tableView: UITableView, titleForHeaderInSection section: Int) -> String? {
        // Dtermine the title for each section header.
        switch section {
        case 0:
            return nil
        case 1:
            return "Ingredients"
        case 2:
            return "Instructions"
        default:
            return nil
        }
    }
    
    func tableView(_ tableView: UITableView, heightForRowAt indexPath: IndexPath) -> CGFloat {
        // Set height for ingredients
        if indexPath.section == 1 {
            return 60   // ingredient rows: fixed height, labels centred
        }
        return UITableView.automaticDimension
    }
    
    // Helper function to format the created_at date string into a more user-friendly format.
    func formatDate(dateString: String) -> String {
        let dateFormatter = DateFormatter()
        dateFormatter.dateFormat = "yyyy-MM-dd HH:mm:ss"

        if let date = dateFormatter.date(from: dateString) {

            let displayFormatter = DateFormatter()
            displayFormatter.dateStyle = .long
            displayFormatter.timeStyle = .none

            return displayFormatter.string(from: date)
        }

        return dateString
    }
    
    // Read Aloud functinality below
    
    // Button action for the Read Aloud button
    @IBAction func readAloudTapped(_ sender: UIButton) {
        // If the synthesizer is currently speaking, stop it.
        if synthesizer.isSpeaking {
            synthesizer.stopSpeaking(at: .immediate)
            return
        }

        // Read the speech lines.
        for line in buildSpeechLines() {
            let utterance = AVSpeechUtterance(string: line)
            utterance.postUtteranceDelay = 0.4
            synthesizer.speak(utterance)
            lastUtterance = utterance
        }

        // Change button text to "Stop" while reading aloud.
        readAloudButton.setTitle("Stop", for: .normal)
    }
    
    // Helper function to build an array of strings that represent the lines to be read aloud.
    func buildSpeechLines() -> [String] {
        var lines: [String] = []
        
        // Format the recipe info to be read in a more natural way.
        lines.append("\(recipe?.name ?? ""). Cook time \(recipe?.cookTimeMinutes ?? 0) minutes. Makes \(recipe?.servings ?? 0) servings.")

        // Format the ingredients and uses the spokenUnit function to translate units to their spoken words ("grams" vs "g")
        lines.append("Ingredients.")
        for line in recipe?.ingredients ?? [] {
            let qty = String(format: "%g", line.quantity ?? 0)
            let unit = spokenUnit(line.ingredient?.unit ?? "")
            let name = line.ingredient?.name ?? ""
            lines.append("\(qty) \(unit) \(name)")
        }

        // Format the steps to be read aloud, splitting them into separate lines for clarity.
        lines.append("Instructions.")
        let steps = (recipe?.steps ?? "")
            .components(separatedBy: ". ")
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
        lines.append(contentsOf: steps)

        return lines
    }

    // Translating units to their spoken words
    func spokenUnit(_ unit: String) -> String {
        let map = ["g": "grams", "kg": "kilograms", "ml": "millilitres", "tsp": "teaspoons", "tbsp": "tablespoons", "piece": "pieces"]
        return map[unit.lowercased()] ?? unit
    }

    // Set button back to "Read Aloud" when speech is cancelled.
    func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didCancel utterance: AVSpeechUtterance) {
        readAloudButton.setTitle("Read Aloud", for: .normal)
    }

    // Set button back to "Read Aloud" when speech is finished.
    func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didFinish utterance: AVSpeechUtterance) {
        readAloudButton.setTitle("Read Aloud", for: .normal)
    }
    
    override func viewDidLoad() {
        super.viewDidLoad()
        
        tableView.rowHeight = UITableView.automaticDimension
        tableView.estimatedRowHeight = 100
        tableView.allowsSelection = false
        
        synthesizer.delegate = self
        
        // Lets speech play even when the phone is silent.
        try? AVAudioSession.sharedInstance().setCategory(.playback, mode: .spokenAudio)
    }
    
    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        // Turn off the synthesizer when the view disappears.
        synthesizer.stopSpeaking(at: .immediate)
    }

}
