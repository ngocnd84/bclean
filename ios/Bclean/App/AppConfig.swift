import Foundation

/// Mọi thông số kinh doanh & kỹ thuật có thể chỉnh nằm ở đây.
enum AppConfig {
    // MARK: - In-App Purchase (phải khớp 100% với App Store Connect)
    static let weeklyID = "vn.bentic.bclean.weekly"
    static let yearlyID = "vn.bentic.bclean.yearly"
    static let lifetimeID = "vn.bentic.bclean.lifetime"
    /// Thứ tự hiển thị trên paywall — Trọn đời lên đầu vì đây là gói bán bằng voucher (mã ưu đãi)
    static let productOrder = [lifetimeID, yearlyID, weeklyID]

    // MARK: - Gói miễn phí (mô hình "freemium hào phóng")
    /// Số ảnh/video được xoá miễn phí mỗi ngày
    static let freeDeletesPerDay = 30
    /// Số video được nén miễn phí mỗi ngày
    static let freeCompressPerDay = 2

    // MARK: - Thuật toán (cần tinh chỉnh trên máy thật)
    /// Ảnh chụp cách nhau tối đa bao nhiêu giây thì xét "ảnh giống nhau"
    static let similarTimeWindow: TimeInterval = 90
    /// Ngưỡng khoảng cách Vision feature print (revision 1 — iOS 16)
    static let similarThresholdRev1: Float = 10.0
    /// Ngưỡng khoảng cách Vision feature print (revision 2 — iOS 17+)
    static let similarThresholdRev2: Float = 0.35
    /// Ảnh trùng: số bit khác nhau tối đa của dHash 64-bit (≤ 3)
    static let duplicateMaxHamming = 3
    /// Ảnh giống nhau: ngoài Vision còn phải giống bố cục (dHash lệch tối đa bao nhiêu bit) — ưu tiên an toàn, tránh gom nhầm
    static let similarMaxHamming = 16
    /// Ảnh mờ: phương sai Laplacian dưới ngưỡng này
    static let blurThreshold: Double = 60
    /// Video từ bao nhiêu MB thì coi là "video nặng"
    static let largeVideoBytes: Int64 = 50 * 1024 * 1024
    /// JPEG/PNG → HEIC thường nhẹ hơn khoảng 40–50% (dùng để ước tính)
    static let heicSavingPercent = 45
    /// Chất lượng HEIC khi chuyển (0…1)
    static let heicQuality: Double = 0.8

    // MARK: - Pháp lý & hỗ trợ (thay bằng domain thật trước khi nộp App Store)
    static let termsURL = URL(string: "https://bclean.vn/terms")!
    static let privacyURL = URL(string: "https://bclean.vn/privacy")!
    static let supportEmail = "support@bclean.vn"
    static let appStoreID = "0000000000" // điền sau khi tạo app trên App Store Connect
}
