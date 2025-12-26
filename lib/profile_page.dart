import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'login_page.dart';
import 'my_posts_page.dart';
import 'my_bookings_page.dart';
import 'owner_bookings_page.dart';
import 'my_reviews_page.dart';
import 'services/auth_service.dart';
import 'price_alert_page.dart';

class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  final dbRef = FirebaseDatabase.instance.ref();
  String userName = '';
  String userPhone = '';

  /// Lấy user hiện tại (không cache để đảm bảo đúng user khi đổi tài khoản)
  User? get _currentUser => FirebaseAuth.instance.currentUser;

  @override
  void initState() {
    super.initState();
    _loadUserInfo();
  }

  Future<void> _loadUserInfo() async {
    final userId = _currentUser?.uid;
    if (userId == null) return;

    final snapshot = await dbRef.child('users').child(userId).get();
    if (snapshot.exists) {
      final data = snapshot.value as Map;
      setState(() {
        userName = data['name'] ?? '';
        userPhone = data['phone'] ?? '';
      });
    }
  }

  Future<void> _editProfile() async {
    final nameController = TextEditingController(text: userName);
    final phoneController = TextEditingController(text: userPhone);

    final result = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Chỉnh sửa thông tin'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameController,
              decoration: const InputDecoration(
                labelText: 'Họ và tên',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: phoneController,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(
                labelText: 'Số điện thoại',
                border: OutlineInputBorder(),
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
            child: const Text('Lưu'),
          ),
        ],
      ),
    );

    if (result == true) {
      final userId = _currentUser?.uid;
      if (userId == null) return;

      await dbRef.child('users').child(userId).update({
        'name': nameController.text.trim(),
        'phone': phoneController.text.trim(),
      });
      _loadUserInfo();
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Đã cập nhật thông tin')));
      }
    }
  }

  Future<void> _signOut() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Xác nhận đăng xuất'),
        content: const Text('Bạn có chắc muốn đăng xuất?'),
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Tài khoản'),
        backgroundColor: Colors.blue,
        foregroundColor: Colors.white,
      ),
      body: SafeArea(
        child: ListView(
          children: [
            // Profile Header
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [Colors.blue.shade400, Colors.blue.shade700],
                ),
              ),
              child: Column(
                children: [
                  CircleAvatar(
                    radius: 50,
                    backgroundColor: Colors.white,
                    child: Text(
                      userName.isNotEmpty ? userName[0].toUpperCase() : 'U',
                      style: const TextStyle(
                        fontSize: 40,
                        fontWeight: FontWeight.bold,
                        color: Colors.blue,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    userName.isNotEmpty ? userName : 'Người dùng',
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    _currentUser?.email ?? '',
                    style: const TextStyle(fontSize: 14, color: Colors.white70),
                  ),
                  if (userPhone.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      userPhone,
                      style: const TextStyle(
                        fontSize: 14,
                        color: Colors.white70,
                      ),
                    ),
                  ],
                ],
              ),
            ),

            // Menu Items
            const SizedBox(height: 8),
            _buildMenuItem(
              icon: Icons.edit,
              title: 'Chỉnh sửa thông tin',
              onTap: _editProfile,
            ),
            const Divider(height: 1),
            _buildMenuItem(
              icon: Icons.post_add,
              title: 'Bài đăng của tôi',
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const MyPostsPage()),
                );
              },
            ),
            const Divider(height: 1),
            _buildMenuItem(
              icon: Icons.event,
              title: 'Lịch hẹn của tôi',
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const MyBookingsPage()),
                );
              },
            ),
            const Divider(height: 1),
            _buildMenuItem(
              icon: Icons.event_note,
              title: 'Quản lý lịch hẹn',
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const OwnerBookingsPage()),
                );
              },
            ),
            const Divider(height: 1),
            _buildMenuItem(
              icon: Icons.star,
              title: 'Đánh giá của tôi',
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const MyReviewsPage()),
                );
              },
            ),
            const Divider(height: 1),
            _buildMenuItem(
              icon: Icons.notifications_active,
              title: 'Thông Báo Giá',
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const PriceAlertPage()),
                );
              },
            ),
            const Divider(height: 1),
            _buildMenuItem(
              icon: Icons.logout,
              title: 'Đăng xuất',
              onTap: _signOut,
              textColor: Colors.red,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMenuItem({
    required IconData icon,
    required String title,
    required VoidCallback onTap,
    Color? textColor,
  }) {
    return ListTile(
      leading: Icon(icon, color: textColor ?? Colors.blue),
      title: Text(title, style: TextStyle(fontSize: 16, color: textColor)),
      trailing: const Icon(Icons.arrow_forward_ios, size: 16),
      onTap: onTap,
    );
  }
}
