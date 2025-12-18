import 'dart:math';
import 'package:flutter/material.dart';
import 'package:mailer/mailer.dart';
import 'package:mailer/smtp_server/gmail.dart';
import '../navigation/home_page.dart';

class OtpPage extends StatefulWidget {
  final String email;

  const OtpPage({super.key, required this.email});

  @override
  State<OtpPage> createState() => _OtpPageState();
}

class _OtpPageState extends State<OtpPage> {
  final otpController = TextEditingController();
  late String generatedOtp;
  String errorMessage = "";

  @override
  void initState() {
    super.initState();
    generatedOtp = _generateOtp();
    _sendOtp();
  }

  String _generateOtp() {
    return (100000 + Random().nextInt(900000)).toString();
  }

  Future<void> _sendOtp() async {
    final smtpServer = gmail(
    "andremooreantoniova@gmail.com",
    "eelcobuzbndltzal",
    );

    final message = Message()
      ..from = Address(
        "andremooreantoniova@gmail.com",
        "Moore Music",
      )
      ..recipients.add(widget.email)
      ..subject = "Your OTP Code"
      ..text = "Your OTP code is: $generatedOtp";

    try {
      await send(message, smtpServer);
    } catch (e) {
      setState(() {
        errorMessage = "Failed to send OTP";
      });
    }
  }

  void verifyOtp() {
    if (otpController.text.trim() == generatedOtp) {
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => const HomePage()),
        (_) => false,
      );
    } else {
      setState(() {
        errorMessage = "Invalid OTP";
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF01312D),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Text(
                "OTP Verification",
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 30),
              TextField(
                controller: otpController,
                keyboardType: TextInputType.number,
                style: const TextStyle(color: Colors.white),
                decoration: const InputDecoration(
                  hintText: "Enter OTP",
                  hintStyle: TextStyle(color: Colors.white54),
                ),
              ),
              const SizedBox(height: 10),
              if (errorMessage.isNotEmpty)
                Text(errorMessage,
                    style: const TextStyle(color: Colors.red)),
              const SizedBox(height: 20),
              ElevatedButton(
                onPressed: verifyOtp,
                child: const Text("Verify OTP"),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
