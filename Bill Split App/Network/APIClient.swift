//
//  APIClient.swift
//  Bill Split App
//
//  Created by Adam Xu on 9/26/25.
//

import Foundation
import Combine

/// Main API client for communicating with the bill splitting backend
@MainActor
class APIClient: ObservableObject {
    static let shared = APIClient()
    
    private let baseURL: URL
    private let session: URLSession
    private let decoder: JSONDecoder
    private let encoder: JSONEncoder
    
    /// Current authentication session (if any)
    @Published var isAuthenticated = false
    @Published var currentUser: User?

    /// Session token for mobile authentication
    private var sessionToken: String? {
        didSet {
            // Save to UserDefaults for persistence
            if let token = sessionToken {
                UserDefaults.standard.set(token, forKey: "mobile_session_token")
            } else {
                UserDefaults.standard.removeObject(forKey: "mobile_session_token")
            }
        }
    }
    
    private init() {
        // Configure base URL - update this to match your API
        self.baseURL = URL(string: "https://bill.pinewood.one")!

        // Configure URLSession with timeout
        let config = URLSessionConfiguration.default
        config.timeoutIntervalForRequest = 30
        config.timeoutIntervalForResource = 60
        self.session = URLSession(configuration: config)

        // Configure JSON decoder for ISO dates
        self.decoder = JSONDecoder()
        self.decoder.dateDecodingStrategy = .iso8601

        // Configure JSON encoder for ISO dates
        self.encoder = JSONEncoder()
        self.encoder.dateEncodingStrategy = .iso8601

        // Load saved session token
        self.sessionToken = UserDefaults.standard.string(forKey: "mobile_session_token")
    }

    /// Set session token for mobile authentication
    func setSessionToken(_ token: String) {
        self.sessionToken = token
    }

    /// Clear session token (for logout)
    func clearSessionToken() {
        self.sessionToken = nil
    }
    
