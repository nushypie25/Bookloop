import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'services/graphql_service.dart';
import 'package:graphql_flutter/graphql_flutter.dart';
import 'theme/app_colors.dart';

import 'firebase_options.dart';
import 'login_page.dart';
import 'create_account_page.dart';
import 'home_page.dart';
import 'socket_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Firebase initialize
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  // Socket connection
  SocketService().connect();

  runApp(const BookLoopApp());
}

class BookLoopApp extends StatelessWidget {
  const BookLoopApp({super.key});

  @override
  Widget build(BuildContext context) {
    return GraphQLProvider(
      client: ValueNotifier(GraphQLService.client),
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        title: 'BookLoop',

        theme: ThemeData(
          useMaterial3: true,
          scaffoldBackgroundColor: AppColors.background,
          colorScheme: ColorScheme.fromSeed(
            seedColor: AppColors.primary,
          ),
          appBarTheme: const AppBarTheme(
            backgroundColor: AppColors.primary,
            foregroundColor: Colors.white,
            elevation: 0,
          ),
        ),

        home: const SplashScreen(),
      ),
    );
  }
}

// ---------------- SPLASH SCREEN ----------------

class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        width: double.infinity,
        height: double.infinity,

        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color(0xFF033D36),
              Color(0xFF075B50),
              Color(0xFF168477),
            ],
          ),
        ),

        child: Stack(
          children: [
            // Decorative circle - Top Right
            Positioned(
              top: -100,
              right: -80,
              child: Container(
                width: 260,
                height: 260,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withOpacity(0.04),
                ),
              ),
            ),

            // Decorative circle - Bottom Left
            Positioned(
              bottom: -120,
              left: -90,
              child: Container(
                width: 280,
                height: 280,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withOpacity(0.04),
                ),
              ),
            ),

            SafeArea(
              child: Center(
                child: SingleChildScrollView(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 28,
                      vertical: 30,
                    ),

                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const SizedBox(height: 25),

                        // BookLoop Logo
                        Container(
                          height: 145,
                          width: 145,

                          decoration: BoxDecoration(
                            color: const Color(0xFF0B6B5E),
                            borderRadius: BorderRadius.circular(38),
                            border: Border.all(
                              color: const Color(0xFFD6A85C),
                              width: 2,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withOpacity(0.20),
                                blurRadius: 25,
                                offset: const Offset(0, 12),
                              ),
                            ],
                          ),

                          child: const Icon(
                            Icons.menu_book_rounded,
                            size: 82,
                            color: Color(0xFFF2D9A6),
                          ),
                        ),

                        const SizedBox(height: 35),

                        // App Name
                        const Text(
                          'BookLoop',
                          style: TextStyle(
                            fontSize: 42,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1.5,
                            color: Color(0xFFF2D9A6),
                          ),
                        ),

                        const SizedBox(height: 12),

                        // Tagline
                        const Text(
                          'Your Books, Your Community',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w500,
                            color: Colors.white,
                            letterSpacing: 0.5,
                          ),
                        ),

                        const SizedBox(height: 12),

                        Container(
                          width: 65,
                          height: 3,
                          decoration: BoxDecoration(
                            color: const Color(0xFFD6A85C),
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),

                        const SizedBox(height: 20),

                        const Text(
                          'Discover, Buy, Sell and Exchange Books\nwith fellow readers.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 14,
                            height: 1.7,
                            color: Color(0xFFDCE8E4),
                          ),
                        ),

                        const SizedBox(height: 55),

                        // Get Started Button
                        SizedBox(
                          width: double.infinity,
                          height: 58,

                          child: ElevatedButton(
                            onPressed: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) =>
                                      const LoginPage(),
                                ),
                              );
                            },

                            style: ElevatedButton.styleFrom(
                              backgroundColor:
                                  const Color(0xFFD6A85C),

                              foregroundColor:
                                  const Color(0xFF033D36),

                              elevation: 5,

                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(18),
                              ),
                            ),

                            child: const Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  'Get Started',
                                  style: TextStyle(
                                    fontSize: 17,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),

                                SizedBox(width: 12),

                                Icon(
                                  Icons.arrow_forward_rounded,
                                  size: 22,
                                ),
                              ],
                            ),
                          ),
                        ),

                        const SizedBox(height: 35),

                        // Bottom Text
                        const Text(
                          'BUY  •  SELL  •  EXCHANGE  •  REVIEW',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            letterSpacing: 1.5,
                            color: Color(0xFFDCE8E4),
                          ),
                        ),

                        const SizedBox(height: 15),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}