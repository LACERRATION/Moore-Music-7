import 'dart:io'; // Added for Platform detection
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'services/otp_service.dart';
import 'signup_page.dart';
import 'package:device_info_plus/device_info_plus.dart';
import 'package:mailer/mailer.dart'; // Added for email
import 'package:mailer/smtp_server/gmail.dart'; // Added for Gmail SMTP

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController usernameCtrl = TextEditingController();
  final TextEditingController passwordCtrl = TextEditingController();
  final TextEditingController otpCtrl = TextEditingController();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final GoogleSignIn _googleSignIn = GoogleSignIn();

  bool _obscurePassword = true;
  bool _isGoogleLoading = false;

  // Variables to hold server-side validation errors
  String? _usernameError;
  String? _passwordError;
  String? _otpError;

  /// =========================
  /// DEVICE NOTIFICATION LOGIC
  /// =========================
  Future<void> _sendLoginNotification(String userEmail) async {
    final DeviceInfoPlugin deviceInfo = DeviceInfoPlugin();
    String deviceName = "Unknown Device";

    try {
      if (Platform.isAndroid) {
        AndroidDeviceInfo androidInfo = await deviceInfo.androidInfo;
        deviceName = "${androidInfo.manufacturer} ${androidInfo.model}";
      } else if (Platform.isIOS) {
        IosDeviceInfo iosInfo = await deviceInfo.iosInfo;
        deviceName = iosInfo.name;
      }
    } catch (e) {
      debugPrint("Could not get device info: $e");
    }

    final smtpServer = gmail(
      "andremooreantoniova@gmail.com",
      "eelcobuzbndltzal",
    );

    final message = Message()
      ..from = const Address("andremooreantoniova@gmail.com", "Moore Music Security")
      ..recipients.add(userEmail)
      ..subject = "Account Login Notification"
      ..text = "Your Moore Music account is logged in on $deviceName.";

    try {
      await send(message, smtpServer);
    } catch (e) {
      debugPrint("Notification Email failed: $e");
    }
  }

  /// =========================
  /// GOOGLE SIGN-IN + OTP
  /// =========================
  Future<void> signInWithGoogle() async {
    if (_isGoogleLoading) return;

    setState(() => _isGoogleLoading = true);

    try {
      await _googleSignIn.signOut();
      final GoogleSignInAccount? googleUser = await _googleSignIn.signIn();

      if (googleUser == null) return;

      final googleAuth = await googleUser.authentication;
      final credential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );

      final userCredential = await _auth.signInWithCredential(credential);
      final String userId = userCredential.user!.uid;
      final String email = googleUser.email;

      await OTPService.sendOTPToEmail(userId, email);

      Navigator.pushReplacementNamed(
        context,
        '/otp',
        arguments: {
          'userEmail': email,
          'userId': userId,
        },
      );
    } catch (e) {
      setState(() {
        _usernameError = 'Google sign-in failed';
      });
      _formKey.currentState!.validate();
    } finally {
      setState(() => _isGoogleLoading = false);
    }
  }

  /// =========================
  /// USERNAME / PASSWORD LOGIN + OTP VERIFICATION
  /// =========================
  Future<void> login() async {
    setState(() {
      _usernameError = null;
      _passwordError = null;
      _otpError = null;
    });

    if (!_formKey.currentState!.validate()) return;

    final username = usernameCtrl.text.trim();
    final password = passwordCtrl.text.trim();
    final enteredOtp = otpCtrl.text.trim();

    try {
      // 1. Get the user data from Firestore
      final doc = await _firestore.collection('users').doc(username).get();

      if (!doc.exists) {
        setState(() => _usernameError = 'Username not found');
        _formKey.currentState!.validate();
        return;
      }

      final data = doc.data() as Map<String, dynamic>;
      final String storedPassword = data['password'] ?? "";
      final String storedOtp = data['otp'] ?? "";
      final String userEmail = data['email'] ?? "";

      // 2. Validate Password and OTP
      if (password != storedPassword) {
        setState(() => _passwordError = 'Incorrect password');
        _formKey.currentState!.validate();
        return;
      }

      if (enteredOtp != storedOtp) {
        setState(() => _otpError = 'Invalid OTP code');
        _formKey.currentState!.validate();
        return;
      }

      // 3. THE CRITICAL FIX:
      // We no longer use _auth.signInWithEmailAndPassword because we are using
      // a Firestore-based account system to allow multiple accounts per email.
      // We manually verify the data from Firestore instead.
      
      // 4. Success Actions
      if (userEmail.isNotEmpty) {
        _sendLoginNotification(userEmail);
      }
      
      // We can pass the user data to the next screen if needed
      Navigator.pushReplacementNamed(context, '/home', arguments: data);
      
    } catch (e) {
      debugPrint("Login Error: $e");
      setState(() => _usernameError = 'Authentication failed. Please check your connection.');
      _formKey.currentState!.validate();
    }
  }

  @override
  void dispose() {
    usernameCtrl.dispose();
    passwordCtrl.dispose();
    otpCtrl.dispose();
    super.dispose();
  }

  /// =========================
  /// UI
  /// =========================
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF121212),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: SingleChildScrollView(
            child: Form(
              key: _formKey,
              child: Column(
                children: [
                  const SizedBox(height: 50),
                  const Text(
                    'Welcome Back!',
                    style: TextStyle(
                      fontSize: 32,
                      fontWeight: FontWeight.bold,
                      color: Color.fromARGB(255, 105, 240, 174),
                    ),
                  ),
                  const SizedBox(height: 40),

                  /// USERNAME
                  TextFormField(
                    controller: usernameCtrl,
                    style: const TextStyle(color: Colors.white),
                    decoration: _inputDecoration('Username'),
                    validator: (value) {
                      if (value == null || value.isEmpty) return 'Username is required';
                      return _usernameError; 
                    },
                  ),

                  const SizedBox(height: 20),

                  /// PASSWORD
                  TextFormField(
                    controller: passwordCtrl,
                    obscureText: _obscurePassword,
                    style: const TextStyle(color: Colors.white),
                    decoration: _inputDecoration(
                      'Password',
                      suffix: IconButton(
                        icon: Icon(
                          _obscurePassword ? Icons.visibility_off : Icons.visibility,
                          color: Colors.white54,
                        ),
                        onPressed: () {
                          setState(() => _obscurePassword = !_obscurePassword);
                        },
                      ),
                    ),
                    validator: (value) {
                      if (value == null || value.isEmpty) return 'Password is required';
                      return _passwordError; 
                    },
                  ),

                  const SizedBox(height: 20),

                  /// OTP FIELD
                  TextFormField(
                    controller: otpCtrl,
                    keyboardType: TextInputType.number,
                    style: const TextStyle(color: Colors.white),
                    decoration: _inputDecoration('Enter OTP from Email'),
                    validator: (value) {
                      if (value == null || value.isEmpty) return 'OTP is required';
                      return _otpError; 
                    },
                  ),

                  const SizedBox(height: 30),

                  /// LOGIN BUTTON
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: ElevatedButton(
                      onPressed: login,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color.fromARGB(255, 105, 240, 174),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: const Text(
                        'Login',
                        style: TextStyle(
                          fontSize: 18,
                          color: Colors.black,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 12),

                  /// SIGN UP LINK
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Text(
                        "Don't have an account? ",
                        style: TextStyle(color: Colors.white70),
                      ),
                      GestureDetector(
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(builder: (_) => const SignUpPage()),
                          );
                        },
                        child: const Text(
                          'Sign up',
                          style: TextStyle(
                            color: Color.fromARGB(255, 105, 240, 174),
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 25),

                  /// GOOGLE SIGN-IN
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: OutlinedButton.icon(
                      icon: Image.asset(
                        'assets/images/google_logo.png',
                        height: 24,
                      ),
                      label: Text(
                        _isGoogleLoading ? 'Signing in...' : 'Sign in with Google',
                      ),
                      onPressed: _isGoogleLoading ? null : signInWithGoogle,
                      style: OutlinedButton.styleFrom(
                        backgroundColor: Colors.white,
                        foregroundColor: Colors.black,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  InputDecoration _inputDecoration(String hint, {Widget? suffix}) {
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(color: Colors.white54),
      errorStyle: const TextStyle(color: Colors.redAccent, fontWeight: FontWeight.bold),
      filled: true,
      fillColor: const Color(0xFF1E1E1E),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide.none,
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color.fromARGB(255, 105, 240, 174), width: 1),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Colors.redAccent, width: 1),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Colors.redAccent, width: 1.5),
      ),
      suffixIcon: suffix,
    );
  }
}