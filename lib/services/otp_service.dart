import 'dart:math';
import 'package:cloud_firestore/cloud_firestore.dart';

class OTPService {
  static final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  /// Generate a 6-digit OTP
  static String generateOTP() {
    final random = Random();
    int otp = 100000 + random.nextInt(900000); // 100000 - 999999
    return otp.toString();
  }

  /// Send OTP via Firestore
  /// A Cloud Function can trigger on this Firestore write to send the actual email
  static Future<void> sendOTPToEmail(String userId, String email) async {
    try {
      final otp = generateOTP();
      final expiresAt = DateTime.now().add(const Duration(minutes: 10));

      // Store OTP in Firestore
      await _firestore.collection('otp_verification').doc(userId).set({
        'otp': otp,
        'email': email,
        'createdAt': FieldValue.serverTimestamp(),
        'expiresAt': Timestamp.fromDate(expiresAt),
      });

      // For testing: print OTP to console
      // Remove this after your Cloud Function is ready
      print('=== OTP Sent ===');
      print('Email: $email');
      print('OTP: $otp');
      print('Expires in: 10 minutes');
      print('Check your Gmail inbox for OTP');
      print('================');

    } catch (e) {
      throw Exception('Failed to send OTP: $e');
    }
  }

  /// Resend OTP: delete old OTP and send a new one
  static Future<void> resendOTP(String userId, String email) async {
    try {
      // Delete old OTP
      await _firestore.collection('otp_verification').doc(userId).delete();
      // Send new OTP
      await sendOTPToEmail(userId, email);
    } catch (e) {
      throw Exception('Failed to resend OTP: $e');
    }
  }

  /// Verify OTP
  static Future<bool> verifyOTP(String userId, String enteredOTP) async {
    try {
      final doc = await _firestore.collection('otp_verification').doc(userId).get();
      if (!doc.exists) return false;

      final data = doc.data()!;
      final storedOTP = data['otp'] as String;
      final expiresAt = (data['expiresAt'] as Timestamp).toDate();

      if (DateTime.now().isAfter(expiresAt)) return false; // OTP expired
      return storedOTP == enteredOTP;
    } catch (e) {
      print('Error verifying OTP: $e');
      return false;
    }
  }
}
