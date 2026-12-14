//
//  ChatViewController.swift
//  CookEazy
//
//  Created by Ash Mohnani on 2026-11-30.
//

import UIKit

class ChatViewController: UIViewController, UITableViewDataSource, UITableViewDelegate {
    @IBOutlet weak var tableView: UITableView!
    @IBOutlet weak var inputBar: UIView!
    @IBOutlet weak var inputField: UITextField!
    @IBOutlet weak var sendButton: UIButton!
    
    let manager = ChatManager(provider: ClaudeProvider(),
                              registry: ToolRegistry(repo: AppDelegateRecipeRepository()))
    var recipe: RecipeData?
    var messages: [DisplayMessage] = []
    
    @IBAction func sendTapped(_ sender: UIButton) {
        // Runs when the 'Send' button is tapped. Adds the sent message to the table view, as well as a temporary '...' response until the sous-chef returns a proper response/error message. The 'Send' button is disabled until you receive a response.
        guard let text = inputField.text, !text.isEmpty else { return }
        inputField.text = ""
        messages.append(DisplayMessage(text: text, fromUser: true))
        messages.append(DisplayMessage(text: "...", fromUser: false))
        tableView.reloadData()
        Task {
            defer { sendButton.isEnabled = true}
        
            do {
                let answer = try await manager.reply(to: text)
                messages[messages.count - 1] = DisplayMessage(text: answer, fromUser: false)
                } catch {
                messages[messages.count - 1] = DisplayMessage(text: friendlyText(for: error), fromUser: false, isError: true)
            }
            tableView.reloadData()
        }
    }
    
    func friendlyText(for error: Error) -> String {
        // Turns any errors into user-friendly responses.
        switch error as? LLMError {
            case .missingKey?, .badKey?: return "AI key not set up."
            case .rateLimited?:          return "Too many requests; try again shortly."
            case .overloaded?:           return "The sous-chef is busy; try again in a moment."
            case .transport?:            return "No connection."
            default:                     return "Something went wrong."
        }
    }
    
    func confirm(title: String, message: String) async -> Bool {
        // Shows an alert bubble, used for saving/updating recipes.
        await withCheckedContinuation { cont in
            let a = UIAlertController(title: title, message: message, preferredStyle: .alert)
            a.addAction(UIAlertAction(title: "Cancel", style: .cancel) {_ in cont.resume(returning: false) })
            a.addAction(UIAlertAction(title: "Save", style: .default) { _ in cont.resume(returning: true) })
            present(a, animated: true)
        }
    }
    

    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        // Returns the number of rows, one per message.
        return messages.count
    }
    
    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        // Turns the message data into a visible message cell.
        let tableCell : MessageCell = tableView.dequeueReusableCell(withIdentifier: "MessageCell") as? MessageCell ?? MessageCell(style: .default, reuseIdentifier: "MessageCell")
        
        let message = messages[indexPath.row]
        tableCell.configure(text: message.text, fromUser: message.fromUser, isError: message.isError)
        return tableCell
    }
    
    func tableView(_ tableView: UITableView, heightForRowAt indexPath: IndexPath) -> CGFloat {
        // Updates the message cell height based on the length of the message
        return UITableView.automaticDimension
    }
    
    override func viewDidLoad() {
        // Sets up the Chat View background, message curvature, etc. Connects confirmation functionality so a tool call can display an alert.
        super.viewDidLoad()
        view.backgroundColor = ChatColors.background
        tableView.backgroundColor = .clear
        inputField.backgroundColor = .white
        inputField.layer.cornerRadius = 16
        inputField.layer.masksToBounds = true
        inputField.leftView = UIView(frame: CGRect(x: 0, y: 0, width: 12, height: 1))
        inputField.leftViewMode = .always
        manager.registry.confirm = { [weak self] title, message in await self?.confirm(title: title, message: message) ?? false
        }
        
    }
    
    @IBAction func dismissKeyboard(_ sender: Any) {
        view.endEditing(true)
    }

}
