import 'dart:convert';
import 'add_review_page.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'review_comments_page.dart';
import 'api_config.dart';
import 'socket_service.dart';
import 'sentiment_analyzer.dart';

class ReadersCornerPage extends StatefulWidget {
  const ReadersCornerPage({super.key});

  @override
  State<ReadersCornerPage> createState() =>
      _ReadersCornerPageState();
}

class _ReadersCornerPageState extends State<ReadersCornerPage> {
  List<dynamic> reviews = [];

  bool isLoading = true;

  String token = '';

  SentimentAnalyzer? sentimentAnalyzer;

  Map<int, Map<String, dynamic>> sentimentResults = {};

  @override
  void initState() {
    super.initState();

    loadReviews();
    initializeSentimentAnalyzer();

    SocketService().connect();

    final socket = SocketService().socket;

    socket?.off('reviewReactionUpdated');
    socket?.off('reviewCommentCountUpdated');

    socket?.on('reviewReactionUpdated', handleReactionUpdate);
    socket?.on('reviewCommentCountUpdated', handleCommentUpdate);
  }

  // Initialize TensorFlow Lite model
  Future<void> initializeSentimentAnalyzer() async {
    try {
      final analyzer = await SentimentAnalyzer.create();

      if (!mounted) {
        analyzer.dispose();
        return;
      }

      setState(() {
        sentimentAnalyzer = analyzer;
      });

      analyzeReviews();
    } catch (e) {
      debugPrint('Sentiment model loading error: $e');
    }
  }

  // Analyze all reviews
  void analyzeReviews() {
    if (sentimentAnalyzer == null || !mounted) return;

    final Map<int, Map<String, dynamic>> results = {};

    for (var review in reviews) {
      final id = int.tryParse(
        '${review['id'] ?? review['post_id']}',
      );

      if (id == null) continue;

      final reviewText = review['review_text']?.toString() ?? '';

      try {
        results[id] = sentimentAnalyzer!.analyze(reviewText);
      } catch (e) {
        debugPrint('Sentiment analysis error: $e');
      }
    }

    if (!mounted) return;

    setState(() {
      sentimentResults = results;
    });
  }

