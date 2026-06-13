import 'package:flutter/material.dart';
import '../services/auth_service.dart';
import '../models/user_model.dart';

class AuthProvider with ChangeNotifier {
  final AuthService _authService;
  
  UserModel? _userProfile;
  String? _verificationId;
  bool _isLoading = false;
  String? _errorMessage;

  AuthProvider(this._authService);

  // Getters
  UserModel? get userProfile => _userProfile;
  String? get verificationId => _verificationId;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  bool get isAuthenticated => _authService.isSignedIn;
  String? get currentUserId => _authService.currentUserId;

  // Stream of auth state changes
  Stream<User?> get authStateChanges => _authService.authStateChanges;

  // Wallet balance stream
  Stream<double> get walletBalanceStream => _authService.walletBalanceStream;

  // Initialize and load user profile
  Future<void> initialize() async {
    try {
      if (_authService.isSignedIn) {
        await loadUserProfile();
      }
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
    }
  }

  // Load user profile from Firestore
  Future<void> loadUserProfile() async {
    try {
      _isLoading = true;
      notifyListeners();

      _userProfile = await _authService.getUserProfile();
      
      _isLoading = false;
      notifyListeners();
    } catch (e) {
      _isLoading = false;
      _errorMessage = e.toString();
      notifyListeners();
    }
  }

  // Send OTP
  Future<void> sendOTP(String phoneNumber) async {
    try {
      _isLoading = true;
      _errorMessage = null;
      notifyListeners();

      _verificationId = await _authService.sendOTP(phoneNumber);
      
      _isLoading = false;
      notifyListeners();
    } catch (e) {
      _isLoading = false;
      _errorMessage = e.toString().replaceAll('Exception: ', '');
      notifyListeners();
      rethrow;
    }
  }

  // Resend OTP
  Future<void> resendOTP() async {
    try {
      // In a real implementation, you would call the auth service again
      // For now, we'll just simulate it
      await Future.delayed(const Duration(seconds: 1));
    } catch (e) {
      _errorMessage = e.toString().replaceAll('Exception: ', '');
      notifyListeners();
      rethrow;
    }
  }

  // Verify OTP
  Future<void> verifyOTP(String otp) async {
    if (_verificationId == null) {
      throw Exception('No verification ID found');
    }

    try {
      _isLoading = true;
      _errorMessage = null;
      notifyListeners();

      _userProfile = await _authService.verifyOTP(_verificationId!, otp);
      
      _isLoading = false;
      notifyListeners();
    } catch (e) {
      _isLoading = false;
      _errorMessage = e.toString().replaceAll('Exception: ', '');
      notifyListeners();
      rethrow;
    }
  }

  // Create user profile
  Future<void> createUserProfile({
    required String name,
    required String city,
    required UserRole role,
    String? grade,
    List<String>? subjects,
    String? qualification,
    int? hourlyRate,
  }) async {
    try {
      _isLoading = true;
      notifyListeners();

      _userProfile = await _authService.createUserProfile(
        name: name,
        city: city,
        role: role,
        grade: grade,
        subjects: subjects,
        qualification: qualification,
        hourlyRate: hourlyRate,
      );
      
      _isLoading = false;
      notifyListeners();
    } catch (e) {
      _isLoading = false;
      _errorMessage = e.toString().replaceAll('Exception: ', '');
      notifyListeners();
      rethrow;
    }
  }

  // Update tutor online status
  Future<void> updateTutorOnlineStatus(bool isOnline) async {
    try {
      await _authService.updateTutorOnlineStatus(isOnline);
      
      if (_userProfile != null) {
        _userProfile = _userProfile!.copyWith(isOnline: isOnline);
        notifyListeners();
      }
    } catch (e) {
      _errorMessage = e.toString().replaceAll('Exception: ', '');
      notifyListeners();
      rethrow;
    }
  }

  // Sign out
  Future<void> signOut() async {
    try {
      await _authService.signOut();
      _userProfile = null;
      _verificationId = null;
      notifyListeners();
    } catch (e) {
      _errorMessage = e.toString().replaceAll('Exception: ', '');
      notifyListeners();
      rethrow;
    }
  }

  // Clear error
  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }
}
