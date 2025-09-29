//
//  Debt.swift
//  Bill Split App
//
//  Created by Adam Xu on 9/26/25.
//

import Foundation

/// Represents a debt between two users in a group
struct UserDebt: Codable, Identifiable, Hashable {
    let id = UUID()
    let debtorId: String
    let debtorName: String
    let creditorId: String
    let creditorName: String
    let amount: Double
    let lastUpdated: Date

    // Standard initializer
    init(debtorId: String, debtorName: String, creditorId: String, creditorName: String, amount: Double, lastUpdated: Date) {
        self.debtorId = debtorId
        self.debtorName = debtorName
        self.creditorId = creditorId
        self.creditorName = creditorName
        self.amount = amount
        self.lastUpdated = lastUpdated
    }

    enum CodingKeys: String, CodingKey {
        case debtorId = "debtor_id"
        case debtorName = "debtor_name"
        case creditorId = "creditor_id"
        case creditorName = "creditor_name"
        case amount
        case lastUpdated = "last_updated"
    }
    
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        
        debtorId = try container.decode(String.self, forKey: .debtorId)
        debtorName = try container.decode(String.self, forKey: .debtorName)
        creditorId = try container.decode(String.self, forKey: .creditorId)
        creditorName = try container.decode(String.self, forKey: .creditorName)
        amount = try container.decode(Double.self, forKey: .amount)
        
        // Parse ISO date string
        let lastUpdatedString = try container.decode(String.self, forKey: .lastUpdated)
        let formatter = ISO8601DateFormatter()
        lastUpdated = formatter.date(from: lastUpdatedString) ?? Date()
    }
    
    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        
        try container.encode(debtorId, forKey: .debtorId)
        try container.encode(debtorName, forKey: .debtorName)
        try container.encode(creditorId, forKey: .creditorId)
        try container.encode(creditorName, forKey: .creditorName)
        try container.encode(amount, forKey: .amount)
        
        let formatter = ISO8601DateFormatter()
        try container.encode(formatter.string(from: lastUpdated), forKey: .lastUpdated)
    }
    
    /// Computed property for display amount
    var displayAmount: String {
        String(format: "$%.2f", amount)
    }
    
    /// Computed property for debt description
    var debtDescription: String {
        "\(debtorName) owes \(creditorName) \(displayAmount)"
    }
}

/// Summary of debts for a user in a group
struct DebtSummary: Identifiable {
    let id = UUID()
    let userId: String
    let userName: String
    let totalOwed: Double // Amount this user owes to others
    let totalOwedTo: Double // Amount others owe to this user
    let netBalance: Double // Positive means others owe you, negative means you owe others
    
    init(userId: String, userName: String, debts: [UserDebt]) {
        self.userId = userId
        self.userName = userName
        
        // Calculate total owed by this user
        self.totalOwed = debts
            .filter { $0.debtorId == userId }
            .reduce(0) { $0 + $1.amount }
        
        // Calculate total owed to this user
        self.totalOwedTo = debts
            .filter { $0.creditorId == userId }
            .reduce(0) { $0 + $1.amount }
        
        // Calculate net balance
        self.netBalance = totalOwedTo - totalOwed
    }
    
    /// Computed property for display total owed
    var displayTotalOwed: String {
        String(format: "$%.2f", totalOwed)
    }
    
    /// Computed property for display total owed to
    var displayTotalOwedTo: String {
        String(format: "$%.2f", totalOwedTo)
    }
    
    /// Computed property for display net balance
    var displayNetBalance: String {
        let prefix = netBalance >= 0 ? "+" : ""
        return "\(prefix)\(String(format: "%.2f", netBalance))"
    }
    
    /// Whether this user has a positive balance (others owe them)
    var hasPositiveBalance: Bool {
        netBalance > 0
    }
    
    /// Whether this user has a negative balance (they owe others)
    var hasNegativeBalance: Bool {
        netBalance < 0
    }
    
    /// Whether this user is settled up (no debts either way)
    var isSettled: Bool {
        abs(netBalance) < 0.01 // Account for floating point precision
    }
}

// MARK: - Mock Data for Previews
extension UserDebt {
    static let mockDebts = [
        UserDebt(
            debtorId: "1",
            debtorName: "Alice Johnson",
            creditorId: "2",
            creditorName: "Bob Smith",
            amount: 25.50,
            lastUpdated: Date()
        ),
        UserDebt(
            debtorId: "3",
            debtorName: "Charlie Brown",
            creditorId: "1",
            creditorName: "Alice Johnson",
            amount: 15.75,
            lastUpdated: Calendar.current.date(byAdding: .hour, value: -2, to: Date()) ?? Date()
        ),
        UserDebt(
            debtorId: "2",
            debtorName: "Bob Smith",
            creditorId: "3",
            creditorName: "Charlie Brown",
            amount: 42.00,
            lastUpdated: Calendar.current.date(byAdding: .day, value: -1, to: Date()) ?? Date()
        )
    ]
}

extension DebtSummary {
    static let mockSummaries = [
        DebtSummary(userId: "1", userName: "Alice Johnson", debts: UserDebt.mockDebts),
        DebtSummary(userId: "2", userName: "Bob Smith", debts: UserDebt.mockDebts),
        DebtSummary(userId: "3", userName: "Charlie Brown", debts: UserDebt.mockDebts)
    ]
}
