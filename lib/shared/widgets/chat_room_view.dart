import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../core/theme/app_tokens.dart';
import '../../features/reports/domain/entities/report.dart';

/// Shared chat layout and presentation for student and teacher chat rooms.
class ChatRoomView extends StatelessWidget {
  const ChatRoomView({
    super.key,
    required this.header,
    required this.scrollController,
    required this.messages,
    required this.isLoading,
    required this.isNotFound,
    required this.isTeacherView,
    required this.emptyState,
    required this.notFoundState,
    required this.quickReplyLabels,
    required this.onQuickReplySelected,
    required this.composerController,
    required this.onSend,
    this.isOtherTyping = false,
    this.typingErrorMessage,
    this.onComposerChanged,
    this.messageTopPadding = AppSpacing.s8,
    this.useSafeArea = false,
  });

  final Widget header;
  final ScrollController scrollController;
  final List<ReportMessage> messages;
  final bool isLoading;
  final bool isNotFound;
  final bool isTeacherView;
  final Widget emptyState;
  final Widget notFoundState;
  final List<String> quickReplyLabels;
  final ValueChanged<String> onQuickReplySelected;
  final TextEditingController composerController;
  final VoidCallback onSend;
  final bool isOtherTyping;
  final String? typingErrorMessage;
  final ValueChanged<String>? onComposerChanged;
  final double messageTopPadding;
  final bool useSafeArea;

  @override
  Widget build(BuildContext context) {
    final Widget content = Column(
      children: <Widget>[
        header,
        Expanded(child: _buildMessageBody()),
        _QuickReplyBar(
          labels: quickReplyLabels,
          onSelected: onQuickReplySelected,
        ),
        if (typingErrorMessage != null)
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.s16,
              vertical: AppSpacing.s4,
            ),
            child: Text(
              typingErrorMessage!,
              style: AppTextStyles.small.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
          ),
        _ChatComposer(
          controller: composerController,
          onSend: onSend,
          onChanged: onComposerChanged,
        ),
      ],
    );

    return Scaffold(
      backgroundColor: AppColors.background,
      body: useSafeArea ? SafeArea(bottom: false, child: content) : content,
    );
  }

  Widget _buildMessageBody() {
    if (isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (isNotFound) {
      return notFoundState;
    }

    if (messages.isEmpty && !isOtherTyping) {
      return emptyState;
    }

    return ListView(
      controller: scrollController,
      padding: EdgeInsets.fromLTRB(
        AppSpacing.s16,
        messageTopPadding,
        AppSpacing.s16,
        AppSpacing.s8,
      ),
      children: <Widget>[
        if (messages.isEmpty)
          emptyState
        else
          for (final ReportMessage message in messages)
            _ChatMessageBubble(message: message, isTeacherView: isTeacherView),
        if (isOtherTyping) const _TypingBubble(),
      ],
    );
  }
}

class _TypingBubble extends StatelessWidget {
  const _TypingBubble();

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        constraints: const BoxConstraints(maxWidth: 260),
        margin: const EdgeInsets.symmetric(vertical: AppSpacing.s4),
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.s16,
          vertical: AppSpacing.s12,
        ),
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(AppRadius.card),
          border: Border.all(color: const Color(0xFFE3E8EE)),
        ),
        child: Text(
          'Mengetik...',
          style: AppTextStyles.small.copyWith(
            color: AppColors.textSecondary,
            fontStyle: FontStyle.italic,
          ),
        ),
      ),
    );
  }
}

class _ChatMessageBubble extends StatelessWidget {
  const _ChatMessageBubble({
    required this.message,
    required this.isTeacherView,
  });

  final ReportMessage message;
  final bool isTeacherView;

