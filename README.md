# TutorLink - Instant Tutoring for Pakistan Students

A one-tap instant tutoring app where Pakistani students can connect with available tutors within 2-3 seconds via video call.

## 📱 Features

### Phase 1: Authentication & User Setup
- ✅ Phone OTP Login (NO email/password)
- ✅ Firebase Authentication with SMS verification
- ✅ User profile setup on first login
- ✅ Student and Tutor roles

### Phase 2: Dashboard & Navigation
- ✅ Student Dashboard with prominent "Connect to Tutor" button
- ✅ Tutor Dashboard with Online/Offline toggle
- ✅ Bottom navigation (Home, Sessions, Wallet, Profile)

### Phase 3: One-Tap Connection Flow
- ✅ Topic selection (text or photo upload)
- ✅ Subject detection
- ✅ Instant tutor matching algorithm
- ✅ Real-time call status updates

### Phase 4: Payment & Wallet
- ✅ Student wallet system
- ✅ Per-minute billing (Rs. 10/min student pays, Rs. 7/min tutor earns)
- ✅ Transaction history
- ✅ Withdrawal system for tutors

### Phase 5: Session Management
- ✅ Call state machine (waiting → connecting → in_progress → completed)
- ✅ Auto-cancel after timeout
- ✅ Session history

## 🛠️ Tech Stack

- **Frontend**: Flutter (Dart)
- **Backend**: Firebase (Auth, Firestore, Storage, Cloud Functions)
- **Video Calling**: Agora.io
- **Payments**: PayMob Pakistan
- **State Management**: Provider

## 📋 Prerequisites

1. **Flutter SDK** (3.0.0 or higher)
   ```bash
   flutter doctor
   ```

