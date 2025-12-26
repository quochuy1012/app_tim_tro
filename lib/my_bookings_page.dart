import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:intl/intl.dart';

class MyBookingsPage extends StatefulWidget {
  const MyBookingsPage({super.key});

  @override
  State<MyBookingsPage> createState() => _MyBookingsPageState();
}

class _MyBookingsPageState extends State<MyBookingsPage> {
  final dbRef = FirebaseDatabase.instance.ref();

  /// Lấy user hiện tại (không cache để đảm bảo đúng user khi đổi tài khoản)
  User? get _currentUser => FirebaseAuth.instance.currentUser;

  Future<void> _cancelBooking(String bookingId) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Xác nhận hủy lịch hẹn'),
        content: const Text('Bạn có chắc muốn hủy lịch hẹn này?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Không'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Có, hủy lịch hẹn'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      try {
        // Cập nhật trạng thái booking
        await dbRef.child('bookings').child(bookingId).update({
          'status': 'cancelled',
          'cancelledAt': DateTime.now().millisecondsSinceEpoch,
        });

        // Cập nhật trong user bookings
        final currentUser = _currentUser;
        if (currentUser == null) return;
        
        await dbRef
            .child('users')
            .child(currentUser.uid)
            .child('bookings')
            .child(bookingId)
            .update({'status': 'cancelled'});

        // Cập nhật trong owner bookings
        final bookingSnapshot = await dbRef
            .child('bookings')
            .child(bookingId)
            .get();
        if (bookingSnapshot.exists) {
          final bookingData = bookingSnapshot.value as Map;
          final ownerId = bookingData['ownerId'] as String;

          await dbRef
              .child('users')
              .child(ownerId)
              .child('ownerBookings')
              .child(bookingId)
              .update({'status': 'cancelled'});
        }

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Đã hủy lịch hẹn thành công'),
              backgroundColor: Colors.orange,
            ),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Lỗi hủy lịch hẹn: ${e.toString()}'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    }
  }

  Future<void> _deleteAllCompletedBookings() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Xóa tất cả lịch hẹn đã hoàn thành/hủy'),
        content: const Text(
          'Bạn có chắc chắn muốn xóa tất cả lịch hẹn đã hoàn thành hoặc hủy? Hành động này không thể hoàn tác!',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Hủy'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Xóa tất cả'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      // Hiển thị loading
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => const AlertDialog(
          content: Row(
            children: [
              CircularProgressIndicator(),
              SizedBox(width: 16),
              Text('Đang xóa lịch hẹn...'),
            ],
          ),
        ),
      );
      try {
        // Lấy tất cả lịch hẹn của người dùng
        final currentUser = _currentUser;
        if (currentUser == null) return;
        
        final userBookingsSnapshot = await dbRef
            .child('users')
            .child(currentUser.uid)
            .child('bookings')
            .get();

        if (!userBookingsSnapshot.exists) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Không có lịch hẹn nào để xóa'),
                backgroundColor: Colors.orange,
              ),
            );
          }
          return;
        }

        final userBookings = userBookingsSnapshot.value as Map;
        int deletedCount = 0;

        // Lọc và xóa các lịch hẹn đã hoàn thành hoặc hủy
        for (final bookingId in userBookings.keys) {
          try {
            final bookingData = userBookings[bookingId] as Map?;
            if (bookingData == null) continue;

            final status = bookingData['status'] as String?;
            final ownerId = bookingData['ownerId'] as String?;

            if (status == null) continue;

            if (status == 'completed' ||
                status == 'cancelled' ||
                status == 'rejected') {
              // Xóa khỏi tất cả các node
              await dbRef.child('bookings').child(bookingId).remove();

              // Xóa khỏi user bookings
              final currentUser = _currentUser;
              if (currentUser != null) {
                await dbRef
                    .child('users')
                    .child(currentUser.uid)
                    .child('bookings')
                    .child(bookingId)
                    .remove();
              }

              // Chỉ xóa khỏi owner bookings nếu có ownerId
              if (ownerId != null) {
                await dbRef
                    .child('users')
                    .child(ownerId)
                    .child('ownerBookings')
                    .child(bookingId)
                    .remove();
              }

              deletedCount++;
            }
          } catch (e) {
            continue;
          }
        }

        // Không tạo thông báo cho xóa lịch hẹn

        if (mounted) {
          Navigator.pop(context); // Đóng loading dialog
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Đã xóa $deletedCount lịch hẹn đã hoàn thành/hủy'),
              backgroundColor: Colors.green,
            ),
          );
        }
      } catch (e) {
        if (mounted) {
          Navigator.pop(context); // Đóng loading dialog
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Lỗi xóa hàng loạt: ${e.toString()}'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    }
  }

  String _formatDateTime(int timestamp) {
    final date = DateTime.fromMillisecondsSinceEpoch(timestamp);
    return DateFormat('dd/MM/yyyy HH:mm').format(date);
  }

  Color _getStatusColor(String status) {
    switch (status) {
      case 'pending':
        return Colors.orange;
      case 'confirmed':
        return Colors.green;
      case 'rejected':
        return Colors.red;
      case 'completed':
        return Colors.blue;
      case 'cancelled':
        return Colors.grey;
      default:
        return Colors.grey;
    }
  }

  String _getStatusText(String status) {
    switch (status) {
      case 'pending':
        return 'Chờ xác nhận';
      case 'confirmed':
        return 'Đã xác nhận';
      case 'rejected':
        return 'Đã từ chối';
      case 'completed':
        return 'Hoàn thành';
      case 'cancelled':
        return 'Đã hủy';
      default:
        return 'Không xác định';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Lịch hẹn của tôi'),
        backgroundColor: Colors.blue,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            onPressed: _deleteAllCompletedBookings,
            icon: const Icon(Icons.delete_sweep),
            tooltip: 'Xóa tất cả lịch hẹn đã hoàn thành/hủy',
          ),
        ],
      ),
      body: StreamBuilder<User?>(
        stream: FirebaseAuth.instance.authStateChanges(),
        builder: (context, authSnapshot) {
          final currentUser = authSnapshot.data ?? _currentUser;
          if (currentUser == null) {
            return const Center(
              child: Text('Vui lòng đăng nhập để xem lịch hẹn'),
            );
          }

          return StreamBuilder(
            stream: dbRef
                .child('users')
                .child(currentUser.uid)
                .child('bookings')
                .onValue,
            builder: (context, bookingsSnapshot) {
              return StreamBuilder(
                stream: dbRef
                    .child('users')
                    .child(currentUser.uid)
                    .child('ownerBookings')
                    .onValue,
                builder: (context, ownerBookingsSnapshot) {
                  if (bookingsSnapshot.connectionState == ConnectionState.waiting ||
                      ownerBookingsSnapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  if (bookingsSnapshot.hasError || ownerBookingsSnapshot.hasError) {
                    return Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.error, size: 64, color: Colors.red),
                          const SizedBox(height: 16),
                          Text('Lỗi: ${bookingsSnapshot.error ?? ownerBookingsSnapshot.error}'),
                        ],
                      ),
                    );
                  }

                  // Lấy bookings từ user bookings (bookings mà user đặt)
                  final bookingsData = (bookingsSnapshot.data?.snapshot.value ?? {}) as Map?;
                  final bookingsList = bookingsData != null && bookingsData.isNotEmpty
                      ? bookingsData.entries
                          .map(
                            (entry) => MapEntry(
                              entry.key,
                              Map<String, dynamic>.from(entry.value as Map),
                            ),
                          )
                          .toList()
                      : <MapEntry<String, Map<String, dynamic>>>[];

                  // Lấy bookings từ ownerBookings (bookings mà user là chủ phòng)
                  // CHỈ hiển thị những booking mà người đặt phòng ĐÃ LIÊN HỆ
                  final ownerBookingsData = (ownerBookingsSnapshot.data?.snapshot.value ?? {}) as Map?;
                  final ownerBookingsList = ownerBookingsData != null && ownerBookingsData.isNotEmpty
                      ? ownerBookingsData.entries
                          .where((entry) {
                            final booking = entry.value as Map;
                            final status = booking['status'] ?? 'pending';
                            final tenantContacted = booking['tenantContacted'] ?? false;
                            // Chỉ lấy bookings đã xác nhận VÀ người đặt phòng đã liên hệ
                            return status == 'confirmed' && tenantContacted == true;
                          })
                          .map(
                            (entry) => MapEntry(
                              entry.key,
                              Map<String, dynamic>.from(entry.value as Map),
                            ),
                          )
                          .toList()
                      : <MapEntry<String, Map<String, dynamic>>>[];

                  // Kết hợp cả 2 danh sách
                  // - bookingsList: bookings mà user đặt (hiển thị tất cả)
                  // - ownerBookingsList: bookings mà user là chủ phòng (chỉ hiển thị khi đã liên hệ)
                  final allBookings = <String, Map<String, dynamic>>{};
                  for (var entry in bookingsList) {
                    allBookings[entry.key] = entry.value;
                  }
                  for (var entry in ownerBookingsList) {
                    // Nếu booking đã có trong bookings, không thêm lại
                    if (!allBookings.containsKey(entry.key)) {
                      allBookings[entry.key] = entry.value;
                    }
                  }

                  if (allBookings.isEmpty) {
                    return Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.event_busy, size: 80, color: Colors.grey[400]),
                          const SizedBox(height: 16),
                          Text(
                            'Chưa có lịch hẹn nào',
                            style: TextStyle(fontSize: 16, color: Colors.grey[600]),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Hãy đặt lịch xem phòng để bắt đầu!',
                            style: TextStyle(fontSize: 14, color: Colors.grey[500]),
                          ),
                        ],
                      ),
                    );
                  }

                  // Parse và sắp xếp bookings (mới nhất lên đầu)
                  final bookings = allBookings.entries.toList()
                    ..sort(
                      (a, b) => (b.value['createdAt'] ?? 0).compareTo(
                        a.value['createdAt'] ?? 0,
                      ),
                    );

          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: bookings.length,
            separatorBuilder: (_, __) => const SizedBox(height: 12),
            itemBuilder: (context, index) {
              final bookingData = bookings[index].value;
              final bookingId = bookings[index].key;
              final status = bookingData['status'] ?? 'pending';
              final roomTitle = bookingData['roomTitle'] ?? '';
              final bookingDateTime = bookingData['bookingDateTime'] ?? 0;
              final createdAt = bookingData['createdAt'] ?? 0;
              
              // Kiểm tra xem booking này có tenantContacted và có tenantName (tức là từ ownerBookings)
              final isOwnerBooking = bookingData['tenantContacted'] == true && bookingData['tenantName'] != null;

              return Card(
                elevation: 2,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Header với status
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              roomTitle,
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              ),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: _getStatusColor(status).withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: _getStatusColor(status),
                                width: 1,
                              ),
                            ),
                            child: Text(
                              _getStatusText(status),
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                color: _getStatusColor(status),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),

                      // Hiển thị thông tin "Chủ trọ đã liên hệ lại" (cho người xem trọ)
                      if (!isOwnerBooking && (bookingData['ownerContacted'] ?? false)) ...[
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.green[50],
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: Colors.green[200]!),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                Icons.phone_callback,
                                size: 18,
                                color: Colors.green[700],
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  'Chủ trọ đã liên hệ lại với bạn',
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.green[700],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),
                      ],

                      // Hiển thị thông tin "Người đặt phòng đã liên hệ" (chỉ cho chủ phòng)
                      if (isOwnerBooking) ...[
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.blue[50],
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: Colors.blue[200]!),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                Icons.phone_in_talk,
                                size: 18,
                                color: Colors.blue[700],
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  'Người đặt phòng đã liên hệ',
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.blue[700],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),
                      ],

                      // Thông tin người đặt (chỉ hiển thị cho chủ phòng)
                      if (isOwnerBooking) ...[
                        if (bookingData['tenantName'] != null) ...[
                          Row(
                            children: [
                              Icon(Icons.person, size: 16, color: Colors.grey[600]),
                              const SizedBox(width: 8),
                              Text(
                                'Người đặt: ${bookingData['tenantName']}',
                                style: TextStyle(
                                  fontSize: 14,
                                  color: Colors.grey[700],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                        ],
                        if (bookingData['tenantPhone'] != null && bookingData['tenantPhone'].toString().isNotEmpty) ...[
                          Row(
                            children: [
                              Icon(Icons.phone, size: 16, color: Colors.grey[600]),
                              const SizedBox(width: 8),
                              Text(
                                'SĐT: ${bookingData['tenantPhone']}',
                                style: TextStyle(
                                  fontSize: 14,
                                  color: Colors.grey[700],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                        ],
                      ],

                      // Thông tin lịch hẹn
                      Row(
                        children: [
                          Icon(Icons.event, size: 16, color: Colors.grey[600]),
                          const SizedBox(width: 8),
                          Text(
                            'Xem phòng: ${_formatDateTime(bookingDateTime)}',
                            style: TextStyle(
                              fontSize: 14,
                              color: Colors.grey[700],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),

                      Row(
                        children: [
                          Icon(
                            Icons.access_time,
                            size: 16,
                            color: Colors.grey[600],
                          ),
                          const SizedBox(width: 8),
                          Text(
                            'Đặt lịch: ${_formatDateTime(createdAt)}',
                            style: TextStyle(
                              fontSize: 14,
                              color: Colors.grey[700],
                            ),
                          ),
                        ],
                      ),

                      // Actions
                      if (status == 'pending' || status == 'confirmed') ...[
                        const SizedBox(height: 16),
                        Row(
                          children: [
                            if (status == 'pending')
                              Expanded(
                                child: OutlinedButton.icon(
                                  onPressed: () => _cancelBooking(bookingId),
                                  icon: const Icon(Icons.cancel, size: 16),
                                  label: const Text('Hủy lịch hẹn'),
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: Colors.red,
                                    side: const BorderSide(color: Colors.red),
                                  ),
                                ),
                              ),
                            if (status == 'pending' && status == 'confirmed')
                              const SizedBox(width: 8),
                            // Nếu là chủ phòng và người xem trọ đã liên hệ, hiển thị nút "Liên hệ lại"
                            if (status == 'confirmed' && isOwnerBooking && 
                                (bookingData['tenantContacted'] ?? false) && 
                                !(bookingData['ownerContacted'] ?? false))
                              Expanded(
                                child: ElevatedButton.icon(
                                  onPressed: () async {
                                    try {
                                      // Lấy thông tin booking để tìm tenantId
                                      final bookingSnapshot = await dbRef
                                          .child('bookings')
                                          .child(bookingId)
                                          .get();
                                      
                                      if (bookingSnapshot.exists) {
                                        final bookingData = bookingSnapshot.value as Map;
                                        final tenantId = bookingData['tenantId'] as String?;
                                        final currentUser = _currentUser;
                                        
                                        if (tenantId != null && currentUser != null) {
                                          // Cập nhật flag "chủ phòng đã liên hệ lại" trong ownerBookings
                                          await dbRef
                                              .child('users')
                                              .child(currentUser.uid)
                                              .child('ownerBookings')
                                              .child(bookingId)
                                              .update({
                                            'ownerContacted': true,
                                            'ownerContactedAt': DateTime.now().millisecondsSinceEpoch,
                                          });
                                          
                                          // Cập nhật trong bookings chính
                                          await dbRef
                                              .child('bookings')
                                              .child(bookingId)
                                              .update({
                                            'ownerContacted': true,
                                            'ownerContactedAt': DateTime.now().millisecondsSinceEpoch,
                                          });
                                          
                                          // Cập nhật trong tenant bookings
                                          await dbRef
                                              .child('users')
                                              .child(tenantId)
                                              .child('bookings')
                                              .child(bookingId)
                                              .update({
                                            'ownerContacted': true,
                                            'ownerContactedAt': DateTime.now().millisecondsSinceEpoch,
                                          });
                                          
                                          // Tạo thông báo cho người thuê phòng
                                          await dbRef
                                              .child('users')
                                              .child(tenantId)
                                              .child('notifications')
                                              .push()
                                              .set({
                                            'title': '📞 Chủ trọ đã liên hệ lại',
                                            'content':
                                                'Chủ trọ đã liên hệ lại về lịch hẹn xem phòng "${bookingData['roomTitle'] ?? ''}". Vui lòng kiểm tra thông tin liên hệ.',
                                            'type': 'owner_contacted',
                                            'bookingId': bookingId,
                                            'roomId': bookingData['roomId'],
                                            'ownerId': currentUser.uid,
                                            'timestamp': DateTime.now().millisecondsSinceEpoch,
                                          });
                                        }
                                      }
                                      
                                      if (mounted) {
                                        ScaffoldMessenger.of(context).showSnackBar(
                                          const SnackBar(
                                            content: Text('Đã gửi thông báo liên hệ đến người thuê phòng!'),
                                            backgroundColor: Colors.green,
                                          ),
                                        );
                                      }
                                    } catch (e) {
                                      if (mounted) {
                                        ScaffoldMessenger.of(context).showSnackBar(
                                          SnackBar(
                                            content: Text('Lỗi: ${e.toString()}'),
                                            backgroundColor: Colors.red,
                                          ),
                                        );
                                      }
                                    }
                                  },
                                  icon: const Icon(Icons.phone, size: 16),
                                  label: const Text('Liên hệ lại'),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: Colors.green,
                                    foregroundColor: Colors.white,
                                  ),
                                ),
                              ),
                            // Nếu là người xem trọ và chủ trọ chưa liên hệ, hiển thị nút "Liên hệ"
                            if (status == 'confirmed' && !isOwnerBooking && 
                                !(bookingData['ownerContacted'] ?? false))
                              Expanded(
                                child: ElevatedButton.icon(
                                  onPressed: () async {
                                    try {
                                      // Lấy thông tin booking để tìm ownerId
                                      final bookingSnapshot = await dbRef
                                          .child('bookings')
                                          .child(bookingId)
                                          .get();
                                      
                                      if (bookingSnapshot.exists) {
                                        final bookingData = bookingSnapshot.value as Map;
                                        final ownerId = bookingData['ownerId'] as String?;
                                        
                                        if (ownerId != null) {
                                          // Cập nhật flag "đã liên hệ" trong ownerBookings
                                          await dbRef
                                              .child('users')
                                              .child(ownerId)
                                              .child('ownerBookings')
                                              .child(bookingId)
                                              .update({
                                            'tenantContacted': true,
                                            'tenantContactedAt': DateTime.now().millisecondsSinceEpoch,
                                          });
                                          
                                          // Cập nhật trong bookings chính
                                          await dbRef
                                              .child('bookings')
                                              .child(bookingId)
                                              .update({
                                            'tenantContacted': true,
                                            'tenantContactedAt': DateTime.now().millisecondsSinceEpoch,
                                          });
                                          
                                          // Cập nhật trong tenant bookings
                                          final currentUser = _currentUser;
                                          if (currentUser != null) {
                                            await dbRef
                                                .child('users')
                                                .child(currentUser.uid)
                                                .child('bookings')
                                                .child(bookingId)
                                                .update({
                                              'tenantContacted': true,
                                              'tenantContactedAt': DateTime.now().millisecondsSinceEpoch,
                                            });
                                          }
                                          
                                          // Tạo thông báo cho chủ trọ
                                          await dbRef
                                              .child('users')
                                              .child(ownerId)
                                              .child('notifications')
                                              .push()
                                              .set({
                                            'title': '📞 Người xem trọ đã liên hệ',
                                            'content':
                                                '${bookingData['tenantName'] ?? 'Người xem trọ'} đã liên hệ về lịch hẹn xem phòng "${bookingData['roomTitle'] ?? ''}".',
                                            'type': 'tenant_contacted',
                                            'bookingId': bookingId,
                                            'roomId': bookingData['roomId'],
                                            'tenantId': bookingData['tenantId'],
                                            'timestamp': DateTime.now().millisecondsSinceEpoch,
                                          });
                                        }
                                      }
                                      
                                      if (mounted) {
                                        ScaffoldMessenger.of(context).showSnackBar(
                                          const SnackBar(
                                            content: Text(
                                              'Đã gửi thông báo liên hệ đến chủ trọ!',
                                            ),
                                            backgroundColor: Colors.green,
                                          ),
                                        );
                                      }
                                    } catch (e) {
                                      if (mounted) {
                                        ScaffoldMessenger.of(context).showSnackBar(
                                          SnackBar(
                                            content: Text('Lỗi: ${e.toString()}'),
                                            backgroundColor: Colors.red,
                                          ),
                                        );
                                      }
                                    }
                                  },
                                  icon: const Icon(Icons.phone, size: 16),
                                  label: const Text('Liên hệ'),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: Colors.green,
                                    foregroundColor: Colors.white,
                                  ),
                                ),
                              ),
                            // Nếu là người xem trọ và chủ trọ đã liên hệ, hiển thị nút "Liên hệ lại"
                            if (status == 'confirmed' && !isOwnerBooking && 
                                (bookingData['ownerContacted'] ?? false) && 
                                !(bookingData['tenantContacted'] ?? false))
                              Expanded(
                                child: ElevatedButton.icon(
                                  onPressed: () async {
                                    try {
                                      // Lấy thông tin booking để tìm ownerId
                                      final bookingSnapshot = await dbRef
                                          .child('bookings')
                                          .child(bookingId)
                                          .get();
                                      
                                      if (bookingSnapshot.exists) {
                                        final bookingData = bookingSnapshot.value as Map;
                                        final ownerId = bookingData['ownerId'] as String?;
                                        final currentUser = _currentUser;
                                        
                                        if (ownerId != null && currentUser != null) {
                                          // Cập nhật flag "người xem trọ đã liên hệ lại" trong ownerBookings
                                          await dbRef
                                              .child('users')
                                              .child(ownerId)
                                              .child('ownerBookings')
                                              .child(bookingId)
                                              .update({
                                            'tenantContacted': true,
                                            'tenantContactedAt': DateTime.now().millisecondsSinceEpoch,
                                          });
                                          
                                          // Cập nhật trong bookings chính
                                          await dbRef
                                              .child('bookings')
                                              .child(bookingId)
                                              .update({
                                            'tenantContacted': true,
                                            'tenantContactedAt': DateTime.now().millisecondsSinceEpoch,
                                          });
                                          
                                          // Cập nhật trong tenant bookings
                                          await dbRef
                                              .child('users')
                                              .child(currentUser.uid)
                                              .child('bookings')
                                              .child(bookingId)
                                              .update({
                                            'tenantContacted': true,
                                            'tenantContactedAt': DateTime.now().millisecondsSinceEpoch,
                                          });
                                          
                                          // Tạo thông báo cho chủ trọ
                                          await dbRef
                                              .child('users')
                                              .child(ownerId)
                                              .child('notifications')
                                              .push()
                                              .set({
                                            'title': '📞 Người xem trọ đã liên hệ lại',
                                            'content':
                                                '${bookingData['tenantName'] ?? 'Người xem trọ'} đã liên hệ lại về lịch hẹn xem phòng "${bookingData['roomTitle'] ?? ''}".',
                                            'type': 'tenant_contacted',
                                            'bookingId': bookingId,
                                            'roomId': bookingData['roomId'],
                                            'tenantId': currentUser.uid,
                                            'timestamp': DateTime.now().millisecondsSinceEpoch,
                                          });
                                        }
                                      }
                                      
                                      if (mounted) {
                                        ScaffoldMessenger.of(context).showSnackBar(
                                          const SnackBar(
                                            content: Text('Đã gửi thông báo liên hệ đến chủ trọ!'),
                                            backgroundColor: Colors.green,
                                          ),
                                        );
                                      }
                                    } catch (e) {
                                      if (mounted) {
                                        ScaffoldMessenger.of(context).showSnackBar(
                                          SnackBar(
                                            content: Text('Lỗi: ${e.toString()}'),
                                            backgroundColor: Colors.red,
                                          ),
                                        );
                                      }
                                    }
                                  },
                                  icon: const Icon(Icons.phone, size: 16),
                                  label: const Text('Liên hệ lại'),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: Colors.green,
                                    foregroundColor: Colors.white,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              );
            },
          );
                },
              );
            },
          );
        },
      ),
    );
  }
}
