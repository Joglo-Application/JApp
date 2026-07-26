import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/network/api_exception.dart';
import '../../../../core/router/app_routes.dart';
import '../../../pos/data/datasources/loyalty_remote_datasource.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import 'owner_tambah_loyalty_diskon_page.dart';
import 'owner_tambah_loyalty_produk_gratis_page.dart';

enum _LoyaltyType { diskon, produkGratis }

String _rp(num v) {
  final s = v.round().toString();
  final buf = StringBuffer('Rp ');
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) buf.write('.');
    buf.write(s[i]);
  }
  return buf.toString();
}

String _valueLabel(LoyaltyRewardModel r) {
  if (r.isProdukGratis) return r.namaMenu ?? 'Produk Gratis';
  if (r.diskonTipe == 'percent') {
    return '${(r.diskonNilai ?? 0).toStringAsFixed(0)}%';
  }
  return _rp(r.diskonNilai ?? 0);
}

class OwnerLoyaltyPointPage extends StatefulWidget {
  const OwnerLoyaltyPointPage({super.key});

  @override
  State<OwnerLoyaltyPointPage> createState() => _OwnerLoyaltyPointPageState();
}

class _OwnerLoyaltyPointPageState extends State<OwnerLoyaltyPointPage> {
  final _datasource = LoyaltyRemoteDatasource();
  final List<LoyaltyRewardModel> _rewards = [];
  bool _memuat = true;

  @override
  void initState() {
    super.initState();
    _muat();
  }

