import 'package:flutter/material.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'api_config.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:webview_flutter/webview_flutter.dart';

class BookDetailsPage extends StatefulWidget {
final int bookId;
final String title;
final String price;
final String rating;
final String author;
final String category;
final String description;
final String imageUrl;
final String heroTag;

const BookDetailsPage({
super.key,
required this.bookId,
required this.title,
required this.price,
required this.rating,
required this.author,
required this.category,
required this.description,
required this.imageUrl,
required this.heroTag,
});

@override
State<BookDetailsPage> createState() => _BookDetailsPageState();
}

class _BookDetailsPageState extends State<BookDetailsPage> {

bool isFavourite = false;
// Seller Information
String sellerName = 'Loading...';
String sellerUsername = '';
int sellerId = 0;

// Seller Location Variables
String sellerLocation = '';
bool isLoadingLocation = true;
String locationError = '';

WebViewController? mapController;


// Average Rating Variables
double averageRating = 0.0;
int totalReviews = 0;
bool isLoadingRating = true;

@override
void initState() {
  super.initState();
  loadBookRating();
  loadBookLocation();
}

// Load Average Rating from Database
Future<void> loadBookRating() async {
  try {
    final response = await http.get(
      Uri.parse(
        '${ApiConfig.baseUrl}/api/books/${widget.bookId}/rating',
      ),
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);

      if (data['success'] == true) {
        setState(() {
          averageRating =
              double.tryParse(data['average_rating'].toString()) ?? 0.0;

          totalReviews =
              int.tryParse(data['total_reviews'].toString()) ?? 0;

          isLoadingRating = false;
        });
      }
    } else {
      setState(() {
        isLoadingRating = false;
      });
    }
  } catch (e) {
    print('Rating loading error: $e');

    if (mounted) {
      setState(() {
        isLoadingRating = false;
      });
    }
  }
}
// Load Seller Location from Backend
Future<void> loadBookLocation() async {
  try {
    final response = await http.get(
      Uri.parse(
        '${ApiConfig.baseUrl}/api/books/${widget.bookId}',
      ),
    );

    // Debug information
    print('BOOK DETAILS STATUS: ${response.statusCode}');
    print('BOOK DETAILS RESPONSE: ${response.body}');

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);

      print('BOOK DATA: $data');

      if (data['success'] == true) {
        final book = data['book'];

        if (!mounted) return;

        setState(() {
          sellerName = book['seller_name'] ?? 'Unknown Seller';
          sellerUsername = book['seller_username'] ?? '';
          sellerLocation = book['location'] ?? '';
          sellerId = int.tryParse(book['user_id'].toString()) ?? 0;
        });

        if (sellerLocation.isNotEmpty) {
          await loadMap(sellerLocation);
        } else {
          if (mounted) {
            setState(() {
              isLoadingLocation = false;
              locationError = 'Seller location not provided.';
            });
          }
        }
      } else {
        if (mounted) {
          setState(() {
            isLoadingLocation = false;
            locationError = 'Book data not found.';
          });
        }
      }
    } else {
      if (mounted) {
        setState(() {
          isLoadingLocation = false;
          locationError = 'Could not load seller location.';
        });
      }
    }
  } catch (e) {
    print('Location loading error: $e');

    if (mounted) {
      setState(() {
        isLoadingLocation = false;
        locationError = 'Failed to load location.';
      });
    }
  }
}

