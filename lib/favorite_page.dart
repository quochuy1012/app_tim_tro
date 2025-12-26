import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'models/room_model.dart';
import 'widgets/room_card.dart';
import 'room_detail_page.dart';
import 'services/favorite_service.dart';

class FavoritePage extends StatefulWidget {
  const FavoritePage({super.key});

  @override
  State<FavoritePage> createState() => _FavoritePageState();
}

class _FavoritePageState extends State<FavoritePage> {
  final dbRef = FirebaseDatabase.instance.ref();
  final favoriteService = FavoriteService();

  /// Lấy user hiện tại (không cache để đảm bảo đúng user khi đổi tài khoản)
  User? get _currentUser => FirebaseAuth.instance.currentUser;

  Future<void> _toggleFavorite(String roomId) async {
    try {
      final isNowFavorite = await favoriteService.toggleFavorite(roomId);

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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Phòng yêu thích'),
        backgroundColor: Colors.blue,
        foregroundColor: Colors.white,
      ),
      body: SafeArea(
        child: StreamBuilder<User?>(
          stream: FirebaseAuth.instance.authStateChanges(),
          builder: (context, authSnapshot) {
            final currentUser = authSnapshot.data ?? _currentUser;
            
            if (currentUser == null) {
              return const Center(
                child: Text('Vui lòng đăng nhập để xem phòng yêu thích'),
              );
            }
            
            return StreamBuilder(
                stream: dbRef
                    .child('users')
                    .child(currentUser.uid)
                    .child('favorites')
                    .onValue,
                builder: (context, favoritesSnapshot) {
            if (favoritesSnapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }

            if (favoritesSnapshot.hasError) {
              return const Center(child: Text('Lỗi tải danh sách yêu thích'));
            }

            // Lấy danh sách favorites
            List<String> favorites = [];
            if (favoritesSnapshot.data?.snapshot.exists == true) {
              final value = favoritesSnapshot.data!.snapshot.value;
              if (value is List) {
                // Nếu là List
                favorites = List<String>.from(value);
              } else if (value is Map) {
                // Nếu là Map (key là roomId)
                favorites = value.keys.map((key) => key.toString()).toList();
              }
            }

            if (favorites.isEmpty) {
              return Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.favorite_border,
                      size: 80,
                      color: Colors.grey[400],
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Chưa có phòng yêu thích',
                      style: TextStyle(fontSize: 16, color: Colors.grey[600]),
                    ),
                  ],
                ),
              );
            }

            // StreamBuilder cho rooms
            return StreamBuilder(
              stream: dbRef.child('rooms').onValue,
              builder: (context, roomsSnapshot) {
                if (roomsSnapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (roomsSnapshot.hasError) {
                  return const Center(child: Text('Lỗi tải dữ liệu phòng'));
                }

                final data = (roomsSnapshot.data?.snapshot.value ?? {}) as Map?;
                if (data == null || data.isEmpty) {
                  return const Center(child: Text('Không có dữ liệu phòng'));
                }

                final favoriteRooms = data.entries
                    .where((entry) => favorites.contains(entry.key))
                    .map((entry) => Room.fromMap(entry.key, entry.value))
                    .toList();

                if (favoriteRooms.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.favorite_border,
                          size: 80,
                          color: Colors.grey[400],
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'Chưa có phòng yêu thích',
                          style: TextStyle(
                            fontSize: 16,
                            color: Colors.grey[600],
                          ),
                        ),
                      ],
                    ),
                  );
                }

                return ListView.builder(
                  itemCount: favoriteRooms.length,
                  itemBuilder: (context, index) {
                    final room = favoriteRooms[index];
                    return StreamBuilder<bool>(
                      stream: favoriteService.isFavoriteStream(room.id),
                      builder: (context, snapshot) {
                        final isFavorite = snapshot.data ?? false;
                        return RoomCard(
                          room: room,
                          isFavorite: isFavorite,
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => RoomDetailPage(room: room),
                              ),
                            );
                          },
                          onFavoriteToggle: () => _toggleFavorite(room.id),
                        );
                      },
                    );
                  },
                );
              },
            );
          },
        );
          },
        ),
      ),
    );
  }
}
