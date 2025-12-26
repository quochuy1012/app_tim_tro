import 'package:flutter/material.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:intl/intl.dart';
import '../models/booking_model.dart';
import '../room_detail_page.dart';
import '../models/room_model.dart';

class ManageBookingsPage extends StatefulWidget {
  const ManageBookingsPage({super.key});

  @override
  State<ManageBookingsPage> createState() => _ManageBookingsPageState();
}

class _ManageBookingsPageState extends State<ManageBookingsPage>
    with SingleTickerProviderStateMixin {
  final dbRef = FirebaseDatabase.instance.ref();
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  // Helper function to safely parse booking from Firebase data
  RoomBooking? _parseBooking(String bookingId, dynamic data) {
    try {
      if (data == null) return null;
      if (data is! Map) return null;

      // Safely extract each field
      final roomId = _safeString(data['roomId'], '');
      final roomTitle = _safeString(data['roomTitle'], '');
      final roomAddress = _safeString(data['roomAddress'], '');
      final tenantId = _safeString(data['tenantId'], '');
      final tenantName = _safeString(data['tenantName'], '');
      final tenantPhone = _safeString(data['tenantPhone'], '');
      final tenantEmail = _safeString(data['tenantEmail'], '');
      final ownerId = _safeString(data['ownerId'], '');
      final ownerName = _safeString(data['ownerName'], '');
      final ownerPhone = _safeString(data['ownerPhone'], '');
      final ownerEmail = _safeString(data['ownerEmail'], '');
      final bookingDateTime = DateTime.fromMillisecondsSinceEpoch(
        _safeInt(data['bookingDateTime'], DateTime.now().millisecondsSinceEpoch),
      );
      final status = _safeString(data['status'], 'pending');
      final notes = _safeStringNullable(data['notes']);
      final ownerNotes = _safeStringNullable(data['ownerNotes']);
      final createdAt = _safeInt(data['createdAt'], DateTime.now().millisecondsSinceEpoch);
      final confirmedAt = _safeIntNullable(data['confirmedAt']);
      final rejectedAt = _safeIntNullable(data['rejectedAt']);
      final rejectionReason = _safeStringNullable(data['rejectionReason']);

      return RoomBooking(
        id: bookingId,
        roomId: roomId,
        roomTitle: roomTitle,
        roomAddress: roomAddress,
        tenantId: tenantId,
        tenantName: tenantName,
        tenantPhone: tenantPhone,
        tenantEmail: tenantEmail,
        ownerId: ownerId,
        ownerName: ownerName,
        ownerPhone: ownerPhone,
        ownerEmail: ownerEmail,
        bookingDateTime: bookingDateTime,
        status: status,
        notes: notes,
        ownerNotes: ownerNotes,
        createdAt: createdAt,
        confirmedAt: confirmedAt,
        rejectedAt: rejectedAt,
        rejectionReason: rejectionReason,
      );
    } catch (e) {
      print('❌ Error parsing booking $bookingId: $e');
      return null;
    }
  }

  // Helper to safely convert to String
  String _safeString(dynamic value, String defaultValue) {
    if (value == null) return defaultValue;
    if (value is String) return value;
    return value.toString();
  }

  // Helper to safely convert to nullable String
  String? _safeStringNullable(dynamic value) {
    if (value == null) return null;
    if (value is String) {
      if (value.isEmpty) return null;
      return value;
    }
    return null;
  }

  // Helper to safely convert to int
  int _safeInt(dynamic value, int defaultValue) {
    if (value == null) return defaultValue;
    if (value is int) return value;
    if (value is double) return value.toInt();
    if (value is String) {
      final parsed = int.tryParse(value);
      if (parsed != null) return parsed;
    }
    return defaultValue;
  }

  // Helper to safely convert to nullable int
  int? _safeIntNullable(dynamic value) {
    if (value == null) return null;
    if (value is int) return value;
    if (value is double) return value.toInt();
    if (value is String) {
      return int.tryParse(value);
    }
    return null;
  }

  Future<void> _viewRoomDetail(String roomId) async {
    try {
      final roomSnapshot = await dbRef.child('rooms').child(roomId).get();
      if (roomSnapshot.exists && roomSnapshot.value is Map) {
        final room = Room.fromMap(roomId, roomSnapshot.value as Map);
        if (mounted) {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => RoomDetailPage(room: room)),
          );
        }
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Bài đăng không tồn tại hoặc đã bị xóa'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Lỗi: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Widget _buildBookingCard(RoomBooking booking) {
    final dateFormat = DateFormat('dd/MM/yyyy HH:mm');
    final bookingDate = dateFormat.format(booking.bookingDateTime);
    final createdDate = dateFormat.format(DateTime.fromMillisecondsSinceEpoch(booking.createdAt));

    Color statusColor;
    IconData statusIcon;
    String statusText;

    switch (booking.status) {
      case 'confirmed':
        statusColor = Colors.green;
        statusIcon = Icons.check_circle;
        statusText = 'Đã xác nhận';
        break;
      case 'rejected':
        statusColor = Colors.red;
        statusIcon = Icons.cancel;
        statusText = 'Đã từ chối';
        break;
      case 'completed':
        statusColor = Colors.blue;
        statusIcon = Icons.done_all;
        statusText = 'Hoàn thành';
        break;
      case 'cancelled':
        statusColor = Colors.grey;
        statusIcon = Icons.block;
        statusText = 'Đã hủy';
        break;
      default:
        statusColor = Colors.orange;
        statusIcon = Icons.hourglass_empty;
        statusText = 'Chờ xác nhận';
    }

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      elevation: 2,
      child: ExpansionTile(
        leading: Icon(Icons.calendar_today, color: statusColor, size: 28),
        title: Text(
          booking.roomTitle,
          style: const TextStyle(fontWeight: FontWeight.bold),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 4),
            Row(
              children: [
                Icon(statusIcon, size: 16, color: statusColor),
                const SizedBox(width: 4),
                Text(
                  statusText,
                  style: TextStyle(
                    color: statusColor,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              'Ngày xem: $bookingDate',
              style: const TextStyle(fontSize: 13),
            ),
            Text(
              'Đặt lúc: $createdDate',
              style: TextStyle(fontSize: 12, color: Colors.grey[600]),
            ),
          ],
        ),
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildInfoRow('Địa chỉ phòng', booking.roomAddress),
                const Divider(),
                _buildInfoRow('Người đặt', booking.tenantName),
                _buildInfoRow('SĐT người đặt', booking.tenantPhone),
                _buildInfoRow('Email', booking.tenantEmail),
                const Divider(),
                _buildInfoRow('Chủ phòng', booking.ownerName),
                _buildInfoRow('SĐT chủ phòng', booking.ownerPhone),
                if (booking.notes != null && booking.notes!.isNotEmpty)
                  _buildInfoRow('Ghi chú', booking.notes!),
                if (booking.ownerNotes != null && booking.ownerNotes!.isNotEmpty)
                  _buildInfoRow('Ghi chú chủ phòng', booking.ownerNotes!),
                if (booking.rejectionReason != null && booking.rejectionReason!.isNotEmpty)
                  _buildInfoRow('Lý do từ chối', booking.rejectionReason!),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => _viewRoomDetail(booking.roomId),
                        icon: const Icon(Icons.visibility),
                        label: const Text('Xem bài đăng'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.blue,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(
              '$label:',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
          Expanded(
            child: Text(value, style: TextStyle(color: Colors.grey[700])),
          ),
        ],
      ),
    );
  }

  Widget _buildBookingsList(List<RoomBooking> bookings) {
    if (bookings.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.calendar_today_outlined, size: 80, color: Colors.grey[400]),
            const SizedBox(height: 16),
            Text(
              'Chưa có lịch hẹn nào',
              style: TextStyle(fontSize: 16, color: Colors.grey[600]),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      itemCount: bookings.length,
      itemBuilder: (context, index) {
        return _buildBookingCard(bookings[index]);
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Quản lý lịch hẹn'),
        backgroundColor: Colors.blue,
        foregroundColor: Colors.white,
        bottom: TabBar(
          controller: _tabController,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white70,
          indicatorColor: Colors.white,
          isScrollable: true,
          tabs: const [
            Tab(text: 'Chờ xác nhận'),
            Tab(text: 'Đã xác nhận'),
            Tab(text: 'Đã từ chối'),
            Tab(text: 'Tất cả'),
          ],
        ),
      ),
      body: StreamBuilder(
        stream: dbRef.child('bookings').onValue,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.error, size: 64, color: Colors.red),
                  const SizedBox(height: 16),
                  Text(
                    'Lỗi tải dữ liệu: ${snapshot.error}',
                    style: const TextStyle(color: Colors.red),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            );
          }

          // Parse bookings safely
          final List<RoomBooking> allBookings = [];
          
          final snapshotValue = snapshot.data?.snapshot.value;
          if (snapshotValue != null && snapshotValue is Map) {
            for (var entry in snapshotValue.entries) {
              final bookingId = entry.key.toString();
              final booking = _parseBooking(bookingId, entry.value);
              if (booking != null) {
                allBookings.add(booking);
              }
            }
          }

          // Sort by booking datetime (newest first)
          allBookings.sort((a, b) => b.bookingDateTime.compareTo(a.bookingDateTime));

          // Filter bookings for each tab
          final pendingBookings = allBookings
              .where((b) => b.status == 'pending')
              .toList();
          final confirmedBookings = allBookings
              .where((b) => b.status == 'confirmed')
              .toList();
          final rejectedBookings = allBookings
              .where((b) => b.status == 'rejected')
              .toList();

          return TabBarView(
            controller: _tabController,
            children: [
              _buildBookingsList(pendingBookings),
              _buildBookingsList(confirmedBookings),
              _buildBookingsList(rejectedBookings),
              _buildBookingsList(allBookings),
            ],
          );
        },
      ),
    );
  }
}



