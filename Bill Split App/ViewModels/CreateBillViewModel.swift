//
//  CreateBillViewModel.swift
//  Bill Split App
//
//  Created by Adam Xu on 9/26/25.
//

import Foundation
import SwiftUI
import Combine

/// Item for itemized bill splitting
struct BillItemInput: Identifiable {
    let id = UUID()
    var name = ""
    var price: Double = 0.0
    var quantity: Int = 1
    var isShared = false
    var assignedParticipants: Set<String> = [] // User IDs who ordered this item
}

/// ViewModel for creating bills with comprehensive split method support
@MainActor
class CreateBillViewModel: ObservableObject {
    // Basic bill info
    @Published var title = ""
    @Published var description = ""
    @Published var subtotal: Double = 0.0 {
        didSet {
            // Maintain tax and tip percentages when subtotal changes
            if oldValue > 0 {
                let taxPercentage = taxAmount / oldValue
                let tipPercentage = tipAmount / oldValue
                taxAmount = subtotal * taxPercentage
                tipAmount = subtotal * tipPercentage
            }
        }
    }
    @Published var taxAmount: Double = 0.0
    @Published var tipAmount: Double = 0.0
    
    // Split method and participants
    @Published var splitMethod: SplitMethod = .equal
    @Published var selectedParticipants: Set<String> = []
    @Published var availableMembers: [User] = []
    
    // Custom amounts (for custom split)
    @Published var customAmounts: [String: Double] = [:]
    
    // Percentages (for percentage split)
    @Published var percentages: [String: Double] = [:]
    
    // Items (for itemized split)
    @Published var items: [BillItemInput] = []
    
    // State
    @Published var isLoading = false
    @Published var errorMessage: String?
    
    private let groupId: String
    private let apiClient = APIClient.shared

    // Editing mode properties
    private let editingBill: Bill?
    var isEditingMode: Bool { editingBill != nil }

    init(groupId: String, receiptData: ReceiptData? = nil, editingBill: Bill? = nil) {
        self.groupId = groupId
        self.editingBill = editingBill

        // Pre-populate with existing bill data if editing
        if let bill = editingBill {
            self.title = bill.title
            self.description = bill.description ?? ""
            self.subtotal = bill.subtotal
            self.taxAmount = bill.taxAmount
            self.tipAmount = bill.tipAmount
            self.splitMethod = bill.splitMethod

            // Set selected participants from existing bill
            if let participants = bill.participants {
                self.selectedParticipants = Set(participants.map { $0.user.id })

                // Set custom amounts if using custom split
                if bill.splitMethod == .custom {
                    self.customAmounts = Dictionary(uniqueKeysWithValues:
                        participants.compactMap { participant in
                            if let customAmount = participant.customAmount {
                                return (participant.user.id, customAmount)
                            }
                            return nil
                        }
                    )
                }

                // Set percentages if using percentage split
                if bill.splitMethod == .percentage {
                    self.percentages = Dictionary(uniqueKeysWithValues:
                        participants.compactMap { participant in
                            if let percentage = participant.percentage {
                                return (participant.user.id, percentage)
                            }
                            return nil
                        }
                    )
                }
            }

            // Convert existing bill items to editable items
            if let billItems = bill.items {
                self.items = billItems.map { billItem in
                    var item = BillItemInput()
                    item.name = billItem.name
                    item.price = billItem.price
                    item.quantity = billItem.quantity
                    item.isShared = billItem.isShared
                    // Note: We don't have participant assignment data from the API
                    // so we'll default to all selected participants
                    item.assignedParticipants = billItem.isShared ? [] : selectedParticipants
                    return item
                }
            }
        }
        // Pre-populate with receipt data if provided (for new bills)
        else if let receiptData = receiptData {
            self.title = receiptData.title
            self.description = receiptData.description
            self.subtotal = receiptData.subtotal
            self.taxAmount = receiptData.taxAmount
            self.tipAmount = receiptData.tipAmount
            self.splitMethod = receiptData.items.isEmpty ? .equal : .itemized

            // Convert receipt items to bill items
            self.items = receiptData.items.map { receiptItem in
                var item = BillItemInput()
                item.name = receiptItem.name
                item.price = receiptItem.price
                item.quantity = receiptItem.quantity
                item.isShared = true
                return item
            }
        }
    }
    
    /// Computed total amount
    var totalAmount: Double {
        subtotal + taxAmount + tipAmount
    }
    
    /// Get selected participant members
    var selectedParticipantMembers: [User] {
        availableMembers.filter { selectedParticipants.contains($0.id) }
    }
    
    /// Validate form input
    var isValid: Bool {
        guard !title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return false }
        guard subtotal > 0 else { return false }
        guard !selectedParticipants.isEmpty else { return false }
        
