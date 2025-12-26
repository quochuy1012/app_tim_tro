import 'package:firebase_database/firebase_database.dart';
import '../models/loyalty_points_model.dart';

class LoyaltyPointsService {
  static final DatabaseReference _dbRef = FirebaseDatabase.instance.ref();

  // Điểm thưởng cho các hành động
  static const int POINTS_POST_ROOM = 50; // Đăng bài phòng
  static const int POINTS_REVIEW = 20; // Đánh giá phòng
  static const int POINTS_BOOKING = 10; // Đặt lịch xem phòng
  static const int POINTS_REFERRAL = 100; // Giới thiệu bạn bè
  static const int POINTS_NEW_USER = 30; // Đăng ký tài khoản mới
  static const int POINTS_FIRST_POST = 100; // Đăng bài đầu tiên

  /// Lấy thông tin điểm thưởng của user
  static Future<LoyaltyPoints?> getPoints(String userId) async {
    try {
      final snapshot = await _dbRef.child('loyaltyPoints').child(userId).get();
      if (snapshot.exists) {
        return LoyaltyPoints.fromMap(userId, snapshot.value as Map);
      }
      // Tạo mới nếu chưa có
      return await _createPoints(userId);
    } catch (e) {
      print('❌ Error getting points: $e');
      return null;
    }
  }

  /// Tạo tài khoản điểm thưởng mới
  static Future<LoyaltyPoints> _createPoints(String userId) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    final points = LoyaltyPoints(
      userId: userId,
      totalPoints: 0,
      availablePoints: 0,
      usedPoints: 0,
      tier: 'bronze',
      createdAt: now,
      lastUpdated: now,
    );

    await _dbRef.child('loyaltyPoints').child(userId).set(points.toMap());
    return points;
  }

  /// Thêm điểm thưởng
  static Future<bool> addPoints({
    required String userId,
    required int points,
    required String reason,
    String? description,
  }) async {
    try {
      final pointsData = await getPoints(userId);
      if (pointsData == null) return false;

      final newTotalPoints = pointsData.totalPoints + points;
      final newAvailablePoints = pointsData.availablePoints + points;

      // Kiểm tra và nâng cấp tier
      final newTier = _calculateTier(newTotalPoints);

      // Tạo transaction
      final transactionRef = _dbRef
          .child('loyaltyPoints')
          .child(userId)
          .child('transactions')
          .push();
      final transaction = PointsTransaction(
        id: transactionRef.key!,
        type: 'earned',
        points: points,
        reason: reason,
        description: description,
        timestamp: DateTime.now().millisecondsSinceEpoch,
      );

      // Cập nhật points
      await _dbRef.child('loyaltyPoints').child(userId).update({
        'totalPoints': newTotalPoints,
        'availablePoints': newAvailablePoints,
        'tier': newTier,
        'lastUpdated': DateTime.now().millisecondsSinceEpoch,
      });

      // Lưu transaction
      await transactionRef.set(transaction.toMap());

      return true;
    } catch (e) {
      print('❌ Error adding points: $e');
      return false;
    }
  }

  /// Sử dụng điểm thưởng
  static Future<bool> usePoints({
    required String userId,
    required int points,
    required String reason,
    String? description,
  }) async {
    try {
      final pointsData = await getPoints(userId);
      if (pointsData == null) return false;

      if (pointsData.availablePoints < points) {
        return false; // Không đủ điểm
      }

      final newAvailablePoints = pointsData.availablePoints - points;
      final newUsedPoints = pointsData.usedPoints + points;

      // Tạo transaction
      final transactionRef = _dbRef
          .child('loyaltyPoints')
          .child(userId)
          .child('transactions')
          .push();
      final transaction = PointsTransaction(
        id: transactionRef.key!,
        type: 'used',
        points: -points,
        reason: reason,
        description: description,
        timestamp: DateTime.now().millisecondsSinceEpoch,
      );

      // Cập nhật points
      await _dbRef.child('loyaltyPoints').child(userId).update({
        'availablePoints': newAvailablePoints,
        'usedPoints': newUsedPoints,
        'lastUpdated': DateTime.now().millisecondsSinceEpoch,
      });

      // Lưu transaction
      await transactionRef.set(transaction.toMap());

      return true;
    } catch (e) {
      print('❌ Error using points: $e');
      return false;
    }
  }

  /// Tính tier dựa trên tổng điểm
  static String _calculateTier(int totalPoints) {
    if (totalPoints >= 2000) return 'platinum';
    if (totalPoints >= 500) return 'gold';
    if (totalPoints >= 100) return 'silver';
    return 'bronze';
  }

  /// Tự động thêm điểm khi đăng bài
  /// Trả về số điểm đã tích để hiển thị thông báo
  static Future<int> onPostRoom(String userId, bool isFirstPost) async {
    final points = isFirstPost ? POINTS_FIRST_POST : POINTS_POST_ROOM;
    final success = await addPoints(
      userId: userId,
      points: points,
      reason: isFirstPost ? 'first_post' : 'post_room',
      description: isFirstPost
          ? 'Đăng bài đầu tiên - Tặng ${points} điểm!'
          : 'Đăng bài phòng trọ - Tặng ${points} điểm',
    );
    return success ? points : 0;
  }

  /// Tự động thêm điểm khi đánh giá
  /// Trả về số điểm đã tích để hiển thị thông báo
  static Future<int> onReview(String userId) async {
    final success = await addPoints(
      userId: userId,
      points: POINTS_REVIEW,
      reason: 'review',
      description: 'Đánh giá phòng - Tặng ${POINTS_REVIEW} điểm',
    );
    return success ? POINTS_REVIEW : 0;
  }

  /// Tự động thêm điểm khi đặt lịch
  /// Trả về số điểm đã tích để hiển thị thông báo
  static Future<int> onBooking(String userId) async {
    final success = await addPoints(
      userId: userId,
      points: POINTS_BOOKING,
      reason: 'booking',
      description: 'Đặt lịch xem phòng - Tặng ${POINTS_BOOKING} điểm',
    );
    return success ? POINTS_BOOKING : 0;
  }

  /// Tự động thêm điểm khi giới thiệu bạn bè
  static Future<void> onReferral(String userId) async {
    await addPoints(
      userId: userId,
      points: POINTS_REFERRAL,
      reason: 'referral',
      description: 'Giới thiệu bạn bè - Tặng ${POINTS_REFERRAL} điểm',
    );
  }

  /// Tự động thêm điểm khi đăng ký mới
  static Future<void> onNewUser(String userId) async {
    await addPoints(
      userId: userId,
      points: POINTS_NEW_USER,
      reason: 'new_user',
      description: 'Chào mừng thành viên mới - Tặng ${POINTS_NEW_USER} điểm',
    );
  }
}
