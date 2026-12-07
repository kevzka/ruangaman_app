import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/app_router.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/app_tokens.dart';
import '../widgets/chat_composer_bar.dart';
import '../widgets/chat_message_bubble.dart';
import '../widgets/chat_quick_reply_bar.dart';
import '../widgets/chat_room_header.dart';

/// Halaman "Ruang Chat" siswa.
/// Sumber desain: Figma `13 Prototype Student App` -> `S6 CHAT - Ruang Chat
/// (Chat Baru)`, `S6 NEW`, `S6 SENT`, `S6 PROC` (360 x 800).
class StudentChatRoomPage extends StatefulWidget {
  const StudentChatRoomPage({
    super.key,
    this.ticketCode = 'RA-7K4Q-92XM',
    this.status = ChatTicketStatus.baru,
    this.messages = const <ChatMessage>[],
  });

  final String ticketCode;
  final ChatTicketStatus status;

  /// Pesan awal (kosong pada state "Chat Baru").
  final List<ChatMessage> messages;

  @override
  State<StudentChatRoomPage> createState() => _StudentChatRoomPageState();
}

class _StudentChatRoomPageState extends State<StudentChatRoomPage> {
  final TextEditingController _composerController = TextEditingController();
  final List<ChatMessage> _messages = <ChatMessage>[];

  @override
  void initState() {
    super.initState();
    _messages.addAll(widget.messages);
  }

  @override
  void dispose() {
    _composerController.dispose();
    super.dispose();
  }

  void _sendMessage(String text) {
    final String value = text.trim();
    if (value.isEmpty) {
      return;
    }
    setState(() {
      _messages.add(
        ChatMessage(text: value, author: ChatMessageAuthor.siswa),
      );
    });
    _composerController.clear();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Column(
        children: <Widget>[
          ChatRoomHeader(
            ticketCode: widget.ticketCode,
            status: widget.status,
            onBack: () => context.go(AppRoutes.studentChat),
          ),
          Expanded(
            child: _messages.isEmpty
                ? const _ChatEmptyState()
                : ListView(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.s16,
                      AppSpacing.s8,
                      AppSpacing.s16,
                      AppSpacing.s16,
                    ),
                    children: <Widget>[
                      for (final ChatMessage message in _messages)
                        ChatMessageBubble(message: message),
                    ],
                  ),
          ),
          ChatQuickReplyBar(onSelected: _sendMessage),
          ChatComposerBar(
            controller: _composerController,
            onSend: () => _sendMessage(_composerController.text),
          ),
        ],
      ),
    );
  }
}

/// State "Chat Baru": belum ada pesan, ajak siswa memulai cerita.
class _ChatEmptyState extends StatelessWidget {
  const _ChatEmptyState();

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.s24,
        AppSpacing.s32,
        AppSpacing.s24,
        AppSpacing.s24,
      ),
      child: Column(
        children: <Widget>[
          Container(
            width: 96,
            height: 96,
            alignment: Alignment.center,
            decoration: const BoxDecoration(
              color: Color(0xFFEAF1F9),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.chat_bubble_rounded,
              color: Color(0xFF3E6A99),
              size: 40,
            ),
          ),
          const SizedBox(height: AppSpacing.s24),
          Text(
            'Mulai cerita di sini',
            textAlign: TextAlign.center,
            style: AppTextStyles.h2,
          ),
          const SizedBox(height: AppSpacing.s16),
          Text(
            'Kirim pesan pertama kamu. Guru BK biasanya membalas dalam satu jam '
            'pada jam sekolah.',
            textAlign: TextAlign.center,
            style: AppTextStyles.body.copyWith(color: AppColors.textSecondary),
          ),
          const SizedBox(height: AppSpacing.s16),
          Text(
            'Percakapan ini rahasia. Kamu menggunakan mode anonim.',
            textAlign: TextAlign.center,
            style: AppTextStyles.small.copyWith(color: AppColors.textSecondary),
          ),
        ],
      ),
    );
  }
}
