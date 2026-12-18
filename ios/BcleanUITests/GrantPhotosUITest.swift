import XCTest

/// Chỉ dùng cho CI chụp màn hình: mở app và tự bấm "Cho phép truy cập toàn bộ ảnh" trên hộp thoại hệ thống.
final class GrantPhotosUITest: XCTestCase {
    private let allowLabels = [
        "Allow Full Access", "Allow Access to All Photos", "Allow",
        "Cho phép truy cập đầy đủ", "Cho phép truy cập tất cả ảnh", "Cho phép"
    ]

    func testGrantFullPhotoAccess() {
        let app = XCUIApplication()
        app.launchArguments = ["-uiSkipOnboarding", "YES", "-uiAutoRequestPhotos", "YES"]
        addUIInterruptionMonitor(withDescription: "Photos permission") { alert in
            for label in self.allowLabels where alert.buttons[label].exists {
                alert.buttons[label].tap()
                return true
            }
            return false
        }
        app.launch()

        let springboard = XCUIApplication(bundleIdentifier: "com.apple.springboard")
        for _ in 0..<15 {
            for label in allowLabels where springboard.buttons[label].exists {
                springboard.buttons[label].tap()
            }
            app.tap()
            sleep(1)
        }
    }
}
