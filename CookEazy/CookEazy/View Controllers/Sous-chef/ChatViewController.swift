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
    
    let manager = ChatManager(provider: ClaudeProvider())
    var recipe: RecipeData?
    var messages: [DisplayMessage] = []
    
    @IBAction func sendTapped(_ sender: UIButton) {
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
        switch error as? LLMError {
            case .missingKey?, .badKey?: return "AI key not set up."
            case .rateLimited?:          return "Too many requests; try again shortly."
            case .overloaded?:           return "The sous-chef is busy; try again in a moment."
            case .transport?:            return "No connection."
            default:                     return "Something went wrong."
        }
    }
    

    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return messages.count
    }
    
    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let tableCell : MessageCell = tableView.dequeueReusableCell(withIdentifier: "MessageCell") as? MessageCell ?? MessageCell(style: .default, reuseIdentifier: "MessageCell")
        
        let message = messages[indexPath.row]
        tableCell.configure(text: message.text, fromUser: message.fromUser, isError: message.isError)
        return tableCell
    }
    
    func tableView(_ tableView: UITableView, heightForRowAt indexPath: IndexPath) -> CGFloat {
        return UITableView.automaticDimension
    }
    
    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = ChatColors.background
        tableView.backgroundColor = .clear
        inputField.backgroundColor = .white
        inputField.layer.cornerRadius = 16
        inputField.layer.masksToBounds = true
        inputField.leftView = UIView(frame: CGRect(x: 0, y: 0, width: 12, height: 1))
        inputField.leftViewMode = .always
        
    }
    
    @IBAction func dismissKeyboard(_ sender: Any) {
        view.endEditing(true)
    }

}
