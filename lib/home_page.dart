import 'package:flutter/material.dart';
import 'api_config.dart';
import 'profile_page.dart';
import 'readers_corner_page.dart';
import 'add_book_page.dart';
import 'book_details_page.dart';
import 'favourite_page.dart';
import 'messages_page.dart';
import 'watch_video_page.dart';
import 'favourite_data.dart';
import 'dart:async';
import 'services/graphql_service.dart';
import 'theme/app_colors.dart';
import 'ai_recommendation_page.dart';
import 'package:socket_io_client/socket_io_client.dart' as IO;
import 'package:shared_preferences/shared_preferences.dart';
import 'notifications_page.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:bookloop/login_page.dart';
import 'package:bookloop/socket_service.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}


    
Widget _drawerMenuItem({
  required IconData icon,
  required String title,
  required String subtitle,
  required VoidCallback onTap,
}) {
  return Container(
    margin: const EdgeInsets.fromLTRB(18, 5, 18, 7),
    child: Material(
      color: const Color(0xFFEAF7F4),
      borderRadius: BorderRadius.circular(24),
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 20,
          vertical: 10,
        ),
        leading: Icon(
          icon,
          color: const Color(0xFF087663),
          size: 38,
        ),
        title: Text(
          title,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            color: Color(0xFF10152F),
          ),
        ),
        subtitle: Text(
          subtitle,
          style: const TextStyle(
            fontSize: 13,
            color: Color(0xFF647078),
          ),
        ),
        trailing: const Icon(
          Icons.chevron_right_rounded,
          color: Color(0xFF77838B),
          size: 27,
        ),
        onTap: onTap,
      ),
    ),
  );
}

class _HomePageState extends State<HomePage> {
  IO.Socket? notificationSocket;
int unreadNotificationCount = 0;
Future<void> fetchUnreadNotificationCount() async {
  try {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('auth_token');

    if (token == null) return;

    final response = await http.get(
      Uri.parse('${ApiConfig.baseUrl}/api/notifications/unread-count'),
      headers: {
        'Authorization': 'Bearer $token',
      },
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);

      if (mounted) {
        setState(() {
          unreadNotificationCount = int.tryParse(
                (data['unreadCount'] ?? data['count'] ?? 0).toString(),
              ) ??
              0;
        });
      }
    }
  } catch (e) {
    debugPrint('Unread count error: $e');
  }
}
  String searchText = '';
  String selectedCategory = 'All';
  int selectedIndex = 0;

  List<dynamic> books = [];
  Map<int, String> bookRatings = {};


  int currentPage = 1;
  int booksPerPage = 5;

  Timer? searchDebounce;
  bool isLoading = false;
  // FEATURED BOOKS ANIMATION
final PageController featuredPageController =
    PageController(viewportFraction: 0.58);

Timer? featuredAutoSlide;

int currentFeaturedIndex = 0;
int featuredBookCount = 0;
// ================= NOTIFICATION SOCKET =================

