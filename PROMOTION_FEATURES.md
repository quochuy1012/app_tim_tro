# 🎁 Hệ Thống Khuyến Mãi & Tính Năng Thu Hút Khách Hàng

## ✅ Đã Triển Khai

### 1. 🎯 Hệ Thống Điểm Thưởng (Loyalty Points)
- **Tích điểm tự động** khi:
  - ✅ Đăng bài phòng trọ: 50 điểm (100 điểm cho bài đầu tiên)
  - ✅ Đánh giá phòng: 20 điểm
  - ✅ Đặt lịch xem phòng: 10 điểm
  - ✅ Giới thiệu bạn bè: 100 điểm
  - ✅ Đăng ký mới: 30 điểm

- **Hệ thống hạng**:
  - 🥉 Đồng (0-99 điểm)
  - 🥈 Bạc (100-499 điểm)
  - 🥇 Vàng (500-1999 điểm)
  - 💎 Bạch Kim (2000+ điểm)

- **Đổi quà**:
  - Giảm 10.000đ: 50 điểm
  - Giảm 20.000đ: 100 điểm
  - Giảm 50.000đ: 250 điểm
  - Gói Premium 7 ngày: 200 điểm

**File**: `lib/loyalty_points_page.dart`, `lib/services/loyalty_points_service.dart`

### 2. 🏷️ Chương Trình "Phòng Mới Giảm Giá"
- **Tự động giảm 10%** cho phòng mới đăng trong 7 ngày
- **Badge "MỚI"** hiển thị trên phòng
- **Tự động tính giá** sau giảm

**File**: `lib/services/promotion_service.dart`, `lib/widgets/promotion_badge.dart`

### 3. 🔥 Badge "HOT" cho Phòng Nổi Bật
- **Tự động** hiển thị badge "HOT" cho phòng có ≥100 lượt xem
- **Badge "PREMIUM"** cho phòng đánh giá ≥4.5⭐ với ≥5 đánh giá

**File**: `lib/services/promotion_service.dart`

### 4. 📊 Tính Năng "So Sánh Phòng"
- **So sánh** nhiều phòng cùng lúc
- **Hiển thị**: Giá, diện tích, địa chỉ, đánh giá, lượt xem, tiện ích
- **Highlight** giá trị tốt nhất

**File**: `lib/compare_rooms_page.dart`

### 5. 🎁 Chương Trình "Đánh Giá Nhận Quà"
- **Tự động tặng 20 điểm** khi đánh giá phòng
- **Tích hợp** vào hệ thống điểm thưởng

**File**: Đã tích hợp vào `lib/review_page.dart`

### 6. 👥 Chương Trình "Giới Thiệu Bạn Bè"
- **Mã giới thiệu** tự động cho mỗi user
- **Tặng 100 điểm** cho người giới thiệu
- **Tặng 30 điểm** cho người được giới thiệu
- **Field nhập mã** trong form đăng ký

**File**: `lib/services/referral_service.dart`, Đã tích hợp vào `lib/register_page.dart`

### 7. 🔍 Tính Năng "Phòng Tương Tự"
- **Gợi ý phòng** dựa trên:
  - Cùng quận/huyện
  - Giá tương đồng
  - Diện tích tương đồng
  - Tiện ích tương tự

**File**: `lib/services/promotion_service.dart` (method `getSimilarRooms`)

### 8. 🔔 Tính Năng "Thông Báo Giá Tốt"
- **Tạo alert** với tiêu chí:
  - Tỉnh/Thành phố
  - Quận/Huyện
  - Giá tối đa
  - Diện tích tối thiểu
- **Tự động thông báo** khi có phòng mới khớp

**File**: `lib/price_alert_page.dart`, `lib/services/price_alert_service.dart`

## 🚀 Cách Sử Dụng

### Để thêm vào Home Page:
```dart
// Thêm vào navigation
Navigator.push(
  context,
  MaterialPageRoute(builder: (_) => const LoyaltyPointsPage()),
);

// Thêm vào navigation
Navigator.push(
  context,
  MaterialPageRoute(builder: (_) => const PriceAlertPage()),
);
```

### Để hiển thị badge trên phòng:
```dart
import 'widgets/promotion_badge.dart';
import 'services/promotion_service.dart';

// Trong room card
final badges = PromotionService.getRoomBadges(room);
Row(
  children: badges.map((badge) => 
    PromotionBadge(type: badge)
  ).toList(),
)
```

### Để so sánh phòng:
```dart
Navigator.push(
  context,
  MaterialPageRoute(
    builder: (_) => CompareRoomsPage(rooms: selectedRooms),
  ),
);
```

## 📝 Lưu Ý

1. **Tất cả tính năng đã được tích hợp** vào các chức năng hiện có
2. **Điểm thưởng tự động** được cộng khi:
   - Đăng bài (add_room_page.dart)
   - Đánh giá (review_page.dart)
   - Đặt lịch (booking_page.dart)
   - Đăng ký (register_page.dart)

3. **Cần thêm vào navigation**:
   - Loyalty Points Page
   - Price Alert Page
   - Compare Rooms (từ room list)

## 🎯 Kết Quả Mong Đợi

- ✅ **Tăng engagement** với hệ thống điểm thưởng
- ✅ **Tăng số lượng đăng ký** với chương trình giới thiệu
- ✅ **Tăng số lượng đánh giá** với phần thưởng
- ✅ **Tăng lượt xem** với phòng mới giảm giá
- ✅ **Cải thiện UX** với so sánh phòng và phòng tương tự
- ✅ **Tăng retention** với thông báo giá tốt



