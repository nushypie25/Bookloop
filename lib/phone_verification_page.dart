import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:http/http.dart' as http;

import 'api_config.dart';
import 'login_page.dart';

class PhoneVerificationPage extends StatefulWidget {
  final String email;
  final String phone;

  const PhoneVerificationPage({
    super.key,
    required this.email,
    required this.phone,
  });

  @override
  State<PhoneVerificationPage> createState() =>
      _PhoneVerificationPageState();
}

class _PhoneVerificationPageState
    extends State<PhoneVerificationPage> {
  final TextEditingController otpController = TextEditingController();

  final FirebaseAuth auth = FirebaseAuth.instance;

  final String baseUrl = ApiConfig.baseUrl;

  String verificationId = '';

  int? resendToken;

  bool isSending = false;
  bool isVerifying = false;
  bool codeSent = false;
  bool isFinishing = false;

  // Convert Bangladeshi phone number to Firebase format.
  String normalizePhone(String phone) {
    String number = phone.replaceAll(RegExp(r'[\s-]'), '');

    if (number.startsWith('01') && number.length == 11) {
      return '+88$number';
    }

    if (number.startsWith('8801')) {
      return '+$number';
    }

    return number;
  }

  @override
  void dispose() {
    otpController.dispose();
    super.dispose();
  }

  // Send SMS OTP using Firebase.
  Future<void> sendPhoneOtp() async {
    final phoneNumber = normalizePhone(widget.phone);

    if (!RegExp(r'^\+8801[3-9]\d{8}$').hasMatch(phoneNumber)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Please enter a valid Bangladeshi mobile number.',
          ),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    setState(() {
      isSending = true;
    });

    try {
      await auth.verifyPhoneNumber(
        phoneNumber: phoneNumber,
        timeout: const Duration(seconds: 60),
        forceResendingToken: resendToken,

        verificationCompleted: (PhoneAuthCredential credential) async {
          await completePhoneVerification(credential);
        },

        verificationFailed: (FirebaseAuthException error) {
          if (!mounted) return;

          setState(() {
            isSending = false;
          });

          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                error.message ?? 'Phone verification failed.',
              ),
              backgroundColor: Colors.red,
            ),
          );

          debugPrint('Firebase phone error: ${error.code}');
          debugPrint('Firebase phone message: ${error.message}');
        },

        codeSent: (String id, int? token) {
          if (!mounted) return;

          setState(() {
            verificationId = id;
            resendToken = token;
            codeSent = true;
            isSending = false;
          });

          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('SMS OTP sent successfully!'),
              backgroundColor: Colors.green,
            ),
          );
        },

        codeAutoRetrievalTimeout: (String id) {
          verificationId = id;
        },
      );
    } catch (error) {
      if (!mounted) return;

      setState(() {
        isSending = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error sending OTP: $error'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  // Verify entered SMS OTP.
  Future<void> verifySmsOtp() async {
    final otp = otpController.text.trim();

    if (otp.length != 6) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter the 6-digit OTP.'),
        ),
      );
      return;
    }

    if (verificationId.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please request an OTP first.'),
        ),
      );
      return;
    }

    setState(() {
      isVerifying = true;
    });

    try {
      final credential = PhoneAuthProvider.credential(
        verificationId: verificationId,
        smsCode: otp,
      );

      await completePhoneVerification(credential);
    } on FirebaseAuthException catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            error.message ?? 'Invalid OTP. Please try again.',
          ),
          backgroundColor: Colors.red,
        ),
      );
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Verification error: $error'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          isVerifying = false;
        });
      }
    }
  }

  // Send Firebase verification result to our backend.
  Future<void> completePhoneVerification(
    PhoneAuthCredential credential,
  ) async {
    if (isFinishing) return;

    isFinishing = true;

    try {
      final userCredential =
          await auth.signInWithCredential(credential);

      final firebaseUser = userCredential.user;

      if (firebaseUser == null) {
        throw Exception('Firebase user not found.');
      }

      final firebaseIdToken = await firebaseUser.getIdToken();

      if (firebaseIdToken == null) {
        throw Exception('Could not get Firebase ID token.');
      }

      final response = await http
          .post(
            Uri.parse('$baseUrl/api/auth/verify-phone'),
            headers: {
              'Content-Type': 'application/json',
            },
            body: jsonEncode({
              'email': widget.email,
              'firebaseIdToken': firebaseIdToken,
            }),
          )
          .timeout(const Duration(seconds: 20));

      debugPrint('PHONE VERIFY STATUS: ${response.statusCode}');
      debugPrint('PHONE VERIFY RESPONSE: ${response.body}');

      final data =
          jsonDecode(response.body) as Map<String, dynamic>;

      if (!mounted) return;

      if (response.statusCode == 200) {
        await auth.signOut();

        if (!mounted) return;

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Phone number verified successfully!'),
            backgroundColor: Colors.green,
          ),
        );

        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(
            builder: (context) => const LoginPage(),
          ),
          (route) => false,
        );
      } else {
        await auth.signOut();

        if (!mounted) return;

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              data['message'] ?? 'Phone verification failed.',
            ),
            backgroundColor: Colors.red,
          ),
        );

        isFinishing = false;
      }
    } catch (error) {
      await auth.signOut();

      isFinishing = false;

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Phone verification error: $error'),
          backgroundColor: Colors.red,
        ),
      );

      debugPrint('Phone verification error: $error');
    }
  }

  // Skip phone verification and go to Login.
  void skipVerification() {
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(
        builder: (context) => const LoginPage(),
      ),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final phoneNumber = normalizePhone(widget.phone);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Verify Phone'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const SizedBox(height: 35),

            const Icon(
              Icons.phone_android,
              size: 80,
              color: Colors.blue,
            ),

            const SizedBox(height: 20),

            const Text(
              'Phone Verification',
              style: TextStyle(
                fontSize: 25,
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 12),

            const Text(
              'Verify your phone number using SMS OTP.',
              textAlign: TextAlign.center,
            ),

            const SizedBox(height: 15),

            Text(
              phoneNumber,
              style: const TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 30),

            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                onPressed: isSending ? null : sendPhoneOtp,
                child: isSending
                    ? const CircularProgressIndicator()
                    : Text(
                        codeSent ? 'Resend OTP' : 'Send OTP',
                        style: const TextStyle(fontSize: 17),
                      ),
              ),
            ),

            if (codeSent) ...[
              const SizedBox(height: 25),

              TextField(
                controller: otpController,
                keyboardType: TextInputType.number,
                maxLength: 6,
                decoration: InputDecoration(
                  labelText: 'Enter SMS OTP',
                  prefixIcon: const Icon(Icons.lock),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),

              const SizedBox(height: 15),

              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  onPressed:
                      isVerifying ? null : verifySmsOtp,
                  child: isVerifying
                      ? const CircularProgressIndicator()
                      : const Text(
                          'Verify Phone',
                          style: TextStyle(fontSize: 17),
                        ),
                ),
              ),
            ],

            const SizedBox(height: 25),

            TextButton(
              onPressed: skipVerification,
              child: const Text(
                'Skip for now',
                style: TextStyle(
                  fontSize: 16,
                  color: Colors.grey,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}