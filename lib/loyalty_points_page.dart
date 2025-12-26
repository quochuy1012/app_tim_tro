import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:intl/intl.dart';
import 'models/loyalty_points_model.dart';
import 'services/loyalty_points_service.dart';
import 'voucher_redeem_page.dart';

class LoyaltyPointsPage extends StatefulWidget {
  const LoyaltyPointsPage({super.key});

  @override
  State<LoyaltyPointsPage> createState() => _LoyaltyPointsPageState();
}

class _LoyaltyPointsPageState extends State<LoyaltyPointsPage> {
  final dbRef = FirebaseDatabase.instance.ref();
  LoyaltyPoints? _points;
  bool _isLoading = true;

  /// Lấy user hiện tại (không cache để đảm bảo đúng user khi đổi tài khoản)
  User? get _currentUser => FirebaseAuth.instance.currentUser;

  @override
  void initState() {
    super.initState();
    _loadPoints();
  }

  Future<void> _loadPoints() async {
    final userId = _currentUser?.uid;
    if (userId == null) {
      setState(() => _isLoading = false);
      return;
    }
    
    setState(() => _isLoading = true);
    final points = await LoyaltyPointsService.getPoints(userId);
    setState(() {
      _points = points;
      _isLoading = false;
    });
  }

  Color _getTierColor(String tier) {
    switch (tier) {
      case 'bronze':
        return Colors.brown;
      case 'silver':
        return Colors.grey;
      case 'gold':
        return Colors.amber;
      case 'platinum':
        return Colors.blue;
      default:
        return Colors.grey;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Điểm Thưởng'),
        backgroundColor: Colors.blue,
        foregroundColor: Colors.white,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _points == null
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.error_outline, size: 64, color: Colors.grey[400]),
                      const SizedBox(height: 16),
                      const Text(
                        'Không thể tải thông tin điểm',
                        style: TextStyle(fontSize: 16, color: Colors.grey),
                      ),
                      const SizedBox(height: 8),
                      ElevatedButton.icon(
                        onPressed: _loadPoints,
                        icon: const Icon(Icons.refresh),
                        label: const Text('Thử lại'),
                      ),
                    ],
                  ),
                )
              : RefreshIndicator(
                  onRefresh: _loadPoints,
                  child: SingleChildScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Số điểm hiện tại - hiển thị rõ ràng trên đầu
                        _buildCurrentPointsBanner(),
                        const SizedBox(height: 24),
                        // Card điểm thưởng
                        _buildPointsCard(),
                        const SizedBox(height: 24),
                        // Tier card
                        _buildTierCard(),
                        const SizedBox(height: 24),
                        // Danh sách quà có thể đổi
                        _buildAvailableVouchersSection(),
                        const SizedBox(height: 24),
                        // Nút đổi quà
                        _buildRedeemButton(),
                        const SizedBox(height: 24),
                        // Lịch sử giao dịch
                        _buildTransactionsSection(),
                      ],
                    ),
                  ),
                ),
    );
  }

  Widget _buildCurrentPointsBanner() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      decoration: BoxDecoration(
        color: Colors.blue.shade50,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.blue.shade200, width: 2),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.stars,
            color: Colors.amber.shade700,
            size: 28,
          ),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Số điểm hiện tại',
                style: TextStyle(
                  fontSize: 14,
                  color: Colors.grey,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '${_points!.availablePoints} điểm',
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                  color: Colors.blue.shade700,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildPointsCard() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [Colors.blue.shade400, Colors.blue.shade600],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.blue.withValues(alpha: 0.3),
            blurRadius: 10,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        children: [
          const Text(
            'Điểm Thưởng Của Bạn',
            style: TextStyle(
              color: Colors.white,
              fontSize: 16,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            '${_points!.availablePoints}',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 48,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Text(
                'Tổng điểm: ',
                style: TextStyle(color: Colors.white70, fontSize: 14),
              ),
              Text(
                '${_points!.totalPoints}',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(width: 16),
              const Text(
                'Đã dùng: ',
                style: TextStyle(color: Colors.white70, fontSize: 14),
              ),
              Text(
                '${_points!.usedPoints}',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildTierCard() {
    final tierColor = _getTierColor(_points!.tier);
    final nextTierPoints = _points!.nextTierPoints;
    final progress = nextTierPoints > 0
        ? (_points!.totalPoints / nextTierPoints).clamp(0.0, 1.0)
        : 1.0;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: tierColor, width: 2),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withValues(alpha: 0.1),
            blurRadius: 10,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.stars, color: tierColor, size: 28),
              const SizedBox(width: 12),
              Text(
                'Hạng ${_points!.tierName}',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: tierColor,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (nextTierPoints > 0) ...[
            Text(
              'Cần thêm ${nextTierPoints - _points!.totalPoints} điểm để lên hạng tiếp theo',
              style: const TextStyle(fontSize: 14, color: Colors.grey),
            ),
            const SizedBox(height: 12),
            LinearProgressIndicator(
              value: progress,
              backgroundColor: Colors.grey.shade200,
              valueColor: AlwaysStoppedAnimation<Color>(tierColor),
              minHeight: 8,
              borderRadius: BorderRadius.circular(4),
            ),
          ] else
            const Text(
              'Bạn đã đạt hạng cao nhất! 🎉',
              style: TextStyle(fontSize: 14, color: Colors.green),
            ),
        ],
      ),
    );
  }

  Widget _buildRedeemButton() {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton.icon(
        onPressed: _points!.availablePoints > 0
            ? () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const VoucherRedeemPage(),
                  ),
                ).then((_) => _loadPoints());
              }
            : null,
        icon: const Icon(Icons.card_giftcard),
        label: const Text(
          'Đổi Quà',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.orange,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(vertical: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
    );
  }

  Widget _buildAvailableVouchersSection() {
    final vouchers = [
      {'name': 'Giảm 10.000đ', 'points': 50, 'discount': 10000},
      {'name': 'Giảm 20.000đ', 'points': 100, 'discount': 20000},
      {'name': 'Giảm 50.000đ', 'points': 250, 'discount': 50000},
      {'name': 'Gói Premium 7 ngày', 'points': 200, 'discount': 0},
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Quà Khuyến Mãi Có Thể Đổi',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 16),
        ListView.separated(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: vouchers.length,
          separatorBuilder: (_, __) => const SizedBox(height: 12),
          itemBuilder: (context, index) {
            final voucher = vouchers[index];
            final pointsRequired = (voucher['points'] as num).toInt();
            final discount = (voucher['discount'] as num).toInt();
            final canRedeem = _points!.availablePoints >= pointsRequired;
            
            return Card(
              elevation: 2,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
                side: BorderSide(
                  color: canRedeem ? Colors.green : Colors.grey.shade300,
                  width: canRedeem ? 2 : 1,
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: canRedeem ? Colors.orange.shade50 : Colors.grey.shade100,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Icon(
                        Icons.card_giftcard,
                        color: canRedeem ? Colors.orange : Colors.grey,
                        size: 32,
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            voucher['name'] as String,
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: canRedeem ? Colors.black : Colors.grey,
                            ),
                          ),
                          const SizedBox(height: 4),
                          if (discount > 0)
                            Text(
                              'Giảm ${discount}đ khi đăng bài',
                              style: TextStyle(
                                fontSize: 14,
                                color: Colors.grey[600],
                              ),
                            )
                          else
                            Text(
                              'Ưu tiên hiển thị bài đăng trong 7 ngày',
                              style: TextStyle(
                                fontSize: 14,
                                color: Colors.grey[600],
                              ),
                            ),
                        ],
                      ),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Row(
                          children: [
                            Icon(
                              Icons.stars,
                              color: canRedeem ? Colors.amber : Colors.grey,
                              size: 18,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              '$pointsRequired',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: canRedeem ? Colors.amber.shade700 : Colors.grey,
                              ),
                            ),
                          ],
                        ),
                        if (!canRedeem) ...[
                          const SizedBox(height: 4),
                          Text(
                            'Cần thêm ${pointsRequired - _points!.availablePoints} điểm',
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.grey[500],
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ],
    );
  }

  Widget _buildTransactionsSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Lịch Sử Giao Dịch',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 16),
        StreamBuilder(
          stream: _currentUser != null
              ? dbRef
                  .child('loyaltyPoints')
                  .child(_currentUser!.uid)
                  .child('transactions')
                  .orderByChild('timestamp')
                  .limitToLast(20)
                  .onValue
              : Stream.value(null),
          builder: (context, snapshot) {
            if (!snapshot.hasData) {
              return const Center(child: CircularProgressIndicator());
            }

            final data = snapshot.data!.snapshot.value;
            if (data == null) {
              return const Center(
                child: Padding(
                  padding: EdgeInsets.all(32.0),
                  child: Text('Chưa có giao dịch nào'),
                ),
              );
            }

            final transactions = (data as Map).entries.toList()
              ..sort((a, b) {
                final aTime = (a.value as Map)['timestamp'] ?? 0;
                final bTime = (b.value as Map)['timestamp'] ?? 0;
                return bTime.compareTo(aTime); // Mới nhất trước
              });

            return ListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: transactions.length,
              itemBuilder: (context, index) {
                final entry = transactions[index];
                final transaction = PointsTransaction.fromMap(
                  entry.key.toString(),
                  entry.value as Map,
                );

                return _buildTransactionItem(transaction);
              },
            );
          },
        ),
      ],
    );
  }

  Widget _buildTransactionItem(PointsTransaction transaction) {
    final isEarned = transaction.type == 'earned';
    final date = DateFormat('dd/MM/yyyy HH:mm')
        .format(DateTime.fromMillisecondsSinceEpoch(transaction.timestamp));

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: isEarned ? Colors.green.shade50 : Colors.red.shade50,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(
              isEarned ? Icons.add_circle : Icons.remove_circle,
              color: isEarned ? Colors.green : Colors.red,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  transaction.reasonText,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                if (transaction.description != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    transaction.description!,
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.grey.shade600,
                    ),
                  ),
                ],
                const SizedBox(height: 4),
                Text(
                  date,
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey.shade500,
                  ),
                ),
              ],
            ),
          ),
          Text(
            '${isEarned ? '+' : ''}${transaction.points}',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: isEarned ? Colors.green : Colors.red,
            ),
          ),
        ],
      ),
    );
  }
}

