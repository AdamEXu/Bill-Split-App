//
//  NetworkError.swift
//  Bill Split App
//
//  Created by Adam Xu on 9/26/25.
//

import Foundation

/// Represents different types of network errors that can occur
enum NetworkError: LocalizedError, Equatable {
    case invalidURL
    case noData
    case decodingError(String)
    case encodingError(String)
    case httpError(Int, String?)
    case unauthorized
    case forbidden
    case notFound
    case serverError(String?)
    case networkUnavailable
    case timeout
    case cancelled
    case unknown(String?)
    
    var errorDescription: String? {
        switch self {
        case .invalidURL:
            return "Invalid URL"
        case .noData:
            return "No data received"
        case .decodingError(let message):
            return "Failed to decode response: \(message)"
        case .encodingError(let message):
            return "Failed to encode request: \(message)"
        case .httpError(let code, let message):
            return "HTTP Error \(code): \(message ?? "Unknown error")"
        case .unauthorized:
            return "Unauthorized. Please sign in again."
        case .forbidden:
            return "Access forbidden"
        case .notFound:
            return "Resource not found"
        case .serverError(let message):
            return "Server error: \(message ?? "Unknown server error")"
        case .networkUnavailable:
            return "Network unavailable. Please check your connection."
        case .timeout:
            return "Request timed out"
        case .cancelled:
            return "Request cancelled"
        case .unknown(let message):
            return "Unknown error: \(message ?? "Something went wrong")"
        }
    }
    
    var recoverySuggestion: String? {
        switch self {
        case .unauthorized:
            return "Please sign in again to continue."
        case .networkUnavailable:
            return "Check your internet connection and try again."
        case .timeout:
            return "The request took too long. Please try again."
        case .serverError:
            return "The server is experiencing issues. Please try again later."
        default:
            return "Please try again."
        }
    }
    
    /// Whether this error suggests the user should be signed out
    var shouldSignOut: Bool {
        switch self {
        case .unauthorized:
            return true
        default:
            return false
        }
    }
    
    /// Whether this error is likely temporary and worth retrying
    var isRetryable: Bool {
        switch self {
        case .networkUnavailable, .timeout, .serverError:
            return true
        case .httpError(let code, _):
            return code >= 500 // Server errors are retryable
        case .cancelled:
            return false
        default:
            return false
        }
    }
}

/// Response wrapper for API responses that include error information
struct APIResponse<T: Codable>: Codable {
    let success: Bool?
    let message: String?
    let error: String?
    let data: T?
    
    init(data: T) {
        self.success = true
        self.message = nil
        self.error = nil
        self.data = data
    }
    
    init(error: String) {
        self.success = false
        self.message = nil
        self.error = error
        self.data = nil
    }
}

/// Generic error response from the API
struct APIErrorResponse: Codable {
    let error: String
    let message: String?
    
    var displayMessage: String {
        message ?? error
    }
}