  Future<void> _muat() async {
    setState(() => _memuat = true);
    try {
      final rows = await _datasource.fetchRewards(semua: true);
      if (!mounted) return;
      setState(() {
        _rewards
          ..clear()
          ..addAll(rows);
      });
    } on ApiException {
      // Biarkan kosong daripada menampilkan reward contoh.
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
                    'Penukaran Point',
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
                        '${_rewards.length}',
                        style: AppTypography.textTheme.labelMedium?.copyWith(
                          color: AppColors.primary,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            Expanded(
              child: _memuat
                  ? const Center(child: CircularProgressIndicator())
                  : _rewards.isEmpty
                      ? const _EmptyState()
                      : ListView.separated(
                          padding: const EdgeInsets.fromLTRB(
                            AppSpacing.x4,
                            0,
                            AppSpacing.x4,
                            AppSpacing.x4,
                          ),
                          itemCount: _rewards.length,
                          separatorBuilder: (_, _) =>
                              const SizedBox(height: AppSpacing.x3),
                          itemBuilder: (_, i) => _RewardCard(
                            reward: _rewards[i],
                            onTap: () => _onEdit(_rewards[i]),
                          ),
                        ),
            ),
            _TambahButton(onTap: _onTambah),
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
          Icon(Icons.workspace_premium_rounded,
              size: 22, color: AppColors.primary),
          const SizedBox(width: AppSpacing.x2),
          Text(
            'Loyalty Point',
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

  Future<void> _onEdit(LoyaltyRewardModel reward) async {
    final changed = await showDialog<bool>(
      context: context,
      builder: (_) => _RewardDialog(ds: _datasource, reward: reward),
    );
    if (changed == true && mounted) await _muat();
  }

  Future<void> _onTambah() async {
    final type = await showDialog<_LoyaltyType>(
      context: context,
      builder: (_) => const _PilihJenisDialog(),
    );
    if (type == null || !mounted) return;

    switch (type) {
      case _LoyaltyType.diskon:
        final result = await context.push<LoyaltyDiskonResult>(
          AppRoutes.ownerTambahLoyaltyDiskon,
        );
        if (result == null || !mounted) return;
        final messenger = ScaffoldMessenger.of(context);
        try {
          await _datasource.createReward(
            nama: 'Diskon ${result.diskonDisplay}',
            tipe: 'diskon',
            poin: result.points,
            diskonTipe: result.tipe,
            diskonNilai: result.nilai,
          );
        } on ApiException catch (e) {
          messenger.showSnackBar(SnackBar(content: Text(e.message)));
          return;
        }
        await _muat();
      case _LoyaltyType.produkGratis:
        final result = await context.push<LoyaltyProdukGratisResult>(
          AppRoutes.ownerTambahLoyaltyProdukGratis,
        );
        if (result == null || !mounted) return;
        final messenger = ScaffoldMessenger.of(context);
        try {
          await _datasource.createReward(
            nama: 'Gratis ${result.qty} ${result.productName}',
            tipe: 'produk_gratis',
            poin: result.points,
            menuId: result.menuId,
          );
        } on ApiException catch (e) {
          messenger.showSnackBar(SnackBar(content: Text(e.message)));
          return;
        }
        await _muat();
    }
  }
}

// ── Reward card ────────────────────────────────────────────────────────────────

class _RewardCard extends StatelessWidget {
  const _RewardCard({required this.reward, required this.onTap});

  final LoyaltyRewardModel reward;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isDiskon = !reward.isProdukGratis;
    final accent = isDiskon ? AppColors.error : AppColors.tertiary;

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
                  color: accent.withValues(alpha: 0.12),
                  borderRadius: AppRadius.sm,
                ),
                child: Icon(
                  isDiskon
                      ? Icons.discount_rounded
                      : Icons.card_giftcard_rounded,
                  color: accent,
                  size: 22,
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
                            reward.nama,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.textTheme.titleSmall
                                ?.copyWith(fontWeight: FontWeight.bold),
                          ),
                        ),
                        const SizedBox(width: AppSpacing.x2),
                        if (!reward.isActive)
                          _Badge(
                              label: 'Nonaktif',
                              color: AppColors.onSurfaceVariant),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.x1),
                    Row(
                      children: [
                        Icon(
                          isDiskon
                              ? Icons.sell_outlined
                              : Icons.restaurant_menu_rounded,
                          size: 13,
                          color: AppColors.onSurfaceVariant,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          _valueLabel(reward),
                          style: AppTypography.textTheme.bodySmall?.copyWith(
                            color: AppColors.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.x3),
              Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.x2, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.12),
                  borderRadius: AppRadius.full,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.stars_rounded,
                        size: 14, color: AppColors.primary),
                    const SizedBox(width: 4),
                    Text(
                      '${reward.poin}',
                      style: AppTypography.textTheme.labelMedium?.copyWith(
                        color: AppColors.primary,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.x1),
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
          Icon(Icons.workspace_premium_outlined,
              size: 52, color: Colors.grey.shade400),
          const SizedBox(height: AppSpacing.x3),
          Text(
            'Belum ada reward penukaran poin.',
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

class _RewardDialog extends StatefulWidget {
  const _RewardDialog({required this.ds, required this.reward});

  final LoyaltyRemoteDatasource ds;
  final LoyaltyRewardModel reward;

  @override
  State<_RewardDialog> createState() => _RewardDialogState();
}

class _RewardDialogState extends State<_RewardDialog> {
  late final TextEditingController _namaCtrl;
  late final TextEditingController _poinCtrl;
  late bool _isActive;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _namaCtrl = TextEditingController(text: widget.reward.nama);
    _poinCtrl = TextEditingController(text: '${widget.reward.poin}');
    _isActive = widget.reward.isActive;
  }

  @override
  void dispose() {
    _namaCtrl.dispose();
    _poinCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final r = widget.reward;
    final isDiskon = !r.isProdukGratis;
    final accent = isDiskon ? AppColors.error : AppColors.tertiary;

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: AppRadius.lg),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 460),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Header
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
                      color: accent.withValues(alpha: 0.12),
                      borderRadius: AppRadius.sm,
                    ),
                    child: Icon(
                      isDiskon
                          ? Icons.discount_rounded
                          : Icons.card_giftcard_rounded,
                      color: accent,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.x3),
                  Expanded(
                    child: Text(
                      'Detail Reward',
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
                  // Info (read-only)
                  Container(
                    padding: const EdgeInsets.all(AppSpacing.x3),
                    decoration: BoxDecoration(
                      color: AppColors.background,
                      borderRadius: AppRadius.sm,
                    ),
                    child: Row(
                      children: [
                        _infoBlock('Jenis',
                            isDiskon ? 'Diskon' : 'Produk Gratis'),
                        Container(
                          width: 1,
                          height: 32,
                          color: AppColors.outlineVariant,
                        ),
                        _infoBlock('Nilai', _valueLabel(r)),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.x4),
                  _label('Nama Reward'),
                  const SizedBox(height: AppSpacing.x2),
                  _input(_namaCtrl),
                  const SizedBox(height: AppSpacing.x4),
                  _label('Poin Dibutuhkan'),
                  const SizedBox(height: AppSpacing.x2),
                  _input(
                    _poinCtrl,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    suffix: 'Poin',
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

  Widget _infoBlock(String label, String value) => Expanded(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.x2),
          child: Column(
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
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ),
      );

  Widget _label(String t) => Text(
        t,
        style: AppTypography.textTheme.bodyMedium?.copyWith(
          fontWeight: FontWeight.w600,
        ),
      );

  Widget _input(
    TextEditingController controller, {
    TextInputType? keyboardType,
    List<TextInputFormatter>? inputFormatters,
    String? suffix,
  }) {
    return TextField(
      controller: controller,
      keyboardType: keyboardType,
      inputFormatters: inputFormatters,
      style: AppTypography.textTheme.bodyMedium,
      decoration: InputDecoration(
        suffixText: suffix,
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
      ),
    );
  }

  Future<void> _onSimpan() async {
    final nama = _namaCtrl.text.trim();
    final poin = int.tryParse(_poinCtrl.text.trim()) ?? 0;
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);

    if (nama.isEmpty || poin <= 0) {
      messenger.showSnackBar(const SnackBar(
          content: Text('Nama dan poin (> 0) wajib diisi')));
      return;
    }

    setState(() => _saving = true);
    try {
      await widget.ds.updateReward(
        widget.reward.rewardId,
        nama: nama,
        poin: poin,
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
      content: Text('Reward berhasil diperbarui'),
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
      await widget.ds.deleteReward(widget.reward.rewardId);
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
              'Hapus reward ini?',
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
      color: AppColors.tertiary,
      child: InkWell(
        onTap: onTap,
        child: SafeArea(
          top: false,
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.x4),
            alignment: Alignment.center,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.add_rounded,
                    color: AppColors.onTertiary, size: 20),
                const SizedBox(width: AppSpacing.x2),
                Text(
                  'Tambah Reward',
                  style: AppTypography.textTheme.titleMedium?.copyWith(
                    color: AppColors.onTertiary,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PilihJenisDialog extends StatelessWidget {
  const _PilihJenisDialog();

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: AppRadius.lg),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.x4),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Text(
                  'Pilih Jenis Reward',
                  style: AppTypography.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: AppColors.onSurface,
                  ),
                ),
                const Spacer(),
                InkWell(
                  onTap: () => Navigator.of(context).pop(),
                  borderRadius: AppRadius.full,
                  child: const Icon(Icons.close_rounded, size: 24),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.x2),
            _DialogOption(
              icon: Icons.discount_rounded,
              iconColor: AppColors.error,
              label: 'Diskon',
              onTap: () => Navigator.of(context).pop(_LoyaltyType.diskon),
            ),
            const Divider(
              height: 1,
              thickness: 1,
              color: AppColors.outlineVariant,
            ),
            _DialogOption(
              icon: Icons.card_giftcard_rounded,
              iconColor: AppColors.tertiary,
              label: 'Produk Gratis',
              onTap: () => Navigator.of(context).pop(_LoyaltyType.produkGratis),
            ),
          ],
        ),
      ),
    );
  }
}

class _DialogOption extends StatelessWidget {
  const _DialogOption({
    required this.icon,
    required this.iconColor,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final Color iconColor;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: AppRadius.sm,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.x2,
          vertical: AppSpacing.x3,
        ),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: iconColor,
                borderRadius: AppRadius.sm,
              ),
              child: Icon(icon, color: Colors.white, size: 20),
            ),
            const SizedBox(width: AppSpacing.x3),
            Expanded(
              child: Text(
                label,
                style: AppTypography.textTheme.bodyLarge?.copyWith(
                  color: AppColors.onSurface,
                ),
              ),
            ),
            const Icon(
              Icons.chevron_right_rounded,
              color: AppColors.onSurfaceVariant,
            ),
          ],
        ),
      ),
    );
  }
}