  // Sentiment label widget
  Widget buildSentimentWidget(int postId) {
    final result = sentimentResults[postId];

    if (sentimentAnalyzer == null || result == null) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 8),
        child: Row(
          children: [
            SizedBox(
              width: 14,
              height: 14,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
            SizedBox(width: 8),
            Text(
              'Analyzing sentiment...',
              style: TextStyle(
                fontSize: 12,
                color: Colors.grey,
              ),
            ),
          ],
        ),
      );
    }

    final String sentiment = result['sentiment'];

    final double confidence =
        (result['confidence'] as num).toDouble();

    Color sentimentColor;
    IconData sentimentIcon;

    switch (sentiment) {
      case 'Positive':
        sentimentColor = Colors.green;
        sentimentIcon = Icons.sentiment_satisfied_alt;
        break;

      case 'Negative':
        sentimentColor = Colors.red;
        sentimentIcon = Icons.sentiment_dissatisfied;
        break;

      default:
        sentimentColor = Colors.orange;
        sentimentIcon = Icons.sentiment_neutral;
    }

    return Container(
      margin: const EdgeInsets.only(top: 12),
      padding: const EdgeInsets.symmetric(
        horizontal: 12,
        vertical: 9,
      ),
      decoration: BoxDecoration(
        color: sentimentColor.withOpacity(0.08),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: sentimentColor.withOpacity(0.3),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            sentimentIcon,
            color: sentimentColor,
            size: 19,
          ),
          const SizedBox(width: 7),
          Text(
            sentiment,
            style: TextStyle(
              color: sentimentColor,
              fontWeight: FontWeight.bold,
              fontSize: 13,
            ),
          ),
          const SizedBox(width: 8),
          Text(
            '${(confidence * 100).toStringAsFixed(1)}% confidence',
            style: TextStyle(
              color: sentimentColor,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }

  Future<void> loadReviews() async {
    try {
      final prefs = await SharedPreferences.getInstance();

      token = prefs.getString('auth_token') ?? '';

      if (token.isEmpty) {
        if (!mounted) return;

        setState(() {
          isLoading = false;
        });

        return;
      }

      final response = await http.get(
        Uri.parse('${ApiConfig.baseUrl}/api/reviews'),
        headers: {
          'Authorization': 'Bearer $token',
        },
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);

        if (!mounted) return;

        setState(() {
          reviews = data['reviews'] ?? [];
          sentimentResults.clear();
          isLoading = false;
        });

        for (var review in reviews) {
          final id = int.tryParse(
            '${review['id'] ?? review['post_id']}',
          );

          if (id != null) {
            SocketService().joinReview(id);
          }
        }

        analyzeReviews();
      } else {
        debugPrint('Review loading failed: ${response.body}');

        if (mounted) {
          setState(() {
            isLoading = false;
          });
        }
      }
    } catch (e) {
      debugPrint('Review loading error: $e');

      if (mounted) {
        setState(() {
          isLoading = false;
        });
      }
    }
  }

  void handleReactionUpdate(dynamic data) {
    if (!mounted) return;

    setState(() {
      for (var review in reviews) {
        final id = review['id'] ?? review['post_id'];

        if ('$id' == '${data['post_id']}') {
          review['likes'] = data['likes'];
          review['dislikes'] = data['dislikes'];
        }
      }
    });
  }

  void handleCommentUpdate(dynamic data) {
    if (!mounted) return;

    setState(() {
      for (var review in reviews) {
        final id = review['id'] ?? review['post_id'];

        if ('$id' == '${data['post_id']}') {
          review['comments'] = data['comments'];
        }
      }
    });
  }

  Future<void> reactToReview(
    int postId,
    String reaction,
  ) async {
    try {
      final response = await http.post(
        Uri.parse(
          '${ApiConfig.baseUrl}/api/reviews/$postId/reaction',
        ),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode({
          'reaction': reaction,
        }),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);

        if (!mounted) return;

        setState(() {
          for (var review in reviews) {
            final id = review['id'] ?? review['post_id'];

            if ('$id' == '$postId') {
              review['likes'] = data['likes'];
              review['dislikes'] = data['dislikes'];
              review['my_reaction'] = data['my_reaction'];
            }
          }
        });
      } else {
        debugPrint('Reaction failed: ${response.body}');
      }
    } catch (e) {
      debugPrint('Reaction error: $e');
    }
  }

  Future<void> toggleSaveReview(int postId) async {
    try {
      final response = await http.post(
        Uri.parse(
          '${ApiConfig.baseUrl}/api/reviews/$postId/save',
        ),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);

        if (!mounted) return;

        setState(() {
          for (var review in reviews) {
            final id = review['id'] ?? review['post_id'];

            if ('$id' == '$postId') {
              review['is_saved'] = data['is_saved'];
            }
          }
        });

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              data['is_saved']
                  ? 'Review saved successfully!'
                  : 'Review removed from saved list.',
            ),
          ),
        );
      } else {
        debugPrint('Save failed: ${response.body}');
      }
    } catch (e) {
      debugPrint('Save error: $e');
    }
  }

  @override
  void dispose() {
    final socket = SocketService().socket;

    socket?.off('reviewReactionUpdated', handleReactionUpdate);
    socket?.off('reviewCommentCountUpdated', handleCommentUpdate);

    for (var review in reviews) {
      final id = int.tryParse(
        '${review['id'] ?? review['post_id']}',
      );

      if (id != null) {
        SocketService().leaveReview(id);
      }
    }

    sentimentAnalyzer?.dispose();

    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey.shade100,

      appBar: AppBar(
        title: const Text(
          "Readers' Corner",
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: Colors.black,
          ),
        ),
        backgroundColor: Colors.white,
        elevation: 0,
        iconTheme: const IconThemeData(
          color: Colors.black,
        ),
        actions: [
          IconButton(
            onPressed: () {
              setState(() {
                isLoading = true;
              });

              loadReviews();
            },
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),

      body: isLoading
          ? const Center(
              child: CircularProgressIndicator(),
            )
          : token.isEmpty
              ? const Center(
                  child: Text('Please login first.'),
                )
              : reviews.isEmpty
                  ? const Center(
                      child: Text(
                        'No reviews yet. Be the first to share!',
                        style: TextStyle(fontSize: 16),
                      ),
                    )
                  : RefreshIndicator(
                      onRefresh: loadReviews,
                      child: ListView.builder(
                        padding: const EdgeInsets.all(12),
                        itemCount: reviews.length,
                        itemBuilder: (context, index) {
                          final review = reviews[index];

                          final int postId = int.tryParse(
                                '${review['id'] ?? review['post_id']}',
                              ) ??
                              0;

                          final int likes = int.tryParse(
                                '${review['likes'] ?? 0}',
                              ) ??
                              0;

                          final int dislikes = int.tryParse(
                                '${review['dislikes'] ?? 0}',
                              ) ??
                              0;

                          final int comments = int.tryParse(
                                '${review['comments'] ?? 0}',
                              ) ??
                              0;

                          final String myReaction =
                              review['my_reaction'] ?? '';

                          final bool isSaved =
                              review['is_saved'] == true ||
                              review['is_saved'].toString() == '1';

                          return Card(
                            margin: const EdgeInsets.only(
                              bottom: 15,
                            ),
                            elevation: 2,
                            color: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(15),
                            ),
                            child: Padding(
                              padding: const EdgeInsets.all(15),
                              child: Column(
                                crossAxisAlignment:
                                    CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      const CircleAvatar(
                                        child: Icon(Icons.person),
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: Text(
                                          review['username'] ??
                                              'BookLoop Reader',
                                          style: const TextStyle(
                                            fontWeight: FontWeight.bold,
                                            fontSize: 16,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),

                                  const SizedBox(height: 15),

                                  Text(
                                    review['book_title'] ??
                                        'Unknown Book',
                                    style: const TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),

                                  const SizedBox(height: 5),

                                  Row(
                                    children: [
                                      const Icon(
                                        Icons.star,
                                        color: Colors.orange,
                                        size: 20,
                                      ),
                                      Text(
                                        '${review['rating'] ?? 0}/5',
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ],
                                  ),

                                  const SizedBox(height: 12),

                                  Text(
                                    review['review_text'] ?? '',
                                    style: const TextStyle(
                                      fontSize: 15,
                                      height: 1.5,
                                    ),
                                  ),

                                  // TensorFlow Lite sentiment result
                                  buildSentimentWidget(postId),

                                  const Divider(height: 25),

                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceAround,
                                    children: [
                                      TextButton.icon(
                                        onPressed: () {
                                          reactToReview(
                                            postId,
                                            'like',
                                          );
                                        },
                                        icon: Icon(
                                          myReaction == 'like'
                                              ? Icons.thumb_up
                                              : Icons.thumb_up_outlined,
                                          color: myReaction == 'like'
                                              ? Colors.blue
                                              : Colors.grey,
                                        ),
                                        label: Text('$likes'),
                                      ),

                                      TextButton.icon(
                                        onPressed: () {
                                          reactToReview(
                                            postId,
                                            'dislike',
                                          );
                                        },
                                        icon: Icon(
                                          myReaction == 'dislike'
                                              ? Icons.thumb_down
                                              : Icons.thumb_down_outlined,
                                          color: myReaction == 'dislike'
                                              ? Colors.red
                                              : Colors.grey,
                                        ),
                                        label: Text('$dislikes'),
                                      ),

                                      TextButton.icon(
                                        onPressed: () {
                                          Navigator.push(
                                            context,
                                            MaterialPageRoute(
                                              builder: (context) =>
                                                  ReviewCommentsPage(
                                                postId: int.parse(
                                                  review['id'].toString(),
                                                ),
                                              ),
                                            ),
                                          );
                                        },
                                        icon: const Icon(
                                          Icons.comment_outlined,
                                          color: Colors.grey,
                                        ),
                                        label: Text('$comments'),
                                      ),

                                      TextButton.icon(
                                        onPressed: () {
                                          toggleSaveReview(postId);
                                        },
                                        icon: Icon(
                                          isSaved
                                              ? Icons.bookmark
                                              : Icons.bookmark_border,
                                          color: isSaved
                                              ? Colors.deepPurple
                                              : Colors.grey,
                                        ),
                                        label: Text(
                                          isSaved ? 'Saved' : 'Save',
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ),

      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async {
          final result = await Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => const AddReviewPage(),
            ),
          );

          if (result == true) {
            loadReviews();
          }
        },
        backgroundColor: Colors.deepPurple,
        icon: const Icon(Icons.rate_review),
        label: const Text('Write Review'),
      ),
    );
  }
}