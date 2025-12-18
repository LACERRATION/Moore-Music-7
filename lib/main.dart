import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'login_page.dart';
import 'signup_page.dart';
import 'otp_verification_page.dart';
import 'navigation/home_page.dart';
import 'navigation/lyrics_page.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: const FirebaseOptions(
      apiKey: "AIzaSyAuGp615NbYUk2Y9_Clb4etbkaxrieBRaM",
      appId: "1:726023652270:android:6671581c329c595d217e3f",
      messagingSenderId: "726023652270",
      projectId: "act6-801b3",
      storageBucket: "act6-801b3.firebasestorage.app",
    ),
  );

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'My App',
      theme: ThemeData(
        primaryColor: const Color.fromARGB(255, 105, 240, 174),
        scaffoldBackgroundColor: const Color(0xFF121212),
        brightness: Brightness.dark,
      ),
      initialRoute: '/',
      routes: {
        '/': (context) => const LoginPage(),
        '/signup': (context) => const SignUpPage(),
        '/otp': (context) {
  final args =
      ModalRoute.of(context)!.settings.arguments as Map<String, dynamic>;

  return OtpPage(
    email: args['userEmail'],
  );
},

        '/home': (context) => const HomePage(),
        '/lyrics': (context) => const LyricsPage(),
      },
      onGenerateRoute: (settings) {
        if (settings.name == '/lyrics') {
          final Map<String, String> song =
              settings.arguments as Map<String, String>;
          if (song.isEmpty) {
            return _errorRoute();
          }
        }
        return null;
      },
    );
  }

  MaterialPageRoute _errorRoute() {
    return MaterialPageRoute(
      builder: (context) => Scaffold(
        appBar: AppBar(title: const Text('Error')),
        body: const Center(
          child: Text(
            'Failed to load song data.',
            style: TextStyle(color: Colors.red, fontSize: 18),
          ),
        ),
      ),
    );
  }
}
