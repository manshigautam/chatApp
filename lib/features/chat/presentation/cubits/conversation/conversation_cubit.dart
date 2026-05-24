import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:equatable/equatable.dart';
import '../../../data/models/conversation_model.dart';
import '../../../data/repositories/chat_repository.dart';

part 'conversation_state.dart';

class ConversationCubit extends Cubit<ConversationState> {
  final ChatRepository _chatRepository;

  ConversationCubit(this._chatRepository) : super(ConversationInitial());

  Future<void> loadConversations() async {
    emit(ConversationLoading());
    try {
      final conversations = await _chatRepository.getConversations();
      emit(ConversationLoaded(conversations));
    } catch (e) {
      emit(ConversationError(e.toString()));
    }
  }
}
