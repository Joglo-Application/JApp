import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/network/api_exception.dart';
import '../../../../core/router/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../pos/data/datasources/promo_remote_datasource.dart';
import 'owner_edit_voucher_page.dart';
import 'owner_tambah_voucher_page.dart';

const _months = [
  'Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun',
  'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des',
];

String _rp(num v) {
  final s = v.round().toString();
  final buf = StringBuffer('Rp ');
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) buf.write('.');
    buf.write(s[i]);
  }
  return buf.toString();
}

DateTime? _parseDate(String? s) => s == null ? null : DateTime.tryParse(s);

String _fmtDate(String? s) {
  final d = _parseDate(s);
  return d == null ? '-' : '${d.day} ${_months[d.month - 1]} ${d.year}';
}

String _diskonLabel(String tipe, double nilai) =>
    tipe == 'percent' ? '${nilai.toStringAsFixed(0)}%' : _rp(nilai);

enum _VStatus { aktif, nonaktif, kedaluwarsa }

class OwnerDiskonVoucherPage extends StatefulWidget {
  const OwnerDiskonVoucherPage({super.key});

  @override
  State<OwnerDiskonVoucherPage> createState() => _OwnerDiskonVoucherPageState();
}

class _OwnerDiskonVoucherPageState extends State<OwnerDiskonVoucherPage> {
  final _datasource = PromoRemoteDatasource();
  final List<_VoucherData> _vouchers = [];
  bool _memuat = true;

  @override
  void initState() {
    super.initState();
    _muat();
  }

