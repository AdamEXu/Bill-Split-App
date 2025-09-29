//
//  NotificationSettingsViewModel.swift
//  Bill Split App
//
//  Created by Adam Xu on 9/28/25.
//

import Foundation
import Combine

@MainActor
class NotificationSettingsViewModel: ObservableObject {
    @Published var emailSettings = NotificationPreferences()
    @Published var pushSettings = NotificationPreferences()
    @Published var isLoading = false
    @Published var showError = false
    @Published var errorMessage = ""
    
    private let apiClient = APIClient.shared
    private var cancellables = Set<AnyCancellable>()
    
    /// Load notification settings from API
    func loadSettings() async {
        isLoading = true
        
        do {
            let response = try await apiClient.getUserSettings()
            
            // Update email settings
            emailSettings.billCreated = response.notifications.email.billCreated
            emailSettings.billEdited = response.notifications.email.billEdited
            emailSettings.billDeleted = response.notifications.email.billDeleted
            emailSettings.groupInvites = response.notifications.email.groupInvites
            
            // Update push settings
            pushSettings.billCreated = response.notifications.push.billCreated
            pushSettings.billEdited = response.notifications.push.billEdited
            pushSettings.billDeleted = response.notifications.push.billDeleted
            pushSettings.groupInvites = response.notifications.push.groupInvites
            
        } catch {
            showErrorMessage("Failed to load notification settings: \(error.localizedDescription)")
        }
        
        isLoading = false
    }
    
    /// Save notification settings to API
    func saveSettings() async {
        do {
            let request = UpdateNotificationSettingsRequest(
                notifications: NotificationSettingsRequest(
                    email: EmailNotificationSettings(
                        billCreated: emailSettings.billCreated,
                        billEdited: emailSettings.billEdited,
                        billDeleted: emailSettings.billDeleted,
                        groupInvites: emailSettings.groupInvites
                    ),
                    push: PushNotificationSettings(
                        billCreated: pushSettings.billCreated,
                        billEdited: pushSettings.billEdited,
                        billDeleted: pushSettings.billDeleted,
                        groupInvites: pushSettings.groupInvites
                    )
                )
            )
            
            let _ = try await apiClient.updateUserSettings(request)
            print("✅ Notification settings saved successfully")
            
        } catch {
            showErrorMessage("Failed to save notification settings: \(error.localizedDescription)")
        }
    }
    
    private func showErrorMessage(_ message: String) {
        errorMessage = message
        showError = true
    }
}

// MARK: - Models

struct NotificationPreferences: Equatable {
    var billCreated = true
    var billEdited = true
    var billDeleted = true
    var groupInvites = true
}


