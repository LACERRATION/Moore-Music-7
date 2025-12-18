import 'dart:convert';
import 'package:http/http.dart' as http;

class OTPSender {
  final String apiKey = "re_M2kB8qcP_GXUjuSRgUnqgHYHhA84Joo6x";

  Future<bool> sendOTP(String email, String otp) async {
    final url = Uri.parse("https://api.resend.com/emails");

    final body = jsonEncode({
      "from": "Your App Name <onboarding@resend.dev>",
      "to": email,
      "subject": "Your OTP Code",
      "html": """
        <h2>Your OTP Code</h2>
        <p>Your verification code is: <strong>$otp</strong></p>
        <p>This code will expire in 5 minutes.</p>
      """
    });

    final response = await http.post(
      url,
      headers: {
        "Authorization": "Bearer $apiKey",
        "Content-Type": "application/json",
      },
      body: body,
    );

    return response.statusCode == 200;
  }
}
