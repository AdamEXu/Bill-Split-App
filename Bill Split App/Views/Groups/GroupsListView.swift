//
//  GroupsListView.swift
//  Bill Split App
//
//  Created by Adam Xu on 9/26/25.
//

import SwiftUI

/// Main view for displaying the list of groups
struct GroupsListView: View {
    @StateObject private var viewModel = GroupsViewModel()
    @EnvironmentObject var navigationCoordinator: NavigationCoordinator
    
    var body: some View {
        NavigationView {
            SwiftUI.Group {
                if viewModel.isLoading && viewModel.groups.isEmpty {
                    // Loading state for initial load
                    VStack {
                        ProgressView()
                        Text("Loading groups...")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                            .padding(.top, 8)
                    }
                } else if viewModel.groups.isEmpty {
                    // Empty state
                    EmptyGroupsView {
                        viewModel.showCreateGroup()
                    }
                } else {
                    // Groups list
                    List {
                        ForEach(viewModel.groups) { group in
                            GroupRowView(group: group) {
                                navigationCoordinator.navigate(to: .groupDetail(group))
                            }
                        }
                    }
                    .refreshable {
                        await viewModel.refresh()
                    }
                }
            }
            .navigationTitle("Groups")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button(action: {
                        viewModel.showCreateGroup()
                    }) {
                        Image(systemName: "plus")
                    }
                }
            }
            .sheet(isPresented: $viewModel.showingCreateGroup) {
                CreateGroupView(viewModel: viewModel)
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
            .task {
                await viewModel.loadGroups()
            }
        }
        .navigationViewStyle(StackNavigationViewStyle())
    }
}

/// Individual group row in the list
struct GroupRowView: View {
    let group: Group
    let onTap: () -> Void
    
    var body: some View {
        Button(action: onTap) {
            HStack {
                // Group icon
                Circle()
                    .fill(Color.blue.opacity(0.2))
                    .frame(width: 50, height: 50)
                    .overlay(
                        Image(systemName: "person.3.fill")
                            .foregroundColor(.blue)
                    )
                
                VStack(alignment: .leading, spacing: 4) {
                    Text(group.name)
                        .font(.headline)
                        .foregroundColor(.primary)
                    
                    Text(group.displayDescription)
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                        .lineLimit(2)
                    
                    HStack {
                        Image(systemName: "person.2.fill")
                            .font(.caption)
                            .foregroundColor(.secondary)
                        
                        Text("\(group.memberCount) members")
                            .font(.caption)
                            .foregroundColor(.secondary)
                        
                        Spacer()
                        
                        Text(group.createdAt, style: .date)
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                }
                
                Spacer()
                
                Image(systemName: "chevron.right")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            .padding(.vertical, 4)
        }
        .buttonStyle(PlainButtonStyle())
    }
}

/// Empty state view when no groups exist
struct EmptyGroupsView: View {
    let onCreateGroup: () -> Void
    
    var body: some View {
        VStack(spacing: 24) {
            Image(systemName: "person.3.fill")
                .font(.system(size: 60))
                .foregroundColor(.secondary)
            
            VStack(spacing: 8) {
                Text("No Groups Yet")
                    .font(.title2)
                    .fontWeight(.semibold)
                
                Text("Create your first group to start splitting bills with friends")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal)
            }
            
            Button(action: onCreateGroup) {
                HStack {
                    Image(systemName: "plus")
                    Text("Create Group")
                }
                .font(.headline)
                .foregroundColor(.white)
                .padding()
                .background(Color.blue)
                .cornerRadius(12)
            }
        }
        .padding()
    }
}

#Preview {
    GroupsListView()
        .environmentObject(NavigationCoordinator())
}

#Preview("Empty State") {
    NavigationView {
        EmptyGroupsView {
            print("Create group tapped")
        }
        .navigationTitle("Groups")
    }
}

#Preview("With Groups") {
    NavigationView {
        List {
            ForEach(Group.mockGroups) { group in
                GroupRowView(group: group) {
                    print("Group tapped: \(group.name)")
                }
            }
        }
        .navigationTitle("Groups")
    }
}
