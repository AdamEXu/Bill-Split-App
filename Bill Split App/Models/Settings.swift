//
//  Settings.swift
//  Bill Split App
//
//  Created by Adam Xu on 9/27/25.
//

import Foundation

/// Notification settings from the API
struct NotificationSettings: Codable {
    let email: EmailNotificationSettings
    let push: PushNotificationSettings
}

struct EmailNotificationSettings: Codable {
    let billCreated: Bool
    let billEdited: Bool
    let billDeleted: Bool
    let groupInvites: Bool

    enum CodingKeys: String, CodingKey {
        case billCreated = "bill_created"
        case billEdited = "bill_edited"
        case billDeleted = "bill_deleted"
        case groupInvites = "group_invites"
    }
}

struct PushNotificationSettings: Codable {
    let billCreated: Bool
    let billEdited: Bool
    let billDeleted: Bool
    let groupInvites: Bool

    enum CodingKeys: String, CodingKey {
        case billCreated = "bill_created"
        case billEdited = "bill_edited"
        case billDeleted = "bill_deleted"
        case groupInvites = "group_invites"
    }
}

/// Response from GET /api/settings/notifications
struct NotificationSettingsResponse: Codable {
    let email: String
    let notifications: NotificationSettings
}

/// Request for PUT /api/settings/notifications
struct UpdateNotificationSettingsRequest: Codable {
    let notifications: NotificationSettingsRequest
}

struct NotificationSettingsRequest: Codable {
    let email: EmailNotificationSettings
    let push: PushNotificationSettings
}

/// Response from PUT /api/settings/notifications
struct NotificationSettingsUpdateResponse: Codable {
    let success: Bool
    let message: String
    let notifications: NotificationSettings
}

// MARK: - Mock Data
extension NotificationSettings {
    static let mockSettings = NotificationSettings(
        email: EmailNotificationSettings(
            billCreated: true,
            billEdited: true,
            billDeleted: false,
            groupInvites: true
        ),
        push: PushNotificationSettings(
            billCreated: true,
            billEdited: true,
            billDeleted: false,
            groupInvites: true
        )
    )
}
