import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import '../models/transaction_model.dart';
import '../models/withdrawal_model.dart';
import '../constants/app_constants.dart';

class WalletService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  String? get currentUserId => _auth.currentUser?.uid;

  // Get user wallet balance
  Future<double> getWalletBalance() async {
    try {
      String? userId = currentUserId;
      if (userId == null) return 0.0;

      DocumentSnapshot doc = await _firestore.collection('users').doc(userId).get();
      
      if (doc.exists) {
        return (doc.data() as Map<String, dynamic>)['walletBalance']?.toDouble() ?? 0.0;
      }
      
      return 0.0;
    } catch (e) {
      throw Exception('Failed to get wallet balance: ${e.toString()}');
    }
  }

  // Stream of wallet balance
  Stream<double> getWalletBalanceStream() {
    String? userId = currentUserId;
    if (userId == null) {
      return Stream.value(0.0);
    }

    return _firestore.collection('users').doc(userId).snapshots().map((doc) {
      if (doc.exists) {
        return (doc.data() as Map<String, dynamic>)['walletBalance']?.toDouble() ?? 0.0;
      }
      return 0.0;
    });
  }

  // Initialize PayMob payment token
  Future<String?> initializePayMobPayment(double amount) async {
    try {
      // Step 1: Get auth token
      final authResponse = await http.post(
        Uri.parse('${AppConstants.paymobEndpoint}auth/tokens'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'api_key': AppConstants.paymobApiKey,
        }),
      );

      if (authResponse.statusCode != 200) {
        throw Exception('Failed to authenticate with PayMob');
      }

      String authToken = jsonDecode(authResponse.body)['token'];

      // Step 2: Create order
      final orderResponse = await http.post(
        Uri.parse('${AppConstants.paymobEndpoint}ecommerce/orders'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $authToken',
        },
        body: jsonEncode({
          'amount_cents': (amount * 100).toInt(), // Convert to cents
          'currency': 'PKR',
          'delivery_needed': false,
          'merchant_order_id': 'tutorlink_${DateTime.now().millisecondsSinceEpoch}',
          'items': [],
        }),
      );

      if (orderResponse.statusCode != 200) {
        throw Exception('Failed to create PayMob order');
      }

      int orderId = jsonDecode(orderResponse.body)['id'];

      // Step 3: Get payment key
      final paymentKeyResponse = await http.post(
        Uri.parse('${AppConstants.paymobEndpoint}acceptance/payment_keys'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $authToken',
        },
        body: jsonEncode({
          'amount_cents': (amount * 100).toInt(),
          'currency': 'PKR',
          'expiration': 3600, // 1 hour
          'order_id': orderId,
          'billing_data': {
            'first_name': 'Customer',
            'last_name': 'Name',
            'email': 'customer@example.com',
            'phone_number': '+92XXXXXXXXXX',
            'country': 'PK',
            'state': 'Punjab',
            'city': 'Lahore',
            'street': 'Sample Street',
            'building': '1',
            'floor': '1',
            'apartment': '1',
          },
          'lock_order_when_paid': false,
          'integration_id': int.parse(AppConstants.paymobIntegrationId),
        }),
      );

      if (paymentKeyResponse.statusCode != 200) {
        throw Exception('Failed to get payment key');
      }

      String paymentKey = jsonDecode(paymentKeyResponse.body)['token'];
      return paymentKey;
    } catch (e) {
      throw Exception('Failed to initialize PayMob payment: ${e.toString()}');
    }
  }

  // Add money to wallet (after successful payment)
  Future<TransactionModel> addMoneyToWallet({
    required double amount,
    required String paymentMethod,
    required String transactionRef,
  }) async {
    try {
      String? userId = currentUserId;
      if (userId == null) throw Exception('No authenticated user');

      // Update wallet balance
      await _firestore.collection('users').doc(userId).update({
        'walletBalance': FieldValue.increment(amount),
      });

      // Create transaction record
      TransactionModel transaction = TransactionModel(
        id: '',
        userId: userId,
        type: 'wallet_topup',
        amount: amount,
        status: 'completed',
        paymentMethod: paymentMethod,
        description: 'Wallet top-up via $paymentMethod',
        createdAt: DateTime.now(),
      );

      DocumentReference docRef = await _firestore.collection('transactions').add(transaction.toFirestore());
      
      return transaction.copyWith(id: docRef.id);
    } catch (e) {
      throw Exception('Failed to add money to wallet: ${e.toString()}');
    }
  }

  // Get transaction history
  Stream<List<TransactionModel>> getTransactionHistoryStream() {
    String? userId = currentUserId;
    if (userId == null) {
      return Stream.value([]);
    }

    return _firestore
        .collection('transactions')
        .where('userId', isEqualTo: userId)
        .orderBy('createdAt', descending: true)
        .limit(50)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => TransactionModel.fromFirestore(doc))
            .toList());
  }

  // Request withdrawal (for tutors)
  Future<WithdrawalModel> requestWithdrawal({
    required double amount,
    required String method,
    required String accountNumber,
    String? accountTitle,
    String? bankName,
  }) async {
    try {
      String? userId = currentUserId;
      if (userId == null) throw Exception('No authenticated user');

      // Check minimum withdrawal amount
      if (amount < AppConstants.minimumWithdrawal) {
        throw Exception('Minimum withdrawal amount is Rs. ${AppConstants.minimumWithdrawal}');
      }

      // Check wallet balance
      double walletBalance = await getWalletBalance();
      if (amount > walletBalance) {
        throw Exception('Insufficient wallet balance');
      }

      // Deduct from wallet immediately
      await _firestore.collection('users').doc(userId).update({
        'walletBalance': FieldValue.increment(-amount),
      });

      // Create withdrawal request
      WithdrawalModel withdrawal = WithdrawalModel(
        id: '',
        tutorId: userId,
        amount: amount,
        method: method,
        accountNumber: accountNumber,
        accountTitle: accountTitle,
        bankName: bankName,
        status: 'pending',
        createdAt: DateTime.now(),
      );

      DocumentReference docRef = await _firestore.collection('withdrawals').add(withdrawal.toFirestore());
      
      // Create transaction record
      await _firestore.collection('transactions').add({
        'userId': userId,
        'type': 'withdrawal',
        'amount': -amount,
        'status': 'pending',
        'description': 'Withdrawal request via $method',
        'callId': null,
        'createdAt': Timestamp.fromDate(DateTime.now()),
      });

      return withdrawal.copyWith(id: docRef.id);
    } catch (e) {
      throw Exception('Failed to request withdrawal: ${e.toString()}');
    }
  }

  // Get withdrawal history for tutor
  Stream<List<WithdrawalModel>> getWithdrawalHistoryStream() {
    String? userId = currentUserId;
    if (userId == null) {
      return Stream.value([]);
    }

    return _firestore
        .collection('withdrawals')
        .where('tutorId', isEqualTo: userId)
        .orderBy('createdAt', descending: true)
        .limit(50)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => WithdrawalModel.fromFirestore(doc))
            .toList());
  }

  // Get tutor earnings summary
  Future<Map<String, dynamic>> getTutorEarningsSummary() async {
    try {
      String? userId = currentUserId;
      if (userId == null) throw Exception('No authenticated user');

      DocumentSnapshot doc = await _firestore.collection('users').doc(userId).get();
      
      if (doc.exists) {
        Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
        return {
          'totalEarnings': data['totalEarnings']?.toDouble() ?? 0.0,
          'walletBalance': data['walletBalance']?.toDouble() ?? 0.0,
          'totalSessions': data['totalSessions'] ?? 0,
        };
      }
      
      return {
        'totalEarnings': 0.0,
        'walletBalance': 0.0,
        'totalSessions': 0,
      };
    } catch (e) {
      throw Exception('Failed to get earnings summary: ${e.toString()}');
    }
  }

  // Verify PayMob webhook callback (for server-side use)
  static bool verifyPayMobCallback(Map<String, dynamic> callbackData, String apiKey) {
    // Implement HMAC verification here
    // This should be done server-side in Cloud Functions
    return true;
  }
}
