import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/di/report_scope.dart';
import '../../../../app/router/app_router.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../features/reports/domain/entities/report.dart';
import '../../../../shared/widgets/bottom_nav.dart';
import '../state/teacher_report_list_controller.dart';
import '../widgets/teacher_report_list_widgets.dart';

/// Halaman "Laporan" guru (G3).
///
/// Sumber desain: Figma `antiBully` -> prototype Guru (frame `G3`, 360x1148),
/// beserta state `G3EMPTY` dan overlay filter `OVFILTER`.
///
/// Data diambil dari view bermasking `reports_masked` sehingga identitas asli
/// pelapor tidak pernah masuk ke perangkat.
class TeacherReportListPage extends StatefulWidget {
  const TeacherReportListPage({super.key});

  @override
  State<TeacherReportListPage> createState() => _TeacherReportListPageState();
}

class _TeacherReportListPageState extends State<TeacherReportListPage> {
  late final TeacherReportListController _controller;
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _controller = TeacherReportListController(
      ReportScope.read(context).repository,
    );
    _controller.addListener(_onChanged);
    WidgetsBinding.instance.addPostFrameCallback((_) => _controller.start());
  }

  void _onChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _controller.removeListener(_onChanged);
    _controller.dispose();
    _searchController.dispose();
    super.dispose();
  }

  /// Membuka detail laporan guru (G4).
  void _openReportDetail(String ticketCode) {
    context.push(
      '${AppRoutes.teacherReportDetail}'
      '?kode=${Uri.encodeComponent(ticketCode)}',
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.backgroundMint,
      body: SafeArea(bottom: false, child: _buildBody()),
      bottomNavigationBar: const AppBottomNav(
        currentIndex: 1,
        items: AppBottomNav.teacherItems,
      ),
    );
  }

  Widget _buildBody() {
    if (_controller.isLoading && _controller.allReports.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_controller.errorMessage != null && _controller.allReports.isEmpty) {
      return _buildErrorState();
    }

    final List<Report> reports = _controller.reports;

    return RefreshIndicator(
      onRefresh: _controller.refresh,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.side,
          AppSpacing.s16,
          AppSpacing.side,
          AppSpacing.s24,
        ),
        children: <Widget>[
          _buildHeader(),
          const SizedBox(height: AppSpacing.s16),
          Text('Cari kode tiket', style: AppTextStyles.h3),
          const SizedBox(height: AppSpacing.s8),
          TextField(
            controller: _searchController,
            onChanged: _controller.setQuery,
            textCapitalization: TextCapitalization.characters,
            decoration: const InputDecoration(hintText: 'RA-XXXX-XXXX'),
          ),
          const SizedBox(height: AppSpacing.s16),
          _buildFilterRow(),
          const SizedBox(height: AppSpacing.s16),
          if (reports.isEmpty)
            const TeacherReportEmptyState()
          else
            for (final Report report in reports) ...<Widget>[
              TeacherReportListCard(
                report: report,
                dateLabel: _dateLabel(report.createdAt),
                timeLabel: _timeLabel(report.createdAt),
                onTap: () => _openReportDetail(report.ticketCode),
              ),
              const SizedBox(height: AppSpacing.s12),
            ],
        ],
      ),
    );
  }

  Widget _buildHeader() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text('Laporan', style: AppTextStyles.h1),
        const SizedBox(height: AppSpacing.s4),
        Text(
          '${_controller.totalCount} laporan masuk',
          style: AppTextStyles.body.copyWith(color: AppColors.textSecondary),
        ),
      ],
    );
  }

  Widget _buildFilterRow() {
    return SizedBox(
      height: 44,
      child: ListView(
        scrollDirection: Axis.horizontal,
        children: <Widget>[
          for (final TeacherReportFilter filter
              in TeacherReportFilter.values) ...<Widget>[
            TeacherFilterChip(
              label: filter.label,
              selected: _controller.filter == filter,
              onTap: () => _controller.setFilter(filter),
            ),
            const SizedBox(width: AppSpacing.s8),
          ],
          TeacherFilterButton(
            active: _controller.hasAdvancedFilter,
            onTap: _openFilterSheet,
          ),
        ],
      ),
    );
  }

  /// Membuka bottom sheet filter (Figma `OVFILTER`).
  Future<void> _openFilterSheet() async {
    TeacherReportCategoryFilter? category = _controller.categoryFilter;
    DateTime? from = _controller.fromDate;
    DateTime? to = _controller.toDate;

    await showModalBottomSheet<void>(
      context: context,
      useSafeArea: true,
      isScrollControlled: true,
      backgroundColor: AppColors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppRadius.card),
        ),
      ),
      builder: (BuildContext sheetContext) {
        return StatefulBuilder(
          builder: (BuildContext context, StateSetter setSheetState) {
            return SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.s24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Center(
                      child: Container(
                        width: 48,
                        height: 4,
                        decoration: BoxDecoration(
                          color: const Color(0xFFD5DCE4),
                          borderRadius: BorderRadius.circular(AppRadius.pill),
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.s16),
                    Text(
                      'Filter laporan',
                      style: AppTextStyles.h1.copyWith(fontSize: 22),
                    ),
                    const SizedBox(height: AppSpacing.s16),
                    Text(
                      'Jenis kejadian',
                      style: AppTextStyles.h3.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.s8),
                    Wrap(
                      spacing: AppSpacing.s8,
                      runSpacing: AppSpacing.s8,
                      children: <Widget>[
                        for (final TeacherReportCategoryFilter option
                            in TeacherReportCategoryFilter.values)
                          TeacherFilterChip(
                            label: option.label,
                            selected: category == option,
                            onTap: () => setSheetState(() {
                              category = category == option ? null : option;
                            }),
                          ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.s16),
                    Text(
                      'Rentang tanggal',
                      style: AppTextStyles.h3.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.s8),
                    Row(
                      children: <Widget>[
                        Expanded(
                          child: _DateField(
                            label: 'Dari',
                            value: from,
                            onChanged: (DateTime? value) =>
                                setSheetState(() => from = value),
                          ),
                        ),
                        const SizedBox(width: AppSpacing.s12),
                        Expanded(
                          child: _DateField(
                            label: 'Sampai',
                            value: to,
                            onChanged: (DateTime? value) =>
                                setSheetState(() => to = value),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.s24),
                    SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: FilledButton(
                        onPressed: () {
                          _controller.applyAdvancedFilter(
                            category: category,
                            from: from,
                            to: to,
                          );
                          Navigator.of(sheetContext).pop();
                        },
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(
                              AppRadius.bigButton,
                            ),
                          ),
                        ),
                        child: const Text('Terapkan'),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.s8),
                    SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: TextButton(
                        onPressed: () {
                          _controller.resetAdvancedFilter();
                          Navigator.of(sheetContext).pop();
                        },
                        style: TextButton.styleFrom(
                          foregroundColor: AppColors.primary,
                        ),
                        child: const Text('Batal'),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildErrorState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.s24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            const Icon(
              Icons.cloud_off_rounded,
              color: AppColors.textSecondary,
              size: 40,
            ),
            const SizedBox(height: AppSpacing.s16),
            Text('Gagal memuat data', style: AppTextStyles.h2),
            const SizedBox(height: AppSpacing.s8),
            Text(
              _controller.errorMessage ??
                  'Periksa koneksi internetmu lalu coba lagi.',
              textAlign: TextAlign.center,
              style: AppTextStyles.body.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: AppSpacing.s24),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: OutlinedButton(
                onPressed: _controller.refresh,
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.primary,
                  side: const BorderSide(color: AppColors.primary),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppRadius.card),
                  ),
                ),
                child: const Text('Coba lagi'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Label tanggal: "12 Nov 2025".
  String _dateLabel(DateTime value) {
    const List<String> months = <String>[
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'Mei',
      'Jun',
      'Jul',
      'Agu',
      'Sep',
      'Okt',
      'Nov',
      'Des',
    ];
    final DateTime date = value.toLocal();
    return '${date.day} ${months[date.month - 1]} ${date.year}';
  }

  /// Label waktu: "HH:MM".
  String _timeLabel(DateTime value) {
    final DateTime date = value.toLocal();
    final String hh = date.hour.toString().padLeft(2, '0');
    final String mm = date.minute.toString().padLeft(2, '0');
    return '$hh:$mm';
  }
}

/// Field tanggal pada bottom sheet filter.
class _DateField extends StatelessWidget {
  const _DateField({
    required this.label,
    required this.value,
    required this.onChanged,
  });

  final String label;
  final DateTime? value;
  final ValueChanged<DateTime?> onChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          label,
          style: AppTextStyles.body.copyWith(color: AppColors.textSecondary),
        ),
        const SizedBox(height: AppSpacing.s4),
        InkWell(
          onTap: () => _pickDate(context),
          borderRadius: BorderRadius.circular(AppRadius.input),
          child: InputDecorator(
            decoration: const InputDecoration(
              contentPadding: EdgeInsets.symmetric(
                horizontal: AppSpacing.s12,
                vertical: AppSpacing.s12,
              ),
            ),
            child: Text(
              value == null ? 'Pilih tanggal' : _formatDate(value!),
              style: AppTextStyles.body.copyWith(
                color: value == null ? AppColors.hint : AppColors.text,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Future<void> _pickDate(BuildContext context) async {
    final DateTime now = DateTime.now();
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: value ?? now,
      firstDate: DateTime(now.year - 3),
      lastDate: DateTime(now.year + 1),
    );
    if (picked != null) onChanged(picked);
  }

  String _formatDate(DateTime date) {
    const List<String> months = <String>[
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'Mei',
      'Jun',
      'Jul',
      'Agu',
      'Sep',
      'Okt',
      'Nov',
      'Des',
    ];
    return '${date.day} ${months[date.month - 1]} ${date.year}';
  }
}
