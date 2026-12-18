import Foundation

/// Chỉ dùng trong bản Debug: mở thẳng một màn hình để CI chụp ảnh giao diện.
/// Ví dụ: xcrun simctl launch <sim> vn.bentic.bclean -uiSkipOnboarding YES -uiScreen duplicates
enum DebugLaunch {
    static var screen: String? {
        #if DEBUG
        return UserDefaults.standard.string(forKey: "uiScreen")
        #else
        return nil
        #endif
    }

    static var skipOnboarding: Bool {
        #if DEBUG
        return UserDefaults.standard.bool(forKey: "uiSkipOnboarding")
        #else
        return false
        #endif
    }

    static var autoRequestPhotos: Bool {
        #if DEBUG
        return UserDefaults.standard.bool(forKey: "uiAutoRequestPhotos")
        #else
        return false
        #endif
    }

    static var initialTab: Int {
        switch screen {
        case "swipe": return 1
        case "videos": return 2
        case "settings": return 3
        default: return 0
        }
    }

    static var initialPath: [CleanCategory] {
        guard let s = screen, let c = CleanCategory(rawValue: s) else { return [] }
        return [c]
    }
}
