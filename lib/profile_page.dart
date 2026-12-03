import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import 'api_config.dart';

class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  String name = 'Loading...';
  String username = '@bookloop_user';
  String email = '';
  String phone = '';

  bool isLoading = true;
  bool isSaving = false;

  List<Map<String, dynamic>> myBooks = [];

  @override
  void initState() {
    super.initState();
    loadProfile();
  }

  // Get authentication token
  Future<Map<String, String>?> getAuthHeaders() async {
    final prefs = await SharedPreferences.getInstance();

    final token = prefs.getString('auth_token');

    if (token == null || token.isEmpty) {
      return null;
    }

    return {
      'Content-Type': 'application/json',
      'Authorization': 'Bearer $token',
    };
  }

  // Load profile information and uploaded books
  Future<void> loadProfile() async {
    if (mounted) {
      setState(() {
        isLoading = true;
      });
    }

    try {
      final headers = await getAuthHeaders();

      if (headers == null) {
        if (!mounted) return;

        setState(() {
          isLoading = false;
          name = 'Not logged in';
        });

        showMessage('Please log in again.');
        return;
      }

      // Load profile
      final response = await http.get(
        Uri.parse('${ApiConfig.baseUrl}/api/profile'),
        headers: headers,
      );

      print('PROFILE STATUS: ${response.statusCode}');
      print('PROFILE RESPONSE: ${response.body}');

      if (response.statusCode != 200) {
        throw Exception(
          'Profile API failed: ${response.statusCode}',
        );
      }

      final data = jsonDecode(response.body);
      final user = data['user'];

      // Load books uploaded by this user
      final booksResponse = await http.get(
        Uri.parse('${ApiConfig.baseUrl}/api/my-books'),
        headers: headers,
      );

      print('BOOKS STATUS: ${booksResponse.statusCode}');
      print('BOOKS RESPONSE: ${booksResponse.body}');

      if (booksResponse.statusCode != 200) {
        throw Exception(
          'My Books API failed: ${booksResponse.statusCode}',
        );
      }

      final booksData = jsonDecode(booksResponse.body);

      final List<Map<String, dynamic>> loadedBooks =
          List<Map<String, dynamic>>.from(
        booksData['books'] ?? [],
      );

      // Save updated user information
      final prefs = await SharedPreferences.getInstance();

      await prefs.setString('user_name', user['name'] ?? '');
      await prefs.setString('user_email', user['email'] ?? '');
      await prefs.setString('user_username', user['username'] ?? '');
      await prefs.setString(
        'user_id',
        user['id']?.toString() ?? '',
      );

      if (!mounted) return;

      setState(() {
        name = user['name'] ?? '';
        email = user['email'] ?? '';
        phone = user['phone'] ?? '';

        username = user['username'] != null &&
        user['username'].toString().isNotEmpty
    ? '@${user['username']}'
    : '@username';

        myBooks = loadedBooks;
        isLoading = false;
      });
    } catch (e) {
      print('PROFILE ERROR: $e');

      if (!mounted) return;

      setState(() {
        isLoading = false;
      });

      showMessage('Could not load profile or books: $e');
    }
  }

  // Edit profile dialog
  Future<void> editProfile() async {
    final nameController = TextEditingController(text: name);
    final phoneController = TextEditingController(text: phone);

    final shouldSave = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Edit Profile'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nameController,
                  decoration: const InputDecoration(
                    labelText: 'Full Name',
                    prefixIcon: Icon(Icons.person_outline),
                  ),
                ),

                TextField(
                  readOnly: true,
                  controller: TextEditingController(text: email),
                  decoration: const InputDecoration(
                    labelText: 'Email',
                    prefixIcon: Icon(Icons.email_outlined),
                    helperText: 'Email cannot be changed here.',
                  ),
                ),

                TextField(
                  controller: phoneController,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(
                    labelText: 'Phone Number',
                    prefixIcon: Icon(Icons.phone_outlined),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, false);
              },
              child: const Text('Cancel'),
            ),

            ElevatedButton(
              onPressed: () {
                if (nameController.text.trim().isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Name is required.'),
                    ),
                  );
                  return;
                }

                Navigator.pop(dialogContext, true);
              },
              child: const Text('Save'),
            ),
          ],
        );
      },
    );

    if (shouldSave == true) {
      await saveProfile(
        nameController.text.trim(),
        phoneController.text.trim(),
      );
    }

    nameController.dispose();
    phoneController.dispose();
  }

  // Save updated profile
  Future<void> saveProfile(
    String newName,
    String newPhone,
  ) async {
    if (!mounted) return;

    setState(() {
      isSaving = true;
    });

    try {
      final headers = await getAuthHeaders();

      if (headers == null) {
        showMessage('Please log in again.');
        return;
      }

      final response = await http.put(
        Uri.parse('${ApiConfig.baseUrl}/api/profile'),
        headers: headers,
        body: jsonEncode({
          'name': newName,
          'phone': newPhone,
        }),
      );

      if (response.statusCode == 200) {
        final prefs = await SharedPreferences.getInstance();

        await prefs.setString('user_name', newName);

        if (!mounted) return;

        setState(() {
          name = newName;
          phone = newPhone;
          
        });

        showMessage('Profile updated successfully!');
      } else {
        String message = 'Could not update profile.';

        try {
          final data = jsonDecode(response.body);
          message = data['message'] ?? message;
        } catch (_) {}

        showMessage(message);
      }
    } catch (e) {
      showMessage('Could not connect to the server.');
    } finally {
      if (mounted) {
        setState(() {
          isSaving = false;
        });
      }
    }
  }

  // Show message
  void showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'My Profile',
          style: TextStyle(
            fontWeight: FontWeight.bold,
          ),
        ),
        centerTitle: true,
        actions: [
          IconButton(
            onPressed: isLoading ? null : loadProfile,
            icon: const Icon(Icons.refresh),
            tooltip: 'Refresh profile',
          ),
        ],
      ),

      body: isLoading
          ? const Center(
              child: CircularProgressIndicator(),
            )
          : ListView(
              padding: const EdgeInsets.all(20),
              children: [
                const SizedBox(height: 10),

                // Profile picture
                Center(
                  child: Stack(
                    children: [
                      const CircleAvatar(
                        radius: 55,
                        child: Icon(
                          Icons.person,
                          size: 65,
                        ),
                      ),

                      Positioned(
                        bottom: 0,
                        right: 0,
                        child: CircleAvatar(
                          radius: 18,
                          child: IconButton(
                            padding: EdgeInsets.zero,
                            iconSize: 18,
                            icon: const Icon(Icons.edit),
                            onPressed: () {
                              showMessage(
                                'Profile photo upload will be added later.',
                              );
                            },
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 16),

                // Name
                Center(
                  child: Text(
                    name,
                    style: const TextStyle(
                      fontSize: 23,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),

                const SizedBox(height: 5),

                // Username
                Center(
                  child: Text(
                    username,
                    style: TextStyle(
                      fontSize: 15,
                      color: Colors.grey.shade600,
                    ),
                  ),
                ),

                const SizedBox(height: 20),

                // Edit Profile button
                SizedBox(
                  height: 45,
                  child: OutlinedButton.icon(
                    onPressed: isSaving ? null : editProfile,
                    icon: const Icon(Icons.edit_outlined),
                    label: Text(
                      isSaving ? 'Saving...' : 'Edit Profile',
                    ),
                  ),
                ),

                const SizedBox(height: 25),

                // Personal Information
                const Text(
                  'Personal Information',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),

                const SizedBox(height: 12),

                _infoTile(
                  Icons.email_outlined,
                  'Email Address',
                  email.isEmpty ? 'Not added yet' : email,
                ),

                _infoTile(
                  Icons.phone_outlined,
                  'Phone Number',
                  phone.isEmpty ? 'Not added yet' : phone,
                ),

                const SizedBox(height: 20),

                // My Books
                const Text(
                  'My Books',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),

                const SizedBox(height: 10),

                if (myBooks.isEmpty)
                  Container(
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      border: Border.all(
                        color: Colors.grey.shade300,
                      ),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Column(
                      children: [
                        Icon(
                          Icons.menu_book_outlined,
                          size: 45,
                          color: Colors.grey,
                        ),

                        SizedBox(height: 10),

                        Text(
                          'You have not added any books yet.',
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  )
                else
                  ...myBooks.map(
                    (book) => Card(
                      child: ListTile(
                        leading: const Icon(Icons.menu_book),
                        title: Text(
                          book['title']?.toString() ?? 'Untitled',
                        ),
                        subtitle: Text(
                          '৳${book['price'] ?? '0'}',
                        ),
                      ),
                    ),
                  ),

                const SizedBox(height: 20),
              ],
            ),
    );
  }

  // Information card
  Widget _infoTile(
    IconData icon,
    String title,
    String value,
  ) {
    return Card(
      child: ListTile(
        leading: Icon(icon),
        title: Text(title),
        subtitle: Text(value),
      ),
    );
  }
}