import 'dart:math' as math;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:photo_view/photo_view.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../features/reports/domain/entities/report_evidence.dart';
import '../../../../features/reports/domain/repositories/report_repository.dart';

class TeacherReportEvidenceImage extends StatefulWidget {
  const TeacherReportEvidenceImage({
    super.key,
    required this.evidence,
    required this.createSignedUrl,
  });

  final ReportEvidence evidence;
  final Future<ReportResult<String>> Function(ReportEvidence evidence)
  createSignedUrl;

  @override
  State<TeacherReportEvidenceImage> createState() =>
      _TeacherReportEvidenceImageState();
}

class _TeacherReportEvidenceImageState
    extends State<TeacherReportEvidenceImage> {
  late Future<ReportResult<String>> _signedUrl;

  @override
  void initState() {
    super.initState();
    _loadSignedUrl();
  }

  @override
  void didUpdateWidget(covariant TeacherReportEvidenceImage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.evidence.storagePath != widget.evidence.storagePath) {
      _signedUrl = widget.createSignedUrl(widget.evidence);
    }
  }

  void _loadSignedUrl() {
    _signedUrl = widget.createSignedUrl(widget.evidence);
  }

  void _retry() {
    setState(_loadSignedUrl);
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<ReportResult<String>>(
      future: _signedUrl,
      builder:
          (BuildContext context, AsyncSnapshot<ReportResult<String>> snapshot) {
            final ReportResult<String>? result = snapshot.data;
            if (snapshot.connectionState == ConnectionState.waiting) {
              return _EvidenceImagePlaceholder(
                child: const CircularProgressIndicator(),
              );
            }

            if (snapshot.hasError ||
                result == null ||
                !result.isSuccess ||
                result.data == null) {
              return _EvidenceImageError(onRetry: _retry);
            }

            return _buildThumbnail(context, result.data!);
          },
    );
  }

  Widget _buildThumbnail(BuildContext context, String signedUrl) {
    final String cacheKey = _cacheKey;
    final String heroTag = _heroTag;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Material(
          color: AppColors.background,
          borderRadius: BorderRadius.circular(AppRadius.card),
          child: InkWell(
            key: const ValueKey<String>('report-evidence-thumbnail'),
            onTap: () => _openViewer(
              context,
              signedUrl: signedUrl,
              cacheKey: cacheKey,
              heroTag: heroTag,
            ),
            borderRadius: BorderRadius.circular(AppRadius.card),
            child: Hero(
              tag: heroTag,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(AppRadius.card),
                child: CachedNetworkImage(
                  imageUrl: signedUrl,
                  cacheKey: cacheKey,
                  width: double.infinity,
                  height: 184,
                  fit: BoxFit.cover,
                  placeholder: (BuildContext context, String url) =>
                      const _EvidenceImagePlaceholder(
                        message: 'Memuat gambar...',
                        child: Icon(
                          Icons.image_outlined,
                          color: AppColors.textSecondary,
                          size: 36,
                        ),
                      ),
                  errorWidget:
                      (BuildContext context, String url, Object error) =>
                          _EvidenceImageError(onRetry: _retry),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.s8),
        Row(
          children: <Widget>[
            Expanded(
              child: Text(
                widget.evidence.fileName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.small.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.s8),
            Text(
              'Ketuk untuk memperbesar',
              style: AppTextStyles.small.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ),
      ],
    );
  }

  String get _cacheKey {
    return 'report-evidence:${widget.evidence.storagePath}';
  }

  String get _heroTag =>
      'report-evidence:${widget.evidence.reportId}:${widget.evidence.id}';

  void _openViewer(
    BuildContext context, {
    required String signedUrl,
    required String cacheKey,
    required String heroTag,
  }) {
    Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (BuildContext context) => _TeacherEvidencePhotoViewer(
          signedUrl: signedUrl,
          cacheKey: cacheKey,
          heroTag: heroTag,
          fileName: widget.evidence.fileName,
        ),
      ),
    );
  }
}

class _EvidenceImagePlaceholder extends StatelessWidget {
  const _EvidenceImagePlaceholder({required this.child, this.message});

  final Widget child;
  final String? message;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      height: 184,
      color: AppColors.background,
      alignment: Alignment.center,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          child,
          if (message != null) ...<Widget>[
            const SizedBox(height: AppSpacing.s8),
            Text(
              message!,
              style: AppTextStyles.small.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _EvidenceImageError extends StatelessWidget {
  const _EvidenceImageError({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      height: 184,
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: <Widget>[
          const Icon(
            Icons.broken_image_outlined,
            color: AppColors.textSecondary,
            size: 36,
          ),
          const SizedBox(height: AppSpacing.s4),
          Text(
            'Gambar bukti tidak dapat dimuat',
            style: AppTextStyles.small.copyWith(color: AppColors.textSecondary),
          ),
          TextButton(onPressed: onRetry, child: const Text('Coba lagi')),
        ],
      ),
    );
  }
}

class _TeacherEvidencePhotoViewer extends StatefulWidget {
  const _TeacherEvidencePhotoViewer({
    required this.signedUrl,
    required this.cacheKey,
    required this.heroTag,
    required this.fileName,
  });

  final String signedUrl;
  final String cacheKey;
  final String heroTag;
  final String fileName;

  @override
  State<_TeacherEvidencePhotoViewer> createState() =>
      _TeacherEvidencePhotoViewerState();
}

class _TeacherEvidencePhotoViewerState
    extends State<_TeacherEvidencePhotoViewer> {
  late final PhotoViewController _photoController;
  late final PhotoViewScaleStateController _scaleStateController;

  @override
  void initState() {
    super.initState();
    _photoController = PhotoViewController();
    _scaleStateController = PhotoViewScaleStateController();
  }

  @override
  void dispose() {
    _photoController.dispose();
    _scaleStateController.dispose();
    super.dispose();
  }

  void _rotateClockwise() {
    _photoController.rotation =
        (_photoController.rotation + math.pi / 2) % (2 * math.pi);
  }

  void _resetView() {
    _photoController.reset();
    _scaleStateController.reset();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: Text(
          widget.fileName,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontSize: 16),
        ),
        leading: IconButton(
          tooltip: 'Tutup',
          onPressed: () => Navigator.of(context).pop(),
          icon: const Icon(Icons.close),
        ),
        actions: <Widget>[
          IconButton(
            tooltip: 'Putar 90°',
            onPressed: _rotateClockwise,
            icon: const Icon(Icons.rotate_right),
          ),
          IconButton(
            tooltip: 'Reset zoom dan rotasi',
            onPressed: _resetView,
            icon: const Icon(Icons.restart_alt_rounded),
          ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: PhotoView(
          imageProvider: CachedNetworkImageProvider(
            widget.signedUrl,
            cacheKey: widget.cacheKey,
          ),
          controller: _photoController,
          scaleStateController: _scaleStateController,
          initialScale: PhotoViewComputedScale.contained,
          minScale: PhotoViewComputedScale.contained,
          maxScale: PhotoViewComputedScale.covered * 4,
          backgroundDecoration: const BoxDecoration(color: Colors.black),
          heroAttributes: PhotoViewHeroAttributes(tag: widget.heroTag),
          loadingBuilder: (BuildContext context, ImageChunkEvent? event) =>
              const Center(
                child: CircularProgressIndicator(color: Colors.white),
              ),
          errorBuilder:
              (BuildContext context, Object error, StackTrace? stackTrace) =>
                  const Center(
                    child: Icon(
                      Icons.broken_image_outlined,
                      color: Colors.white70,
                      size: 48,
                    ),
                  ),
        ),
      ),
    );
  }
}
