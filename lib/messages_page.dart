import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'api_config.dart';
import 'socket_service.dart';

class MessagesPage extends StatefulWidget {
  const MessagesPage({super.key});

  @override
  State<MessagesPage> createState() => _MessagesPageState();
}

class _MessagesPageState extends State<MessagesPage> {
  List<dynamic> messages = [];

  bool isLoading = true;
  String? errorMessage;

  int currentUserId = 0;
  String? token;

  @override
  void initState() {
    super.initState();
    fetchMessages();
  }

  // Get user ID from JWT token
  int getUserIdFromToken(String token) {
    try {
      final parts = token.split('.');

      if (parts.length != 3) return 0;

      final payload = jsonDecode(
        utf8.decode(
          base64Url.decode(
            base64Url.normalize(parts[1]),
          ),
        ),
      );

      return int.tryParse(payload['id'].toString()) ?? 0;
    } catch (e) {
      return 0;
    }
  }

  // Fetch messages
  Future<void> fetchMessages() async {
    if (mounted) {
      setState(() {
        isLoading = true;
        errorMessage = null;
      });
    }

    try {
      final prefs = await SharedPreferences.getInstance();

      token = prefs.getString('auth_token');

      if (token == null) {
        throw Exception('Please login first.');
      }

      currentUserId = getUserIdFromToken(token!);

      if (currentUserId == 0) {
        throw Exception('Unable to identify logged-in user.');
      }

      final response = await http.get(
        Uri.parse('${ApiConfig.baseUrl}/api/contact-messages'),
        headers: {
          'Authorization': 'Bearer $token',
        },
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);

        if (!mounted) return;

        setState(() {
          messages = data['messages'] ?? [];
          isLoading = false;
        });
      } else {
        throw Exception('Failed to load messages');
      }
    } catch (e) {
      if (!mounted) return;

      setState(() {
        errorMessage = e.toString();
        isLoading = false;
      });
    }
  }

  // Create separate conversations
  List<Map<String, dynamic>> getConversations() {
    final Map<String, Map<String, dynamic>> grouped = {};

    for (var message in messages) {
      final senderId =
          int.tryParse(message['sender_id'].toString()) ?? 0;

      final receiverId =
          int.tryParse(message['receiver_id'].toString()) ?? 0;

      final bookId =
          int.tryParse(message['book_id'].toString()) ?? 0;

      final otherId =
          senderId == currentUserId ? receiverId : senderId;

      final otherName = senderId == currentUserId
          ? (message['receiver_name'] ?? 'Unknown User')
          : (message['sender_name'] ?? 'Unknown User');

      final key = '${bookId}_$otherId';

      grouped.putIfAbsent(key, () {
        return {
          'book_id': bookId,
          'book_title': message['book_title'] ?? 'Unknown Book',
          'other_id': otherId,
          'other_name': otherName,
          'messages': <dynamic>[],
        };
      });

      grouped[key]!['messages'].add(message);
    }

    return grouped.values.toList().reversed.toList();
  }

  @override
  Widget build(BuildContext context) {
    final conversations = getConversations();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Messages'),
        actions: [
          IconButton(
            onPressed: fetchMessages,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),

      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : errorMessage != null
              ? Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(errorMessage!),
                      const SizedBox(height: 12),
                      ElevatedButton(
                        onPressed: fetchMessages,
                        child: const Text('Try Again'),
                      ),
                    ],
                  ),
                )
              : conversations.isEmpty
                  ? const Center(
                      child: Text(
                        'No conversations yet.',
                        style: TextStyle(fontSize: 16),
                      ),
                    )
                  : RefreshIndicator(
                      onRefresh: fetchMessages,
                      child: ListView.builder(
                        padding: const EdgeInsets.all(12),
                        itemCount: conversations.length,
                        itemBuilder: (context, index) {
                          final conversation = conversations[index];

                          final chatMessages =
                              conversation['messages'] as List<dynamic>;

                          final lastMessage = chatMessages.last;

                          return Card(
                            margin: const EdgeInsets.only(bottom: 10),
                            child: ListTile(
                              leading: const CircleAvatar(
                                child: Icon(Icons.person),
                              ),

                              title: Text(
                                conversation['other_name'].toString(),
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),

                              subtitle: Column(
                                crossAxisAlignment:
                                    CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    conversation['book_title'].toString(),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    lastMessage['message'].toString(),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ],
                              ),

                              trailing: const Icon(
                                Icons.arrow_forward_ios,
                                size: 16,
                              ),

                              onTap: () async {
                                await Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) => ConversationPage(
                                      bookId: conversation['book_id'],
                                      bookTitle:
                                          conversation['book_title'],
                                      otherId: conversation['other_id'],
                                      otherName:
                                          conversation['other_name'],
                                      currentUserId: currentUserId,
                                      token: token!,
                                    ),
                                  ),
                                );

                                fetchMessages();
                              },
                            ),
                          );
                        },
                      ),
                    ),
    );
  }
}


// ================= CONVERSATION PAGE =================

class ConversationPage extends StatefulWidget {
  final int bookId;
  final String bookTitle;
  final int otherId;
  final String otherName;
  final int currentUserId;
  final String token;

  const ConversationPage({
    super.key,
    required this.bookId,
    required this.bookTitle,
    required this.otherId,
    required this.otherName,
    required this.currentUserId,
    required this.token,
  });

