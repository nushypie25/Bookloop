import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'api_config.dart';
import 'dart:io';
import 'package:image_picker/image_picker.dart';

class AiRecommendationPage extends StatefulWidget {
  const AiRecommendationPage({super.key});

  @override
  State<AiRecommendationPage> createState() =>
      _AiRecommendationPageState();
}

class _AiRecommendationPageState
    extends State<AiRecommendationPage> {
  final TextEditingController messageController =
      TextEditingController();

  final ScrollController scrollController =
      ScrollController();

  final List<Map<String, String>> messages = [];

  bool isLoading = false;

  Future<void> sendMessage() async {
    final message = messageController.text.trim();

    if (message.isEmpty || isLoading) return;

    final history = messages.map((item) {
      return {
        'role': item['role']!,
        'text': item['text']!,
      };
    }).toList();

    setState(() {
      messages.add({
        'role': 'user',
        'text': message,
      });

      isLoading = true;
      messageController.clear();
    });

    scrollToBottom();

    try {
      final response = await http.post(
        Uri.parse('${ApiConfig.baseUrl}/api/ai-chat'),
        headers: {
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          'message': message,
          'history': history,
        }),
      );

      final data = jsonDecode(response.body);

      if (!mounted) return;

      setState(() {
        if (response.statusCode == 200 &&
            data['success'] == true) {
          messages.add({
            'role': 'model',
            'text': data['reply'] ?? 'No response received.',
          });
        } else {
          messages.add({
            'role': 'model',
            'text': data['message'] ??
                'Something went wrong. Please try again.',
          });
        }
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        messages.add({
          'role': 'model',
          'text': 'Connection failed. Please try again.',
        });
      });
    } finally {
      if (mounted) {
        setState(() {
          isLoading = false;
        });

        scrollToBottom();
      }
    }
  }

