//
//  Bill.swift
//  Bill Split App
//
//  Created by Adam Xu on 9/26/25.
//

import Foundation
import SwiftUI

/// Represents different methods for splitting a bill
enum SplitMethod: String, Codable, CaseIterable {
    case equal = "equal"
    case itemized = "itemized"
    case percentage = "percentage"
    case custom = "custom"
    
    var displayName: String {
        switch self {
        case .equal:
            return "Split Equally"
        case .itemized:
            return "By Items"
        case .percentage:
            return "By Percentage"
        case .custom:
            return "Custom Amounts"
        }
    }
    
    var description: String {
        switch self {
        case .equal:
            return "Split the total amount equally among all participants"
        case .itemized:
            return "Split based on individual items ordered"
        case .percentage:
            return "Split based on custom percentages"
        case .custom:
            return "Specify custom amounts for each person"
        }
    }

    var systemImage: String {
        switch self {
        case .equal:
            return "equal.circle.fill"
        case .itemized:
            return "list.bullet.circle.fill"
        case .percentage:
            return "percent"
        case .custom:
            return "slider.horizontal.3"
        }
    }
}

/// Represents a bill in the system
struct Bill: Codable, Identifiable, Hashable {
    let id: String
    var groupId: String?
    let title: String
    let description: String?
    let subtotal: Double
    let taxAmount: Double
    let tipAmount: Double
    let totalAmount: Double
    let splitMethod: SplitMethod
    let createdAt: Date
    let participants: [BillParticipant]?
    let items: [BillItem]?

    // Standard initializer
    init(id: String, groupId: String, title: String, description: String? = nil,
         subtotal: Double, taxAmount: Double, tipAmount: Double, totalAmount: Double,
         splitMethod: SplitMethod, createdAt: Date, participants: [BillParticipant]? = nil, items: [BillItem]? = nil) {
        self.id = id
        self.groupId = groupId
        self.title = title
        self.description = description
        self.subtotal = subtotal
        self.taxAmount = taxAmount
        self.tipAmount = tipAmount
        self.totalAmount = totalAmount
        self.splitMethod = splitMethod
        self.createdAt = createdAt
        self.participants = participants
        self.items = items
    }

    enum CodingKeys: String, CodingKey {
        case id
        case title
        case description
        case subtotal
        case taxAmount = "tax_amount"
        case tipAmount = "tip_amount"
        case totalAmount = "total_amount"
        case splitMethod = "split_method"
        case createdAt = "created_at"
        case participants
        case items
    }

    /// Custom decoder to handle missing group_id field
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)

        id = try container.decode(String.self, forKey: .id)
        title = try container.decode(String.self, forKey: .title)
        description = try container.decodeIfPresent(String.self, forKey: .description) ?? ""
        subtotal = try container.decode(Double.self, forKey: .subtotal)
        taxAmount = try container.decode(Double.self, forKey: .taxAmount)
        tipAmount = try container.decode(Double.self, forKey: .tipAmount)
        totalAmount = try container.decode(Double.self, forKey: .totalAmount)
        splitMethod = try container.decode(SplitMethod.self, forKey: .splitMethod)
        participants = try container.decodeIfPresent([BillParticipant].self, forKey: .participants) ?? []
        items = try container.decodeIfPresent([BillItem].self, forKey: .items) ?? []

        // Parse ISO date string
        let createdAtString = try container.decode(String.self, forKey: .createdAt)
        let formatter = ISO8601DateFormatter()
        createdAt = formatter.date(from: createdAtString) ?? Date()

        // group_id is not included in API response, will be set manually
        groupId = nil
    }

    /// Set the group ID after decoding (since API doesn't include it in response)
    mutating func setGroupId(_ groupId: String) {
        self.groupId = groupId
    }
    
    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        
        try container.encode(id, forKey: .id)
        try container.encode(title, forKey: .title)
        try container.encodeIfPresent(description, forKey: .description)
        try container.encode(subtotal, forKey: .subtotal)
        try container.encode(taxAmount, forKey: .taxAmount)
        try container.encode(tipAmount, forKey: .tipAmount)
        try container.encode(totalAmount, forKey: .totalAmount)
        try container.encode(splitMethod, forKey: .splitMethod)
        try container.encodeIfPresent(participants, forKey: .participants)
        try container.encodeIfPresent(items, forKey: .items)
        
        let formatter = ISO8601DateFormatter()
        try container.encode(formatter.string(from: createdAt), forKey: .createdAt)
    }
    
    /// Computed property for participant count
    var participantCount: Int {
        participants?.count ?? 0
    }
    
    /// Computed property for display description
    var displayDescription: String {
        description?.isEmpty == false ? description! : "No description"
    }
    
    /// Check if all participants have paid
    var isFullyPaid: Bool {
        guard let participants = participants, !participants.isEmpty else { return false }
        return participants.allSatisfy { $0.paid }
    }
    
    /// Get total amount paid so far
    var totalPaid: Double {
        participants?.filter { $0.paid }.reduce(0) { $0 + $1.amountOwed } ?? 0
    }
    
    /// Get remaining amount to be paid
    var remainingAmount: Double {
        totalAmount - totalPaid
    }

    /// Calculate the expected total from components (for validation)
    var calculatedTotal: Double {
        subtotal + taxAmount + tipAmount
    }

    /// Check if the stored total matches the calculated total (within rounding tolerance)
    var hasMathError: Bool {
        abs(totalAmount - calculatedTotal) > 0.005 // 0.5 cent tolerance
    }
}

