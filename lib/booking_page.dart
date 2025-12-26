import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:intl/intl.dart';
import 'models/room_model.dart';
import 'services/loyalty_points_service.dart';

class BookingPage extends StatefulWidget {
  final Room room;

  const BookingPage({super.key, required this.room});

  @override
  State<BookingPage> createState() => _BookingPageState();
}

class _BookingPageState extends State<BookingPage>
    with SingleTickerProviderStateMixin {
  final dbRef = FirebaseDatabase.instance.ref();

  /// Lấy user hiện tại (không cache để đảm bảo đúng user khi đổi tài khoản)
  User? get _currentUser => FirebaseAuth.instance.currentUser;

  DateTime? _selectedDate;
  TimeOfDay? _selectedTime;
  final TextEditingController _notesController = TextEditingController();
  bool _isLoading = false;

  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    );
    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeInOut),
    );
    _animationController.forward();
  }

  @override
  void dispose() {
    _animationController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _selectDateTime() async {
    // Chọn ngày trước
    final DateTime? pickedDate = await showDatePicker(
      context: context,
      initialDate: DateTime.now().add(const Duration(days: 1)),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 30)),
    );

    if (pickedDate == null) return;

    // Chọn giờ sau
    final TimeOfDay? pickedTime = await showTimePicker(
      context: context,
      initialTime: const TimeOfDay(hour: 9, minute: 0),
      builder: (context, child) {
        return MediaQuery(
          data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
          child: child!,
        );
      },
    );

    if (pickedTime == null) return;

    // Kiểm tra thời gian không được trong quá khứ
    final bookingDateTime = DateTime(
      pickedDate.year,
      pickedDate.month,
      pickedDate.day,
      pickedTime.hour,
      pickedTime.minute,
    );

    if (bookingDateTime.isBefore(DateTime.now())) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Thời gian đặt lịch không được trong quá khứ'),
            backgroundColor: Colors.red,
          ),
        );
      }
      return;
    }

    // Xác nhận lựa chọn
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Xác nhận lịch hẹn'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Bạn đã chọn:'),
            const SizedBox(height: 8),
            Row(
              children: [
                const Icon(Icons.calendar_today, color: Colors.blue, size: 20),
                const SizedBox(width: 8),
                Text(
                  DateFormat('dd/MM/yyyy').format(pickedDate),
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Row(
              children: [
                const Icon(Icons.access_time, color: Colors.blue, size: 20),
                const SizedBox(width: 8),
                Text(
                  pickedTime.format(context),
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.blue[50],
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                'Bạn sẽ xem phòng "${widget.room.title}" vào thời gian này.',
                style: TextStyle(fontSize: 14, color: Colors.blue[700]),
              ),
            ),
          ],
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

    if (confirmed == true) {
      setState(() {
        _selectedDate = pickedDate;
        _selectedTime = pickedTime;
      });
    }
  }

  Future<void> _submitBooking() async {
    if (_selectedDate == null || _selectedTime == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Vui lòng chọn ngày và giờ xem phòng'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      // Tạo booking datetime
      final bookingDateTime = DateTime(
        _selectedDate!.year,
        _selectedDate!.month,
        _selectedDate!.day,
        _selectedTime!.hour,
        _selectedTime!.minute,
      );

      // Kiểm tra thời gian đặt lịch (không được trong quá khứ)
      if (bookingDateTime.isBefore(DateTime.now())) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Thời gian đặt lịch không được trong quá khứ'),
            backgroundColor: Colors.red,
          ),
        );
        setState(() {
          _isLoading = false;
        });
        return;
      }

      // ✅ KIỂM TRA TRÙNG LỊCH - KHÔNG CHO 2 NGƯỜI ĐẶT CÙNG LÚC
      final bookingsSnapshot = await dbRef.child('bookings').get();
      if (bookingsSnapshot.exists) {
        final bookings = bookingsSnapshot.value as Map;
        final bookingDateTimeMs = bookingDateTime.millisecondsSinceEpoch;

        // Tạo timeSlot với tolerance 30 phút (booking window)
        const int bookingWindow =
            30 * 60 * 1000; // 30 phút tính bằng milliseconds
        final timeSlotStart = bookingDateTimeMs - bookingWindow;
        final timeSlotEnd = bookingDateTimeMs + bookingWindow;

        for (var entry in bookings.entries) {
          final bookingData = entry.value as Map;

          // Chỉ check cho cùng 1 phòng
          if (bookingData['roomId'] != widget.room.id) continue;

          // Chỉ check pending hoặc confirmed bookings
          final status = bookingData['status'];
          if (status != 'pending' && status != 'confirmed') continue;

          final existingBookingTime = bookingData['bookingDateTime'];

          // Check xem có trùng trong khoảng thời gian 30 phút không
          if (existingBookingTime >= timeSlotStart &&
              existingBookingTime <= timeSlotEnd) {
            // Có booking trùng lịch
            final conflictDateTime = DateTime.fromMillisecondsSinceEpoch(
              existingBookingTime,
            );

            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Row(
                        children: [
                          Icon(
                            Icons.warning_amber_rounded,
                            color: Colors.white,
                          ),
                          SizedBox(width: 8),
                          Text('⚠️ Không thể đặt lịch'),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Đã có người đặt lịch xem phòng tại thời điểm này:\n${DateFormat('dd/MM/yyyy HH:mm').format(conflictDateTime)}',
                        style: const TextStyle(fontSize: 12),
                      ),
                    ],
                  ),
                  backgroundColor: Colors.red,
                  duration: const Duration(seconds: 5),
                ),
              );
            }

            setState(() {
              _isLoading = false;
            });
            return;
          }
        }
      }

      // Lấy thông tin người dùng
      final currentUser = _currentUser;
      if (currentUser == null) {
        throw Exception('User chưa đăng nhập');
      }
      
      final userSnapshot = await dbRef.child('users').child(currentUser.uid).get();
      if (!userSnapshot.exists) {
        throw Exception('Không tìm thấy thông tin người dùng');
      }

      final userData = userSnapshot.value as Map;
      final userName = userData['name'] ?? currentUser.displayName ?? 'Người dùng';
      final userPhone = userData['phone'] ?? '';
      final userEmail = currentUser.email ?? '';

      // Tạo booking ID
      final bookingRef = dbRef.child('bookings').push();
      final bookingId = bookingRef.key!;

      // Lưu booking vào Firebase - chỉ lưu thông tin cơ bản
      await bookingRef.set({
        'roomId': widget.room.id,
        'roomTitle': widget.room.title,
        'roomAddress':
            '${widget.room.address}, ${widget.room.ward}, ${widget.room.district}',
        'tenantId': currentUser.uid,
        'tenantName': userName,
        'tenantPhone': userPhone,
        'tenantEmail': userEmail,
        'ownerId': widget.room.ownerId,
        'ownerName': widget.room.ownerName,
        'ownerPhone': widget.room.ownerPhone,
        'ownerEmail': '',
        'bookingDateTime': bookingDateTime.millisecondsSinceEpoch,
        'status': 'pending',
        'notes': _notesController.text.trim().isEmpty
            ? null
            : _notesController.text.trim(),
        'createdAt': DateTime.now().millisecondsSinceEpoch,
      });

      // Lưu booking vào profile người dùng
      final userBookingsRef = dbRef
          .child('users')
          .child(currentUser.uid)
          .child('bookings')
          .child(bookingId);
      await userBookingsRef.set({
        'roomId': widget.room.id,
        'roomTitle': widget.room.title,
        'bookingDateTime': bookingDateTime.millisecondsSinceEpoch,
        'status': 'pending',
        'createdAt': DateTime.now().millisecondsSinceEpoch,
      });

      // Lưu booking vào profile chủ trọ
      final ownerBookingsRef = dbRef
          .child('users')
          .child(widget.room.ownerId)
          .child('ownerBookings')
          .child(bookingId);
      await ownerBookingsRef.set({
        'roomId': widget.room.id,
        'roomTitle': widget.room.title,
        'tenantId': currentUser.uid,
        'tenantName': userName,
        'tenantPhone': userPhone,
        'bookingDateTime': bookingDateTime.millisecondsSinceEpoch,
        'status': 'pending',
        'createdAt': DateTime.now().millisecondsSinceEpoch,
      });

      // Thêm điểm thưởng cho user đặt lịch
      final pointsEarned = await LoyaltyPointsService.onBooking(currentUser.uid);
      
      // Hiển thị thông báo tích điểm
      if (pointsEarned > 0 && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.stars, color: Colors.amber, size: 24),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text(
                        '🎉 Bạn đã tích được điểm thưởng!',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                      Text(
                        '+$pointsEarned điểm (Đặt lịch xem phòng)',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            backgroundColor: Colors.green,
            duration: const Duration(seconds: 4),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }

      // Tạo thông báo riêng cho chủ trọ
      final ownerNotificationRef = dbRef
          .child('users')
          .child(widget.room.ownerId)
          .child('notifications')
          .push();
      await ownerNotificationRef.set({
        'title': '🔔 Có người đặt lịch xem phòng',
        'content':
            '$userName muốn xem phòng "${widget.room.title}" vào ${DateFormat('dd/MM/yyyy HH:mm').format(bookingDateTime)}. Vui lòng xác nhận hoặc từ chối.',
        'type': 'booking_request',
        'bookingId': bookingId,
        'roomId': widget.room.id,
        'tenantId': currentUser.uid,
        'tenantName': userName,
        'ownerId': widget.room.ownerId,
        'timestamp': DateTime.now().millisecondsSinceEpoch,
        'adminId': 'system',
        'adminName': 'Hệ thống',
      });

      // Tạo thông báo riêng cho người đặt lịch
      final tenantNotificationRef = dbRef
          .child('users')
          .child(currentUser.uid)
          .child('notifications')
          .push();
      await tenantNotificationRef.set({
        'title': '✅ Đặt lịch xem phòng thành công',
        'content':
            'Bạn đã đặt lịch xem phòng "${widget.room.title}" vào ${DateFormat('dd/MM/yyyy HH:mm').format(bookingDateTime)}. Chủ trọ sẽ xác nhận trong thời gian sớm nhất.',
        'type': 'booking_success',
        'bookingId': bookingId,
        'roomId': widget.room.id,
        'tenantId': currentUser.uid,
        'tenantName': userName,
        'ownerId': widget.room.ownerId,
        'timestamp': DateTime.now().millisecondsSinceEpoch,
        'adminId': 'system',
        'adminName': 'Hệ thống',
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Row(
              children: [
                Icon(Icons.check_circle, color: Colors.white),
                SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Đặt lịch thành công! Chủ trọ sẽ xác nhận trong thời gian sớm nhất.',
                  ),
                ),
              ],
            ),
            backgroundColor: Colors.green,
            duration: Duration(seconds: 4),
          ),
        );

        Navigator.pop(context, true); // Trả về true để refresh trang chi tiết
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.error, color: Colors.white),
                const SizedBox(width: 12),
                Expanded(child: Text('Lỗi đặt lịch: ${e.toString()}')),
              ],
            ),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 4),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Colors.blue.shade50, Colors.white, Colors.blue.shade50],
          ),
        ),
        child: SafeArea(
          child: FadeTransition(
            opacity: _fadeAnimation,
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Thông tin phòng
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                width: 4,
                                height: 24,
                                decoration: BoxDecoration(
                                  gradient: const LinearGradient(
                                    colors: [
                                      Color(0xFF4A90E2),
                                      Color(0xFF50C9FF),
                                    ],
                                  ),
                                  borderRadius: BorderRadius.circular(2),
                                ),
                              ),
                              const SizedBox(width: 12),
                              const Text(
                                'Thông tin phòng',
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Text(
                            widget.room.title,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Row(
                            children: [
                              const Icon(
                                Icons.location_on,
                                size: 16,
                                color: Colors.grey,
                              ),
                              const SizedBox(width: 4),
                              Expanded(
                                child: Text(
                                  '${widget.room.address}, ${widget.room.ward}, ${widget.room.district}',
                                  style: const TextStyle(
                                    fontSize: 14,
                                    color: Colors.grey,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              const Icon(
                                Icons.attach_money,
                                size: 16,
                                color: Colors.green,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                NumberFormat.currency(
                                  locale: 'vi_VN',
                                  symbol: '₫',
                                ).format(widget.room.price),
                                style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.green,
                                ),
                              ),
                              const SizedBox(width: 16),
                              const Icon(
                                Icons.square_foot,
                                size: 16,
                                color: Colors.blue,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                '${widget.room.area} m²',
                                style: const TextStyle(
                                  fontSize: 14,
                                  color: Colors.blue,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 24),

                  // Chọn ngày giờ
                  const Text(
                    'Chọn ngày giờ xem phòng',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  InkWell(
                    onTap: _selectDateTime,
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        border: Border.all(color: Colors.grey[300]!),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.event, color: Colors.blue),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              _selectedDate == null || _selectedTime == null
                                  ? 'Chọn ngày giờ xem phòng'
                                  : '${DateFormat('dd/MM/yyyy').format(_selectedDate!)} lúc ${_selectedTime!.format(context)}',
                              style: TextStyle(
                                fontSize: 16,
                                color:
                                    _selectedDate == null ||
                                        _selectedTime == null
                                    ? Colors.grey
                                    : Colors.black,
                              ),
                            ),
                          ),
                          const Icon(Icons.arrow_drop_down, color: Colors.grey),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 24),

                  // Ghi chú
                  const Text(
                    'Ghi chú (tùy chọn)',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _notesController,
                    maxLines: 3,
                    decoration: InputDecoration(
                      hintText:
                          'Nhập ghi chú cho chủ trọ (ví dụ: thời gian phù hợp, số người xem...)',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                      contentPadding: const EdgeInsets.all(12),
                    ),
                  ),

                  const SizedBox(height: 32),

                  // Nút đặt lịch
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: ElevatedButton.icon(
                      onPressed: _isLoading ? null : _submitBooking,
                      icon: _isLoading
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                valueColor: AlwaysStoppedAnimation<Color>(
                                  Colors.white,
                                ),
                              ),
                            )
                          : const Icon(Icons.event),
                      label: Text(
                        _isLoading ? 'Đang xử lý...' : 'Đặt lịch xem phòng',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.blue,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 16),

                  // Thông tin bổ sung
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.blue[50],
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.blue[200]!),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.info, color: Colors.blue, size: 20),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Chủ trọ sẽ nhận được thông báo và xác nhận lịch hẹn của bạn.',
                            style: TextStyle(
                              fontSize: 14,
                              color: Colors.blue[700],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
