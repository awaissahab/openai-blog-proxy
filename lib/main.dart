import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:provider/provider.dart';
import 'providers/auth_provider.dart';
import 'services/auth_service.dart';
import 'constants/app_constants.dart';
import 'screens/auth/phone_login_screen.dart';
import 'screens/auth/otp_verification_screen.dart';
import 'screens/onboarding/onboarding_screen.dart';
import 'screens/student/student_dashboard_screen.dart';
import 'screens/tutor/tutor_dashboard_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // Initialize Firebase
  await Firebase.initializeApp();
  
  runApp(const TutorLinkApp());
}

class TutorLinkApp extends StatelessWidget {
  const TutorLinkApp({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(
          create: (_) => AuthProvider(AuthService()),
        ),
      ],
      child: MaterialApp(
        title: AppConstants.appName,
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          primaryColor: Color(int.parse(AppConstants.primaryColorHex.replaceAll('#', '0x'))),
          scaffoldBackgroundColor: Colors.white,
          fontFamily: 'Poppins',
          colorScheme: ColorScheme.fromSeed(
            seedColor: Color(int.parse(AppConstants.primaryColorHex.replaceAll('#', '0x'))),
            brightness: Brightness.light,
          ),
          appBarTheme: const AppBarTheme(
            backgroundColor: Colors.white,
            elevation: 0,
            iconTheme: IconThemeData(color: Colors.black),
            titleTextStyle: TextStyle(
              color: Colors.black,
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
          elevatedButtonTheme: ElevatedButtonThemeData(
            style: ElevatedButton.styleFrom(
              backgroundColor: Color(int.parse(AppConstants.primaryColorHex.replaceAll('#', '0x'))),
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
          inputDecorationTheme: InputDecorationTheme(
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: Colors.grey.shade300),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(
                color: Color(int.parse(AppConstants.primaryColorHex.replaceAll('#', '0x'))),
                width: 2,
              ),
            ),
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          ),
        ),
        initialRoute: '/',
        onGenerateRoute: (settings) {
          switch (settings.name) {
            case '/':
              return MaterialPageRoute(
                builder: (_) => const PhoneLoginScreen(),
              );
            case '/otp-verification':
              return MaterialPageRoute(
                builder: (_) => const OTPVerificationScreen(),
              );
            case '/onboarding':
              return MaterialPageRoute(
                builder: (_) => const OnboardingScreen(),
              );
            case '/student-dashboard':
              return MaterialPageRoute(
                builder: (_) => const StudentDashboardScreen(),
              );
            case '/tutor-dashboard':
              return MaterialPageRoute(
                builder: (_) => const TutorDashboardScreen(),
              );
            default:
              return MaterialPageRoute(
                builder: (_) => const PhoneLoginScreen(),
              );
          }
        },
      ),
    );
  }
}
