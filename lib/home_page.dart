import 'dart:async';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'pages/home_tab.dart';
import 'add_room_page.dart';
import 'favorite_page.dart';
import 'profile_page.dart';
import 'chat_hub_page.dart';
import 'notifications_page.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  int _currentIndex = 0;
  int _unreadMessagesCount = 0;
  int _unreadNotificationsCount = 0;
  final dbRef = FirebaseDatabase.instance.ref();

  StreamSubscription? _conversationsSubscription;
  StreamSubscription? _userConversationsSubscription;
  StreamSubscription? _notificationsSubscription;
  StreamSubscription? _authStateSubscription;

  /// Lấy user hiện tại (không cache để đảm bảo đúng user khi đổi tài khoản)
  User? get _currentUser => FirebaseAuth.instance.currentUser;

  @override
  void initState() {
    super.initState();
    _listenToUnreadMessages();
    _listenToUnreadNotifications();

    // Lắng nghe thay đổi auth state để cập nhật khi đổi tài khoản
    _authStateSubscription = FirebaseAuth.instance.authStateChanges().listen((
      user,
    ) {
      if (mounted) {
        // Hủy các subscription cũ
        _conversationsSubscription?.cancel();
        _userConversationsSubscription?.cancel();
        _notificationsSubscription?.cancel();
        // Tạo lại listener với user mới
        _listenToUnreadMessages();
        _listenToUnreadNotifications();
      }
    });
  }

  @override
  void dispose() {
    _conversationsSubscription?.cancel();
    _userConversationsSubscription?.cancel();
    _notificationsSubscription?.cancel();
    _authStateSubscription?.cancel();
    super.dispose();
  }

  void _listenToUnreadMessages() {
    final currentUser = _currentUser;
    if (currentUser == null) return;

    // Lắng nghe thay đổi conversations để đếm tin nhắn chưa đọc từ admin
    _conversationsSubscription = dbRef.child('conversations').onValue.listen((
      event,
    ) {
      if (!mounted) return;
      _updateTotalUnreadCount();
    });

    // Lắng nghe thay đổi user_conversations để đếm tin nhắn chưa đọc từ users
    _userConversationsSubscription = dbRef
        .child('user_conversations')
        .onValue
        .listen((event) {
          if (!mounted) return;
          _updateTotalUnreadCount();
        });
  }

  Future<void> _updateTotalUnreadCount() async {
    final currentUser = _currentUser;
    if (currentUser == null) return;

    int totalUnreadCount = 0;

    try {
      // Đếm tin nhắn chưa đọc từ admin conversations
      final adminConversationsSnapshot = await dbRef
          .child('conversations')
          .get();
      if (adminConversationsSnapshot.exists &&
          adminConversationsSnapshot.value != null) {
        final conversations = adminConversationsSnapshot.value as Map;

        for (var conv in conversations.values) {
          if (conv == null) continue;

          // Tìm conversation của user hiện tại
          if (conv['userId'] == currentUser.uid) {
            final userUnreadCount = conv['userUnreadCount'];
            if (userUnreadCount != null) {
              final count = (userUnreadCount is int)
                  ? userUnreadCount
                  : (userUnreadCount is double)
                  ? userUnreadCount.toInt()
                  : 0;
              totalUnreadCount += count;
            }
          }
        }
      }

      // Đếm tin nhắn chưa đọc từ user conversations
      final userConversationsSnapshot = await dbRef
          .child('user_conversations')
          .get();
      if (userConversationsSnapshot.exists &&
          userConversationsSnapshot.value != null) {
        final conversations = userConversationsSnapshot.value as Map;

        for (var conv in conversations.values) {
          if (conv == null) continue;

          // Tính unread count dựa trên user1 hoặc user2
          if (conv['user1Id'] == currentUser.uid) {
            final count = conv['user1UnreadCount'] ?? 0;
            final finalCount = (count is int)
                ? count
                : (count is double)
                ? count.toInt()
                : 0;
            totalUnreadCount += finalCount;
          } else if (conv['user2Id'] == currentUser.uid) {
            final count = conv['user2UnreadCount'] ?? 0;
            final finalCount = (count is int)
                ? count
                : (count is double)
                ? count.toInt()
                : 0;
            totalUnreadCount += finalCount;
          }
        }
      }

      if (mounted) {
        setState(() {
          _unreadMessagesCount = totalUnreadCount;
        });
      }
    } catch (e) {
      print('❌ Lỗi đếm tin nhắn chưa đọc: $e');
    }
  }

  void _listenToUnreadNotifications() {
    final currentUser = _currentUser;
    if (currentUser == null) return;

    // Lắng nghe thông báo của user
    _notificationsSubscription = dbRef
        .child('users')
        .child(currentUser.uid)
        .child('notifications')
        .onValue
        .listen((event) {
          if (!mounted) return;
          _updateUnreadNotificationsCount();
        });
  }

  Future<void> _updateUnreadNotificationsCount() async {
    final currentUser = _currentUser;
    if (currentUser == null) return;

    try {
      // Lấy danh sách thông báo đã đọc
      final readSnapshot = await dbRef
          .child('users')
          .child(currentUser.uid)
          .child('readNotifications')
          .get();

      final readNotifications = <String>{};
      if (readSnapshot.exists && readSnapshot.value is List) {
        readNotifications.addAll(List<String>.from(readSnapshot.value as List));
      }

      // Lấy danh sách thông báo
      final notificationsSnapshot = await dbRef
          .child('users')
          .child(currentUser.uid)
          .child('notifications')
          .get();

      int unreadCount = 0;
      if (notificationsSnapshot.exists && notificationsSnapshot.value != null) {
        final notifications = notificationsSnapshot.value as Map;
        unreadCount = notifications.keys
            .where((id) => !readNotifications.contains(id))
            .length;
      }

      if (mounted) {
        setState(() {
          _unreadNotificationsCount = unreadCount;
        });
      }
    } catch (e) {
      print('❌ Lỗi đếm thông báo chưa đọc: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final List<Widget> pages = [
      const HomeTabNew(),
      const FavoritePage(),
      const ChatHubPage(),
      const NotificationsPage(),
      const ProfilePage(),
    ];

    return Scaffold(
      extendBody: true,
      body: SafeArea(
        child: IndexedStack(index: _currentIndex, children: pages),
      ),

      // 🌟 Floating Action Button - Add Room và Test Notification
      floatingActionButton: _buildFloatingButtons(),
      floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,

      // Bottom Navigation Bar (bỏ floatingActionButton cũ, giờ dùng Stack)
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [Colors.white, Colors.blue.shade50],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.blue.withValues(alpha: 0.15),
              blurRadius: 20,
              offset: const Offset(0, -5),
            ),
          ],
        ),
        child: ClipRRect(
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
            child: Container(
              height: 65,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    Colors.white.withValues(alpha: 0.9),
                    Colors.blue.shade50.withValues(alpha: 0.8),
                  ],
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _buildNavItem(Icons.home_rounded, 'Trang chủ', 0),
                  _buildNavItem(Icons.favorite_rounded, 'Yêu thích', 1),
                  _buildNavItemWithBadge(
                    Icons.chat_bubble_rounded,
                    'Chat',
                    2,
                    _unreadMessagesCount,
                  ),
                  _buildNavItemWithBadge(
                    Icons.notifications_rounded,
                    'Thông báo',
                    3,
                    _unreadNotificationsCount,
                  ),
                  _buildNavItem(Icons.person_rounded, 'Cá nhân', 4),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  // Widget nút thêm phòng
  Widget _buildFloatingButtons() {
    return Container(
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF4A90E2), Color(0xFF50C9FF)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.blue.withValues(alpha: 0.4),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: FloatingActionButton(
        backgroundColor: Colors.transparent,
        elevation: 0,
        onPressed: () async {
          // Navigate và chờ kết quả
          final result = await Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const AddRoomPage()),
          );

          // Nếu đăng bài thành công, chuyển về tab Home
          if (result == true && mounted) {
            setState(() => _currentIndex = 0);
          }
        },
        child: const Icon(Icons.add, color: Colors.white, size: 32),
      ),
    );
  }

  // Widget mục trong thanh điều hướng
  Widget _buildNavItem(IconData icon, String label, int index) {
    final bool isSelected = _currentIndex == index;
    return Expanded(
      child: InkWell(
        onTap: () => setState(() => _currentIndex = index),
        borderRadius: BorderRadius.circular(12),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  gradient: isSelected
                      ? const LinearGradient(
                          colors: [Color(0xFF4A90E2), Color(0xFF50C9FF)],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        )
                      : null,
                  borderRadius: BorderRadius.circular(10),
                  boxShadow: isSelected
                      ? [
                          BoxShadow(
                            color: Colors.blue.withValues(alpha: 0.3),
                            blurRadius: 8,
                            offset: const Offset(0, 2),
                          ),
                        ]
                      : null,
                ),
                child: Icon(
                  icon,
                  size: 24,
                  color: isSelected ? Colors.white : Colors.grey.shade500,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                label,
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                  color: isSelected
                      ? const Color(0xFF4A90E2)
                      : Colors.grey.shade600,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ),
    );
  }

  // Widget mục với badge (cho Chat và Thông báo)
  Widget _buildNavItemWithBadge(
    IconData icon,
    String label,
    int index,
    int badgeCount,
  ) {
    final bool isSelected = _currentIndex == index;
    return Expanded(
      child: InkWell(
        onTap: () => setState(() => _currentIndex = index),
        borderRadius: BorderRadius.circular(12),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Stack(
                clipBehavior: Clip.none,
                children: [
                  Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      gradient: isSelected
                          ? const LinearGradient(
                              colors: [Color(0xFF4A90E2), Color(0xFF50C9FF)],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            )
                          : null,
                      borderRadius: BorderRadius.circular(10),
                      boxShadow: isSelected
                          ? [
                              BoxShadow(
                                color: Colors.blue.withValues(alpha: 0.3),
                                blurRadius: 8,
                                offset: const Offset(0, 2),
                              ),
                            ]
                          : null,
                    ),
                    child: Icon(
                      icon,
                      size: 24,
                      color: isSelected ? Colors.white : Colors.grey.shade500,
                    ),
                  ),
                  // Badge
                  if (badgeCount > 0)
                    Positioned(
                      right: -4,
                      top: -4,
                      child: Container(
                        padding: const EdgeInsets.all(4),
                        decoration: const BoxDecoration(
                          color: Colors.red,
                          shape: BoxShape.circle,
                        ),
                        constraints: const BoxConstraints(
                          minWidth: 16,
                          minHeight: 16,
                        ),
                        child: Text(
                          badgeCount > 9 ? '9+' : '$badgeCount',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 9,
                            fontWeight: FontWeight.bold,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 3),
              Text(
                label,
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                  color: isSelected
                      ? const Color(0xFF4A90E2)
                      : Colors.grey.shade600,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
