//
//  Group.swift
//  Bill Split App
//
//  Created by Adam Xu on 9/26/25.
//

import Foundation

/// Represents a group for bill splitting
struct Group: Codable, Identifiable, Hashable {
    let id: String
    let name: String
    let description: String?
    let createdAt: Date
    let members: [User]?

    // Standard initializer
    init(id: String, name: String, description: String? = nil, createdAt: Date, members: [User]? = nil) {
        self.id = id
        self.name = name
        self.description = description
        self.createdAt = createdAt
        self.members = members
    }

    enum CodingKeys: String, CodingKey {
        case id
        case name
        case description
        case createdAt = "created_at"
        case members
    }
    
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        
        id = try container.decode(String.self, forKey: .id)
        name = try container.decode(String.self, forKey: .name)
        description = try container.decodeIfPresent(String.self, forKey: .description)
        members = try container.decodeIfPresent([User].self, forKey: .members)
        
        // Parse ISO date string
        let createdAtString = try container.decode(String.self, forKey: .createdAt)
        let formatter = ISO8601DateFormatter()
        createdAt = formatter.date(from: createdAtString) ?? Date()
    }
    
    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        
        try container.encode(id, forKey: .id)
        try container.encode(name, forKey: .name)
        try container.encodeIfPresent(description, forKey: .description)
        try container.encodeIfPresent(members, forKey: .members)
        
        let formatter = ISO8601DateFormatter()
        try container.encode(formatter.string(from: createdAt), forKey: .createdAt)
    }
    
    /// Computed property for member count
    var memberCount: Int {
        members?.count ?? 0
    }
    
    /// Computed property for display description
    var displayDescription: String {
        description?.isEmpty == false ? description! : "No description"
    }
}

/// Request model for creating a new group
struct CreateGroupRequest: Codable {
    let name: String
    let description: String?
    
    init(name: String, description: String? = nil) {
        self.name = name
        self.description = description
    }
}

// MARK: - Mock Data
extension Group {
    static let mockGroup = Group(
        id: "1",
        name: "Weekend Trip",
        description: "Our amazing weekend getaway",
        createdAt: Date(),
        members: [User.mockUser]
    )

    static let mockGroups = [
        Group(id: "1", name: "Weekend Trip", description: "Our amazing weekend getaway", createdAt: Date(), members: User.mockUsers),
        Group(id: "2", name: "Roommates", description: "Monthly expenses", createdAt: Date(), members: User.mockUsers),
        Group(id: "3", name: "Office Lunch", description: nil, createdAt: Date(), members: User.mockUsers)
    ]
}

/// Request model for adding a member to a group
struct AddMemberRequest: Codable {
    let email: String
    
    init(email: String) {
        self.email = email
    }
}
