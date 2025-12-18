import 'dart:math';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:mailer/mailer.dart';
import 'package:mailer/smtp_server/gmail.dart';

class SignUpPage extends StatefulWidget {
  const SignUpPage({super.key});

  @override
  State<SignUpPage> createState() => _SignUpPageState();
}

class _SignUpPageState extends State<SignUpPage> {
  final _formKey = GlobalKey<FormState>();

  final firstNameCtrl = TextEditingController();
  final lastNameCtrl = TextEditingController();
  final emailCtrl = TextEditingController();
  final usernameCtrl = TextEditingController();
  final passwordCtrl = TextEditingController();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  bool _obscurePassword = true;
  
  // 🔹 Added state variable for dynamic username error
  String? _usernameExistsError;

  @override
  void dispose() {
    firstNameCtrl.dispose();
    lastNameCtrl.dispose();
    emailCtrl.dispose();
    usernameCtrl.dispose();
    passwordCtrl.dispose();
    super.dispose();
  }

  // ================= VALIDATORS =================

  String? nameValidator(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'This field is required';
    }
    if (value.trim().length < 2) {
      return 'Must be at least 2 letters';
    }
    // 🔹 Added \s to allow spaces
    if (!RegExp(r'^[a-zA-Z\s]+$').hasMatch(value)) {
      return 'Letters and spaces only';
    }
    return null;
  }

  String? emailValidator(String? value) {
    if (value == null || value.isEmpty) {
      return 'Email is required';
    }
    if (!value.endsWith('@gmail.com')) {
      return 'Only valid email accounts are allowed';
    }
    return null;
  }

  String? usernameValidator(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Username is required';
    }
    if (value.contains(' ')) {
      return 'No spaces allowed';
    }
    // 🔹 Returns the dynamic error if username is already taken
    return _usernameExistsError;
  }

  String? passwordValidator(String? value) {
    if (value == null || value.isEmpty) {
      return 'Password is required';
    }
    if (value.length < 8) {
      return 'Minimum 8 characters';
    }
    if (!RegExp(r'[A-Z]').hasMatch(value)) {
      return 'Must contain an uppercase letter';
    }
    if (!RegExp(r'[0-9]').hasMatch(value)) {
      return 'Must contain a number';
    }
    if (!RegExp(r'[!@#$%^&*(),.?":{}|<>]').hasMatch(value)) {
      return 'Must contain a special character';
    }
    return null;
  }

  // ================= OTP FUNCTIONS =================

  String _generateOtp() {
    return (100000 + Random().nextInt(900000)).toString();
  }

  Future<void> _sendOtpEmail(String email, String otp) async {
    final smtpServer = gmail(
      "andremooreantoniova@gmail.com",
      "eelcobuzbndltzal",
    );

    final message = Message()
      ..from = const Address(
        "andremooreantoniova@gmail.com",
        "Moore Music",
      )
      ..recipients.add(email)
      ..subject = "Your OTP Code"
      ..text = "Your OTP code is: $otp";

    await send(message, smtpServer);
  }

  Future<void> _saveOtpToFirestore(
    String email,
    String username,
    String otp,
  ) async {
    // 🔹 CHANGED: Doc ID is now 'username' instead of 'email'
    // This allows multiple users with the same email to have their own unique OTP docs.
    await _firestore.collection('otp_codes').doc(username).set({
      'email': email,
      'username': username,
      'otp': otp,
      'neverExpires': true,
      'createdAt': FieldValue.serverTimestamp(),
    });

    // We also update the user document directly
    await _firestore.collection('users').doc(username).update({
      'otp': otp,
      'otpNeverExpires': true,
    });
  }

  // ================= SIGN UP =================

  Future<void> signUp() async {
    // Reset the username error state before checking
    setState(() => _usernameExistsError = null);

    if (!_formKey.currentState!.validate()) return;

    final username = usernameCtrl.text.trim();
    final realEmail = emailCtrl.text.trim(); 
    final password = passwordCtrl.text;

    try {
      // 1. Check if Username exists in Firestore
      final usernameDoc = await _firestore.collection('users').doc(username).get();
      
      if (usernameDoc.exists) {
        setState(() {
          _usernameExistsError = 'Username already exists';
        });
        _formKey.currentState!.validate();
        return;
      }

      // 🔹 IMPORTANT UPDATE FOR MULTIPLE ACCOUNTS PER EMAIL:
      // We skip _auth.createUserWithEmailAndPassword because Firebase Auth 
      // enforces a "One Email = One Account" rule. 
      // Instead, we store the user credentials directly in Firestore.
      
      final otp = _generateOtp();

      // Create a unique internal ID
      String internalUid = 'user_${DateTime.now().millisecondsSinceEpoch}_$username';

      // 2. Save User to Firestore
      await _firestore.collection('users').doc(username).set({
        'uid': internalUid,
        'firstName': firstNameCtrl.text.trim(),
        'lastName': lastNameCtrl.text.trim(),
        'email': realEmail,
        'username': username,
        'password': password, // Stored for manual verification during login
        'otp': otp,
        'createdAt': FieldValue.serverTimestamp(),
        'isVerified': false,
      });

      // 3. Handle OTP storage and Emailing
      await _saveOtpToFirestore(realEmail, username, otp);
      await _sendOtpEmail(realEmail, otp);

      // We call _auth.signOut just to clear any lingering Firebase Auth sessions
      await _auth.signOut();

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Account created! OTP sent to $realEmail')),
      );

      Navigator.pop(context);

    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e')),
      );
    }
  }

  // ================= UI =================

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
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const SizedBox(height: 40),

                  const Text(
                    'Create Account',
                    style: TextStyle(
                      fontSize: 32,
                      fontWeight: FontWeight.bold,
                      color: Color.fromARGB(255, 105, 240, 174),
                    ),
                  ),
                  const SizedBox(height: 10),

                  const Text(
                    'Hello New User, Sign up to get started!',
                    style: TextStyle(color: Colors.white70, fontSize: 16),
                  ),
                  const SizedBox(height: 30),

                  _buildField(
                    controller: firstNameCtrl,
                    hint: 'First Name',
                    validator: nameValidator,
                  ),
                  _buildField(
                    controller: lastNameCtrl,
                    hint: 'Last Name',
                    validator: nameValidator,
                  ),
                  _buildField(
                    controller: emailCtrl,
                    hint: 'Email',
                    keyboard: TextInputType.emailAddress,
                    validator: emailValidator,
                  ),
                  _buildField(
                    controller: usernameCtrl,
                    hint: 'Username',
                    validator: usernameValidator,
                    // 🔹 Reset error state when user starts typing again
                    onChanged: (val) {
                      if (_usernameExistsError != null) {
                        setState(() => _usernameExistsError = null);
                      }
                    },
                  ),
                  _buildField(
                    controller: passwordCtrl,
                    hint: 'Password',
                    obscure: _obscurePassword,
                    validator: passwordValidator,
                    suffix: IconButton(
                      icon: Icon(
                        _obscurePassword
                            ? Icons.visibility_off
                            : Icons.visibility,
                        color: Colors.white54,
                      ),
                      onPressed: () {
                        setState(() {
                          _obscurePassword = !_obscurePassword;
                        });
                      },
                    ),
                  ),

                  const SizedBox(height: 30),

                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: ElevatedButton(
                      onPressed: signUp,
                      style: ElevatedButton.styleFrom(
                        backgroundColor:
                            const Color.fromARGB(255, 105, 240, 174),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: const Text(
                        'Sign Up',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Colors.black,
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 20),

                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Text(
                        'Already have an account? ',
                        style: TextStyle(color: Colors.white70),
                      ),
                      GestureDetector(
                        onTap: () => Navigator.pop(context),
                        child: const Text(
                          'Login Here!',
                          style: TextStyle(
                            color: Color.fromARGB(255, 105, 240, 174),
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 40),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildField({
    required TextEditingController controller,
    required String hint,
    String? Function(String?)? validator,
    void Function(String)? onChanged,
    bool obscure = false,
    TextInputType keyboard = TextInputType.text,
    Widget? suffix,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: TextFormField(
        controller: controller,
        onChanged: onChanged,
        obscureText: obscure,
        keyboardType: keyboard,
        validator: validator,
        style: const TextStyle(color: Colors.white),
        decoration: InputDecoration(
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
          errorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: Colors.redAccent, width: 1),
          ),
          suffixIcon: suffix,
        ),
      ),
    );
  }
}