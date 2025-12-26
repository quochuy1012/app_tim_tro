import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import '../models/room_model.dart';
import '../widgets/room_card.dart';
import '../room_detail_page.dart';
import '../room_list_page_new.dart';

class HomeTabNew extends StatefulWidget {
  const HomeTabNew({super.key});

  @override
  State<HomeTabNew> createState() => _HomeTabNewState();
}

class _HomeTabNewState extends State<HomeTabNew> {
  final dbRef = FirebaseDatabase.instance.ref();
  List<String> _favorites = [];
  List<Room> _trendingRooms = [];
  List<Room> _viewedRooms = [];
  int _currentPage = 1;
  static const int _roomsPerPage = 5;

  /// Lấy user hiện tại (không cache để đảm bảo đúng user khi đổi tài khoản)
  User? get _currentUser => FirebaseAuth.instance.currentUser;

  @override
  void initState() {
    super.initState();
    _loadFavorites();
    _loadTrendingRooms();
    _loadViewedRooms();
  }

  Future<void> _loadTrendingRooms() async {
    try {
      final snapshot = await dbRef
          .child('rooms')
          .orderByChild('status')
          .equalTo('approved')
          .get();

      if (snapshot.exists) {
        final roomsMap = snapshot.value as Map;
        final rooms = <Room>[];

        roomsMap.forEach((key, value) {
          if (value != null) {
            final room = Room.fromMap(key, value as Map);
            rooms.add(room);
          }
        });

        rooms.sort((a, b) => (b.viewCount).compareTo(a.viewCount));

        setState(() {
          _trendingRooms = rooms.take(4).toList();
        });
      }
    } catch (e) {
      print('❌ Lỗi load trending rooms: $e');
    }
  }

  Future<void> _loadViewedRooms() async {
    try {
      final userId = _currentUser?.uid;
      if (userId == null) {
        setState(() => _viewedRooms = []);
        return;
      }

      final snapshot = await dbRef
          .child('users')
          .child(userId)
          .child('viewedRooms')
          .orderByChild('viewedAt')
          .get();

      if (snapshot.exists) {
        final viewedMap = snapshot.value as Map;
        final viewedRooms = <Room>[];
        final now = DateTime.now().millisecondsSinceEpoch;
        final oneHourAgo = now - (60 * 60 * 1000);

        final validRooms = <String, dynamic>{};

        viewedMap.forEach((roomId, data) {
          if (data != null) {
            final viewedAt = data['viewedAt'] as int? ?? 0;
            if (viewedAt > oneHourAgo) {
              validRooms[roomId] = data;
            } else {
              final userId = _currentUser?.uid;
              if (userId != null) {
                dbRef
                    .child('users')
                    .child(userId)
                    .child('viewedRooms')
                    .child(roomId)
                    .remove();
              }
            }
          }
        });

        for (String roomId in validRooms.keys.take(5)) {
          final roomSnapshot = await dbRef.child('rooms').child(roomId).get();
          if (roomSnapshot.exists) {
            final room = Room.fromMap(roomId, roomSnapshot.value as Map);
            viewedRooms.add(room);
          }
        }

        setState(() {
          _viewedRooms = viewedRooms;
        });
      }
    } catch (e) {
      print('❌ Lỗi load viewed rooms: $e');
    }
  }

  Future<void> _loadFavorites() async {
    final userId = _currentUser?.uid;
    if (userId == null) {
      setState(() => _favorites = []);
      return;
    }

    final ref = dbRef.child('users').child(userId).child('favorites');
    final snapshot = await ref.get();

    if (snapshot.exists && snapshot.value is List) {
      setState(() {
        _favorites = List<String>.from(snapshot.value as List);
      });
    } else {
      setState(() {
        _favorites = [];
      });
    }
  }

