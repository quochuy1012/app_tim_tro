import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';

class FavoriteService {
  static final FavoriteService _instance = FavoriteService._internal();
  factory FavoriteService() => _instance;
  FavoriteService._internal();

  final dbRef = FirebaseDatabase.instance.ref();

  /// Lấy user hiện tại (không cache để tránh lỗi khi đổi tài khoản)
  String? get _currentUserId {
    return FirebaseAuth.instance.currentUser?.uid;
  }

  /// Lấy danh sách favorites của user hiện tại
  Future<List<String>> getFavorites() async {
    try {
      final userId = _currentUserId;
      if (userId == null) return [];

      final snapshot = await dbRef
          .child('users')
          .child(userId)
          .child('favorites')
          .get();

      if (snapshot.exists && snapshot.value is List) {
        return List<String>.from(snapshot.value as List);
      }
      return [];
    } catch (e) {
      print('❌ Lỗi lấy favorites: $e');
      return [];
    }
  }

  /// Kiểm tra xem room có trong favorites không
  Future<bool> isFavorite(String roomId) async {
    final favorites = await getFavorites();
    return favorites.contains(roomId);
  }

  /// Toggle favorite cho một room
  Future<bool> toggleFavorite(String roomId) async {
    try {
      final userId = _currentUserId;
      if (userId == null) throw Exception('User chưa đăng nhập');

      final favorites = await getFavorites();
      final bool wasFavorite = favorites.contains(roomId);

      if (wasFavorite) {
        favorites.remove(roomId);
      } else {
        favorites.add(roomId);
      }

      await dbRef
          .child('users')
          .child(userId)
          .child('favorites')
          .set(favorites);
      return !wasFavorite; // Trả về trạng thái mới
    } catch (e) {
      print('❌ Lỗi toggle favorite: $e');
      rethrow;
    }
  }

  /// Stream để theo dõi thay đổi favorites real-time
  Stream<List<String>> get favoritesStream {
    final userId = _currentUserId;
    if (userId == null) {
      return Stream.value(<String>[]);
    }
    return dbRef.child('users').child(userId).child('favorites').onValue.map((
      event,
    ) {
      if (event.snapshot.exists && event.snapshot.value is List) {
        return List<String>.from(event.snapshot.value as List);
      }
      return <String>[];
    });
  }

  /// Stream để kiểm tra một room cụ thể có trong favorites không
  Stream<bool> isFavoriteStream(String roomId) {
    return favoritesStream.map((favorites) => favorites.contains(roomId));
  }
}
