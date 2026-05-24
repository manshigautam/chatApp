import 'package:equatable/equatable.dart';
import 'conversation_model.dart';

class ReplyDetail extends Equatable {
  final int id;
  final String type;
  final String content;
  final DateTime timestamp;

  const ReplyDetail({
    required this.id,
    required this.type,
    required this.content,
    required this.timestamp,
  });

  factory ReplyDetail.fromJson(Map<String, dynamic> json) {
    return ReplyDetail(
      id: json['id'] as int,
      type: json['type'] as String? ?? 'text',
      content: json['content'] as String? ?? '',
      timestamp: json['timestamp'] != null
          ? DateTime.parse(json['timestamp'] as String)
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'type': type,
      'content': content,
      'timestamp': timestamp.toIso8601String(),
    };
  }

  @override
  List<Object?> get props => [id, type, content, timestamp];
}

class MessageModel extends Equatable {
  final int id;
  final int conversationId;
  final ConversationParticipant sender;
  final String type;
  final String content;
  final String displayContent;
  final int? replyTo;
  final ReplyDetail? replyToDetail;
  final String status; // e.g. "sent", "deleted"
  final DateTime timestamp;

  const MessageModel({
    required this.id,
    required this.conversationId,
    required this.sender,
    required this.type,
    required this.content,
    required this.displayContent,
    this.replyTo,
    this.replyToDetail,
    required this.status,
    required this.timestamp,
  });

  factory MessageModel.fromJson(Map<String, dynamic> json) {
    return MessageModel(
      id: json['id'] as int,
      conversationId: json['conversation'] as int? ?? 0,
      sender: ConversationParticipant.fromJson(
        json['sender'] as Map<String, dynamic>,
      ),
      type: json['type'] as String? ?? 'text',
      content: json['content'] as String? ?? '',
      displayContent: json['display_content'] as String? ?? '',
      replyTo: json['reply_to'] as int?,
      replyToDetail: json['reply_to_detail'] != null
          ? ReplyDetail.fromJson(
              json['reply_to_detail'] as Map<String, dynamic>,
            )
          : null,
      status: json['status'] as String? ?? 'sent',
      timestamp: json['timestamp'] != null
          ? DateTime.parse(json['timestamp'] as String)
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'conversation': conversationId,
      'sender': sender.toJson(),
      'type': type,
      'content': content,
      'display_content': displayContent,
      'reply_to': replyTo,
      'reply_to_detail': replyToDetail?.toJson(),
      'status': status,
      'timestamp': timestamp.toIso8601String(),
    };
  }

  MessageModel copyWith({
    int? id,
    int? conversationId,
    ConversationParticipant? sender,
    String? type,
    String? content,
    String? displayContent,
    int? replyTo,
    ReplyDetail? replyToDetail,
    String? status,
    DateTime? timestamp,
  }) {
    return MessageModel(
      id: id ?? this.id,
      conversationId: conversationId ?? this.conversationId,
      sender: sender ?? this.sender,
      type: type ?? this.type,
      content: content ?? this.content,
      displayContent: displayContent ?? this.displayContent,
      replyTo: replyTo ?? this.replyTo,
      replyToDetail: replyToDetail ?? this.replyToDetail,
      status: status ?? this.status,
      timestamp: timestamp ?? this.timestamp,
    );
  }

  @override
  List<Object?> get props => [
    id,
    conversationId,
    sender,
    type,
    content,
    displayContent,
    replyTo,
    replyToDetail,
    status,
    timestamp,
  ];
}
