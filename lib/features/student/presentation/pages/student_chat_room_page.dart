import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/di/report_scope.dart';
import '../../../../app/router/app_router.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../features/reports/domain/entities/report.dart';
import '../../../../features/reports/presentation/state/chat_room_controller.dart';
import '../widgets/chat_composer_bar.dart';
import '../widgets/chat_message_bubble.dart';
import '../widgets/chat_quick_reply_bar.dart';
import '../widgets/chat_room_header.dart';

/// Halaman "Ruang Chat" siswa (S6).
/// Sumber desain: Figma `13 Prototype Student App` -> `S6 CHAT - Ruang Chat
/// (Chat Baru)`, `S6 NEW`, `S6 SENT`, `S6 PROC` (360 x 800).
///
/// Data diambil dari database (view bermasking `reports_masked` &
/// `report_messages_masked`) dan diperbarui realtime lewat Supabase.
class StudentChatRoomPage extends StatefulWidget {
  const StudentChatRoomPage({
    super.key,
    this.ticketCode = 'RA-7K4Q-92XM',
    this.reportId,
  });

  final String ticketCode;
  final String? reportId;

  @override
  State<StudentChatRoomPage> createState() => _StudentChatRoomPageState();
}

class _StudentChatRoomPageState extends State<StudentChatRoomPage> {
  final TextEditingController _composerController = TextEditingController();
  late final ChatRoomController _controller;

  @override
  void initState() {
    super.initState();
    _controller = ChatRoomController(ReportScope.read(context).repository);
    _controller.addListener(_onControllerChanged);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _controller.start(
        ticketCode: widget.ticketCode,
        reportId: widget.reportId,
      );
    });
  }

  void _onControllerChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _controller.removeListener(_onControllerChanged);
    _controller.dispose();
    _composerController.dispose();
    super.dispose();
  }

  Future<void> _sendMessage(String text) async {
    final String value = text.trim();
    if (value.isEmpty) return;
    final bool sent = await _controller.send(value);
    if (!mounted) return;
    if (sent) {
      _composerController.clear();
      return;
    }
    final String? error = _controller.errorMessage;
    if (error != null) {
      _showError(error);
    }
  }

  void _showError(String message) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.card)),
      ),
      builder: (BuildContext sheetContext) {
        return Padding(
          padding: const EdgeInsets.all(AppSpacing.s24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text('Pesan gagal dikirim', style: AppTextStyles.h2),
              const SizedBox(height: AppSpacing.s8),
              Text(
                message,
                style: AppTextStyles.body.copyWith(color: AppColors.textSecondary),
              ),
              const SizedBox(height: AppSpacing.s24),
              SizedBox(
                width: double.infinity,
                child: TextButton(
                  onPressed: () => Navigator.of(sheetContext).pop(),
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.primary,
                    minimumSize: const Size.fromHeight(44),
                  ),
                  child: const Text('Tutup'),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final Report? report = _controller.report;
    final ChatTicketStatus status = _statusFor(report);

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Column(
        children: <Widget>[
          ChatRoomHeader(
            ticketCode: report?.ticketCode ?? widget.ticketCode,
            status: status,
            onBack: () => context.go(AppRoutes.studentChat),
          ),
          Expanded(child: _buildBody(report)),
          ChatQuickReplyBar(onSelected: _sendMessage),
          ChatComposerBar(
            controller: _composerController,
            onSend: () => _sendMessage(_composerController.text),
            isSending: _controller.isSending,
          ),
        ],
      ),
    );
  }

  Widget _buildBody(Report? report) {
    if (_controller.isLoading && report == null) {
      return const Center(child: CircularProgressIndicator());
    }

    if (report == null) {
      return _buildNotFound();
    }

    final List<ReportMessage> messages = _controller.messages;
    if (messages.isEmpty) {
      return const _ChatEmptyState();
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.s16,
        AppSpacing.s8,
        AppSpacing.s16,
        AppSpacing.s8,
      ),
      children: <Widget>[
        for (final ReportMessage message in messages)
          ChatMessageBubble(
            text: message.content,
            isFromTeacher: message.isFromTeacher,
            senderName: message.displaySenderName,
          ),
      ],
    );
  }

  Widget _buildNotFound() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppSpacing.s24),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: <Widget>[
          const Icon(
            Icons.search_off_rounded,
            color: AppColors.textSecondary,
            size: 40,
          ),
          const SizedBox(height: AppSpacing.s16),
          Text('Laporan tidak ditemukan', style: AppTextStyles.h2),
          const SizedBox(height: AppSpacing.s8),
          Text(
            _controller.errorMessage ??
                'Kode tiket tidak valid atau bukan milik akun ini.',
            textAlign: TextAlign.center,
            style: AppTextStyles.body.copyWith(color: AppColors.textSecondary),
          ),
          const SizedBox(height: AppSpacing.s24),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: () => context.go(AppRoutes.studentChat),
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.primary,
                minimumSize: const Size.fromHeight(48),
              ),
              child: const Text('Kembali ke Masuk Chat'),
            ),
          ),
        ],
      ),
    );
  }

  ChatTicketStatus _statusFor(Report? report) {
    if (report == null) return ChatTicketStatus.baru;
    switch (report.status) {
      case ReportStatus.open:
        return ChatTicketStatus.baru;
      case ReportStatus.claimed:
      case ReportStatus.inProgress:
        return ChatTicketStatus.diproses;
      case ReportStatus.resolved:
      case ReportStatus.closed:
        return ChatTicketStatus.selesai;
    }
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
            'Kirim pesan pertama kamu. Guru biasanya membalas dalam satu jam '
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
