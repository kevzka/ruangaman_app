import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/di/report_scope.dart';
import '../../../../app/router/app_router.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../features/reports/domain/entities/report.dart';
import '../../../../shared/widgets/chat_room_view.dart';
import '../state/teacher_chat_room_controller.dart';
import '../widgets/teacher_chat_room_header.dart';

/// Ruang Chat Guru.
/// Sumber desain: Figma `antiBully` -> prototype Guru (frame `G6`) dan
/// `G6 - Balasan Terkirim` (360 x 800).
///
/// Data diambil dari Supabase:
/// - Laporan & pesan dibaca lewat view bermasking (`reports_masked`,
///   `report_messages_masked`).
/// - Balasan dikirim lewat RPC `teacher_reply_and_claim` (otomatis mengklaim
///   laporan bila belum ada guru yang menanganinya).
/// - Perubahan status memakai RPC `teacher_update_report_status`.
/// - Pesan baru diterima realtime.
class TeacherChatRoomPage extends StatefulWidget {
  const TeacherChatRoomPage({super.key, this.ticketCode = 'RA-7K4Q-92XM'});

  final String ticketCode;

  @override
  State<TeacherChatRoomPage> createState() => _TeacherChatRoomPageState();
}

class _TeacherChatRoomPageState extends State<TeacherChatRoomPage> {
  final TextEditingController _composerController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  late final TeacherChatRoomController _controller;
  String? _lastReadErrorShown;