        switch splitMethod {
        case .equal:
            return true
            
        case .custom:
            let customTotal = customAmounts.values.reduce(0, +)
            return abs(totalAmount - customTotal) < 0.01
            
        case .percentage:
            let totalPercentage = percentages.values.reduce(0, +)
            return abs(100.0 - totalPercentage) < 0.01
            
        case .itemized:
            return !items.isEmpty && items.allSatisfy { !$0.name.isEmpty && $0.price > 0 }
        }
    }
    
    /// Load group members
    func loadGroupMembers() async {
        isLoading = true
        errorMessage = nil
        
        do {
            let group = try await apiClient.getGroup(id: groupId)
            availableMembers = group.members ?? []
        } catch {
            errorMessage = error.localizedDescription
        }
        
        isLoading = false
    }
    
    /// Toggle participant selection
    func toggleParticipant(_ userId: String) {
        if selectedParticipants.contains(userId) {
            selectedParticipants.remove(userId)
            customAmounts.removeValue(forKey: userId)
            percentages.removeValue(forKey: userId)
        } else {
            selectedParticipants.insert(userId)
            
            // Initialize default values
            if splitMethod == .custom {
                customAmounts[userId] = 0.0
            } else if splitMethod == .percentage {
                percentages[userId] = 0.0
            }
        }
    }
    
    /// Add a new item for itemized splitting
    func addItem() {
        var newItem = BillItemInput()
        // Start with everyone assigned by default (better UX)
        newItem.assignedParticipants = Set(selectedParticipants)
        newItem.isShared = false // Individual assignment, not shared
        items.append(newItem)
    }
    
    /// Remove an item
    func removeItem(at index: Int) {
        guard index < items.count else { return }
        items.remove(at: index)
    }

    /// Toggle participant assignment for an item
    func toggleItemParticipant(_ participantId: String, for itemIndex: Int) {
        guard itemIndex < items.count else { return }

        if items[itemIndex].assignedParticipants.contains(participantId) {
            items[itemIndex].assignedParticipants.remove(participantId)
        } else {
            items[itemIndex].assignedParticipants.insert(participantId)
        }

        // If no participants are assigned, make it shared
        if items[itemIndex].assignedParticipants.isEmpty {
            items[itemIndex].isShared = true
        } else {
            items[itemIndex].isShared = false
        }
    }

    /// Toggle all participants for an item (select all or deselect all)
    func toggleAllParticipants(for itemIndex: Int) {
        guard itemIndex < items.count else { return }

        let allSelected = items[itemIndex].assignedParticipants.count == selectedParticipants.count

        if allSelected {
            // Deselect all
            items[itemIndex].assignedParticipants.removeAll()
            items[itemIndex].isShared = true
        } else {
            // Select all
            items[itemIndex].assignedParticipants = Set(selectedParticipants)
            items[itemIndex].isShared = false
        }
    }

    /// Get assigned participants for an item
    func getAssignedParticipants(for itemIndex: Int) -> [User] {
        guard itemIndex < items.count else { return [] }
        let item = items[itemIndex]

        if item.isShared {
            return selectedParticipantMembers
        } else {
            return availableMembers.filter { item.assignedParticipants.contains($0.id) }
        }
    }
    
    /// Create or update the bill
    func createBill() async -> Bool {
        let actionName = isEditingMode ? "update" : "creation"
        print("💰 CreateBillViewModel: Starting bill \(actionName)")
        guard isValid else {
            print("💰 CreateBillViewModel: Validation failed")
            errorMessage = "Please fill in all required fields correctly"
            return false
        }

        isLoading = true
        errorMessage = nil

        defer {
            isLoading = false
        }

        do {
            let request = buildCreateBillRequest()
            print("💰 CreateBillViewModel: Built request: \(request)")

            if let editingBill = editingBill {
                // Update existing bill
                let _ = try await apiClient.updateBill(billId: editingBill.id, request: request)
                print("💰 CreateBillViewModel: Successfully updated bill")
            } else {
                // Create new bill
                let _ = try await apiClient.createBill(groupId: groupId, request: request)
                print("💰 CreateBillViewModel: Successfully created bill")
            }
            return true
        } catch {
            print("💰 CreateBillViewModel: Failed to \(actionName) bill: \(error)")
            errorMessage = error.localizedDescription
            return false
        }
    }
    
    /// Build the create bill request based on current form state
    private func buildCreateBillRequest() -> CreateBillRequest {
        var itemRequests: [CreateBillItemRequest]? = nil
        var customAmountsDict: [String: Double]? = nil
        var percentagesDict: [String: Double]? = nil
        
        switch splitMethod {
        case .itemized:
            itemRequests = items.map { item in
                CreateBillItemRequest(
                    name: item.name,
                    price: item.price,
                    quantity: item.quantity,
                    isShared: item.isShared,
                    participants: item.isShared ? Array(selectedParticipants) : Array(item.assignedParticipants)
                )
            }
            
        case .custom:
            customAmountsDict = customAmounts
            
        case .percentage:
            percentagesDict = percentages
            
        case .equal:
            break // No additional data needed
        }
        
        return CreateBillRequest(
            title: title.trimmingCharacters(in: .whitespacesAndNewlines),
            description: description.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? nil : description.trimmingCharacters(in: .whitespacesAndNewlines),
            subtotal: subtotal,
            taxAmount: taxAmount,
            tipAmount: tipAmount,
            splitMethod: splitMethod,
            participants: Array(selectedParticipants),
            items: itemRequests,
            customAmounts: customAmountsDict,
            percentages: percentagesDict
        )
    }
    
    /// Clear error message
    func clearError() {
        errorMessage = nil
    }
}

// MARK: - Split Method Change Handling
extension CreateBillViewModel {
    /// Handle split method changes
    func splitMethodChanged() {
        // Reset method-specific data when split method changes
        customAmounts.removeAll()
        percentages.removeAll()
        
        // Initialize default values for selected participants
        switch splitMethod {
        case .custom:
            for participantId in selectedParticipants {
                customAmounts[participantId] = 0.0
            }
            
        case .percentage:
            let defaultPercentage = selectedParticipants.isEmpty ? 0.0 : 100.0 / Double(selectedParticipants.count)
            for participantId in selectedParticipants {
                percentages[participantId] = defaultPercentage
            }
            
        case .itemized:
            if items.isEmpty {
                addItem()
            }
            
        case .equal:
            break
        }
    }
}
