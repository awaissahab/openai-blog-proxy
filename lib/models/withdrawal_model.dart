import 'package:cloud_firestore/cloud_firestore.dart';

class WithdrawalModel {
  final String id;
  final String tutorId;
  final double amount;
  final String method; // jazzcash, easypaisa, bank_transfer
  final String? accountNumber;
  final String? accountTitle;
  final String? bankName;
  final String status; // pending, processing, completed, rejected
  final String? rejectionReason;
  final DateTime createdAt;
  final DateTime? processedAt;

  WithdrawalModel({
    required this.id,
    required this.tutorId,
    required this.amount,
    required this.method,
    this.accountNumber,
    this.accountTitle,
    this.bankName,
    this.status = 'pending',
    this.rejectionReason,
    required this.createdAt,
    this.processedAt,
  });

  factory WithdrawalModel.fromFirestore(DocumentSnapshot doc) {
    Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
    return WithdrawalModel(
      id: doc.id,
      tutorId: data['tutorId'] ?? '',
      amount: (data['amount'] ?? 0).toDouble(),
      method: data['method'] ?? '',
      accountNumber: data['accountNumber'],
      accountTitle: data['accountTitle'],
      bankName: data['bankName'],
      status: data['status'] ?? 'pending',
      rejectionReason: data['rejectionReason'],
      createdAt: (data['createdAt'] as Timestamp).toDate(),
      processedAt: data['processedAt'] != null 
          ? (data['processedAt'] as Timestamp).toDate() 
          : null,
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'tutorId': tutorId,
      'amount': amount,
      'method': method,
      'accountNumber': accountNumber,
      'accountTitle': accountTitle,
      'bankName': bankName,
      'status': status,
      'rejectionReason': rejectionReason,
      'createdAt': Timestamp.fromDate(createdAt),
      'processedAt': processedAt != null ? Timestamp.fromDate(processedAt!) : null,
    };
  }

  WithdrawalModel copyWith({
    String? id,
    String? tutorId,
    double? amount,
    String? method,
    String? accountNumber,
    String? accountTitle,
    String? bankName,
    String? status,
    String? rejectionReason,
    DateTime? createdAt,
    DateTime? processedAt,
  }) {
    return WithdrawalModel(
      id: id ?? this.id,
      tutorId: tutorId ?? this.tutorId,
      amount: amount ?? this.amount,
      method: method ?? this.method,
      accountNumber: accountNumber ?? this.accountNumber,
      accountTitle: accountTitle ?? this.accountTitle,
      bankName: bankName ?? this.bankName,
      status: status ?? this.status,
      rejectionReason: rejectionReason ?? this.rejectionReason,
      createdAt: createdAt ?? this.createdAt,
      processedAt: processedAt ?? this.processedAt,
    );
  }

  // Format amount for display
  String get formattedAmount {
    return 'Rs. ${amount.toStringAsFixed(2)}';
  }

  // Get status color
  String get statusColor {
    switch (status.toLowerCase()) {
      case 'completed':
        return '#4CAF50';
      case 'rejected':
        return '#F44336';
      case 'processing':
        return '#2196F3';
      default:
        return '#FF9800';
    }
  }
}