  @override
  void initState() {
    super.initState();
    _controller = TeacherChatRoomController(
      ReportScope.read(context).repository,
    );
    _controller.addListener(_onChanged);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _controller.start(ticketCode: widget.ticketCode);
    });
  }

  void _onChanged() {
    if (!mounted) return;
    setState(() {});
    _scrollToBottom();

    final String? readError = _controller.readErrorMessage;
    if (readError != null && readError != _lastReadErrorShown) {
      _lastReadErrorShown = readError;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        ScaffoldMessenger.maybeOf(context)?.showSnackBar(
          SnackBar(content: Text('Status baca gagal disimpan: $readError')),
        );
      });
    } else if (readError == null) {
      _lastReadErrorShown = null;
    }
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scrollController.hasClients) return;
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOut,
      );
    });
  }

  @override
  void dispose() {
    _controller.removeListener(_onChanged);
    _controller.dispose();
    _composerController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _sendMessage(String text) async {
    final String value = text.trim();
    if (value.isEmpty) return;
    _composerController.clear();
    final bool sent = await _controller.reply(value);
    if (!mounted) return;
    if (sent) return;
    final String? error = _controller.errorMessage;
    if (error != null) {
      _showError(error);
    }
  }

  void _showError(String message) {
    showModalBottomSheet<void>(
      context: context,
      useSafeArea: true,
      backgroundColor: AppColors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (BuildContext sheetContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.s24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  _controller.isClaimedByOtherTeacher
                      ? 'Laporan sudah ditangani guru lain'
                      : 'Balasan gagal dikirim',
                  style: AppTextStyles.h2,
                ),
                const SizedBox(height: AppSpacing.s8),
                Text(
                  message,
                  style: AppTextStyles.body.copyWith(
                    color: AppColors.textSecondary,
                  ),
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
          ),
        );
      },
    );
  }

  Future<void> _pickStatus() async {
    final TeacherChatStatus? picked =
        await showModalBottomSheet<TeacherChatStatus>(
          context: context,
          useSafeArea: true,
          backgroundColor: AppColors.white,
          shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
          ),
          builder: (BuildContext context) {
            return SafeArea(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  const SizedBox(height: AppSpacing.s16),
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: AppColors.border,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.s16),
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.side,
                    ),
                    child: Text('Ubah status laporan', style: AppTextStyles.h2),
                  ),
                  const SizedBox(height: AppSpacing.s12),
                  for (final TeacherChatStatus option
                      in TeacherChatStatus.values) ...<Widget>[
                    ListTile(
                      title: Text(option.label, style: AppTextStyles.body),
                      trailing: option == _chatStatus()
                          ? Icon(Icons.check_rounded, color: option.color)
                          : null,
                      onTap: () => Navigator.of(context).pop(option),
                    ),
                  ],
                  const SizedBox(height: AppSpacing.s8),
                ],
              ),
            );
          },
        );

    if (picked == null) return;

    final ReportStatus? target = _toReportStatus(picked);
    if (target == null) return;

    final bool ok = await _controller.updateStatus(target);
    if (!mounted) return;
    if (ok) return;
    final String? error = _controller.errorMessage;
    if (error != null) {
      _showError(error);
    }
  }

  void _showMenu() {
    showModalBottomSheet<void>(
      context: context,
      useSafeArea: true,
      backgroundColor: AppColors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (BuildContext context) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              ListTile(
                title: Text('Ringkasan laporan', style: AppTextStyles.body),
                onTap: () => Navigator.of(context).pop(),
              ),
              ListTile(
                title: Text('Tandai sudah dibaca', style: AppTextStyles.body),
                onTap: () async {
                  Navigator.of(context).pop();
                  await _controller.markAsRead();
                },
              ),
              ListTile(
                title: Text('Tutup laporan', style: AppTextStyles.body),
                onTap: () => Navigator.of(context).pop(),
              ),
              const SizedBox(height: AppSpacing.s8),
            ],
          ),
        );
      },
    );
  }

  /// Status thread saat ini dalam bentuk badge prototype.
  TeacherChatStatus _chatStatus() {
    final Report? report = _controller.report;
    if (report == null) return TeacherChatStatus.baru;
    if (report.status.isFinished) return TeacherChatStatus.selesai;
    if (report.isClaimed || report.status == ReportStatus.inProgress) {
      return TeacherChatStatus.diproses;
    }
    return TeacherChatStatus.baru;
  }

  /// Pemetaan badge prototype ke status database.
  ReportStatus? _toReportStatus(TeacherChatStatus status) {
    switch (status) {
      case TeacherChatStatus.baru:
        return ReportStatus.open;
      case TeacherChatStatus.diproses:
        return ReportStatus.inProgress;
      case TeacherChatStatus.selesai:
        return ReportStatus.resolved;
    }
  }

  @override
  Widget build(BuildContext context) {
    final Report? report = _controller.report;

    return ChatRoomView(
      header: TeacherChatRoomHeader(
        ticketCode: report?.ticketCode ?? widget.ticketCode,
        status: _chatStatus(),
        studentName: report?.displayStudentName,
        onBack: () => context.pop(),
        onStatusTap: _pickStatus,
        onMenuTap: _showMenu,
      ),
      scrollController: _scrollController,
      messages: _controller.messages,
      isOtherTyping: _controller.isOtherTyping,
      typingErrorMessage: _controller.typingErrorMessage,
      isLoading:
          (_controller.isLoading && report == null) ||
          (_controller.isLoadingMessages &&
              report != null &&
              _controller.messages.isEmpty),
      isNotFound: report == null,
      isTeacherView: true,
      emptyState: _controller.messagesError == null
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.s24),
                child: Text(
                  'Belum ada pesan pada percakapan ini.',
                  textAlign: TextAlign.center,
                  style: AppTextStyles.body.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
            )
          : Center(
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.s24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Text(
                      'Gagal memuat pesan: ${_controller.messagesError}',
                      textAlign: TextAlign.center,
                      style: AppTextStyles.body.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.s12),
                    TextButton(
                      onPressed: _controller.retryMessages,
                      child: const Text('Coba lagi'),
                    ),
                  ],
                ),
              ),
            ),
      notFoundState: _buildNotFound(),
      quickReplyLabels: const <String>[
        'Terima kasih',
        'Kamu aman di sini',
        'Ceritakan lebih lanjut',
        'Bisa bertemu langsung',
      ],
      onQuickReplySelected: _sendMessage,
      composerController: _composerController,
      onComposerChanged: _controller.onComposerChanged,
      onSend: () => _sendMessage(_composerController.text),
      messageTopPadding: AppSpacing.s12,
      useSafeArea: true,
    );
  }

  Widget _buildNotFound() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.s24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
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
                  'Laporan tidak tersedia atau sudah ditangani guru lain.',
              textAlign: TextAlign.center,
              style: AppTextStyles.body.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: AppSpacing.s24),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: () => context.go(AppRoutes.teacher),
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  minimumSize: const Size.fromHeight(48),
                ),
                child: const Text('Kembali ke Beranda'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
