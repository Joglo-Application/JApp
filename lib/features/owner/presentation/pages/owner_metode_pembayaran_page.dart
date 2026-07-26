import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/network/api_exception.dart';
import '../../../../core/router/app_routes.dart';
import '../../data/datasources/metode_pembayaran_remote_datasource.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import 'owner_tambah_metode_pembayaran_page.dart';

const _kKodeOptions = ['cash', 'qris', 'debit', 'transfer', 'qris_netzme'];

String _kodeLabel(String k) => switch (k) {
      'cash' => 'Tunai',
      'qris' => 'QRIS',
      'qris_netzme' => 'QRIS Netzme',
      'debit' => 'Kartu Debit',
      'transfer' => 'Transfer',
      _ => k,
    };

IconData _kodeIcon(String k) => switch (k) {
      'cash' => Icons.payments_rounded,
      'qris' || 'qris_netzme' => Icons.qr_code_rounded,
      'debit' => Icons.credit_card_rounded,
      'transfer' => Icons.account_balance_rounded,
      _ => Icons.account_balance_wallet_rounded,
    };

// Semua metode boleh dihapus: daftar ini master-data owner dan TIDAK dipakai
// layar bayar kasir (checkout memakai enum PaymentMethod tersendiri).
bool _isDeletable(MetodePembayaranModel m) => true;

class OwnerMetodePembayaranPage extends StatefulWidget {
  const OwnerMetodePembayaranPage({super.key});

  @override
  State<OwnerMetodePembayaranPage> createState() =>
      _OwnerMetodePembayaranPageState();
}

class _OwnerMetodePembayaranPageState extends State<OwnerMetodePembayaranPage> {
  final _datasource = MetodePembayaranRemoteDatasource();
  final List<MetodePembayaranModel> _metodes = [];
  bool _memuat = true;

  @override
  void initState() {
    super.initState();
    _muat();
  }

