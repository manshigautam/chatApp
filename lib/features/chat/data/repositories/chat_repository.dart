import '../../../../core/network/dio_client.dart';
import '../../../../core/constants/api_endpoints.dart';
import '../models/conversation_model.dart';
import '../models/message_model.dart';

class PaginatedMessages {
  final List<MessageModel> messages;
  final int totalCount;
  final bool hasMore;

  const PaginatedMessages({
    required this.messages,
    required this.totalCount,
    required this.hasMore,
  });
}

class ChatRepository {
  final DioClient _dioClient;

  ChatRepository(this._dioClient);

  // Fetch available conversation groups
  Future<List<ConversationModel>> getConversations() async {
    try {
      final response = await _dioClient.get(ApiEndpoints.conversations);

      final rawData = response.data;
      final dataList = rawData is List
          ? rawData
          : rawData is Map<String, dynamic>
          ? (rawData['results'] ?? rawData['data'] ?? rawData['conversations'])
                as List?
          : null;

      if (dataList != null) {
        return dataList
            .map(
              (item) =>
                  ConversationModel.fromJson(item as Map<String, dynamic>),
            )
            .toList();
      } else {
        throw ApiException('Invalid response format for conversations');
      }
    } on ApiException {
      rethrow;
    } catch (e) {
      throw ApiException('Failed to fetch conversations: $e');
    }
  }

  // Fetch paginated messages for a conversation
  Future<PaginatedMessages> getMessages(
    int conversationId, {
    int limit = 20,
    int offset = 0,
  }) async {
    try {
      final response = await _dioClient.get(
        ApiEndpoints.messages,
        queryParameters: {
          'conversation': conversationId,
          'limit': limit,
          'offset': offset,
        },
      );

      final rawData = response.data;
      final data = rawData is Map<String, dynamic>
          ? rawData
          : <String, dynamic>{};
      final results = rawData is List
          ? rawData
          : data['results'] as List? ?? data['data'] as List? ?? [];
      final totalCount = data['count'] as int? ?? results.length;
      final nextUrl = data['next'] as String?;
      final hasMore = nextUrl != null;

      final messages = results
          .map((item) => MessageModel.fromJson(item as Map<String, dynamic>))
          .toList();

      return PaginatedMessages(
        messages: messages,
        totalCount: totalCount,
        hasMore: hasMore,
      );
    } on ApiException {
      rethrow;
    } catch (e) {
      throw ApiException('Failed to fetch messages: $e');
    }
  }

  // Send a message to a conversation group
  Future<MessageModel> sendMessage(
    int conversationId,
    String content, {
    int? replyTo,
  }) async {
    try {
      final body = {
        'conversation_id': conversationId,
        'content': content,
        'type': 'text',
        'reply_to': replyTo,
      };

      final response = await _dioClient.post(ApiEndpoints.messages, data: body);
      final responseData = response.data;

      // The API returns the created message
      if (responseData is Map<String, dynamic>) {
        final messageJson = responseData['data'] is Map<String, dynamic>
            ? responseData['data'] as Map<String, dynamic>
            : responseData;
        return MessageModel.fromJson(messageJson);
      }
      throw ApiException('Invalid response format for sent message');
    } on ApiException {
      rethrow;
    } catch (e) {
      throw ApiException('Failed to send message: $e');
    }
  }

  // Delete a message
  Future<void> deleteMessage(int messageId) async {
    try {
      await _dioClient.delete(ApiEndpoints.deleteMessage(messageId));
    } on ApiException {
      rethrow;
    } catch (e) {
      throw ApiException('Failed to delete message: $e');
    }
  }
}
