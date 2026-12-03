import 'dart:convert';
import 'verify_otp_page.dart';
import 'api_config.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:async';
class CreateAccountPage extends StatefulWidget {
const CreateAccountPage({super.key});

@override 
State<CreateAccountPage> createState() => _CreateAccountPageState();
}

class _CreateAccountPageState extends State<CreateAccountPage> {
final nameController = TextEditingController();
final usernameController = TextEditingController();
final emailController = TextEditingController();
final phoneController = TextEditingController();
final passwordController = TextEditingController();
final confirmPasswordController = TextEditingController();

bool isLoading = false;
Timer? usernameDebounce;

bool isCheckingUsername = false;
bool? isUsernameAvailable;

String usernameMessage = '';
bool obscurePassword = true;
bool obscureConfirmPassword = true;

final String baseUrl = ApiConfig.baseUrl;

@override
void dispose() {
  usernameDebounce?.cancel();
nameController.dispose();
usernameController.dispose();
emailController.dispose();
phoneController.dispose();
passwordController.dispose();
confirmPasswordController.dispose();
super.dispose();
}
void onUsernameChanged(String value) {
  usernameDebounce?.cancel();

  final username = value.trim().toLowerCase();

  setState(() {
    isUsernameAvailable = null;
    usernameMessage = '';
    isCheckingUsername = false;
  });

  if (username.isEmpty) return;

  if (!RegExp(r'^[a-z0-9_]{3,30}$').hasMatch(username)) {
    setState(() {
      usernameMessage =
          'Use 3-30 letters, numbers or underscore.';
    });
    return;
  }

  setState(() {
    isCheckingUsername = true;
    usernameMessage = 'Checking username...';
  });

  usernameDebounce = Timer(
    const Duration(milliseconds: 500),
    () {
      checkUsername(username);
    },
  );
}

Future<void> checkUsername(String username) async {
  try {
    final response = await http.get(
      Uri.parse(
        '$baseUrl/api/auth/check-username?username=${Uri.encodeComponent(username)}',
      ),
    ).timeout(const Duration(seconds: 10));

    final data = jsonDecode(response.body);

    if (!mounted || usernameController.text.trim().toLowerCase() != username) {
      return;
    }

    setState(() {
      isCheckingUsername = false;

      if (response.statusCode == 200) {
        isUsernameAvailable = data['available'] == true;
        usernameMessage = data['message'];
      } else {
        isUsernameAvailable = false;
        usernameMessage = data['message'] ?? 'Could not check username.';
      }
    });
  } catch (error) {
    if (!mounted) return;

    setState(() {
      isCheckingUsername = false;
      isUsernameAvailable = null;
      usernameMessage = 'Could not connect. Try again.';
    });

    debugPrint('Username checking error: $error');
  }
}
Future<void> createAccount() async {
  
final name = nameController.text.trim();
final email = emailController.text.trim();
final phone = phoneController.text.trim();
final password = passwordController.text;
final confirmPassword = confirmPasswordController.text;
final username = usernameController.text.trim().toLowerCase();

if (username.isEmpty || isUsernameAvailable != true) {
  ScaffoldMessenger.of(context).showSnackBar(
    const SnackBar(
      content: Text('Please enter an available username.'),
    ),
  );
  return;
}

if (name.isEmpty ||
    email.isEmpty ||
    phone.isEmpty ||
    password.isEmpty) {
  showMessage('Please fill in all required fields.');
  return;
}

if (password.length < 8) {
  showMessage('Password must be at least 8 characters long.');
  return;
}

if (password != confirmPassword) {
  showMessage('Passwords do not match.');
  return;
}

setState(() {
  isLoading = true;
});

try {
  final response = await http
      .post(
        Uri.parse('$baseUrl/api/auth/register'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'name': name,
          'username': username,
          'email': email,
          'phone': phone,
          'password': password,
        }),
      )
      .timeout(const Duration(seconds: 20));

  final data = jsonDecode(response.body);

  if (!mounted) return;

  if (response.statusCode == 201) {
    showMessage('OTP sent to your email!');

    // OTP verification page will be connected in the next step.
    Navigator.push(
context,
MaterialPageRoute(
builder: (context) => VerifyOtpPage(
email: emailController.text.trim(),
phone: phoneController.text.trim(),
),
),
);

  } else {
    showMessage(data['message'] ?? 'Registration failed.');
  }
} catch (error) {
  if (!mounted) return;

  showMessage(
    'Could not connect to server. Check the backend and IP address.',
  );

  debugPrint('Registration error: $error');
} finally {
  if (mounted) {
    setState(() {
      isLoading = false;
    });
  }
}


}

