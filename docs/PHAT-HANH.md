# Bclean — Hướng dẫn phát hành (bàn giao cho HieuTQ)

Code đã xong phần lập trình. Tài liệu này là các bước **cấu hình tài khoản** để đưa app lên App Store và Google Play, theo đúng thứ tự.

Giá đã chốt (11/12/2026):

| Gói | Product ID (giống nhau trên iOS & Android) | Giá VN |
|---|---|---|
| Trọn đời (mua 1 lần) | `vn.bentic.bclean.lifetime` | 99.000đ — voucher cư dân 49.000đ |
| Năm (tự gia hạn) | `vn.bentic.bclean.yearly` | 199.000đ |
| Tuần (tự gia hạn, dùng thử 3 ngày) | `vn.bentic.bclean.weekly` | 49.000đ |

> Luật VN (Nghị định 128/2024): giảm giá khuyến mại tối đa 50% giá ngay trước khuyến mại → 99.000đ → 49.000đ là hợp lệ. **Không** đổi giá niêm yết ngay trước chiến dịch.

---

## 0. Kho code

- GitHub: `github.com/ngocnd84/bclean` — nơi chạy build tự động (GitHub Actions).
- GitLab: `gitlab.com/bentic-joint-stock-company-group/bclean` — bản lưu của công ty.
- Đồng bộ tự động GitHub → GitLab (làm 1 lần):
  1. gitlab.com → ảnh đại diện → **Edit profile → Access tokens → Add new token**: tên `bclean-mirror`, hạn 1 năm, chỉ tick **write_repository** → Create → copy token.
  2. github.com/ngocnd84/bclean → **Settings → Secrets and variables → Actions → New repository secret**: Name `GITLAB_TOKEN`, Secret = token vừa copy.
  3. GitHub → **Actions → "Đồng bộ sang GitLab" → Run workflow**. Từ đó mỗi lần đẩy code lên GitHub, bản sao tự sang GitLab.
  - Token cá nhân hết hạn sau 1 năm → tạo lại và cập nhật secret.

## 1. Website chính sách (bắt buộc với cả 2 store)

Thư mục `web/` có sẵn trang chủ, `privacy.html`, `terms.html`.

1. Cloudflare Pages → tạo project từ repo GitHub, thư mục build: `web`, không cần lệnh build.
2. Gắn domain `bclean.vn` (hoặc domain khác — nếu khác thì sửa `termsURL`, `privacyURL` trong `ios/Bclean/App/AppConfig.swift` và `PRIVACY_URL`, `TERMS_URL` trong `android/.../core/Models.kt`).
3. Tạo hộp thư `support@bclean.vn`.

## 2. iPhone — App Store

### 2.1 App Store Connect
1. **Apps → +** → New App: Bundle ID `vn.bentic.bclean`, tên gợi ý: *Bclean: Dọn dung lượng ảnh*.
2. **In-App Purchases → +** → *Non-Consumable* `vn.bentic.bclean.lifetime`, giá 99.000đ, **bật Family Sharing**.
3. **Subscriptions** → tạo group *Bclean Pro*:
   - `vn.bentic.bclean.yearly` — 1 năm, 199.000đ, bật Family Sharing.
   - `vn.bentic.bclean.weekly` — 1 tuần, 49.000đ, Introductory Offer: *Free trial 3 days*.
4. **App Privacy** → *Data Not Collected*. Privacy Policy URL: `https://bclean.vn/privacy.html`.
5. Ghi chú cho người duyệt (App Review notes): *"Bclean scans the photo library on-device to find duplicates, similar photos, screenshots, blurry photos and large videos. Nothing is uploaded. Deletions always go through the iOS confirmation dialog."* — **Không** dùng chữ "tăng tốc / boost / làm mát / dọn rác hệ thống" trong mô tả và ảnh chụp màn hình.

### 2.2 Đẩy bản build lên TestFlight (tự động)
1. App Store Connect → **Users and Access → Integrations → App Store Connect API → +**, quyền **Admin** → tải file `AuthKey_XXXX.p8` (chỉ tải được 1 lần).
2. GitHub repo → Secrets → thêm 4 secret:
   - `APPLE_TEAM_ID` — developer.apple.com → Membership → Team ID
   - `ASC_KEY_ID` — Key ID vừa tạo
   - `ASC_ISSUER_ID` — Issuer ID ở trang Integrations
   - `ASC_KEY_P8_BASE64` — chạy `base64 -i AuthKey_XXXX.p8 | pbcopy` trên Mac rồi dán
3. GitHub → **Actions → "iOS – TestFlight (chạy tay)" → Run workflow**. 10–30 phút sau bản build có trong TestFlight.
4. Sau khi app có ID trên App Store Connect: sửa `appStoreID` trong `ios/Bclean/App/AppConfig.swift`.

