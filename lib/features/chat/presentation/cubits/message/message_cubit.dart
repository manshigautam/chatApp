import 'dart:async';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_chat_app/core/network/websocket_client.dart';
import 'package:flutter_chat_app/core/storage/storage_service.dart';
import 'package:flutter_chat_app/features/chat/data/models/conversation_model.dart';
import 'package:flutter_chat_app/features/chat/data/models/message_model.dart';
import 'package:flutter_chat_app/features/chat/data/repositories/chat_repository.dart';
import 'message_state.dart';

class MessageCubit extends Cubit<MessageState> {
  final ChatRepository _chatRepository;
  final WebSocketClient _webSocketClient;
  final StorageService _storageService;

  StreamSubscription<Map<String, dynamic>>? _socketSubscription;
  ConversationParticipant? _currentUserParticipant;
  int? _conversationId;

  // Tracks real IDs of messages we already added via HTTP response,
  // so the WebSocket echo of the same message is treated as an update (not a duplicate).
  final Set<int> _recentlySentIds = {};

  MessageCubit(
    this._chatRepository,
    this._webSocketClient,
    this._storageService,
  ) : super(const MessageState());

  // Initialize Chat: Get current user, connect WebSocket, load initial history
  Future<void> initChat(int conversationId) async {
    _conversationId = conversationId;
    emit(
      state.copyWith(
        messages: [],
        isLoadingHistory: true,
        isConnectingSocket: true,
        hasMoreHistory: true,
        offset: 0,
        clearReplyTo: true,
      ),
    );

    // Get current logged-in user to use for optimistic UI updates
    try {
      final userMap = await _storageService.getUser();
      if (userMap != null) {
        _currentUserParticipant = ConversationParticipant(
          id: userMap['id'] as int,
          username: userMap['username'] as String? ?? '',
          name: userMap['name'] as String? ?? '',
          email: userMap['email'] as String? ?? '',
          displayName: userMap['name'] as String? ?? '',
          isOnline: true,
          profilePic: userMap['profile_pic'] as String?,
        );
      }
    } catch (_) {}

    // Connect WebSocket
    try {
      final token = await _storageService.getToken();
      if (token != null && token.isNotEmpty) {
        _webSocketClient.connect(conversationId, token);

        // Listen to WebSocket events
        _socketSubscription?.cancel();
        _socketSubscription = _webSocketClient.messageStream.listen(
          _handleSocketEvent,
          onError: (e) {
            emit(state.copyWith(errorMessage: 'Socket error: $e'));
          },
        );
        emit(state.copyWith(isConnectingSocket: false));
      }
    } catch (e) {
      emit(
        state.copyWith(
          isConnectingSocket: false,
          errorMessage: 'Failed to connect real-time sync: $e',
        ),
      );
    }

    // Load first page of history
    await fetchHistory();
  }

  // Fetch paginated messages
  Future<void> fetchHistory() async {
    if (_conversationId == null) return;
    if (state.isLoadingHistory && state.messages.isNotEmpty) return;

    emit(state.copyWith(isLoadingHistory: true));

    try {
      final paginated = await _chatRepository.getMessages(
        _conversationId!,
        limit: 20,
        offset: state.offset,
      );

      // Merge new messages with existing, avoiding duplicates
      final merged = List<MessageModel>.from(state.messages);
      for (final msg in paginated.messages) {
        final index = merged.indexWhere((m) => m.id == msg.id);
        if (index != -1) {
          merged[index] = msg;
        } else {
          merged.add(msg);
        }
      }

      // Sort chronologically (oldest first, newest last)
      merged.sort((a, b) => a.timestamp.compareTo(b.timestamp));

      emit(
        state.copyWith(
          messages: merged,
          isLoadingHistory: false,
          hasMoreHistory: paginated.hasMore,
          offset: state.offset + paginated.messages.length,
        ),
      );
    } catch (e) {
      emit(state.copyWith(isLoadingHistory: false, errorMessage: e.toString()));
    }
  }

  // Set the message being replied to
  void selectReplyTo(MessageModel? message) {
    emit(
      state.copyWith(replyToMessage: message, clearReplyTo: message == null),
    );
  }

  // Send message with Optimistic UI updates
  Future<void> sendMessage(String content) async {
    if (_conversationId == null || content.trim().isEmpty) return;

    final text = content.trim();
    final replyTo = state.replyToMessage;

    // Create a local temporary ID (e.g. negative timestamp)
    final tempId = -DateTime.now().millisecondsSinceEpoch;

    // Create optimistic message
    final optimisticMessage = MessageModel(
      id: tempId,
      conversationId: _conversationId!,
      sender:
          _currentUserParticipant ??
          const ConversationParticipant(
            id: 0,
            username: 'me',
            name: 'Me',
            email: '',
            displayName: 'Me',
            isOnline: true,
          ),
      type: 'text',
      content: text,
      displayContent: text,
      replyTo: replyTo?.id,
      replyToDetail: replyTo != null
          ? ReplyDetail(
              id: replyTo.id,
              type: replyTo.type,
              content: replyTo.content.isNotEmpty
                  ? replyTo.content
                  : replyTo.displayContent,
              timestamp: replyTo.timestamp,
            )
          : null,
      status: 'sending', // custom sending status
      timestamp: DateTime.now(),
    );

    // Add optimistic message to UI instantly
    final updatedList = List<MessageModel>.from(state.messages)
      ..add(optimisticMessage);
    emit(
      state.copyWith(
        messages: updatedList,
        replyToMessage: null,
        clearReplyTo: true,
      ),
    );

    try {
      final sentMessage = await _chatRepository.sendMessage(
        _conversationId!,
        text,
        replyTo: replyTo?.id,
      );

      // Track this real ID so the WebSocket echo doesn't add a duplicate
      _recentlySentIds.add(sentMessage.id);

      // Replace the optimistic message with the server's returned message
      final listWithRealMessage = state.messages.map((msg) {
        return msg.id == tempId ? sentMessage : msg;
      }).toList();

      emit(state.copyWith(messages: listWithRealMessage));
    } catch (e) {
      // Mark optimistic message as failed
      final listWithFailedMessage = state.messages.map((msg) {
        if (msg.id == tempId) {
          return msg.copyWith(status: 'failed');
        }
        return msg;
      }).toList();

      emit(
        state.copyWith(
          messages: listWithFailedMessage,
          errorMessage: 'Failed to send message: $e',
        ),
      );
    }
  }