  Future<void> _toggleFavorite(String roomId) async {
    setState(() {
      if (_favorites.contains(roomId)) {
        _favorites.remove(roomId);
      } else {
        _favorites.add(roomId);
      }
    });

    try {
      final userId = _currentUser?.uid;
      if (userId == null) return;
      
      await dbRef
          .child('users')
          .child(userId)
          .child('favorites')
          .set(_favorites);
    } catch (e) {
      print('❌ Lỗi toggle favorite: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: StreamBuilder(
        stream: dbRef.child('rooms').onValue,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return const Center(child: Text('Lỗi tải dữ liệu'));
          }

          final data = (snapshot.data?.snapshot.value ?? {}) as Map?;
          final allRooms =
              data?.entries
                  .map((entry) => Room.fromMap(entry.key, entry.value))
                  .where((room) => room.status == 'approved')
                  .toList() ??
              [];

          allRooms.sort((a, b) {
            final viewCompare = b.viewCount.compareTo(a.viewCount);
            if (viewCompare != 0) return viewCompare;
            return b.timestamp.compareTo(a.timestamp);
          });

          final totalRooms = allRooms.length;
          final totalPages = (totalRooms / _roomsPerPage).ceil();

          if (_currentPage > totalPages && totalPages > 0) {
            _currentPage = totalPages;
          }
          if (_currentPage < 1) {
            _currentPage = 1;
          }

          final startIndex = (_currentPage - 1) * _roomsPerPage;
          final endIndex = (startIndex + _roomsPerPage).clamp(0, totalRooms);
          final currentPageRooms = allRooms.sublist(
            startIndex.clamp(0, totalRooms),
            endIndex,
          );

          return CustomScrollView(
            slivers: [
              // App Bar
              SliverAppBar(
                expandedHeight: 140,
                floating: true,
                pinned: true,
                backgroundColor: Colors.transparent,
                flexibleSpace: FlexibleSpaceBar(
                  centerTitle: false,
                  titlePadding: const EdgeInsets.only(
                    left: 16,
                    right: 16,
                    bottom: 16,
                  ),
                  title: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(
                          Icons.home_work_rounded,
                          color: Colors.white,
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 10),
                      const Flexible(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Tìm Trọ',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            Text(
                              'Tìm phòng trọ phù hợp',
                              style: TextStyle(
                                color: Colors.white70,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                actions: [
                  IconButton(
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) =>
                              const RoomListPageNew(showRoomListDirectly: true),
                        ),
                      );
                    },
                    icon: const Icon(Icons.search, color: Colors.white),
                  ),
                ],
              ),

              // Widget 1: Danh sách phòng nổi bật
              _buildTrendingSection(),

              // Widget 2: Danh sách bài đăng thường
              _buildRegularRoomsSection(currentPageRooms, totalPages),

              // Widget 3: Danh sách bài đăng đã xem
              _buildViewedRoomsSection(),

              const SliverToBoxAdapter(child: SizedBox(height: 80)),
            ],
          );
        },
      ),
    );
  }

  // Widget 1: Danh sách phòng nổi bật
  Widget _buildTrendingSection() {
    if (_trendingRooms.isEmpty)
      return const SliverToBoxAdapter(child: SizedBox.shrink());

    return SliverToBoxAdapter(
      child: Container(
        margin: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.trending_up,
                      color: Colors.orange.shade600,
                      size: 24,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Phòng nổi bật',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: Colors.orange.shade600,
                      ),
                    ),
                  ],
                ),
                TextButton(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) =>
                            const RoomListPageNew(showRoomListDirectly: true),
                      ),
                    );
                  },
                  child: Text(
                    'Xem tất cả',
                    style: TextStyle(
                      color: Colors.orange.shade600,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            SizedBox(
              height: 200,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                itemCount: _trendingRooms.length,
                itemBuilder: (context, index) {
                  final room = _trendingRooms[index];
                  return Container(
                    width: 160,
                    margin: const EdgeInsets.only(right: 12),
                    child: RoomCard(
                      room: room,
                      isFavorite: _favorites.contains(room.id),
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => RoomDetailPage(room: room),
                          ),
                        );
                      },
                      onFavoriteToggle: () => _toggleFavorite(room.id),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Widget 2: Danh sách bài đăng thường
  Widget _buildRegularRoomsSection(
    List<Room> currentPageRooms,
    int totalPages,
  ) {
    return SliverList(
      delegate: SliverChildBuilderDelegate((context, index) {
        final room = currentPageRooms[index];
        return RoomCard(
          room: room,
          isFavorite: _favorites.contains(room.id),
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => RoomDetailPage(room: room)),
            );
          },
          onFavoriteToggle: () => _toggleFavorite(room.id),
        );
      }, childCount: currentPageRooms.length),
    );
  }

  // Widget 3: Danh sách bài đăng đã xem
  Widget _buildViewedRoomsSection() {
    if (_viewedRooms.isEmpty)
      return const SliverToBoxAdapter(child: SizedBox.shrink());

    return SliverToBoxAdapter(
      child: Container(
        margin: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.history, color: Colors.blue.shade600, size: 24),
                const SizedBox(width: 8),
                Text(
                  'Đã xem gần đây',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Colors.blue.shade600,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            SizedBox(
              height: 200,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                itemCount: _viewedRooms.length,
                itemBuilder: (context, index) {
                  final room = _viewedRooms[index];
                  return Container(
                    width: 160,
                    margin: const EdgeInsets.only(right: 12),
                    child: RoomCard(
                      room: room,
                      isFavorite: _favorites.contains(room.id),
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => RoomDetailPage(room: room),
                          ),
                        );
                      },
                      onFavoriteToggle: () => _toggleFavorite(room.id),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
