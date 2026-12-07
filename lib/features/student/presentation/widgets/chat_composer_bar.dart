import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/app_tokens.dart';

/// Kolom input pesan + tombol kirim (Figma: `CTA - Kirim pesan`).
class ChatComposerBar extends StatefulWidget {
  const ChatComposerBar({
    super.key,
    required this.controller,
    required this.onSend,
    this.isSending = false,
  });

  final TextEditingController controller;
  final VoidCallback onSend;

  /// True saat pesan sedang dikirim ke server.
  final bool isSending;

  @override
  State<ChatComposerBar> createState() => _ChatComposerBarState();
}

class _ChatComposerBarState extends State<ChatComposerBar> {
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
                minLines: 1,
                maxLines: 4,
                enabled: !widget.isSending,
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
            onTap: widget.isSending ? null : widget.onSend,
            borderRadius: BorderRadius.circular(AppRadius.pill),
            child: Container(
              width: 44,
              height: 44,
              alignment: Alignment.center,
              decoration: const BoxDecoration(
                color: Color(0xFF3E6A99),
                shape: BoxShape.circle,
              ),
              child: widget.isSending
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: AppColors.white,
                      ),
                    )
                  : Icon(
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
