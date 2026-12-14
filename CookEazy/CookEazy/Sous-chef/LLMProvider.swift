//
//  LLMProvider.swift
//  CookEazy
//
//  Created by Ash Mohnani on 2026-12-01.
//

protocol LLMProvider {
    func send(system: String,
              // Interface for the LLM provider.
              messages: [ChatMessage],
              tools: [ToolDefinition]) async throws -> AssistantTurn
}

enum LLMError: Error {
    // Enum that handles the various errors the provider can throw.
    case missingKey, badKey //401 error
    case modelNotFound // 404 error
    case rateLimited(retryAfter: Double?) // 429 error
    case overloaded // 529 error
    case server(Int)
    case badResponse
    case transport(Error)
}
