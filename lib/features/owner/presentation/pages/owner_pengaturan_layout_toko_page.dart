import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/network/api_exception.dart';
import '../../../../core/router/app_routes.dart';
import '../../data/datasources/layout_toko_remote_datasource.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import 'owner_pengaturan_layout_toko_edit_page.dart';

/// "Denah Restoran" — owner-managed list of floor layouts (Lantai 1, Lantai 2,
/// Outdoor, etc.), each holding its own set of tables. Tapping "Tambah" or a
/// card's "Edit" link pushes [OwnerPengaturanLayoutTokoEditPage] and applies
/// whatever [LayoutTokoEditResult] comes back.
class OwnerPengaturanLayoutTokoPage extends StatefulWidget {
  const OwnerPengaturanLayoutTokoPage({super.key});

  @override
  State<OwnerPengaturanLayoutTokoPage> createState() =>
      _OwnerPengaturanLayoutTokoPageState();
}

class _OwnerPengaturanLayoutTokoPageState
    extends State<OwnerPengaturanLayoutTokoPage> {
  final _datasource = LayoutTokoRemoteDatasource();
  final List<LayoutTokoData> _layouts = [];
  bool _memuat = true;

  @override
  void initState() {
    super.initState();
    _muat();
  }

  Future<void> _muat() async {
    setState(() => _memuat = true);
    try {
      final rows = await _datasource.fetchLayouts();
      if (!mounted) return;
      setState(() {
        _layouts
          ..clear()
          ..addAll(
            rows.map(
              (r) => LayoutTokoData(
                areaId: r.areaId,
                nama: r.nama,
                meja: r.mejaNomor,
              ),
            ),
          );
      });
    } on ApiException {
      // Biarkan kosong daripada menampilkan denah contoh.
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
          children: [
            _buildHeader(context),
            const Divider(
              height: 1,
              thickness: 1,
              color: AppColors.outlineVariant,
            ),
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
                    'Denah Restoran',
                    style: AppTypography.textTheme.titleSmall?.copyWith(
                      color: AppColors.onSurface,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  if (!_memuat) ...[
                    const SizedBox(width: AppSpacing.x2),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.primary.withValues(alpha: 0.12),
                        borderRadius: AppRadius.full,
                      ),
                      child: Text(
                        '${_layouts.length}',
                        style: AppTypography.textTheme.labelMedium?.copyWith(
                          color: AppColors.primary,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                  const Spacer(),
                  _TambahButton(onTap: _onTambahLayout),
                ],
              ),
            ),
            if (!_memuat && _layouts.length > 1)
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.x4,
                  0,
                  AppSpacing.x4,
                  AppSpacing.x2,
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.swap_vert_rounded,
                      size: 15,
                      color: AppColors.onSurfaceVariant,
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        'Seret untuk mengurutkan — urutan atas = paling kiri '
                        'di Pilih Meja POS.',
                        style: AppTypography.textTheme.bodySmall?.copyWith(
                          color: AppColors.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            Expanded(
              child: _memuat
                  ? const Center(child: CircularProgressIndicator())
                  : _layouts.isEmpty
                  ? const _EmptyState()
                  : ReorderableListView.builder(
                      padding: const EdgeInsets.fromLTRB(
                        AppSpacing.x4,
                        0,
                        AppSpacing.x4,
                        AppSpacing.x4,
                      ),
                      itemCount: _layouts.length,
                      buildDefaultDragHandles: false,
                      onReorder: _onReorder,
                      itemBuilder: (_, i) => Padding(
                        key: ValueKey(_layouts[i].areaId),
                        padding: const EdgeInsets.only(bottom: AppSpacing.x3),
                        child: _LayoutCard(
                          data: _layouts[i],
                          onEdit: () => _onEditLayout(i),
                          dragHandle: ReorderableDragStartListener(
                            index: i,
                            child: const MouseRegion(
                              cursor: SystemMouseCursors.grab,
                              child: Icon(
                                Icons.drag_indicator_rounded,
                                color: AppColors.onSurfaceVariant,
                              ),
                            ),
                          ),
                        ),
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
          Icon(Icons.grid_view_rounded, size: 22, color: AppColors.primary),
          const SizedBox(width: AppSpacing.x2),
          Text(
            'Layout Toko',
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

  Future<void> _onTambahLayout() async {
    final result = await context.push<LayoutTokoEditResult>(
      AppRoutes.ownerPengaturanLayoutTokoEdit,
    );
    if (result == null || result.data == null || !mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    try {
      await _datasource.createLayout(
        nama: result.data!.nama,
        mejaNomor: result.data!.meja,
        urutan: _layouts.length,
      );
    } on ApiException catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.message)));
      return;
    }
    await _muat();
  }

  Future<void> _onEditLayout(int index) async {
    final result = await context.push<LayoutTokoEditResult>(
      AppRoutes.ownerPengaturanLayoutTokoEdit,
      extra: _layouts[index],
    );
    if (result == null || !mounted) return;
    final lama = _layouts[index];
    final messenger = ScaffoldMessenger.of(context);
    try {
      if (result.deleted) {
        await _datasource.deleteLayout(lama.areaId);
      } else if (result.data != null) {
        await _datasource.updateLayout(
          areaId: lama.areaId,
          nama: result.data!.nama,
          mejaNomorBaru: result.data!.meja,
          mejaNomorLama: lama.meja,
        );
      }
    } on ApiException catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.message)));
      return;
    }
    await _muat();
  }

  /// Simpan urutan baru setelah drag. Memakai `onReorder` (kompatibel semua
  /// versi Flutter) — `newIndex` dinaikkan bila item dipindah ke bawah.
  Future<void> _onReorder(int oldIndex, int newIndex) async {
    setState(() {
      if (newIndex > oldIndex) newIndex -= 1;
      final item = _layouts.removeAt(oldIndex);
      _layouts.insert(newIndex, item);
    });
    final messenger = ScaffoldMessenger.of(context);
    try {
      await _datasource.reorder(_layouts.map((l) => l.areaId).toList());
    } on ApiException catch (e) {
      if (!mounted) return;
      messenger.showSnackBar(SnackBar(content: Text(e.message)));
      await _muat(); // pulihkan urutan asli bila gagal simpan
    }
  }
}

// ── Tambah button ────────────────────────────────────────────────────────────

class _TambahButton extends StatelessWidget {
  const _TambahButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.primary,
      borderRadius: AppRadius.sm,
      child: InkWell(
        onTap: onTap,
        borderRadius: AppRadius.sm,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.x5,
            vertical: AppSpacing.x3,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.add_rounded,
                color: AppColors.onPrimary,
                size: 20,
              ),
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

// ── Layout card ──────────────────────────────────────────────────────────────

class _LayoutCard extends StatelessWidget {
  const _LayoutCard({
    required this.data,
    required this.onEdit,
    this.dragHandle,
  });

  final LayoutTokoData data;
  final VoidCallback onEdit;
  final Widget? dragHandle;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: AppRadius.md,
        border: Border.all(color: AppColors.outlineVariant),
      ),
      clipBehavior: Clip.antiAlias,
      child: Row(
        children: [
          if (dragHandle != null)
            Padding(
              padding: const EdgeInsets.only(left: AppSpacing.x2),
              child: dragHandle,
            ),
          Expanded(
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: onEdit,
                child: Padding(
                  padding: EdgeInsets.fromLTRB(
                    dragHandle != null ? AppSpacing.x2 : AppSpacing.x4,
                    AppSpacing.x4,
                    AppSpacing.x4,
                    AppSpacing.x4,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 40,
                            height: 40,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: AppColors.primary.withValues(alpha: 0.12),
                              borderRadius: AppRadius.sm,
                            ),
                            child: Icon(
                              Icons.layers_rounded,
                              size: 20,
                              color: AppColors.primary,
                            ),
                          ),
                          const SizedBox(width: AppSpacing.x3),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  data.nama,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppTypography.textTheme.titleSmall
                                      ?.copyWith(fontWeight: FontWeight.bold),
                                ),
                                Text(
                                  '${data.meja.length} meja',
                                  style: AppTypography.textTheme.bodySmall
                                      ?.copyWith(
                                        color: AppColors.onSurfaceVariant,
                                      ),
                                ),
                              ],
                            ),
                          ),
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.edit_rounded,
                                size: 15,
                                color: AppColors.primary,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                'Edit',
                                style: AppTypography.textTheme.labelLarge
                                    ?.copyWith(
                                      color: AppColors.primary,
                                      fontWeight: FontWeight.bold,
                                    ),
                              ),
                            ],
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.x3),
                      if (data.meja.isEmpty)
                        Text(
                          'Belum ada meja.',
                          style: AppTypography.textTheme.bodySmall?.copyWith(
                            color: AppColors.onSurfaceVariant,
                          ),
                        )
                      else
                        Wrap(
                          spacing: AppSpacing.x2,
                          runSpacing: AppSpacing.x2,
                          children: [
                            for (final nomor in data.meja)
                              _MejaChip(nomor: nomor),
                          ],
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MejaChip extends StatelessWidget {
  const _MejaChip({required this.nomor});

  final String nomor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.x3,
        vertical: 6,
      ),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: AppRadius.sm,
        border: Border.all(color: AppColors.outlineVariant),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.table_restaurant_rounded,
            size: 13,
            color: AppColors.onSurfaceVariant,
          ),
          const SizedBox(width: 4),
          Text(
            nomor,
            style: AppTypography.textTheme.labelMedium?.copyWith(
              color: AppColors.onSurface,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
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
          Icon(Icons.grid_view_rounded, size: 52, color: Colors.grey.shade400),
          const SizedBox(height: AppSpacing.x3),
          Text(
            'Belum ada denah. Tambahkan lantai/area meja.',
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
