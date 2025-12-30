//
//  PiDeliveryAppTests.swift
//  PiDeliveryAppTests
//
//  Main test file - individual tests are organized in subdirectories:
//  - Models/: Model decoding and property tests
//  - Networking/: API client and error handling tests
//  - Services/: Service mock tests
//

import Testing
@testable import PiDeliveryApp

// MARK: - Smoke Tests

@Suite("Smoke Tests")
struct SmokeTests {

    @Test("App compiles and imports correctly")
    func testAppImport() {
        // If this compiles, the import is working
        #expect(true)
    }
}
