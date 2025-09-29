//
//  NavigationCoordinator.swift
//  Bill Split App
//
//  Created by Adam Xu on 9/26/25.
//

import Foundation
import SwiftUI
import Combine

/// Represents different destinations in the app navigation
enum NavigationDestination: Hashable {
    case groupDetail(Group)
    case billDetail(Bill)
    case createBill(String) // Group ID
    case createBillWithReceipt(String, ReceiptData) // Group ID, Receipt Data
    case editBill(Bill) // Bill to edit
    case scanReceipt(String) // Group ID
    case addMember(String) // Group ID
    case userProfile
    case settings
}

/// Manages navigation state throughout the app
@MainActor
class NavigationCoordinator: ObservableObject {
    @Published var path = NavigationPath()
    @Published var selectedTab: AppTab = .groups

    // Callback for refreshing group details when bills are created
    var onBillCreated: (() -> Void)?
    
    /// Navigate to a specific destination
    func navigate(to destination: NavigationDestination) {
        path.append(destination)
    }
    
    /// Navigate back one level
    func navigateBack() {
        guard !path.isEmpty else { return }
        path.removeLast()
    }
    
    /// Navigate to root (clear all navigation)
    func navigateToRoot() {
        path.removeLast(path.count)
    }
    
    /// Switch to a specific tab
    func switchToTab(_ tab: AppTab) {
        selectedTab = tab
    }

    /// Switch to a specific tab and clear navigation stack
    func switchToTabAndClearStack(_ tab: AppTab) {
        selectedTab = tab
        navigateToRoot()
    }

    /// Navigate to a tab and optionally push a destination
    func navigateToTab(_ tab: AppTab, destination: NavigationDestination? = nil) {
        selectedTab = tab

        if let destination = destination {
            // Clear current path and navigate to destination
            navigateToRoot()
            navigate(to: destination)
        }
    }
}

/// Represents the main tabs in the app
enum AppTab: String, CaseIterable {
    case groups = "Groups"
    case bills = "Bills"
    case debts = "Debts"
    case profile = "Profile"
    
    var systemImage: String {
        switch self {
        case .groups:
            return "person.3.fill"
        case .bills:
            return "doc.text.fill"
        case .debts:
            return "dollarsign.circle.fill"
        case .profile:
            return "person.circle.fill"
        }
    }
    
    var title: String {
        return rawValue
    }
}

// MARK: - Environment Key
struct NavigationCoordinatorKey: EnvironmentKey {
    static let defaultValue = NavigationCoordinator()
}

extension EnvironmentValues {
    var navigationCoordinator: NavigationCoordinator {
        get { self[NavigationCoordinatorKey.self] }
        set { self[NavigationCoordinatorKey.self] = newValue }
    }
}
