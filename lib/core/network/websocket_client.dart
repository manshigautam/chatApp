import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:web_socket_channel/web_socket_channel.dart';
import '../constants/api_endpoints.dart';

class WebSocketClient {
  WebSocketChannel? _channel;
  StreamController<Map<String, dynamic>>? _messageStreamController;
  bool _isConnecting = false;
  bool _userClosed = false;
  int _reconnectAttempts = 0;
  Timer? _reconnectTimer;

  int? _currentConversationId;
  String? _currentToken;

  Stream<Map<String, dynamic>> get messageStream {
    _messageStreamController ??=
        StreamController<Map<String, dynamic>>.broadcast();
    return _messageStreamController!.stream;
  }

  void connect(int conversationId, String token) {
    _currentConversationId = conversationId;
    _currentToken = token;
    _userClosed = false;
    _reconnectAttempts = 0;
    _connectInternal();
  }

  void _connectInternal() {
    if (_isConnecting ||
        _currentConversationId == null ||
        _currentToken == null) {
      return;
    }
    _isConnecting = true;

    final url = ApiEndpoints.wsChat(_currentConversationId!, _currentToken!);
    if (kDebugMode) {
      print('WS: Connecting to $url');
    }

    try {
      _channel = WebSocketChannel.connect(Uri.parse(url));

      _channel!.stream.listen(
        (message) {
          _reconnectAttempts = 0; // reset attempts on success
          if (kDebugMode) {
            print('WS RECEIVED: $message');
          }
          try {
            final Map<String, dynamic> data = jsonDecode(message);
            _messageStreamController?.add(data);
          } catch (e) {
            if (kDebugMode) {
              print('WS: Failed to parse incoming JSON: $e');
            }
          }
        },
        onError: (error) {
          if (kDebugMode) {
            print('WS ERROR: $error');
          }
          _handleConnectionLoss();
        },
        onDone: () {
          if (kDebugMode) {
            print('WS DONE (Connection closed)');
          }
          _handleConnectionLoss();
        },
        cancelOnError: true,
      );
      _isConnecting = false;
    } catch (e) {
      _isConnecting = false;
      if (kDebugMode) {
        print('WS CONNECTION EXCEPTION: $e');
      }
      _handleConnectionLoss();
    }
  }

  void _handleConnectionLoss() {
    if (_userClosed) {
      return;
    }
    _isConnecting = false;

    // Retry connection
    _reconnectTimer?.cancel();
    if (_reconnectAttempts < 5) {
      _reconnectAttempts++;
      final delaySeconds = _reconnectAttempts * 3;
      if (kDebugMode) {
        print(
          'WS: Lost connection. Reconnecting in $delaySeconds seconds (Attempt $_reconnectAttempts)...',
        );
      }
      _reconnectTimer = Timer(Duration(seconds: delaySeconds), () {
        _connectInternal();
      });
    } else {
      if (kDebugMode) {
        print('WS: Max reconnection attempts reached.');
      }
    }
  }

  void send(Map<String, dynamic> data) {
    if (_channel != null) {
      final jsonStr = jsonEncode(data);
      if (kDebugMode) {
        print('WS SEND: $jsonStr');
      }
      _channel!.sink.add(jsonStr);
    } else {
      if (kDebugMode) {
        print('WS: Cannot send message, socket is not connected');
      }
    }
  }

  void disconnect() {
    if (kDebugMode) {
      print('WS: Disconnecting manually');
    }
    _userClosed = true;
    _reconnectTimer?.cancel();
    _reconnectTimer = null;
    _channel?.sink.close();
    _channel = null;
    _isConnecting = false;
  }

  void dispose() {
    disconnect();
    _messageStreamController?.close();
    _messageStreamController = null;
  }
}
