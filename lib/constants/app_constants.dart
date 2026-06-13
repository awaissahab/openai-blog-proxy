/// App-wide constants for TutorLink
class AppConstants {
  // App Info
  static const String appName = 'TutorLink';
  static const String appTagline = 'Instant Tutoring for Pakistan Students';
  
  // Colors
  static const String primaryColorHex = '#4A90E2';
  static const String whiteColorHex = '#FFFFFF';
  static const String lightGrayHex = '#F5F5F5';
  static const String darkGrayHex = '#333333';
  static const String successGreenHex = '#4CAF50';
  static const String errorRedHex = '#F44336';
  static const String warningOrangeHex = '#FF9800';
  
  // Agora Configuration
  static const String agoraAppId = 'YOUR_AGORA_APP_ID'; // Replace with your Agora App ID
  static const String agoraTokenEndpoint = 'YOUR_CLOUD_FUNCTION_URL/agora-token';
  
  // PayMob Configuration
  static const String paymobApiKey = 'YOUR_PAYMOB_API_KEY'; // Replace with your PayMob API Key
  static const String paymobIntegrationId = 'YOUR_PAYMOB_INTEGRATION_ID';
  static const String paymobIframeId = 'YOUR_PAYMOB_IFRAME_ID';
  static const String paymobEndpoint = 'https://accept.paymob.com/api/';
  
  // Pricing (in PKR)
  static const double perMinuteRate = 10.0; // Student pays
  static const double tutorPerMinuteRate = 7.0; // Tutor earns
  static const double platformCommission = 3.0; // Platform keeps
  static const double minimumWithdrawal = 1000.0;
  static const double instantWithdrawalFee = 0.05; // 5%
  
  // Call Settings
  static const int callAcceptTimeoutSeconds = 30;
  static const int reconnectGracePeriodSeconds = 60;
  static const int callDropGracePeriodSeconds = 30;
  
  // Subjects available
  static const List<String> subjects = [
    'Mathematics',
    'Physics',
    'Chemistry',
    'Biology',
    'Urdu',
    'Islamiyat',
    'English',
    'Pakistan Studies',
  ];
  
  // Cities in Pakistan
  static const List<String> cities = [
    'Lahore',
    'Karachi',
    'Islamabad',
    'Rawalpindi',
    'Faisalabad',
    'Multan',
    'Peshawar',
    'Quetta',
    'Other',
  ];
  
  // Grades/Classes
  static const List<String> grades = [
    '6th Grade',
    '7th Grade',
    '8th Grade',
    '9th Grade (Matric)',
    '10th Grade (Matric)',
    '11th Grade (FSc/O Level)',
    '12th Grade (FSc/A Level)',
  ];
  
  // Qualifications for tutors
  static const List<String> qualifications = [
    'Intermediate',
    'Bachelor\'s Degree',
    'Master\'s Degree',
    'PhD',
    'Other',
  ];
  
  // Storage paths
  static const String questionImagesPath = 'question_images';
  static const String profileImagesPath = 'profile_images';
  
  // Shared Preferences Keys
  static const String onboardingCompleteKey = 'onboarding_complete';
  static const String userIdKey = 'user_id';
  static const String userRoleKey = 'user_role';
}
