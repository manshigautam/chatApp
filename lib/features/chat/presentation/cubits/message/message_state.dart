import 'package:equatable/equatable.dart';
import '../../../data/models/message_model.dart';

class MessageState extends Equatable {
  final List<MessageModel> messages;
  final bool isLoadingHistory;
  final bool isConnectingSocket;
  final bool hasMoreHistory;
  final int offset;
  final String? errorMessage;
  final MessageModel? replyToMessage;

  const MessageState({
    this.messages = const [],
    this.isLoadingHistory = false,
    this.isConnectingSocket = false,
    this.hasMoreHistory = true,
    this.offset = 0,
    this.errorMessage,
    this.replyToMessage,
  });

  MessageState copyWith({
    List<MessageModel>? messages,
    bool? isLoadingHistory,
    bool? isConnectingSocket,
    bool? hasMoreHistory,
    int? offset,
    String? errorMessage,
    MessageModel? replyToMessage,
    bool clearReplyTo = false,
  }) {
    return MessageState(
      messages: messages ?? this.messages,
      isLoadingHistory: isLoadingHistory ?? this.isLoadingHistory,
      isConnectingSocket: isConnectingSocket ?? this.isConnectingSocket,
      hasMoreHistory: hasMoreHistory ?? this.hasMoreHistory,
      offset: offset ?? this.offset,
      errorMessage:
          errorMessage, // Reset error message if not explicitly provided
      replyToMessage: clearReplyTo
          ? null
          : (replyToMessage ?? this.replyToMessage),
    );
  }

  @override
  List<Object?> get props => [
    messages,
    isLoadingHistory,
    isConnectingSocket,
    hasMoreHistory,
    offset,
    errorMessage,
    replyToMessage,
  ];
}
