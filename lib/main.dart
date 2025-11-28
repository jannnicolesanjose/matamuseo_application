import 'package:matamuseo/models/user.dart';
import 'package:matamuseo/services/auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:matamuseo/shared/splash_screen.dart';
import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:matamuseo/screens/authentication/password_reset_success_screen.dart';
import 'package:flutter/services.dart';


void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();

  // Activate App Check with Debug Provider (for development only)
  await FirebaseAppCheck.instance.activate(
    androidProvider: AndroidProvider.debug,
  );

  SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);

  runApp(MyApp());
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  @override
  void initState() {
    super.initState();

    _handlePasswordResetLink();
  }

  Future<void> _handlePasswordResetLink() async {
    // Check if the app was opened via a password reset link
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      // Check if this is a password reset flow
      final actionCode = await user.getIdToken();
    }
  }

  @override
  Widget build(BuildContext context) {
    return StreamProvider<VisitorUser?>.value(
      initialData: null,
      value: AuthService().user,
      child: MaterialApp(
        title: 'MataMuseo',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          primarySwatch: Colors.brown,
          fontFamily: 'Poppins',
        ),
        home: const SplashScreen(),
        routes: {
          '/password-reset': (context) => const PasswordResetSuccessScreen(),
        },
      ),
    );
  }
}