// Convert Location into Map
Future<void> loadMap(String location) async {
  try {
    final url = Uri.https(
      'nominatim.openstreetmap.org',
      '/search',
      {
        'q': location,
        'format': 'jsonv2',
        'limit': '1',
      },
    );

    final response = await http.get(
      url,
      headers: {
        'User-Agent': 'BookLoopFlutter/1.0',
      },
    );

    final results = jsonDecode(response.body);

    if (results.isNotEmpty) {
      final latitude = double.parse(results[0]['lat']);
      final longitude = double.parse(results[0]['lon']);

      final west = longitude - 0.01;
      final east = longitude + 0.01;
      final south = latitude - 0.01;
      final north = latitude + 0.01;

      final mapUrl =
          'https://www.openstreetmap.org/export/embed.html'
          '?bbox=$west%2C$south%2C$east%2C$north'
          '&layer=mapnik'
          '&marker=$latitude%2C$longitude';

      final controller = WebViewController()
        ..setJavaScriptMode(JavaScriptMode.unrestricted)
        ..loadRequest(Uri.parse(mapUrl));

      if (mounted) {
        setState(() {
          mapController = controller;
          isLoadingLocation = false;
        });
      }
    } else {
      if (mounted) {
        setState(() {
          isLoadingLocation = false;
          locationError = 'Location not found on map.';
        });
      }
    }
  } catch (e) {
    print('Map loading error: $e');

    if (mounted) {
      setState(() {
        isLoadingLocation = false;
        locationError = 'Could not load map.';
      });
    }
  }
}
@override
Widget build(BuildContext context) {
return Scaffold(
appBar: AppBar(
title: const Text('Book Details'),
actions: [
IconButton(
onPressed: () {
setState(() {
isFavourite = !isFavourite;
});


          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                isFavourite
                    ? 'Added to Favourite'
                    : 'Removed from Favourite',
              ),
            ),
          );
        },
        icon: Icon(
          isFavourite ? Icons.favorite : Icons.favorite_border,
          color: isFavourite ? Colors.red : null,
        ),
      ),
    ],
  ),
  body: SingleChildScrollView(
    padding: const EdgeInsets.all(16),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // ---------------- BOOK IMAGE ----------------
        
// ---------------- BOOK IMAGE WITH HERO ANIMATION ----------------
const SizedBox(height: 20),
Hero(
  tag: widget.heroTag,
  child: Container(
    height: 250,
    width: double.infinity,
    decoration: BoxDecoration(
      color: Colors.grey.shade200,
      borderRadius: BorderRadius.circular(15),
    ),
    child: ClipRRect(
      borderRadius: BorderRadius.circular(15),
      child: widget.imageUrl.isEmpty
          ? const Icon(Icons.menu_book, size: 100)
          : Image.network(
              widget.imageUrl.startsWith('http')
                  ? widget.imageUrl
                  : '${ApiConfig.baseUrl}${widget.imageUrl}',
              fit: BoxFit.contain,
              errorBuilder: (context, error, stackTrace) {
                return const Icon(Icons.broken_image, size: 100);
              },
            ),
    ),
  ),
),
        const SizedBox(height: 20),

        // ---------------- BOOK TITLE ----------------
        Text(
          widget.title,
          style: const TextStyle(
            fontSize: 26,
            fontWeight: FontWeight.bold,
          ),
        ),

        const SizedBox(height: 10),

        // ---------------- AUTHOR ----------------
        Text(
          'Author: ${widget.author}',
          style: const TextStyle(fontSize: 16),
        ),

        const SizedBox(height: 15),

        // ---------------- RATING ----------------
        Row(
  children: [
    const Icon(
      Icons.star,
      color: Colors.amber,
    ),
    const SizedBox(width: 5),

    if (isLoadingRating)
      const Text(
        'Loading...',
        style: TextStyle(fontSize: 16),
      )
    else ...[
      Text(
        averageRating.toStringAsFixed(1),
        style: const TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.bold,
        ),
      ),
      const SizedBox(width: 6),
      Text(
        '($totalReviews reviews)',
        style: const TextStyle(
          fontSize: 14,
          color: Colors.grey,
        ),
      ),
    ],
  ],
),

        const SizedBox(height: 15),

        // ---------------- PRICE ----------------
        Text(
          widget.price,
          style: const TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.bold,
          ),
        ),

        const SizedBox(height: 20),

        // ---------------- CATEGORY ----------------
        Text(
          'Category: ${widget.category}',
          style: const TextStyle(fontSize: 16),
        ),

        const SizedBox(height: 20),

        // ---------------- DESCRIPTION ----------------
        const Text(
          'Description',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),

        const SizedBox(height: 8),

        Text(
          widget.description.isEmpty
              ? 'No description available.'
              : widget.description,
          style: const TextStyle(fontSize: 15),
        ),

        const SizedBox(height: 25),

        // ---------------- SELLER ----------------
        const Text(
          'Seller Information',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),

        const SizedBox(height: 10),

        ListTile(
  contentPadding: EdgeInsets.zero,
  leading: const CircleAvatar(
    child: Icon(Icons.person),
  ),
  title: Text(
    sellerName,
    style: const TextStyle(
      fontWeight: FontWeight.bold,
      fontSize: 16,
    ),
  ),
  subtitle: Text(
    sellerUsername.isEmpty
        ? 'BookLoop Seller'
        : '@$sellerUsername',
  ),
),

        const SizedBox(height: 25),
