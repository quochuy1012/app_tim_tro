import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'services/loyalty_points_service.dart';

class VoucherRedeemPage extends StatefulWidget {
  const VoucherRedeemPage({super.key});

  @override
  State<VoucherRedeemPage> createState() => _VoucherRedeemPageState();
}

class _VoucherRedeemPageState extends State<VoucherRedeemPage> {
  final user = FirebaseAuth.instance.currentUser!;
  int? _availablePoints;
  bool _isLoading = true;

  final List<Voucher> _vouchers = [
    Voucher(
      id: 'voucher_10k',
      name: 'Giảm 10.000đ',
      description: 'Giảm 10.000đ khi đăng bài',
      points: 50,
      discount: 10000,
      type: 'post_discount',
    ),
    Voucher(
      id: 'voucher_20k',
      name: 'Giảm 20.000đ',
      description: 'Giảm 20.000đ khi đăng bài',
      points: 100,
      discount: 20000,
      type: 'post_discount',
    ),
    Voucher(
      id: 'voucher_50k',
      name: 'Giảm 50.000đ',
      description: 'Giảm 50.000đ khi đăng bài',
      points: 250,
      discount: 50000,
      type: 'post_discount',
    ),
    Voucher(
      id: 'voucher_premium',
      name: 'Gói Premium 7 ngày',
      description: 'Ưu tiên hiển thị bài đăng trong 7 ngày',
      points: 200,
      discount: 0,
      type: 'premium',
    ),
  ];

  @override
  void initState() {
    super.initState();
    _loadPoints();
  }

  Future<void> _loadPoints() async {
    final points = await LoyaltyPointsService.getPoints(user.uid);
    setState(() {
      _availablePoints = points?.availablePoints ?? 0;
      _isLoading = false;
    });
  }

  Future<void> _redeemVoucher(Voucher voucher) async {
    if (_availablePoints! < voucher.points) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Bạn không đủ điểm để đổi voucher này'),
            backgroundColor: Colors.red,
          ),
        );
      }
      return;
    }

    // Xác nhận
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Xác nhận đổi quà'),
        content: Text(
          'Bạn có chắc muốn đổi "${voucher.name}" với ${voucher.points} điểm?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Hủy'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Xác nhận'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    // Đổi quà
    final success = await LoyaltyPointsService.usePoints(
      userId: user.uid,
      points: voucher.points,
      reason: 'redeem',
      description: 'Đổi voucher: ${voucher.name}',
    );

    if (success) {
      // Lưu voucher vào user
      // TODO: Lưu vào database
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Đổi voucher thành công! ${voucher.name}'),
            backgroundColor: Colors.green,
          ),
        );
        Navigator.pop(context);
      }
      await _loadPoints();
    } else {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Đổi voucher thất bại. Vui lòng thử lại'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Đổi Quà'),
        backgroundColor: Colors.orange,
        foregroundColor: Colors.white,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                // Points info
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(20),
                  color: Colors.orange.shade50,
                  child: Column(
                    children: [
                      const Text(
                        'Điểm khả dụng',
                        style: TextStyle(
                          fontSize: 14,
                          color: Colors.grey,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        '$_availablePoints',
                        style: const TextStyle(
                          fontSize: 32,
                          fontWeight: FontWeight.bold,
                          color: Colors.orange,
                        ),
                      ),
                    ],
                  ),
                ),
                // Vouchers list
                Expanded(
                  child: ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: _vouchers.length,
                    itemBuilder: (context, index) {
                      final voucher = _vouchers[index];
                      final canRedeem = _availablePoints! >= voucher.points;

                      return Card(
                        margin: const EdgeInsets.only(bottom: 16),
                        elevation: 2,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          voucher.name,
                                          style: const TextStyle(
                                            fontSize: 18,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          voucher.description,
                                          style: TextStyle(
                                            fontSize: 14,
                                            color: Colors.grey.shade600,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 6,
                                    ),
                                    decoration: BoxDecoration(
                                      color: canRedeem
                                          ? Colors.orange
                                          : Colors.grey.shade300,
                                      borderRadius: BorderRadius.circular(20),
                                    ),
                                    child: Text(
                                      '${voucher.points} điểm',
                                      style: TextStyle(
                                        color: canRedeem
                                            ? Colors.white
                                            : Colors.grey.shade600,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 16),
                              SizedBox(
                                width: double.infinity,
                                child: ElevatedButton(
                                  onPressed: canRedeem
                                      ? () => _redeemVoucher(voucher)
                                      : null,
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: Colors.orange,
                                    foregroundColor: Colors.white,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                  ),
                                  child: const Text('Đổi Ngay'),
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
    );
  }
}

class Voucher {
  final String id;
  final String name;
  final String description;
  final int points;
  final int discount;
  final String type; // 'post_discount', 'premium', etc.

  Voucher({
    required this.id,
    required this.name,
    required this.description,
    required this.points,
    required this.discount,
    required this.type,
  });
}



