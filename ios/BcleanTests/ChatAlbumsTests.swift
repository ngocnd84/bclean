import XCTest
@testable import Bclean

final class ChatAlbumsTests: XCTestCase {
    func testMatchesChatApps() {
        XCTAssertTrue(ChatAlbums.matches(title: "Zalo"))
        XCTAssertTrue(ChatAlbums.matches(title: "Messenger"))
        XCTAssertTrue(ChatAlbums.matches(title: "Telegram Images"))
        XCTAssertTrue(ChatAlbums.matches(title: "WhatsApp"))
        XCTAssertTrue(ChatAlbums.matches(title: "LINE"))
    }

    func testIgnoresOtherAlbums() {
        XCTAssertFalse(ChatAlbums.matches(title: nil))
        XCTAssertFalse(ChatAlbums.matches(title: "Gia đình"))
        XCTAssertFalse(ChatAlbums.matches(title: "Timeline"))
        XCTAssertFalse(ChatAlbums.matches(title: "Signal processing"))
    }
}