Future<void> _connectNotificationSocket() async {
  final prefs = await SharedPreferences.getInstance();
  final token = prefs.getString('auth_token');

  if (token == null || token.isEmpty) {
    debugPrint('Notification socket: Token not found.');
    return;
  }

  notificationSocket = IO.io(
    ApiConfig.baseUrl,
    IO.OptionBuilder()
        .setTransports(['websocket'])
        .setAuth({'token': token})
        .setQuery({'token': token})
        .disableAutoConnect()
        .build(),
  );

  notificationSocket!.connect();

  notificationSocket!.onConnect((_) {
    debugPrint('Notification socket connected!');
  });

  notificationSocket!.onConnectError((error) {
    debugPrint('Notification socket error: $error');
  });

  notificationSocket!.on('newNotification', (data) {
    if (!mounted) return;

    setState(() {
      unreadNotificationCount++;
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(data['title'] ?? 'New Notification'),
      ),
    );
  });
}
  @override
  void initState() {
    super.initState();

    loadFavouriteBooks().then((_) {
      if (mounted) {
        setState(() {});
      }
    });
    featuredAutoSlide = Timer.periodic(
  const Duration(seconds: 3),
  (timer) {
    if (!mounted ||
        !featuredPageController.hasClients) {
      return;
    }

    final int totalBooks = featuredBookCount;

    if (totalBooks <= 1) return;

    final int currentPage =
        featuredPageController.page?.round() ?? 0;

    final int nextIndex = (currentPage + 1) % totalBooks;

    featuredPageController.animateToPage(
      nextIndex,
      duration: const Duration(milliseconds: 700),
      curve: Curves.easeInOutCubic,
    );
  },
);

    fetchBooks();
    _connectNotificationSocket();
    fetchUnreadNotificationCount();
  }

  Future<void> fetchBooks() async {
  if (!mounted) return;

  setState(() {
    isLoading = true;
  });

  try {
    final result = await GraphQLService.getBooks(
      page: currentPage,
      limit: booksPerPage,
      search: searchText.trim(),
    );

    debugPrint('========== GRAPHQL DEBUG ==========');
    debugPrint('ERROR: ${result.exception}');
    debugPrint('DATA: ${result.data}');

    if (result.hasException) {
      debugPrint('BOOK LOADING FAILED');
      return;
    }

    final data = result.data?['books'];
    final fetchedBooks = data?['books'];

    if (!mounted) return;

    setState(() {
      books = fetchedBooks is List ? fetchedBooks : [];
    });
    await fetchBookRatings(books);

    debugPrint('TOTAL BOOKS: ${books.length}');
    debugPrint('===================================');

  } catch (e) {
    debugPrint('BOOK LOADING ERROR: $e');
  } finally {
    if (mounted) {
      setState(() {
        isLoading = false;
      });
    }
  }
}
Future<void> fetchBookRatings(List<dynamic> bookList) async {
  final entries = await Future.wait(
    bookList.map((book) async {
      final int bookId = int.parse(book['id'].toString());

      try {
        final response = await http.get(
          Uri.parse(
            '${ApiConfig.baseUrl}/api/books/$bookId/rating',
          ),
        );

        if (response.statusCode == 200) {
          final data = jsonDecode(response.body);

          if (data['success'] == true) {
            final rating =
                double.tryParse(
                  data['average_rating'].toString(),
                ) ?? 0.0;

            return MapEntry(
              bookId,
              '★ ${rating.toStringAsFixed(1)}',
            );
          }
        }
      } catch (e) {
        debugPrint('Book rating error: $e');
      }

      return MapEntry(bookId, '★ 0.0');
    }),
  );

  if (!mounted) return;

  setState(() {
    bookRatings = Map.fromEntries(entries);
  });
}

  void nextPage() {
    setState(() {
      currentPage++;
    });

    fetchBooks();
  }

  void previousPage() {
    if (currentPage > 1) {
      setState(() {
        currentPage--;
      });

      fetchBooks();
    }
  }

  String? getImageUrl(dynamic imagePath) {
    if (imagePath == null ||
        imagePath.toString().trim().isEmpty) {
      return null;
    }

    final path = imagePath.toString().trim();

    if (path.startsWith('http://') ||
        path.startsWith('https://')) {
      return path;
    }

    final baseUrl = ApiConfig.baseUrl.replaceFirst(
      RegExp(r'/$'),
      '',
    );

    return path.startsWith('/')
        ? '$baseUrl$path'
        : '$baseUrl/$path';
  }

  Widget bookImage(
    String? imageUrl, {
    required double height,
    required double width,
    required int bookId,
    required String heroTag,
  }) {
    return Hero(
      tag: heroTag,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: imageUrl == null
            ? Container(
                height: height,
                width: width,
                color: AppColors.background,
                child: const Icon(
                  Icons.menu_book_rounded,
                  size: 40,
                  color: AppColors.primary,
                ),
              )
            : Image.network(
                imageUrl,
                height: height,
                width: width,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) {
                  return Container(
                    height: height,
                    width: width,
                    color: AppColors.background,
                    child: const Icon(
                      Icons.broken_image_outlined,
                      size: 35,
                      color: AppColors.textSecondary,
                    ),
                  );
                },
              ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final List<dynamic> filteredBooks = books.where((book) {
      final String category =
          (book['category'] ?? '').toString().trim().toLowerCase();

      final List<String> regularCategories = [
        'academic',
        'story',
        'islamic',
        'poetry',
        'novels',
        'biography',
      ];

      final bool matchesCategory = selectedCategory == 'All'
          ? true
          : selectedCategory == 'More'
              ? category.isNotEmpty &&
                  !regularCategories.contains(category)
              : category == selectedCategory.toLowerCase();

      return matchesCategory;
    }).toList();
    // FEATURED BOOK COUNT
if (featuredBookCount != filteredBooks.length) {
  featuredBookCount = filteredBooks.length;
  currentFeaturedIndex = 0;
  

  WidgetsBinding.instance.addPostFrameCallback((_) {
    if (mounted && featuredPageController.hasClients) {
      featuredPageController.jumpToPage(0);
    }
  });
}

    return Scaffold(
      backgroundColor: AppColors.background,

      // ---------------- APP BAR ----------------
     
appBar: AppBar(
  backgroundColor: const Color(0xFF006B5B),
  elevation: 0,
  automaticallyImplyLeading: false,
  titleSpacing: 16,
  title: Row(
    children: [
      Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.15),
          borderRadius: BorderRadius.circular(12),
        ),
        child: const Icon(
          Icons.menu_book_rounded,
          color: AppColors.accent,
          size: 30,
        ),
      ),
      const SizedBox(width: 12),
      const Text(
        'BookLoop',
        style: TextStyle(
          color: Colors.white,
          fontSize: 23,
          fontWeight: FontWeight.bold,
        ),
      ),
    ],
  ),
  actions: [
    IconButton(
  icon: Stack(
    clipBehavior: Clip.none,
    children: [
      const Icon(
        Icons.notifications_none_rounded,
        color: Colors.white,
        size: 29,
      ),
      if (unreadNotificationCount > 0)
        Positioned(
          right: -6,
          top: -5,
          child: Container(
            padding: const EdgeInsets.all(4),
            decoration: const BoxDecoration(
              color: Colors.red,
              shape: BoxShape.circle,
            ),
            constraints: const BoxConstraints(
              minWidth: 18,
              minHeight: 18,
            ),
            child: Text(
              unreadNotificationCount > 99
                  ? '99+'
                  : '$unreadNotificationCount',
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 10,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ),
    ],
  ),
  onPressed: () async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const NotificationsPage(),
      ),
    );

    fetchUnreadNotificationCount();
  },
),
    Builder(
      builder: (context) => IconButton(
        icon: const Icon(
          Icons.menu_rounded,
          color: Colors.white,
          size: 32,
        ),
        onPressed: () {
          Scaffold.of(context).openEndDrawer();
        },
      ),
    ),
    const SizedBox(width: 8),
  ],
),

     
endDrawer: Drawer(
  backgroundColor: Colors.white,
  width: MediaQuery.of(context).size.width * 0.78,
  child: SafeArea(
    child: SingleChildScrollView(
      child: Column(
        children: [
          // HEADER
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(20, 15, 20, 25),
            child: Column(
              children: [
                Align(
                  alignment: Alignment.topRight,
                  child: IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(
                      Icons.close_rounded,
                      color: Color(0xFF075F52),
                      size: 32,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [
                        Color(0xFF006B5B),
                        Color(0xFF168477),
                      ],
                    ),
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: const Icon(
                    Icons.menu_book_rounded,
                    color: Color(0xFFFFC857),
                    size: 55,
                  ),
                ),
                const SizedBox(height: 12),
                const Text(
                  'BookLoop',
                  style: TextStyle(
                    color: Color(0xFF064F45),
                    fontSize: 27,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 5),
                const Text(
                  'Buy • Sell • Exchange Books',
                  style: TextStyle(
                    color: Color(0xFF167467),
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 15),
                const Divider(color: Color(0xFFDCE9E6)),
              ],
            ),
          ),

          // MY FAVOURITES
          _drawerMenuItem(
            icon: Icons.favorite_border_rounded,
            title: 'My Favourites',
            subtitle: 'Your favourite books',
            onTap: () {
              Navigator.pop(context);
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const FavouritePage(),
                ),
              );
            },
          ),

          // WATCH VIDEOS
          _drawerMenuItem(
            icon: Icons.play_arrow_rounded,
            title: 'Watch Videos',
            subtitle: 'Book-related videos',
            onTap: () {
              Navigator.pop(context);
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const WatchVideoPage(),
                ),
              );
            },
          ),

          // SETTINGS
          _drawerMenuItem(
            icon: Icons.settings_outlined,
            title: 'Settings',
            subtitle: 'App preferences',
            onTap: () {
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Settings coming soon')),
              );
            },
          ),

          // HELP & SUPPORT
          _drawerMenuItem(
            icon: Icons.help_outline_rounded,
            title: 'Help & Support',
            subtitle: 'Get help and support',
            onTap: () {
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Help & Support coming soon')),
              );
            },
          ),

          // ABOUT
          _drawerMenuItem(
            icon: Icons.info_outline_rounded,
            title: 'About BookLoop',
            subtitle: 'Learn more about us',
            onTap: () {
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('About BookLoop coming soon')),
              );
            },
          ),

          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 25, vertical: 12),
            child: Divider(color: Color(0xFFDCE9E6)),
          ),

          // LOGOUT
