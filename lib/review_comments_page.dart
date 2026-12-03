import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import 'api_config.dart';

class ReviewCommentsPage extends StatefulWidget {
  final int postId;

  const ReviewCommentsPage({
    super.key,
    required this.postId,
  });

  @override
  State<ReviewCommentsPage> createState() =>
      _ReviewCommentsPageState();
}

class _ReviewCommentsPageState extends State<ReviewCommentsPage> {
  final TextEditingController commentController =
      TextEditingController();

  List<dynamic> comments = [];

  bool isLoading = true;
  bool isSending = false;

  String token = '';

  int? replyingToId;
  String? replyingToName;

  @override
  void initState() {
    super.initState();
    loadComments();
  }

  Future<void> loadComments() async {
    try {
      final prefs = await SharedPreferences.getInstance();

      token = prefs.getString('auth_token') ?? '';

      if (token.isEmpty) {
        setState(() {
          isLoading = false;
        });
        return;
      }

      final response = await http.get(
        Uri.parse(
          '${ApiConfig.baseUrl}/api/reviews/${widget.postId}/comments',
        ),
        headers: {
          'Authorization': 'Bearer $token',
        },
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);

        setState(() {
          comments = data['comments'] ?? [];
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

  Future<void> sendComment() async {
    final text = commentController.text.trim();

    if (text.isEmpty) return;

    setState(() {
      isSending = true;
    });

    try {
      final response = await http.post(
        Uri.parse(
          '${ApiConfig.baseUrl}/api/reviews/${widget.postId}/comments',
        ),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode({
          'comment_text': text,
          'parent_comment_id': replyingToId,
        }),
      );

      final data = jsonDecode(response.body);

      if (response.statusCode == 201 && data['success'] == true) {
        commentController.clear();

        setState(() {
          replyingToId = null;
          replyingToName = null;
        });

        await loadComments();

        if (!mounted) return;

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Comment added successfully!'),
          ),
        );
      } else {
        if (!mounted) return;

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              data['message'] ?? 'Could not add comment.',
            ),
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Something went wrong.'),
        ),
      );
    }

    if (mounted) {
      setState(() {
        isSending = false;
      });
    }
  }

  List<dynamic> getReplies(int commentId) {
    return comments.where((comment) {
      return comment['parent_comment_id'] != null &&
          comment['parent_comment_id'].toString() ==
              commentId.toString();
    }).toList();
  }

  List<dynamic> getMainComments() {
    return comments.where((comment) {
      return comment['parent_comment_id'] == null;
    }).toList();
  }

  void startReply(Map<String, dynamic> comment) {
    setState(() {
      replyingToId = int.parse(comment['id'].toString());
      replyingToName = comment['username'] ?? 'User';
    });
  }

  Widget buildComment(
    Map<String, dynamic> comment, {
    bool isReply = false,
  }) {
    final int commentId = int.parse(comment['id'].toString());

    final replies = getReplies(commentId);

    return Container(
      margin: EdgeInsets.only(
        left: isReply ? 35 : 0,
        bottom: 14,
      ),
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: isReply ? Colors.grey.shade100 : Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 17,
                backgroundColor: Colors.deepPurple.shade100,
                child: const Icon(
                  Icons.person,
                  color: Colors.deepPurple,
                  size: 20,
                ),
              ),

              const SizedBox(width: 9),

              Expanded(
                child: Text(
                  comment['username'] ?? 'Unknown User',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 10),

          Text(
            comment['comment_text'] ?? '',
            style: const TextStyle(fontSize: 14),
          ),

          const SizedBox(height: 8),

          Row(
            children: [
              TextButton(
                onPressed: () => startReply(comment),
                child: const Text('Reply'),
              ),

              if (replies.isNotEmpty)
                Text(
                  '${replies.length} ${replies.length == 1 ? 'reply' : 'replies'}',
                  style: const TextStyle(
                    color: Colors.grey,
                    fontSize: 12,
                  ),
                ),
            ],
          ),

          if (replies.isNotEmpty) ...[
            const SizedBox(height: 5),

            ...replies.map((reply) {
              return buildComment(
                Map<String, dynamic>.from(reply),
                isReply: true,
              );
            }),
          ],
        ],
      ),
    );
  }

  @override
  void dispose() {
    commentController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey.shade50,

      appBar: AppBar(
        title: const Text('Comments'),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
        elevation: 1,

        actions: [
          IconButton(
            onPressed: loadComments,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),

      body: Column(
        children: [
          Expanded(
            child: isLoading
                ? const Center(
                    child: CircularProgressIndicator(),
                  )
                : comments.isEmpty
                    ? const Center(
                        child: Text(
                          'No comments yet. Be the first to comment!',
                        ),
                      )
                    : RefreshIndicator(
                        onRefresh: loadComments,
                        child: ListView(
                          padding: const EdgeInsets.all(16),
                          children: getMainComments().map((comment) {
                            return buildComment(
                              Map<String, dynamic>.from(comment),
                            );
                          }).toList(),
                        ),
                      ),
          ),

          Container(
            padding: const EdgeInsets.all(12),
            color: Colors.white,

            child: SafeArea(
              child: Column(
                children: [
                  if (replyingToName != null)
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Replying to $replyingToName',
                            style: const TextStyle(
                              color: Colors.deepPurple,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),

                        IconButton(
                          onPressed: () {
                            setState(() {
                              replyingToId = null;
                              replyingToName = null;
                            });
                          },
                          icon: const Icon(Icons.close),
                        ),
                      ],
                    ),

                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: commentController,
                          minLines: 1,
                          maxLines: 4,
                          decoration: InputDecoration(
                            hintText: 'Write a comment...',
                            filled: true,
                            fillColor: Colors.grey.shade100,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(25),
                              borderSide: BorderSide.none,
                            ),
                            contentPadding:
                                const EdgeInsets.symmetric(
                              horizontal: 18,
                              vertical: 12,
                            ),
                          ),
                        ),
                      ),

                      const SizedBox(width: 8),

                      CircleAvatar(
                        backgroundColor: Colors.deepPurple,

                        child: IconButton(
                          onPressed: isSending ? null : sendComment,
                          icon: isSending
                              ? const SizedBox(
                                  height: 18,
                                  width: 18,
                                  child: CircularProgressIndicator(
                                    color: Colors.white,
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Icon(
                                  Icons.send,
                                  color: Colors.white,
                                ),
                        ),
                      ),
                    ],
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