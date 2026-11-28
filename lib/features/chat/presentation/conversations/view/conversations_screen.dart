import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../../core/presentation/design_system/components/app_bar.dart';
import '../../../../../core/presentation/design_system/components/custom_user_chat_tile.dart';
import '../../../../../core/presentation/design_system/theme/helper/snackbar_helper.dart';
import '../../../../../core/presentation/design_system/theme/helper/theme_extention.dart';
import '../../../../../core/presentation/routes/route_names.dart';
import '../../mapper/chat_time_formatter.dart';
import '../logic/conversations_cubit.dart';
import '../logic/conversations_state.dart';

class ConversationsScreen extends StatelessWidget {
  const ConversationsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.colors.white,
      appBar: CustomAppBar(title: 'messages'.tr()),
      body: BlocConsumer<ConversationsCubit, ConversationsState>(
        listenWhen: (p, c) => c.error != null && p.error != c.error,
        listener: (context, state) {
          SnackBarHelper.showError(context, state.error!);
          context.read<ConversationsCubit>().clearError();
        },
        builder: (context, state) {
          if (state.isLoading && state.conversations.isEmpty) {
            return const Center(child: CircularProgressIndicator());
          }
          return RefreshIndicator(
            onRefresh: () => context.read<ConversationsCubit>().refresh(),
            child: state.conversations.isEmpty
                ? ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    children: [
                      SizedBox(
                        height: MediaQuery.of(context).size.height * 0.6,
                        child: Center(child: Text('no_conversations'.tr())),
                      ),
                    ],
                  )
                : NotificationListener<ScrollNotification>(
                    onNotification: (n) {
                      if (n.metrics.extentAfter < 200) {
                        context.read<ConversationsCubit>().loadMore();
                      }
                      return false;
                    },
                    child: ListView.builder(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      itemCount: state.conversations.length +
                          (state.isLoadingMore ? 1 : 0),
                      itemBuilder: (context, i) {
                        if (i >= state.conversations.length) {
                          return const Padding(
                            padding: EdgeInsets.all(16),
                            child: Center(child: CircularProgressIndicator()),
                          );
                        }
                        final c = state.conversations[i];
                        return CustomUserChatTile(
                          imageUrl: c.contact.profileImage ?? '',
                          title: c.contact.displayName,
                          subtitle: c.lastMessage.text,
                          timeMessage:
                              ChatTimeFormatter.time(c.lastMessage.createdAt),
                          messageCount: c.unreadCount,
                          onTap: () async {
                            final cubit = context.read<ConversationsCubit>();
                            cubit.markReadLocally(c.contact.id);
                            await context.push(RouteNames.chatRoom,
                                extra: c.contact);
                            cubit.refresh();
                          },
                        );
                      },
                    ),
                  ),
          );
        },
      ),
    );
  }
}
