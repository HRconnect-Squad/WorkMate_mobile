import 'dart:async';

import '../../../../../core/presentation/base_viewmodel/base_cubit.dart';
import '../../../../../core/presentation/mapper/failure_ui_mapper.dart';
import '../../../domain/entity/message.dart';
import '../../../domain/usecase/get_conversations_usecase.dart';
import '../../../domain/usecase/watch_chat_connected_usecase.dart';
import '../../../domain/usecase/watch_incoming_messages_usecase.dart';
import 'conversations_state.dart';

class ConversationsCubit extends BaseCubit<ConversationsState> {
  final GetConversationsUseCase _getConversations;
  final WatchIncomingMessagesUseCase _watchIncoming;
  final WatchChatConnectedUseCase _watchConnected;

  StreamSubscription<Message>? _incomingSub;
  StreamSubscription<void>? _connectedSub;

  ConversationsCubit({
    required GetConversationsUseCase getConversationsUseCase,
    required WatchIncomingMessagesUseCase watchIncomingMessagesUseCase,
    required WatchChatConnectedUseCase watchChatConnectedUseCase,
  })  : _getConversations = getConversationsUseCase,
        _watchIncoming = watchIncomingMessagesUseCase,
        _watchConnected = watchChatConnectedUseCase,
        super(const ConversationsState());

  Future<void> load() async {
    _listen();
    await _fetch(page: 1);
  }

  Future<void> refresh() => _fetch(page: 1, silent: true);

  Future<void> loadMore() async {
    if (state.isLoadingMore || state.isLoading || !state.hasMore) return;
    await _fetch(page: state.page + 1);
  }

  /// Called by the chat screen when a conversation was opened/read.
  void markReadLocally(int contactId) {
    updateState((s) => s.copyWith(
          conversations: [
            for (final c in s.conversations)
              if (c.contact.id == contactId) c.copyWith(unreadCount: 0) else c,
          ],
        ));
  }

  void clearError() => updateState((s) => s.copyWith(clearError: true));

  Future<void> _fetch({required int page, bool silent = false}) async {
    await execute(
      onLoading: () => updateState((s) => s.copyWith(
            isLoading: page == 1 && !silent,
            isLoadingMore: page > 1,
            clearError: true,
          )),
      call: () => _getConversations(page: page),
      onSuccess: (result) => updateState((s) => s.copyWith(
            isLoading: false,
            isLoadingMore: false,
            conversations:
                page == 1 ? result.items : [...s.conversations, ...result.items],
            page: result.currentPage,
            hasMore: result.hasMore,
          )),
      onError: (failure) => updateState((s) => s.copyWith(
            isLoading: false,
            isLoadingMore: false,
            error: FailureUiMapper.map(failure),
          )),
    );
  }

  void _listen() {
    _incomingSub ??= _watchIncoming().listen(_onIncoming);
    // After a socket reconnect we may have missed messages.
    _connectedSub ??= _watchConnected().listen((_) => refresh());
  }

  void _onIncoming(Message message) {
    final index = state.conversations
        .indexWhere((c) => c.contact.id == message.senderId);
    if (index == -1) {
      // Unknown contact: reload to get its details.
      refresh();
      return;
    }
    final current = state.conversations[index];
    final updated = current.copyWith(
      lastMessage: message,
      unreadCount: current.unreadCount + 1,
    );
    final list = [...state.conversations]..removeAt(index);
    updateState((s) => s.copyWith(conversations: [updated, ...list]));
  }

  @override
  Future<void> close() {
    _incomingSub?.cancel();
    _connectedSub?.cancel();
    return super.close();
  }
}