  // Delete message with Optimistic UI updates
  Future<void> deleteMessage(int messageId) async {
    // If the message is a temp/failed local message, we can just remove it
    if (messageId < 0) {
      final updated = state.messages.where((m) => m.id != messageId).toList();
      emit(state.copyWith(messages: updated));
      return;
    }

    // Keep backup in case we need to roll back
    final originalMessages = List<MessageModel>.from(state.messages);

    // Optimistically update the UI to show deleted state
    _updateMessageStatusInList(
      messageId,
      'deleted',
      'This message was deleted',
    );

    try {
      await _chatRepository.deleteMessage(messageId);
    } catch (e) {
      // Revert on failure
      emit(
        state.copyWith(
          messages: originalMessages,
          errorMessage: 'Failed to delete message: $e',
        ),
      );
    }
  }

  // Helper: updates a message status in the current list
  void _updateMessageStatusInList(
    int messageId,
    String newStatus,
    String newDisplayContent,
  ) {
    final updated = state.messages.map((msg) {
      if (msg.id == messageId) {
        return msg.copyWith(
          status: newStatus,
          displayContent: newDisplayContent,
          content: '', // clear raw content on delete
        );
      }
      return msg;
    }).toList();
    emit(state.copyWith(messages: updated));
  }

  // Helper: Adds a websocket message or updates if already exists.
  // Handles two timing scenarios for our own sent messages:
  //   1. WS echo arrives AFTER HTTP response → exact ID already in list → update in place.
  //   2. WS echo arrives BEFORE HTTP response → replace the pending optimistic
  //      ('sending') message by content match instead of adding a duplicate.
  void _addOrUpdateMessage(MessageModel incoming) {
    final list = List<MessageModel>.from(state.messages);

    // --- Case 1: exact ID already in list (most common path for others' messages,
    //             and for our own messages when HTTP responded first) ---
    final index = list.indexWhere((m) => m.id == incoming.id);
    if (index != -1) {
      list[index] = incoming;
      list.sort((a, b) => a.timestamp.compareTo(b.timestamp));
      emit(state.copyWith(messages: list));
      return;
    }

    // --- Case 2: our own message echoed before HTTP response came back ---
    // Find a pending optimistic message (negative id, status='sending') with
    // the same content sent by us, and replace it with the real server message.
    if (_currentUserParticipant != null &&
        incoming.sender.id == _currentUserParticipant!.id) {
      final pendingIndex = list.indexWhere(
        (m) =>
            m.id < 0 &&
            m.status == 'sending' &&
            m.content == incoming.content &&
            m.sender.id == _currentUserParticipant!.id,
      );
      if (pendingIndex != -1) {
        // Replace the optimistic bubble with the confirmed server message.
        // Also register the real ID so when the HTTP response arrives later it
        // just finds the ID already in the list (Case 1) and updates in place,
        // rather than emitting a no-op replacement of a now-gone tempId.
        _recentlySentIds.add(incoming.id);
        list[pendingIndex] = incoming;
        list.sort((a, b) => a.timestamp.compareTo(b.timestamp));
        emit(state.copyWith(messages: list));
        return;
      }

      // Our own message but no pending optimistic found — might be a duplicate
      // echo for an ID the HTTP response already handled.
      if (_recentlySentIds.remove(incoming.id)) {
        return;
      }
    }

    // --- Case 3: genuinely new message from another user ---
    list.add(incoming);
    list.sort((a, b) => a.timestamp.compareTo(b.timestamp));
    emit(state.copyWith(messages: list));
  }

  // Parse websocket payload
  void _handleSocketEvent(Map<String, dynamic> data) {
    // Check if message is nested under a wrapper key
    Map<String, dynamic> messageJson = data;
    if (data.containsKey('message') && data['message'] is Map) {
      messageJson = data['message'] as Map<String, dynamic>;
    } else if (data.containsKey('data') && data['data'] is Map) {
      messageJson = data['data'] as Map<String, dynamic>;
    }

    final eventType = data['event'] as String?;
    final messageId = messageJson['id'] ?? data['message_id'];

    // Handle delete events
    if (eventType == 'message_deleted' ||
        eventType == 'delete' ||
        messageJson['status'] == 'deleted') {
      if (messageId != null) {
        _updateMessageStatusInList(
          messageId as int,
          'deleted',
          'This message was deleted',
        );
      }
      return;
    }

    // Handle normal message events
    if (messageJson.containsKey('content') &&
        messageJson.containsKey('sender')) {
      try {
        final msg = MessageModel.fromJson(messageJson);
        // Only add if it belongs to this conversation
        if (msg.conversationId == _conversationId) {
          _addOrUpdateMessage(msg);
        }
      } catch (_) {}
    }
  }

  @override
  Future<void> close() {
    _socketSubscription?.cancel();
    _webSocketClient.disconnect();
    return super.close();
  }
}
