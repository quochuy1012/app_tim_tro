import 'package:firebase_database/firebase_database.dart';
import '../models/room_model.dart';

class PromotionService {
  static final DatabaseReference _dbRef = FirebaseDatabase.instance.ref();

  // Số ngày để phòng được coi là "mới"
  static const int NEW_ROOM_DAYS = 7;
  
  // Số lượt xem để phòng được coi là "hot"
  static const int HOT_ROOM_VIEWS = 100;

  /// Kiểm tra phòng có phải là phòng mới không
  static bool isNewRoom(Room room) {
    final now = DateTime.now();
    final roomDate = DateTime.fromMillisecondsSinceEpoch(room.timestamp);
    final daysDiff = now.difference(roomDate).inDays;
    return daysDiff <= NEW_ROOM_DAYS;
  }

  /// Kiểm tra phòng có phải là phòng hot không
  static bool isHotRoom(Room room) {
    return room.viewCount >= HOT_ROOM_VIEWS;
  }

  /// Tính giá sau giảm cho phòng mới
  static double getDiscountedPrice(Room room) {
    if (!isNewRoom(room)) return room.price;
    
    // Giảm 10% cho phòng mới
    return room.price * 0.9;
  }

  /// Lấy danh sách badge cho phòng
  static List<String> getRoomBadges(Room room) {
    final badges = <String>[];
    
    if (isNewRoom(room)) {
      badges.add('new');
    }
    
    if (isHotRoom(room)) {
      badges.add('hot');
    }
    
    if (room.averageRating >= 4.5 && room.reviewCount >= 5) {
      badges.add('premium');
    }
    
    return badges;
  }

  /// Lấy phòng tương tự
  static Future<List<Room>> getSimilarRooms({
    required Room room,
    int limit = 5,
  }) async {
    try {
      final snapshot = await _dbRef
          .child('rooms')
          .orderByChild('status')
          .equalTo('approved')
          .once();

      if (!snapshot.snapshot.exists) return [];

      final allRooms = <Room>[];
      final data = snapshot.snapshot.value as Map;

      for (var entry in data.entries) {
        try {
          final roomData = Room.fromMap(entry.key.toString(), entry.value as Map);
          // Loại bỏ phòng hiện tại
          if (roomData.id != room.id) {
            allRooms.add(roomData);
          }
        } catch (e) {
          continue;
        }
      }

      // Sắp xếp theo độ tương đồng
      allRooms.sort((a, b) {
        int scoreA = _calculateSimilarityScore(room, a);
        int scoreB = _calculateSimilarityScore(room, b);
        return scoreB.compareTo(scoreA);
      });

      return allRooms.take(limit).toList();
    } catch (e) {
      print('❌ Error getting similar rooms: $e');
      return [];
    }
  }

  /// Tính điểm tương đồng giữa 2 phòng
  static int _calculateSimilarityScore(Room room1, Room room2) {
    int score = 0;

    // Cùng quận/huyện: +50 điểm
    if (room1.district == room2.district) {
      score += 50;
    }

    // Cùng tỉnh/thành phố: +20 điểm
    if (room1.province == room2.province) {
      score += 20;
    }

    // Giá tương đồng (chênh lệch < 20%): +30 điểm
    final priceDiff = (room1.price - room2.price).abs() / room1.price;
    if (priceDiff < 0.2) {
      score += 30;
    }

    // Diện tích tương đồng (chênh lệch < 20%): +20 điểm
    final areaDiff = (room1.area - room2.area).abs() / room1.area;
    if (areaDiff < 0.2) {
      score += 20;
    }

    // Cùng tiện ích: +10 điểm mỗi tiện ích
    final commonAmenities = room1.amenities
        .where((a) => room2.amenities.contains(a))
        .length;
    score += (commonAmenities * 10).toInt();

    return score;
  }
}

