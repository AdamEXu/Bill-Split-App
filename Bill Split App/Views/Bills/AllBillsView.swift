//
//  AllBillsView.swift
//  Bill Split App
//
//  Created by Adam Xu on 9/28/25.
//

import SwiftUI

/// View displaying all bills across all groups for the current user
struct AllBillsView: View {
    @StateObject private var viewModel = AllBillsViewModel()
    @EnvironmentObject var navigationCoordinator: NavigationCoordinator
    
    var body: some View {
        NavigationView {
            VStack(spacing: 0) {
                // Summary Header
                if !viewModel.bills.isEmpty {
                    summaryHeader
                        .padding()
                        .background(Color(.systemGray6))
                }
                
                // Filter Picker
                filterPicker
                    .padding(.horizontal)
                    .padding(.top, 8)
                
                // Bills List
                if viewModel.isLoading {
                    loadingView
                } else if viewModel.filteredBills.isEmpty {
                    emptyStateView
                } else {
                    billsList
                }
            }
            .navigationTitle("Bills")
            .refreshable {
                await viewModel.refresh()
            }
            .task {
                await viewModel.loadBills()
            }
            .alert("Error", isPresented: .constant(viewModel.errorMessage != nil)) {
                Button("OK") {
                    viewModel.clearError()
                }
            } message: {
                if let errorMessage = viewModel.errorMessage {
                    Text(errorMessage)
                }
            }
        }
        .navigationViewStyle(StackNavigationViewStyle())
    }
    
    // MARK: - Summary Header
    private var summaryHeader: some View {
        VStack(spacing: 12) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Total Owed")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    Text(String(format: "$%.2f", viewModel.totalOwedAmount))
                        .font(.title2)
                        .fontWeight(.semibold)
                }
                
                Spacer()
                
                VStack(alignment: .trailing, spacing: 4) {
                    Text("Remaining")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    Text(String(format: "$%.2f", viewModel.remainingAmount))
                        .font(.title2)
                        .fontWeight(.semibold)
                        .foregroundColor(viewModel.remainingAmount > 0 ? .orange : .green)
                }
            }
            
            HStack {
                Label("\(viewModel.unpaidBillsCount) Unpaid", systemImage: "exclamationmark.circle.fill")
                    .font(.caption)
                    .foregroundColor(.orange)
                
                Spacer()
                
                Label("\(viewModel.paidBillsCount) Paid", systemImage: "checkmark.circle.fill")
                    .font(.caption)
                    .foregroundColor(.green)
            }
        }
    }
    
    // MARK: - Filter Picker
    private var filterPicker: some View {
        Picker("Filter", selection: $viewModel.selectedFilter) {
            ForEach(AllBillsViewModel.BillFilter.allCases, id: \.self) { filter in
                Label(filter.rawValue, systemImage: filter.systemImage)
                    .tag(filter)
            }
        }
        .pickerStyle(SegmentedPickerStyle())
    }
    
    // MARK: - Loading View
    private var loadingView: some View {
        VStack {
            ProgressView()
                .scaleEffect(1.2)
            Text("Loading bills...")
                .font(.subheadline)
                .foregroundColor(.secondary)
                .padding(.top)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
    
    // MARK: - Empty State View
    private var emptyStateView: some View {
        VStack(spacing: 16) {
            Image(systemName: viewModel.selectedFilter == .all ? "doc.text.fill" : viewModel.selectedFilter.systemImage)
                .font(.system(size: 60))
                .foregroundColor(.secondary)
            
            Text(emptyStateTitle)
                .font(.title2)
                .fontWeight(.semibold)
            
            Text(emptyStateMessage)
                .font(.subheadline)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
    
    private var emptyStateTitle: String {
        switch viewModel.selectedFilter {
        case .all:
            return "No Bills Yet"
        case .unpaid:
            return "All Caught Up!"
        case .paid:
            return "No Paid Bills"
        }
    }
    
    private var emptyStateMessage: String {
        switch viewModel.selectedFilter {
        case .all:
            return "Bills from all your groups will appear here"
        case .unpaid:
            return "You don't have any unpaid bills"
        case .paid:
            return "You haven't paid any bills yet"
        }
    }
    
    // MARK: - Bills List
    private var billsList: some View {
        List {
            ForEach(viewModel.filteredBills) { bill in
                BillRowView(bill: bill) {
                    // Navigate to bill detail
                    Task {
                        do {
                            let fullBill = try await APIClient.shared.getBill(id: bill.id)
                            navigationCoordinator.navigate(to: .billDetail(fullBill))
                        } catch {
                            viewModel.errorMessage = error.localizedDescription
                        }
                    }
                }
            }
        }
        .listStyle(PlainListStyle())
    }
}

// MARK: - Bill Row View
struct BillRowView: View {
    let bill: BillSummary
    let onTap: () -> Void
    
    var body: some View {
        Button(action: onTap) {
            HStack(spacing: 12) {
                // Split method icon
                Image(systemName: bill.splitMethod.systemImage)
                    .font(.title3)
                    .foregroundColor(.blue)
                    .frame(width: 24)
                
                VStack(alignment: .leading, spacing: 4) {
                    Text(bill.title)
                        .font(.subheadline)
                        .fontWeight(.medium)
                        .foregroundColor(.primary)
                    
                    if let group = bill.group {
                        Text(group.name)
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                    
                    Text(bill.createdAt, style: .date)
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                
                Spacer()
                
                VStack(alignment: .trailing, spacing: 4) {
                    Text(bill.displayUserAmount)
                        .font(.subheadline)
                        .fontWeight(.medium)
                        .foregroundColor(.primary)
                    
                    Text(bill.paymentStatusText)
                        .font(.caption)
                        .fontWeight(.medium)
                        .foregroundColor(bill.paymentStatusColor)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 2)
                        .background(bill.paymentStatusColor.opacity(0.1))
                        .cornerRadius(4)
                }
            }
            .padding(.vertical, 4)
        }
        .buttonStyle(PlainButtonStyle())
    }
}

#Preview {
    AllBillsView()
        .environmentObject(NavigationCoordinator())
}
