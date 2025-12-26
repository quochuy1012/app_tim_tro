# 📸 HƯỚNG DẪN SETUP CLOUDINARY

## ✅ BẠN ĐÃ CÓ GÌ:

1. ✅ Package `cloudinary_public: ^0.21.0` đã được cài đặt
2. ✅ Service `CloudinaryService` đã sẵn sàng
3. ✅ Cloud Name: `didohfwhg`
4. ✅ Upload Preset: `flutter_unsigned_preset`

---

## 🔧 BƯỚC CẤU HÌNH CLOUDINARY:

### 1. Đăng nhập Cloudinary Dashboard
- Vào: https://console.cloudinary.com/
- Đăng nhập với tài khoản của bạn

### 2. Tạo Upload Preset

#### Cách 1: Tạo Preset trong Settings
1. Vào **Settings** → **Upload** 
2. Scroll xuống phần **Upload presets**
3. Click **Add upload preset**
4. Thiết lập:
   - **Name**: `flutter_unsigned_preset`
   - **Signing mode**: `Unsigned` ⚠️ **QUAN TRỌNG!**
   - **Folder**: `room_images` (optional)
5. Click **Save**

#### Cách 2: Dùng preset mặc định
- Cloudinary có preset unsigned mặc định, bạn có thể dùng tên khác

### 3. Kiểm tra Cloud Name
- Vào **Settings** → **Product environment**
- Xác nhận Cloud Name của bạn là: `didohfwhg`

---

## 💻 CÁCH SỬ DỤNG:

### 1. Upload Ảnh Đơn:

```dart
import 'services/cloudinary_service.dart';

// Chọn ảnh từ gallery
final ImagePicker picker = ImagePicker();
final XFile? image = await picker.pickImage(source: ImageSource.gallery);

if (image != null) {
  try {
    // Upload lên Cloudinary
    final String url = await CloudinaryService.uploadImage(File(image.path));
    print('URL ảnh: $url');
  } catch (e) {
    print('Lỗi: $e');
  }
}
```

### 2. Upload Nhiều Ảnh:

```dart
List<File> images = [...]; // List File
try {
  List<String> urls = await CloudinaryService.uploadImages(images);
  print('Đã upload ${urls.length} ảnh');
} catch (e) {
  print('Lỗi: $e');
}
```

### 3. Lấy Thumbnail:

```dart
String originalUrl = '...';
String thumbnailUrl = CloudinaryService.getThumbnailUrl(originalUrl);
// Ảnh resize về 300x300, chất lượng 80%
```

### 4. Tối Ưu Ảnh:

```dart
String originalUrl = '...';
String optimizedUrl = CloudinaryService.getOptimizedUrl(originalUrl);
// Ảnh resize về width 800px, chất lượng 85%
```

### 5. Transformations Tùy Chỉnh:

```dart
String transformedUrl = CloudinaryService.getTransformedUrl(
  originalUrl,
  width: 400,
  height: 300,
  crop: 'fill',
  quality: 90,
);
```

---

## ⚠️ LƯU Ý:

1. **Unsigned Preset**: Không thể xóa ảnh từ app, cần xóa qua dashboard
2. **Folder**: Ảnh sẽ được lưu trong folder `room_images/`
3. **Bảo mật**: Để xóa ảnh từ app, cần tạo Signed preset
4. **Free tier**: Cloudinary cho free 25GB storage + 25GB bandwidth/tháng

---

## 🧪 TEST THỬ:

Chạy app và thử upload ảnh tại màn hình Add Room. Nếu thành công, bạn sẽ thấy URL được in ra console.

---

## 📝 NẾU GẶP LỖI:

1. **403 Forbidden**: Upload preset chưa được set thành "Unsigned"
2. **401 Unauthorized**: Cloud Name sai
3. **Network error**: Kiểm tra kết nối internet
4. **File too large**: Ảnh quá lớn, tối đa ~10MB





