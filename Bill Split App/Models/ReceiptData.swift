//
//  ReceiptData.swift
//  Bill Split App
//
//  Created by Augment Agent on 9/27/25.
//

import Foundation

/// Represents a parsed receipt item from AI processing
struct ReceiptItem: Codable, Identifiable, Hashable {
    let id = UUID()
    let name: String
    let price: Double
    let quantity: Int
    
    enum CodingKeys: String, CodingKey {
        case name, price, quantity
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

/// Represents parsed receipt data from AI processing
struct ReceiptData: Codable, Hashable {
    let title: String
    let description: String
    let subtotal: Double
    let taxAmount: Double
    let tipAmount: Double
    let totalAmount: Double
    let items: [ReceiptItem]
    
    enum CodingKeys: String, CodingKey {
        case title, description, subtotal, items
        case taxAmount = "tax_amount"
        case tipAmount = "tip_amount"
        case totalAmount = "total_amount"
    }
}

/// Response from the AI receipt parsing API
struct ReceiptParseResponse: Codable {
    let success: Bool
    let data: ReceiptData?
    let error: String?
}

/// Extension to convert ReceiptData to CreateBillRequest
extension ReceiptData {
    func toCreateBillRequest(participants: [String]) -> CreateBillRequest {
        // Convert receipt items to bill items
        let billItems = items.map { receiptItem in
            CreateBillItemRequest(
                name: receiptItem.name,
                price: receiptItem.price,
                quantity: receiptItem.quantity,
                isShared: true, // Default to shared
                participants: participants // All participants by default
            )
        }
        
        return CreateBillRequest(
            title: title,
            description: description.isEmpty ? nil : description,
            subtotal: subtotal,
            taxAmount: taxAmount,
            tipAmount: tipAmount,
            splitMethod: items.isEmpty ? .equal : .itemized, // Use itemized if we have items
            participants: participants,
            items: billItems.isEmpty ? nil : billItems,
            customAmounts: nil,
            percentages: nil
        )
    }
}
