class User {
  final String id;
  final String name;
  final String email;
  final double? monthlyIncome;
  final Map<String, dynamic> preferenceSettings;
  final DateTime createdAt;

  User({
    required this.id,
    required this.name,
    required this.email,
    this.monthlyIncome,
    this.preferenceSettings = const {},
    required this.createdAt,
  });

  factory User.fromJson(Map<String, dynamic> json) {
    return User(
      id: json['id'],
      name: json['name'],
      email: json['email'],
      monthlyIncome: json['monthly_income']?.toDouble(),
      preferenceSettings: json['preference_settings'] ?? {},
      createdAt: DateTime.parse(json['created_at']),
    );
  }
}
