//
//  AuthenticationManager.swift
//  Bill Split App
//
//  Created by Adam Xu on 9/26/25.
//

import Foundation
import AuthenticationServices
import SwiftUI
import Combine

/// Manages user authentication state and OAuth flow
@MainActor
class AuthenticationManager: NSObject, ObservableObject {
    @Published var isAuthenticated = false
    @Published var currentUser: User?
    @Published var isLoading = false
    @Published var errorMessage: String?
    
    private let apiClient = APIClient.shared
    private var webAuthSession: ASWebAuthenticationSession?
    
    override init() {
        super.init()
        checkAuthenticationStatus()
    }
    
    /// Check if user is already authenticated
    private func checkAuthenticationStatus() {
        Task {
            do {
                let user = try await apiClient.getCurrentUser()
                await MainActor.run {
                    self.currentUser = user
                    self.isAuthenticated = true
                    self.apiClient.isAuthenticated = true
                    self.apiClient.currentUser = user
                }
            } catch {
                // User is not authenticated or session expired
                await MainActor.run {
                    self.isAuthenticated = false
                    self.currentUser = nil
                    self.apiClient.isAuthenticated = false
                    self.apiClient.currentUser = nil
                }
            }
        }
    }
    
    /// Start Google OAuth authentication flow
    func signInWithGoogle() {
        guard !isLoading else { return }
        
        isLoading = true
        errorMessage = nil
        
        // Construct the OAuth URL - this should match your Flask app's OAuth endpoint
        guard let authURL = URL(string: "https://bill.pinewood.one/auth/google?mobile=true") else {
            self.errorMessage = "Invalid authentication URL"
            self.isLoading = false
            return
        }
        
        // Create web authentication session
        webAuthSession = ASWebAuthenticationSession(
            url: authURL,
            callbackURLScheme: "billsplit"
        ) { [weak self] callbackURL, error in
            Task { @MainActor in
                self?.handleAuthenticationResult(callbackURL: callbackURL, error: error)
            }
        }

        // Set presentation context provider and configure for better UX
        webAuthSession?.presentationContextProvider = self
        webAuthSession?.prefersEphemeralWebBrowserSession = false // Allow SSO for better UX

        // Start the authentication session
        webAuthSession?.start()
    }
    
    /// Handle the result of the OAuth authentication
    private func handleAuthenticationResult(callbackURL: URL?, error: Error?) {
        isLoading = false
        
        if let error = error {
            if let authError = error as? ASWebAuthenticationSessionError {
                switch authError.code {
                case .canceledLogin:
                    // User canceled - don't show error
                    break
                default:
                    self.errorMessage = "Authentication failed: \(authError.localizedDescription)"
                }
            } else {
                self.errorMessage = "Authentication failed: \(error.localizedDescription)"
            }
            return
        }
        
        guard let callbackURL = callbackURL else {
            self.errorMessage = "No callback URL received"
            return
        }
        
        // Parse the callback URL to check for success
        // Check if this is a success callback from our mobile OAuth flow
        if callbackURL.scheme == "billsplit" && callbackURL.host == "success" {
            // Extract session token from URL parameters
            let components = URLComponents(url: callbackURL, resolvingAgainstBaseURL: false)
            let sessionToken = components?.queryItems?.first(where: { $0.name == "session_token" })?.value

            print("🔐 AuthManager: Callback URL: \(callbackURL)")
            print("🔐 AuthManager: URL components: \(components?.queryItems ?? [])")
            print("🔐 AuthManager: Session token: \(sessionToken ?? "nil")")

            guard let token = sessionToken else {
                self.errorMessage = "No session token received"
                return
            }

            // Store the session token and get user info
            Task {
                do {
                    // Set the session token in the API client
                    print("🔐 AuthManager: Setting session token in API client")
                    apiClient.setSessionToken(token)

                    // Get current user information
                    print("🔐 AuthManager: Fetching current user information")
                    let user = try await apiClient.getCurrentUser()
                    await MainActor.run {
                        print("🔐 AuthManager: Successfully authenticated user: \(user.name)")
                        self.currentUser = user
                        self.isAuthenticated = true
                        self.apiClient.isAuthenticated = true
                        self.apiClient.currentUser = user
                    }

                    // Request notification permissions after successful login
                    await NotificationManager.shared.requestPermission()
                } catch {
                    print("🔐 AuthManager: Authentication error details: \(error)")
                    if let networkError = error as? NetworkError {
                        print("🔐 AuthManager: Network error: \(networkError)")
                    }
                    await MainActor.run {
                        self.errorMessage = "Failed to get user information after authentication: \(error.localizedDescription)"
                    }
                }
            }
        } else {
            self.errorMessage = "Invalid callback URL received"
        }
    }
    
    /// Sign out the current user
    func signOut() {
        Task {
            // Remove device token from API before logout
            await NotificationManager.shared.removeDeviceTokenFromAPI()

            do {
                // Call logout endpoint
                let _ = try await apiClient.performRequest(
                    endpoint: "/logout",
                    method: .GET,
                    responseType: EmptyResponse.self
                )
            } catch {
                // Even if logout fails on server, clear local state
                print("Logout request failed: \(error)")
            }

            await MainActor.run {
                self.currentUser = nil
                self.isAuthenticated = false
                self.apiClient.isAuthenticated = false
                self.apiClient.currentUser = nil
                self.apiClient.clearSessionToken() // Clear the session token
                self.errorMessage = nil
            }
        }
    }
    
    /// Clear any error messages
    func clearError() {
        errorMessage = nil
    }
}

// MARK: - ASWebAuthenticationPresentationContextProviding
extension AuthenticationManager: ASWebAuthenticationPresentationContextProviding {
    func presentationAnchor(for session: ASWebAuthenticationSession) -> ASPresentationAnchor {
        // Return the key window for presentation
        guard let windowScene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
              let window = windowScene.windows.first else {
            return ASPresentationAnchor()
        }
        return window
    }
}

/// Empty response for endpoints that don't return data
private struct EmptyResponse: Codable {
    // Empty struct for endpoints that return no data
}

// MARK: - Environment Key
struct AuthenticationManagerKey: EnvironmentKey {
    static let defaultValue = AuthenticationManager()
}

extension EnvironmentValues {
    var authenticationManager: AuthenticationManager {
        get { self[AuthenticationManagerKey.self] }
        set { self[AuthenticationManagerKey.self] = newValue }
    }
}
