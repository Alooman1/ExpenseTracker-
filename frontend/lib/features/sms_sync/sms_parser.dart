enum SmsType { debit, credit, transfer }

class SmsCandidate {
  final double amount;
  final String? merchant;
  final String body;
  final String address;
  final DateTime date;
  final String? accountNumber;
  final SmsType type;

  String? aiCategory;
  String? aiMerchant;

  SmsCandidate({
    required this.amount,
    required this.merchant,
    required this.body,
    required this.address,
    required this.date,
    this.accountNumber,
    this.type = SmsType.debit,
  });

  String get dedupeKey => '${date.millisecondsSinceEpoch}|$amount|$body';

  String get displayMerchant => aiMerchant ?? merchant ?? 'Unknown';
  String get displayCategory => aiCategory ?? 'other';
}

final _amountRe = RegExp(
  r'(?:rs|inr|₹)\.?\s*([0-9][0-9,]*(?:\.[0-9]{1,2})?)',
  caseSensitive: false,
);

const _debitWords = [
  'debited',
  'spent',
  'withdrawn',
  'purchase',
  'paid',
  'debit',
  'sent',
  'payment',
  'charged',
  'txn',
  'transaction',
  'transferred',
  'bill',
  'emi',
  'autopay',
];

const _creditWords = [
  'credited',
  'received',
  'refund',
  'reversal',
  'deposit',
  'cashback',
  'credit',
];

const _transferWords = [
  'neft',
  'rtgs',
  'imps',
  'transfer',
  'transferred',
  'self transfer',
  'own account',
  'a/c to a/c',
  'fund transfer',
];

final _accountRe = RegExp(
  r'(?:a/?c|account|acct)[\s.:*#]*(?:no\.?\s*)?(?:xx|[*x]+)?(\d{3,6})',
  caseSensitive: false,
);

final _cardRe = RegExp(
  r'(?:card|cc)[\s.:*#]*(?:ending|no\.?\s*)?(?:xx|[*x]+)?(\d{4})',
  caseSensitive: false,
);

final _merchantPatterns = [
  RegExp(r'\bat\s+([A-Za-z0-9&._\-/ ]{2,40}?)(?:\s+on\b|\s+using\b|\s+ref\b|[.,;]|$)',
      caseSensitive: false),
  RegExp(r'\bto\s+([A-Za-z0-9&._\-/ ]{2,40}?)(?:\s+on\b|\s+ref\b|[.,;]|$)',
      caseSensitive: false),
  RegExp(r'\bfrom\s+([A-Za-z0-9&._\-/ ]{2,40}?)(?:\s+on\b|\s+ref\b|[.,;]|$)',
      caseSensitive: false),
  RegExp(r'\bVPA\s+([A-Za-z0-9@._\-]{2,40})', caseSensitive: false),
  RegExp(r'\bUPI[:\-]([A-Za-z0-9@._\-]{2,40})', caseSensitive: false),
];

// Addresses that are typically bank shortcodes (not personal messages)
final _bankAddressRe = RegExp(
  r'^[A-Z]{2}-|^[A-Z]{4,8}$|^\d{4,6}$',
  caseSensitive: false,
);

SmsCandidate? parseBankSms({
  required String address,
  required String body,
  required DateTime date,
}) {
  // Skip non-bank messages (personal numbers, long phone numbers without bank prefix)
  if (address.length > 6 && !_bankAddressRe.hasMatch(address)) return null;

  final lower = body.toLowerCase();

  // Skip OTPs, promos, and non-financial messages
  if (lower.contains('otp') || lower.contains('one time password')) return null;
  if (lower.contains('offer') && !lower.contains('debited') && !lower.contains('credited')) return null;

  final amountMatch = _amountRe.firstMatch(body);
  if (amountMatch == null) return null;
  final amount = double.tryParse(amountMatch.group(1)!.replaceAll(',', ''));
  if (amount == null || amount <= 0) return null;

  final hasDebit = _debitWords.any(lower.contains);
  final hasCredit = _creditWords.any(lower.contains);
  final hasTransfer = _transferWords.any(lower.contains);

  // Must look like a financial transaction
  if (!hasDebit && !hasCredit) return null;

  SmsType type;
  if (hasTransfer && hasDebit) {
    type = SmsType.transfer;
  } else if (hasDebit && hasCredit) {
    // Both words present — likely a transfer (e.g. "debited from A/C... credited to...")
    type = SmsType.transfer;
  } else if (hasCredit) {
    type = SmsType.credit;
  } else {
    type = SmsType.debit;
  }

  // Extract account number
  String? accountNumber;
  final accMatch = _accountRe.firstMatch(body);
  if (accMatch != null) {
    accountNumber = accMatch.group(1);
  } else {
    final cardMatch = _cardRe.firstMatch(body);
    if (cardMatch != null) {
      accountNumber = cardMatch.group(1);
    }
  }

  return SmsCandidate(
    amount: amount,
    merchant: _extractMerchant(body),
    body: body,
    address: address,
    date: date,
    accountNumber: accountNumber,
    type: type,
  );
}

String? _extractMerchant(String body) {
  for (final re in _merchantPatterns) {
    final m = re.firstMatch(body);
    if (m != null) {
      var s = m.group(1)!.trim();
      // Clean up trailing noise
      s = s.replaceAll(RegExp(r'\s+(on|ref|using|via)$', caseSensitive: false), '');
      if (s.isNotEmpty && s.length > 1) return s;
    }
  }
  return null;
}
