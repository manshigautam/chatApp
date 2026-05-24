import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import '../../../../core/di/service_locator.dart';
import '../../../../core/network/websocket_client.dart';
import '../../../../core/storage/storage_service.dart';
import '../../data/models/conversation_model.dart';
import '../../data/models/message_model.dart';
import '../../data/repositories/chat_repository.dart';
import '../cubits/message/message_cubit.dart';
import '../cubits/message/message_state.dart';

class ChatScreen extends StatefulWidget {
  final ConversationModel conversation;

  const ChatScreen({super.key, required this.conversation});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final ScrollController _scrollController = ScrollController();
  final TextEditingController _messageController = TextEditingController();
  final FocusNode _focusNode = FocusNode();

  late final MessageCubit _messageCubit;
  int? _currentUserId;

  @override
  void initState() {
    super.initState();
    _messageCubit = MessageCubit(
      sl<ChatRepository>(),
      sl<WebSocketClient>(),
      sl<StorageService>(),
    )..initChat(widget.conversation.id);

    _scrollController.addListener(_onScroll);
    _loadCurrentUserId();
  }

  Future<void> _loadCurrentUserId() async {
    final user = await sl<StorageService>().getUser();
    if (user != null && mounted) {
      setState(() {
        _currentUserId = user['id'] as int;
      });
    }
  }

  void _onScroll() {
    if (_scrollController.hasClients) {
      final maxScroll = _scrollController.position.maxScrollExtent;
      final currentScroll = _scrollController.position.pixels;

      // Since ListView is reversed, scrolling UP towards history means approaching maxScrollExtent
      if (maxScroll - currentScroll <= 200) {
        final state = _messageCubit.state;
        if (!state.isLoadingHistory && state.hasMoreHistory) {
          _messageCubit.fetchHistory();
        }
      }
    }
  }

