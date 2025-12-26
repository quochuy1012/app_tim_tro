import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'manage_users_page.dart';
import 'manage_reports_page.dart';
import 'manage_bookings_page.dart';
import 'rooms_filter_page.dart';
import 'users_filter_page.dart';
import 'admin_chats_page.dart';
import 'create_notification_page.dart';
import 'statistics_chart_page.dart';
import '../login_page.dart';
import '../services/auth_service.dart';

class AdminPanel extends StatefulWidget {
  const AdminPanel({super.key});

  @override
  State<AdminPanel> createState() => _AdminPanelState();
}

class _AdminPanelState extends State<AdminPanel> {
  final user = FirebaseAuth.instance.currentUser!;
  final dbRef = FirebaseDatabase.instance.ref();

  int _pendingPostsCount = 0;
  int _totalUsersCount = 0;
  int _totalRoomsCount = 0;
  int _approvedRoomsCount = 0;
  int _rejectedPostsCount = 0;
  int _adminCount = 0;
  int _todayPostsCount = 0;
  int _todayUsersCount = 0;
  int _unreadMessagesCount = 0;

  @override
  void initState() {
    super.initState();
    _loadStatistics();
  }

  Future<void> _loadStatistics() async {
    try {
      // Reset tất cả về 0
      _pendingPostsCount = 0;
      _totalUsersCount = 0;
      _totalRoomsCount = 0;
      _approvedRoomsCount = 0;
      _rejectedPostsCount = 0;
      _adminCount = 0;
      _todayPostsCount = 0;
      _todayUsersCount = 0;
      _unreadMessagesCount = 0;

      final now = DateTime.now();
      final todayStart = DateTime(
        now.year,
        now.month,
        now.day,
      ).millisecondsSinceEpoch;

      // Load rooms statistics
      try {
        final roomsSnapshot = await dbRef.child('rooms').get();
        if (roomsSnapshot.exists && roomsSnapshot.value != null) {
          final rooms = roomsSnapshot.value as Map;
          _totalRoomsCount = rooms.length;

          int pending = 0, approved = 0, rejected = 0, today = 0;

          for (var room in rooms.values) {
            if (room == null) continue;

            final status = room['status']?.toString() ?? '';
            final timestamp = room['timestamp'];

            // Đếm theo status
            if (status == 'pending') pending++;
            if (status == 'approved') approved++;
            if (status == 'rejected') rejected++;

            // Đếm bài đăng hôm nay
            if (timestamp != null) {
              final ts = (timestamp is int)
                  ? timestamp
                  : (timestamp is double)
                  ? timestamp.toInt()
                  : 0;
              if (ts >= todayStart) today++;
            }
          }

          _pendingPostsCount = pending;
          _approvedRoomsCount = approved;
          _rejectedPostsCount = rejected;
          _todayPostsCount = today;

          print(
            '📊 Rooms: Total=$_totalRoomsCount, Pending=$pending, Approved=$approved, Rejected=$rejected, Today=$today',
          );
        }
      } catch (e) {
        print('❌ Lỗi load rooms: $e');
      }

      // Load users statistics
      try {
        final usersSnapshot = await dbRef.child('users').get();
        if (usersSnapshot.exists && usersSnapshot.value != null) {
          final users = usersSnapshot.value as Map;
          _totalUsersCount = users.length;

          int admin = 0, todayUsers = 0;

          for (var userEntry in users.entries) {
            final userData = userEntry.value;
            if (userData == null || userData is! Map) continue;

            final role = userData['role']?.toString() ?? '';
            final createdAt = userData['createdAt'];

            // Đếm admin
            if (role == 'admin') admin++;

            // Đếm user đăng ký hôm nay
            if (createdAt != null) {
              final ts = (createdAt is int)
                  ? createdAt
                  : (createdAt is double)
                  ? createdAt.toInt()
                  : 0;
              if (ts >= todayStart) todayUsers++;
            }
          }

          _adminCount = admin;
          _todayUsersCount = todayUsers;

          print(
            '👥 Users: Total=$_totalUsersCount, Admin=$admin, Today=$todayUsers',
          );
        }
      } catch (e) {
        print('❌ Lỗi load users: $e');
      }


      // Load chat statistics
      try {
        final conversationsSnapshot = await dbRef.child('conversations').get();
        if (conversationsSnapshot.exists &&
            conversationsSnapshot.value != null) {
          final conversations = conversationsSnapshot.value as Map;
          int totalUnread = 0;

          for (var conv in conversations.values) {
            if (conv == null) continue;

            final unreadCount = conv['unreadCount'];
            if (unreadCount != null) {
              final count = (unreadCount is int)
                  ? unreadCount
                  : (unreadCount is double)
                  ? unreadCount.toInt()
                  : 0;
              totalUnread += count;
            }
          }

          _unreadMessagesCount = totalUnread;
        }
      } catch (e) {
        print('❌ Lỗi load chats: $e');
      }

      if (mounted) {
        setState(() {});
      }
    } catch (e) {
      print('❌ Lỗi load statistics: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Lỗi tải thống kê: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _signOut() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Xác nhận đăng xuất'),
        content: const Text('Bạn có chắc muốn đăng xuất khỏi Admin Panel?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Hủy'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Đăng xuất'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      // Xóa thông tin đăng nhập đã lưu
      await AuthService.clearLoginState();
      await FirebaseAuth.instance.signOut();
      if (mounted) {
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (_) => const LoginPage()),
          (route) => false,
        );
      }
    }
  }

  Widget _buildStatCard(
    String title,
    String value,
    IconData icon,
    Color color,
    VoidCallback? onTap,
  ) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withValues(alpha: 0.2)),
          boxShadow: [
            BoxShadow(
              color: color.withValues(alpha: 0.1),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(icon, size: 20, color: color),
              ),
              const SizedBox(height: 6),
              Flexible(
                child: TweenAnimationBuilder<int>(
                  tween: IntTween(begin: 0, end: int.tryParse(value) ?? 0),
                  duration: const Duration(milliseconds: 600),
                  builder: (context, value, child) {
                    return Text(
                      value.toString(),
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: color,
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 2),
              Flexible(
                child: Text(
                  title,
                  style: TextStyle(
                    fontSize: 9,
                    color: Colors.grey[700],
                    fontWeight: FontWeight.w500,
                  ),
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMenuCard(
    String title,
    String subtitle,
    IconData icon,
    Color color,
    VoidCallback onTap,
  ) {
    return Card(
      elevation: 2,
      margin: const EdgeInsets.symmetric(horizontal: 0, vertical: 6),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      color,
                      color.withValues(alpha: 0.7),
                    ],
                  ),
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: [
                    BoxShadow(
                      color: color.withValues(alpha: 0.3),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Icon(icon, color: Colors.white, size: 24),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                        letterSpacing: 0.3,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontSize: 13,
                        color: Colors.grey[600],
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.arrow_forward_ios,
                size: 18,
                color: Colors.grey[400],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildChatMenuCard() {
    return Card(
      elevation: 2,
      margin: const EdgeInsets.symmetric(horizontal: 0, vertical: 6),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: InkWell(
        onTap: () async {
          await Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const AdminChatsPage()),
          );
          _loadStatistics();
        },
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Stack(
                clipBehavior: Clip.none,
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          Colors.green,
                          Colors.green.withValues(alpha: 0.7),
                        ],
                      ),
                      borderRadius: BorderRadius.circular(12),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.green.withValues(alpha: 0.3),
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: const Icon(Icons.chat, color: Colors.white, size: 24),
                  ),
                  if (_unreadMessagesCount > 0)
                    Positioned(
                      right: -6,
                      top: -6,
                      child: Container(
                        padding: const EdgeInsets.all(5),
                        decoration: const BoxDecoration(
                          color: Colors.red,
                          shape: BoxShape.circle,
                        ),
                        constraints: const BoxConstraints(
                          minWidth: 22,
                          minHeight: 22,
                        ),
                        child: Center(
                          child: Text(
                            _unreadMessagesCount > 99 ? '99+' : '$_unreadMessagesCount',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Text(
                          'Quản lý Chat',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                            letterSpacing: 0.3,
                          ),
                        ),
                        if (_unreadMessagesCount > 0) ...[
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.red,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              '$_unreadMessagesCount tin mới',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Trả lời tin nhắn từ người dùng',
                      style: TextStyle(
                        fontSize: 13,
                        color: Colors.grey[600],
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.arrow_forward_ios,
                size: 18,
                color: Colors.grey[400],
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Admin Panel',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            letterSpacing: 0.5,
          ),
        ),
        backgroundColor: Colors.blue.shade700,
        foregroundColor: Colors.white,
        elevation: 0,
        actions: [
          IconButton(
            onPressed: _loadStatistics,
            icon: const Icon(Icons.refresh),
            tooltip: 'Làm mới',
          ),
          IconButton(
            onPressed: _signOut,
            icon: const Icon(Icons.logout),
            tooltip: 'Đăng xuất',
          ),
        ],
      ),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _loadStatistics,
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Welcome message
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        Colors.blue.shade600,
                        Colors.purple.shade500,
                        Colors.pink.shade400,
                      ],
                    ),
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.purple.withValues(alpha: 0.3),
                        blurRadius: 15,
                        offset: const Offset(0, 5),
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(
                          Icons.admin_panel_settings_rounded,
                          color: Colors.white,
                          size: 32,
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Chào mừng Admin!',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 22,
                                fontWeight: FontWeight.bold,
                                letterSpacing: 0.5,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              user.email ?? '',
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.9),
                                fontSize: 13,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),

                // Statistics
                Row(
                  children: [
                    Icon(Icons.analytics, color: Colors.blue.shade600, size: 24),
                    const SizedBox(width: 8),
                    const Text(
                      'Thống kê hệ thống',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                GridView.count(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  crossAxisCount: 3,
                  mainAxisSpacing: 10,
                  crossAxisSpacing: 10,
                  childAspectRatio: 0.95,
                  children: [
                    // Thống kê bài đăng
                    _buildStatCard(
                      'Tổng bài',
                      _totalRoomsCount.toString(),
                      Icons.home,
                      Colors.blue,
                      () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const RoomsFilterPage(
                              filterType: 'all',
                              title: 'Tất cả bài đăng',
                            ),
                          ),
                        ).then((_) => _loadStatistics());
                      },
                    ),
                    _buildStatCard(
                      'Chờ duyệt',
                      _pendingPostsCount.toString(),
                      Icons.hourglass_empty,
                      Colors.orange,
                      () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const RoomsFilterPage(
                              filterType: 'pending',
                              title: 'Bài chờ duyệt',
                            ),
                          ),
                        ).then((_) => _loadStatistics());
                      },
                    ),
                    _buildStatCard(
                      'Đã duyệt',
                      _approvedRoomsCount.toString(),
                      Icons.check_circle,
                      Colors.green,
                      () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const RoomsFilterPage(
                              filterType: 'approved',
                              title: 'Bài đã duyệt',
                            ),
                          ),
                        ).then((_) => _loadStatistics());
                      },
                    ),
                    _buildStatCard(
                      'Bị từ chối',
                      _rejectedPostsCount.toString(),
                      Icons.cancel,
                      Colors.red,
                      () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const RoomsFilterPage(
                              filterType: 'rejected',
                              title: 'Bài bị từ chối',
                            ),
                          ),
                        ).then((_) => _loadStatistics());
                      },
                    ),
                    _buildStatCard(
                      'Đăng hôm nay',
                      _todayPostsCount.toString(),
                      Icons.today,
                      Colors.purple,
                      () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const RoomsFilterPage(
                              filterType: 'today',
                              title: 'Bài đăng hôm nay',
                            ),
                          ),
                        ).then((_) => _loadStatistics());
                      },
                    ),

                    // Thống kê người dùng
                    _buildStatCard(
                      'Người dùng',
                      _totalUsersCount.toString(),
                      Icons.people,
                      Colors.cyan,
                      () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const UsersFilterPage(
                              filterType: 'all',
                              title: 'Tất cả người dùng',
                            ),
                          ),
                        ).then((_) => _loadStatistics());
                      },
                    ),
                    _buildStatCard(
                      'Admin',
                      _adminCount.toString(),
                      Icons.admin_panel_settings,
                      Colors.deepOrange,
                      () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const UsersFilterPage(
                              filterType: 'admin',
                              title: 'Danh sách Admin',
                            ),
                          ),
                        ).then((_) => _loadStatistics());
                      },
                    ),
                    _buildStatCard(
                      'User mới',
                      _todayUsersCount.toString(),
                      Icons.person_add,
                      Colors.teal,
                      () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const UsersFilterPage(
                              filterType: 'today',
                              title: 'User đăng ký hôm nay',
                            ),
                          ),
                        ).then((_) => _loadStatistics());
                      },
                    ),
                    _buildStatCard(
                      'User thường',
                      (_totalUsersCount - _adminCount).toString(),
                      Icons.people_outline,
                      Colors.indigo,
                      () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const UsersFilterPage(
                              filterType: 'regular',
                              title: 'User thường',
                            ),
                          ),
                        ).then((_) => _loadStatistics());
                      },
                    ),

                  ],
                ),
                const SizedBox(height: 40),

                // Menu Quản lý
                Row(
                  children: [
                    Icon(Icons.dashboard, color: Colors.purple.shade600, size: 24),
                    const SizedBox(width: 8),
                    const Text(
                      'Quản lý hệ thống',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                _buildMenuCard(
                  'Thống kê biểu đồ',
                  'Xem thống kê hệ thống bằng biểu đồ',
                  Icons.bar_chart,
                  Colors.indigo,
                  () async {
                    await Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const StatisticsChartPage(),
                      ),
                    );
                  },
                ),
                const SizedBox(height: 8),
                _buildMenuCard(
                  'Quản lý lịch hẹn',
                  'Xem và quản lý tất cả lịch hẹn xem phòng',
                  Icons.calendar_today,
                  Colors.blue,
                  () async {
                    await Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const ManageBookingsPage(),
                      ),
                    );
                  },
                ),
                const SizedBox(height: 8),
                _buildMenuCard(
                  'Quản lý báo cáo',
                  'Xem và xử lý báo cáo từ người dùng',
                  Icons.flag,
                  Colors.red,
                  () async {
                    await Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const ManageReportsPage(),
                      ),
                    );
                    _loadStatistics();
                  },
                ),
                const SizedBox(height: 8),
                _buildMenuCard(
                  'Gửi thông báo',
                  'Tạo và gửi thông báo đến tất cả người dùng',
                  Icons.notifications_active,
                  Colors.purple,
                  () async {
                    await Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const CreateNotificationPage(),
                      ),
                    );
                    _loadStatistics();
                  },
                ),
                const SizedBox(height: 8),
                _buildChatMenuCard(),
                const SizedBox(height: 8),
                _buildMenuCard(
                  'Quản lý người dùng',
                  'Xem và quản lý người dùng',
                  Icons.people,
                  Colors.blue,
                  () async {
                    await Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const ManageUsersPage(),
                      ),
                    );
                    _loadStatistics();
                  },
                ),
                const SizedBox(height: 24),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
