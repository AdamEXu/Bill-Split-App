//
//  AllBillsViewModel.swift
//  Bill Split App
//
//  Created by Adam Xu on 9/28/25.
//

import Foundation
import SwiftUI

/// ViewModel for managing all bills across all groups
@MainActor
class AllBillsViewModel: ObservableObject {
    @Published var bills: [BillSummary] = []
    @Published var isLoading = false
    @Published var errorMessage: String?
    @Published var selectedFilter: BillFilter = .all
    
    private let apiClient = APIClient.shared
    
    /// Filter options for bills
    enum BillFilter: String, CaseIterable {
        case all = "All"
        case unpaid = "Unpaid"
        case paid = "Paid"
        
        var systemImage: String {
            switch self {
            case .all:
                return "doc.text.fill"
            case .unpaid:
                return "exclamationmark.circle.fill"
            case .paid:
                return "checkmark.circle.fill"
            }
        }
    }
    
    /// Load all bills for the current user
    func loadBills() async {
        isLoading = true
        errorMessage = nil
        
        do {
            bills = try await apiClient.getAllBills()
        } catch {
            errorMessage = error.localizedDescription
        }
        
        isLoading = false
    }
    
    /// Refresh bills (for pull-to-refresh)
    func refresh() async {
        await loadBills()
    }
    
    /// Get filtered bills based on selected filter
    var filteredBills: [BillSummary] {
        switch selectedFilter {
        case .all:
            return bills
        case .unpaid:
            return bills.filter { !$0.userPaid }
        case .paid:
            return bills.filter { $0.userPaid }
        }
    }
    
    /// Get bills grouped by group
    var billsByGroup: [String: [BillSummary]] {
        Dictionary(grouping: filteredBills) { bill in
            bill.group?.name ?? "Unknown Group"
        }
    }
    
    /// Get total amount across all bills
    var totalAmount: Double {
        bills.reduce(0) { $0 + $1.totalAmount }
    }
    
    /// Get total amount owed by user
    var totalOwedAmount: Double {
        bills.reduce(0) { $0 + $1.userAmountOwed }
    }
    
    /// Get total paid amount by user
    var totalPaidAmount: Double {
        bills.filter { $0.userPaid }.reduce(0) { $0 + $1.userAmountOwed }
    }
    
    /// Get remaining amount to be paid by user
    var remainingAmount: Double {
        totalOwedAmount - totalPaidAmount
    }
    
    /// Get count of unpaid bills
    var unpaidBillsCount: Int {
        bills.filter { !$0.userPaid }.count
    }
    
    /// Get count of paid bills
    var paidBillsCount: Int {
        bills.filter { $0.userPaid }.count
    }
    
    /// Clear any error messages
    func clearError() {
        errorMessage = nil
    }
}
