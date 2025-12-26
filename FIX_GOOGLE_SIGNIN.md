# Hướng dẫn sửa lỗi Google Sign-In (ApiException: 7)

## Lỗi thường gặp:
```
PlatformException(network_error, com.google.android.gms.common.api.ApiException: 7:, null, null)
```

## Nguyên nhân:
Lỗi này thường xảy ra khi SHA-1/SHA-256 fingerprint chưa được thêm vào Firebase Console.

## Cách sửa:

### Bước 1: Lấy SHA-1 và SHA-256 fingerprint

**Cách 1: Sử dụng Android Studio**
1. Mở Android Studio
2. Mở project của bạn
3. Vào **Gradle** (bên phải màn hình)
4. Mở `android` > `app` > `Tasks` > `android` > `signingReport`
5. Double-click vào `signingReport`
6. Copy SHA-1 và SHA-256 từ kết quả (thường ở dòng `Variant: debug`)

**Cách 2: Sử dụng Command Line**
```bash
cd android
gradlew signingReport
```

Tìm dòng có `SHA1:` và `SHA256:` trong phần `Variant: debug`

**Cách 3: Sử dụng keytool (nếu đã có keystore)**
```bash
keytool -list -v -keystore ~/.android/debug.keystore -alias androiddebugkey -storepass android -keypass android
```

### Bước 2: Thêm SHA vào Firebase Console

1. Vào [Firebase Console](https://console.firebase.google.com)
2. Chọn project của bạn (`fir-206aa`)
3. Click vào **⚙️ Settings** (bánh răng) > **Project settings**
4. Scroll xuống phần **Your apps**
5. Tìm Android app (`com.example.demo`)
6. Click vào **Add fingerprint** hoặc icon **⋮** > **Add fingerprint**
7. Thêm cả **SHA-1** và **SHA-256**:
   - Paste SHA-1 vào ô đầu tiên
   - Paste SHA-256 vào ô thứ hai (nếu có)
8. Click **Save**

### Bước 3: Tải lại google-services.json

1. Trong Firebase Console, ở phần **Your apps**
2. Click vào icon **⋮** bên cạnh Android app
3. Chọn **Download google-services.json**
4. Thay thế file `android/app/google-services.json` bằng file mới tải về
5. Đảm bảo file có đúng package name: `com.example.demo`

### Bước 4: Rebuild app

```bash
flutter clean
flutter pub get
flutter run
```

### Bước 5: Test lại Google Sign-In

1. Chạy app
2. Thử đăng nhập bằng Google
3. Nếu vẫn lỗi, kiểm tra:
   - Internet connection
   - Firebase Console đã lưu SHA chưa
   - google-services.json đã được cập nhật chưa
   - Đã rebuild app chưa

## Lưu ý quan trọng:

- **SHA-1/SHA-256 cho Debug và Release khác nhau!**
  - Nếu test trên debug build, cần thêm SHA của debug keystore
  - Nếu build release, cần thêm SHA của release keystore

- **Cần thêm SHA cho cả 2 môi trường:**
  - Debug keystore (thường ở `~/.android/debug.keystore`)
  - Release keystore (nếu bạn có)

- **Sau khi thêm SHA, phải đợi vài phút** để Firebase cập nhật

## Kiểm tra SHA đã được thêm chưa:

1. Vào Firebase Console > Project Settings > Your apps
2. Xem phần **SHA certificate fingerprints**
3. Nếu thấy SHA-1 và SHA-256 của bạn đã có trong danh sách = OK

## Nếu vẫn lỗi:

1. Kiểm tra internet connection
2. Xóa cache: `flutter clean`
3. Xóa app trên thiết bị và cài lại
4. Kiểm tra lại google-services.json có đúng package name không
5. Đảm bảo Google Sign-In đã được enable trong Firebase Console:
   - Authentication > Sign-in method > Google > Enable

## Thông tin hiện tại:

- **Package name:** `com.example.demo`
- **Project ID:** `fir-206aa`
- **SHA-1 hiện tại trong google-services.json:** `e80fdde9ee0f6b8e81208cb0d44edef1b03a126b`

Nếu SHA-1 của bạn khác với SHA-1 trên, bạn cần thêm SHA-1 mới vào Firebase Console.