void showMessage(String message) {
ScaffoldMessenger.of(context).showSnackBar(
SnackBar(content: Text(message)),
);
}

@override
Widget build(BuildContext context) {
return Scaffold(
appBar: AppBar(
title: const Text('Create Account'),
),
body: SingleChildScrollView(
padding: const EdgeInsets.all(24.0),
child: Column(
children: [
const SizedBox(height: 10),
const Icon(
Icons.person_add_rounded,
size: 70,
),
const SizedBox(height: 15),
const Text(
'Join BookLoop',
style: TextStyle(
fontSize: 28,
fontWeight: FontWeight.bold,
),
),
const SizedBox(height: 25),


        buildField(
          controller: nameController,
          label: 'Full Name',
          icon: Icons.person,
        ),
        const SizedBox(height: 15),

        TextField(
  controller: usernameController,
  keyboardType: TextInputType.text,
  onChanged: onUsernameChanged,
  decoration: InputDecoration(
    labelText: 'Username',
    prefixIcon: const Icon(Icons.alternate_email),

    suffixIcon: isCheckingUsername
        ? const Padding(
            padding: EdgeInsets.all(12),
            child: SizedBox(
              height: 20,
              width: 20,
              child: CircularProgressIndicator(
                strokeWidth: 2,
              ),
            ),
          )
        : isUsernameAvailable == true
            ? const Icon(
                Icons.check_circle,
                color: Colors.green,
              )
            : isUsernameAvailable == false
                ? const Icon(
                    Icons.cancel,
                    color: Colors.red,
                  )
                : null,

    helperText: usernameMessage.isEmpty
        ? '3-30 characters. Letters, numbers and _ only.'
        : usernameMessage,

    helperStyle: TextStyle(
      color: isUsernameAvailable == true
          ? Colors.green
          : usernameMessage.isNotEmpty
              ? Colors.red
              : Colors.grey,
    ),

    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
    ),
  ),
),
        const SizedBox(height: 15),

        buildField(
          controller: emailController,
          label: 'Email',
          icon: Icons.email,
          keyboardType: TextInputType.emailAddress,
        ),
        const SizedBox(height: 15),

        buildField(
          controller: phoneController,
          label: 'Phone Number',
          icon: Icons.phone,
          keyboardType: TextInputType.phone,
        ),
        const SizedBox(height: 15),

        TextField(
          controller: passwordController,
          obscureText: obscurePassword,
          decoration: InputDecoration(
            labelText: 'Password',
            prefixIcon: const Icon(Icons.lock),
            suffixIcon: IconButton(
              icon: Icon(
                obscurePassword
                    ? Icons.visibility_off
                    : Icons.visibility,
              ),
              onPressed: () {
                setState(() {
                  obscurePassword = !obscurePassword;
                });
              },
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        ),
        const SizedBox(height: 15),

        TextField(
          controller: confirmPasswordController,
          obscureText: obscureConfirmPassword,
          decoration: InputDecoration(
            labelText: 'Confirm Password',
            prefixIcon: const Icon(Icons.lock_outline),
            suffixIcon: IconButton(
              icon: Icon(
                obscureConfirmPassword
                    ? Icons.visibility_off
                    : Icons.visibility,
              ),
              onPressed: () {
                setState(() {
                  obscureConfirmPassword =
                      !obscureConfirmPassword;
                });
              },
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        ),
        const SizedBox(height: 25),

        SizedBox(
          width: double.infinity,
          height: 50,
          child: ElevatedButton(
            onPressed: isLoading ? null : createAccount,
            child: isLoading
                ? const CircularProgressIndicator()
                : const Text(
                    'Create Account',
                    style: TextStyle(fontSize: 18),
                  ),
          ),
        ),
      ],
    ),
  ),
);


}

Widget buildField({
required TextEditingController controller,
required String label,
required IconData icon,
TextInputType keyboardType = TextInputType.text,
}) {
return TextField(
controller: controller,
keyboardType: keyboardType,
decoration: InputDecoration(
labelText: label,
prefixIcon: Icon(icon),
border: OutlineInputBorder(
borderRadius: BorderRadius.circular(12),
),
),
);
}
}