  /// Daftar voucher diambil dari /promo (termasuk yang sudah kedaluwarsa,
  /// karena layar ini untuk mengelolanya).
  Future<void> _muat() async {
    setState(() => _memuat = true);
    try {
      final rows = await _datasource.fetchPromo(semua: true);
      if (!mounted) return;
      setState(() {
        _vouchers
          ..clear()
          ..addAll(rows.map((r) => _VoucherData(
                promoId: r.promoId,
                nama: r.nama,
                kode: r.kode,
                tipe: r.tipe,
                nilai: r.nilai,
                mulai: r.mulai,
                berakhir: r.berakhir,
                maxDiskon: r.maxDiskon,
                minBelanja: r.minBelanja,
                isActive: r.isActive,
              )));
      });
    } on ApiException {
      // Biarkan kosong daripada menampilkan voucher contoh.
    } finally {
      if (mounted) setState(() => _memuat = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildHeader(context),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.x4,
                AppSpacing.x4,
                AppSpacing.x4,
                AppSpacing.x3,
              ),
              child: Row(
                children: [
                  Text(
                    'Buat Voucher',
                    style: AppTypography.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: AppColors.onSurface,
                    ),
                  ),
                  if (!_memuat) ...[
                    const SizedBox(width: AppSpacing.x2),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(
                        color: AppColors.primary.withValues(alpha: 0.12),
                        borderRadius: AppRadius.full,
                      ),
                      child: Text(
                        '${_vouchers.length}',
                        style: AppTypography.textTheme.labelMedium?.copyWith(
                          color: AppColors.primary,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                  const Spacer(),
                  _TambahButton(onTap: _onTambah),
                ],
              ),
            ),
            Expanded(
              child: _memuat
                  ? const Center(child: CircularProgressIndicator())
                  : _vouchers.isEmpty
                      ? const _EmptyState()
                      : ListView.separated(
                          padding: const EdgeInsets.fromLTRB(
                            AppSpacing.x4,
                            0,
                            AppSpacing.x4,
                            AppSpacing.x4,
                          ),
                          itemCount: _vouchers.length,
                          separatorBuilder: (_, _) =>
                              const SizedBox(height: AppSpacing.x3),
                          itemBuilder: (_, i) => _VoucherCard(
                            voucher: _vouchers[i],
                            onEdit: () => _onEdit(i),
                          ),
                        ),
            ),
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
          Icon(Icons.local_offer_rounded, size: 22, color: AppColors.primary),
          const SizedBox(width: AppSpacing.x2),
          Text(
            'Diskon & Voucher',
            style: AppTypography.textTheme.titleMedium?.copyWith(
              color: AppColors.primary,
              fontWeight: FontWeight.bold,
            ),
          ),
          const Spacer(),
          InkWell(
            onTap: _memuat ? null : _muat,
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

  Future<void> _onEdit(int index) async {
    final v = _vouchers[index];
    // Halaman Edit menangani update & delete sendiri; `true` = ada perubahan.
    final changed = await context.push<bool>(
      AppRoutes.ownerEditVoucher,
      extra: VoucherEditArgs(
        promoId: v.promoId,
        kode: v.kode,
        nama: v.nama,
        tipe: v.tipe,
        nilai: v.nilai,
        maxDiskon: v.maxDiskon,
        mulai: v.mulai,
        berakhir: v.berakhir,
        isActive: v.isActive,
      ),
    );
    if (changed == true && mounted) await _muat();
  }

  Future<void> _onTambah() async {
    final result = await context.push<TambahVoucherResult>(
      AppRoutes.ownerTambahVoucher,
    );
    if (result == null || !mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    try {
      await _datasource.createPromo(
        kode: result.kode,
        nama: result.nama,
        tipe: result.tipe,
        nilai: result.nilai,
        maxDiskon: result.maxDiskon,
        mulai: result.mulai,
        berakhir: result.berakhir,
      );
    } on ApiException catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.message)));
      return;
    }
    // Muat ulang agar id dari server ikut terbawa.
    await _muat();
  }
}

class _TambahButton extends StatelessWidget {
  const _TambahButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.primary,
      borderRadius: AppRadius.md,
      child: InkWell(
        onTap: onTap,
        borderRadius: AppRadius.md,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.x5,
            vertical: AppSpacing.x3,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.add_rounded,
                  color: AppColors.onPrimary, size: 20),
              const SizedBox(width: AppSpacing.x1),
              Text(
                'Tambah',
                style: AppTypography.textTheme.labelLarge?.copyWith(
                  color: AppColors.onPrimary,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _VoucherData {
  const _VoucherData({
    required this.promoId,
    required this.nama,
    required this.kode,
    required this.tipe,
    required this.nilai,
    required this.isActive,
    this.mulai,
    this.berakhir,
    this.maxDiskon,
    this.minBelanja,
  });

  final int promoId;
  final String nama;
  final String kode;
  final String tipe;
  final double nilai;
  final bool isActive;
  final String? mulai;
  final String? berakhir;
  final int? maxDiskon;
  final int? minBelanja;

  String get diskonLabel => _diskonLabel(tipe, nilai);

  _VStatus get status {
    final end = _parseDate(berakhir);
    if (end != null) {
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);
      if (end.isBefore(today)) return _VStatus.kedaluwarsa;
    }
    return isActive ? _VStatus.aktif : _VStatus.nonaktif;
  }
}

class _VoucherCard extends StatelessWidget {
  const _VoucherCard({required this.voucher, required this.onEdit});

  final _VoucherData voucher;
  final VoidCallback onEdit;

  ({String label, Color color}) get _statusStyle => switch (voucher.status) {
        _VStatus.aktif => (label: 'Aktif', color: AppColors.tertiary),
        _VStatus.nonaktif =>
          (label: 'Nonaktif', color: AppColors.onSurfaceVariant),
        _VStatus.kedaluwarsa => (label: 'Kedaluwarsa', color: AppColors.error),
      };

  @override
  Widget build(BuildContext context) {
    final st = _statusStyle;
    final periode = voucher.mulai == null && voucher.berakhir == null
        ? null
        : '${_fmtDate(voucher.mulai)} – ${_fmtDate(voucher.berakhir)}';

    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: AppRadius.md,
        border: Border.all(color: AppColors.outlineVariant),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.all(AppSpacing.x4),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Nilai diskon menonjol
                Container(
                  width: 64,
                  height: 64,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.12),
                    borderRadius: AppRadius.md,
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.local_offer_rounded,
                          size: 16, color: AppColors.primary),
                      const SizedBox(height: 2),
                      Text(
                        voucher.diskonLabel,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.textTheme.labelMedium?.copyWith(
                          color: AppColors.primary,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpacing.x3),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              voucher.nama,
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
                              color: st.color.withValues(alpha: 0.12),
                              borderRadius: AppRadius.full,
                            ),
                            child: Text(
                              st.label,
                              style: AppTypography.textTheme.labelSmall
                                  ?.copyWith(
                                color: st.color,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.x2),
                      // Kode kupon (mono-ish, dashed border)
                      _KodeChip(kode: voucher.kode),
                      if (periode != null) ...[
                        const SizedBox(height: AppSpacing.x2),
                        Row(
                          children: [
                            Icon(Icons.date_range_rounded,
                                size: 13, color: AppColors.onSurfaceVariant),
                            const SizedBox(width: 4),
                            Flexible(
                              child: Text(
                                periode,
                                style: AppTypography.textTheme.bodySmall
                                    ?.copyWith(
                                        color: AppColors.onSurfaceVariant),
                              ),
                            ),
                          ],
                        ),
                      ],
                      if (voucher.maxDiskon != null ||
                          voucher.minBelanja != null) ...[
                        const SizedBox(height: AppSpacing.x2),
                        Wrap(
                          spacing: AppSpacing.x2,
                          runSpacing: AppSpacing.x1,
                          children: [
                            if (voucher.maxDiskon != null)
                              _InfoChip(
                                  label:
                                      'Maks ${_rp(voucher.maxDiskon!)}'),
                            if (voucher.minBelanja != null)
                              _InfoChip(
                                  label:
                                      'Min ${_rp(voucher.minBelanja!)}'),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1, color: AppColors.outlineVariant),
          // Aksi
          InkWell(
            onTap: onEdit,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.x3),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.edit_rounded,
                      size: 16, color: AppColors.primary),
                  const SizedBox(width: AppSpacing.x2),
                  Text(
                    'Edit Voucher',
                    style: AppTypography.textTheme.labelLarge?.copyWith(
                      color: AppColors.primary,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _KodeChip extends StatelessWidget {
  const _KodeChip({required this.kode});

  final String kode;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding:
          const EdgeInsets.symmetric(horizontal: AppSpacing.x2, vertical: 3),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: AppRadius.sm,
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.4)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.confirmation_number_outlined,
              size: 14, color: AppColors.primary),
          const SizedBox(width: 4),
          Text(
            kode,
            style: AppTypography.textTheme.labelMedium?.copyWith(
              color: AppColors.onSurface,
              fontWeight: FontWeight.bold,
              letterSpacing: 0.5,
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoChip extends StatelessWidget {
  const _InfoChip({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: AppRadius.full,
        border: Border.all(color: AppColors.outlineVariant),
      ),
      child: Text(
        label,
        style: AppTypography.textTheme.labelSmall?.copyWith(
          color: AppColors.onSurfaceVariant,
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.local_offer_outlined,
              size: 52, color: Colors.grey.shade400),
          const SizedBox(height: AppSpacing.x3),
          Text(
            'Belum ada voucher.',
            style: AppTypography.textTheme.bodyMedium?.copyWith(
              color: AppColors.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}