    /// Generic method to perform API requests (internal for AuthenticationManager)
    func performRequest<T: Codable>(
        endpoint: String,
        method: HTTPMethod = .GET,
        body: Data? = nil,
        responseType: T.Type,
        contentType: String = "application/json"
    ) async throws -> T {
        guard let url = URL(string: endpoint, relativeTo: baseURL) else {
            print("❌ APIClient: Invalid URL for endpoint: \(endpoint)")
            throw NetworkError.invalidURL
        }

        print("🌐 APIClient: \(method.rawValue) \(url.absoluteString)")

        var request = URLRequest(url: url)
        request.httpMethod = method.rawValue
        request.setValue(contentType, forHTTPHeaderField: "Content-Type")

        // Add Authorization header if we have a session token
        if let token = sessionToken {
            request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
            print("🔑 APIClient: Using session token: \(String(token.prefix(20)))...")
        } else {
            print("⚠️ APIClient: No session token available")
        }

        if let body = body {
            request.httpBody = body
            if let bodyString = String(data: body, encoding: .utf8) {
                print("📤 APIClient: Request body: \(bodyString)")
            }
        }
        
        // Transient-aware request with limited retries
        let maxAttempts = 3
        var lastError: Error?
        for attempt in 1...maxAttempts {
            if Task.isCancelled { throw CancellationError() }
            do {
                let (data, response) = try await session.data(for: request)

                guard let httpResponse = response as? HTTPURLResponse else {
                    print("❌ APIClient: Invalid response type")
                    throw NetworkError.unknown("Invalid response type")
                }

                print("📥 APIClient: Response status: \(httpResponse.statusCode)")

                if let responseString = String(data: data, encoding: .utf8) {
                    print("📥 APIClient: Response body: \(responseString)")
                }

                // Handle HTTP status codes
                switch httpResponse.statusCode {
                case 200...299:
                    break // Success
                case 401:
                    await MainActor.run {
                        self.isAuthenticated = false
                        self.currentUser = nil
                    }
                    throw NetworkError.unauthorized
                case 403:
                    throw NetworkError.forbidden
                case 404:
                    throw NetworkError.notFound
                case 400...499:
                    // Try to decode error message
                    if let errorResponse = try? decoder.decode(APIErrorResponse.self, from: data) {
                        throw NetworkError.httpError(httpResponse.statusCode, errorResponse.displayMessage)
                    } else {
                        throw NetworkError.httpError(httpResponse.statusCode, nil)
                    }
                case 500...599:
                    // Try to decode error message
                    if let errorResponse = try? decoder.decode(APIErrorResponse.self, from: data) {
                        throw NetworkError.serverError(errorResponse.displayMessage)
                    } else {
                        throw NetworkError.serverError(nil)
                    }
                default:
                    throw NetworkError.httpError(httpResponse.statusCode, nil)
                }

                guard !data.isEmpty else {
                    throw NetworkError.noData
                }

                do {
                    let result = try decoder.decode(responseType, from: data)
                    print("✅ APIClient: Successfully decoded response")
                    return result
                } catch {
                    print("❌ APIClient: Decoding error: \(error)")
                    throw NetworkError.decodingError(error.localizedDescription)
                }

            } catch let urlError as URLError {
                lastError = urlError
                // Treat certain URL errors as transient and retry
                let transientCodes: [URLError.Code] = [.cancelled, .timedOut, .networkConnectionLost]
                if transientCodes.contains(urlError.code) && attempt < maxAttempts && !Task.isCancelled {
                    let delay = Double(attempt) * 0.4
                    print("⚠️ APIClient: Transient error (\(urlError.code.rawValue)) – retrying in \(delay)s (attempt \(attempt)/\(maxAttempts))")
                    try? await Task.sleep(nanoseconds: UInt64(delay * 1_000_000_000))
                    continue
                } else if urlError.code == .cancelled && Task.isCancelled {
                    print("ℹ️ APIClient: Request cancelled by task")
                    throw CancellationError()
                } else {
                    print("❌ APIClient: URL error: \(urlError) (attempt \(attempt))")
                    throw NetworkError.unknown(urlError.localizedDescription)
                }
            } catch let error as NetworkError {
                print("❌ APIClient: NetworkError: \(error)")
                throw error
            } catch is CancellationError {
                print("ℹ️ APIClient: Request cancelled by view lifecycle")
                throw NetworkError.cancelled
            } catch {
                lastError = error
                print("❌ APIClient: Unexpected error: \(error)")
                if error.localizedDescription.contains("offline") || error.localizedDescription.contains("network") {
                    throw NetworkError.networkUnavailable
                } else if error.localizedDescription.contains("timeout") {
                    // Retry on timeout if attempts remain
                    if attempt < maxAttempts {
                        let delay = Double(attempt) * 0.5
                        print("⚠️ APIClient: Timeout – retrying in \(delay)s (attempt \(attempt)/\(maxAttempts))")
                        try? await Task.sleep(nanoseconds: UInt64(delay * 1_000_000_000))
                        continue
                    }
                    throw NetworkError.timeout
                } else {
                    throw NetworkError.unknown(error.localizedDescription)
                }
            }
        }
        // If we exit loop, throw last error
        throw NetworkError.unknown(lastError?.localizedDescription ?? "Unknown error")
    }
    
    /// Encode request body to JSON
    private func encodeBody<T: Codable>(_ body: T) throws -> Data {
        do {
            return try encoder.encode(body)
        } catch {
            throw NetworkError.encodingError(error.localizedDescription)
        }
    }
}

/// HTTP methods supported by the API
enum HTTPMethod: String {
    case GET = "GET"
    case POST = "POST"
    case PUT = "PUT"
    case PATCH = "PATCH"
    case DELETE = "DELETE"
}

// MARK: - API Endpoints
extension APIClient {

    // MARK: - User Endpoints