### 2.3 Voucher cư dân Royal City (sau khi app được duyệt)
Chỉ tạo được khi app ở trạng thái *Ready for Distribution* và gói Trọn đời đã *Approved*.

1. In-App Purchases → `vn.bentic.bclean.lifetime` → **Offer Codes → Create Offer**: giá 49.000đ, khách hàng: tất cả, hạn: theo chiến dịch.
2. Tạo **Custom Code** cho từng kênh để đo hiệu quả: `RCZALO`, `RCTHANGMAY`, `RCBOOTH` — đặt giới hạn lượt (tổng ~6.000).
3. Link QR cho từng mã: `https://apps.apple.com/redeem?ctx=offercodes&id=<APP_ID>&code=RCZALO`
4. **Thử 2–3 lượt thật trước khi in ấn.** Diễn đàn Apple có báo lỗi *"This promotional offer is not available"* với mã cho gói mua 1 lần. Nếu gặp: dự phòng là tạm hạ giá Trọn đời ở VN trong thời gian chiến dịch (không ghi "giảm từ ..." trên tờ rơi).
5. Trong app: người dùng bấm **"Có mã ưu đãi? Nhập mã"** (màn hình Pro) hoặc **Cài đặt → Nhập mã ưu đãi**.

## 3. Android — Google Play

### 3.1 Khoá ký ứng dụng (làm 1 lần, giữ cẩn thận)
Trên máy có Java:
```bash
keytool -genkeypair -v -keystore bclean-upload.jks -alias bclean -keyalg RSA -keysize 2048 -validity 10000
base64 -i bclean-upload.jks | pbcopy     # macOS
```
GitHub repo → Secrets → thêm: `ANDROID_KEYSTORE_BASE64` (chuỗi vừa copy), `ANDROID_KEYSTORE_PASSWORD`, `ANDROID_KEY_ALIAS` (= `bclean`), `ANDROID_KEY_PASSWORD`.
Lưu file `.jks` + mật khẩu vào password manager của công ty. **Mất file này là không cập nhật app được nữa** (trừ khi xin Google reset upload key).

### 3.2 Build bản phát hành
GitHub → **Actions → "Android – bản phát hành (AAB cho Google Play)" → Run workflow** (hoặc gắn tag `v1.0.0`). Tải file `.aab` trong mục Artifacts.

### 3.3 Play Console
1. **Tạo ứng dụng** → package `vn.bentic.bclean` → bật **Play App Signing**.
2. **Monetize → Products → One-time products**: `vn.bentic.bclean.lifetime`, 99.000đ.
3. **Subscriptions**: `vn.bentic.bclean.yearly` (base plan 1 năm, 199.000đ); `vn.bentic.bclean.weekly` (base plan 1 tuần, 49.000đ + offer *Free trial 3 ngày*).
4. **Setup → License testing**: thêm Gmail người test để mua thử không mất tiền.
5. **Testing → Internal testing** → tải file `.aab` → gửi link cho người test.
6. **App content**:
   - Data safety: *Không thu thập, không chia sẻ dữ liệu*.
   - **Quyền Ảnh và video** (READ_MEDIA_IMAGES / READ_MEDIA_VIDEO): Google yêu cầu khai báo vì sao cần truy cập toàn bộ thư viện. Lý do: *chức năng cốt lõi là quét toàn bộ thư viện để tìm ảnh trùng, ảnh giống nhau, video lớn; không thể dùng Photo Picker*.
   - Privacy policy: `https://bclean.vn/privacy.html`.
7. Voucher trên Android: mã khuyến mãi của Google Play chỉ cho **miễn phí** sản phẩm. Muốn bán 49.000đ cho cư dân dùng Android thì tạo *ưu đãi giảm giá* cho sản phẩm Trọn đời trong thời gian chiến dịch — app tự chọn ưu đãi rẻ nhất mà người dùng được hưởng.

## 4. Đo lường chiến dịch Royal City (30 ngày)

- App Store Connect → Offer Codes: số lượt dùng theo từng mã (RCZALO / RCTHANGMAY / RCBOOTH).
- Ngưỡng: **≥ 300 hộ dùng mã** → mở rộng khu khác; **< 100** → xem lại sản phẩm/kênh.

## 5. Checklist trước khi bấm "Submit for Review"

- [ ] Trang privacy/terms truy cập được bằng điện thoại
- [ ] Đã mua thử bằng tài khoản Sandbox (iOS) / License tester (Android): mua, khôi phục, nhập mã
- [ ] Đã thử trên máy thật có ≥ 5.000 ảnh: quét xong, xoá, nén video, chuyển HEIC, chuyển Live Photo
- [ ] Ảnh chụp màn hình store là ảnh thật của app, có tiếng Việt
- [ ] Repo + tài khoản store + keystore + API key đều đứng tên công ty, lưu trong password manager chung
