//
//  RecipeViewController.swift
//  CookEazy
//
//  Created by Daniel Soesito on 2026-11-26.
//

import UIKit
import AVFoundation

class RecipeViewController: UIViewController, UITableViewDataSource, UITableViewDelegate, AVSpeechSynthesizerDelegate {

    let mainDelegate = UIApplication.shared.delegate as! AppDelegate

    var recipe: RecipeData?

    let synthesizer = AVSpeechSynthesizer()
    var lastUtterance: AVSpeechUtterance?
    
    @IBOutlet weak var readAloudButton: UIButton!
    @IBOutlet weak var tableView: UITableView!

    
    func numberOfSections(in tableView: UITableView) -> Int {
        return 3
    }

    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {

        switch section {
        case 0:
            return 1
        case 1:
            return recipe?.ingredients?.count ?? 0
        case 2:
            return 1
        default:
            return 0
        }
    }
    
    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {

        switch indexPath.section {

        // Section 0: Recipe Information
        case 0:

            let cell = tableView.dequeueReusableCell(withIdentifier: "recipeInfoCell", for: indexPath) as! RecipeInfoCell

            cell.nameLabel.text = recipe?.name ?? ""
            cell.cookTimeLabel.text = "\(recipe?.cookTimeMinutes ?? 0) min"
            cell.servingsLabel.text = "\(recipe?.servings ?? 0) servings"

            cell.templateLabel.text = recipe?.isTemplate == true ? "Yes" : "No"
            cell.createdAtLabel.text = formatDate(dateString: recipe?.createdAt ?? "")

            return cell

        // Section 1: Ingredients
        case 1:

            let cell = tableView.dequeueReusableCell(withIdentifier: "recipeIngredientCell", for: indexPath) as! RecipeIngredientCell

            let ingredientLine = recipe?.ingredients?[indexPath.row]

            cell.ingredientNameLabel.text = ingredientLine?.ingredient?.name ?? ""

            cell.quantityLabel.text = String(format: "%g", ingredientLine?.quantity ?? 0)

            cell.unitLabel.text = ingredientLine?.ingredient?.unit ?? ""

            return cell

        // Section 2: Instructions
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
        // set height for ingredients
        if indexPath.section == 1 {
            return 60   // ingredient rows: fixed height, labels centred
        }
        return UITableView.automaticDimension
    }
    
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
    
    @IBAction func readAloudTapped(_ sender: UIButton) {

        if synthesizer.isSpeaking {
            synthesizer.stopSpeaking(at: .immediate)
            return
        }

        for line in buildSpeechLines() {
            let utterance = AVSpeechUtterance(string: line)
            utterance.postUtteranceDelay = 0.4
            synthesizer.speak(utterance)
            lastUtterance = utterance
        }

        readAloudButton.setTitle("Stop", for: .normal)
    }
    
    func buildSpeechLines() -> [String] {
        var lines: [String] = []

        lines.append("\(recipe?.name ?? ""). Cook time \(recipe?.cookTimeMinutes ?? 0) minutes. Makes \(recipe?.servings ?? 0) servings.")

        lines.append("Ingredients.")
        for line in recipe?.ingredients ?? [] {
            let qty = String(format: "%g", line.quantity ?? 0)
            let unit = spokenUnit(line.ingredient?.unit ?? "")
            let name = line.ingredient?.name ?? ""
            lines.append("\(qty) \(unit) \(name)")
        }

        lines.append("Instructions.")
        let steps = (recipe?.steps ?? "")
            .components(separatedBy: ". ")
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
        lines.append(contentsOf: steps)

        return lines
    }

    // translating units to their spoken words
    func spokenUnit(_ unit: String) -> String {
        let map = ["g": "grams", "kg": "kilograms", "ml": "millilitres", "tsp": "teaspoons", "tbsp": "tablespoons", "piece": "pieces"]
        return map[unit.lowercased()] ?? unit
    }

    func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didCancel utterance: AVSpeechUtterance) {
        readAloudButton.setTitle("Read Aloud", for: .normal)
    }
    
    func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didStart utterance: AVSpeechUtterance) {
        print("didStart")
    }

    func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didFinish utterance: AVSpeechUtterance) {
        print("didFinish")
        readAloudButton.setTitle("Read Aloud", for: .normal)
    }
    
    override func viewDidLoad() {
        super.viewDidLoad()
        
        tableView.rowHeight = UITableView.automaticDimension
        tableView.estimatedRowHeight = 100
        tableView.allowsSelection = false
        
        synthesizer.delegate = self
        
        // lets speech play even when the silent switch is on
        try? AVAudioSession.sharedInstance().setCategory(.playback, mode: .spokenAudio)
    }
    
    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        synthesizer.stopSpeaking(at: .immediate)
    }

}