    /// Get current user information
    func getCurrentUser() async throws -> User {
        return try await performRequest(
            endpoint: "/api/user",
            method: .GET,
            responseType: User.self
        )
    }

    /// Get user notification settings
    func getUserSettings() async throws -> NotificationSettingsResponse {
        return try await performRequest(
            endpoint: "/api/settings/notifications",
            method: .GET,
            responseType: NotificationSettingsResponse.self
        )
    }

    /// Update user notification settings
    func updateUserSettings(_ request: UpdateNotificationSettingsRequest) async throws -> NotificationSettingsUpdateResponse {
        let body = try encodeBody(request)
        return try await performRequest(
            endpoint: "/api/settings/notifications",
            method: .PUT,
            body: body,
            responseType: NotificationSettingsUpdateResponse.self
        )
    }

    // MARK: - Group Endpoints

    /// Get all groups for the current user
    func getGroups() async throws -> [Group] {
        return try await performRequest(
            endpoint: "/api/groups",
            method: .GET,
            responseType: [Group].self
        )
    }

    /// Create a new group
    func createGroup(_ request: CreateGroupRequest) async throws -> Group {
        let body = try encodeBody(request)
        return try await performRequest(
            endpoint: "/api/groups",
            method: .POST,
            body: body,
            responseType: Group.self
        )
    }

    /// Get detailed information about a specific group
    func getGroup(id: String) async throws -> Group {
        return try await performRequest(
            endpoint: "/api/groups/\(id)",
            method: .GET,
            responseType: Group.self
        )
    }

    /// Add a member to a group
    func addMemberToGroup(groupId: String, request: AddMemberRequest) async throws -> APIResponse<User> {
        // Flask backend expects form data, not JSON
        let formData = "email=\(request.email.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? "")"
        let body = formData.data(using: .utf8)

        return try await performRequest(
            endpoint: "/groups/\(groupId)/add_member",
            method: .POST,
            body: body,
            responseType: APIResponse<User>.self,
            contentType: "application/x-www-form-urlencoded"
        )
    }

    // MARK: - Bill Endpoints

    /// Get all bills for the current user across all groups
    func getAllBills() async throws -> [BillSummary] {
        return try await performRequest(
            endpoint: "/api/bills",
            method: .GET,
            responseType: [BillSummary].self
        )
    }

    /// Get all bills for a specific group
    func getBills(groupId: String) async throws -> [Bill] {
        var bills = try await performRequest(
            endpoint: "/api/groups/\(groupId)/bills",
            method: .GET,
            responseType: [Bill].self
        )

        // Set the group ID for each bill since API doesn't include it
        for i in 0..<bills.count {
            bills[i].setGroupId(groupId)
        }

        return bills
    }

    /// Create a new bill in a group
    func createBill(groupId: String, request: CreateBillRequest) async throws -> Bill {
        let body = try encodeBody(request)
        return try await performRequest(
            endpoint: "/api/groups/\(groupId)/bills",
            method: .POST,
            body: body,
            responseType: Bill.self
        )
    }

    /// Update an existing bill
    func updateBill(billId: String, request: CreateBillRequest) async throws -> Bill {
        let body = try encodeBody(request)
        return try await performRequest(
            endpoint: "/api/bills/\(billId)",
            method: .PUT,
            body: body,
            responseType: Bill.self
        )
    }

    /// Get detailed information about a specific bill
    func getBill(id: String) async throws -> Bill {
        return try await performRequest(
            endpoint: "/api/bills/\(id)",
            method: .GET,
            responseType: Bill.self
        )
    }

    /// Mark a bill as paid for the current user
    func markBillPaid(billId: String) async throws -> APIResponse<String> {
        return try await performRequest(
            endpoint: "/api/bills/\(billId)/pay",
            method: .POST,
            responseType: APIResponse<String>.self
        )
    }

    // MARK: - AI Receipt Parsing

