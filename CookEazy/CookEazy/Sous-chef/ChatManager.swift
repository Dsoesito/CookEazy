//
//  ChatManager.swift
//  CookEazy
//
//  Created by Ash Mohnani on 2026-12-07.
//

enum ChatError: Error { case tooManyRounds }

class ChatManager {
    private let provider: LLMProvider
    let registry: ToolRegistry
    private(set) var history: [ChatMessage] = []
    var system = SousChefPrompt.build(recipe: nil)
    
    init(provider: LLMProvider, registry: ToolRegistry) {
        // Initialises the LLM provider and Tool Registry.
        self.provider = provider
        self.registry = registry
    }
    
    func reply(to userText: String) async throws -> String {
        // Adds user message, sends prior conversation history, returns the reply text.
        let checkpoint = history.count
        
        do {
            history.append(ChatMessage(role: .user, blocks: [.text(userText)]))
            var rounds = 0
            
            while true {
                let turn = try await sendWithRetry(system: system, tools: RecipeTools.all)
                
                history.append(ChatMessage(role: .assistant, blocks: turn.blocks))
                
                guard turn.stopReason == .toolUse else {
                    return turn.blocks.compactMap { if case .text(let t) = $0 { return t} else { return nil } }.joined()
                }
                               
                var results: [ContentBlock] = []
                for case .toolUse(let id, let name, let input) in turn.blocks {
                    let (out, isErr) = await registry.run(name: name, input: input)
                    results.append(.toolResult(toolUseId: id, content: out, isError: isErr))
                }
                
                history.append(ChatMessage(role: .user, blocks: results))
                
                rounds += 1
                if rounds > AIConfig.maxToolRounds { throw ChatError.tooManyRounds }
            }
        } catch {
            history.removeSubrange(checkpoint..<history.count)
            throw error
        }
    }
    
    func sendWithRetry(system: String, tools: [ToolDefinition]) async throws -> AssistantTurn {
        // Attempts to send a message, barring issues such as an overload (attempts to send again) or a rate-limit (throws error).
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
        // Cleans up the message history before sending to avoid empty text blocks.
        history.compactMap { msg in
            let kept = msg.blocks.filter { block in
                if case .text(let t) = block {return !t.isEmpty}
                return true
            }
            return kept.isEmpty ? nil : ChatMessage(role: msg.role, blocks: kept)
        }
    }
}