  @override
  Widget build(BuildContext context) {
    final bool isOwnMessage = message.isFromTeacher == isTeacherView;
    final MessageDeliveryStatus? deliveryStatus = isOwnMessage
        ? message.deliveryStatus
        : null;

    return Align(
      alignment: isOwnMessage ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        constraints: const BoxConstraints(maxWidth: 260),
        margin: const EdgeInsets.symmetric(vertical: AppSpacing.s4),
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.s16,
          vertical: AppSpacing.s12,
        ),
        decoration: BoxDecoration(
          color: isOwnMessage ? const Color(0xFFEAF1F9) : AppColors.white,
          borderRadius: BorderRadius.circular(AppRadius.card),
          border: isOwnMessage
              ? null
              : Border.all(color: const Color(0xFFE3E8EE)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Text(message.content, style: AppTextStyles.body),
            const SizedBox(height: AppSpacing.s4),
            Align(
              alignment: Alignment.bottomRight,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Text(
                    _timeLabel,
                    style: AppTextStyles.small.copyWith(
                      color: AppColors.textSecondary,
                      fontSize: 10,
                    ),
                  ),
                  if (deliveryStatus != null) ...<Widget>[
                    const SizedBox(width: AppSpacing.s4),
                    _DeliveryIndicator(status: deliveryStatus),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  String get _timeLabel {
    final DateTime time = message.createdAt.toLocal();
    final String hour = time.hour.toString().padLeft(2, '0');
    final String minute = time.minute.toString().padLeft(2, '0');
    return '$hour:$minute';
  }
}

class _DeliveryIndicator extends StatelessWidget {
  const _DeliveryIndicator({required this.status});

  final MessageDeliveryStatus status;

  @override
  Widget build(BuildContext context) {
    switch (status) {
      case MessageDeliveryStatus.sending:
        return Semantics(
          label: 'Pesan sedang dikirim',
          child: const SizedBox(
            width: 12,
            height: 12,
            child: CircularProgressIndicator(
              strokeWidth: 1.6,
              color: AppColors.textSecondary,
            ),
          ),
        );
      case MessageDeliveryStatus.sent:
        return Semantics(
          label: 'Pesan terkirim',
          child: const Icon(
            Icons.check_rounded,
            size: 14,
            color: AppColors.textSecondary,
          ),
        );
      case MessageDeliveryStatus.failed:
        return Semantics(
          label: 'Pesan gagal dikirim',
          child: const Icon(
            Icons.error_outline_rounded,
            size: 14,
            color: Color(0xFFD9534F),
          ),
        );
    }
  }
}

class _QuickReplyBar extends StatelessWidget {
  const _QuickReplyBar({required this.labels, required this.onSelected});

  final List<String> labels;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      color: AppColors.background,
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.s12,
        AppSpacing.s8,
        AppSpacing.s12,
        AppSpacing.s8,
      ),
      child: Wrap(
        spacing: AppSpacing.s8,
        runSpacing: AppSpacing.s8,
        children: <Widget>[
          for (final String label in labels)
            InkWell(
              onTap: () => onSelected(label),
              borderRadius: BorderRadius.circular(AppRadius.pill),
              child: Container(
                constraints: const BoxConstraints(minHeight: 44),
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.s12,
                  vertical: AppSpacing.s8,
                ),
                decoration: BoxDecoration(
                  color: AppColors.white,
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                  border: Border.all(color: AppColors.primary),
                ),
                child: Center(
                  widthFactor: 1,
                  child: Text(
                    label,
                    textAlign: TextAlign.center,
                    style: AppTextStyles.small.copyWith(
                      color: AppColors.primary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _ChatComposer extends StatefulWidget {
  const _ChatComposer({
    required this.controller,
    required this.onSend,
    this.onChanged,
  });

  final TextEditingController controller;
  final VoidCallback onSend;
  final ValueChanged<String>? onChanged;

  @override
  State<_ChatComposer> createState() => _ChatComposerState();
}

class _ChatComposerState extends State<_ChatComposer> {
  bool _hasText = false;

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_onChanged);
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onChanged);
    super.dispose();
  }

  void _onChanged() {
    final bool hasText = widget.controller.text.trim().isNotEmpty;
    if (hasText != _hasText) {
      setState(() => _hasText = hasText);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.white,
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.s12,
        AppSpacing.s12,
        AppSpacing.s16,
        AppSpacing.s12,
      ),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Container(
              constraints: const BoxConstraints(minHeight: 44),
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.s16,
                vertical: AppSpacing.s12,
              ),
              decoration: BoxDecoration(
                color: const Color(0xFFF1F3F6),
                borderRadius: BorderRadius.circular(AppRadius.pill),
              ),
              child: TextField(
                controller: widget.controller,
                onChanged: widget.onChanged,
                minLines: 1,
                maxLines: 4,
                style: AppTextStyles.body,
                decoration: InputDecoration(
                  isDense: true,
                  filled: false,
                  hintText: 'Tulis pesanmu di sini...',
                  hintStyle: AppTextStyles.body.copyWith(color: AppColors.hint),
                  contentPadding: EdgeInsets.zero,
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                ),
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.s12),
          InkWell(
            onTap: widget.onSend,
            borderRadius: BorderRadius.circular(AppRadius.pill),
            child: Container(
              width: 44,
              height: 44,
              alignment: Alignment.center,
              decoration: const BoxDecoration(
                color: Color(0xFF3E6A99),
                shape: BoxShape.circle,
              ),
              child: Icon(
                _hasText
                    ? Icons.arrow_upward_rounded
                    : Icons.keyboard_arrow_down_rounded,
                color: AppColors.white,
                size: 22,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
