import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import '../models/user_model.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseMessaging _fcm = FirebaseMessaging.instance;

  // Get current user
  User? get currentUser => _auth.currentUser;
  
  // Get auth state changes stream
  Stream<User?> get authStateChanges => _auth.authStateChanges();

  // Check if user is signed in
  bool get isSignedIn => currentUser != null;

  // Send OTP to phone number
  Future<String?> sendOTP(String phoneNumber) async {
    try {
      // Ensure phone number starts with +92 for Pakistan
      String formattedPhone = phoneNumber.trim();
      if (formattedPhone.startsWith('03')) {
        formattedPhone = '+92${formattedPhone.substring(1)}';
      } else if (!formattedPhone.startsWith('+92')) {
        formattedPhone = '+92$formattedPhone';
      }

      await _auth.verifyPhoneNumber(
        phoneNumber: formattedPhone,
        verificationCompleted: (PhoneAuthCredential credential) async {
          await _auth.signInWithCredential(credential);
        },
        verificationFailed: (FirebaseAuthException e) {
          throw Exception(e.message ?? 'Verification failed');
        },
        codeSent: (String verificationId, int? resendToken) {
          // Return verification ID to be used in OTP verification
          return verificationId;
        },
        codeAutoRetrievalTimeout: (String verificationId) {},
        timeout: const Duration(seconds: 60),
      );
      
      return null; // This won't be reached due to callback nature
    } on FirebaseAuthException catch (e) {
      throw Exception(_getAuthErrorMessage(e.code));
    } catch (e) {
      throw Exception('Failed to send OTP: ${e.toString()}');
    }
  }

  // Verify OTP and sign in
  Future<UserModel?> verifyOTPAndSignIn(
    String verificationId, 
    String otp,
  ) async {
    try {
      PhoneAuthCredential credential = PhoneAuthProvider.credential(
        verificationId: verificationId,
        smsCode: otp,
      );

      UserCredential userCredential = await _auth.signInWithCredential(credential);
      User? user = userCredential.user;

      if (user != null) {
        // Check if user exists in Firestore
        DocumentSnapshot userDoc = await _firestore.collection('users').doc(user.uid).get();
        
        if (userDoc.exists) {
          // Return existing user
          return UserModel.fromFirestore(userDoc);
        } else {
          // New user - will need to complete profile
          return null;
        }
      }
      
      return null;
    } on FirebaseAuthException catch (e) {
      throw Exception(_getAuthErrorMessage(e.code));
    } catch (e) {
      throw Exception('Failed to verify OTP: ${e.toString()}');
    }
  }

  // Create new user profile (for first-time login)
  Future<UserModel> createUserProfile({
    required String name,
    required String city,
    required UserRole role,
    String? grade,
    List<String>? subjects,
    String? qualification,
    int? hourlyRate,
  }) async {
    try {
      User? user = currentUser;
      if (user == null) {
        throw Exception('No authenticated user found');
      }

      // Get FCM token for push notifications
      String? fcmToken = await _fcm.getToken();

      UserModel newUser = UserModel(
        id: user.uid,
        phoneNumber: user.phoneNumber ?? '',
        name: name,
        role: role,
        city: city,
        grade: grade,
        subjects: subjects,
        qualification: qualification,
        hourlyRate: hourlyRate,
        createdAt: DateTime.now(),
        isOnline: role == UserRole.tutor ? false : null,
        inCall: false,
        fcmToken: fcmToken,
      );

      await _firestore.collection('users').doc(user.uid).set(newUser.toFirestore());

      // Update FCM token subscription
      if (fcmToken != null) {
        await _fcm.subscribeToTopic(role == UserRole.tutor ? 'tutors' : 'students');
      }

      return newUser;
    } catch (e) {
      throw Exception('Failed to create user profile: ${e.toString()}');
    }
  }

  // Get current user data from Firestore
  Future<UserModel?> getCurrentUserProfile() async {
    try {
      User? user = currentUser;
      if (user == null) return null;

      DocumentSnapshot doc = await _firestore.collection('users').doc(user.uid).get();
      
      if (doc.exists) {
        return UserModel.fromFirestore(doc);
      }
      
      return null;
    } catch (e) {
      throw Exception('Failed to get user profile: ${e.toString()}');
    }
  }

  // Update user profile
  Future<void> updateUserProfile(Map<String, dynamic> updates) async {
    try {
      User? user = currentUser;
      if (user == null) throw Exception('No authenticated user');

      await _firestore.collection('users').doc(user.uid).update(updates);
    } catch (e) {
      throw Exception('Failed to update profile: ${e.toString()}');
    }
  }

  // Update tutor online status
  Future<void> updateTutorOnlineStatus(bool isOnline) async {
    try {
      User? user = currentUser;
      if (user == null) throw Exception('No authenticated user');

      await _firestore.collection('users').doc(user.uid).update({
        'isOnline': isOnline,
      });

      // Subscribe/unsubscribe from tutor notifications
      if (isOnline) {
        await _fcm.subscribeToTopic('available_tutors');
      } else {
        await _fcm.unsubscribeFromTopic('available_tutors');
      }
    } catch (e) {
      throw Exception('Failed to update online status: ${e.toString()}');
    }
  }

  // Update tutor in-call status
  Future<void> updateTutorInCallStatus(bool inCall) async {
    try {
      User? user = currentUser;
      if (user == null) throw Exception('No authenticated user');

      await _firestore.collection('users').doc(user.uid).update({
        'inCall': inCall,
      });
    } catch (e) {
      throw Exception('Failed to update in-call status: ${e.toString()}');
    }
  }

  // Sign out
  Future<void> signOut() async {
    try {
      // Update online status if tutor
      UserModel? userProfile = await getCurrentUserProfile();
      if (userProfile?.isTutor == true) {
        await updateTutorOnlineStatus(false);
      }

      await _auth.signOut();
      await _fcm.unsubscribeFromTopic('tutors');
      await _fcm.unsubscribeFromTopic('students');
      await _fcm.unsubscribeFromTopic('available_tutors');
    } catch (e) {
      throw Exception('Failed to sign out: ${e.toString()}');
    }
  }

  // Delete account
  Future<void> deleteAccount() async {
    try {
      User? user = currentUser;
      if (user == null) throw Exception('No authenticated user');

      // Delete user document from Firestore
      await _firestore.collection('users').doc(user.uid).delete();

      // Delete user account
      await user.delete();
    } catch (e) {
      throw Exception('Failed to delete account: ${e.toString()}');
    }
  }

  // Helper method to get user-friendly error messages
  String _getAuthErrorMessage(String code) {
    switch (code) {
      case 'invalid-phone-number':
        return 'Invalid phone number. Please enter a valid Pakistani number.';
      case 'missing-phone-number':
        return 'Phone number is required.';
      case 'invalid-verification-code':
        return 'Invalid OTP. Please check and try again.';
      case 'verification-timeout':
        return 'OTP verification timed out. Please request a new OTP.';
      case 'too-many-requests':
        return 'Too many attempts. Please try again later.';
      case 'network-request-failed':
        return 'Network error. Please check your internet connection.';
      default:
        return 'Authentication failed. Please try again.';
    }
  }
}
