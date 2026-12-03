import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'api_config.dart';

class NotificationsPage extends StatefulWidget {
  const NotificationsPage({super.key});

  @override
  State<NotificationsPage> createState() => _NotificationsPageState();
}

class _NotificationsPageState extends State<NotificationsPage> {
  List<dynamic> notifications = [];
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    fetchNotifications();
  }

  Future<void> fetchNotifications() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('auth_token');

      if (token == null) return;

      final response = await http.get(
        Uri.parse('${ApiConfig.baseUrl}/api/notifications'),
        headers: {
          'Authorization': 'Bearer $token',
        },
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);

        if (mounted) {
          setState(() {
            notifications = data is List
                ? data
                : data['notifications'] ?? [];
          });
        }
      } else {
        debugPrint('Notification error: ${response.body}');
      }
    } catch (e) {
      debugPrint('Notification loading error: $e');
    } finally {
      if (mounted) {
        setState(() {
          isLoading = false;
        });
      }
    }
  }

  Future<void> markAsRead(dynamic id) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('auth_token');

      if (token == null) return;

      await http.put(
        Uri.parse('${ApiConfig.baseUrl}/api/notifications/$id/read'),
        headers: {
          'Authorization': 'Bearer $token',
        },
      );

      fetchNotifications();
    } catch (e) {
      debugPrint('Mark read error: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Notifications',
          style: TextStyle(color: Colors.white),
        ),
        backgroundColor: const Color(0xFF006B5B),
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : notifications.isEmpty
              ? const Center(
                  child: Text(
                    'No notifications yet!',
                    style: TextStyle(fontSize: 16),
                  ),
                )
              : RefreshIndicator(
                  onRefresh: fetchNotifications,
                  child: ListView.builder(
                    itemCount: notifications.length,
                    itemBuilder: (context, index) {
                      final item = notifications[index];
                      final isRead =
                          item['is_read'].toString() == '1';

                      return ListTile(
                        leading: CircleAvatar(
                          backgroundColor: const Color(0xFFE0F2EE),
                          child: Icon(
                            Icons.notifications_active_outlined,
                            color: isRead
                                ? Colors.grey
                                : const Color(0xFF006B5B),
                          ),
                        ),
                        title: Text(
                            item['actor_name'] ??
      item['actor_username'] ??
                          item['title'] ?? 'Notification',
                          style: TextStyle(
                            fontWeight: isRead
                                ? FontWeight.normal
                                : FontWeight.bold,
                          ),
                        ),
                        subtitle: Text(
                          item['message'] ?? '',
                        ),
                        trailing: isRead
                            ? null
                            : const Icon(
                                Icons.circle,
                                color: Colors.green,
                                size: 10,
                              ),
                        onTap: () {
                          if (!isRead) {
                            markAsRead(item['id']);
                          }
                        },
                      );
                    },
                  ),
                ),
    );
  }
}