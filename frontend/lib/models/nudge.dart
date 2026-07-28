class Nudge {
  final String id;
  final String userId;
  final String type;
  final String message;
  final DateTime? acknowledgedAt;
  final DateTime createdAt;

  Nudge({
    required this.id,
    required this.userId,
    required this.type,
    required this.message,
    this.acknowledgedAt,
    required this.createdAt,
  });

  bool get isAcknowledged => acknowledgedAt != null;

  String get typeLabel {
    switch (type) {
      case 'late_night':
        return 'Late Night Risk';
      case 'overspend':
        return 'Warning';
      case 'category_spike':
        return 'Alert';
      default:
        return 'Insight';
    }
  }

  factory Nudge.fromJson(Map<String, dynamic> json) {
    return Nudge(
      id: json['id'],
      userId: json['user_id'],
      type: json['type'],
      message: json['message'],
      acknowledgedAt: json['acknowledged_at'] != null
          ? DateTime.parse(json['acknowledged_at'])
          : null,
      createdAt: DateTime.parse(json['created_at']),
    );
  }
}
