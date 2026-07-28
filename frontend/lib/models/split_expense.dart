class SplitExpense {
  final String id;
  final String transactionId;
  final String participantName;
  final String? participantContact;
  final double amount;
  final String status;
  final String shareToken;
  final DateTime? settledAt;
  final DateTime createdAt;

  SplitExpense({
    required this.id,
    required this.transactionId,
    required this.participantName,
    this.participantContact,
    required this.amount,
    required this.status,
    required this.shareToken,
    this.settledAt,
    required this.createdAt,
  });

  bool get isSettled => status == 'SETTLED';

  factory SplitExpense.fromJson(Map<String, dynamic> json) {
    return SplitExpense(
      id: json['id'],
      transactionId: json['transaction_id'],
      participantName: json['participant_name'],
      participantContact: json['participant_contact'],
      amount: (json['amount'] as num).toDouble(),
      status: json['status'] ?? 'PENDING',
      shareToken: json['share_token'] ?? '',
      settledAt: json['settled_at'] != null ? DateTime.parse(json['settled_at']) : null,
      createdAt: DateTime.parse(json['created_at']),
    );
  }
}