/// Represents a participant in a bill
struct BillParticipant: Codable, Identifiable, Hashable {
    let id = UUID()
    let user: User
    let amountOwed: Double
    let customAmount: Double?
    let percentage: Double?
    let paid: Bool

    enum CodingKeys: String, CodingKey {
        case user
        case amountOwed = "amount_owed"
        case customAmount = "custom_amount"
        case percentage
        case paid
    }

    /// Computed property for display amount
    var displayAmount: String {
        String(format: "$%.2f", amountOwed)
    }
}

/// Represents an item in a bill (for itemized splitting)
struct BillItem: Codable, Identifiable, Hashable {
    let id: String
    let name: String
    let price: Double
    let quantity: Int
    let isShared: Bool

    enum CodingKeys: String, CodingKey {
        case id
        case name
        case price
        case quantity
        case isShared = "is_shared"
    }

    /// Computed property for total price (price * quantity)
    var totalPrice: Double {
        price * Double(quantity)
    }

    /// Computed property for display price
    var displayPrice: String {
        String(format: "$%.2f", price)
    }

    /// Computed property for display total
    var displayTotal: String {
        String(format: "$%.2f", totalPrice)
    }
}

/// Represents a bill summary for the all bills view
struct BillSummary: Codable, Identifiable, Hashable {
    let id: String
    let title: String
    let description: String?
    let totalAmount: Double
    let createdAt: Date
    let splitMethod: SplitMethod
    let group: GroupSummary?
    let userAmountOwed: Double
    let userPaid: Bool

    enum CodingKeys: String, CodingKey {
        case id
        case title
        case description
        case totalAmount = "total_amount"
        case createdAt = "created_at"
        case splitMethod = "split_method"
        case group
        case userAmountOwed = "user_amount_owed"
        case userPaid = "user_paid"
    }

    /// Computed property for display amount
    var displayTotalAmount: String {
        String(format: "$%.2f", totalAmount)
    }

    /// Computed property for display user amount
    var displayUserAmount: String {
        String(format: "$%.2f", userAmountOwed)
    }

    /// Computed property for payment status text
    var paymentStatusText: String {
        userPaid ? "Paid" : "Unpaid"
    }

    /// Computed property for payment status color
    var paymentStatusColor: Color {
        userPaid ? .green : .orange
    }
}

/// Represents a group summary for bill listings
struct GroupSummary: Codable, Hashable {
    let id: String
    let name: String
}

/// Request model for creating a new bill
struct CreateBillRequest: Codable {
    let title: String
    let description: String?
    let subtotal: Double
    let taxAmount: Double
    let tipAmount: Double
    let splitMethod: SplitMethod
    let participants: [String] // User IDs
    let items: [CreateBillItemRequest]?
    let customAmounts: [String: Double]? // User ID -> Amount
    let percentages: [String: Double]? // User ID -> Percentage

    enum CodingKeys: String, CodingKey {
        case title
        case description
        case subtotal
        case taxAmount = "tax_amount"
        case tipAmount = "tip_amount"
        case splitMethod = "split_method"
        case participants
        case items
        case customAmounts = "custom_amounts"
        case percentages
    }
}

/// Request model for creating a bill item
struct CreateBillItemRequest: Codable {
    let name: String
    let price: Double
    let quantity: Int
    let isShared: Bool
    let participants: [String]? // User IDs who ordered this item

    enum CodingKeys: String, CodingKey {
        case name
        case price
        case quantity
        case isShared = "is_shared"
        case participants
    }
}

// MARK: - Mock Data for Previews
extension Bill {
    static let mockBill = Bill(
        id: "bill-123",
        groupId: "group-123",
        title: "Dinner at Italian Restaurant",
        description: "Team dinner after project completion",
        subtotal: 120.00,
        taxAmount: 12.00,
        tipAmount: 18.00,
        totalAmount: 150.00,
        splitMethod: .equal,
        createdAt: Date(),
        participants: [
            BillParticipant(user: User.mockUsers[0], amountOwed: 50.00, customAmount: nil, percentage: nil, paid: true),
            BillParticipant(user: User.mockUsers[1], amountOwed: 50.00, customAmount: nil, percentage: nil, paid: false),
            BillParticipant(user: User.mockUsers[2], amountOwed: 50.00, customAmount: nil, percentage: nil, paid: false)
        ],
        items: nil
    )

    static let mockBills = [
        mockBill,
        Bill(
            id: "bill-456",
            groupId: "group-123",
            title: "Grocery Shopping",
            description: nil,
            subtotal: 85.50,
            taxAmount: 7.25,
            tipAmount: 0.00,
            totalAmount: 92.75,
            splitMethod: .itemized,
            createdAt: Calendar.current.date(byAdding: .day, value: -2, to: Date()) ?? Date(),
            participants: nil,
            items: [
                BillItem(id: "item-1", name: "Milk", price: 4.50, quantity: 2, isShared: true),
                BillItem(id: "item-2", name: "Bread", price: 3.25, quantity: 1, isShared: false)
            ]
        )
    ]
}