Future<void> pickAndSearchBookImage() async {
  if (isLoading) return;

  final picker = ImagePicker();

  final XFile? image = await picker.pickImage(
    source: ImageSource.gallery,
    imageQuality: 80,
  );

  if (image == null) return;

  setState(() {
    isLoading = true;
    messages.add({
      'role': 'user',
      'text': '🔍 Searching book from uploaded image...',
    });
  });

  scrollToBottom();

  try {
    var request = http.MultipartRequest(
      'POST',
      Uri.parse('${ApiConfig.baseUrl}/api/ai-image-search'),
    );

    request.files.add(
      await http.MultipartFile.fromPath('image', image.path),
    );

    final streamedResponse = await request.send();

    final response = await http.Response.fromStream(streamedResponse);

    final data = jsonDecode(response.body);

    if (!mounted) return;

    if (response.statusCode == 200 && data['success'] == true) {
      final detected = data['detected_book'];
      final books = data['books'] as List;

      String result = '';

      result += '📚 Detected Book\n';
      result += 'Title: ${detected['title']}\n';
      result += 'Author: ${detected['author']}\n\n';

      if (books.isEmpty) {
        result += 'Sorry! No matching books found in BookLoop.';
      } else {
        result += '✨ Matching Books (${books.length})\n\n';

        for (int i = 0; i < books.length; i++) {
          final book = books[i];

          result += '${i + 1}. ${book['title']}\n';
          result += 'Author: ${book['author']}\n';
          result += 'Price: ${book['price']}\n';
          result += 'Category: ${book['category']}\n';

          if (book['description'] != null) {
            result += 'Description: ${book['description']}\n';
          }

          result += '\n';
        }
      }

      setState(() {
        messages.add({
          'role': 'model',
          'text': result,
        });
      });
    } else {
      setState(() {
        messages.add({
          'role': 'model',
          'text': data['message'] ?? 'Book image search failed.',
        });
      });
    }
  } catch (e) {
    if (!mounted) return;

    setState(() {
      messages.add({
        'role': 'model',
        'text': 'Unable to search image. Please try again.',
      });
    });
  } finally {
    if (mounted) {
      setState(() {
        isLoading = false;
      });

      scrollToBottom();
    }
  }
}
  void scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (scrollController.hasClients) {
        scrollController.animateTo(
          scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  void newChat() {
    setState(() {
      messages.clear();
      isLoading = false;
    });

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('New chat started!'),
      ),
    );
  }

  @override
  void dispose() {
    messageController.dispose();
    scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7FAF8),

      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 1,
        title: const Row(
          children: [
            CircleAvatar(
              backgroundColor: Color(0xFFE0F2ED),
              child: Icon(
                Icons.auto_awesome,
                color: Color(0xFF075F52),
              ),
            ),
            SizedBox(width: 10),
            Text(
              'BookLoop AI',
              style: TextStyle(
                color: Color(0xFF075F52),
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            onPressed: newChat,
            icon: const Icon(
              Icons.add_comment_outlined,
              color: Color(0xFF075F52),
            ),
            tooltip: 'New Chat',
          ),
        ],
      ),

      body: Column(
        children: [
          Expanded(
            child: messages.isEmpty
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(25),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.auto_awesome,
                            size: 55,
                            color: Color(0xFF087663),
                          ),
                          const SizedBox(height: 18),
                          const Text(
                            'Hello! I am BookLoop AI ✨',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF075F52),
                            ),
                          ),
                          const SizedBox(height: 10),
                          Text(
                            'Ask me anything. I am here to help you!',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 14,
                              color: Colors.grey[600],
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                : ListView.builder(
                    controller: scrollController,
                    padding: const EdgeInsets.all(16),
                    itemCount:
                        messages.length + (isLoading ? 1 : 0),
                    itemBuilder: (context, index) {
                      if (index == messages.length) {
                        return const Padding(
                          padding: EdgeInsets.all(12),
                          child: Row(
                            children: [
                              CircularProgressIndicator(
                                color: Color(0xFF075F52),
                                strokeWidth: 2,
                              ),
                              SizedBox(width: 12),
                              Text('BookLoop AI is thinking...'),
                            ],
                          ),
                        );
                      }

                      final item = messages[index];
                      final isUser = item['role'] == 'user';

                      return Align(
                        alignment: isUser
                            ? Alignment.centerRight
                            : Alignment.centerLeft,
                        child: Container(
                          constraints: BoxConstraints(
                            maxWidth:
                                MediaQuery.of(context).size.width *
                                    0.82,
                          ),
                          margin: const EdgeInsets.symmetric(
                            vertical: 7,
                          ),
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: isUser
                                ? const Color(0xFF075F52)
                                : Colors.white,
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: SelectableText(
                            item['text']!,
                            style: TextStyle(
                              fontSize: 15,
                              height: 1.5,
                              color: isUser
                                  ? Colors.white
                                  : const Color(0xFF263A33),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
          ),

          Container(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 15),
            color: Colors.white,
            child: SafeArea(
              top: false,
              child: Row(
                children: [
                  IconButton(
  onPressed: isLoading ? null : pickAndSearchBookImage,
  icon: const Icon(
    Icons.image_search_rounded,
    color: Color(0xFF075F52),
    size: 27,
  ),
  tooltip: 'Search Book by Image',
),
                  Expanded(
                    child: TextField(
                      controller: messageController,
                      minLines: 1,
                      maxLines: 5,
                      textCapitalization:
                          TextCapitalization.sentences,
                      decoration: InputDecoration(
                        hintText: 'Message BookLoop AI...',
                        filled: true,
                        fillColor: const Color(0xFFF1F6F4),
                        contentPadding:
                            const EdgeInsets.symmetric(
                          horizontal: 18,
                          vertical: 13,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(25),
                          borderSide: BorderSide.none,
                        ),
                      ),
                      onSubmitted: (_) => sendMessage(),
                    ),
                  ),

                  const SizedBox(width: 8),

                  CircleAvatar(
                    backgroundColor: const Color(0xFF075F52),
                    child: IconButton(
                      onPressed:
                          isLoading ? null : sendMessage,
                      icon: const Icon(
                        Icons.send_rounded,
                        color: Colors.white,
                        size: 20,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}