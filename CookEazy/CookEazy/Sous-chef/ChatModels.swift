//
//  ChatModels.swift
//  CookEazy
//
//  Created by Ash Mohnani on 2026-11-30.
//
import Foundation

enum JSONValue: Codable, Equatable {
    // Enum representing any JSON value.
    case string(String), number(Double), bool(Bool)
    case array([JSONValue]), object([String: JSONValue]), null
}

enum ContentBlock {
    // Sets up an AI message's content block and its three options: raw text, a tool use, and a tool result.
    case text(String)
    case toolUse(id: String, name: String, input: JSONValue)
    case toolResult(toolUseId: String, content: String, isError: Bool)
}

struct ChatMessage {
    // Sets up any chat message.
    enum Role: String { case user, assistant }
    var role: Role
    var blocks: [ContentBlock]
}

enum StopReason: String {
    // Sets up a stop reason for the AI's content block.
    case endTurn = "end_turn", toolUse="tool_use", maxTokens="max_tokens", other}

struct AssistantTurn {
    // Combines the content block and the stop reason.
    var blocks: [ContentBlock]
    var stopReason: StopReason
}

struct ToolDefinition {
    // Sets up a tool with a name, description, and JSON schema.
    var name: String
    var description: String
    var inputSchema: JSONValue
}

extension JSONValue {
    init(any value: Any) {
        switch value {
        case let n as NSNumber:
            self = CFGetTypeID(n) == CFBooleanGetTypeID() ? .bool(n.boolValue) : .number(n.doubleValue)
        case let s as String:          self = .string(s)
        case let a as [Any]:           self = .array(a.map { JSONValue(any: $0) })
        case let d as [String: Any]:   self = .object(d.mapValues { JSONValue(any: $0) })
        default:                       self = .null
        }
    }
    
    var anyValue: Any {
        switch self {
        case .string(let s): return s
        case .number(let n): return n
        case .bool(let b):   return b
        case .array(let a):  return a.map { $0.anyValue }
        case .object(let o): return o.mapValues { $0.anyValue }
        case .null:          return NSNull()
        }
    }
}

struct DisplayMessage {
    // Establishes what a displayed message shows: the text, whether it's from the user, and whether it's an error.
    var text: String
    var fromUser: Bool
    var isError = false
}
