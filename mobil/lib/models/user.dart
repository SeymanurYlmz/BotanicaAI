class User {
  final int id;
  final String fullName;
  final String email;

  const User({required this.id, required this.fullName, required this.email});

  factory User.fromJson(Map<String, dynamic> j) => User(
        id: (j['id'] as num).toInt(),
        fullName: j['full_name'] ?? '',
        email: j['email'] ?? '',
      );

  Map<String, dynamic> toJson() =>
      {'id': id, 'full_name': fullName, 'email': email};
}
