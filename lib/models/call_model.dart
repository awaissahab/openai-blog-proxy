import 'package:cloud_firestore/cloud_firestore.dart';

enum CallStatus {
  waiting,
  connecting,
  inProgress,
  completed,
  cancelled,
  declined,
  missed,
}

class CallModel {
  final String id;
  final String studentId;
  final String? tutorId;
  final String subject;
  final String? question;
  final String? questionImageUrl;
  final CallStatus status;
  final DateTime? startTime;
  final DateTime? endTime;
  final int durationSeconds;
  final double amountCharged;
  final double tutorEarned;
  final int? studentRating;
  final int? tutorRating;
  final String? studentComment;
  final String? tutorComment;
  final String? agoraChannelName;
  final DateTime createdAt;

  CallModel({
    required this.id,
    required this.studentId,
    this.tutorId,
    required this.subject,
    this.question,
    this.questionImageUrl,
    required this.status,
    this.startTime,
    this.endTime,
    this.durationSeconds = 0,
    this.amountCharged = 0,
    this.tutorEarned = 0,
    this.studentRating,
    this.tutorRating,
    this.studentComment,
    this.tutorComment,
    this.agoraChannelName,
    required this.createdAt,
  });

  factory CallModel.fromFirestore(DocumentSnapshot doc) {
    Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
    return CallModel(
      id: doc.id,
      studentId: data['studentId'] ?? '',
      tutorId: data['tutorId'],
      subject: data['subject'] ?? '',
      question: data['question'],
      questionImageUrl: data['questionImageUrl'],
      status: _statusFromString(data['status'] ?? 'waiting'),
      startTime: data['startTime'] != null 
          ? (data['startTime'] as Timestamp).toDate() 
          : null,
      endTime: data['endTime'] != null 
          ? (data['endTime'] as Timestamp).toDate() 
          : null,
      durationSeconds: data['durationSeconds'] ?? 0,
      amountCharged: (data['amountCharged'] ?? 0).toDouble(),
      tutorEarned: (data['tutorEarned'] ?? 0).toDouble(),
      studentRating: data['studentRating'],
      tutorRating: data['tutorRating'],
      studentComment: data['studentComment'],
      tutorComment: data['tutorComment'],
      agoraChannelName: data['agoraChannelName'],
      createdAt: (data['createdAt'] as Timestamp).toDate(),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'studentId': studentId,
      'tutorId': tutorId,
      'subject': subject,
      'question': question,
      'questionImageUrl': questionImageUrl,
      'status': _statusToString(status),
      'startTime': startTime != null ? Timestamp.fromDate(startTime!) : null,
      'endTime': endTime != null ? Timestamp.fromDate(endTime!) : null,
      'durationSeconds': durationSeconds,
      'amountCharged': amountCharged,
      'tutorEarned': tutorEarned,
      'studentRating': studentRating,
      'tutorRating': tutorRating,
      'studentComment': studentComment,
      'tutorComment': tutorComment,
      'agoraChannelName': agoraChannelName,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }

  CallModel copyWith({
    String? id,
    String? studentId,
    String? tutorId,
    String? subject,
    String? question,
    String? questionImageUrl,
    CallStatus? status,
    DateTime? startTime,
    DateTime? endTime,
    int? durationSeconds,
    double? amountCharged,
    double? tutorEarned,
    int? studentRating,
    int? tutorRating,
    String? studentComment,
    String? tutorComment,
    String? agoraChannelName,
    DateTime? createdAt,
  }) {
    return CallModel(
      id: id ?? this.id,
      studentId: studentId ?? this.studentId,
      tutorId: tutorId ?? this.tutorId,
      subject: subject ?? this.subject,
      question: question ?? this.question,
      questionImageUrl: questionImageUrl ?? this.questionImageUrl,
      status: status ?? this.status,
      startTime: startTime ?? this.startTime,
      endTime: endTime ?? this.endTime,
      durationSeconds: durationSeconds ?? this.durationSeconds,
      amountCharged: amountCharged ?? this.amountCharged,
      tutorEarned: tutorEarned ?? this.tutorEarned,
      studentRating: studentRating ?? this.studentRating,
      tutorRating: tutorRating ?? this.tutorRating,
      studentComment: studentComment ?? this.studentComment,
      tutorComment: tutorComment ?? this.tutorComment,
      agoraChannelName: agoraChannelName ?? this.agoraChannelName,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  static CallStatus _statusFromString(String status) {
    switch (status.toLowerCase()) {
      case 'waiting':
        return CallStatus.waiting;
      case 'connecting':
        return CallStatus.connecting;
      case 'in_progress':
        return CallStatus.inProgress;
      case 'completed':
        return CallStatus.completed;
      case 'cancelled':
        return CallStatus.cancelled;
      case 'declined':
        return CallStatus.declined;
      case 'missed':
        return CallStatus.missed;
      default:
        return CallStatus.waiting;
    }
  }

  static String _statusToString(CallStatus status) {
    switch (status) {
      case CallStatus.waiting:
        return 'waiting';
      case CallStatus.connecting:
        return 'connecting';
      case CallStatus.inProgress:
        return 'in_progress';
      case CallStatus.completed:
        return 'completed';
      case CallStatus.cancelled:
        return 'cancelled';
      case CallStatus.declined:
        return 'declined';
      case CallStatus.missed:
        return 'missed';
    }
  }

  // Helper method to check if call is active
  bool get isActive => 
      status == CallStatus.inProgress || 
      status == CallStatus.connecting;

  // Helper method to calculate duration in minutes (rounded up)
  int get durationMinutes {
    if (durationSeconds == 0) return 0;
    return (durationSeconds / 60).ceil();
  }

  // Calculate expected charge based on duration
  double get expectedCharge {
    return durationMinutes * 10.0; // Rs. 10 per minute
  }
}
