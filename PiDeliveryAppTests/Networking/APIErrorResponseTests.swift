//
//  APIErrorResponseTests.swift
//  PiDeliveryAppTests
//
//  Tests for API error response parsing
//

import Testing
import Foundation
@testable import PiDeliveryApp

// MARK: - Simple String Error Tests

@Suite("APIErrorResponse Simple Strings")
struct APIErrorResponseSimpleStringTests {

    @Test("Parses simple detail string")
    func testSimpleDetailString() throws {
        let json = """
        {"detail": "User not found"}
        """
        let data = json.data(using: .utf8)!

        let response = try JSONDecoder().decode(APIErrorResponse.self, from: data)

        #expect(response.message == "User not found")
    }

    @Test("Parses top-level message field")
    func testTopLevelMessage() throws {
        let json = """
        {"message": "Something went wrong"}
        """
        let data = json.data(using: .utf8)!

        let response = try JSONDecoder().decode(APIErrorResponse.self, from: data)

        #expect(response.message == "Something went wrong")
    }

    @Test("Parses top-level error field")
    func testTopLevelError() throws {
        let json = """
        {"error": "Internal server error"}
        """
        let data = json.data(using: .utf8)!

        let response = try JSONDecoder().decode(APIErrorResponse.self, from: data)

        #expect(response.message == "Internal server error")
    }
}

// MARK: - Nested Error Object Tests

@Suite("APIErrorResponse Nested Objects")
struct APIErrorResponseNestedObjectTests {

    @Test("Parses nested detail with message field")
    func testNestedDetailMessage() throws {
        let json = """
        {
            "detail": {
                "error": "Permission denied",
                "message": "You need permission to upload",
                "required_permission": "service.filevault.write"
            }
        }
        """
        let data = json.data(using: .utf8)!

        let response = try JSONDecoder().decode(APIErrorResponse.self, from: data)

        #expect(response.message == "You need permission to upload")
    }

    @Test("Parses nested detail with only error field")
    func testNestedDetailErrorOnly() throws {
        let json = """
        {
            "detail": {
                "error": "Access denied"
            }
        }
        """
        let data = json.data(using: .utf8)!

        let response = try JSONDecoder().decode(APIErrorResponse.self, from: data)

        #expect(response.message == "Access denied")
    }

    @Test("Prefers message over error in nested detail")
    func testNestedPrefersMessage() throws {
        let json = """
        {
            "detail": {
                "error": "generic_error",
                "message": "Human readable message"
            }
        }
        """
        let data = json.data(using: .utf8)!

        let response = try JSONDecoder().decode(APIErrorResponse.self, from: data)

        #expect(response.message == "Human readable message")
    }
}

// MARK: - Fallback Tests

@Suite("APIErrorResponse Fallbacks")
struct APIErrorResponseFallbackTests {

    @Test("Returns 'Unknown error' for empty object")
    func testEmptyObject() throws {
        let json = """
        {}
        """
        let data = json.data(using: .utf8)!

        let response = try JSONDecoder().decode(APIErrorResponse.self, from: data)

        #expect(response.message == "Unknown error")
    }

    @Test("Returns 'Unknown error' for unrecognized fields")
    func testUnrecognizedFields() throws {
        let json = """
        {"code": 500, "status": "error"}
        """
        let data = json.data(using: .utf8)!

        let response = try JSONDecoder().decode(APIErrorResponse.self, from: data)

        #expect(response.message == "Unknown error")
    }
}

// MARK: - APIError Tests

@Suite("APIError Error Descriptions")
struct APIErrorDescriptionTests {

    @Test("invalidResponse has user-friendly message")
    func testInvalidResponse() {
        let error = APIError.invalidResponse

        #expect(error.errorDescription == "Unable to connect to server")
    }

    @Test("unauthorized has user-friendly message")
    func testUnauthorized() {
        let error = APIError.unauthorized

        #expect(error.errorDescription == "Please sign in to continue")
    }

    @Test("forbidden with message shows message")
    func testForbiddenWithMessage() {
        let error = APIError.forbidden("You need admin access")

        #expect(error.errorDescription == "You need admin access")
    }

    @Test("forbidden without message shows default")
    func testForbiddenWithoutMessage() {
        let error = APIError.forbidden("")

        #expect(error.errorDescription == "You don't have permission for this action")
    }

    @Test("notFound with message shows message")
    func testNotFoundWithMessage() {
        let error = APIError.notFound("File was deleted")

        #expect(error.errorDescription == "File was deleted")
    }

    @Test("notFound without message shows default")
    func testNotFoundWithoutMessage() {
        let error = APIError.notFound("")

        #expect(error.errorDescription == "The requested item was not found")
    }

    @Test("insufficientStorage has user-friendly message")
    func testInsufficientStorage() {
        let error = APIError.insufficientStorage

        #expect(error.errorDescription == "Not enough storage space on the server")
    }

    @Test("decodingError includes context")
    func testDecodingError() {
        let error = APIError.decodingError("Missing 'id' field")

        #expect(error.errorDescription?.contains("Missing 'id' field") == true)
    }

    @Test("serverError with message shows message")
    func testServerErrorWithMessage() {
        let error = APIError.serverError(statusCode: 500, message: "Database connection failed")

        #expect(error.errorDescription == "Database connection failed")
    }

    @Test("serverError with unknown message shows status code")
    func testServerErrorWithUnknownMessage() {
        let error = APIError.serverError(statusCode: 503, message: "Unknown error")

        #expect(error.errorDescription == "Server error (503)")
    }
}