ListTile(
  contentPadding: const EdgeInsets.symmetric(
    horizontal: 35,
    vertical: 5,
  ),
  leading: const Icon(
    Icons.logout_rounded,
    color: Color(0xFF087663),
    size: 34,
  ),
  title: const Text(
    'Logout',
    style: TextStyle(
      fontSize: 17,
      fontWeight: FontWeight.w600,
      color: Color(0xFF10152F),
    ),
  ),
  subtitle: const Text('Sign out from your account'),
  onTap: () async {
    Navigator.pop(context);

    final prefs = await SharedPreferences.getInstance();

    await prefs.remove('auth_token');
    await prefs.remove('user_email');
    await prefs.remove('user_name');
    await prefs.remove('user_id');

    SocketService().disconnect();

    if (!context.mounted) return;

    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(
        builder: (context) => LoginPage(),
      ),
      (route) => false,
    );
  },
),

const SizedBox(height: 25),

          // DECORATIVE BOOKS
          const Icon(
            Icons.auto_stories_rounded,
            size: 100,
            color: Color(0xFF168477),
          ),
          const SizedBox(height: 8),
          const Text(
            'Happy Reading! ♡',
            style: TextStyle(
              fontSize: 27,
              fontStyle: FontStyle.italic,
              color: Color(0xFF087663),
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 35),
        ],
      ),
    ),
  ),
),


      // ---------------- HOME BODY ----------------

      body: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),

        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [

            // WELCOME BANNER

            Container(
              width: double.infinity,
              margin: const EdgeInsets.fromLTRB(16, 18, 16, 22),

              padding: const EdgeInsets.all(23),

              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [
                    Color(0xFF033D36),
                    Color(0xFF168477),
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),

                borderRadius: BorderRadius.circular(22),

                boxShadow: [
                  BoxShadow(
                    color: AppColors.primary.withOpacity(0.22),
                    blurRadius: 15,
                    offset: const Offset(0, 7),
                  ),
                ],
              ),

              child: Stack(
                children: [
                  Positioned(
                    right: -15,
                    top: -20,
                    child: Icon(
                      Icons.auto_stories_rounded,
                      size: 130,
                      color: Colors.white.withOpacity(0.08),
                    ),
                  ),

                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),

                        decoration: BoxDecoration(
                          color: AppColors.accent.withOpacity(0.18),
                          borderRadius: BorderRadius.circular(20),
                        ),

                        child: const Text(
                          'YOUR BOOK COMMUNITY',
                          style: TextStyle(
                            color: AppColors.accentLight,
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 1.2,
                          ),
                        ),
                      ),

                      const SizedBox(height: 17),

                      const Text(
                        'Find Your Next\nFavourite Book',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 27,
                          fontWeight: FontWeight.bold,
                          height: 1.25,
                        ),
                      ),

                      const SizedBox(height: 10),

                      Text(
                        'Discover, buy, sell and exchange books.',
                        style: TextStyle(
                          color: Colors.white.withOpacity(0.8),
                          fontSize: 13,
                        ),
                      ),

                      const SizedBox(height: 18),

                      Row(
                        children: [
                          const Icon(
                            Icons.auto_awesome,
                            color: AppColors.accent,
                            size: 17,
                          ),

                          const SizedBox(width: 7),

                          const Text(
                            'A new story is waiting for you!',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
            ),

            // SEARCH BAR

            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),

              child: Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),

                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.04),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),

                child: TextField(
                  onChanged: (value) {
                    setState(() {
                      searchText = value;
                      currentPage = 1;
                    });

                    searchDebounce?.cancel();

                    searchDebounce = Timer(
                      const Duration(milliseconds: 400),
                      () {
                        fetchBooks();
                      },
                    );
                  },

                  decoration: InputDecoration(
                    hintText: 'Search books, authors...',
                    hintStyle: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 14,
                    ),

                    prefixIcon: const Icon(
                      Icons.search_rounded,
                      color: AppColors.primary,
                      size: 25,
                    ),

                    suffixIcon: const Icon(
                      Icons.tune_rounded,
                      color: AppColors.accent,
                    ),

                    filled: true,
                    fillColor: Colors.white,

                    contentPadding: const EdgeInsets.symmetric(
                      vertical: 17,
                    ),

                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: BorderSide.none,
                    ),

                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: const BorderSide(
                        color: Color(0xFFE5EAF2),
                      ),
                    ),

                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: const BorderSide(
                        color: AppColors.primary,
                        width: 1.5,
                      ),
                    ),
                  ),
                ),
              ),
            ),

            const SizedBox(height: 15),

            // CATEGORIES

            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18),

              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Explore Categories',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: AppColors.primaryDark,
                    ),
                  ),

                  Icon(
                    Icons.category_outlined,
                    color: AppColors.accent,
                    size: 23,
                  ),
                ],
              ),
            ),

            const SizedBox(height: 24),

            SizedBox(
              height: 43,

              child: ListView(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                scrollDirection: Axis.horizontal,

                children: [
                  _categoryChip('All'),
                  _categoryChip('Academic'),
                  _categoryChip('Story'),
                  _categoryChip('Islamic'),
                  _categoryChip('Poetry'),
                  _categoryChip('Novels'),
                  _categoryChip('Biography'),
                  _categoryChip('More'),
                ],
              ),
            ),



