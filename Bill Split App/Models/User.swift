//
//  User.swift
//  Bill Split App
//
//  Created by Adam Xu on 9/26/25.
//

import Foundation

/// Represents a user in the bill splitting system
struct User: Codable, Identifiable, Hashable {
    let id: String
    let email: String
    let name: String
    let profilePicture: String?
    let createdAt: Date?

    // Standard initializer
    init(id: String, email: String, name: String, profilePicture: String? = nil, createdAt: Date? = nil) {
        self.id = id
        self.email = email
        self.name = name
        self.profilePicture = profilePicture
        self.createdAt = createdAt
    }

    enum CodingKeys: String, CodingKey {
        case id
        case email
        case name
        case profilePicture = "profile_picture"
        case createdAt = "created_at"
    }
    
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        
        id = try container.decode(String.self, forKey: .id)
        email = try container.decode(String.self, forKey: .email)
        name = try container.decode(String.self, forKey: .name)
        profilePicture = try container.decodeIfPresent(String.self, forKey: .profilePicture)
        
        // Handle date parsing from ISO string
        if let createdAtString = try container.decodeIfPresent(String.self, forKey: .createdAt) {
            let formatter = ISO8601DateFormatter()
            createdAt = formatter.date(from: createdAtString)
        } else {
            createdAt = nil
        }
    }
    
    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        
        try container.encode(id, forKey: .id)
        try container.encode(email, forKey: .email)
        try container.encode(name, forKey: .name)
        try container.encodeIfPresent(profilePicture, forKey: .profilePicture)
        
        if let createdAt = createdAt {
            let formatter = ISO8601DateFormatter()
            try container.encode(formatter.string(from: createdAt), forKey: .createdAt)
        }
    }
    
    /// Computed property for display name
    var displayName: String {
        name.isEmpty ? email.components(separatedBy: "@").first ?? "Unknown" : name
    }
    
    /// Computed property for initials
    var initials: String {
        let components = displayName.components(separatedBy: " ")
        let initials = components.compactMap { $0.first }.map { String($0) }
        return initials.prefix(2).joined().uppercased()
    }
}

// MARK: - Mock Data for Previews
extension User {
    static let mockUser = User(
        id: "123456789",
        email: "john.doe@example.com",
        name: "John Doe",
        profilePicture: "https://example.com/avatar.jpg",
        createdAt: Date()
    )
    
    static let mockUsers = [
        User(id: "1", email: "alice@example.com", name: "Alice Johnson", profilePicture: nil, createdAt: Date()),
        User(id: "2", email: "bob@example.com", name: "Bob Smith", profilePicture: nil, createdAt: Date()),
        User(id: "3", email: "charlie@example.com", name: "Charlie Brown", profilePicture: nil, createdAt: Date())
    ]
}
