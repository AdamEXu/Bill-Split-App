//
//  BillsViewModel.swift
//  Bill Split App
//
//  Created by Adam Xu on 9/26/25.
//

import Foundation
import SwiftUI
import Combine

/// ViewModel for managing bills within a group
@MainActor
class BillsViewModel: ObservableObject {
    @Published var bills: [Bill] = []
    @Published var isLoading = false
    @Published var errorMessage: String?
    
    private let groupId: String
    private let apiClient = APIClient.shared
    
    init(groupId: String) {
        self.groupId = groupId
        // Don't automatically load bills - let the view trigger loading
    }
    
    /// Load all bills for the group
    func loadBills() async {
        isLoading = true
        errorMessage = nil
        
        do {
            bills = try await apiClient.getBills(groupId: groupId)
        } catch {
            errorMessage = error.localizedDescription
        }
        
        isLoading = false
    }
    
    /// Refresh bills (for pull-to-refresh)
    func refresh() async {
        await loadBills()
    }
    
    /// Create a new bill
    func createBill(_ request: CreateBillRequest) async -> Bool {
        isLoading = true
        errorMessage = nil

        defer {
            isLoading = false
        }

        do {
            let newBill = try await apiClient.createBill(groupId: groupId, request: request)

            // Add the new bill to the beginning of the list
            bills.insert(newBill, at: 0)
            return true
        } catch {
            errorMessage = error.localizedDescription
            return false
        }
    }
    
    /// Get bills filtered by payment status
    func bills(paidStatus: Bool?) -> [Bill] {
        guard let paidStatus = paidStatus else { return bills }
        
        return bills.filter { bill in
            if paidStatus {
                return bill.isFullyPaid
            } else {
                return !bill.isFullyPaid
            }
        }
    }
    
    /// Get total amount across all bills
    var totalAmount: Double {
        bills.reduce(0) { $0 + $1.totalAmount }
    }
    
    /// Get total paid amount across all bills
    var totalPaidAmount: Double {
        bills.reduce(0) { $0 + $1.totalPaid }
    }
    
    /// Get remaining amount to be paid
    var remainingAmount: Double {
        totalAmount - totalPaidAmount
    }
    
    /// Clear any error messages
    func clearError() {
        errorMessage = nil
    }
}

/// ViewModel for bill details and payment operations
@MainActor
class BillDetailViewModel: ObservableObject {
    @Published var bill: Bill
    @Published var isLoading = false
    @Published var errorMessage: String?
    @Published var successMessage: String?
    
    private let apiClient = APIClient.shared
    
    init(bill: Bill) {
        self.bill = bill
        // Don't automatically load bill details - let the view trigger loading
    }
    
    /// Load detailed bill information
    func loadBillDetails() async {
        isLoading = true
        errorMessage = nil
        
        do {
            bill = try await apiClient.getBill(id: bill.id)
        } catch {
            errorMessage = error.localizedDescription
        }
        
        isLoading = false
    }
    
    /// Mark bill as paid for current user
    func markAsPaid() async -> Bool {
        isLoading = true
        errorMessage = nil
        successMessage = nil

        defer {
            isLoading = false
        }

        do {
            let response = try await apiClient.markBillPaid(billId: bill.id)

            if response.success == true {
                successMessage = response.message ?? "Marked as paid"
                // Reload bill details to get updated payment status
                await loadBillDetails()
                return true
            } else {
                errorMessage = response.error ?? "Failed to mark as paid"
                return false
            }
        } catch {
            errorMessage = error.localizedDescription
            return false
        }
    }
    
    /// Get current user's participation in this bill
    var currentUserParticipation: BillParticipant? {
        guard let currentUser = apiClient.currentUser,
              let participants = bill.participants else { return nil }
        
        return participants.first { $0.user.id == currentUser.id }
    }
    
    /// Check if current user can mark as paid
    var canMarkAsPaid: Bool {
        guard let participation = currentUserParticipation else { return false }
        return !participation.paid
    }
    
    /// Get paid participants
    var paidParticipants: [BillParticipant] {
        bill.participants?.filter { $0.paid } ?? []
    }
    
    /// Get unpaid participants
    var unpaidParticipants: [BillParticipant] {
        bill.participants?.filter { !$0.paid } ?? []
    }
    
    /// Clear any messages
    func clearMessages() {
        errorMessage = nil
        successMessage = nil
    }
}
