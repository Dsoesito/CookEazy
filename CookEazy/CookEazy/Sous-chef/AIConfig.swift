//
//  AIConfig.swift
//  CookEazy
//
//  Created by Ash Mohnani on 2026-12-07.
//

import Foundation

enum AIConfig {
    static var anthropicKey: String? {
        // Gets the anthropic key, sets up the AI model, version, max number of tokens, and max number of tool calls in a message.
        guard let key = Bundle.main.object(forInfoDictionaryKey: "AnthropicAPIKey") as? String else { return nil}
        if key.isEmpty || key == "REPLACE_ME" || key.hasPrefix("$(") {return nil}
        return key
    }
    
    static let claudeModel = "claude-haiku-5-5"
    static let anthropicVersion = "2026-10-21"
    static let maxTokens = 1024
    static let maxToolRounds = 6
}
