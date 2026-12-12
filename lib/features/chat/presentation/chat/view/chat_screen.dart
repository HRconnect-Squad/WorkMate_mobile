import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../../core/presentation/design_system/components/app_bar.dart';
import '../../../../../core/presentation/design_system/components/custom_chat_bar_message.dart';
import '../../../../../core/presentation/design_system/theme/helper/snackbar_helper.dart';
import '../../../../../core/presentation/design_system/theme/helper/theme_extention.dart';
import '../../../domain/entity/chat_contact.dart';
import '../logic/chat_cubit.dart';
import '../logic/chat_state.dart';
import 'widget/message_bubble.dart';

class ChatScreen extends StatefulWidget {
  final ChatContact contact;
  const ChatScreen({super.key, required this.contact});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final _controller = TextEditingController();
  final _scroll = ScrollController();

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_onScroll);
  }

  @override
  void dispose() {
    _controller.dispose();
    _scroll.dispose();
    super.dispose();
  }

  // List is reversed: maxScrollExtent is the oldest messages.
  void _onScroll() {
    if (_scroll.position.extentAfter < 200) {
      context.read<ChatCubit>().loadMore();
    }
  }

  void _send(String text) {
    _controller.clear();
    context.read<ChatCubit>().send(text);
    if (_scroll.hasClients) _scroll.jumpTo(0);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.colors.gray50,
      appBar: CustomAppBar(title: widget.contact.displayName),
      body: Column(
        children: [
          Expanded(
            child: BlocConsumer<ChatCubit, ChatState>(
              listenWhen: (p, c) => c.error != null && p.error != c.error,
              listener: (context, state) {
                SnackBarHelper.showError(context, state.error!);
                context.read<ChatCubit>().clearError();
              },
              builder: (context, state) {
                if (state.isLoading && state.messages.isEmpty) {
                  return const Center(child: CircularProgressIndicator());
                }
                final messages = state.messages.reversed.toList();
                return ListView.builder(
                  controller: _scroll,
                  reverse: true,
                  padding: const EdgeInsets.all(16),
                  itemCount: messages.length + (state.isLoadingMore ? 1 : 0),
                  itemBuilder: (context, i) {
                    if (i >= messages.length) {
                      return const Padding(
                        padding: EdgeInsets.all(8),
                        child: Center(child: CircularProgressIndicator()),
                      );
                    }
                    final m = messages[i];
                    return MessageBubble(
                      message: m,
                      isMine: m.senderId != widget.contact.id,
                    );
                  },
                );
              },
            ),
          ),
          SafeArea(
            top: false,
            child: Container(
              color: context.colors.white,
              padding: const EdgeInsets.all(16),
              child: CustomChatBarMessage(
                messageController: _controller,
                onSend: _send,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
