class ApiEndpoints {
  static const String baseUrl =
      'https://dev-api.supersourcing.com/shuledirect-service';
  static const String wsBaseUrl =
      'wss://dev-api.supersourcing.com/shuledirect-service/ws';

  static const String login = '/candidates/login/';
  static const String conversations = '/chat/conversations/';
  static const String messages = '/chat/messages/';

  static String wsChat(int conversationId, String token) {
    return '$wsBaseUrl/chat/$conversationId/?token=$token';
  }

  static String deleteMessage(int messageId) {
    return '/chat/messages/$messageId/';
  }
}
