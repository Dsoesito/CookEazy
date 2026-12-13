//
//  ChatManager.swift
//  CookEazy
//
//  Created by Ash Mohnani on 2026-12-07.
//
class ChatManager {
    private let provider: LLMProvider
    private(set) var history: [ChatMessage] = []
    init(provider: LLMProvider) {self.provider = provider}
    
    func reply(to userText: String) async throws -> String {
        // Adds user message, sends prior conversation history, returns the reply text.
        
        let checkpoint = history.count
        
        do {
            history.append(ChatMessage(role: .user, blocks: [.text(userText)]))
            let turn = try await sendWithRetry(system: SousChefPrompt.build(recipe: nil), tools: [])
            history.append(ChatMessage(role: .assistant, blocks: turn.blocks))
            return turn.blocks.compactMap { block in
                if case .text(let t) = block { return t } else { return nil }
            }.joined()
        } catch {
            history.removeSubrange(checkpoint..<history.count)
            throw error
        }
    }
    
    func sendWithRetry(system: String, tools: [ToolDefinition]) async throws -> AssistantTurn {
        do {
            return try await provider.send(system: system, messages: cleanedHistory(), tools: tools)
        } catch LLMError.overloaded {
            try await Task.sleep(nanoseconds: 2_000_000_000) // try again after 2s
            return try await provider.send(system: system, messages: cleanedHistory(), tools: tools)
        } catch LLMError.rateLimited(let after?) {
            try await Task.sleep(nanoseconds: UInt64(after * 1_000_000_000))
            return try await provider.send(system: system, messages: cleanedHistory(), tools: tools)
        }
    }
    
    func cleanedHistory() -> [ChatMessage] {
        history.compactMap { msg in
            let kept = msg.blocks.filter { block in
                if case .text(let t) = block {return !t.isEmpty}
                return true
            }
            return kept.isEmpty ? nil : ChatMessage(role: msg.role, blocks: kept)
        }
    }
}