    /// Parse a receipt image using AI
    func parseReceipt(image: Data) async throws -> ReceiptParseResponse {
        // Create multipart form data
        let boundary = UUID().uuidString
        var body = Data()

        // Add image data
        body.append("--\(boundary)\r\n".data(using: .utf8)!)
        body.append("Content-Disposition: form-data; name=\"receipt_image\"; filename=\"receipt.jpg\"\r\n".data(using: .utf8)!)
        body.append("Content-Type: image/jpeg\r\n\r\n".data(using: .utf8)!)
        body.append(image)
        body.append("\r\n--\(boundary)--\r\n".data(using: .utf8)!)

        // Create request
        guard let url = URL(string: "\(baseURL)/api/parse-receipt") else {
            throw NetworkError.invalidURL
        }

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("multipart/form-data; boundary=\(boundary)", forHTTPHeaderField: "Content-Type")

        // Add authentication
        if let token = sessionToken {
            request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        }

        request.httpBody = body

        print("🤖 APIClient: Parsing receipt with AI...")

        // Perform request with retry logic for transient errors
        let maxAttempts = 3
        for attempt in 1...maxAttempts {
            do {
                let (data, response) = try await session.data(for: request)

                guard let httpResponse = response as? HTTPURLResponse else {
                    throw NetworkError.unknown("Invalid response type")
                }

                print("📥 APIClient: AI parse response status: \(httpResponse.statusCode)")

                if let responseString = String(data: data, encoding: .utf8) {
                    print("📥 APIClient: AI parse response body: \(responseString)")
                }

                guard httpResponse.statusCode == 200 else {
                    throw NetworkError.serverError("HTTP \(httpResponse.statusCode)")
                }

                let decoder = JSONDecoder()
                let result = try decoder.decode(ReceiptParseResponse.self, from: data)

                if result.success {
                    print("✅ APIClient: Successfully parsed receipt with AI")
                } else {
                    print("❌ APIClient: AI parsing failed: \(result.error ?? "Unknown error")")
                }

                return result

            } catch let urlError as URLError {
                let transientCodes: [URLError.Code] = [.cancelled, .timedOut, .networkConnectionLost]
                if transientCodes.contains(urlError.code) && attempt < maxAttempts && !Task.isCancelled {
                    print("🔄 APIClient: Retrying AI parse request (attempt \(attempt)/\(maxAttempts))")
                    let delay = Double(attempt) * 0.4
                    try? await Task.sleep(nanoseconds: UInt64(delay * 1_000_000_000))
                    continue
                }
                throw NetworkError.unknown(urlError.localizedDescription)
            } catch {
                if attempt == maxAttempts {
                    throw error
                }
                print("🔄 APIClient: Retrying AI parse request due to error: \(error)")
                let delay = Double(attempt) * 0.4
                try? await Task.sleep(nanoseconds: UInt64(delay * 1_000_000_000))
                continue
            }
        }

        throw NetworkError.unknown(nil)
    }

    // MARK: - Debt Endpoints

    /// Get debt summary for a specific group
    func getGroupDebts(groupId: String) async throws -> [UserDebt] {
        return try await performRequest(
            endpoint: "/api/groups/\(groupId)/debts",
            method: .GET,
            responseType: [UserDebt].self
        )
    }

    // MARK: - Device Token Endpoints

    /// Register device token for push notifications
    func registerDeviceToken(_ request: RegisterDeviceTokenRequest) async throws -> DeviceTokenResponse {
        let body = try encodeBody(request)
        return try await performRequest(
            endpoint: "/api/device-token",
            method: .POST,
            body: body,
            responseType: DeviceTokenResponse.self
        )
    }

    /// Remove device token (for logout)
    func removeDeviceToken(_ request: RemoveDeviceTokenRequest) async throws -> DeviceTokenResponse {
        let body = try encodeBody(request)
        return try await performRequest(
            endpoint: "/api/device-token",
            method: .DELETE,
            body: body,
            responseType: DeviceTokenResponse.self
        )
    }
}


