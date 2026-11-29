class PaymentPlatformAccount {
  final String id;
  final String platformName; // e.g., 'GCash', 'Maya', 'BPI', 'UnionBank'
  final String accountName;
  final String accountNumber;
  final String? qrImageUrl;
  final bool isActive;

  const PaymentPlatformAccount({
    required this.id,
    required this.platformName,
    required this.accountName,
    required this.accountNumber,
    this.qrImageUrl,
    this.isActive = true,
  });

  factory PaymentPlatformAccount.fromMap(Map<String, dynamic> map, {String? id}) {
    return PaymentPlatformAccount(
      id: id ?? (map['id'] ?? '') as String,
      platformName: (map['platformName'] ?? 'GCash') as String,
      accountName: (map['accountName'] ?? '') as String,
      accountNumber: (map['accountNumber'] ?? '') as String,
      qrImageUrl: map['qrImageUrl'] as String?,
      isActive: (map['isActive'] ?? true) as bool,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'platformName': platformName.trim(),
      'accountName': accountName.trim(),
      'accountNumber': accountNumber.trim(),
      'qrImageUrl': qrImageUrl,
      'isActive': isActive,
    };
  }
}