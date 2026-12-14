//
//  ClaudeProvider.swift
//  CookEazy
//
//  Created by Ash Mohnani on 2026-12-07.
//

import Foundation
struct ClaudeProvider: LLMProvider {
    
    func send(system: String, messages: [ChatMessage], tools: [ToolDefinition]) async throws -> AssistantTurn {
        // Assign the Anthropic API key if it exists
        guard let key = AIConfig.anthropicKey else { throw LLMError.missingKey }
        
        // Request through a POST to Anthropic's Messages API with the key, API version, and content type (Json)
        var req = URLRequest(url: URL(string: "https://api.anthropic.com/v1/messages")!)
        req.httpMethod = "POST"
        req.setValue(key, forHTTPHeaderField: "x-api-key")
        req.setValue(AIConfig.anthropicVersion, forHTTPHeaderField: "anthropic-version")
        req.setValue("application/json", forHTTPHeaderField: "content-type")
        req.timeoutInterval = 60
        
        // Establishes the parameters of the message, including the LLM model, max number of tokens, system prompt, and message. Tools added if a tool use is called.
        var body: [String: Any] = [
            "model": AIConfig.claudeModel,
            "max_tokens": AIConfig.maxTokens,
            "system": system,
            "messages": messages.map { messageJSON($0) }
        ]
        if !tools.isEmpty {
            body["tools"] = tools.map { ["name": $0.name,
                                         "description": $0.description,
                                         "input_schema": $0.inputSchema.anyValue] }
        }
        req.httpBody = try JSONSerialization.data(withJSONObject: body)
        
        // Send the request and await the response.
        let data: Data
        let resp: URLResponse
        do {
            (data, resp) = try await URLSession.shared.data(for: req)
        } catch {
            throw LLMError.transport(error)
        }
        
        // Check the status code to verify outcome of the request; 200 means success, otherwise failure.
        guard let http = resp as? HTTPURLResponse else { throw LLMError.badResponse }
        if http.statusCode != 200 {
            print("Claude API \(http.statusCode):", String(data: data, encoding: .utf8) ?? "")   // console only
        }
        switch http.statusCode {
        case 200: break
        case 401: throw LLMError.badKey
        case 404: throw LLMError.modelNotFound
        case 429: throw LLMError.rateLimited(retryAfter: Double(http.value(forHTTPHeaderField: "retry-after") ?? ""))
        case 529: throw LLMError.overloaded
        default:  throw LLMError.server(http.statusCode)
        }
        
        // Decode the JSON output and assign it to the content variable
        guard let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any], let content = json["content"] as? [[String: Any]] else {
            throw LLMError.badResponse
        }
        
        // Breaks each item in content into its respective part (text, tool use)
        var blocks: [ContentBlock] = []
        for item in content {
            switch item["type"] as? String {
            case "text":
                blocks.append(.text(item["text"] as? String ?? ""))
            case "tool_use":
                guard let id = item["id"] as? String, let name = item["name"] as? String else { continue }
                blocks.append(.toolUse(id: id, name: name, input: JSONValue(any: item["input"] ?? [:])))
            default:
                break
            }
        }
            // Assigns the content block's stop reason ('end_turn', 'tool_use')
            let stop = StopReason(rawValue: json["stop_reason"] as? String ?? "") ?? .other
            return AssistantTurn(blocks: blocks, stopReason: stop)
        }
        
        
        func messageJSON(_ message: ChatMessage) -> [String: Any] {
            // Stringifies the message
            let content: [[String: Any]] = message.blocks.map { block in switch block {
            case .text(let t):
                return ["type": "text", "text": t]
            case .toolUse(let id, let name, let input):
                return ["type": "tool_use", "id": id, "name": name, "input": input.anyValue]
            case .toolResult(let id, let text, let isError):
                return ["type": "tool_result", "tool_use_id": id, "content": text, "is_error": isError]
            }
            }
            return ["role": message.role.rawValue, "content": content]
        }
}
