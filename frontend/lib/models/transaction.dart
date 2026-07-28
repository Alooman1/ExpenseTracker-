class Transaction {
  final String id;
  final String userId;
  final double amount;
  final String? merchant;
  final String? category;
  final String? paymentMethod;
  final DateTime timestamp;
  final String? groupId;
  final bool isVerified;
  final String source;
  final String? rawInput;
  final DateTime createdAt;

  Transaction({
    required this.id,
    required this.userId,
    required this.amount,
    this.merchant,
    this.category,
    this.paymentMethod,
    required this.timestamp,
    this.groupId,
    this.isVerified = false,
    required this.source,
    this.rawInput,
    required this.createdAt,
  });

  factory Transaction.fromJson(Map<String, dynamic> json) {
    return Transaction(
      id: json['id'],
      userId: json['user_id'],
      amount: (json['amount'] as num).toDouble(),
      merchant: json['merchant'],
      category: json['category'],
      paymentMethod: json['payment_method'],
      timestamp: DateTime.parse(json['timestamp']),
      groupId: json['group_id'],
      isVerified: json['is_verified'] ?? false,
      source: json['source'] ?? 'manual',
      rawInput: json['raw_input'],
      createdAt: DateTime.parse(json['created_at']),
    );
  }

  Map<String, dynamic> toJson() => {
        'amount': amount,
        'merchant': merchant,
        'category': category,
        'payment_method': paymentMethod,
        'timestamp': timestamp.toIso8601String(),
        'group_id': groupId,
        'source': source,
        'raw_input': rawInput,
      };
}