  Future<void> _muat() async {
    setState(() => _memuat = true);
    try {
      final rows = await _datasource.fetch();
      if (!mounted) return;
      setState(() {
        _metodes
          ..clear()
          ..addAll(rows);
      });
    } on ApiException {
      // Biarkan kosong daripada menampilkan metode contoh.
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
                    'Metode Pembayaran',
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
                        '${_metodes.length}',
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
                  : _metodes.isEmpty
                      ? const _EmptyState()
                      : ListView.separated(
                          padding: const EdgeInsets.fromLTRB(
                            AppSpacing.x4,
                            0,
                            AppSpacing.x4,
                            AppSpacing.x4,
                          ),
                          itemCount: _metodes.length,
                          separatorBuilder: (_, _) =>
                              const SizedBox(height: AppSpacing.x3),
                          itemBuilder: (_, i) => _MetodeCard(
                            metode: _metodes[i],
                            onTap: () => _onEdit(_metodes[i]),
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
          Icon(Icons.account_balance_wallet_rounded,
              size: 22, color: AppColors.primary),
          const SizedBox(width: AppSpacing.x2),
          Text(
            'Metode Pembayaran',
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

  Future<void> _onEdit(MetodePembayaranModel metode) async {
    final changed = await showDialog<bool>(
      context: context,
      builder: (_) => _MetodeDialog(ds: _datasource, metode: metode),
    );
    if (changed == true && mounted) await _muat();
  }

  Future<void> _onTambah() async {
    final result = await context.push<TambahMetodePembayaranResult>(
      AppRoutes.ownerTambahMetodePembayaran,
    );
    if (result == null || !mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    try {
      await _datasource.create(
        nama: result.nama,
        kode: MetodePembayaranRemoteDatasource.tebakKode(result.nama),
        urutan: _metodes.length,
      );
    } on ApiException catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.message)));
      return;
    }
    await _muat();
  }
}

class _MetodeCard extends StatelessWidget {
  const _MetodeCard({required this.metode, required this.onTap});

  final MetodePembayaranModel metode;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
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
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.12),
                  borderRadius: AppRadius.sm,
                ),
                child: Icon(_kodeIcon(metode.kode),
                    color: AppColors.primary, size: 22),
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
                            metode.nama,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.textTheme.titleSmall
                                ?.copyWith(fontWeight: FontWeight.bold),
                          ),
                        ),
                        const SizedBox(width: AppSpacing.x2),
                        if (!metode.isActive)
                          _Badge(
                              label: 'Nonaktif',
                              color: AppColors.onSurfaceVariant),
                        if (!_isDeletable(metode))
                          Padding(
                            padding:
                                const EdgeInsets.only(left: AppSpacing.x1),
                            child: Icon(Icons.lock_outline_rounded,
                                size: 14, color: AppColors.onSurfaceVariant),
                          ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.x1),
                    Text(
                      _kodeLabel(metode.kode),
                      style: AppTypography.textTheme.bodySmall?.copyWith(
                        color: AppColors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.x2),
              const Icon(Icons.chevron_right_rounded,
                  size: 18, color: AppColors.onSurfaceVariant),
            ],
          ),
        ),
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: AppRadius.full,
      ),
      child: Text(
        label,
        style: AppTypography.textTheme.labelSmall?.copyWith(
          color: color,
          fontWeight: FontWeight.w700,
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
          Icon(Icons.account_balance_wallet_outlined,
              size: 52, color: Colors.grey.shade400),
          const SizedBox(height: AppSpacing.x3),
          Text(
            'Belum ada metode pembayaran.',
            style: AppTypography.textTheme.bodyMedium?.copyWith(
              color: AppColors.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

// ── Detail / edit dialog ───────────────────────────────────────────────────────

class _MetodeDialog extends StatefulWidget {
  const _MetodeDialog({required this.ds, required this.metode});

  final MetodePembayaranRemoteDatasource ds;
  final MetodePembayaranModel metode;

  @override
  State<_MetodeDialog> createState() => _MetodeDialogState();
}

class _MetodeDialogState extends State<_MetodeDialog> {
  late final TextEditingController _namaCtrl;
  late String _kode;
  late bool _isActive;
  bool _saving = false;

  bool get _locked => !_isDeletable(widget.metode); // metode tunai terkunci

  @override
  void initState() {
    super.initState();
    _namaCtrl = TextEditingController(text: widget.metode.nama);
    _kode = widget.metode.kode;
    _isActive = widget.metode.isActive;
  }

  @override
  void dispose() {
    _namaCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: AppRadius.lg),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 460),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.x5,
                AppSpacing.x4,
                AppSpacing.x3,
                AppSpacing.x3,
              ),
              child: Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.12),
                      borderRadius: AppRadius.sm,
                    ),
                    child: Icon(_kodeIcon(_kode),
                        color: AppColors.primary, size: 22),
                  ),
                  const SizedBox(width: AppSpacing.x3),
                  Expanded(
                    child: Text(
                      'Detail Metode',
                      style: AppTypography.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close_rounded),
                    color: AppColors.onSurfaceVariant,
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            Padding(
              padding: const EdgeInsets.all(AppSpacing.x5),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _label('Nama Metode'),
                  const SizedBox(height: AppSpacing.x2),
                  TextField(
                    controller: _namaCtrl,
                    style: AppTypography.textTheme.bodyMedium,
                    decoration: _inputDecoration(),
                  ),
                  const SizedBox(height: AppSpacing.x4),
                  Row(
                    children: [
                      _label('Jenis / Kode'),
                      if (_locked) ...[
                        const SizedBox(width: AppSpacing.x2),
                        Icon(Icons.lock_outline_rounded,
                            size: 14, color: AppColors.onSurfaceVariant),
                      ],
                    ],
                  ),
                  const SizedBox(height: AppSpacing.x2),
                  if (_locked)
                    _lockedKode()
                  else
                    Wrap(
                      spacing: AppSpacing.x2,
                      runSpacing: AppSpacing.x2,
                      children: _kKodeOptions
                          .map((k) => _KodeChoice(
                                label: _kodeLabel(k),
                                icon: _kodeIcon(k),
                                selected: _kode == k,
                                onTap: () => setState(() => _kode = k),
                              ))
                          .toList(),
                    ),
                  const SizedBox(height: AppSpacing.x3),
                  Row(
                    children: [
                      Text(
                        'Aktif',
                        style: AppTypography.textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const Spacer(),
                      Switch(
                        value: _isActive,
                        onChanged: (v) => setState(() => _isActive = v),
                        activeThumbColor: AppColors.primary,
                        activeTrackColor:
                            AppColors.primary.withValues(alpha: 0.5),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.x4),
                  Row(
                    children: [
                      if (!_locked) ...[
                        Expanded(
                          child: _Button(
                            label: 'Hapus',
                            icon: Icons.delete_outline_rounded,
                            color: AppColors.error,
                            filled: false,
                            onTap: _saving ? null : _onHapus,
                          ),
                        ),
                        const SizedBox(width: AppSpacing.x3),
                      ],
                      Expanded(
                        flex: 2,
                        child: _Button(
                          label: _saving ? 'Menyimpan…' : 'Simpan',
                          icon: Icons.check_rounded,
                          color: AppColors.tertiary,
                          filled: true,
                          onTap: _saving ? null : _onSimpan,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _label(String t) => Text(
        t,
        style: AppTypography.textTheme.bodyMedium?.copyWith(
          fontWeight: FontWeight.w600,
        ),
      );

  Widget _lockedKode() => Container(
        padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.x3, vertical: AppSpacing.x3),
        decoration: BoxDecoration(
          color: AppColors.background,
          borderRadius: AppRadius.sm,
          border: Border.all(color: AppColors.outlineVariant),
        ),
        child: Row(
          children: [
            Icon(_kodeIcon(_kode), size: 18, color: AppColors.onSurfaceVariant),
            const SizedBox(width: AppSpacing.x2),
            Text(
              _kodeLabel(_kode),
              style: AppTypography.textTheme.bodyMedium?.copyWith(
                color: AppColors.onSurfaceVariant,
              ),
            ),
          ],
        ),
      );

  InputDecoration _inputDecoration() => InputDecoration(
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.x3,
          vertical: AppSpacing.x3,
        ),
        border: OutlineInputBorder(
          borderRadius: AppRadius.sm,
          borderSide: BorderSide(color: AppColors.outline),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: AppRadius.sm,
          borderSide: BorderSide(color: AppColors.outline),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: AppRadius.sm,
          borderSide: const BorderSide(color: AppColors.primary, width: 2),
        ),
      );

  Future<void> _onSimpan() async {
    final nama = _namaCtrl.text.trim();
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    if (nama.isEmpty) {
      messenger.showSnackBar(
          const SnackBar(content: Text('Nama metode wajib diisi')));
      return;
    }
    setState(() => _saving = true);
    try {
      await widget.ds.update(
        widget.metode.metodeId,
        nama: nama,
        kode: _locked ? null : _kode,
        isActive: _isActive,
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      messenger.showSnackBar(SnackBar(content: Text(e.message)));
      return;
    }
    if (!mounted) return;
    messenger.showSnackBar(const SnackBar(
      content: Text('Metode pembayaran diperbarui'),
      backgroundColor: AppColors.tertiary,
      behavior: SnackBarBehavior.floating,
    ));
    navigator.pop(true);
  }

  Future<void> _onHapus() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => const _HapusConfirmDialog(),
    );
    if (confirmed != true || !mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    setState(() => _saving = true);
    try {
      await widget.ds.delete(widget.metode.metodeId);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      messenger.showSnackBar(SnackBar(content: Text(e.message)));
      return;
    }
    if (!mounted) return;
    navigator.pop(true);
  }
}

class _KodeChoice extends StatelessWidget {
  const _KodeChoice({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.x3, vertical: AppSpacing.x2),
        decoration: BoxDecoration(
          color: selected
              ? AppColors.primary.withValues(alpha: 0.12)
              : AppColors.background,
          borderRadius: AppRadius.full,
          border: Border.all(
            color: selected ? AppColors.primary : AppColors.outlineVariant,
            width: selected ? 1.5 : 1,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon,
                size: 15,
                color: selected ? AppColors.primary : AppColors.onSurfaceVariant),
            const SizedBox(width: 6),
            Text(
              label,
              style: AppTypography.textTheme.labelMedium?.copyWith(
                color: selected ? AppColors.primary : AppColors.onSurface,
                fontWeight: selected ? FontWeight.bold : FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Button extends StatelessWidget {
  const _Button({
    required this.label,
    required this.icon,
    required this.color,
    required this.filled,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final Color color;
  final bool filled;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final fg = filled ? Colors.white : color;
    return Material(
      color: filled ? color : Colors.transparent,
      borderRadius: AppRadius.md,
      child: InkWell(
        onTap: onTap,
        borderRadius: AppRadius.md,
        child: Container(
          height: 48,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: AppRadius.md,
            border: filled ? null : Border.all(color: color),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 18, color: fg),
              const SizedBox(width: AppSpacing.x2),
              Text(
                label,
                style: AppTypography.textTheme.titleSmall?.copyWith(
                  color: fg,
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

class _HapusConfirmDialog extends StatelessWidget {
  const _HapusConfirmDialog();

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: AppRadius.lg),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.x5),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 64,
              height: 64,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: AppColors.error.withValues(alpha: 0.12),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.delete_outline_rounded,
                  color: AppColors.error, size: 34),
            ),
            const SizedBox(height: AppSpacing.x4),
            Text(
              'Hapus metode ini?',
              style: AppTypography.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppSpacing.x2),
            Text(
              'Tindakan ini tidak dapat dibatalkan.',
              style: AppTypography.textTheme.bodySmall?.copyWith(
                color: AppColors.onSurfaceVariant,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppSpacing.x5),
            Row(
              children: [
                Expanded(
                  child: _Button(
                    label: 'Batal',
                    icon: Icons.close_rounded,
                    color: AppColors.onSurfaceVariant,
                    filled: false,
                    onTap: () => Navigator.of(context).pop(false),
                  ),
                ),
                const SizedBox(width: AppSpacing.x3),
                Expanded(
                  child: _Button(
                    label: 'Hapus',
                    icon: Icons.delete_outline_rounded,
                    color: AppColors.error,
                    filled: true,
                    onTap: () => Navigator.of(context).pop(true),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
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
