// Copyright (c) 2026 AeroSpaceBar by Ronen Druker.

import Domain
import Nimble
import XCTest

final class WindowIdentityTests: XCTestCase {
    func testDecodesNumericNativeWindowID() throws {
        let window = try decode(
            #"{"window-id":10,"window-id-native":900,"window-title":"A","app-name":"App","workspace":"1"}"#
        )
        expect(window.id) == 10
        expect(window.nativeID) == 900
    }

    func testDecodesStringNativeWindowID() throws {
        let window = try decode(
            #"{"window-id":10,"window-id-native":"901","window-title":"A","app-name":"App","workspace":"1"}"#
        )
        expect(window.nativeID) == 901
    }

    func testInvalidNativeWindowIDFallsBackToNil() throws {
        for value in ["0", "-1", "\"invalid\"", "null"] {
            let json = "{\"window-id\":10,\"window-id-native\":\(value)," +
                "\"window-title\":\"A\",\"app-name\":\"App\",\"workspace\":\"1\"}"
            let window = try decode(json)
            expect(window.nativeID).to(beNil())
            expect(window.id) == 10
        }
    }

    func testLegacyWindowJSONStillDecodes() throws {
        let window = try decode(#"{"window-id":10,"window-title":"A","app-name":"App","workspace":"1"}"#)
        expect(window.nativeID).to(beNil())
    }

    private func decode(_ json: String) throws -> Window {
        try JSONDecoder().decode(Window.self, from: Data(json.utf8))
    }
}