  void _sendMessage() {
    final text = _messageController.text;
    if (text.trim().isNotEmpty) {
      _messageCubit.sendMessage(text);
      _messageController.clear();
      _focusNode.requestFocus();
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _messageController.dispose();
    _focusNode.dispose();
    _messageCubit.close();
    super.dispose();
  }

  void _showMessageOptions(MessageModel message) {
    final isMe = message.sender.id == _currentUserId;
    final isDeleted = message.status == 'deleted';

    if (isDeleted) return;

    showModalBottomSheet(
      context: context,
      backgroundColor: Theme.of(context).cardColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Reply option
              ListTile(
                leading: const Icon(
                  Icons.reply_rounded,
                  color: Colors.indigoAccent,
                ),
                title: const Text('Reply'),
                onTap: () {
                  Navigator.pop(context);
                  _messageCubit.selectReplyTo(message);
                  _focusNode.requestFocus();
                },
              ),

              // Delete option (only allowed for own messages)
              if (isMe)
                ListTile(
                  leading: const Icon(
                    Icons.delete_outline_rounded,
                    color: Colors.redAccent,
                  ),
                  title: const Text(
                    'Delete Message',
                    style: TextStyle(color: Colors.redAccent),
                  ),
                  onTap: () {
                    Navigator.pop(context);
                    _confirmDelete(message.id);
                  },
                ),
              const SizedBox(height: 8),
            ],
          ),
        );
      },
    );
  }

  void _confirmDelete(int messageId) {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Delete Message?'),
          content: const Text(
            'Are you sure you want to delete this message? This action is instant.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            TextButton(
              style: TextButton.styleFrom(foregroundColor: Colors.redAccent),
              onPressed: () {
                Navigator.pop(context);
                _messageCubit.deleteMessage(messageId);
              },
              child: const Text('Delete'),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider.value(
      value: _messageCubit,
      child: Scaffold(
        appBar: AppBar(
          titleSpacing: 0,
          title: Row(
            children: [
              CircleAvatar(
                radius: 18,
                backgroundColor: Colors.indigoAccent.withValues(alpha: 0.1),
                backgroundImage:
                    widget.conversation.avatarUrl != null &&
                        widget.conversation.avatarUrl!.isNotEmpty
                    ? NetworkImage(widget.conversation.avatarUrl!)
                    : null,
                child:
                    widget.conversation.avatarUrl == null ||
                        widget.conversation.avatarUrl!.isEmpty
                    ? const Icon(
                        Icons.group_rounded,
                        color: Colors.indigoAccent,
                        size: 20,
                      )
                    : null,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.conversation.name,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    BlocBuilder<MessageCubit, MessageState>(
                      builder: (context, state) {
                        if (state.isConnectingSocket) {
                          return const Text(
                            'connecting real-time...',
                            style: TextStyle(
                              fontSize: 11,
                              color: Colors.amber,
                              fontWeight: FontWeight.w500,
                            ),
                          );
                        }
                        return Text(
                          '${widget.conversation.participants.length} members',
                          style: TextStyle(
                            fontSize: 11,
                            color: Colors.grey[500],
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ),
            ],
          ),
          elevation: 0.5,
        ),
        body: Column(
          children: [
            // Error bar
            BlocListener<MessageCubit, MessageState>(
              listenWhen: (prev, curr) =>
                  curr.errorMessage != null &&
                  prev.errorMessage != curr.errorMessage,
              listener: (context, state) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(state.errorMessage!),
                    backgroundColor: Colors.redAccent,
                    behavior: SnackBarBehavior.floating,
                  ),
                );
              },
              child: const SizedBox(),
            ),

            // Messages Area
            Expanded(
              child: BlocBuilder<MessageCubit, MessageState>(
                builder: (context, state) {
                  final messages = state.messages;

                  if (messages.isEmpty && state.isLoadingHistory) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  if (messages.isEmpty) {
                    return Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.forum_outlined,
                            size: 64,
                            color: Colors.grey[400],
                          ),
                          const SizedBox(height: 16),
                          Text(
                            'No messages yet',
                            style: TextStyle(
                              fontSize: 16,
                              color: Colors.grey[600],
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          const SizedBox(height: 8),
                          const Text(
                            'Send a message to start the conversation',
                            style: TextStyle(fontSize: 13, color: Colors.grey),
                          ),
                        ],
                      ),
                    );
                  }

                  return ListView.builder(
                    controller: _scrollController,
                    reverse: true, // Anchor at bottom
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                    itemCount:
                        messages.length + (state.isLoadingHistory ? 1 : 0),
                    itemBuilder: (context, index) {
                      if (index == messages.length) {
                        return const Center(
                          child: Padding(
                            padding: EdgeInsets.all(8.0),
                            child: SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            ),
                          ),
                        );
                      }

                      // Render messages in reverse order (newest at bottom)
                      final message = messages[messages.length - 1 - index];
                      final isMe = message.sender.id == _currentUserId;

                      return _MessageBubble(
                        message: message,
                        isMe: isMe,
                        onLongPress: () => _showMessageOptions(message),
                      );
                    },
                  );
                },
              ),
            ),

            // Reply Preview Banner
            BlocBuilder<MessageCubit, MessageState>(
              builder: (context, state) {
                if (state.replyToMessage == null) return const SizedBox();
                final replyMsg = state.replyToMessage!;
                return Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: Theme.of(context).cardColor,
                    border: Border(
                      top: BorderSide(color: Colors.grey[300]!, width: 0.5),
                    ),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.reply_rounded,
                        size: 18,
                        color: Colors.indigoAccent,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              replyMsg.sender.name,
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                color: Colors.indigoAccent,
                              ),
                            ),
                            Text(
                              replyMsg.content.isNotEmpty
                                  ? replyMsg.content
                                  : replyMsg.displayContent,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.grey[600],
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close_rounded, size: 18),
                        onPressed: () {
                          _messageCubit.selectReplyTo(null);
                        },
                      ),
                    ],
                  ),
                );
              },
            ),

            // Input Row
            _buildInputRow(),
          ],
        ),
      ),
    );
  }

  Widget _buildInputRow() {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(12.0),
      decoration: BoxDecoration(
        color: theme.cardColor,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 5,
            offset: const Offset(0, -1),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Row(
          children: [
            Expanded(
              child: Container(
                decoration: BoxDecoration(
                  color: theme.brightness == Brightness.dark
                      ? Colors.white.withValues(alpha: 0.05)
                      : Colors.grey[150] ?? Colors.grey[100],
                  borderRadius: BorderRadius.circular(24),
                ),
                child: TextField(
                  controller: _messageController,
                  focusNode: _focusNode,
                  textCapitalization: TextCapitalization.sentences,
                  minLines: 1,
                  maxLines: 5,
                  style: const TextStyle(fontSize: 14),
                  decoration: const InputDecoration(
                    hintText: 'Type a message...',
                    contentPadding: EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 10,
                    ),
                    border: InputBorder.none,
                    isDense: true,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            // Send button
            ValueListenableBuilder<TextEditingValue>(
              valueListenable: _messageController,
              builder: (context, value, child) {
                final isNotEmpty = value.text.trim().isNotEmpty;
                return CircleAvatar(
                  radius: 20,
                  backgroundColor: isNotEmpty
                      ? Colors.indigoAccent
                      : Colors.grey[300],
                  child: IconButton(
                    icon: const Icon(
                      Icons.send_rounded,
                      size: 18,
                      color: Colors.white,
                    ),
                    onPressed: isNotEmpty ? _sendMessage : null,
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _MessageBubble extends StatelessWidget {
  final MessageModel message;
  final bool isMe;
  final VoidCallback onLongPress;

  const _MessageBubble({
    required this.message,
    required this.isMe,
    required this.onLongPress,
  });

  @override
  Widget build(BuildContext context) {
    final isDeleted = message.status == 'deleted';
    final timeStr = DateFormat('hh:mm a').format(message.timestamp.toLocal());
    final theme = Theme.of(context);

    return Align(
      alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 4),
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.75,
        ),
        child: GestureDetector(
          onLongPress: onLongPress,
          child: Column(
            crossAxisAlignment: isMe
                ? CrossAxisAlignment.end
                : CrossAxisAlignment.start,
            children: [
              // Sender Name (only for other members)
              if (!isMe && !isDeleted)
                Padding(
                  padding: const EdgeInsets.only(left: 6.0, bottom: 2.0),
                  child: Text(
                    message.sender.name,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: Colors.indigo[300] ?? Colors.indigoAccent,
                    ),
                  ),
                ),

              // Bubble Body
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: isDeleted
                      ? (theme.brightness == Brightness.dark
                            ? Colors.grey[850]
                            : Colors.grey[200])
                      : (isMe
                            ? Colors.indigoAccent
                            : (theme.brightness == Brightness.dark
                                  ? Colors.grey[800]
                                  : Colors.white)),
                  borderRadius: BorderRadius.only(
                    topLeft: const Radius.circular(16),
                    topRight: const Radius.circular(16),
                    bottomLeft: Radius.circular(isMe ? 16 : 4),
                    bottomRight: Radius.circular(isMe ? 4 : 16),
                  ),
                  border:
                      !isMe &&
                          !isDeleted &&
                          theme.brightness == Brightness.light
                      ? Border.all(color: Colors.grey[200]!)
                      : null,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.03),
                      blurRadius: 4,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Reply header context
                    if (message.replyToDetail != null && !isDeleted) ...[
                      _buildReplyPreview(context),
                      const SizedBox(height: 6),
                    ],

                    // Message Content
                    if (isDeleted)
                      Text(
                        message.displayContent,
                        style: TextStyle(
                          fontSize: 13,
                          fontStyle: FontStyle.italic,
                          color: theme.brightness == Brightness.dark
                              ? Colors.grey[500]
                              : Colors.grey[600],
                        ),
                      )
                    else
                      Text(
                        message.content,
                        style: TextStyle(
                          fontSize: 14,
                          color: isMe
                              ? Colors.white
                              : (theme.brightness == Brightness.dark
                                    ? Colors.white
                                    : Colors.grey[900]),
                        ),
                      ),
                  ],
                ),
              ),

              // Timestamp + Status indicators
              Padding(
                padding: const EdgeInsets.only(top: 2, right: 4, left: 4),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      timeStr,
                      style: TextStyle(
                        fontSize: 10,
                        color: Colors.grey[550] ?? Colors.grey,
                      ),
                    ),
                    if (isMe && !isDeleted) ...[
                      const SizedBox(width: 4),
                      if (message.status == 'sending')
                        const Icon(
                          Icons.access_time_rounded,
                          size: 10,
                          color: Colors.grey,
                        )
                      else if (message.status == 'failed')
                        const Icon(
                          Icons.error_outline_rounded,
                          size: 10,
                          color: Colors.redAccent,
                        )
                      else
                        Icon(
                          Icons.done_all_rounded,
                          size: 11,
                          color: Colors.indigo[300] ?? Colors.indigoAccent,
                        ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildReplyPreview(BuildContext context) {
    final detail = message.replyToDetail!;
    final theme = Theme.of(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: isMe
            ? Colors.indigo.shade800.withValues(alpha: 0.5)
            : (theme.brightness == Brightness.dark
                  ? Colors.grey.shade900
                  : Colors.grey.shade100),
        borderRadius: BorderRadius.circular(8),
        border: Border(
          left: BorderSide(
            color: isMe ? Colors.white : Colors.indigoAccent,
            width: 3,
          ),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            isMe ? 'You replied' : 'Replied to message',
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.bold,
              color: isMe ? Colors.white70 : Colors.indigoAccent,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            detail.content,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 11,
              color: isMe ? const Color(0xE6FFFFFF) : Colors.grey[600],
            ),
          ),
        ],
      ),
    );
  }
}
