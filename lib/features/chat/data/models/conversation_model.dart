import 'package:equatable/equatable.dart';

class ConversationParticipant extends Equatable {
  final int id;
  final String username;
  final String name;
  final String email;
  final String displayName;
  final bool isOnline;
  final String? profilePic;

  const ConversationParticipant({
    required this.id,
    required this.username,
    required this.name,
    required this.email,
    required this.displayName,
    required this.isOnline,
    this.profilePic,
  });

  factory ConversationParticipant.fromJson(Map<String, dynamic> json) {
    return ConversationParticipant(
      id: json['id'] as int,
      username: json['username'] as String? ?? '',
      name: json['name'] as String? ?? '',
      email: json['email'] as String? ?? '',
      displayName: json['display_name'] as String? ?? '',
      isOnline: json['is_online'] as bool? ?? false,
      profilePic: json['profile_pic'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'username': username,
      'name': name,
      'email': email,
      'display_name': displayName,
      'is_online': isOnline,
      'profile_pic': profilePic,
    };
  }

  @override
  List<Object?> get props => [
    id,
    username,
    name,
    email,
    displayName,
    isOnline,
    profilePic,
  ];
}

class ConversationModel extends Equatable {
  final int id;
  final String type;
  final String name;
  final String? bio;
  final String? avatar;
  final String? avatarUrl;
  final ConversationParticipant? creator;
  final List<ConversationParticipant> managers;
  final List<ConversationParticipant> participants;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? lastMessageTime;
  final String? lastMessage;

  const ConversationModel({
    required this.id,
    required this.type,
    required this.name,
    this.bio,
    this.avatar,
    this.avatarUrl,
    this.creator,
    required this.managers,
    required this.participants,
    required this.createdAt,
    required this.updatedAt,
    this.lastMessageTime,
    this.lastMessage,
  });

  factory ConversationModel.fromJson(Map<String, dynamic> json) {
    var managersList = <ConversationParticipant>[];
    if (json['managers'] != null) {
      managersList = (json['managers'] as List)
          .map(
            (v) => ConversationParticipant.fromJson(v as Map<String, dynamic>),
          )
          .toList();
    }

    var participantsList = <ConversationParticipant>[];
    if (json['participants'] != null) {
      participantsList = (json['participants'] as List)
          .map(
            (v) => ConversationParticipant.fromJson(v as Map<String, dynamic>),
          )
          .toList();
    }

    return ConversationModel(
      id: json['id'] as int,
      type: json['type'] as String? ?? 'group',
      name: json['name'] as String? ?? 'Unnamed Group',
      bio: json['bio'] as String?,
      avatar: json['avatar'] as String?,
      avatarUrl: json['avatar_url'] as String?,
      creator: json['creator'] != null
          ? ConversationParticipant.fromJson(
              json['creator'] as Map<String, dynamic>,
            )
          : null,
      managers: managersList,
      participants: participantsList,
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'] as String)
          : DateTime.now(),
      updatedAt: json['updated_at'] != null
          ? DateTime.parse(json['updated_at'] as String)
          : DateTime.now(),
      lastMessageTime: json['last_message_time'] != null
          ? DateTime.parse(json['last_message_time'] as String)
          : null,
      lastMessage: json['last_message'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'type': type,
      'name': name,
      'bio': bio,
      'avatar': avatar,
      'avatar_url': avatarUrl,
      'creator': creator?.toJson(),
      'managers': managers.map((e) => e.toJson()).toList(),
      'participants': participants.map((e) => e.toJson()).toList(),
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
      'last_message_time': lastMessageTime?.toIso8601String(),
      'last_message': lastMessage,
    };
  }

  @override
  List<Object?> get props => [
    id,
    type,
    name,
    bio,
    avatar,
    avatarUrl,
    creator,
    managers,
    participants,
    createdAt,
    updatedAt,
    lastMessageTime,
    lastMessage,
  ];
}