// ---------------- SELLER LOCATION ----------------

const Text(
  'Seller Location',
  style: TextStyle(
    fontSize: 20,
    fontWeight: FontWeight.bold,
  ),
),

const SizedBox(height: 10),

Row(
  children: [
    const Icon(
      Icons.location_on,
      color: Colors.red,
    ),
    const SizedBox(width: 8),
    Expanded(
      child: Text(
        sellerLocation.isEmpty
            ? 'Loading location...'
            : sellerLocation,
        style: const TextStyle(fontSize: 15),
      ),
    ),
  ],
),

const SizedBox(height: 12),

if (isLoadingLocation)
  const Center(
    child: CircularProgressIndicator(),
  )
else if (locationError.isNotEmpty)
  Text(
    locationError,
    style: const TextStyle(color: Colors.red),
  )
else if (mapController != null)
  SizedBox(
    height: 250,
    width: double.infinity,
    child: ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: WebViewWidget(
        controller: mapController!,
      ),
    ),
  ),

const SizedBox(height: 25),
        // ---------------- BUY & EXCHANGE ----------------
        Row(
          children: [
            // BUY BUTTON
            Expanded(
              child: ElevatedButton(
                onPressed: () {
                  showDialog(
                    context: context,
                    builder: (dialogContext) {
                      return AlertDialog(
                        title: const Text('Buy Book'),
                        content: Text(
                          'Do you want to request this book?\n\n'
                          'Book: ${widget.title}\n'
                          'Price: ${widget.price}',
                        ),
                        actions: [
                          TextButton(
                            onPressed: () {
                              Navigator.pop(dialogContext);
                            },
                            child: const Text('Cancel'),
                          ),
                          
                            ElevatedButton(
  onPressed: () async {
    try {
      if (sellerId == 0) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Seller information is loading. Please try again.'),
          ),
        );
        return;
      }

      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('auth_token');

      if (token == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Please login first.')),
        );
        return;
      }

      final response = await http.post(
        Uri.parse('${ApiConfig.baseUrl}/api/buy-requests'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode({
          'book_id': widget.bookId,
          'book_title': widget.title,
          'book_price': widget.price,
          'seller_id': sellerId,
        }),
      );

      if (!context.mounted) return;

      if (response.statusCode == 201) {
        Navigator.pop(dialogContext);

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Buy request saved successfully!'),
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to save request: ${response.body}'),
          ),
        );
      }
    } catch (e) {
      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Connection error: $e'),
        ),
      );
    }
  },
  child: const Text('Confirm'),
),
  
                        ],
                      );
                    },
                  );
                },
                child: const Text('Buy'),
              ),
            ),

            const SizedBox(width: 10),

            // EXCHANGE BUTTON
            // EXCHANGE BUTTON
