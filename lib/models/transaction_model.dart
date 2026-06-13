import 'package:cloud_firestore/cloud_firestore.dart';

class TransactionModel {
  final String id;
  final String userId;
  final String type; // wallet_topup, session_payment, withdrawal
  final double amount;
  final String status; // pending, completed, failed
  final String? paymentMethod; // jazzcash, easypaisa, card
  final String? callId;
  final String? description;
  final DateTime createdAt;
  final DateTime? processedAt;

  TransactionModel({
    required this.id,
    required this.userId,
    required this.type,
    required this.amount,
    required this.status,
    this.paymentMethod,
    this.callId,
    this.description,
    required this.createdAt,
    this.processedAt,
  });

  factory TransactionModel.fromFirestore(DocumentSnapshot doc) {
    Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
    return TransactionModel(
      id: doc.id,
      userId: data['userId'] ?? '',
      type: data['type'] ?? '',
      amount: (data['amount'] ?? 0).toDouble(),
      status: data['status'] ?? 'pending',
      paymentMethod: data['paymentMethod'],
      callId: data['callId'],
      description: data['description'],
      createdAt: (data['createdAt'] as Timestamp).toDate(),
      processedAt: data['processedAt'] != null 
          ? (data['processedAt'] as Timestamp).toDate() 
          : null,
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'userId': userId,
      'type': type,
      'amount': amount,
      'status': status,
      'paymentMethod': paymentMethod,
      'callId': callId,
      'description': description,
      'createdAt': Timestamp.fromDate(createdAt),
      'processedAt': processedAt != null ? Timestamp.fromDate(processedAt!) : null,
    };
  }

  TransactionModel copyWith({
    String? id,
    String? userId,
    String? type,
    double? amount,
    String? status,
    String? paymentMethod,
    String? callId,
    String? description,
    DateTime? createdAt,
    DateTime? processedAt,
  }) {
    return TransactionModel(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      type: type ?? this.type,
      amount: amount ?? this.amount,
      status: status ?? this.status,
      paymentMethod: paymentMethod ?? this.paymentMethod,
      callId: callId ?? this.callId,
      description: description ?? this.description,
      createdAt: createdAt ?? this.createdAt,
      processedAt: processedAt ?? this.processedAt,
    );
  }

  // Helper method to get status color
  String get statusColor {
    switch (status.toLowerCase()) {
      case 'completed':
        return '#4CAF50';
      case 'failed':
        return '#F44336';
      default:
        return '#FF9800';
    }
  }

  // Format amount for display
  String get formattedAmount {
    return 'Rs. ${amount.toStringAsFixed(2)}';
  }
}
