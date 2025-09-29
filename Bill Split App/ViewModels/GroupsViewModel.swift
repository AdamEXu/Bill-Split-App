//
//  GroupsViewModel.swift
//  Bill Split App
//
//  Created by Adam Xu on 9/26/25.
//

import Foundation
import SwiftUI
import Combine

/// ViewModel for managing groups list and operations
@MainActor
class GroupsViewModel: ObservableObject {
    @Published var groups: [Group] = []
    @Published var isLoading = false
    @Published var errorMessage: String?
    @Published var showingCreateGroup = false

    private var hasLoadedGroups = false
    
    private let apiClient = APIClient.shared
    
    init() {
        // Don't automatically load groups - let the view trigger loading
    }
    
    /// Load all groups for the current user
    func loadGroups() async {
        // Prevent duplicate loading
        guard !isLoading && !hasLoadedGroups else {
            print("🏠 GroupsViewModel: Skipping duplicate load request")
            return
        }

        print("🏠 GroupsViewModel: Starting to load groups")
        isLoading = true
        errorMessage = nil

        do {
            let fetchedGroups = try await apiClient.getGroups()
            groups = fetchedGroups
            hasLoadedGroups = true
            print("🏠 GroupsViewModel: Successfully loaded \(fetchedGroups.count) groups")
        } catch {
            print("🏠 GroupsViewModel: Failed to load groups: \(error)")
            errorMessage = error.localizedDescription
        }

        isLoading = false
    }

    /// Force reload groups (for refresh)
    func refreshGroups() async {
        hasLoadedGroups = false
        await loadGroups()
    }
    
    /// Refresh groups (for pull-to-refresh)
    func refresh() async {
        await loadGroups()
    }
    
    /// Create a new group
    func createGroup(name: String, description: String?) async -> Bool {
        guard !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            errorMessage = "Group name cannot be empty"
            return false
        }
        
        isLoading = true
        errorMessage = nil

        defer {
            isLoading = false
        }

        do {
            let request = CreateGroupRequest(name: name, description: description)
            let newGroup = try await apiClient.createGroup(request)

            // Add the new group to the beginning of the list
            groups.insert(newGroup, at: 0)
            showingCreateGroup = false
            return true
        } catch {
            errorMessage = error.localizedDescription
            return false
        }
    }
    
    /// Clear any error messages
    func clearError() {
        errorMessage = nil
    }
    
    /// Show create group sheet
    func showCreateGroup() {
        showingCreateGroup = true
    }
    
    /// Hide create group sheet
    func hideCreateGroup() {
        showingCreateGroup = false
    }

    /// Add a new group to the list
    func addGroup(_ group: Group) {
        groups.insert(group, at: 0)
    }
}


