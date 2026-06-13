import 'dart:math';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import '../models/user_model.dart';
import '../models/call_model.dart';
import '../constants/app_constants.dart';

class CallService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  // Get current user ID
  String? get currentUserId => _auth.currentUser?.uid;

  // Find available tutor for a subject
  Future<UserModel?> findAvailableTutor(String subject) async {
    try {
      // Query for online tutors who can teach the subject
      QuerySnapshot snapshot = await _firestore
          .collection('users')
          .where('role', isEqualTo: 'tutor')
          .where('isOnline', isEqualTo: true)
          .where('inCall', isEqualTo: false)
          .where('subjects', arrayContains: subject)
          .get();

      if (snapshot.docs.isEmpty) {
        return null;
      }

      // Select random tutor (could be improved with round-robin or rating-based selection)
      List<UserModel> availableTutors = snapshot.docs
          .map((doc) => UserModel.fromFirestore(doc))
          .toList();

      // Sort by rating (highest first) and pick from top candidates
      availableTutors.sort((a, b) => 
          b.averageRating.compareTo(a.averageRating));

      // Pick randomly from top 5 rated tutors (or all if less than 5)
      int selectFrom = min(5, availableTutors.length);
      int randomIndex = Random().nextInt(selectFrom);
      
      return availableTutors[randomIndex];
    } catch (e) {
      throw Exception('Failed to find available tutor: ${e.toString()}');
    }
  }

  // Create a new call request
  Future<CallModel> createCallRequest({
    required String subject,
    String? question,
    String? questionImageUrl,
  }) async {
    try {
      String? studentId = currentUserId;
      if (studentId == null) {
        throw Exception('No authenticated user');
      }

      // Generate unique channel name for Agora
      String agoraChannelName = 'call_${DateTime.now().millisecondsSinceEpoch}';

      CallModel newCall = CallModel(
        id: '', // Will be set by Firestore
        studentId: studentId,
        subject: subject,
        question: question,
        questionImageUrl: questionImageUrl,
        status: CallStatus.waiting,
        agoraChannelName: agoraChannelName,
        createdAt: DateTime.now(),
      );

      DocumentReference docRef = await _firestore.collection('calls').add(newCall.toFirestore());
      
      return newCall.copyWith(id: docRef.id);
    } catch (e) {
      throw Exception('Failed to create call request: ${e.toString()}');
    }
  }

  // Assign tutor to call
  Future<void> assignTutorToCall(String callId, String tutorId) async {
    try {
      await _firestore.collection('calls').doc(callId).update({
        'tutorId': tutorId,
        'status': CallStatus.connecting.name.toLowerCase().replaceAll('_', ' '),
      });

      // Update tutor's in-call status
      await _firestore.collection('users').doc(tutorId).update({
        'inCall': true,
      });
    } catch (e) {
      throw Exception('Failed to assign tutor: ${e.toString()}');
    }
  }

  // Accept call (by tutor)
  Future<void> acceptCall(String callId) async {
    try {
      await _firestore.collection('calls').doc(callId).update({
        'status': 'connecting',
        'startTime': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      throw Exception('Failed to accept call: ${e.toString()}');
    }
  }

  // Start call (both joined)
  Future<void> startCall(String callId) async {
    try {
      await _firestore.collection('calls').doc(callId).update({
        'status': 'in_progress',
        'startTime': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      throw Exception('Failed to start call: ${e.toString()}');
    }
  }

  // End call
  Future<CallModel> endCall(String callId) async {
    try {
      DocumentSnapshot callDoc = await _firestore.collection('calls').doc(callId).get();
      CallModel call = CallModel.fromFirestore(callDoc);

      DateTime endTime = DateTime.now();
      DateTime startTime = call.startTime ?? endTime;
      int durationSeconds = endTime.difference(startTime).inSeconds;

      // Handle grace period for call drops
      if (durationSeconds < AppConstants.callDropGracePeriodSeconds) {
        // Call was too short, might be a drop - handle reconnection logic
        durationSeconds = 0;
      }

      // Calculate charges (round up to nearest minute)
      int durationMinutes = (durationSeconds / 60).ceil();
      double amountCharged = durationMinutes * AppConstants.perMinuteRate;
      double tutorEarned = durationMinutes * AppConstants.tutorPerMinuteRate;

      // Update call document
      await _firestore.collection('calls').doc(callId).update({
        'status': 'completed',
        'endTime': Timestamp.fromDate(endTime),
        'durationSeconds': durationSeconds,
        'amountCharged': amountCharged,
        'tutorEarned': tutorEarned,
      });

      // Update student wallet
      if (amountCharged > 0) {
        await _firestore.collection('users').doc(call.studentId).update({
          'walletBalance': FieldValue.increment(-amountCharged),
          'totalSessions': FieldValue.increment(1),
        });

        // Create transaction record for student
        await _firestore.collection('transactions').add({
          'userId': call.studentId,
          'type': 'session_payment',
          'amount': -amountCharged,
          'status': 'completed',
          'callId': callId,
          'description': 'Payment for ${durationMinutes}min session',
          'createdAt': Timestamp.fromDate(endTime),
        });
      }

      // Update tutor earnings (pending balance)
      if (tutorEarned > 0 && call.tutorId != null) {
        await _firestore.collection('users').doc(call.tutorId).update({
          'totalEarnings': FieldValue.increment(tutorEarned),
          'walletBalance': FieldValue.increment(tutorEarned),
          'totalSessions': FieldValue.increment(1),
        });

        // Create transaction record for tutor
        await _firestore.collection('transactions').add({
          'userId': call.tutorId!,
          'type': 'session_payment',
          'amount': tutorEarned,
          'status': 'completed',
          'callId': callId,
          'description': 'Earnings from ${durationMinutes}min session',
          'createdAt': Timestamp.fromDate(endTime),
        });

        // Update tutor's in-call status
        await _firestore.collection('users').doc(call.tutorId!).update({
          'inCall': false,
        });
      }

      return call.copyWith(
        status: CallStatus.completed,
        endTime: endTime,
        durationSeconds: durationSeconds,
        amountCharged: amountCharged,
        tutorEarned: tutorEarned,
      );
    } catch (e) {
      throw Exception('Failed to end call: ${e.toString()}');
    }
  }

  // Cancel call (by student before tutor accepts)
  Future<void> cancelCall(String callId) async {
    try {
      await _firestore.collection('calls').doc(callId).update({
        'status': 'cancelled',
      });
    } catch (e) {
      throw Exception('Failed to cancel call: ${e.toString()}');
    }
  }

  // Decline call (by tutor)
  Future<void> declineCall(String callId) async {
    try {
      await _firestore.collection('calls').doc(callId).update({
        'status': 'declined',
      });
    } catch (e) {
      throw Exception('Failed to decline call: ${e.toString()}');
    }
  }

  // Mark call as missed (timeout)
  Future<void> markCallAsMissed(String callId) async {
    try {
      await _firestore.collection('calls').doc(callId).update({
        'status': 'missed',
      });
    } catch (e) {
      throw Exception('Failed to mark call as missed: ${e.toString()}');
    }
  }

  // Add rating to call
  Future<void> addRating(String callId, {int? studentRating, int? tutorRating, String? comment}) async {
    try {
      Map<String, dynamic> updates = {};
      
      if (studentRating != null) {
        updates['studentRating'] = studentRating;
      }
      if (tutorRating != null) {
        updates['tutorRating'] = tutorRating;
      }
      if (comment != null) {
        updates['studentComment'] = comment;
      }

      if (updates.isNotEmpty) {
        await _firestore.collection('calls').doc(callId).update(updates);
      }
    } catch (e) {
      throw Exception('Failed to add rating: ${e.toString()}');
    }
  }

  // Update tutor rating average
  Future<void> updateTutorRating(String tutorId, int newRating) async {
    try {
      DocumentSnapshot tutorDoc = await _firestore.collection('users').doc(tutorId).get();
      UserModel tutor = UserModel.fromFirestore(tutorDoc);

      int totalReviews = tutor.totalReviews + 1;
      double newAverage = ((tutor.averageRating * tutor.totalReviews) + newRating) / totalReviews;

      await _firestore.collection('users').doc(tutorId).update({
        'averageRating': newAverage,
        'totalReviews': totalReviews,
      });
    } catch (e) {
      throw Exception('Failed to update tutor rating: ${e.toString()}');
    }
  }

  // Get call by ID
  Future<CallModel?> getCall(String callId) async {
    try {
      DocumentSnapshot doc = await _firestore.collection('calls').doc(callId).get();
      
      if (doc.exists) {
        return CallModel.fromFirestore(doc);
      }
      
      return null;
    } catch (e) {
      throw Exception('Failed to get call: ${e.toString()}');
    }
  }

  // Stream of calls for a user (student or tutor)
  Stream<List<CallModel>> getUserCallsStream(String userId) {
    return _firestore
        .collection('calls')
        .where('studentId', isEqualTo: userId)
        .orderBy('createdAt', descending: true)
        .limit(50)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => CallModel.fromFirestore(doc))
            .toList());
  }

  // Stream of calls for tutor
  Stream<List<CallModel>> getTutorCallsStream(String tutorId) {
    return _firestore
        .collection('calls')
        .where('tutorId', isEqualTo: tutorId)
        .orderBy('createdAt', descending: true)
        .limit(50)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => CallModel.fromFirestore(doc))
            .toList());
  }

  // Get pending call requests for tutor
  Stream<List<CallModel>> getPendingCallRequests(String subject) {
    return _firestore
        .collection('calls')
        .where('status', isEqualTo: 'waiting')
        .where('subject', isEqualTo: subject)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => CallModel.fromFirestore(doc))
            .toList());
  }

  // Request Agora token from Cloud Function
  Future<String> getAgoraToken(String channelName, int uid) async {
    try {
      // This should call your Firebase Cloud Function to generate a secure token
      // For now, this is a placeholder
      final response = await http.post(
        Uri.parse(AppConstants.agoraTokenEndpoint),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'channelName': channelName,
          'uid': uid,
        }),
      );

      if (response.statusCode == 200) {
        Map<String, dynamic> data = jsonDecode(response.body);
        return data['token'];
      } else {
        throw Exception('Failed to get Agora token');
      }
    } catch (e) {
      // Fallback: return null (Agora will use App ID only mode for development)
      return '';
    }
  }
}