// ---------------- AI PICKS SECTION ----------------

Container(
  width: double.infinity,
  margin: const EdgeInsets.symmetric(horizontal: 16),
  padding: const EdgeInsets.all(18),

  decoration: BoxDecoration(
    gradient: const LinearGradient(
      colors: [
        Color(0xFFD5F0E8),
        Color(0xFFEAF8F2),
      ],
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
    ),
    borderRadius: BorderRadius.circular(24),
    border: Border.all(
      color: const Color(0xFFB9E2D5),
    ),
    boxShadow: [
      BoxShadow(
        color: const Color(0xFF087663).withOpacity(0.08),
        blurRadius: 14,
        offset: const Offset(0, 5),
      ),
    ],
  ),

  child: Row(
    children: [

      // PANDA CHARACTER
      SizedBox(
        width: 105,
        height: 125,
        child: Stack(
          alignment: Alignment.center,
          children: [

            // Panda ears
            Positioned(
              top: 12,
              left: 18,
              child: _pandaEar(),
            ),
            Positioned(
              top: 12,
              right: 18,
              child: _pandaEar(),
            ),

            // Panda head
            Positioned(
              top: 22,
              child: Container(
                width: 75,
                height: 67,
                decoration: BoxDecoration(
                  color: const Color(0xFFFFFEFA),
                  borderRadius: BorderRadius.circular(30),
                  border: Border.all(
                    color: const Color(0xFFE0EAE4),
                    width: 1.5,
                  ),
                ),
                child: Stack(
                  alignment: Alignment.center,
                  children: [

                    // Left eye
                    Positioned(
                      left: 12,
                      top: 19,
                      child: Transform.rotate(
                        angle: -0.25,
                        child: Container(
                          width: 19,
                          height: 25,
                          decoration: BoxDecoration(
                            color: const Color(0xFF303C38),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Center(
                            child: CircleAvatar(
                              radius: 4,
                              backgroundColor: Colors.white,
                            ),
                          ),
                        ),
                      ),
                    ),

                    // Right eye
                    Positioned(
                      right: 12,
                      top: 19,
                      child: Transform.rotate(
                        angle: 0.25,
                        child: Container(
                          width: 19,
                          height: 25,
                          decoration: BoxDecoration(
                            color: const Color(0xFF303C38),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Center(
                            child: CircleAvatar(
                              radius: 4,
                              backgroundColor: Colors.white,
                            ),
                          ),
                        ),
                      ),
                    ),

                    // Nose
                    Positioned(
                      top: 43,
                      child: Container(
                        width: 9,
                        height: 6,
                        decoration: BoxDecoration(
                          color: const Color(0xFF303C38),
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                    ),

                    // Smile
                    Positioned(
                      top: 49,
                      child: Container(
                        width: 12,
                        height: 5,
                        decoration: const BoxDecoration(
                          border: Border(
                            bottom: BorderSide(
                              color: Color(0xFF303C38),
                              width: 1.5,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Panda body
            Positioned(
              bottom: 13,
              child: Container(
                width: 62,
                height: 42,
                decoration: BoxDecoration(
                  color: const Color(0xFFFFFEFA),
                  borderRadius: BorderRadius.circular(23),
                  border: Border.all(
                    color: const Color(0xFFE0EAE4),
                  ),
                ),
              ),
            ),

            // Left arm
            Positioned(
              bottom: 25,
              left: 12,
              child: Transform.rotate(
                angle: -0.5,
                child: Container(
                  width: 17,
                  height: 29,
                  decoration: BoxDecoration(
                    color: const Color(0xFF303C38),
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ),

            // Right arm
            Positioned(
              bottom: 25,
              right: 12,
              child: Transform.rotate(
                angle: 0.5,
                child: Container(
                  width: 17,
                  height: 29,
                  decoration: BoxDecoration(
                    color: const Color(0xFF303C38),
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ),

            // Open book
            Positioned(
              bottom: 8,
              child: Container(
                width: 65,
                height: 24,
                decoration: BoxDecoration(
                  color: const Color(0xFFFFE9AE),
                  borderRadius: BorderRadius.circular(5),
                  border: Border.all(
                    color: const Color(0xFFD8B96E),
                  ),
                ),
                child: const Icon(
                  Icons.menu_book_rounded,
                  color: Color(0xFF087663),
                  size: 24,
                ),
              ),
            ),

            // Sparkle
            const Positioned(
              top: 10,
              right: 5,
              child: Icon(
                Icons.auto_awesome,
                color: Color(0xFFE6B84F),
                size: 17,
              ),
            ),
          ],
        ),
      ),

      const SizedBox(width: 14),

      // TEXT AND BUTTON
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [

            const Text(
              'AI Picks for You ✨',
              style: TextStyle(
                color: Color(0xFF075F52),
                fontSize: 17,
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 8),

            const Text(
              'Personalized book recommendations just for you!',
              style: TextStyle(
                color: Color(0xFF52766C),
                fontSize: 11,
                height: 1.5,
              ),
            ),

            const SizedBox(height: 13),

            SizedBox(
              height: 36,
              child: ElevatedButton(
                
                onPressed: () {
  Navigator.push(
    context,
    MaterialPageRoute(
      builder: (context) => const AiRecommendationPage(),
    ),
  );
},
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF075F52),
                  foregroundColor: Colors.white,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: const Text(
                  'Get Recommendations →',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    ],
  ),
),

const SizedBox(height: 15),



            

            // FEATURED BOOKS TITLE

            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18),

              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Featured Books',
                        style: TextStyle(
                          fontSize: 21,
                          fontWeight: FontWeight.bold,
                          color: AppColors.primaryDark,
                        ),
                      ),

                      SizedBox(height: 4),

                      Text(
                        'Books you might love',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),

                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: AppColors.accent.withOpacity(0.13),
                      borderRadius: BorderRadius.circular(10),
                    ),

                    child: const Icon(
                      Icons.auto_awesome,
                      color: AppColors.accent,
                      size: 20,
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 16),

            // FEATURED BOOK CARDS
            SizedBox(
  height: 265,
  child: isLoading
      ? const Center(
          child: CircularProgressIndicator(
            color: AppColors.primary,
          ),
        )
      : filteredBooks.isEmpty
          ? const Center(
              child: Text(
                'No books found',
                style: TextStyle(
                  color: AppColors.textSecondary,
                ),
              ),
            )
          : Column(
              children: [
                Expanded(
                  child: PageView.builder(
                    controller: featuredPageController,
                    itemCount: filteredBooks.length,
                    onPageChanged: (index) {
                      setState(() {
                        currentFeaturedIndex = index;
                      });
                    },
                    itemBuilder: (context, index) {
                      final book = filteredBooks[index];

                      return AnimatedBuilder(
                        animation: featuredPageController,
                        builder: (context, child) {
                          double page =
                              currentFeaturedIndex.toDouble();

                          if (featuredPageController.hasClients &&
                              featuredPageController
                                  .position.haveDimensions) {
                            page = featuredPageController.page ??
                                currentFeaturedIndex.toDouble();
                          }

                          final difference =
                              (page - index).abs();

                          final double scale =
                              (1 - (difference * 0.12))
                                  .clamp(0.88, 1.0)
                                  .toDouble();

                          return Center(
                            child: Transform.scale(
                              scale: scale,
                              child: child,
                            ),
                          );
                        },
                        child: _bookCard(
                          context,
                          int.parse(book['id'].toString()),
                          book['title'] ?? 'No Title',
                          '৳${book['price'] ?? '0'}',
                          bookRatings[int.parse(book['id'].toString())] ?? '★ 0.0',
                          book['author'] ?? 'Unknown Author',
                          book['category'] ?? 'Unknown Category',
                          book['description'] ?? '',
                          getImageUrl(book['image_url']) ?? '',
                        ),
                      );
                    },
                  ),
                ),

                if (filteredBooks.length > 1)
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(
                      filteredBooks.length,
                      (index) => AnimatedContainer(
                        duration:
                            const Duration(milliseconds: 300),
                        margin: const EdgeInsets.symmetric(
                          horizontal: 3,
                        ),
                        width: currentFeaturedIndex == index
                            ? 18
                            : 7,
                        height: 7,
                        decoration: BoxDecoration(
                          color: currentFeaturedIndex == index
                              ? AppColors.primary
                              : AppColors.textSecondary
                                  .withOpacity(0.35),
                          borderRadius:
                              BorderRadius.circular(10),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
),

 

            const SizedBox(height: 30),

            // RECENTLY ADDED TITLE

            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18),

              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Recently Added',
                        style: TextStyle(
                          fontSize: 21,
                          fontWeight: FontWeight.bold,
                          color: AppColors.primaryDark,
                        ),
                      ),

                      SizedBox(height: 4),

                      Text(
                        'Fresh arrivals in our collection',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),

                  const Icon(
                    Icons.access_time_rounded,
                    color: AppColors.accent,
                    size: 23,
                  ),
                ],
              ),
            ),

            const SizedBox(height: 15),

            // RECENT BOOK LIST

            if (isLoading)
              const Center(
                child: CircularProgressIndicator(
                  color: AppColors.primary,
                ),
              )

            else if (filteredBooks.isEmpty)
              const Center(
                child: Padding(
                  padding: EdgeInsets.all(20),
                  child: Text(
                    'No books found',
                    style: TextStyle(
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
              )

            else
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),

                child: Column(
                  children: filteredBooks.map((book) {
                    return _recentBookCard(
                      context,
                      int.parse(book['id'].toString()),
                      book['title'] ?? 'No Title',
                      '৳${book['price'] ?? '0'}',
                      bookRatings[int.parse(book['id'].toString())] ?? '★ 0.0',
                      book['author'] ?? 'Unknown Author',
                      book['category'] ?? 'Unknown Category',
                      book['description'] ?? '',
                      getImageUrl(book['image_url']) ?? '',
                    );
                  }).toList(),
                ),
              ),

            const SizedBox(height: 20),

            // PAGINATION

            Center(
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),

                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                ),

                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      onPressed:
                          currentPage > 1 ? previousPage : null,

                      icon: const Icon(
                        Icons.chevron_left_rounded,
                      ),

                      color: AppColors.primary,
                    ),

                    Text(
                      'Page $currentPage',
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: AppColors.primary,
                      ),
                    ),

                    IconButton(
                      onPressed: books.length == booksPerPage
                          ? nextPage
                          : null,

                      icon: const Icon(
                        Icons.chevron_right_rounded,
                      ),

                      color: AppColors.primary,
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 25),
          ],
        ),
      ),

      // ---------------- BOTTOM NAVIGATION ----------------

      bottomNavigationBar: BottomNavigationBar(
        currentIndex: selectedIndex,

        selectedItemColor: AppColors.primary,
        unselectedItemColor: AppColors.textSecondary,

        backgroundColor: Colors.white,

        type: BottomNavigationBarType.fixed,

        elevation: 12,

        selectedFontSize: 11,
        unselectedFontSize: 10,

        onTap: (index) {
  setState(() {
    selectedIndex = index;
  });

  if (index == 1) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const AddBookPage(),
      ),
    );
  } else if (index == 2) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const MessagesPage(),
      ),
    );
  } else if (index == 3) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const ReadersCornerPage(),
      ),
    );
  } else if (index == 4) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const ProfilePage(),
      ),
    );
  }
},

          items: const [
  BottomNavigationBarItem(
    icon: Icon(Icons.home_rounded),
    label: 'Home',
  ),
  BottomNavigationBarItem(
    icon: Icon(Icons.add_circle_outline_rounded),
    label: 'Sell',
  ),
  BottomNavigationBarItem(
    icon: Icon(Icons.chat_bubble_outline_rounded),
    label: 'Messages',
  ),
  BottomNavigationBarItem(
    icon: Icon(Icons.auto_stories_rounded),
    label: 'Readers',
  ),
  BottomNavigationBarItem(
    icon: Icon(Icons.person_outline_rounded),
    label: 'Profile',
  ),
],       
      ),
    );
  }
    
   

  // ---------------- CATEGORY CHIP ----------------

  Widget _categoryChip(String title) {
    final bool isSelected = selectedCategory == title;

    return Container(
      margin: const EdgeInsets.only(right: 9),

      child: ChoiceChip(
        label: Text(title),

        selected: isSelected,

        showCheckmark: false,

        selectedColor: AppColors.primary,

        backgroundColor: Colors.white,

        labelStyle: TextStyle(
          color: isSelected
              ? Colors.white
              : AppColors.textSecondary,

          fontWeight: FontWeight.w600,
          fontSize: 12,
        ),

        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),

          side: BorderSide(
            color: isSelected
                ? AppColors.primary
                : const Color(0xFFE5EAF2),
          ),
        ),

        onSelected: (selected) {
          setState(() {
            selectedCategory = title;
          });
        },
      ),
    );
  }

  // ---------------- FEATURED BOOK CARD ----------------

  Widget _bookCard(
    BuildContext context,
    int bookId,
    String title,
    String price,
    String rating,
    String author,
    String category,
    String description,
    String imageUrl,
  ) {
    bool isFavourite = favouriteBooks.any(
      (book) => book['title'] == title,
    );

    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,

          PageRouteBuilder(
            transitionDuration: const Duration(milliseconds: 800),
            reverseTransitionDuration: const Duration(milliseconds: 800),

            pageBuilder: (context, animation, secondaryAnimation) {
              return BookDetailsPage(
                bookId: bookId,
                title: title,
                price: price,
                rating: rating,
                author: author,
                category: category,
                description: description,
                imageUrl: imageUrl,
                heroTag: 'featured-book-image-$bookId',
              );
            },
          ),
        );
      },

      child: Container(
        width: 175,

        margin: const EdgeInsets.only(right: 14, bottom: 8),

        padding: const EdgeInsets.all(11),

        decoration: BoxDecoration(
          color: Colors.white,

          borderRadius: BorderRadius.circular(18),

          border: Border.all(
            color: const Color(0xFFE9EDF4),
          ),

          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),

        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,

          children: [
            Stack(
              children: [
                bookImage(
                  imageUrl.isEmpty ? null : imageUrl,

                  height: 125,
                  width: double.infinity,

                  bookId: bookId,

                  heroTag: 'featured-book-image-$bookId',
                ),

                Positioned(
                  top: 7,
                  right: 7,

                  child: Container(
                    padding: const EdgeInsets.all(6),

                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.95),
                      shape: BoxShape.circle,
                    ),

                    child: Icon(
                      Icons.auto_awesome,
                      size: 15,
                      color: AppColors.accent,
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 10),

            Text(
              title,

              maxLines: 1,
              overflow: TextOverflow.ellipsis,

              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: AppColors.primaryDark,
              ),
            ),

            const SizedBox(height: 4),

            Text(
              author,

              maxLines: 1,
              overflow: TextOverflow.ellipsis,

              style: const TextStyle(
                fontSize: 11,
                color: AppColors.textSecondary,
              ),
            ),

            const Spacer(),

            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,

              children: [
                Text(
                  price,

                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: AppColors.primary,
                  ),
                ),

                Row(
                  children: [
                    const Icon(
                      Icons.star_rounded,
                      size: 15,
                      color: AppColors.accent,
                    ),

                    Text(
                      rating.replaceAll('★ ', ''),
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ],
            ),

            const SizedBox(height: 4),

            Row(
              children: [
                Expanded(
                  child: Text(
                    category,

                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,

                    style: const TextStyle(
                      fontSize: 10,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),

                GestureDetector(
                  onTap: () async {
                    setState(() {
                      if (isFavourite) {
                        favouriteBooks.removeWhere(
                          (book) => book['title'] == title,
                        );
                      } else {
                        favouriteBooks.add({
                          'title': title,
                          'price': price,
                          'rating': rating,
                        });
                      }
                    });

                    await saveFavouriteBooks();
                  },

                  child: Icon(
                    isFavourite
                        ? Icons.favorite
                        : Icons.favorite_border,

                    size: 20,

                    color: isFavourite
                        ? Colors.red
                        : AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // ---------------- RECENT BOOK CARD ----------------

  Widget _recentBookCard(
    BuildContext context,
    int bookId,
    String title,
    String price,
    String rating,
    String author,
    String category,
    String description,
    String imageUrl,
  ) {
    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,

          PageRouteBuilder(
            transitionDuration: const Duration(milliseconds: 800),
            reverseTransitionDuration: const Duration(milliseconds: 800),

            pageBuilder: (context, animation, secondaryAnimation) {
              return BookDetailsPage(
                bookId: bookId,
                title: title,
                price: price,
                rating: rating,
                author: author,
                category: category,
                description: description,
                imageUrl: imageUrl,
                heroTag: 'recent-book-image-$bookId',
              );
            },
          ),
        );
      },

      child: Container(
        margin: const EdgeInsets.only(bottom: 13),

        padding: const EdgeInsets.all(12),

        decoration: BoxDecoration(
          color: Colors.white,

          borderRadius: BorderRadius.circular(17),

          border: Border.all(
            color: const Color(0xFFE9EDF4),
          ),

          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.035),
              blurRadius: 9,
              offset: const Offset(0, 3),
            ),
          ],
        ),

        child: Row(
          children: [
            bookImage(
              imageUrl.isEmpty ? null : imageUrl,

              height: 95,
              width: 72,

              bookId: bookId,

              heroTag: 'recent-book-image-$bookId',
            ),

            const SizedBox(width: 14),

            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,

                children: [
                  Text(
                    title,

                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,

                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: AppColors.primaryDark,
                    ),
                  ),

                  const SizedBox(height: 5),

                  Text(
                    author,

                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,

                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),

                  const SizedBox(height: 7),

                  Row(
                    children: [
                      const Icon(
                        Icons.star_rounded,
                        color: AppColors.accent,
                        size: 16,
                      ),

                      const SizedBox(width: 3),

                      Text(
                        rating.replaceAll('★ ', ''),

                        style: const TextStyle(
                          fontSize: 11,
                          color: AppColors.textSecondary,
                        ),
                      ),

                      const SizedBox(width: 9),

                      Expanded(
                        child: Text(
                          category,

                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,

                          style: const TextStyle(
                            fontSize: 10,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 7),

                  Text(
                    price,

                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: AppColors.primary,
                    ),
                  ),
                ],
              ),
            ),

            const Icon(
              Icons.arrow_forward_ios_rounded,
              size: 15,
              color: AppColors.textSecondary,
            ),
          ],
        ),
      ),
    );
  }

  @override
void dispose() {
  notificationSocket?.disconnect();
notificationSocket?.dispose();
  searchDebounce?.cancel();
  featuredAutoSlide?.cancel();
  featuredPageController.dispose();

  super.dispose();
}

 
    Widget _pandaEar() {
    return Container(
      width: 25,
      height: 25,
      decoration: const BoxDecoration(
        color: Color(0xFF303C38),
        shape: BoxShape.circle,
      ),
    );
  }
}