  @override
  State<ConversationPage> createState() => _ConversationPageState();
}

class _ConversationPageState extends State<ConversationPage> {
  List<dynamic> chatMessages = [];

  final TextEditingController messageController =
      TextEditingController();

  bool isLoading = true;
  bool isSending = false;

  @override
  void initState() {
    super.initState();
    fetchConversation();
    setupSocket();
  }
// Real-time message listener
Future<void> setupSocket() async {
  await SocketService().connect();

  SocketService().onNewMessage((data) {
    if (!mounted) return;

    final senderId =
        int.tryParse(data['sender_id'].toString()) ?? 0;

    final receiverId =
        int.tryParse(data['receiver_id'].toString()) ?? 0;

    final bookId =
        int.tryParse(data['book_id'].toString()) ?? 0;

    final isSameConversation =
        bookId == widget.bookId &&
        ((senderId == widget.currentUserId &&
                receiverId == widget.otherId) ||
            (senderId == widget.otherId &&
                receiverId == widget.currentUserId));

    if (isSameConversation) {
      setState(() {
        final alreadyExists = chatMessages.any(
          (message) => message['id'] == data['id'],
        );

        if (!alreadyExists) {
          chatMessages.add(data);
        }
      });
    }
  });
}
  // Fetch conversation messages
  Future<void> fetchConversation() async {
    try {
      final response = await http.get(
        Uri.parse('${ApiConfig.baseUrl}/api/contact-messages'),
        headers: {
          'Authorization': 'Bearer ${widget.token}',
        },
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);

        final allMessages = data['messages'] ?? [];

        final filteredMessages = allMessages.where((message) {
          final senderId =
              int.tryParse(message['sender_id'].toString()) ?? 0;

          final receiverId =
              int.tryParse(message['receiver_id'].toString()) ?? 0;

          final bookId =
              int.tryParse(message['book_id'].toString()) ?? 0;

          return bookId == widget.bookId &&
              ((senderId == widget.currentUserId &&
                      receiverId == widget.otherId) ||
                  (senderId == widget.otherId &&
                      receiverId == widget.currentUserId));
        }).toList();

        if (!mounted) return;

        setState(() {
          chatMessages = filteredMessages;
          isLoading = false;
        });
      }
    } catch (e) {
      if (!mounted) return;

      setState(() {
        isLoading = false;
      });
    }
  }

  // Send reply
  Future<void> sendMessage() async {
    final text = messageController.text.trim();

    if (text.isEmpty || isSending) return;

    setState(() {
      isSending = true;
    });

    try {
      final response = await http.post(
        Uri.parse('${ApiConfig.baseUrl}/api/contact-messages'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer ${widget.token}',
        },
        body: jsonEncode({
          'book_id': widget.bookId,
          'receiver_id': widget.otherId,
          'message': text,
        }),
      );

      if (response.statusCode == 201) {
        messageController.clear();
        await fetchConversation();
      } else {
        final data = jsonDecode(response.body);

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                data['message'] ?? 'Failed to send message',
              ),
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Something went wrong.'),
          ),
        );
      }
    }

    if (mounted) {
      setState(() {
        isSending = false;
      });
    }
  }

  // Message bubble
  Widget buildMessageBubble(dynamic message) {
    final senderId =
        int.tryParse(message['sender_id'].toString()) ?? 0;

    final isMine = senderId == widget.currentUserId;

    return Align(
      alignment:
          isMine ? Alignment.centerRight : Alignment.centerLeft,

      child: Container(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.75,
        ),

        margin: const EdgeInsets.symmetric(
          vertical: 5,
          horizontal: 10,
        ),

        padding: const EdgeInsets.all(12),

        decoration: BoxDecoration(
          color: isMine ? Colors.blue : Colors.grey.shade200,
          borderRadius: BorderRadius.circular(15),
        ),

        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              message['message']?.toString() ?? '',
              style: TextStyle(
                color: isMine ? Colors.white : Colors.black87,
                fontSize: 15,
              ),
            ),

            const SizedBox(height: 5),

            Text(
              message['sent_at']?.toString() ?? '',
              style: TextStyle(
                color: isMine ? Colors.white70 : Colors.grey,
                fontSize: 10,
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    messageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(widget.otherName),
            Text(
              widget.bookTitle,
              style: const TextStyle(fontSize: 12),
            ),
          ],
        ),
      ),

      body: Column(
        children: [
          Expanded(
            child: isLoading
                ? const Center(
                    child: CircularProgressIndicator(),
                  )
                : chatMessages.isEmpty
                    ? const Center(
                        child: Text('No messages yet.'),
                      )
                    : ListView.builder(
                        reverse: false,
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        itemCount: chatMessages.length,
                        itemBuilder: (context, index) {
                          return buildMessageBubble(
                            chatMessages[index],
                          );
                        },
                      ),
          ),

          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(10),

              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: messageController,
                      minLines: 1,
                      maxLines: 4,
                      decoration: InputDecoration(
                        hintText: 'Type a message...',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(25),
                        ),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 10,
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(width: 8),

                  IconButton(
                    onPressed: isSending ? null : sendMessage,
                    icon: isSending
                        ? const SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                            ),
                          )
                        : const Icon(
                            Icons.send,
                            color: Colors.blue,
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