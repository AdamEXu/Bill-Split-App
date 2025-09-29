//
//  CreateGroupViewModel.swift
//  Bill Split App
//
//  Created by Adam Xu on 9/26/25.
//

import Foundation
import SwiftUI
import Combine

/// ViewModel for creating a new group
@MainActor
class CreateGroupViewModel: ObservableObject {
    @Published var name = ""
    @Published var description = ""
    @Published var isLoading = false
    @Published var errorMessage: String?
    
    private let groupsViewModel: GroupsViewModel
    private let apiClient = APIClient.shared
    
    init(groupsViewModel: GroupsViewModel) {
        self.groupsViewModel = groupsViewModel
    }
    
    /// Check if form is valid
    var isValid: Bool {
        !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }
    
    /// Create the group
    func createGroup() async -> Bool {
        guard isValid else {
            errorMessage = "Please enter a group name"
            return false
        }
        
        isLoading = true
        errorMessage = nil
        
        let request = CreateGroupRequest(
            name: name.trimmingCharacters(in: .whitespacesAndNewlines),
            description: description.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? nil : description.trimmingCharacters(in: .whitespacesAndNewlines)
        )
        
        defer {
            isLoading = false
        }

        do {
            let newGroup = try await apiClient.createGroup(request)

            // Add the new group to the groups list
            groupsViewModel.addGroup(newGroup)

            return true
        } catch {
            errorMessage = error.localizedDescription
            return false
        }
    }
    
    /// Clear error message
    func clearError() {
        errorMessage = nil
    }
}
