//
//  GroupDetailViewModel.swift
//  Bill Split App
//
//  Created by Adam Xu on 9/26/25.
//

import Foundation
import SwiftUI
import Combine

/// ViewModel for managing a specific group's details and operations
@MainActor
class GroupDetailViewModel: ObservableObject {
    @Published var group: Group
    @Published var bills: [Bill] = []
    @Published var debts: [UserDebt] = []
    @Published var isLoading = false
    @Published var errorMessage: String?

    private var hasLoadedDetails = false
    @Published var showingAddMember = false
    @Published var showingCreateBill = false
    
    private let apiClient = APIClient.shared
    
    init(group: Group) {
        self.group = group
        // Don't automatically load data - let the view trigger loading
    }
    

    
    /// Load detailed group information
    func loadGroupDetails() async {
        // Prevent duplicate loading
        guard !isLoading && !hasLoadedDetails else {
            print("👥 GroupDetailViewModel: Skipping duplicate load request")
            return
        }

        print("👥 GroupDetailViewModel: Loading details for group \(group.id)")
        isLoading = true
        defer { isLoading = false }

        do {
            // Load group details, bills, and debts concurrently
            async let updatedGroup = apiClient.getGroup(id: group.id)
            async let groupBills = apiClient.getBills(groupId: group.id)
            async let groupDebts = apiClient.getGroupDebts(groupId: group.id)

            let (newGroup, newBills) = try await (updatedGroup, groupBills)
            group = newGroup
            bills = newBills

            // Handle debts separately since it might fail with 500 error
            do {
                debts = try await groupDebts
            } catch {
                print("👥 GroupDetailViewModel: Failed to load debts (server error): \(error)")
                // Don't set errorMessage for debts failure, just log it
            }

            hasLoadedDetails = true
            print("👥 GroupDetailViewModel: Successfully loaded group details")
        } catch let netErr as NetworkError {
            if netErr == .cancelled {
                print("ℹ️ GroupDetailViewModel: Load cancelled by view lifecycle")
                return
            }
            print("👥 GroupDetailViewModel: Failed to load group details: \(netErr)")
            errorMessage = netErr.errorDescription
        } catch is CancellationError {
            print("ℹ️ GroupDetailViewModel: Load cancelled")
            return
        } catch {
            print("👥 GroupDetailViewModel: Failed to load group details: \(error)")
            errorMessage = error.localizedDescription
        }
    }

    /// Force reload group details (for refresh)
    func refreshGroupDetails() async {
        hasLoadedDetails = false
        await loadGroupDetails()
    }
    
    /// Refresh all group data
    func refresh() async {
        await refreshGroupDetails()
    }
    
    /// Add a member to the group
    func addMember(email: String) async -> Bool {
        guard !email.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            errorMessage = "Email cannot be empty"
            return false
        }
        
        isLoading = true
        errorMessage = nil

        defer {
            isLoading = false
        }

        do {
            let request = AddMemberRequest(email: email.trimmingCharacters(in: .whitespacesAndNewlines))
            let response = try await apiClient.addMemberToGroup(groupId: group.id, request: request)

            if response.success == true {
                // Reload group details to get updated member list
                await refreshGroupDetails()
                showingAddMember = false
                return true
            } else {
                errorMessage = response.error ?? "Failed to add member"
                return false
            }
        } catch {
            errorMessage = error.localizedDescription
            return false
        }
    }
    
    /// Get debt summaries for all members
    var debtSummaries: [DebtSummary] {
        guard let members = group.members else { return [] }
        
        return members.map { member in
            DebtSummary(userId: member.id, userName: member.name, debts: debts)
        }
    }
    
    /// Get total amount owed in the group
    var totalGroupDebt: Double {
        debts.reduce(0) { $0 + $1.amount }
    }
    
    /// Get recent bills (last 5)
    var recentBills: [Bill] {
        Array(bills.prefix(5))
    }
    
    /// Clear any error messages
    func clearError() {
        errorMessage = nil
    }
    
    /// Show add member sheet
    func showAddMember() {
        showingAddMember = true
    }
    
    /// Hide add member sheet
    func hideAddMember() {
        showingAddMember = false
    }
    
    /// Show create bill sheet
    func showCreateBill() {
        showingCreateBill = true
    }

    /// Hide create bill sheet
    func hideCreateBill() {
        showingCreateBill = false
    }

    /// Show scan receipt flow
    func showScanReceipt() {
        // Navigate to receipt scanner
        // This will be handled by the navigation coordinator
    }
}

/// ViewModel for adding a member to a group
@MainActor
class AddMemberViewModel: ObservableObject {
    @Published var email = ""
    @Published var isLoading = false
    @Published var errorMessage: String?

    private let groupId: String
    private let apiClient = APIClient.shared

    init(groupId: String) {
        self.groupId = groupId
    }

    /// Validate email format
    var isValidEmail: Bool {
        let trimmedEmail = email.trimmingCharacters(in: .whitespacesAndNewlines)
        let emailRegex = #"^[A-Z0-9a-z._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}$"#
        return NSPredicate(format: "SELF MATCHES %@", emailRegex).evaluate(with: trimmedEmail)
    }

    /// Check if form is valid for submission
    var isValid: Bool {
        let trimmedEmail = email.trimmingCharacters(in: .whitespacesAndNewlines)
        return !trimmedEmail.isEmpty && isValidEmail
    }

    /// Add the member to the group
    func addMember() async -> Bool {
        guard isValid else {
            errorMessage = "Please enter a valid email address"
            return false
        }

        isLoading = true
        errorMessage = nil

        defer {
            isLoading = false
        }

        do {
            let trimmedEmail = email.trimmingCharacters(in: .whitespacesAndNewlines)
            let request = AddMemberRequest(email: trimmedEmail)
            let response = try await apiClient.addMemberToGroup(groupId: groupId, request: request)

            if response.success == true {
                // Success - reset form
                email = ""
                print("✅ AddMemberViewModel: Successfully added member")
                return true
            } else {
                errorMessage = response.error ?? "Failed to add member"
                print("❌ AddMemberViewModel: API returned error: \(response.error ?? "Unknown error")")
                return false
            }
        } catch {
            print("❌ AddMemberViewModel: Failed to add member: \(error)")
            errorMessage = error.localizedDescription
            return false
        }
    }

    /// Clear any error messages
    func clearError() {
        errorMessage = nil
    }
}
