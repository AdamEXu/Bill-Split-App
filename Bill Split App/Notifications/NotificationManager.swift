//
//  NotificationManager.swift
//  Bill Split App
//
//  Created by Adam Xu on 9/28/25.
//

import Foundation
import UserNotifications
import UIKit
import Combine

/// Manages push notifications for the Bill Split app
@MainActor
class NotificationManager: NSObject, ObservableObject {
    static let shared = NotificationManager()
    
    @Published var isAuthorized = false
    @Published var authorizationStatus: UNAuthorizationStatus = .notDetermined
    
    private let apiClient = APIClient.shared
    private var deviceToken: String?
    
    override init() {
        super.init()
        checkAuthorizationStatus()
    }
    
    /// Check current notification authorization status
    func checkAuthorizationStatus() {
        UNUserNotificationCenter.current().getNotificationSettings { settings in
            DispatchQueue.main.async {
                self.authorizationStatus = settings.authorizationStatus
                self.isAuthorized = settings.authorizationStatus == .authorized
            }
        }
    }
    
    /// Request notification permissions from the user
    func requestPermission() async -> Bool {
        do {
            let granted = try await UNUserNotificationCenter.current().requestAuthorization(
                options: [.alert, .badge, .sound]
            )

            await MainActor.run {
                self.isAuthorized = granted
                self.authorizationStatus = granted ? .authorized : .denied
            }

            if granted {
                print("✅ Local notification permission granted")
                // Only register for remote notifications if we have the capability
                #if !targetEnvironment(simulator)
                await registerForRemoteNotifications()
                #else
                print("⚠️ Push notifications not available in simulator")
                #endif
            } else {
                print("❌ Notification permission denied")
            }

            return granted
        } catch {
            print("❌ Error requesting notification permission: \(error)")
            await MainActor.run {
                self.isAuthorized = false
                self.authorizationStatus = .denied
            }
            return false
        }
    }
    
    /// Register for remote notifications with APNs
    private func registerForRemoteNotifications() async {
        await UIApplication.shared.registerForRemoteNotifications()
    }
    
    /// Handle successful device token registration
    func didRegisterForRemoteNotifications(withDeviceToken deviceToken: Data) {
        let tokenString = deviceToken.map { String(format: "%02.2hhx", $0) }.joined()
        self.deviceToken = tokenString
        
        print("📱 Device token received: \(tokenString)")
        
        // Register token with API
        Task {
            await registerDeviceTokenWithAPI(tokenString)
        }
    }
    
    /// Handle failed device token registration
    func didFailToRegisterForRemoteNotifications(withError error: Error) {
        print("❌ Failed to register for remote notifications: \(error)")
    }
    
    /// Register device token with the API
    private func registerDeviceTokenWithAPI(_ token: String) async {
        do {
            let request = RegisterDeviceTokenRequest(deviceToken: token, platform: "ios")
            let response = try await apiClient.registerDeviceToken(request)

            if response.success {
                print("✅ Device token registered with API successfully")
            } else {
                print("❌ Failed to register device token with API: \(response.message)")
            }
        } catch {
            print("❌ Error registering device token with API: \(error)")
            // Don't treat this as a fatal error - the app can still work without push notifications
        }
    }
    
    /// Remove device token from API (for logout)
    func removeDeviceTokenFromAPI() async {
        guard let token = deviceToken else { return }
        
        do {
            let request = RemoveDeviceTokenRequest(deviceToken: token)
            let response = try await apiClient.removeDeviceToken(request)
            
            if response.success {
                print("✅ Device token removed from API successfully")
            } else {
                print("❌ Failed to remove device token from API: \(response.message)")
            }
        } catch {
            print("❌ Error removing device token from API: \(error)")
        }
    }
    
    /// Handle incoming push notification
    func handleNotification(_ notification: UNNotification) {
        let userInfo = notification.request.content.userInfo
        
        print("📬 Received push notification: \(userInfo)")
        
        // Extract notification data
        if let type = userInfo["type"] as? String {
            switch type {
            case "bill_created":
                handleBillCreatedNotification(userInfo)
            case "bill_edited":
                handleBillEditedNotification(userInfo)
            case "bill_deleted":
                handleBillDeletedNotification(userInfo)
            case "group_invite":
                handleGroupInviteNotification(userInfo)
            default:
                print("⚠️ Unknown notification type: \(type)")
            }
        }
    }
    
    /// Handle notification response (when user taps notification)
    func handleNotificationResponse(_ response: UNNotificationResponse) {
        let userInfo = response.notification.request.content.userInfo
        
        print("👆 User tapped notification: \(userInfo)")
        
        // Navigate to relevant screen based on notification type
        if let type = userInfo["type"] as? String {
            switch type {
            case "bill_created", "bill_edited":
                if let billId = userInfo["bill_id"] as? String {
                    navigateToBill(billId)
                }
            case "group_invite":
                if let groupId = userInfo["group_id"] as? String {
                    navigateToGroup(groupId)
                }
            default:
                break
            }
        }
    }
    
    // MARK: - Private Notification Handlers
    
    private func handleBillCreatedNotification(_ userInfo: [AnyHashable: Any]) {
        // Handle bill created notification
        // Could trigger UI updates, refresh data, etc.
    }
    
    private func handleBillEditedNotification(_ userInfo: [AnyHashable: Any]) {
        // Handle bill edited notification
    }
    
    private func handleBillDeletedNotification(_ userInfo: [AnyHashable: Any]) {
        // Handle bill deleted notification
    }
    
    private func handleGroupInviteNotification(_ userInfo: [AnyHashable: Any]) {
        // Handle group invite notification
    }
    
    // MARK: - Navigation Helpers
    
    private func navigateToBill(_ billId: String) {
        // Navigate to bill detail view
        // This would integrate with your navigation system
        print("🧭 Navigate to bill: \(billId)")
    }
    
    private func navigateToGroup(_ groupId: String) {
        // Navigate to group detail view
        print("🧭 Navigate to group: \(groupId)")
    }
}

// MARK: - UNUserNotificationCenterDelegate
extension NotificationManager: UNUserNotificationCenterDelegate {
    /// Handle notification when app is in foreground
    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification,
        withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void
    ) {
        handleNotification(notification)
        
        // Show notification even when app is in foreground
        completionHandler([.banner, .badge, .sound])
    }
    
    /// Handle notification response (when user taps notification)
    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        didReceive response: UNNotificationResponse,
        withCompletionHandler completionHandler: @escaping () -> Void
    ) {
        handleNotificationResponse(response)
        completionHandler()
    }
}

// MARK: - API Request Models
struct RegisterDeviceTokenRequest: Codable {
    let deviceToken: String
    let platform: String
    
    enum CodingKeys: String, CodingKey {
        case deviceToken = "device_token"
        case platform
    }
}

struct RemoveDeviceTokenRequest: Codable {
    let deviceToken: String
    
    enum CodingKeys: String, CodingKey {
        case deviceToken = "device_token"
    }
}

struct DeviceTokenResponse: Codable {
    let success: Bool
    let message: String
}
