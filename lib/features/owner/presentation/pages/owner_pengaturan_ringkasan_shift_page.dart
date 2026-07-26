import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../pos/data/datasources/shift_kas_remote_datasource.dart';
import '../../../pos/data/models/shift_kas_model.dart';
import '../../../pos/domain/entities/shift_kas_entry.dart';

/// Ringkasan setiap shift kas kasir — dibaca dari `GET /shift-kas?from=&to=`.
/// Filter rentang tanggal, cari kasir, dan tap baris untuk detail rincian kas.
class OwnerPengaturanRingkasanShiftPage extends StatefulWidget {
  const OwnerPengaturanRingkasanShiftPage({super.key});

  @override
  State<OwnerPengaturanRingkasanShiftPage> createState() =>
      _OwnerPengaturanRingkasanShiftPageState();
}

class _OwnerPengaturanRingkasanShiftPageState
    extends State<OwnerPengaturanRingkasanShiftPage> {
  final _searchController = TextEditingController();
  final _ds = ShiftKasRemoteDatasourceImpl();

  late DateTimeRange _range;
  String _query = '';
  List<ShiftKasModel> _shifts = const [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _range = DateTimeRange(
      start: now.subtract(const Duration(days: 30)),
      end: now,
    );
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final data = await _ds.fetchRange(_range.start, _range.end);
      if (!mounted) return;
      setState(() {
        _shifts = data;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'Gagal memuat ringkasan shift.';
        _loading = false;
      });
    }
  }

  List<ShiftKasModel> get _filtered {
    if (_query.trim().isEmpty) return _shifts;
    final q = _query.toLowerCase();
    return _shifts.where((s) => s.namaKasir.toLowerCase().contains(q)).toList();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(context),
            _buildFilterBar(context),
            const Divider(
                height: 1, thickness: 1, color: AppColors.outlineVariant),
            Expanded(child: _buildBody()),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Container(
      color: AppColors.surface,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.x4,
        vertical: AppSpacing.x3,
      ),
      child: Row(
        children: [
          Icon(Icons.summarize_rounded, size: 22, color: AppColors.primary),
          const SizedBox(width: AppSpacing.x2),
          Text(
            'Ringkasan Shift',
            style: AppTypography.textTheme.titleMedium?.copyWith(
              color: AppColors.primary,
              fontWeight: FontWeight.bold,
            ),
          ),
          if (!_loading) ...[
            const SizedBox(width: AppSpacing.x2),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.12),
                borderRadius: AppRadius.full,
              ),
              child: Text(
                '${_filtered.length}',
                style: AppTypography.textTheme.labelMedium?.copyWith(
                  color: AppColors.primary,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
          const Spacer(),
          InkWell(
            onTap: _loading ? null : _load,
            borderRadius: AppRadius.full,
            child: const Padding(
              padding: EdgeInsets.all(4),
              child: Icon(Icons.refresh_rounded, size: 22),
            ),
          ),
          const SizedBox(width: AppSpacing.x2),
          InkWell(
            onTap: () => context.pop(),
            borderRadius: AppRadius.full,
            child: const Padding(
              padding: EdgeInsets.all(4),
              child: Icon(Icons.close_rounded, size: 24),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterBar(BuildContext context) {
    return Container(
      color: AppColors.surface,
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.x4,
        0,
        AppSpacing.x4,
        AppSpacing.x3,
      ),
      child: Row(
        children: [
          Expanded(
            child: Container(
              height: 44,
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.x3),
              decoration: BoxDecoration(
                color: AppColors.background,
                borderRadius: AppRadius.md,
                border: Border.all(color: AppColors.outlineVariant),
              ),
              child: Row(
                children: [
                  const Icon(Icons.search_rounded,
                      size: 20, color: AppColors.onSurfaceVariant),
                  const SizedBox(width: AppSpacing.x2),
                  Expanded(
                    child: TextField(
                      controller: _searchController,
                      onChanged: (v) => setState(() => _query = v),
                      textAlignVertical: TextAlignVertical.center,
                      style: AppTypography.textTheme.bodyMedium,
                      decoration: InputDecoration(
                        hintText: 'Cari kasir',
                        hintStyle: AppTypography.textTheme.bodyMedium?.copyWith(
                          color: AppColors.onSurfaceVariant,
                        ),
                        isCollapsed: true,
                        border: InputBorder.none,
                      ),
                    ),
                  ),
                  if (_query.isNotEmpty)
                    InkWell(
                      onTap: () {
                        _searchController.clear();
                        setState(() => _query = '');
                      },
                      child: const Icon(Icons.close_rounded,
                          size: 18, color: AppColors.onSurfaceVariant),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.x3),
          // Rentang tanggal (pill)
          Material(
            color: AppColors.background,
            borderRadius: AppRadius.md,
            child: InkWell(
              onTap: () => _pickDateRange(context),
              borderRadius: AppRadius.md,
              child: Container(
                height: 44,
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.x3),
                decoration: BoxDecoration(
                  borderRadius: AppRadius.md,
                  border: Border.all(color: AppColors.outlineVariant),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.date_range_rounded,
                        size: 18, color: AppColors.onSurface),
                    const SizedBox(width: AppSpacing.x2),
                    Text(
                      _formatRange(_range),
                      style: AppTypography.textTheme.bodySmall?.copyWith(
                        color: AppColors.onSurface,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.x3),
          Material(
            color: AppColors.tertiary,
            borderRadius: AppRadius.md,
            child: InkWell(
              onTap: () => _exportExcel(context),
              borderRadius: AppRadius.md,
              child: Container(
                height: 44,
                alignment: Alignment.center,
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.x4),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.file_download_rounded,
                        color: Colors.white, size: 18),
                    const SizedBox(width: AppSpacing.x2),
                    Text(
                      'Export',
                      style: AppTypography.textTheme.labelLarge?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _pickDateRange(BuildContext context) async {
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime(2030),
      initialDateRange: _range,
    );
    if (picked != null && mounted) {
      setState(() => _range = picked);
      await _load();
    }
  }

  void _exportExcel(BuildContext context) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(const SnackBar(
        content: Text('Fitur export belum tersedia'),
        behavior: SnackBarBehavior.floating,
      ));
  }

  Widget _buildBody() {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null) {
      return _EmptyState(icon: Icons.cloud_off_rounded, message: _error!);
    }
    final rows = _filtered;
    if (rows.isEmpty) {
      return _EmptyState(
        icon: Icons.inbox_rounded,
        message: _query.isNotEmpty
            ? 'Tidak ada kasir "$_query".'
            : 'Belum ada shift pada rentang ini.',
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.all(AppSpacing.x4),
      itemCount: rows.length,
      itemBuilder: (_, i) => Padding(
        padding: EdgeInsets.only(
          bottom: i == rows.length - 1 ? 0 : AppSpacing.x3,
        ),
        child: _ShiftCard(
          shift: rows[i],
          onTap: () => showDialog<void>(
            context: context,
            builder: (_) => _ShiftDetailDialog(shift: rows[i]),
          ),
        ),
      ),
    );
  }
}

// ── Formatting helpers ────────────────────────────────────────────────────────

const _months = [
  'Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun',
  'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des',
];

String _formatDate(DateTime dt) =>
    '${dt.day} ${_months[dt.month - 1]} ${dt.year}';

String _formatRange(DateTimeRange r) =>
    '${r.start.day} ${_months[r.start.month - 1]} – '
    '${r.end.day} ${_months[r.end.month - 1]}';

String _formatTime(DateTime dt) {
  final l = dt.toLocal();
  String two(int n) => n.toString().padLeft(2, '0');
  return '${two(l.hour)}:${two(l.minute)}';
}

String _rp(num amount) {
  final neg = amount < 0;
  final s = amount.abs().round().toString();
  final buf = StringBuffer();
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) buf.write('.');
    buf.write(s[i]);
  }
  return '${neg ? '-' : ''}Rp $buf';
}

String _initials(String name) {
  final parts = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty);
  if (parts.isEmpty) return '?';
  if (parts.length == 1) {
    final p = parts.first;
    return p.substring(0, p.length >= 2 ? 2 : 1).toUpperCase();
  }
  return (parts.first[0] + parts.last[0]).toUpperCase();
}

// ── Shift card ────────────────────────────────────────────────────────────────

class _ShiftCard extends StatelessWidget {
  const _ShiftCard({required this.shift, required this.onTap});

  final ShiftKasModel shift;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tanggal = shift.tanggal ?? shift.waktuMulai;
    final open = shift.isOpen;
    final statusColor = open ? Colors.green.shade600 : Colors.grey.shade600;

    return Material(
      color: AppColors.surface,
      borderRadius: AppRadius.md,
      child: InkWell(
        onTap: onTap,
        borderRadius: AppRadius.md,
        child: Container(
          decoration: BoxDecoration(
            borderRadius: AppRadius.md,
            border: Border.all(color: AppColors.outlineVariant),
          ),
          padding: const EdgeInsets.all(AppSpacing.x3),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.12),
                      shape: BoxShape.circle,
                    ),
                    child: Text(
                      _initials(shift.namaKasir.isEmpty
                          ? 'Kasir'
                          : shift.namaKasir),
                      style: AppTypography.textTheme.titleSmall?.copyWith(
                        color: AppColors.primary,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.x3),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Flexible(
                              child: Text(
                                shift.namaKasir.isEmpty
                                    ? 'Kasir'
                                    : shift.namaKasir,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppTypography.textTheme.titleSmall
                                    ?.copyWith(fontWeight: FontWeight.bold),
                              ),
                            ),
                            const SizedBox(width: AppSpacing.x2),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 8, vertical: 2),
                              decoration: BoxDecoration(
                                color: statusColor.withValues(alpha: 0.12),
                                borderRadius: AppRadius.full,
                              ),
                              child: Text(
                                open ? 'Aktif' : 'Selesai',
                                style: AppTypography.textTheme.labelSmall
                                    ?.copyWith(
                                  color: statusColor,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 2),
                        Row(
                          children: [
                            Icon(Icons.event_rounded,
                                size: 13, color: AppColors.onSurfaceVariant),
                            const SizedBox(width: 4),
                            Text(
                              _formatDate(tanggal),
                              style: AppTypography.textTheme.bodySmall?.copyWith(
                                color: AppColors.onSurfaceVariant,
                              ),
                            ),
                            const SizedBox(width: AppSpacing.x3),
                            Icon(Icons.schedule_rounded,
                                size: 13, color: AppColors.onSurfaceVariant),
                            const SizedBox(width: 4),
                            Text(
                              '${_formatTime(shift.waktuMulai)} – '
                              '${shift.waktuSelesai != null ? _formatTime(shift.waktuSelesai!) : '...'}',
                              style: AppTypography.textTheme.bodySmall?.copyWith(
                                color: AppColors.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const Icon(Icons.chevron_right_rounded,
                      size: 18, color: AppColors.onSurfaceVariant),
                ],
              ),
              const SizedBox(height: AppSpacing.x3),
              Container(
                padding: const EdgeInsets.all(AppSpacing.x3),
                decoration: BoxDecoration(
                  color: AppColors.background,
                  borderRadius: AppRadius.sm,
                ),
                child: Row(
                  children: [
                    _miniStat('Kas Masuk', _rp(shift.totalMasuk),
                        Colors.green.shade700),
                    _divider(),
                    _miniStat('Kas Keluar', _rp(-shift.totalKeluar),
                        Colors.red.shade600),
                    _divider(),
                    _miniStat('Total Diharapkan', _rp(shift.totalKas),
                        AppColors.primary),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _divider() =>
      Container(width: 1, height: 28, color: AppColors.outlineVariant);

  Widget _miniStat(String label, String value, Color color) {
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.x2),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.textTheme.labelSmall?.copyWith(
                color: AppColors.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.textTheme.bodySmall?.copyWith(
                color: color,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.icon, required this.message});

  final IconData icon;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 52, color: Colors.grey.shade400),
          const SizedBox(height: AppSpacing.x3),
          Text(
            message,
            textAlign: TextAlign.center,
            style: AppTypography.textTheme.bodyMedium?.copyWith(
              color: AppColors.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

// ── Detail dialog ─────────────────────────────────────────────────────────────

class _ShiftDetailDialog extends StatelessWidget {
  const _ShiftDetailDialog({required this.shift});

  final ShiftKasModel shift;

  @override
  Widget build(BuildContext context) {
    final net = shift.totalMasuk - shift.totalKeluar;
    final selisih =
        shift.kasAkhir == null ? null : shift.kasAkhir! - shift.totalKas;
    final tanggal = shift.tanggal ?? shift.waktuMulai;

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: AppRadius.lg),
      clipBehavior: Clip.antiAlias,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 460, maxHeight: 640),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Header
            Container(
              color: AppColors.primary,
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.x5,
                vertical: AppSpacing.x4,
              ),
              child: Row(
                children: [
                  const Icon(Icons.receipt_long_rounded,
                      color: AppColors.onPrimary, size: 22),
                  const SizedBox(width: AppSpacing.x3),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Detail Shift',
                          style: AppTypography.textTheme.titleMedium?.copyWith(
                            color: AppColors.onPrimary,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(
                          '${shift.namaKasir.isEmpty ? 'Kasir' : shift.namaKasir} · ${_formatDate(tanggal)}',
                          style: AppTypography.textTheme.bodySmall?.copyWith(
                            color: AppColors.onPrimary.withValues(alpha: 0.85),
                          ),
                        ),
                      ],
                    ),
                  ),
                  GestureDetector(
                    onTap: () => Navigator.of(context).pop(),
                    child: const Icon(Icons.close_rounded,
                        color: AppColors.onPrimary, size: 22),
                  ),
                ],
              ),
            ),
            Flexible(
              child: ListView(
                padding: const EdgeInsets.all(AppSpacing.x5),
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: _time('Mulai', _formatTime(shift.waktuMulai)),
                      ),
                      Expanded(
                        child: _time(
                          'Berakhir',
                          shift.waktuSelesai != null
                              ? _formatTime(shift.waktuSelesai!)
                              : '—',
                        ),
                      ),
                      Expanded(
                        child: _time(
                          'Status',
                          shift.isOpen ? 'Aktif' : 'Selesai',
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.x4),
                  _row('Kas Awal', _rp(shift.kasAwal)),
                  _row('Kas Masuk', '+ ${_rp(shift.totalMasuk)}',
                      color: Colors.green.shade700),
                  _row('Kas Keluar', '− ${_rp(shift.totalKeluar)}',
                      color: Colors.red.shade600),
                  _row('Kas Masuk − Keluar', _rp(net)),
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: AppSpacing.x2),
                    child: Divider(height: 1),
                  ),
                  _bar('Total Diharapkan', _rp(shift.totalKas),
                      AppColors.tertiary, AppColors.onTertiary),
                  if (shift.kasAkhir != null) ...[
                    const SizedBox(height: AppSpacing.x2),
                    _row('Kas Akhir (dihitung)', _rp(shift.kasAkhir!)),
                    const SizedBox(height: AppSpacing.x2),
                    _bar(
                      'Kas Selisih',
                      _rp(selisih!),
                      selisih == 0 ? AppColors.tertiary : AppColors.error,
                      selisih == 0 ? AppColors.onTertiary : AppColors.onError,
                    ),
                  ],
                  if (shift.entries.isNotEmpty) ...[
                    const SizedBox(height: AppSpacing.x4),
                    Text(
                      'Rincian Kas (${shift.entries.length})',
                      style: AppTypography.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.x2),
                    for (final e in shift.entries) _EntryRow(entry: e),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _time(String label, String value) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: AppTypography.textTheme.labelSmall?.copyWith(
              color: AppColors.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            style: AppTypography.textTheme.bodyMedium?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      );

  Widget _row(String label, String value, {Color? color}) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              label,
              style: AppTypography.textTheme.bodyMedium?.copyWith(
                color: AppColors.onSurfaceVariant,
              ),
            ),
            Text(
              value,
              style: AppTypography.textTheme.bodyMedium?.copyWith(
                color: color ?? AppColors.onSurface,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      );

  Widget _bar(String label, String value, Color bg, Color fg) => Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.x3,
          vertical: AppSpacing.x3,
        ),
        decoration: BoxDecoration(color: bg, borderRadius: AppRadius.sm),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              label,
              style: AppTypography.textTheme.bodyMedium?.copyWith(
                color: fg,
                fontWeight: FontWeight.bold,
              ),
            ),
            Text(
              value,
              style: AppTypography.textTheme.bodyMedium?.copyWith(
                color: fg,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      );
}

class _EntryRow extends StatelessWidget {
  const _EntryRow({required this.entry});

  final ShiftKasEntry entry;

  @override
  Widget build(BuildContext context) {
    final masuk = entry.jenis == ShiftKasJenis.setoran;
    final color = masuk ? Colors.green.shade700 : Colors.red.shade600;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.x2),
      child: Row(
        children: [
          Container(
            width: 30,
            height: 30,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              shape: BoxShape.circle,
            ),
            child: Icon(
              masuk ? Icons.south_west_rounded : Icons.north_east_rounded,
              size: 15,
              color: color,
            ),
          ),
          const SizedBox(width: AppSpacing.x3),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  entry.namaTransaksi,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  _formatTime(entry.waktu),
                  style: AppTypography.textTheme.bodySmall?.copyWith(
                    color: AppColors.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          Text(
            '${masuk ? '+' : '−'} ${_rp(entry.jumlah)}',
            style: AppTypography.textTheme.bodyMedium?.copyWith(
              color: color,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}
