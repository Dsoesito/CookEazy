//
//  ChatModels.swift
//  CookEazy
//
//  Created by Ash Mohnani on 2026-11-30.
//
import Foundation

enum JSONValue: Codable, Equatable {
    case string(String), number(Double), bool(Bool)
    case array([JSONValue]), object([String: JSONValue]), null
}

enum ContentBlock {
    case text(String)
    case toolUse(id: String, name: String, input: JSONValue)
    case toolResult(toolUseId: String, content: String, isError: Bool)
}

struct ChatMessage {
    enum Role: String { case user, assistant }
    var role: Role
    var blocks: [ContentBlock]
}

enum StopReason: String { case endTurn = "end_turn", toolUse="tool_use", maxTokens="max_tokens", other}

struct AssistantTurn {
    var blocks: [ContentBlock]
    var stopReason: StopReason
}

struct ToolDefinition {
    var name: String
    var description: String
    var inputSchema: JSONValue
}

extension JSONValue {
    // From what JSONSerialization gives you (Any) into a JSONValue
    init(any value: Any) {
        switch value {
        case let n as NSNumber:
            // JSON true/false also arrive as NSNumber, so check which it is
            self = CFGetTypeID(n) == CFBooleanGetTypeID() ? .bool(n.boolValue) : .number(n.doubleValue)
        case let s as String:          self = .string(s)
        case let a as [Any]:           self = .array(a.map { JSONValue(any: $0) })
        case let d as [String: Any]:   self = .object(d.mapValues { JSONValue(any: $0) })
        default:                       self = .null
        }
    }

    // Back the other way, for building request bodies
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
    var text: String
    var fromUser: Bool
    var isError = false
}
