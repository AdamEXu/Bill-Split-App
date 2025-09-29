//
//  BillDetailView.swift
//  Bill Split App
//
//  Created by Augment Agent on 9/27/25.
//

import SwiftUI

struct BillDetailView: View {
    let bill: Bill
    @StateObject private var viewModel: BillDetailViewModel
    @EnvironmentObject var navigationCoordinator: NavigationCoordinator
    @EnvironmentObject var authManager: AuthenticationManager
    
    init(bill: Bill) {
        self.bill = bill
        _viewModel = StateObject(wrappedValue: BillDetailViewModel(bill: bill))
    }
    
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                header
                participantsSection
                if let items = viewModel.bill.items, !items.isEmpty {
                    itemsSection(items)
                }
                Spacer(minLength: 12)
            }
            .padding()
        }
        .navigationTitle(viewModel.bill.title)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                HStack {
                    // Edit button
                    Button(action: {
                        navigationCoordinator.navigate(to: .editBill(viewModel.bill))
                    }) {
                        Text("Edit")
                    }

                    // Mark Paid button (if applicable)
                    if viewModel.canMarkAsPaid {
                        Button(action: { Task { _ = await viewModel.markAsPaid() } }) {
                            Text("Mark Paid")
                        }
                    }
                }
            }
        }
        .refreshable { await viewModel.loadBillDetails() }
        .task { await viewModel.loadBillDetails() }
        .alert("Success", isPresented: .constant(viewModel.successMessage != nil)) {
            Button("OK") { viewModel.clearMessages() }
        } message: {
            Text(viewModel.successMessage ?? "")
        }
        .alert("Error", isPresented: .constant(viewModel.errorMessage != nil)) {
            Button("OK") { viewModel.clearMessages() }
        } message: {
            Text(viewModel.errorMessage ?? "")
        }
    }
    
    private var header: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .firstTextBaseline) {
                // Use calculated total if there's a math error, otherwise use stored total
                let displayTotal = viewModel.bill.hasMathError ? viewModel.bill.calculatedTotal : viewModel.bill.totalAmount
                Text(String(format: "$%.2f", displayTotal))
                    .font(.system(size: 34, weight: .bold))
                Spacer()
                Label(viewModel.bill.splitMethod.displayName, systemImage: viewModel.bill.splitMethod.systemImage)
                    .font(.subheadline)
                    .foregroundColor(.secondary)
            }
            
            HStack(spacing: 16) {
                VStack(alignment: .leading) {
                    Text("Subtotal")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    Text(String(format: "$%.2f", viewModel.bill.subtotal))
                        .font(.subheadline)
                }
                VStack(alignment: .leading) {
                    Text("Tax")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    Text(String(format: "$%.2f", viewModel.bill.taxAmount))
                        .font(.subheadline)
                }
                VStack(alignment: .leading) {
                    Text("Tip")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    Text(String(format: "$%.2f", viewModel.bill.tipAmount))
                        .font(.subheadline)
                }
            }
            .padding(.top, 4)
            
            if let desc = viewModel.bill.description, !desc.isEmpty {
                Text(desc)
                    .font(.body)
                    .foregroundColor(.secondary)
                    .padding(.top, 2)
            }
        }
        .padding()
        .background(Color(.systemGray6))
        .cornerRadius(12)
    }
    
    private var participantsSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Participants")
                    .font(.headline)
                Spacer()
                if viewModel.canMarkAsPaid {
                    Button {
                        Task { _ = await viewModel.markAsPaid() }
                    } label: {
                        Label("Mark Me as Paid", systemImage: "checkmark.circle.fill")
                    }
                }
            }
            
            if let participants = viewModel.bill.participants, !participants.isEmpty {
                ForEach(participants) { p in
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(p.user.displayName)
                                .font(.subheadline)
                                .fontWeight(.medium)
                            Text(p.user.email)
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                        Spacer()
                        VStack(alignment: .trailing) {
                            Text(p.displayAmount)
                                .font(.subheadline)
                            Text(p.paid ? "Paid" : "Unpaid")
                                .font(.caption)
                                .foregroundColor(p.paid ? .green : .orange)
                        }
                    }
                    .padding()
                    .background(Color(.systemGray6))
                    .cornerRadius(10)
                }
            } else {
                Text("No participants on this bill")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                    .padding()
                    .frame(maxWidth: .infinity)
                    .background(Color(.systemGray6))
                    .cornerRadius(10)
            }
        }
    }
    
    private func itemsSection(_ items: [BillItem]) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Items")
                .font(.headline)
            ForEach(items) { item in
                HStack {
                    VStack(alignment: .leading) {
                        Text(item.name)
                            .font(.subheadline)
                        Text("x\(item.quantity)")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                    Spacer()
                    Text(item.displayTotal)
                        .font(.subheadline)
                }
                .padding()
                .background(Color(.systemGray6))
                .cornerRadius(10)
            }
        }
    }
}

