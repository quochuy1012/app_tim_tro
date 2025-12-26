import 'package:firebase_database/firebase_database.dart';
import '../models/room_model.dart';

class PriceAlert {
  final String id;
  final String userId;
  final String? province;
  final String? district;
  final String? ward;
  final String? street;
  final double? maxPrice;
  final double? minPrice;
  final double? minArea;
  final double? maxArea;
  final List<String> amenities;
  final int createdAt;

  PriceAlert({
    required this.id,
    required this.userId,
    this.province,
    this.district,
    this.ward,
    this.street,
    this.maxPrice,
    this.minPrice,
    this.minArea,
    this.maxArea,
    this.amenities = const [],
    required this.createdAt,
  });

  factory PriceAlert.fromMap(String id, Map<dynamic, dynamic> map) {
    return PriceAlert(
      id: id,
      userId: map['userId'] ?? '',
      province: map['province'],
      district: map['district'],
      ward: map['ward'],
      street: map['street'],
      maxPrice: map['maxPrice']?.toDouble(),
      minPrice: map['minPrice']?.toDouble(),
      minArea: map['minArea']?.toDouble(),
      maxArea: map['maxArea']?.toDouble(),
      amenities: List<String>.from(map['amenities'] ?? []),
      createdAt: map['createdAt'] ?? 0,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'province': province,
      'district': district,
      'ward': ward,
      'street': street,
      'maxPrice': maxPrice,
      'minPrice': minPrice,
      'minArea': minArea,
      'maxArea': maxArea,
      'amenities': amenities,
      'createdAt': createdAt,
    };
  }

  /// Kiểm tra phòng có khớp với alert không
  bool matches(Room room) {
    if (province != null && room.province != province) return false;
    if (district != null && room.district != district) return false;
    if (ward != null && room.ward != ward) return false;
    if (street != null && !room.address.toLowerCase().contains(street!.toLowerCase())) return false;
    if (maxPrice != null && room.price > maxPrice!) return false;
    if (minPrice != null && room.price < minPrice!) return false;
    if (minArea != null && room.area < minArea!) return false;
    if (maxArea != null && room.area > maxArea!) return false;
    if (amenities.isNotEmpty) {
      // Kiểm tra xem phòng có chứa ít nhất một tiện ích được yêu cầu không
      final hasAnyAmenity = amenities.any((amenity) => room.amenities.contains(amenity));
      if (!hasAnyAmenity) return false;
    }
    return true;
  }
}

class PriceAlertService {
  static final DatabaseReference _dbRef = FirebaseDatabase.instance.ref();

  /// Tạo price alert mới
  static Future<String?> createAlert({
    required String userId,
    String? province,
    String? district,
    String? ward,
    String? street,
    double? minPrice,
    double? maxPrice,
    double? minArea,
    double? maxArea,
    List<String> amenities = const [],
  }) async {
    try {
      final alertRef = _dbRef.child('priceAlerts').push();
      final alert = PriceAlert(
        id: alertRef.key!,
        userId: userId,
        province: province,
        district: district,
        ward: ward,
        street: street,
        minPrice: minPrice,
        maxPrice: maxPrice,
        minArea: minArea,
        maxArea: maxArea,
        amenities: amenities,
        createdAt: DateTime.now().millisecondsSinceEpoch,
      );

      await alertRef.set(alert.toMap());
      return alert.id;
    } catch (e) {
      print('❌ Error creating price alert: $e');
      return null;
    }
  }

  /// Lấy tất cả alerts của user
  static Future<List<PriceAlert>> getUserAlerts(String userId) async {
    try {
      final snapshot = await _dbRef
          .child('priceAlerts')
          .orderByChild('userId')
          .equalTo(userId)
          .once();

      if (!snapshot.snapshot.exists) return [];

      final alerts = <PriceAlert>[];
      final data = snapshot.snapshot.value as Map;

      for (var entry in data.entries) {
        alerts.add(PriceAlert.fromMap(entry.key, entry.value as Map));
      }

      return alerts;
    } catch (e) {
      print('❌ Error getting user alerts: $e');
      return [];
    }
  }

  /// Xóa alert
  static Future<bool> deleteAlert(String alertId) async {
    try {
      await _dbRef.child('priceAlerts').child(alertId).remove();
      return true;
    } catch (e) {
      print('❌ Error deleting alert: $e');
      return false;
    }
  }

  /// Kiểm tra và gửi thông báo khi có phòng mới khớp
  static Future<void> checkAndNotifyNewRoom(Room room) async {
    try {
      // Lấy tất cả alerts
      final snapshot = await _dbRef.child('priceAlerts').once();
      if (!snapshot.snapshot.exists) return;

      final data = snapshot.snapshot.value as Map;
      final matchingAlerts = <PriceAlert>[];

      for (var entry in data.entries) {
        final alert = PriceAlert.fromMap(entry.key, entry.value as Map);
        if (alert.matches(room)) {
          matchingAlerts.add(alert);
        }
      }

      // Tạo thông báo cho mỗi user có alert khớp
      for (var alert in matchingAlerts) {
        await _createNotification(alert.userId, room);
      }
    } catch (e) {
      print('❌ Error checking price alerts: $e');
    }
  }

  static Future<void> _createNotification(String userId, Room room) async {
    try {
      final notificationRef = _dbRef.child('notifications').push();
      await notificationRef.set({
        'userId': userId,
        'type': 'price_alert',
        'title': 'Có phòng mới phù hợp với bạn!',
        'content': 'Phòng "${room.title}" có giá ${room.price.toStringAsFixed(0)}₫ tại ${room.district}',
        'roomId': room.id,
        'timestamp': DateTime.now().millisecondsSinceEpoch,
        'read': false,
      });
    } catch (e) {
      print('❌ Error creating notification: $e');
    }
  }
}

