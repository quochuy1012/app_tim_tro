import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:intl/intl.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'models/room_model.dart';
import 'widgets/room_card.dart';
import 'widgets/room_reviews_widget.dart';
import 'user_chat_page.dart';
import 'room_map_page.dart';
import 'booking_page.dart';
import 'review_page.dart';
import 'services/favorite_service.dart';

class RoomDetailPage extends StatefulWidget {
  final Room room;

  const RoomDetailPage({super.key, required this.room});

  @override
  State<RoomDetailPage> createState() => _RoomDetailPageState();
}

class _RoomDetailPageState extends State<RoomDetailPage> {
  final dbRef = FirebaseDatabase.instance.ref();
  final favoriteService = FavoriteService();
  int _currentImageIndex = 0;
  List<Room> _suggestedRooms = [];

  /// Lấy user hiện tại (không cache để đảm bảo đúng user khi đổi tài khoản)
  User? get _currentUser => FirebaseAuth.instance.currentUser;

  @override
  void initState() {
    super.initState();
    _loadSuggestedRooms();
    _incrementViewCount();
    _addToViewedHistory();
  }

  void _showFullscreenImage(BuildContext context, int initialIndex) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => _FullscreenImageViewer(
          images: widget.room.images,
          initialIndex: initialIndex,
          roomId: widget.room.id,
        ),
      ),
    );
  }

  Future<void> _incrementViewCount() async {
    try {
      // Lấy view count hiện tại
      final snapshot = await dbRef
          .child('rooms')
          .child(widget.room.id)
          .child('viewCount')
          .get();

      // Nếu chưa có viewCount, khởi tạo = 1
      final currentCount = snapshot.exists ? (snapshot.value as int? ?? 1) : 1;

      // Tăng view count lên 1
      await dbRef
          .child('rooms')
          .child(widget.room.id)
          .child('viewCount')
          .set(currentCount + 1);

      print(
        '✅ Đã tăng view count: ${widget.room.title} - View count: ${currentCount + 1}',
      );
    } catch (e) {
      print('❌ Lỗi tăng view count: $e');
    }
  }

  Future<void> _addToViewedHistory() async {
    try {
      final userId = _currentUser?.uid;
      if (userId == null) return;
      
      // Thêm vào lịch sử xem của user
      final timestamp = DateTime.now().millisecondsSinceEpoch;
      await dbRef
          .child('users')
          .child(userId)
          .child('viewedRooms')
          .child(widget.room.id)
          .set({
            'roomId': widget.room.id,
            'roomTitle': widget.room.title,
            'roomAddress': widget.room.address,
            'roomPrice': widget.room.price,
            'viewedAt': timestamp,
          });
    } catch (e) {
      print('❌ Lỗi thêm vào lịch sử xem: $e');
    }
  }

  Future<void> _loadSuggestedRooms() async {
    try {
      // Load user favorites
      // Không cần load favorites nữa vì đã sử dụng StreamBuilder

      // Load all approved rooms
      final roomsSnapshot = await dbRef
          .child('rooms')
          .orderByChild('status')
          .equalTo('approved')
          .get();

      if (!roomsSnapshot.exists || roomsSnapshot.value == null) return;

      final roomsMap = roomsSnapshot.value as Map;
      final allRooms = <Room>[];

      roomsMap.forEach((key, value) {
        if (value != null && key != widget.room.id) {
          allRooms.add(Room.fromMap(key, value as Map));
        }
      });

      // Filter rooms by same district
      final sameCityRooms = allRooms.where((room) {
        return room.district == widget.room.district;
      }).toList();

      // Sort by price similarity
      sameCityRooms.sort((a, b) {
        final aDiff = (a.price - widget.room.price).abs();
        final bDiff = (b.price - widget.room.price).abs();
        return aDiff.compareTo(bDiff);
      });

      // Take top 10
      if (mounted) {
        setState(() {
          _suggestedRooms = sameCityRooms.take(10).toList();
        });
      }
    } catch (e) {
      print('❌ Lỗi load bài đăng đề xuất: $e');
    }
  }

  Future<void> _toggleSuggestedFavorite(String roomId) async {
    try {
      await favoriteService.toggleFavorite(roomId);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Có lỗi xảy ra, vui lòng thử lại'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _toggleFavorite() async {
    try {
      final isNowFavorite = await favoriteService.toggleFavorite(
        widget.room.id,
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              isNowFavorite ? 'Đã thêm vào yêu thích' : 'Đã xóa khỏi yêu thích',
            ),
            duration: const Duration(seconds: 1),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Có lỗi xảy ra, vui lòng thử lại'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Widget _buildActionButton({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onPressed,
  }) {
    return ElevatedButton.icon(
      onPressed: onPressed,
      icon: Icon(icon, size: 18),
      label: Text(
        label,
        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
      ),
      style: ElevatedButton.styleFrom(
        backgroundColor: color.withValues(alpha: 0.1),
        foregroundColor: color,
        elevation: 0,
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
          side: BorderSide(color: color.withValues(alpha: 0.3)),
        ),
      ),
    );
  }

  void _reportRoom() {
    String? selectedReason;
    final descriptionController = TextEditingController();
    final reasons = [
      'Thông tin không chính xác',
      'Hình ảnh giả mạo',
      'Giá cả không hợp lý',
      'Lừa đảo',
      'Nội dung không phù hợp',
      'Trùng lặp bài đăng',
      'Spam',
      'Khác',
    ];

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => StatefulBuilder(
        builder: (context, setModalState) => Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(context).viewInsets.bottom,
            left: 20,
            right: 20,
            top: 20,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.flag, color: Colors.red, size: 28),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Text(
                        'Báo cáo bài đăng',
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.close),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                const Text(
                  'Vui lòng chọn lý do báo cáo',
                  style: TextStyle(color: Colors.grey),
                ),
                const SizedBox(height: 20),
                // Reasons list
                ...reasons.map((reason) {
                  return RadioListTile<String>(
                    value: reason,
                    groupValue: selectedReason,
                    title: Text(reason),
                    activeColor: Colors.red,
                    contentPadding: EdgeInsets.zero,
                    onChanged: (value) {
                      setModalState(() {
                        selectedReason = value;
                      });
                    },
                  );
                }).toList(),
                const SizedBox(height: 16),
                // Description
                TextField(
                  controller: descriptionController,
                  maxLines: 4,
                  decoration: InputDecoration(
                    labelText: 'Mô tả chi tiết (không bắt buộc)',
                    hintText: 'Nhập thông tin chi tiết về vấn đề...',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                // Submit button
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton.icon(
                    onPressed: selectedReason == null
                        ? null
                        : () async {
                            try {
                              // Save report to Firebase
                              final reportRef = dbRef.child('reports').push();
                              final currentUser = _currentUser;
                              if (currentUser == null) return;
                              
                              await reportRef.set({
                                'roomId': widget.room.id,
                                'roomTitle': widget.room.title,
                                'reporterId': currentUser.uid,
                                'reporterName':
                                    currentUser.displayName ?? 'Người dùng',
                                'reporterEmail': currentUser.email ?? '',
                                'reason': selectedReason,
                                'description': descriptionController.text
                                    .trim(),
                                'timestamp':
                                    DateTime.now().millisecondsSinceEpoch,
                                'status': 'pending',
                              });

                              if (mounted) {
                                Navigator.pop(context);
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Row(
                                      children: [
                                        Icon(
                                          Icons.check_circle,
                                          color: Colors.white,
                                        ),
                                        SizedBox(width: 12),
                                        Expanded(
                                          child: Text(
                                            'Đã gửi báo cáo thành công!\nAdmin sẽ xem xét trong thời gian sớm nhất.',
                                          ),
                                        ),
                                      ],
                                    ),
                                    backgroundColor: Colors.green,
                                    duration: Duration(seconds: 4),
                                  ),
                                );
                              }
                            } catch (e) {
                              if (mounted) {
                                Navigator.pop(context);
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Row(
                                      children: [
                                        const Icon(
                                          Icons.error,
                                          color: Colors.white,
                                        ),
                                        const SizedBox(width: 12),
                                        Expanded(
                                          child: Text(
                                            'Lỗi gửi báo cáo: ${e.toString()}\n'
                                            'Vui lòng kiểm tra kết nối và thử lại.',
                                          ),
                                        ),
                                      ],
                                    ),
                                    backgroundColor: Colors.red,
                                    duration: const Duration(seconds: 5),
                                    action: SnackBarAction(
                                      label: 'Đóng',
                                      textColor: Colors.white,
                                      onPressed: () {},
                                    ),
                                  ),
                                );
                              }
                            }
                          },
                    icon: const Icon(Icons.send),
                    label: const Text(
                      'Gửi báo cáo',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.red,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final formatter = NumberFormat.currency(locale: 'vi_VN', symbol: '₫');

    return Scaffold(
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            // Image Carousel AppBar với gradient đặc sắc
            SliverAppBar(
              expandedHeight: 280,
              pinned: true,
              backgroundColor: Colors.blue.shade600,
              elevation: 0,
              iconTheme: const IconThemeData(color: Colors.white),
              leading: IconButton(
                onPressed: () => Navigator.pop(context),
                icon: const Icon(Icons.arrow_back, color: Colors.white),
                tooltip: 'Quay lại',
              ),
              flexibleSpace: FlexibleSpaceBar(
                background: Stack(
                  children: [
                    // Gradient overlay
                    Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            Colors.blue.shade600.withValues(alpha: 0.3),
                            Colors.purple.shade500.withValues(alpha: 0.2),
                            Colors.pink.shade400.withValues(alpha: 0.1),
                          ],
                        ),
                      ),
                    ),
                    PageView.builder(
                      itemCount: widget.room.images.length,
                      onPageChanged: (index) {
                        setState(() {
                          _currentImageIndex = index;
                        });
                      },
                      itemBuilder: (context, index) {
                        return GestureDetector(
                          onTap: () {
                            // Mở fullscreen image viewer với zoom
                            _showFullscreenImage(context, index);
                          },
                          child: Hero(
                            tag: 'room_image_${widget.room.id}_$index',
                            child: Container(
                              color: Colors.black,
                              child: Image.network(
                                widget.room.images[index],
                                fit: BoxFit.contain,
                                errorBuilder: (context, error, stackTrace) {
                                  return Container(
                                    color: Colors.grey[300],
                                    child: const Center(
                                      child: Icon(
                                        Icons.image_not_supported,
                                        size: 50,
                                        color: Colors.grey,
                                      ),
                                    ),
                                  );
                                },
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                    // Gradient overlay cho indicator rõ hơn
                    Positioned(
                      bottom: 0,
                      left: 0,
                      right: 0,
                      child: Container(
                        height: 80,
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.bottomCenter,
                            end: Alignment.topCenter,
                            colors: [
                              Colors.black.withValues(alpha: 0.6),
                              Colors.transparent,
                            ],
                          ),
                        ),
                      ),
                    ),
                    // Image indicator
                    Positioned(
                      bottom: 16,
                      left: 0,
                      right: 0,
                      child: Center(
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.7),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.image,
                                color: Colors.white,
                                size: 16,
                              ),
                              const SizedBox(width: 8),
                              Text(
                                '${_currentImageIndex + 1}/${widget.room.images.length}',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w600,
                                  fontSize: 14,
                                ),
                              ),
                              const SizedBox(width: 8),
                              const Icon(
                                Icons.zoom_in,
                                color: Colors.white,
                                size: 16,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Content
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Price & Area với gradient card
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            Colors.blue.shade50,
                            Colors.purple.shade50,
                            Colors.pink.shade50,
                          ],
                        ),
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.blue.withValues(alpha: 0.2),
                            blurRadius: 10,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Giá thuê',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: Colors.grey[600],
                                  ),
                                ),
                                const SizedBox(height: 4),
                                ShaderMask(
                                  shaderCallback: (bounds) => LinearGradient(
                                    colors: [
                                      Colors.red.shade600,
                                      Colors.orange.shade600,
                                    ],
                                  ).createShader(bounds),
                                  child: Text(
                                    formatter.format(widget.room.price),
                                    style: const TextStyle(
                                      fontSize: 28,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.white,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 10,
                            ),
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: [
                                  Colors.blue.shade500,
                                  Colors.purple.shade500,
                                ],
                              ),
                              borderRadius: BorderRadius.circular(12),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.blue.withValues(alpha: 0.3),
                                  blurRadius: 8,
                                  offset: const Offset(0, 2),
                                ),
                              ],
                            ),
                            child: Row(
                              children: [
                                const Icon(
                                  Icons.square_foot,
                                  color: Colors.white,
                                  size: 20,
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  '${widget.room.area} m²',
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.white,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Title
                    Text(
                      widget.room.title,
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 12),

                    // Location
                    Row(
                      children: [
                        const Icon(
                          Icons.location_on,
                          color: Colors.red,
                          size: 20,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            '${widget.room.address}, ${widget.room.ward}, ${widget.room.district}, ${widget.room.province}',
                            style: const TextStyle(fontSize: 15),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    // Google Maps (if location available)
                    if (widget.room.latitude != null &&
                        widget.room.longitude != null) ...[
                      Container(
                        height: 200,
                        decoration: BoxDecoration(
                          border: Border.all(color: Colors.grey[300]!),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: FlutterMap(
                            options: MapOptions(
                              initialCenter: LatLng(
                                widget.room.latitude!,
                                widget.room.longitude!,
                              ),
                              initialZoom: 15.0,
                              interactionOptions: const InteractionOptions(
                                flags: InteractiveFlag.all,
                              ),
                            ),
                            children: [
                              TileLayer(
                                urlTemplate:
                                    'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                                userAgentPackageName: 'com.example.demo',
                              ),
                              MarkerLayer(
                                markers: [
                                  Marker(
                                    point: LatLng(
                                      widget.room.latitude!,
                                      widget.room.longitude!,
                                    ),
                                    width: 80,
                                    height: 80,
                                    child: const Icon(
                                      Icons.location_on,
                                      color: Colors.red,
                                      size: 40,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 24),
                    ],

                    // Description
                    const Text(
                      'Mô tả',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      widget.room.description,
                      style: const TextStyle(fontSize: 15, height: 1.5),
                    ),
                    const SizedBox(height: 24),

                    // Amenities
                    if (widget.room.amenities.isNotEmpty) ...[
                      const Text(
                        'Tiện nghi',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: widget.room.amenities.map((amenity) {
                          return Chip(
                            label: Text(amenity),
                            avatar: const Icon(Icons.check, size: 16),
                            backgroundColor: Colors.green[50],
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 24),
                    ],

                    // Action Buttons
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.grey[50],
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.grey[200]!),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Hành động',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: Colors.black87,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              // Yêu thích
                              Expanded(
                                child: StreamBuilder<bool>(
                                  stream: favoriteService.isFavoriteStream(
                                    widget.room.id,
                                  ),
                                  builder: (context, snapshot) {
                                    final isFavorite = snapshot.data ?? false;
                                    return _buildActionButton(
                                      icon: isFavorite
                                          ? Icons.favorite
                                          : Icons.favorite_border,
                                      label: isFavorite
                                          ? 'Đã yêu thích'
                                          : 'Yêu thích',
                                      color: isFavorite
                                          ? Colors.red
                                          : Colors.grey,
                                      onPressed: _toggleFavorite,
                                    );
                                  },
                                ),
                              ),
                              const SizedBox(width: 8),
                              // Báo cáo
                              Expanded(
                                child: _buildActionButton(
                                  icon: Icons.flag,
                                  label: 'Báo cáo',
                                  color: Colors.orange,
                                  onPressed: _reportRoom,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              // Xem bản đồ
                              Expanded(
                                child: _buildActionButton(
                                  icon: Icons.map,
                                  label: 'Xem bản đồ',
                                  color: Colors.blue,
                                  onPressed: () {
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (_) =>
                                            RoomMapPage(room: widget.room),
                                      ),
                                    );
                                  },
                                ),
                              ),
                              const SizedBox(width: 8),
                              // Nhắn tin - chỉ hiện khi không phải phòng của mình
                              if (_currentUser != null && widget.room.ownerId != _currentUser!.uid)
                                Expanded(
                                  child: _buildActionButton(
                                    icon: Icons.chat_bubble,
                                    label: 'Nhắn tin',
                                    color: Colors.green,
                                    onPressed: () {
                                      Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                          builder: (_) => UserChatPage(
                                            receiverId: widget.room.ownerId,
                                            receiverName: widget.room.ownerName,
                                            receiverEmail:
                                                widget.room.ownerPhone,
                                            roomTitle: widget.room.title,
                                          ),
                                        ),
                                      );
                                    },
                                  ),
                                )
                              else
                                const Expanded(child: SizedBox()),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              // Đặt lịch - chỉ hiện khi không phải phòng của mình
                              if (_currentUser != null && widget.room.ownerId != _currentUser!.uid)
                                Expanded(
                                  child: _buildActionButton(
                                    icon: Icons.event,
                                    label: 'Đặt lịch xem',
                                    color: Colors.orange,
                                    onPressed: () {
                                      Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                          builder: (_) =>
                                              BookingPage(room: widget.room),
                                        ),
                                      ).then((result) {
                                        if (result == true) {
                                          // Refresh logic if needed
                                        }
                                      });
                                    },
                                  ),
                                )
                              else
                                const Expanded(child: SizedBox()),
                              const SizedBox(width: 8),
                              // Đánh giá - chỉ hiện khi không phải phòng của mình
                              if (_currentUser != null && widget.room.ownerId != _currentUser!.uid)
                                Expanded(
                                  child: _buildActionButton(
                                    icon: Icons.star,
                                    label: 'Đánh giá',
                                    color: Colors.amber,
                                    onPressed: () {
                                      Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                          builder: (_) =>
                                              ReviewPage(room: widget.room),
                                        ),
                                      ).then((result) {
                                        if (result == true) {
                                          // Refresh logic if needed
                                        }
                                      });
                                    },
                                  ),
                                )
                              else
                                const Expanded(child: SizedBox()),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),

                    // Owner Info
                    const Text(
                      'Thông tin liên hệ',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          children: [
                            Row(
                              children: [
                                const CircleAvatar(
                                  radius: 25,
                                  backgroundColor: Colors.blue,
                                  child: Icon(
                                    Icons.person,
                                    color: Colors.white,
                                    size: 30,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        widget.room.ownerName,
                                        style: const TextStyle(
                                          fontSize: 16,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                      Text(
                                        widget.room.ownerPhone,
                                        style: TextStyle(
                                          fontSize: 14,
                                          color: Colors.grey[600],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: Colors.blue.withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(
                                  color: Colors.blue.withValues(alpha: 0.3),
                                ),
                              ),
                              child: Row(
                                children: [
                                  const Icon(
                                    Icons.info_outline,
                                    color: Colors.blue,
                                    size: 20,
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      'Để liên hệ với người đăng bài, hãy sử dụng nút "Nhắn tin" ở phía trên.',
                                      style: TextStyle(
                                        fontSize: 12,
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
                    const SizedBox(height: 20),

                    // Đánh giá phòng
                    RoomReviewsWidget(room: widget.room),

                    // Bài đăng đề xuất
                    if (_suggestedRooms.isNotEmpty) ...[
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: Row(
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
                              'Bài đăng tương tự',
                              style: TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                                color: Colors.black87,
                              ),
                            ),
                            const Spacer(),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                gradient: const LinearGradient(
                                  colors: [
                                    Color(0xFF4A90E2),
                                    Color(0xFF50C9FF),
                                  ],
                                ),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                '${_suggestedRooms.length} phòng',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      ..._suggestedRooms.map(
                        (room) => StreamBuilder<bool>(
                          stream: favoriteService.isFavoriteStream(room.id),
                          builder: (context, snapshot) {
                            final isFavorite = snapshot.data ?? false;
                            return RoomCard(
                              room: room,
                              isFavorite: isFavorite,
                              onTap: () {
                                Navigator.pushReplacement(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => RoomDetailPage(room: room),
                                  ),
                                );
                              },
                              onFavoriteToggle: () =>
                                  _toggleSuggestedFavorite(room.id),
                            );
                          },
                        ),
                      ),
                      const SizedBox(height: 20),
                    ],

                    const SizedBox(height: 100), // Space for bottom buttons
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// Widget để xem ảnh fullscreen với zoom
class _FullscreenImageViewer extends StatefulWidget {
  final List<String> images;
  final int initialIndex;
  final String roomId;

  const _FullscreenImageViewer({
    required this.images,
    required this.initialIndex,
    required this.roomId,
  });

  @override
  State<_FullscreenImageViewer> createState() => _FullscreenImageViewerState();
}

class _FullscreenImageViewerState extends State<_FullscreenImageViewer> {
  late PageController _pageController;
  late TransformationController _transformationController;
  late int _currentIndex;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex;
    _pageController = PageController(initialPage: widget.initialIndex);
    _transformationController = TransformationController();
  }

  @override
  void dispose() {
    _pageController.dispose();
    _transformationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          // Image viewer với zoom
          PageView.builder(
            controller: _pageController,
            itemCount: widget.images.length,
            onPageChanged: (index) {
              setState(() {
                _currentIndex = index;
                // Reset zoom khi chuyển ảnh
                _transformationController.value = Matrix4.identity();
              });
            },
            itemBuilder: (context, index) {
              return Hero(
                tag: 'room_image_${widget.roomId}_$index',
                child: InteractiveViewer(
                  transformationController: _transformationController,
                  minScale: 0.5,
                  maxScale: 4.0,
                  child: Center(
                    child: Image.network(
                      widget.images[index],
                      fit: BoxFit.contain,
                      loadingBuilder: (context, child, loadingProgress) {
                        if (loadingProgress == null) return child;
                        return Center(
                          child: CircularProgressIndicator(
                            value: loadingProgress.expectedTotalBytes != null
                                ? loadingProgress.cumulativeBytesLoaded /
                                      loadingProgress.expectedTotalBytes!
                                : null,
                            color: Colors.white,
                          ),
                        );
                      },
                      errorBuilder: (context, error, stackTrace) {
                        return const Center(
                          child: Icon(
                            Icons.image_not_supported,
                            size: 100,
                            color: Colors.grey,
                          ),
                        );
                      },
                    ),
                  ),
                ),
              );
            },
          ),

          // Top bar
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: Container(
              padding: EdgeInsets.only(top: MediaQuery.of(context).padding.top),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.black.withValues(alpha: 0.7),
                    Colors.transparent,
                  ],
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(
                      Icons.close,
                      color: Colors.white,
                      size: 28,
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.6),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.image, color: Colors.white, size: 18),
                        const SizedBox(width: 8),
                        Text(
                          '${_currentIndex + 1}/${widget.images.length}',
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w600,
                            fontSize: 16,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 48), // Balance for close button
                ],
              ),
            ),
          ),

          // Bottom instructions
          Positioned(
            bottom: 40,
            left: 0,
            right: 0,
            child: Center(
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.6),
                  borderRadius: BorderRadius.circular(24),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.swipe, color: Colors.white, size: 18),
                    SizedBox(width: 8),
                    Text(
                      'Vuốt để chuyển ảnh',
                      style: TextStyle(color: Colors.white, fontSize: 13),
                    ),
                    SizedBox(width: 16),
                    Icon(Icons.zoom_in, color: Colors.white, size: 18),
                    SizedBox(width: 8),
                    Text(
                      'Pinch để zoom',
                      style: TextStyle(color: Colors.white, fontSize: 13),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
