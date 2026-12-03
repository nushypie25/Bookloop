import 'package:socket_io_client/socket_io_client.dart' as IO;
import 'package:shared_preferences/shared_preferences.dart';
import 'api_config.dart';

class SocketService {
  static final SocketService _instance = SocketService._internal();

  factory SocketService() {
    return _instance;
  }

  SocketService._internal();

  IO.Socket? socket;

  Future<void> connect() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('auth_token');

    if (token == null || token.isEmpty) {
      print('Socket: Authentication token not found!');
      return;
    }

    if (socket != null && socket!.connected) {
      return;
    }

    socket?.dispose();

    socket = IO.io(
      ApiConfig.baseUrl,
      {
        'transports': ['websocket'],
        'autoConnect': false,
        'reconnection': true,
        'auth': {
          'token': token,
        },
      },
    );

    socket!.onConnect((_) {
      print('Socket connected successfully!');
    });

    socket!.onDisconnect((_) {
      print('Socket disconnected!');
    });

    socket!.onConnectError((error) {
      print('Socket connection error: $error');
    });

    socket!.connect();
  }

  // Listen for new messages
  void onNewMessage(Function(dynamic) callback) {
    socket?.off('newMessage');
    socket?.on('newMessage', callback);
  }

  // Remove new message listener
  void offNewMessage() {
    socket?.off('newMessage');
  }

  // Review rooms
  void joinReview(int postId) {
    socket?.emit('joinReview', postId);
  }

  void leaveReview(int postId) {
    socket?.emit('leaveReview', postId);
  }

  void disconnect() {
    socket?.disconnect();
  }
}