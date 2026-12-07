import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/app_router.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../shared/widgets/bottom_nav.dart';
import '../widgets/teacher_chat_bubble.dart';
import '../widgets/teacher_chat_composer_bar.dart';
import '../widgets/teacher_chat_room_header.dart';
import '../widgets/teacher_quick_reply_bar.dart';

/// Ruang Chat Guru.
/// Sumber desain: Figma `antiBully` -> prototype Guru (frame `G6`) dan
/// `G6 - Balasan Terkirim` (360 x 800).
///
/// Catatan: halaman ini masih UI-first. Pesan dan status tiket belum
/// tersambung ke database, seluruh data masih contoh di memori lokal.
class TeacherChatRoomPage extends StatefulWidget {
  const TeacherChatRoomPage({
    super.key,
    this.ticketCode = 'RA-7K4Q-92XM',
    this.status = TeacherChatStatus.diproses,
    this.messages = const <TeacherChatMessage>[],
  });

  final String ticketCode;
  final TeacherChatStatus status;
  final List<TeacherChatMessage> messages;

  @override
  State<TeacherChatRoomPage> createState() => _TeacherChatRoomPageState();
}

class _TeacherChatRoomPageState extends State<TeacherChatRoomPage> {
  final TextEditingController _composerController = TextEditingController();
  final List<TeacherChatMessage> _messages = <TeacherChatMessage>[];
  late TeacherChatStatus _status = widget.status;

  static final List<TeacherChatMessage> _defaultMessages = <TeacherChatMessage>[
    TeacherChatMessage(
      text: 'Status laporan diubah menjadi Diproses.',
      author: TeacherChatAuthor.guru,
      isSystem: true,
    ),
    TeacherChatMessage(
      text: 'Halo Bu, saya diganggu di kelas kemarin.',
      author: TeacherChatAuthor.siswa,
    ),
    TeacherChatMessage(
      text: 'Halo, saya Bu Rina. Terima kasih sudah menghubungi. Kamu aman '
          'di sini, boleh cerita pelan-pelan.',
      author: TeacherChatAuthor.guru,
    ),
    TeacherChatMessage(
      text: 'Mereka terus mengejek saya. Satu teman juga ikut, jadi saya '
          'tidak mau sendirian.',
      author: TeacherChatAuthor.siswa,
    ),
    TeacherChatMessage(
      text: 'Terima kasih sudah berani bercerita. Aku akan menindaklanjuti '
          'laporan ini dan besok pagi aku temui kelasmu.',
      author: TeacherChatAuthor.guru,
    ),
  ];

  @override
  void initState() {
    super.initState();
    if (widget.messages.isEmpty) {
      _messages.addAll(_defaultMessages);
    } else {
      _messages.addAll(widget.messages);
    }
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
        TeacherChatMessage(text: value, author: TeacherChatAuthor.guru),
      );
    });
    _composerController.clear();
  }

  Future<void> _pickStatus() async {
    final TeacherChatStatus? picked = await showModalBottomSheet<TeacherChatStatus>(
      context: context,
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
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.side),
                child: Text(
                  'Ubah status laporan',
                  style: AppTextStyles.h2,
                ),
              ),
              const SizedBox(height: AppSpacing.s12),
              for (final TeacherChatStatus option
                  in TeacherChatStatus.values) ...<Widget>[
                ListTile(
                  title: Text(option.label, style: AppTextStyles.body),
                  trailing: option == _status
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

    if (picked == null || picked == _status) {
      return;
    }
    setState(() {
      _status = picked;
      _messages.add(
        TeacherChatMessage(
          text: 'Status laporan diubah menjadi ${picked.label}.',
          author: TeacherChatAuthor.guru,
          isSystem: true,
        ),
      );
    });
  }

  void _showMenu() {
    showModalBottomSheet<void>(
      context: context,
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
                onTap: () => Navigator.of(context).pop(),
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: <Widget>[
            TeacherChatRoomHeader(
              ticketCode: widget.ticketCode,
              status: _status,
              onBack: () => context.go(AppRoutes.teacher),
              onStatusTap: _pickStatus,
              onMenuTap: _showMenu,
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.s16,
                  AppSpacing.s12,
                  AppSpacing.s16,
                  AppSpacing.s12,
                ),
                children: <Widget>[
                  for (final TeacherChatMessage message in _messages)
                    TeacherChatBubble(message: message),
                ],
              ),
            ),
            TeacherQuickReplyBar(onSelected: _sendMessage),
            TeacherChatComposerBar(
              controller: _composerController,
              onSend: () => _sendMessage(_composerController.text),
            ),
          ],
        ),
      ),
      bottomNavigationBar: AppBottomNav(
        currentIndex: 2,
        onSelected: (int index) {
          if (index == 0) {
            context.go(AppRoutes.teacher);
          }
        },
        items: AppBottomNav.teacherItems,
      ),
    );
  }
}
