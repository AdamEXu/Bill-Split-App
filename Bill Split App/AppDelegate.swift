//
//  AppDelegate.swift
//  Bill Split App
//
//  Created by Adam Xu on 9/28/25.
//

import UIKit
import UserNotifications

class AppDelegate: NSObject, UIApplicationDelegate {
    
    func application(
        _ application: UIApplication,
        didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil
    ) -> Bool {
        print("🚀 App launched")
        return true
    }
    
    // MARK: - Push Notification Handling
    
    /// Called when device token is successfully registered with APNs
    func application(
        _ application: UIApplication,
        didRegisterForRemoteNotificationsWithDeviceToken deviceToken: Data
    ) {
        print("📱 Successfully registered for remote notifications")
        NotificationManager.shared.didRegisterForRemoteNotifications(withDeviceToken: deviceToken)
    }
    
    /// Called when device token registration fails
    func application(
        _ application: UIApplication,
        didFailToRegisterForRemoteNotificationsWithError error: Error
    ) {
        print("❌ Failed to register for remote notifications: \(error)")
        NotificationManager.shared.didFailToRegisterForRemoteNotifications(withError: error)
    }
}
