import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import 'api_config.dart';

class AddReviewPage extends StatefulWidget {
  const AddReviewPage({super.key});

  @override
  State<AddReviewPage> createState() => _AddReviewPageState();
}

class _AddReviewPageState extends State<AddReviewPage> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController reviewController = TextEditingController();
final TextEditingController customBookController =
    TextEditingController();

bool useCustomBook = false;
  List<dynamic> books = [];

  int? selectedBookId;
  int selectedRating = 5;

  bool isLoading = true;
  bool isSubmitting = false;

  @override
  void initState() {
    super.initState();
    loadBooks();
  }

  Future<void> loadBooks() async {
    try {
      final response = await http.get(
        Uri.parse('${ApiConfig.baseUrl}/api/books?page=1&limit=100'),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);

        setState(() {
          books = data['books'] ?? [];
          isLoading = false;
        });
      } else {
        setState(() {
          isLoading = false;
        });
      }
    } catch (e) {
      setState(() {
        isLoading = false;
      });
    }
  }

  Future<void> submitReview() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    if (!useCustomBook && selectedBookId == null) {
  ScaffoldMessenger.of(context).showSnackBar(
    const SnackBar(content: Text('Please select a book')),
  );
  return;
}

    setState(() {
      isSubmitting = true;
    });

    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('auth_token') ?? '';

      final response = await http.post(
        Uri.parse('${ApiConfig.baseUrl}/api/reviews'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode({
  'book_id': useCustomBook ? null : selectedBookId,
  'custom_book_title': useCustomBook
      ? customBookController.text.trim()
      : null,
  'rating': selectedRating,
  'review_text': reviewController.text.trim(),
}),
      );

      final data = jsonDecode(response.body);

      if (response.statusCode == 201 && data['success'] == true) {
        if (!mounted) return;

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Review posted successfully!'),
          ),
        );

        Navigator.pop(context, true);
      } else {
        if (!mounted) return;

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(data['message'] ?? 'Could not post review'),
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Something went wrong. Please try again.'),
        ),
      );
    }

    if (mounted) {
      setState(() {
        isSubmitting = false;
      });
    }
  }

  @override
  void dispose() {
    reviewController.dispose();
    customBookController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Write a Review'),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
        elevation: 1,
      ),

      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : books.isEmpty
              ? const Center(
                  child: Text('No books available. Add a book first.'),
                )
              : SingleChildScrollView(
                  padding: const EdgeInsets.all(20),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Which book did you read?',
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.bold,
                          ),
                        ),

                        const SizedBox(height: 12),

                       Column(
  crossAxisAlignment: CrossAxisAlignment.start,
  children: [
    if (!useCustomBook)
      DropdownButtonFormField<int>(
        key: ValueKey(selectedBookId),
        initialValue: selectedBookId,
        isExpanded: true,
        decoration: InputDecoration(
          hintText: 'Select a book',
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
        items: books.map<DropdownMenuItem<int>>((book) {
          return DropdownMenuItem<int>(
            value: int.parse(book['id'].toString()),
            child: Text(
              book['title'] ?? 'Untitled',
              overflow: TextOverflow.ellipsis,
            ),
          );
        }).toList(),
        onChanged: (value) {
          setState(() {
            selectedBookId = value;
          });
        },
        validator: (value) {
          if (!useCustomBook && value == null) {
            return 'Please select a book';
          }
          return null;
        },
      ),

    if (useCustomBook)
      TextFormField(
        controller: customBookController,
        decoration: InputDecoration(
          hintText: 'Enter book name',
          labelText: 'Book Name',
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
        validator: (value) {
          if (useCustomBook &&
              (value == null || value.trim().isEmpty)) {
            return 'Please enter book name';
          }
          return null;
        },
      ),

    const SizedBox(height: 10),

    CheckboxListTile(
      contentPadding: EdgeInsets.zero,
      controlAffinity: ListTileControlAffinity.leading,
      title: const Text("Can't find your book? Enter manually"),
      value: useCustomBook,
      onChanged: (value) {
        setState(() {
          useCustomBook = value ?? false;
          selectedBookId = null;
          customBookController.clear();
        });
      },
    ),
  ],
),

                        const SizedBox(height: 30),

                        const Text(
                          'Give your rating',
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.bold,
                          ),
                        ),

                        const SizedBox(height: 12),

                        Row(
                          children: List.generate(5, (index) {
                            return IconButton(
                              onPressed: () {
                                setState(() {
                                  selectedRating = index + 1;
                                });
                              },
                              icon: Icon(
                                index < selectedRating
                                    ? Icons.star
                                    : Icons.star_border,
                                color: Colors.amber,
                                size: 35,
                              ),
                            );
                          }),
                        ),

                        Text(
                          '$selectedRating out of 5 stars',
                          style: const TextStyle(
                            fontSize: 14,
                            color: Colors.grey,
                          ),
                        ),

                        const SizedBox(height: 30),

                        const Text(
                          'Write your review',
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.bold,
                          ),
                        ),

                        const SizedBox(height: 12),

                        TextFormField(
                          controller: reviewController,
                          maxLines: 7,
                          maxLength: 1000,
                          decoration: InputDecoration(
                            hintText: 'Share your thoughts about this book...',
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            alignLabelWithHint: true,
                          ),
                          validator: (value) {
                            if (value == null || value.trim().isEmpty) {
                              return 'Please write your review';
                            }
                            return null;
                          },
                        ),

                        const SizedBox(height: 25),

                        SizedBox(
                          width: double.infinity,
                          height: 52,
                          child: ElevatedButton(
                            onPressed: isSubmitting ? null : submitReview,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.deepPurple,
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            child: isSubmitting
                                ? const CircularProgressIndicator(
                                    color: Colors.white,
                                  )
                                : const Text(
                                    'Post Review',
                                    style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
    );
  }
}