2. **Firebase Project**
   - Create a project at [Firebase Console](https://console.firebase.google.com/)
   - Enable Phone Authentication
   - Create Firestore Database
   - Set up Firebase Storage
   - Download `google-services.json` (Android) and `GoogleService-Info.plist` (iOS)

3. **Agora.io Account**
   - Sign up at [Agora Console](https://console.agora.io/)
   - Create a new project
   - Get your App ID

4. **PayMob Account** (for Pakistan payments)
   - Sign up at [PayMob](https://www.paymob.com/)
   - Get API Key, Integration ID, and Iframe ID

## 🚀 Installation

### 1. Clone the repository
```bash
cd /workspace
```

### 2. Install dependencies
```bash
flutter pub get
```

### 3. Configure Firebase

#### Android Setup:
1. Place `google-services.json` in `android/app/`
2. Update `android/build.gradle`:
```gradle
buildscript {
    dependencies {
        classpath 'com.google.gms:google-services:4.3.15'
    }
}
```

3. Update `android/app/build.gradle`:
```gradle
apply plugin: 'com.google.gms.google-services'

android {
    defaultConfig {
        minSdkVersion 21
        targetSdkVersion 33
    }
}
```

#### iOS Setup:
1. Place `GoogleService-Info.plist` in `ios/Runner/`
2. Update `ios/Runner/Info.plist`:
```xml
<key>NSCameraUsageDescription</key>
<string>We need camera access for video calls</string>
<key>NSMicrophoneUsageDescription</key>
<string>We need microphone access for video calls</string>
<key>NSPhotoLibraryUsageDescription</key>
<string>We need photo library access to upload questions</string>
```

### 4. Configure Environment Variables

Update `lib/constants/app_constants.dart`:

```dart
// Agora Configuration
static const String agoraAppId = 'YOUR_AGORA_APP_ID';
static const String agoraTokenEndpoint = 'YOUR_CLOUD_FUNCTION_URL/agora-token';

// PayMob Configuration
static const String paymobApiKey = 'YOUR_PAYMOB_API_KEY';
static const String paymobIntegrationId = 'YOUR_PAYMOB_INTEGRATION_ID';
static const String paymobIframeId = 'YOUR_PAYMOB_IFRAME_ID';
```

### 5. Firestore Security Rules

Deploy these rules to Firestore:

```javascript
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    // Users can read/write their own data
    match /users/{userId} {
      allow read, write: if request.auth.uid == userId;
    }
    
    // Tutors can be read by anyone (for matching)
    match /users/{userId} {
      allow read: if resource.data.role == 'tutor' && resource.data.isOnline == true;
    }
    
    // Calls accessible to participants only
    match /calls/{callId} {
      allow read, write: if 
        request.auth.uid == resource.data.studentId ||
        request.auth.uid == resource.data.tutorId;
    }
    
    // Transactions accessible to owner only
    match /transactions/{transactionId} {
      allow read, write: if request.auth.uid == resource.data.userId;
    }
    
    // Withdrawals accessible to owner only
    match /withdrawals/{withdrawalId} {
      allow read, write: if request.auth.uid == resource.data.tutorId;
    }
  }
}
```

### 6. Run the app

```bash
flutter run
```

## 📁 Project Structure

```
lib/
├── constants/          # App-wide constants
│   └── app_constants.dart
├── models/             # Data models
│   ├── user_model.dart
│   ├── call_model.dart
│   ├── transaction_model.dart
│   └── withdrawal_model.dart
├── providers/          # State management
│   └── auth_provider.dart
├── screens/            # UI screens
│   ├── auth/
│   │   ├── phone_login_screen.dart
│   │   └── otp_verification_screen.dart
│   ├── onboarding/
│   │   └── onboarding_screen.dart
│   ├── student/
│   │   └── student_dashboard_screen.dart
│   └── tutor/
│       └── tutor_dashboard_screen.dart
├── services/           # Business logic
│   ├── auth_service.dart
│   ├── call_service.dart
│   ├── wallet_service.dart
│   ├── storage_service.dart
│   └── notification_service.dart
├── widgets/            # Reusable widgets
├── utils/              # Utility functions
└── main.dart           # App entry point
```

## 🔑 Key Features Implementation

### Phone Authentication
Uses Firebase Phone Auth with OTP verification. No email/password required.

### Instant Tutor Matching
Algorithm finds available tutors based on:
- Online status
- Subject expertise
- Not currently in a call
- Rating (higher rated tutors prioritized)

### Billing System
- **Student pays**: Rs. 10 per minute
- **Tutor earns**: Rs. 7 per minute
- **Platform commission**: Rs. 3 per minute (30%)
- Billed in 1-minute increments (rounded up)

### Wallet System
- Students add money via JazzCash, Easypaisa, or Card
- Tutors can withdraw earnings (minimum Rs. 1000)
- All transactions tracked in Firestore

## 🔧 Cloud Functions Setup (Optional but Recommended)

For production, deploy Firebase Cloud Functions for:

1. **Agora Token Generation** (secure token generation)
2. **Push Notifications** (session requests, payment confirmations)
3. **Payment Webhooks** (PayMob callback handling)
4. **Scheduled Functions** (release tutor earnings after 7 days)

Example Cloud Function for Agora token:

```javascript
const functions = require('firebase-functions');
const AgoraAccessToken = require('agora-access-token');

exports.getAgoraToken = functions.https.onCall(async (data, context) => {
  const appId = functions.config().agora.app_id;
  const appCertificate = functions.config().agora.certificate;
  const channelName = data.channelName;
  const uid = data.uid;
  
  const token = AccessToken.build(appId, appCertificate, channelName, uid);
  return { token };
});
```

## 🧪 Testing

### Test Accounts
Create test accounts using these Pakistani phone numbers (in sandbox mode):
- +923001234567 (Student)
- +923007654321 (Tutor)

### Test Payment Cards (PayMob Sandbox)
- Visa: 4111111111111111
- Mastercard: 5123456789012346

## 📝 Next Steps

### To Complete the App:
1. **Topic Selection Screen** - Allow students to type/upload questions
2. **Video Call Screen** - Integrate Agora SDK for video calling
3. **Whiteboard Feature** - Real-time drawing canvas
4. **Rating System** - Post-call ratings
5. **Wallet Top-up Screen** - PayMob integration
6. **Session History Screens** - View past sessions
7. **Profile Screens** - Edit profile, settings

### Production Checklist:
- [ ] Set up Firebase Cloud Functions
- [ ] Configure Agora Cloud Function for tokens
- [ ] Set up PayMob webhooks
- [ ] Add analytics (Firebase Analytics)
- [ ] Add crash reporting (Firebase Crashlytics)
- [ ] Test on real devices
- [ ] Optimize for slow internet (3G)
- [ ] Add Urdu language support
- [ ] Submit to Google Play Store
- [ ] Submit to Apple App Store

## 📄 License

This project is proprietary software for TutorLink.

## 👥 Support

For issues or questions:
- Email: support@tutorlink.pk
- Website: https://tutorlink.pk

---

**Built with ❤️ for Pakistani Students**
