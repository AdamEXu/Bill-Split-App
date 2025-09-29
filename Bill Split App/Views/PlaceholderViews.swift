//
//  PlaceholderViews.swift
//  Bill Split App
//
//  Created by Adam Xu on 9/26/25.
//

import SwiftUI
import Combine

// MARK: - Placeholder Views for Development

/// Placeholder view for all bills across groups
struct AllBillsView: View {
    var body: some View {
        NavigationView {
            VStack {
                Image(systemName: "doc.text.fill")
                    .font(.system(size: 60))
                    .foregroundColor(.secondary)
                
                Text("All Bills")
                    .font(.title2)
                    .fontWeight(.semibold)
                    .padding(.top)
                
                Text("View and manage bills from all your groups")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal)
            }
            .navigationTitle("Bills")
        }
        .navigationViewStyle(StackNavigationViewStyle())
    }
}

/// Placeholder view for debts overview
struct DebtsOverviewView: View {
    var body: some View {
        NavigationView {
            VStack {
                Image(systemName: "dollarsign.circle.fill")
                    .font(.system(size: 60))
                    .foregroundColor(.secondary)
                
                Text("Debts Overview")
                    .font(.title2)
                    .fontWeight(.semibold)
                    .padding(.top)
                
                Text("Track who owes what across all groups")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal)
            }
            .navigationTitle("Debts")
        }
        .navigationViewStyle(StackNavigationViewStyle())
    }
}

