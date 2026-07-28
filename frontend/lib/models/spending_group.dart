class SpendingGroup {
  final String id;
  final String userId;
  final String groupName;
  final String? purpose;
  final double totalAmount;
  final DateTime createdAt;

  SpendingGroup({
    required this.id,
    required this.userId,
    required this.groupName,
    this.purpose,
    required this.totalAmount,
    required this.createdAt,
  });

  factory SpendingGroup.fromJson(Map<String, dynamic> json) {
    return SpendingGroup(
      id: json['id'],
      userId: json['user_id'],
      groupName: json['group_name'],
      purpose: json['purpose'],
      totalAmount: (json['total_amount'] as num).toDouble(),
      createdAt: DateTime.parse(json['created_at']),
    );
  }
}
