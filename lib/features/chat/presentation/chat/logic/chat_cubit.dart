import 'dart:async';

import '../../../../../core/presentation/base_viewmodel/base_cubit.dart';
import '../../../../../core/presentation/mapper/failure_ui_mapper.dart';
import '../../../domain/entity/message.dart';
import '../../../domain/usecase/get_conversation_messages_usecase.dart';
import '../../../domain/usecase/mark_conversation_read_usecase.dart';
import '../../../domain/usecase/send_message_usecase.dart';
import '../../../domain/usecase/watch_chat_connected_usecase.dart';
import '../../../domain/usecase/watch_incoming_messages_usecase.dart';
import 'chat_state.dart';

class ChatCubit extends BaseCubit<ChatState> {
  final int contactId;
  final GetConversationMessagesUseCase _getMessages;
  final SendMessageUseCase _sendMessage;
  final MarkConversationReadUseCase _markRead;
  final WatchIncomingMessagesUseCase _watchIncoming;
  final WatchChatConnectedUseCase _watchConnected;

  StreamSubscription<Message>? _incomingSub;
  StreamSubscription<void>? _connectedSub;

  ChatCubit({
    required this.contactId,
    required GetConversationMessagesUseCase getMessagesUseCase,
    required SendMessageUseCase sendMessageUseCase,
    required MarkConversationReadUseCase markConversationReadUseCase,
    required WatchIncomingMessagesUseCase watchIncomingMessagesUseCase,
    required WatchChatConnectedUseCase watchChatConnectedUseCase,
  })  : _getMessages = getMessagesUseCase,
        _sendMessage = sendMessageUseCase,
        _markRead = markConversationReadUseCase,
        _watchIncoming = watchIncomingMessagesUseCase,
        _watchConnected = watchChatConnectedUseCase,
        super(const ChatState());

  Future<void> load() async {
    _incomingSub ??= _watchIncoming().listen(_onIncoming);
    _connectedSub ??= _watchConnected().listen((_) => _fetch(page: 1, silent: true));
    await _fetch(page: 1);
    await _markRead(contactId);
  }

  /// Loads the next (older) page.
  Future<void> loadMore() async {
    if (state.isLoadingMore || state.isLoading || !state.hasMore) return;
    await _fetch(page: state.page + 1);
  }

  Future<void> send(String text) async {
    if (state.isSending) return;
    await execute(
      onLoading: () =>
          updateState((s) => s.copyWith(isSending: true, clearError: true)),
      call: () => _sendMessage(receiverId: contactId, text: text),
      onSuccess: (message) => updateState((s) =>
          s.copyWith(isSending: false, messages: _merge(s.messages, [message]))),
      onError: (failure) => updateState((s) => s.copyWith(
            isSending: false,
            error: FailureUiMapper.map(failure),
          )),
    );
  }

  void clearError() => updateState((s) => s.copyWith(clearError: true));

  Future<void> _fetch({required int page, bool silent = false}) async {
    await execute(
      onLoading: () => updateState((s) => s.copyWith(
            isLoading: page == 1 && !silent,
            isLoadingMore: page > 1,
            clearError: true,
          )),
      call: () => _getMessages(contactId: contactId, page: page),
      onSuccess: (result) => updateState((s) => s.copyWith(
            isLoading: false,
            isLoadingMore: false,
            messages: _merge(s.messages, result.items),
            page: page == 1 && silent ? s.page : result.currentPage,
            hasMore: page == 1 && silent ? s.hasMore : result.hasMore,
          )),
      onError: (failure) => updateState((s) => s.copyWith(
            isLoading: false,
            isLoadingMore: false,
            error: FailureUiMapper.map(failure),
          )),
    );
  }

  void _onIncoming(Message message) {
    if (message.senderId != contactId) return;
    updateState((s) => s.copyWith(messages: _merge(s.messages, [message])));
    _markRead(contactId);
  }

  /// De-duplicates by id and keeps oldest-first order regardless of the
  /// order the API returns.
  List<Message> _merge(List<Message> current, List<Message> incoming) {
    final byId = {for (final m in current) m.id: m};
    for (final m in incoming) {
      byId[m.id] = m;
    }
    return byId.values.toList()
      ..sort((a, b) {
        final c = a.createdAt.compareTo(b.createdAt);
        return c != 0 ? c : a.id.compareTo(b.id);
      });
  }

  @override
  Future<void> close() {
    _incomingSub?.cancel();
    _connectedSub?.cancel();
    return super.close();
  }
}
