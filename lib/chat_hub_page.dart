import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'chat_page.dart';
import 'my_chats_page.dart';

class ChatHubPage extends StatefulWidget {
  const ChatHubPage({super.key});

  @override
  State<ChatHubPage> createState() => _ChatHubPageState();
}

class _ChatHubPageState extends State<ChatHubPage> {
  final user = FirebaseAuth.instance.currentUser!;
  final dbRef = FirebaseDatabase.instance.ref();
  int _adminUnreadCount = 0;
  int _userChatsUnreadCount = 0;

  @override
  void initState() {
    super.initState();
    _listenToUnreadMessages();
  }

  void _listenToUnreadMessages() {
    // Lắng nghe tin nhắn chưa đọc từ Admin
    dbRef.child('conversations').onValue.listen((event) {
      if (!mounted) return;

      if (event.snapshot.exists && event.snapshot.value != null) {
        final conversations = event.snapshot.value as Map;
        int adminUnread = 0;

        for (var conv in conversations.values) {
          if (conv == null) continue;
          if (conv['userId'] == user.uid) {
            final userUnreadCount = conv['userUnreadCount'];
            if (userUnreadCount != null) {
              final count = (userUnreadCount is int)
                  ? userUnreadCount
                  : (userUnreadCount is double)
                  ? userUnreadCount.toInt()
                  : 0;
              adminUnread += count;
            }
          }
        }

        if (mounted) {
          setState(() {
            _adminUnreadCount = adminUnread;
          });
        }
      }
    });

    // Lắng nghe tin nhắn chưa đọc từ user conversations
    dbRef.child('user_conversations').onValue.listen((event) {
      if (!mounted) return;

      if (event.snapshot.exists && event.snapshot.value != null) {
        final conversations = event.snapshot.value as Map;
        int userUnread = 0;

        for (var conv in conversations.values) {
          if (conv == null) continue;

          // Tính unread count dựa trên user1 hoặc user2
          if (conv['user1Id'] == user.uid) {
            final count = conv['user1UnreadCount'] ?? 0;
            userUnread += (count is int)
                ? count
                : (count is double)
                ? count.toInt()
                : 0;
          } else if (conv['user2Id'] == user.uid) {
            final count = conv['user2UnreadCount'] ?? 0;
            userUnread += (count is int)
                ? count
                : (count is double)
                ? count.toInt()
                : 0;
          }
        }

        if (mounted) {
          setState(() {
            _userChatsUnreadCount = userUnread;
          });
        }
      }
    });
  }

  Future<void> _resetAdminUnreadCount() async {
    try {
      // Reset unread count cho tất cả conversations với admin
      final conversationsSnapshot = await dbRef.child('conversations').get();
      if (conversationsSnapshot.exists && conversationsSnapshot.value != null) {
        final conversations = conversationsSnapshot.value as Map;

        for (var entry in conversations.entries) {
          final conv = entry.value as Map;
          if (conv['userId'] == user.uid) {
            await dbRef
                .child('conversations/${entry.key}/userUnreadCount')
                .set(0);
          }
        }
      }
    } catch (e) {
      print('❌ Lỗi reset admin unread count: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Tin nhắn'),
        backgroundColor: Colors.blue,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [Colors.blue.shade50, Colors.white],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              // Chat Options
              _buildChatOption(
                icon: Icons.support_agent_rounded,
                title: 'Chat với Admin',
                subtitle: 'Liên hệ với quản trị viên',
                color: Colors.green,
                unreadCount: _adminUnreadCount,
                onTap: () async {
                  // Reset unread count khi vào chat với admin
                  await _resetAdminUnreadCount();

                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const ChatPage()),
                  );
                },
              ),
              const SizedBox(height: 16),
              _buildChatOption(
                icon: Icons.people_rounded,
                title: 'Liên hệ của tôi',
                subtitle: 'Chat với chủ nhà và người thuê',
                color: Colors.blue,
                unreadCount: _userChatsUnreadCount,
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const MyChatsPage()),
                  );
                },
              ),

              const Spacer(),

              // Info footer
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.blue.withValues(alpha: 0.05),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.blue.withValues(alpha: 0.2)),
                ),
                child: Row(
                  children: [
                    Icon(Icons.info_outline, color: Colors.blue[700], size: 20),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Tin nhắn giúp bạn liên lạc dễ dàng với Admin và các thành viên khác',
                        style: TextStyle(fontSize: 12, color: Colors.blue[700]),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildChatOption({
    required IconData icon,
    required String title,
    required String subtitle,
    required Color color,
    required int unreadCount,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.grey[200]!),
          boxShadow: [
            BoxShadow(
              color: color.withValues(alpha: 0.1),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          children: [
            // Icon
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: color, size: 28),
            ),
            const SizedBox(width: 16),

            // Content
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      if (unreadCount > 0) ...[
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
                            unreadCount > 99 ? '99+' : '$unreadCount',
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
                    subtitle,
                    style: TextStyle(fontSize: 13, color: Colors.grey[600]),
                  ),
                ],
              ),
            ),

            // Arrow
            Icon(
              Icons.arrow_forward_ios_rounded,
              color: Colors.grey[400],
              size: 18,
            ),
          ],
        ),
      ),
    );
  }
}
