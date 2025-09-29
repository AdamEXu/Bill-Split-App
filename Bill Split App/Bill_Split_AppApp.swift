//
//  Bill_Split_AppApp.swift
//  Bill Split App
//
//  Created by Adam Xu on 9/26/25.
//

import SwiftUI
import UserNotifications

@main
struct Bill_Split_AppApp: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) var appDelegate
    @StateObject private var authManager = AuthenticationManager()
    @StateObject private var navigationCoordinator = NavigationCoordinator()
    @StateObject private var notificationManager = NotificationManager.shared

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(authManager)
                .environmentObject(navigationCoordinator)
                .environmentObject(notificationManager)
                .onOpenURL { url in
                    // Handle URL scheme callbacks (e.g., from OAuth)
                    print("Received URL: \(url)")
                    // The ASWebAuthenticationSession will handle this automatically
                }
                .onAppear {
                    setupNotifications()
                }
        }
    }

    /// Set up push notifications when app launches
    private func setupNotifications() {
        // Set notification center delegate
        UNUserNotificationCenter.current().delegate = notificationManager

        // Check if user is authenticated and request permissions
        if authManager.isAuthenticated {
            Task {
                await requestNotificationPermissions()
            }
        }
    }

    /// Request notification permissions
    private func requestNotificationPermissions() async {
        await notificationManager.requestPermission()
    }
}