Expanded(
  child: OutlinedButton(
    onPressed: () async {
      final DateTime? selectedDate = await showDatePicker(
        context: context,
        initialDate: DateTime.now().add(const Duration(days: 1)),
        firstDate: DateTime.now(),
        lastDate: DateTime.now().add(const Duration(days: 365)),
      );

      if (selectedDate == null) return;

      if (!context.mounted) return;

      showDialog(
        context: context,
        builder: (dialogContext) {
          return AlertDialog(
            title: const Text('Exchange Book'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Do you want to request an exchange for this book?\n\n'
                  'Book: ${widget.title}',
                ),
                const SizedBox(height: 15),
                Text(
                  'Exchange Date: ${selectedDate.day}/'
                  '${selectedDate.month}/${selectedDate.year}',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () {
                  Navigator.pop(dialogContext);
                },
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                onPressed: () async {
                  try {
                    final prefs =
                        await SharedPreferences.getInstance();
                    final token = prefs.getString('auth_token');

                    if (token == null) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Please login first.'),
                        ),
                      );
                      return;
                    }

                    final response = await http.post(
                      Uri.parse(
                        '${ApiConfig.baseUrl}/api/exchange-requests',
                      ),
                      headers: {
                        'Content-Type': 'application/json',
                        'Authorization': 'Bearer $token',
                      },
                      body: jsonEncode({
                        'book_id': widget.bookId,
                        'exchange_date':
                            '${selectedDate.year}-${selectedDate.month.toString().padLeft(2, '0')}-${selectedDate.day.toString().padLeft(2, '0')}',
                      }),
                    );

                    if (!context.mounted) return;

                    if (response.statusCode == 201) {
                      Navigator.pop(dialogContext);

                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text(
                            'Exchange request saved successfully!',
                          ),
                        ),
                      );
                    } else {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            'Failed to save exchange request: ${response.body}',
                          ),
                        ),
                      );
                    }
                  } catch (e) {
                    if (!context.mounted) return;

                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('Connection error: $e'),
                      ),
                    );
                  }
                },
                child: const Text('Confirm'),
              ),
            ],
          );
        },
      );
    },
    child: const Text('Exchange'),
  ),
),
        
          ],
        ),

        const SizedBox(height: 12),

        // ---------------- CONTACT SELLER ----------------
       // ---------------- CONTACT SELLER ----------------
SizedBox(
  width: double.infinity,
  height: 50,
  child: ElevatedButton.icon(
    onPressed: () async {
      String typedMessage = '';

      final String? message = await showDialog<String>(
        context: context,
        builder: (dialogContext) {
          return AlertDialog(
            title: const Text('Contact Seller'),
            content: TextField(
              maxLines: 4,
              onChanged: (value) {
                typedMessage = value;
              },
              decoration: const InputDecoration(
                hintText: 'Write your message here...',
                border: OutlineInputBorder(),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () {
                  Navigator.pop(dialogContext);
                },
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                onPressed: () {
                  Navigator.pop(dialogContext, typedMessage);
                },
                child: const Text('Send'),
              ),
            ],
          );
        },
      );

      if (message == null || message.trim().isEmpty) {
        return;
      }

      try {
        final prefs = await SharedPreferences.getInstance();
        final token = prefs.getString('auth_token');

        if (token == null) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Please login first.'),
            ),
          );
          return;
        }

        final response = await http.post(
          Uri.parse(
            '${ApiConfig.baseUrl}/api/contact-messages',
          ),
          headers: {
            'Content-Type': 'application/json',
            'Authorization': 'Bearer $token',
          },
          body: jsonEncode({
            'book_id': widget.bookId,
            'message': message.trim(),
          }),
        );

        if (!context.mounted) return;

        if (response.statusCode == 201) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Message sent successfully!'),
            ),
          );
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'Failed to send message: ${response.body}',
              ),
            ),
          );
        }
      } catch (e) {
        if (!context.mounted) return;

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Connection error: $e'),
          ),
        );
      }
    },
    icon: const Icon(Icons.chat),
    label: const Text('Contact Seller'),
  ),
),

        const SizedBox(height: 25),

        // ---------------- FAVOURITE MESSAGE ----------------
        if (isFavourite)
          const Center(
            child: Text(
              '❤️ Added to Favourite',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
      ],
    ),
  ),
);


}
}
