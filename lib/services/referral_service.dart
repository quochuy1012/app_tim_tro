import 'package:firebase_database/firebase_database.dart';
import 'loyalty_points_service.dart';

class ReferralService {
  static final DatabaseReference _dbRef = FirebaseDatabase.instance.ref();

  /// Tạo mã giới thiệu cho user
  static Future<String> generateReferralCode(String userId) async {
    // Tạo mã từ 6 ký tự đầu của userId + timestamp
    final code = userId.substring(0, userId.length > 6 ? 6 : userId.length)
            .toUpperCase() +
        DateTime.now().millisecondsSinceEpoch.toString().substring(8);

    // Lưu mã giới thiệu
    await _dbRef.child('referrals').child(userId).set({
      'code': code,
      'createdAt': DateTime.now().millisecondsSinceEpoch,
      'referralCount': 0,
    });

    return code;
  }

  /// Lấy mã giới thiệu của user
  static Future<String?> getReferralCode(String userId) async {
    try {
      final snapshot = await _dbRef.child('referrals').child(userId).get();
      if (snapshot.exists) {
        final data = snapshot.value as Map;
        return data['code'] as String?;
      }
      // Tạo mới nếu chưa có
      return await generateReferralCode(userId);
    } catch (e) {
      print('❌ Error getting referral code: $e');
      return null;
    }
  }

  /// Xử lý khi user mới đăng ký với mã giới thiệu
  static Future<void> handleReferral({
    required String newUserId,
    required String referralCode,
  }) async {
    try {
      // Tìm user có mã giới thiệu này
      final referralsSnapshot = await _dbRef.child('referrals').once();
      if (!referralsSnapshot.snapshot.exists) return;

      final data = referralsSnapshot.snapshot.value as Map;
      String? referrerId;

      for (var entry in data.entries) {
        final referralData = entry.value as Map;
        if (referralData['code'] == referralCode) {
          referrerId = entry.key;
          break;
        }
      }

      if (referrerId == null) return; // Không tìm thấy mã giới thiệu

      // Lưu thông tin referral
      await _dbRef.child('referrals').child(referrerId).child('referredUsers').child(newUserId).set({
        'userId': newUserId,
        'timestamp': DateTime.now().millisecondsSinceEpoch,
      });

      // Tăng số lượng giới thiệu
      final currentCount = (data[referrerId] as Map)['referralCount'] ?? 0;
      await _dbRef.child('referrals').child(referrerId).update({
        'referralCount': currentCount + 1,
      });

      // Thêm điểm thưởng cho người giới thiệu
      await LoyaltyPointsService.onReferral(referrerId);

      // Thêm điểm thưởng cho người mới đăng ký
      await LoyaltyPointsService.onNewUser(newUserId);
    } catch (e) {
      print('❌ Error handling referral: $e');
    }
  }

  /// Lấy số lượng người đã giới thiệu
  static Future<int> getReferralCount(String userId) async {
    try {
      final snapshot = await _dbRef.child('referrals').child(userId).get();
      if (snapshot.exists) {
        final data = snapshot.value as Map;
        return data['referralCount'] ?? 0;
      }
      return 0;
    } catch (e) {
      print('❌ Error getting referral count: $e');
      return 0;
    }
  }
}

