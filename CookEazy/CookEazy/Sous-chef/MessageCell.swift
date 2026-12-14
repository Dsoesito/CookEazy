//
//  MessageCell.swift
//  CookEazy
//
//  Created by Ash Mohnani on 2026-11-30.
//

import UIKit

class MessageCell: UITableViewCell {
    @IBOutlet var bubble: UIView!
    @IBOutlet var messageLabel: UILabel!
    @IBOutlet var leadingPin: NSLayoutConstraint!
    @IBOutlet var trailingPin: NSLayoutConstraint!

    override func awakeFromNib() {
        // Runs when the cell loads and shapes the cell.
        backgroundColor = .clear
        contentView.backgroundColor = .clear
        super.awakeFromNib()
        bubble.layer.cornerRadius = 16
    }
    
    func configure(text: String, fromUser: Bool, isError: Bool = false) {
        // Configures the text, distinguishes between user and AI text bubbles, changes the colour.
        messageLabel.text = text
        leadingPin.isActive = !fromUser
        trailingPin.isActive = fromUser
        bubble.backgroundColor = isError ? ChatColors.errorBubble
        : (fromUser ? ChatColors.userBubble: ChatColors.chefBubble)
        messageLabel.textColor = ChatColors.text
        
        
    }

    override func setSelected(_ selected: Bool, animated: Bool) {
        super.setSelected(selected, animated: animated)
    }

}
