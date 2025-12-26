class UserProfile {
  final String uid;
  final String name;
  final String email;
  final String phone;
  final String? avatarUrl;
  final List<String> favorites;

  UserProfile({
    required this.uid,
    required this.name,
    required this.email,
    this.phone = '',
    this.avatarUrl,
    this.favorites = const [],
  });

  factory UserProfile.fromMap(String uid, Map<dynamic, dynamic> map) {
    return UserProfile(
      uid: uid,
      name: map['name'] ?? '',
      email: map['email'] ?? '',
      phone: map['phone'] ?? '',
      avatarUrl: map['avatarUrl'],
      favorites: List<String>.from(map['favorites'] ?? []),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'email': email,
      'phone': phone,
      'avatarUrl': avatarUrl,
      'favorites': favorites,
    };
  }
}
