//
//  ContentView.swift
//  Bill Split App
//
//  Created by Adam Xu on 9/26/25.
//

import SwiftUI

struct ContentView: View {
    @EnvironmentObject var authManager: AuthenticationManager
    @EnvironmentObject var navigationCoordinator: NavigationCoordinator

    var body: some View {
        SwiftUI.Group {
            if authManager.isAuthenticated {
                MainTabView()
            } else {
                AuthenticationView()
            }
        }
        .animation(.easeInOut, value: authManager.isAuthenticated)
    }
}

/// Main tab-based navigation for authenticated users
struct MainTabView: View {
    @EnvironmentObject var navigationCoordinator: NavigationCoordinator

    // Separate navigation paths for each tab to prevent conflicts
    @State private var groupsPath = NavigationPath()
    @State private var billsPath = NavigationPath()
    @State private var debtsPath = NavigationPath()
    @State private var profilePath = NavigationPath()

    var body: some View {
        TabView(selection: $navigationCoordinator.selectedTab) {
            // Groups Tab
            NavigationStack(path: $groupsPath) {
                GroupsListView()
                    .navigationDestination(for: NavigationDestination.self) { destination in
                        destinationView(for: destination)
                    }
            }
            .tabItem {
                Label(AppTab.groups.title, systemImage: AppTab.groups.systemImage)
            }
            .tag(AppTab.groups)
            .onChange(of: navigationCoordinator.selectedTab) { _, newTab in
                if newTab == .groups {
                    // Sync the global path with groups path when switching to groups tab
                    navigationCoordinator.path = groupsPath
                }
            }
            .onChange(of: navigationCoordinator.path) { _, newPath in
                if navigationCoordinator.selectedTab == .groups {
                    groupsPath = newPath
                }
            }

            // Bills Tab
            NavigationStack(path: $billsPath) {
                AllBillsView()
                    .navigationDestination(for: NavigationDestination.self) { destination in
                        destinationView(for: destination)
                    }
            }
            .tabItem {
                Label(AppTab.bills.title, systemImage: AppTab.bills.systemImage)
            }
            .tag(AppTab.bills)
            .onChange(of: navigationCoordinator.selectedTab) { _, newTab in
                if newTab == .bills {
                    navigationCoordinator.path = billsPath
                }
            }
            .onChange(of: navigationCoordinator.path) { _, newPath in
                if navigationCoordinator.selectedTab == .bills {
                    billsPath = newPath
                }
            }

            // Debts Tab
            NavigationStack(path: $debtsPath) {
                DebtsOverviewView()
                    .navigationDestination(for: NavigationDestination.self) { destination in
                        destinationView(for: destination)
                    }
            }
            .tabItem {
                Label(AppTab.debts.title, systemImage: AppTab.debts.systemImage)
            }
            .tag(AppTab.debts)
            .onChange(of: navigationCoordinator.selectedTab) { _, newTab in
                if newTab == .debts {
                    navigationCoordinator.path = debtsPath
                }
            }
            .onChange(of: navigationCoordinator.path) { _, newPath in
                if navigationCoordinator.selectedTab == .debts {
                    debtsPath = newPath
                }
            }

            // Profile Tab
            NavigationStack(path: $profilePath) {
                ProfileView()
                    .navigationDestination(for: NavigationDestination.self) { destination in
                        destinationView(for: destination)
                    }
            }
            .tabItem {
                Label(AppTab.profile.title, systemImage: AppTab.profile.systemImage)
            }
            .tag(AppTab.profile)
            .onChange(of: navigationCoordinator.selectedTab) { _, newTab in
                if newTab == .profile {
                    navigationCoordinator.path = profilePath
                }
            }
            .onChange(of: navigationCoordinator.path) { _, newPath in
                if navigationCoordinator.selectedTab == .profile {
                    profilePath = newPath
                }
            }
        }
        .tint(.blue) // App accent color
        .onAppear {
            // Initialize the global path with the current tab's path
            switch navigationCoordinator.selectedTab {
            case .groups:
                navigationCoordinator.path = groupsPath
            case .bills:
                navigationCoordinator.path = billsPath
            case .debts:
                navigationCoordinator.path = debtsPath
            case .profile:
                navigationCoordinator.path = profilePath
            }
        }
    }

    /// Create destination views based on navigation destination
    @ViewBuilder
    private func destinationView(for destination: NavigationDestination) -> some View {
        switch destination {
        case .groupDetail(let group):
            GroupDetailView(group: group)
        case .billDetail(let bill):
            BillDetailView(bill: bill)
        case .createBill(let groupId):
            CreateBillView(groupId: groupId, onBillCreated: navigationCoordinator.onBillCreated)
        case .createBillWithReceipt(let groupId, let receiptData):
            CreateBillView(groupId: groupId, receiptData: receiptData, onBillCreated: navigationCoordinator.onBillCreated)
        case .editBill(let bill):
            CreateBillView(groupId: bill.groupId ?? "", editingBill: bill, onBillCreated: navigationCoordinator.onBillCreated)
        case .scanReceipt(let groupId):
            ReceiptScannerView(groupId: groupId)
        case .addMember(let groupId):
            AddMemberView(groupId: groupId)
        case .userProfile:
            UserProfileView()
        case .settings:
            SettingsView()
        }
    }
}

#Preview {
    ContentView()
        .environmentObject(AuthenticationManager())
        .environmentObject(NavigationCoordinator())
}
