class Goal {
  final String id;
  final String userId;
  final String label;
  final double targetAmount;
  final double currentAmount;
  final DateTime? deadline;
  final String status;
  final DateTime createdAt;
  final double progressPct;
  final int? etaDays;
  final String? milestoneHit;

  Goal({
    required this.id,
    required this.userId,
    required this.label,
    required this.targetAmount,
    required this.currentAmount,
    this.deadline,
    required this.status,
    required this.createdAt,
    this.progressPct = 0,
    this.etaDays,
    this.milestoneHit,
  });

  factory Goal.fromJson(Map<String, dynamic> json) {
    return Goal(
      id: json['id'],
      userId: json['user_id'],
      label: json['label'],
      targetAmount: (json['target_amount'] as num).toDouble(),
      currentAmount: (json['current_amount'] as num).toDouble(),
      deadline: json['deadline'] != null ? DateTime.parse(json['deadline']) : null,
      status: json['status'] ?? 'active',
      createdAt: DateTime.parse(json['created_at']),
      progressPct: (json['progress_pct'] as num?)?.toDouble() ?? 0,
      etaDays: json['eta_days'],
      milestoneHit: json['milestone_hit'],
    );
  }
}
