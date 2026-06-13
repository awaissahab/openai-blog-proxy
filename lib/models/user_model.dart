import 'package:cloud_firestore/cloud_firestore.dart';

enum UserRole { student, tutor }

class UserModel {
  final String id;
  final String phoneNumber;
  final String name;
  final UserRole role;
  final String city;
  final String? grade; // For students
  final List<String>? subjects; // For tutors
  final String? qualification; // For tutors
  final int? hourlyRate; // For tutors (per hour expected)
  final DateTime createdAt;
  final bool isOnline; // For tutors
  final bool inCall; // For tutors
  final double totalEarnings;
  final double walletBalance;
  final double averageRating;
  final int totalSessions;
  final int totalReviews;
  final String? profileImageUrl;
  final String? fcmToken;

  UserModel({
    required this.id,
    required this.phoneNumber,
    required this.name,
    required this.role,
    required this.city,
    this.grade,
    this.subjects,
    this.qualification,
    this.hourlyRate,
    required this.createdAt,
    this.isOnline = false,
    this.inCall = false,
    this.totalEarnings = 0,
    this.walletBalance = 0,
    this.averageRating = 0,
    this.totalSessions = 0,
    this.totalReviews = 0,
    this.profileImageUrl,
    this.fcmToken,
  });

  factory UserModel.fromFirestore(DocumentSnapshot doc) {
    Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
    return UserModel(
      id: doc.id,
      phoneNumber: data['phoneNumber'] ?? '',
      name: data['name'] ?? '',
      role: data['role'] == 'tutor' ? UserRole.tutor : UserRole.student,
      city: data['city'] ?? '',
      grade: data['grade'],
      subjects: data['subjects'] != null 
          ? List<String>.from(data['subjects']) 
          : null,
      qualification: data['qualification'],
      hourlyRate: data['hourlyRate'],
      createdAt: (data['createdAt'] as Timestamp).toDate(),
      isOnline: data['isOnline'] ?? false,
      inCall: data['inCall'] ?? false,
      totalEarnings: (data['totalEarnings'] ?? 0).toDouble(),
      walletBalance: (data['walletBalance'] ?? 0).toDouble(),
      averageRating: (data['averageRating'] ?? 0).toDouble(),
      totalSessions: data['totalSessions'] ?? 0,
      totalReviews: data['totalReviews'] ?? 0,
      profileImageUrl: data['profileImageUrl'],
      fcmToken: data['fcmToken'],
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'phoneNumber': phoneNumber,
      'name': name,
      'role': role == UserRole.tutor ? 'tutor' : 'student',
      'city': city,
      'grade': grade,
      'subjects': subjects,
      'qualification': qualification,
      'hourlyRate': hourlyRate,
      'createdAt': Timestamp.fromDate(createdAt),
      'isOnline': isOnline,
      'inCall': inCall,
      'totalEarnings': totalEarnings,
      'walletBalance': walletBalance,
      'averageRating': averageRating,
      'totalSessions': totalSessions,
      'totalReviews': totalReviews,
      'profileImageUrl': profileImageUrl,
      'fcmToken': fcmToken,
    };
  }

  UserModel copyWith({
    String? id,
    String? phoneNumber,
    String? name,
    UserRole? role,
    String? city,
    String? grade,
    List<String>? subjects,
    String? qualification,
    int? hourlyRate,
    DateTime? createdAt,
    bool? isOnline,
    bool? inCall,
    double? totalEarnings,
    double? walletBalance,
    double? averageRating,
    int? totalSessions,
    int? totalReviews,
    String? profileImageUrl,
    String? fcmToken,
  }) {
    return UserModel(
      id: id ?? this.id,
      phoneNumber: phoneNumber ?? this.phoneNumber,
      name: name ?? this.name,
      role: role ?? this.role,
      city: city ?? this.city,
      grade: grade ?? this.grade,
      subjects: subjects ?? this.subjects,
      qualification: qualification ?? this.qualification,
      hourlyRate: hourlyRate ?? this.hourlyRate,
      createdAt: createdAt ?? this.createdAt,
      isOnline: isOnline ?? this.isOnline,
      inCall: inCall ?? this.inCall,
      totalEarnings: totalEarnings ?? this.totalEarnings,
      walletBalance: walletBalance ?? this.walletBalance,
      averageRating: averageRating ?? this.averageRating,
      totalSessions: totalSessions ?? this.totalSessions,
      totalReviews: totalReviews ?? this.totalReviews,
      profileImageUrl: profileImageUrl ?? this.profileImageUrl,
      fcmToken: fcmToken ?? this.fcmToken,
    );
  }

  // Helper method to check if user is a tutor
  bool get isTutor => role == UserRole.tutor;

  // Helper method to check if user is a student
  bool get isStudent => role == UserRole.student;

  // Helper method to check if tutor is available
  bool get isAvailable => isTutor && isOnline && !inCall;
}
