//
//  CreateGroupView.swift
//  Bill Split App
//
//  Created by Adam Xu on 9/26/25.
//

import SwiftUI

/// View for creating a new group
struct CreateGroupView: View {
    let viewModel: GroupsViewModel
    @StateObject private var createViewModel: CreateGroupViewModel
    @Environment(\.dismiss) private var dismiss
    
    init(viewModel: GroupsViewModel) {
        self.viewModel = viewModel
        self._createViewModel = StateObject(wrappedValue: CreateGroupViewModel(groupsViewModel: viewModel))
    }
    
    var body: some View {
        NavigationView {
            Form {
                Section {
                    TextField("Group Name", text: $createViewModel.name)
                        .textInputAutocapitalization(.words)
                    
                    TextField("Description (Optional)", text: $createViewModel.description, axis: .vertical)
                        .lineLimit(3...6)
                        .textInputAutocapitalization(.sentences)
                } header: {
                    Text("Group Details")
                } footer: {
                    Text("Choose a name that helps identify this group, like 'Roommates' or 'Weekend Trip'")
                }
                
                Section {
                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            Image(systemName: "info.circle.fill")
                                .foregroundColor(.blue)
                            Text("Getting Started")
                                .font(.headline)
                        }
                        
                        VStack(alignment: .leading, spacing: 8) {
                            HStack {
                                Image(systemName: "1.circle.fill")
                                    .foregroundColor(.blue)
                                    .font(.caption)
                                Text("Create your group")
                                    .font(.subheadline)
                            }
                            
                            HStack {
                                Image(systemName: "2.circle.fill")
                                    .foregroundColor(.blue)
                                    .font(.caption)
                                Text("Add members by email")
                                    .font(.subheadline)
                            }
                            
                            HStack {
                                Image(systemName: "3.circle.fill")
                                    .foregroundColor(.blue)
                                    .font(.caption)
                                Text("Start splitting bills!")
                                    .font(.subheadline)
                            }
                        }
                        .padding(.leading, 8)
                    }
                    .padding(.vertical, 8)
                }
                
                if let errorMessage = createViewModel.errorMessage {
                    Section {
                        HStack {
                            Image(systemName: "exclamationmark.triangle.fill")
                                .foregroundColor(.red)
                            Text(errorMessage)
                                .foregroundColor(.red)
                        }
                    }
                }
            }
            .navigationTitle("New Group")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
                
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Create") {
                        Task {
                            let success = await createViewModel.createGroup()
                            if success {
                                dismiss()
                            }
                        }
                    }
                    .disabled(!createViewModel.isValid || createViewModel.isLoading)
                }
            }
            .overlay {
                if createViewModel.isLoading {
                    Color.black.opacity(0.3)
                        .ignoresSafeArea()
                    
                    VStack {
                        ProgressView()
                        Text("Creating group...")
                            .font(.subheadline)
                            .padding(.top, 8)
                    }
                    .padding()
                    .background(Color(.systemBackground))
                    .cornerRadius(12)
                }
            }
        }
    }
}

#Preview {
    CreateGroupView(viewModel: GroupsViewModel())
}
