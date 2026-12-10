import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_text_styles.dart';
import '../../../core/widgets/state_views.dart';
import '../../../l10n/app_localizations.dart';
import 'report_localizations.dart';
import '../../auth/controllers/auth_controller.dart';
import '../controllers/chat_controller.dart';
import '../models/chat_message_model.dart';
import '../models/conversation_model.dart';
import 'report_user_screen.dart';
import 'chat_participant_profile_screen.dart';

class ChatScreen extends StatefulWidget {
  final ConversationModel conversation;

  const ChatScreen({super.key, required this.conversation});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  late final ChatController _controller;
  final TextEditingController _textController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  bool _canSend = false;
  int _lastMessageCount = 0;

  @override
  void initState() {
    super.initState();
    _controller = ChatController(
      conversation: widget.conversation,
      currentProfileId: context.read<AuthController>().profileId,
    );
    _controller.addListener(_onControllerChanged);
    _controller.initialize();
  }

  void _onControllerChanged() {
    final count = _controller.messages.length;
    if (count != _lastMessageCount) {
      _lastMessageCount = count;
      _scrollToBottom();
    }
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scrollController.hasClients) return;
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOut,
      );
    });
  }

  Future<void> _send() async {
    final text = _textController.text;
    if (text.trim().isEmpty || _controller.isSending) return;

    final error = await _controller.sendMessage(text);
    if (!mounted) return;
    if (error != null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(context.l10n.errorMessage(error))));
      return;
    }
    _textController.clear();
    setState(() => _canSend = false);
    _scrollToBottom();
  }

  @override
  void dispose() {
    _controller.removeListener(_onControllerChanged);
    _controller.dispose();
    _textController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0.5,
        foregroundColor: Theme.of(context).colorScheme.onSurface,
        leading: IconButton(
          tooltip: ReportLocalizations.of(context).t('back'),
          constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
          icon: const Icon(Icons.arrow_back_rounded, size: 24),
          onPressed: () => Navigator.pop(context),
        ),
        titleSpacing: 0,
        title: AnimatedBuilder(
          animation: _controller,
          builder: (context, _) => _buildHeader(),
        ),
        actions: [
          PopupMenuButton<String>(
            tooltip: ReportLocalizations.of(context).t('chatOptions'),
            icon: const Icon(Icons.more_vert_rounded, size: 25),
            color: Theme.of(context).colorScheme.surface,
            iconColor: Theme.of(context).colorScheme.onSurface,
            padding: const EdgeInsets.all(8),
            onSelected: (value) {
              if (value == 'profile') _openParticipantProfile();
              if (value == 'report') _openReportForm();
            },
            itemBuilder: (context) => [
              PopupMenuItem(
                value: 'profile',
                child: Row(
                  children: [
                    const Icon(Icons.person_outline_rounded),
                    const SizedBox(width: 10),
                    Text(ReportLocalizations.of(context).t('viewProfile')),
                  ],
                ),
              ),
              PopupMenuItem(
                value: 'report',
                child: Row(
                  children: [
                    const Icon(Icons.flag_outlined, color: AppColors.error),
                    const SizedBox(width: 10),
                    Text(ReportLocalizations.of(context).t('reportUser')),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
      body: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          return Column(
            children: [
              if (_controller.connectionError != null)
                _buildConnectionBanner(_controller.connectionError!),
              Expanded(child: _buildMessages()),
              _buildComposer(),
            ],
          );
        },
      ),
    );
  }

  void _openReportForm() {
    final participantId = widget.conversation.otherParticipantId;
    if (participantId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(ReportLocalizations.of(context).t('reportUnavailable')),
        ),
      );
      return;
    }
    if (participantId == context.read<AuthController>().profileId) return;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ReportUserScreen(
          reportedUserId: participantId,
          reportedUserName: widget.conversation.otherParticipantName,
        ),
      ),
    );
  }

  void _openParticipantProfile() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ChatParticipantProfileScreen(
          conversationId: widget.conversation.id,
        ),
      ),
    );
  }

  Widget _buildHeader() {
    final name = widget.conversation.otherParticipantName;
    final initials = name.trim().isEmpty ? 'C' : name.trim()[0].toUpperCase();

    String status;
    Color statusColor;
    if (_controller.isConnected) {
      status = context.l10n.t('online');
      statusColor = AppColors.success;
    } else if (_controller.isReconnecting) {
      status = context.l10n.t('connecting');
      statusColor = AppColors.warning;
    } else {
      status = context.l10n.t('offline');
      statusColor = AppColors.textSecondary;
    }

    return Row(
      children: [
        CircleAvatar(
          radius: 19,
          backgroundColor: AppColors.surfaceMuted,
          child: ClipOval(
            child:
                widget.conversation.otherParticipantImage == null ||
                    widget.conversation.otherParticipantImage!.isEmpty
                ? Center(
                    child: Text(
                      initials,
                      style: AppTextStyles.bodyMedium.copyWith(
                        color: AppColors.primaryDark,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  )
                : Image.network(
                    widget.conversation.otherParticipantImage!,
                    width: 38,
                    height: 38,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => Center(
                      child: Text(
                        initials,
                        style: AppTextStyles.bodyMedium.copyWith(
                          color: AppColors.primaryDark,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.bodyMedium.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              Row(
                children: [
                  Container(
                    width: 7,
                    height: 7,
                    decoration: BoxDecoration(
                      color: statusColor,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 5),
                  Text(
                    '$status · ${context.l10n.conversationContext(widget.conversation.productName, widget.conversation.orderId)}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.caption,
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildConnectionBanner(String message) {
    return Container(
      width: double.infinity,
      color: AppColors.warning.withValues(alpha: 0.12),
      padding: const EdgeInsets.fromLTRB(16, 6, 8, 6),
      child: Row(
        children: [
          const Icon(
            Icons.wifi_off_rounded,
            size: 16,
            color: AppColors.warning,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              context.l10n.errorMessage(message),
              style: AppTextStyles.caption,
            ),
          ),
          TextButton(
            onPressed: _controller.retryConnection,
            child: Text(context.l10n.t('retry')),
          ),
        ],
      ),
    );
  }

  Widget _buildMessages() {
    if (_controller.isLoading && _controller.messages.isEmpty) {
      return const LoadingView();
    }
    if (_controller.errorMessage != null && _controller.messages.isEmpty) {
      return ErrorView(
        message: _controller.errorMessage!,
        onRetry: _controller.loadMessages,
      );
    }
    if (_controller.messages.isEmpty) {
      return EmptyView(
        icon: Icons.chat_bubble_outline,
        title: context.l10n.t('startConversation'),
        subtitle: context.l10n.t('startConversationHint'),
      );
    }

    return ListView.builder(
      controller: _scrollController,
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      itemCount: _controller.messages.length,
      itemBuilder: (context, index) {
        final message = _controller.messages[index];
        return _MessageBubble(
          message: message,
          isMine: message.isMine(_controller.currentProfileId),
        );
      },
    );
  }

  Widget _buildComposer() {
    return SafeArea(
      top: false,
      child: Container(
        padding: const EdgeInsets.fromLTRB(12, 8, 8, 8),
        decoration: const BoxDecoration(
          color: AppColors.surface,
          border: Border(top: BorderSide(color: AppColors.border)),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(
              child: TextField(
                controller: _textController,
                minLines: 1,
                maxLines: 4,
                textCapitalization: TextCapitalization.sentences,
                onChanged: (value) {
                  final canSend = value.trim().isNotEmpty;
                  if (canSend != _canSend) setState(() => _canSend = canSend);
                },
                decoration: InputDecoration(
                  hintText: context.l10n.t('writeMessage'),
                  hintStyle: AppTextStyles.bodyMedium.copyWith(
                    color: AppColors.textSecondary,
                  ),
                  filled: true,
                  fillColor: AppColors.background,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(22),
                    borderSide: const BorderSide(color: AppColors.border),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(22),
                    borderSide: const BorderSide(color: AppColors.border),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(22),
                    borderSide: const BorderSide(color: AppColors.primaryDark),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 6),
            IconButton.filled(
              onPressed: _canSend && !_controller.isSending ? _send : null,
              style: IconButton.styleFrom(
                backgroundColor: AppColors.primaryDark,
                disabledBackgroundColor: AppColors.surfaceMuted,
                foregroundColor: AppColors.textOnDark,
                minimumSize: const Size(44, 44),
              ),
              icon: _controller.isSending
                  ? const SizedBox(
                      height: 18,
                      width: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: AppColors.textOnDark,
                      ),
                    )
                  : const Icon(Icons.send_rounded, size: 20),
            ),
          ],
        ),
      ),
    );
  }
}

class _MessageBubble extends StatelessWidget {
  final ChatMessageModel message;
  final bool isMine;

  const _MessageBubble({required this.message, required this.isMine});

  @override
  Widget build(BuildContext context) {
    final maxWidth = MediaQuery.sizeOf(context).width * 0.76;
    final textColor = isMine ? AppColors.textOnDark : AppColors.textPrimary;

    return Align(
      alignment: isMine ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        constraints: BoxConstraints(maxWidth: maxWidth),
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.fromLTRB(12, 9, 12, 7),
        decoration: BoxDecoration(
          color: isMine ? AppColors.primaryDark : AppColors.surface,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(16),
            topRight: const Radius.circular(16),
            bottomLeft: Radius.circular(isMine ? 16 : 4),
            bottomRight: Radius.circular(isMine ? 4 : 16),
          ),
          border: isMine ? null : Border.all(color: AppColors.border),
        ),
        child: Column(
          crossAxisAlignment: isMine
              ? CrossAxisAlignment.end
              : CrossAxisAlignment.start,
          children: [
            Text(
              message.content,
              style: AppTextStyles.bodyMedium.copyWith(color: textColor),
            ),
            const SizedBox(height: 3),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  context.l10n.clockTime(message.sentAt),
                  style: AppTextStyles.caption.copyWith(
                    color: isMine
                        ? AppColors.textOnDark.withValues(alpha: 0.72)
                        : AppColors.textSecondary,
                  ),
                ),
                if (isMine) ...[
                  const SizedBox(width: 4),
                  Icon(
                    message.isRead
                        ? Icons.done_all_rounded
                        : Icons.done_rounded,
                    size: 13,
                    color: AppColors.textOnDark.withValues(alpha: 0.72),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}
