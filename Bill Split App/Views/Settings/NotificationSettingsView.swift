//
//  NotificationSettingsView.swift
//  Bill Split App
//
//  Created by Adam Xu on 9/28/25.
//

import SwiftUI

struct NotificationSettingsView: View {
    @StateObject private var viewModel = NotificationSettingsViewModel()
    @EnvironmentObject var notificationManager: NotificationManager
    
    var body: some View {
        NavigationView {
            Form {
                Section {
                    HStack {
                        Image(systemName: notificationManager.isAuthorized ? "checkmark.circle.fill" : "xmark.circle.fill")
                            .foregroundColor(notificationManager.isAuthorized ? .green : .red)
                        
                        VStack(alignment: .leading, spacing: 4) {
                            Text("Push Notifications")
                                .font(.headline)
                            Text(notificationManager.isAuthorized ? "Enabled" : "Disabled")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                        
                        Spacer()
                        
                        if !notificationManager.isAuthorized {
                            Button("Enable") {
                                Task {
                                    await notificationManager.requestPermission()
                                }
                            }
                            .buttonStyle(.borderedProminent)
                        }
                    }
                } header: {
                    Text("System Permissions")
                } footer: {
                    Text("Push notifications allow you to receive instant updates about bills and group activities.")
                }
                
                if notificationManager.isAuthorized {
                    Section("Email Notifications") {
                        NotificationToggle(
                            title: "Bill Created",
                            description: "When someone creates a new bill",
                            isOn: $viewModel.emailSettings.billCreated
                        )
                        
                        NotificationToggle(
                            title: "Bill Edited",
                            description: "When someone edits a bill",
                            isOn: $viewModel.emailSettings.billEdited
                        )
                        
                        NotificationToggle(
                            title: "Bill Deleted",
                            description: "When someone deletes a bill",
                            isOn: $viewModel.emailSettings.billDeleted
                        )
                        
                        NotificationToggle(
                            title: "Group Invites",
                            description: "When someone invites you to a group",
                            isOn: $viewModel.emailSettings.groupInvites
                        )
                    }
                    
                    Section("Push Notifications") {
                        NotificationToggle(
                            title: "Bill Created",
                            description: "When someone creates a new bill",
                            isOn: $viewModel.pushSettings.billCreated
                        )
                        
                        NotificationToggle(
                            title: "Bill Edited",
                            description: "When someone edits a bill",
                            isOn: $viewModel.pushSettings.billEdited
                        )
                        
                        NotificationToggle(
                            title: "Bill Deleted",
                            description: "When someone deletes a bill",
                            isOn: $viewModel.pushSettings.billDeleted
                        )
                        
                        NotificationToggle(
                            title: "Group Invites",
                            description: "When someone invites you to a group",
                            isOn: $viewModel.pushSettings.groupInvites
                        )
                    }
                }
            }
            .navigationTitle("Notifications")
            .navigationBarTitleDisplayMode(.large)
            .task {
                await viewModel.loadSettings()
            }
            .onChange(of: viewModel.emailSettings) { _ in
                Task {
                    await viewModel.saveSettings()
                }
            }
            .onChange(of: viewModel.pushSettings) { _ in
                Task {
                    await viewModel.saveSettings()
                }
            }
            .alert("Error", isPresented: $viewModel.showError) {
                Button("OK") { }
            } message: {
                Text(viewModel.errorMessage)
            }
        }
    }
}

struct NotificationToggle: View {
    let title: String
    let description: String
    @Binding var isOn: Bool
    
    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.body)
                Text(description)
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            
            Spacer()
            
            Toggle("", isOn: $isOn)
        }
    }
}

#Preview {
    NotificationSettingsView()
        .environmentObject(NotificationManager.shared)
}