/// Enhanced profile view with settings
struct ProfileView: View {
    @EnvironmentObject var authManager: AuthenticationManager
    @StateObject private var settingsViewModel = SettingsViewModel()

    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 24) {
                    // Profile Header
                    VStack(spacing: 16) {
                        Circle()
                            .fill(Color.blue.opacity(0.2))
                            .frame(width: 100, height: 100)
                            .overlay(
                                Text(authManager.currentUser?.initials ?? "?")
                                    .font(.title)
                                    .fontWeight(.bold)
                                    .foregroundColor(.blue)
                            )

                        VStack(spacing: 4) {
                            Text(authManager.currentUser?.displayName ?? "Unknown User")
                                .font(.title2)
                                .fontWeight(.semibold)

                            Text(authManager.currentUser?.email ?? "")
                                .font(.subheadline)
                                .foregroundColor(.secondary)
                        }
                    }
                    .padding(.top)

                    // Email Notifications Section
                    VStack(alignment: .leading, spacing: 16) {
                        HStack {
                            Image(systemName: "envelope.fill")
                                .font(.title2)
                                .foregroundColor(.blue)
                            Text("Email Notifications")
                                .font(.headline)
                        }
                        .padding(.horizontal)

                        VStack(spacing: 0) {
                            // Master Email Toggle
                            SettingsRow(
                                icon: "envelope.circle.fill",
                                title: "Enable Email Notifications",
                                subtitle: "Receive email notifications for bill activities",
                                isToggle: true,
                                isOn: $settingsViewModel.emailNotificationsEnabled
                            )
                            .onChange(of: settingsViewModel.emailNotificationsEnabled) { _, _ in
                                Task {
                                    await settingsViewModel.saveSettings()
                                }
                            }

                            // Sub-settings (only show when email notifications are enabled)
                            if settingsViewModel.emailNotificationsEnabled {
                                Divider()
                                    .padding(.leading, 52)

                                // Bill Activity Notifications
                                SettingsRow(
                                    icon: "bell.fill",
                                    title: "Bill Activity",
                                    subtitle: "Email notifications when bills are created or edited",
                                    isToggle: true,
                                    isOn: $settingsViewModel.billRemindersEnabled
                                )
                                .padding(.leading, 20) // Indent to show it's a sub-setting
                                .onChange(of: settingsViewModel.billRemindersEnabled) { _, _ in
                                    Task {
                                        await settingsViewModel.saveSettings()
                                    }
                                }

                                Divider()
                                    .padding(.leading, 72) // More indent for sub-divider

                                // Group Invites
                                SettingsRow(
                                    icon: "person.2.fill",
                                    title: "Group Invites",
                                    subtitle: "Email notifications for group invitations",
                                    isToggle: true,
                                    isOn: $settingsViewModel.paymentConfirmationsEnabled
                                )
                                .padding(.leading, 20) // Indent to show it's a sub-setting
                                .onChange(of: settingsViewModel.paymentConfirmationsEnabled) { _, _ in
                                    Task {
                                        await settingsViewModel.saveSettings()
                                    }
                                }
                            }
                        }
                        .background(Color(.systemGray6))
                        .cornerRadius(12)
                        .padding(.horizontal)
                        .animation(.easeInOut(duration: 0.3), value: settingsViewModel.emailNotificationsEnabled)
                    }

                    Spacer(minLength: 40)

                    // Sign Out Button
                    Button(action: {
                        authManager.signOut()
                    }) {
                        Text("Sign Out")
                            .font(.headline)
                            .foregroundColor(.red)
                            .frame(maxWidth: .infinity)
                            .frame(height: 50)
                            .background(Color.red.opacity(0.1))
                            .cornerRadius(12)
                    }
                    .padding(.horizontal)
                }
            }
            .navigationTitle("Account")
            .navigationBarTitleDisplayMode(.large)
        }
        .navigationViewStyle(StackNavigationViewStyle())
        .onAppear {
            Task {
                await settingsViewModel.loadSettings()
            }
        }
        .alert("Settings Error", isPresented: .constant(settingsViewModel.errorMessage != nil)) {
            Button("OK") {
                settingsViewModel.errorMessage = nil
            }
        } message: {
            if let errorMessage = settingsViewModel.errorMessage {
                Text(errorMessage)
            }
        }
        .overlay {
            if settingsViewModel.isLoading {
                Color.black.opacity(0.3)
                    .ignoresSafeArea()

                VStack {
                    ProgressView()
                    Text("Updating settings...")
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


// CreateBillView moved to separate file

/// View for adding members to a group
struct AddMemberView: View {
    let groupId: String
    @StateObject private var viewModel: AddMemberViewModel
    @Environment(\.dismiss) private var dismiss

    init(groupId: String) {
        self.groupId = groupId
        self._viewModel = StateObject(wrappedValue: AddMemberViewModel(groupId: groupId))
    }

    var body: some View {
        NavigationView {
            Form {
                Section {
                    HStack {
                        Image(systemName: "envelope.fill")
                            .foregroundColor(.blue)
                            .frame(width: 20)

                        TextField("Enter email address", text: $viewModel.email)
                            .textInputAutocapitalization(.never)
                            .keyboardType(.emailAddress)
                            .autocorrectionDisabled()
                            .onSubmit {
                                if viewModel.isValid {
                                    Task {
                                        let success = await viewModel.addMember()
                                        if success {
                                            dismiss()
                                        }
                                    }
                                }
                            }
                    }
                } header: {
                    Text("Member Email")
                } footer: {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Enter the email address of the person you want to add to this group.")

                        if !viewModel.email.isEmpty {
                            HStack {
                                Image(systemName: viewModel.isValidEmail ? "checkmark.circle.fill" : "exclamationmark.triangle.fill")
                                    .foregroundColor(viewModel.isValidEmail ? .green : .orange)
                                    .font(.caption)

                                Text(viewModel.isValidEmail ? "Valid email format" : "Please enter a valid email address")
                                    .font(.caption)
                                    .foregroundColor(viewModel.isValidEmail ? .green : .orange)
                            }
                        }
                    }
                }

                Section {
                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            Image(systemName: "info.circle.fill")
                                .foregroundColor(.blue)
                            Text("How It Works")
                                .font(.headline)
                        }

                        VStack(alignment: .leading, spacing: 8) {
                            HStack {
                                Image(systemName: "1.circle.fill")
                                    .foregroundColor(.blue)
                                    .font(.caption)
                                Text("We'll send them an invitation")
                                    .font(.subheadline)
                            }

                            HStack {
                                Image(systemName: "2.circle.fill")
                                    .foregroundColor(.blue)
                                    .font(.caption)
                                Text("They'll join when they sign up")
                                    .font(.subheadline)
                            }

                            HStack {
                                Image(systemName: "3.circle.fill")
                                    .foregroundColor(.blue)
                                    .font(.caption)
                                Text("Start splitting bills together!")
                                    .font(.subheadline)
                            }
                        }
                        .padding(.leading, 8)
                    }
                    .padding(.vertical, 8)
                }

                if let errorMessage = viewModel.errorMessage {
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
            .navigationTitle("Add Member")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") {
                        dismiss()
                    }
                }

                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Add") {
                        Task {
                            let success = await viewModel.addMember()
                            if success {
                                dismiss()
                            }
                        }
                    }
                    .disabled(!viewModel.isValid || viewModel.isLoading)
                }
            }
            .overlay {
                if viewModel.isLoading {
                    Color.black.opacity(0.3)
                        .ignoresSafeArea()

                    VStack {
                        ProgressView()
                        Text("Adding member...")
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

/// Placeholder view for user profile details
struct UserProfileView: View {
    var body: some View {
        Text("User Profile Details")
            .navigationTitle("Profile")
    }
}

/// Settings row component
struct SettingsRow: View {
    let icon: String
    let title: String
    let subtitle: String
    let isToggle: Bool
    @Binding var isOn: Bool

    var body: some View {
        HStack(spacing: 12) {
            // Icon
            Image(systemName: icon)
                .font(.title3)
                .foregroundColor(.blue)
                .frame(width: 24, height: 24)

            // Content
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.subheadline)
                    .fontWeight(.medium)

                Text(subtitle)
                    .font(.caption)
                    .foregroundColor(.secondary)
            }

            Spacer()

            // Toggle
            if isToggle {
                Toggle("", isOn: $isOn)
                    .labelsHidden()
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .contentShape(Rectangle())
        .onTapGesture {
            if isToggle {
                isOn.toggle()
            }
        }
    }
}

/// Settings view model
@MainActor
class SettingsViewModel: ObservableObject {
    @Published var emailNotificationsEnabled = true
    @Published var billRemindersEnabled = true
    @Published var paymentConfirmationsEnabled = true
    @Published var isLoading = false
    @Published var errorMessage: String?

    private let apiClient = APIClient.shared

    /// Load user settings from the server
    func loadSettings() async {
        isLoading = true
        errorMessage = nil

        defer {
            isLoading = false
        }

        do {
            let response = try await apiClient.getUserSettings()
            let notifications = response.notifications

            // Map API settings to UI settings
            // Enable master toggle if any notification is enabled
            emailNotificationsEnabled = notifications.email.billCreated || notifications.email.billEdited || notifications.email.billDeleted || notifications.email.groupInvites

            // Map specific notifications to UI toggles
            billRemindersEnabled = notifications.email.billCreated || notifications.email.billEdited
            paymentConfirmationsEnabled = notifications.email.groupInvites
        } catch {
            print("❌ Failed to load settings: \(error)")
            errorMessage = error.localizedDescription
            // Keep default values on error
        }
    }

    /// Save settings to the server
    func saveSettings() async {
        isLoading = true
        errorMessage = nil

        defer {
            isLoading = false
        }

        do {
            // Map UI settings to API settings
            let notifications = NotificationSettingsRequest(
                email: EmailNotificationSettings(
                    billCreated: emailNotificationsEnabled && billRemindersEnabled,
                    billEdited: emailNotificationsEnabled && billRemindersEnabled,
                    billDeleted: emailNotificationsEnabled,
                    groupInvites: emailNotificationsEnabled && paymentConfirmationsEnabled
                ),
                push: PushNotificationSettings(
                    billCreated: emailNotificationsEnabled && billRemindersEnabled,
                    billEdited: emailNotificationsEnabled && billRemindersEnabled,
                    billDeleted: emailNotificationsEnabled,
                    groupInvites: emailNotificationsEnabled && paymentConfirmationsEnabled
                )
            )

            let request = UpdateNotificationSettingsRequest(notifications: notifications)
            let response = try await apiClient.updateUserSettings(request)

            if !response.success {
                errorMessage = response.message
            }
        } catch {
            print("❌ Failed to save settings: \(error)")
            errorMessage = error.localizedDescription
        }
    }
}

/// Placeholder view for settings
struct SettingsView: View {
    var body: some View {
        Text("Settings")
            .navigationTitle("Settings")
    }
}
