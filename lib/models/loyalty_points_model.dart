class LoyaltyPoints {
  final String userId;
  final int totalPoints;
  final int availablePoints;
  final int usedPoints;
  final List<PointsTransaction> transactions;
  final String tier; // 'bronze', 'silver', 'gold', 'platinum'
  final int createdAt;
  final int lastUpdated;

  LoyaltyPoints({
    required this.userId,
    this.totalPoints = 0,
    this.availablePoints = 0,
    this.usedPoints = 0,
    this.transactions = const [],
    this.tier = 'bronze',
    required this.createdAt,
    this.lastUpdated = 0,
  });

  factory LoyaltyPoints.fromMap(String userId, Map<dynamic, dynamic> map) {
    final transactionsList = map['transactions'] as Map? ?? {};
    final transactions = transactionsList.entries.map((e) {
      return PointsTransaction.fromMap(e.key.toString(), e.value as Map);
    }).toList();

    return LoyaltyPoints(
      userId: userId,
      totalPoints: map['totalPoints'] ?? 0,
      availablePoints: map['availablePoints'] ?? 0,
      usedPoints: map['usedPoints'] ?? 0,
      transactions: transactions,
      tier: map['tier'] ?? 'bronze',
      createdAt: map['createdAt'] ?? DateTime.now().millisecondsSinceEpoch,
      lastUpdated: map['lastUpdated'] ?? DateTime.now().millisecondsSinceEpoch,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'totalPoints': totalPoints,
      'availablePoints': availablePoints,
      'usedPoints': usedPoints,
      'tier': tier,
      'createdAt': createdAt,
      'lastUpdated': lastUpdated,
    };
  }

  String get tierName {
    switch (tier) {
      case 'bronze':
        return 'Đồng';
      case 'silver':
        return 'Bạc';
      case 'gold':
        return 'Vàng';
      case 'platinum':
        return 'Bạch Kim';
      default:
        return 'Đồng';
    }
  }

  int get nextTierPoints {
    switch (tier) {
      case 'bronze':
        return 100; // Cần 100 điểm để lên Bạc
      case 'silver':
        return 500; // Cần 500 điểm để lên Vàng
      case 'gold':
        return 2000; // Cần 2000 điểm để lên Bạch Kim
      case 'platinum':
        return -1; // Đã đạt cấp cao nhất
      default:
        return 100;
    }
  }
}

class PointsTransaction {
  final String id;
  final String type; // 'earned', 'used', 'expired'
  final int points;
  final String reason; // 'post_room', 'review', 'booking', 'referral', 'redeem'
  final String? description;
  final int timestamp;

  PointsTransaction({
    required this.id,
    required this.type,
    required this.points,
    required this.reason,
    this.description,
    required this.timestamp,
  });

  factory PointsTransaction.fromMap(String id, Map<dynamic, dynamic> map) {
    return PointsTransaction(
      id: id,
      type: map['type'] ?? 'earned',
      points: map['points'] ?? 0,
      reason: map['reason'] ?? '',
      description: map['description'],
      timestamp: map['timestamp'] ?? DateTime.now().millisecondsSinceEpoch,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'type': type,
      'points': points,
      'reason': reason,
      'description': description,
      'timestamp': timestamp,
    };
  }

  String get reasonText {
    switch (reason) {
      case 'post_room':
        return 'Đăng bài phòng trọ';
      case 'review':
        return 'Đánh giá phòng';
      case 'booking':
        return 'Đặt lịch xem phòng';
      case 'referral':
        return 'Giới thiệu bạn bè';
      case 'redeem':
        return 'Đổi quà';
      case 'new_user':
        return 'Đăng ký tài khoản mới';
      default:
        return 'Khác';
    }
  }
}



