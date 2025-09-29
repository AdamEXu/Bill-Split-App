//
//  GroupDetailView.swift
//  Bill Split App
//
//  Created by Adam Xu on 9/26/25.
//

import SwiftUI

/// Detailed view for a specific group
struct GroupDetailView: View {
    let group: Group
    @StateObject private var viewModel: GroupDetailViewModel
    @EnvironmentObject var navigationCoordinator: NavigationCoordinator
    
    init(group: Group) {
        self.group = group
        self._viewModel = StateObject(wrappedValue: GroupDetailViewModel(group: group))
    }
    
    var body: some View {
        ScrollView {
            LazyVStack(spacing: 20) {
                // Group Header
                GroupHeaderView(group: viewModel.group)
                
                // Quick Actions
                QuickActionsView(
                    onAddMember: { viewModel.showAddMember() },
                    onCreateBill: { viewModel.showCreateBill() },
                    onScanReceipt: {
                        navigationCoordinator.navigate(to: .scanReceipt(viewModel.group.id))
                    }
                )
                
                // Recent Bills
                if !viewModel.recentBills.isEmpty {
                    RecentBillsSection(bills: viewModel.recentBills) { bill in
                        navigationCoordinator.navigate(to: .billDetail(bill))
                    }
                }
                
                // Debt Summary
                if !viewModel.debtSummaries.isEmpty {
                    DebtSummarySection(summaries: viewModel.debtSummaries)
                }
                
                // Members List
                if let members = viewModel.group.members, !members.isEmpty {
                    MembersSection(members: members)
                }
            }
            .padding()
        }
        .navigationTitle(viewModel.group.name)
        .navigationBarTitleDisplayMode(.large)
        .refreshable {
            await viewModel.refresh()
        }
        .sheet(isPresented: $viewModel.showingAddMember) {
            AddMemberView(groupId: viewModel.group.id)
        }
        .sheet(isPresented: $viewModel.showingCreateBill) {
            CreateBillView(groupId: viewModel.group.id) {
                // Refresh bills when a new bill is created
                Task {
                    await viewModel.refreshGroupDetails()
                }
            }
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
        .task(id: viewModel.group.id) {
            await viewModel.loadGroupDetails()

            // Set up refresh callback for navigation-based bill creation
            navigationCoordinator.onBillCreated = {
                Task {
                    await viewModel.refreshGroupDetails()
                }
            }
        }
    }
}

/// Group header with basic info
struct GroupHeaderView: View {
    let group: Group
    
    var body: some View {
        VStack(spacing: 12) {
            Circle()
                .fill(Color.blue.opacity(0.2))
                .frame(width: 80, height: 80)
                .overlay(
                    Image(systemName: "person.3.fill")
                        .font(.system(size: 30))
                        .foregroundColor(.blue)
                )
            
            VStack(spacing: 4) {
                Text(group.name)
                    .font(.title2)
                    .fontWeight(.bold)
                
                if !group.displayDescription.isEmpty {
                    Text(group.displayDescription)
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                        .multilineTextAlignment(.center)
                }
                
                Text("\(group.memberCount) members")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
        }
        .padding()
        .background(Color(.systemGray6))
        .cornerRadius(12)
    }
}

/// Quick action buttons
struct QuickActionsView: View {
    let onAddMember: () -> Void
    let onCreateBill: () -> Void
    let onScanReceipt: () -> Void

    var body: some View {
        VStack(spacing: 12) {
            // Top row - Scan Receipt (featured)
            Button(action: onScanReceipt) {
                HStack {
                    Image(systemName: "doc.text.viewfinder")
                        .font(.title2)
                    Text("Scan Receipt with AI")
                        .font(.headline)
                    Spacer()
                    Image(systemName: "sparkles")
                        .font(.title3)
                        .foregroundColor(.yellow)
                }
                .frame(maxWidth: .infinity)
                .padding()
                .background(Color.purple.opacity(0.1))
                .foregroundColor(.purple)
                .cornerRadius(12)
                .overlay(
                    RoundedRectangle(cornerRadius: 12)
                        .stroke(Color.purple.opacity(0.3), lineWidth: 1)
                )
            }

            // Bottom row - Other actions
            HStack(spacing: 16) {
                Button(action: onAddMember) {
                    VStack {
                        Image(systemName: "person.badge.plus")
                            .font(.title2)
                        Text("Add Member")
                            .font(.caption)
                    }
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(Color.blue.opacity(0.1))
                    .foregroundColor(.blue)
                    .cornerRadius(12)
                }

                Button(action: onCreateBill) {
                    VStack {
                        Image(systemName: "plus.circle")
                            .font(.title2)
                        Text("Manual Bill")
                            .font(.caption)
                    }
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(Color.green.opacity(0.1))
                    .foregroundColor(.green)
                    .cornerRadius(12)
                }
            }
        }
    }
}

/// Recent bills section
struct RecentBillsSection: View {
    let bills: [Bill]
    let onBillTap: (Bill) -> Void
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Recent Bills")
                .font(.headline)
            
            ForEach(bills) { bill in
                Button(action: { onBillTap(bill) }) {
                    HStack {
                        VStack(alignment: .leading) {
                            Text(bill.title)
                                .font(.subheadline)
                                .fontWeight(.medium)
                            Text(String(format: "$%.2f", bill.totalAmount))
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                        
                        Spacer()
                        
                        Image(systemName: "chevron.right")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                    .padding()
                    .background(Color(.systemGray6))
                    .cornerRadius(8)
                }
                .buttonStyle(PlainButtonStyle())
            }
        }
    }
}

/// Debt summary section
struct DebtSummarySection: View {
    let summaries: [DebtSummary]
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Balance Summary")
                .font(.headline)
            
            ForEach(summaries) { summary in
                HStack {
                    Text(summary.userName)
                        .font(.subheadline)
                    
                    Spacer()
                    
                    Text(summary.displayNetBalance)
                        .font(.subheadline)
                        .fontWeight(.medium)
                        .foregroundColor(summary.hasPositiveBalance ? .green : summary.hasNegativeBalance ? .red : .secondary)
                }
                .padding()
                .background(Color(.systemGray6))
                .cornerRadius(8)
            }
        }
    }
}

/// Members section
struct MembersSection: View {
    let members: [User]
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Members")
                .font(.headline)
            
            ForEach(members) { member in
                HStack {
                    Circle()
                        .fill(Color.blue.opacity(0.2))
                        .frame(width: 40, height: 40)
                        .overlay(
                            Text(member.initials)
                                .font(.caption)
                                .fontWeight(.medium)
                                .foregroundColor(.blue)
                        )
                    
                    VStack(alignment: .leading) {
                        Text(member.displayName)
                            .font(.subheadline)
                            .fontWeight(.medium)
                        Text(member.email)
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                    
                    Spacer()
                }
                .padding()
                .background(Color(.systemGray6))
                .cornerRadius(8)
            }
        }
    }
}

#Preview {
    NavigationView {
        GroupDetailView(group: Group.mockGroup)
    }
    .environmentObject(NavigationCoordinator())
}
