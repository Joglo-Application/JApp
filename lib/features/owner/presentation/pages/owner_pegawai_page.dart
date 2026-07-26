import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../../../../core/network/api_exception.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../data/datasources/absensi_remote_datasource.dart';
import '../../data/datasources/pegawai_remote_datasource.dart';
import '../../data/datasources/pengaturan_remote_datasource.dart';
import '../widgets/navigation/owner_drawer.dart';

enum _StaffRole { supervisor, pointOfSale, dapur, gudang }

extension _StaffRoleLabel on _StaffRole {
  String get label {
    switch (this) {
      case _StaffRole.supervisor:
        return 'Supervisor';
      case _StaffRole.pointOfSale:
        return 'Point Of Sale';
      case _StaffRole.dapur:
        return 'Dapur';
      case _StaffRole.gudang:
        return 'Gudang';
    }
  }

  Color get color => switch (this) {
        _StaffRole.supervisor => const Color(0xFF7E57C2),
        _StaffRole.pointOfSale => AppColors.primary,
        _StaffRole.dapur => AppColors.error,
        _StaffRole.gudang => AppColors.tertiary,
      };

  IconData get icon => switch (this) {
        _StaffRole.supervisor => Icons.shield_moon_rounded,
        _StaffRole.pointOfSale => Icons.point_of_sale_rounded,
        _StaffRole.dapur => Icons.restaurant_rounded,
        _StaffRole.gudang => Icons.warehouse_rounded,
      };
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

/// "04:59:35" → "04:59"; melewatkan placeholder "-".
String _shortTime(String t) =>
    t.length >= 5 && t.contains(':') ? t.substring(0, 5) : t;

/// Pesan error yang ramah dari BE: gabungkan fieldErrors validasi bila ada,
/// selain itu pakai pesan langsung (mis. "Username sudah terpakai").
String _errText(Object e, String fallback) {
  if (e is ApiException) {
    final fe = e.details?['fieldErrors'];
    if (fe is Map) {
      final msgs = fe.values
          .whereType<List>()
          .expand((l) => l)
          .map((m) => '$m')
          .toList();
      if (msgs.isNotEmpty) return msgs.join('\n');
    }
    return e.message;
  }
  return fallback;
}

final _usernameRe = RegExp(r'^[a-zA-Z0-9_]+$');
final _emailRe = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

class _StaffData {
  _StaffData({
    required this.nama,
    required this.idAkses,
    required this.role,
    this.userId,
    this.email = '',
    this.kataSandi = '',
  });

  int? userId;
  String nama;
  String idAkses;
  _StaffRole role;
  String email;
  String kataSandi;
}

class _EditResult {
  const _EditResult.deleted() : deleted = true, staff = null;
  const _EditResult.saved(this.staff)
      : deleted = false;

  final bool deleted;
  final _StaffData? staff;
}

class OwnerPegawaiPage extends StatefulWidget {
  const OwnerPegawaiPage({super.key});

  @override
  State<OwnerPegawaiPage> createState() => _OwnerPegawaiPageState();
}

class _OwnerPegawaiPageState extends State<OwnerPegawaiPage> {
  final _datasource = PegawaiRemoteDatasourceImpl();
  final Map<_StaffRole, List<_StaffData>> _staffByRole = {
    _StaffRole.supervisor: [],
    _StaffRole.pointOfSale: [],
    _StaffRole.dapur: [],
    _StaffRole.gudang: [],
  };
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadStaff();
  }

  static _StaffRole? _roleFromApi(String r) => switch (r) {
        'supervisor' => _StaffRole.supervisor,
        'kasir' => _StaffRole.pointOfSale,
        'dapur' => _StaffRole.dapur,
        'gudang' => _StaffRole.gudang,
        // admin/owner tak ditampilkan di daftar pegawai operasional.
        _ => null,
      };

  static String _roleToApi(_StaffRole r) => switch (r) {
        _StaffRole.supervisor => 'supervisor',
        _StaffRole.pointOfSale => 'kasir',
        _StaffRole.dapur => 'dapur',
        _StaffRole.gudang => 'gudang',
      };

  Future<void> _loadStaff() async {
    setState(() => _loading = true);
    try {
      final users = await _datasource.fetchAll();
      final map = {
        _StaffRole.supervisor: <_StaffData>[],
        _StaffRole.pointOfSale: <_StaffData>[],
        _StaffRole.dapur: <_StaffData>[],
        _StaffRole.gudang: <_StaffData>[],
      };
      for (final u in users) {
        final role = _roleFromApi(u.role);
        if (role == null) continue;
        map[role]!.add(_StaffData(
          userId: u.userId,
          nama: u.namaUser,
          idAkses: u.username,
          role: role,
          email: u.email ?? '',
        ));
      }
      if (!mounted) return;
      setState(() {
        _staffByRole
          ..clear()
          ..addAll(map);
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  void _snack(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surface,
      drawer: const OwnerDrawer(activePage: OwnerDrawerPage.pegawai),
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            _buildAppBar(context),
            Expanded(
              child: _loading
                  ? const Center(child: CircularProgressIndicator())
                  : ListView(
                      padding: const EdgeInsets.fromLTRB(
                        AppSpacing.x4,
                        0,
                        AppSpacing.x4,
                        AppSpacing.x6,
                      ),
                      children: _StaffRole.values
                          .map((role) => _buildRoleSection(context, role))
                          .toList(),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAppBar(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: AppColors.secondary,
        border: Border(bottom: BorderSide(color: AppColors.secondaryContainer)),
      ),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.x4,
            vertical: AppSpacing.x3,
          ),
          child: Row(
            children: [
              _HamburgerButton(),
              const SizedBox(width: AppSpacing.x3),
              Expanded(
                child: Text(
                  'Pegawai',
                  style: AppTypography.textTheme.headlineSmall?.copyWith(
                    color: AppColors.onSecondary,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              _AppBarButton(
                label: 'Kehadiran',
                icon: Icons.co_present_rounded,
                filled: true,
                onTap: () => _showKehadiranSheet(context),
              ),
              const SizedBox(width: AppSpacing.x2),
              _AppBarButton(
                label: 'Pengaturan',
                onTap: () => _showPengaturanSheet(context),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildRoleSection(BuildContext context, _StaffRole role) {
    final staff = _staffByRole[role]!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: AppSpacing.x5),
        Row(
          children: [
            Container(
              width: 32,
              height: 32,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: role.color.withValues(alpha: 0.12),
                borderRadius: AppRadius.sm,
              ),
              child: Icon(role.icon, size: 18, color: role.color),
            ),
            const SizedBox(width: AppSpacing.x2),
            Text(
              role.label,
              style: AppTypography.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
                color: AppColors.onSurface,
              ),
            ),
            const SizedBox(width: AppSpacing.x2),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: AppColors.surfaceContainerHighest,
                borderRadius: AppRadius.full,
              ),
              child: Text(
                '${staff.length}',
                style: AppTypography.textTheme.labelMedium?.copyWith(
                  color: AppColors.onSurfaceVariant,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            const Spacer(),
            _AddIconButton(
              onTap: () => _showTambahSheet(context, preselectedRole: role),
            ),
          ],
        ),
        if (staff.isEmpty)
          Padding(
            padding: const EdgeInsets.only(top: AppSpacing.x3),
            child: Text(
              'Belum ada ${role.label.toLowerCase()}.',
              style: AppTypography.textTheme.bodySmall?.copyWith(
                color: AppColors.onSurfaceVariant,
              ),
            ),
          ),
        const SizedBox(height: AppSpacing.x3),
        ...staff.asMap().entries.map(
          (entry) => Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.x3),
            child: _StaffItem(
              staff: entry.value,
              onTap: () => _showEditSheet(context, role, entry.key),
              onDelete: () => _onDelete(role, entry.key),
            ),
          ),
        ),
      ],
    );
  }

  Future<void> _onDelete(_StaffRole role, int index) async {
    final staff = _staffByRole[role]![index];
    final id = staff.userId;
    if (id == null) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => _HapusStaffDialog(nama: staff.nama),
    );
    if (ok != true || !mounted) return;
    try {
      await _datasource.delete(id);
      await _loadStaff();
    } catch (_) {
      if (mounted) _snack('Gagal menghapus pegawai');
    }
  }

  Future<void> _showTambahSheet(
    BuildContext context, {
    _StaffRole? preselectedRole,
  }) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (_) => _TambahStaffSheet(
        preselectedRole: preselectedRole,
        onTambah: (staff) async {
          try {
            await _datasource.create(
              namaUser: staff.nama,
              username: staff.idAkses,
              password: staff.kataSandi,
              role: _roleToApi(staff.role),
              email: staff.email.isEmpty ? null : staff.email,
            );
            await _loadStaff();
            return null; // sukses
          } catch (e) {
            return _errText(e, 'Gagal menambah pegawai');
          }
        },
      ),
    );
  }

  Future<void> _showKehadiranSheet(BuildContext context) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (_) => const _KehadiranSheet(),
    );
  }

  Future<void> _showPengaturanSheet(BuildContext context) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (_) => const _PengaturanSheet(),
    );
  }

  Future<void> _showEditSheet(
    BuildContext context,
    _StaffRole role,
    int index,
  ) async {
    final staff = _staffByRole[role]![index];
    final result = await showModalBottomSheet<_EditResult>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (_) => _EditStaffSheet(staff: staff),
    );
    if (result == null) return;
    final id = staff.userId;
    if (id == null) return;
    if (result.deleted) {
      if (!context.mounted) return;
      final ok = await showDialog<bool>(
        context: context,
        builder: (_) => _HapusStaffDialog(nama: staff.nama),
      );
      if (ok != true || !mounted) return;
    }
    try {
      if (result.deleted) {
        await _datasource.delete(id);
      } else {
        final updated = result.staff!;
        await _datasource.update(
          id,
          namaUser: updated.nama,
          username: updated.idAkses,
          role: _roleToApi(updated.role),
          password: updated.kataSandi.isEmpty ? null : updated.kataSandi,
          email: updated.email.isEmpty ? null : updated.email,
        );
      }
      await _loadStaff();
    } catch (e) {
      if (mounted) _snack(_errText(e, 'Gagal menyimpan perubahan'));
    }
  }
}

// ── Hapus confirmation dialog ─────────────────────────────────────────────────

class _HapusStaffDialog extends StatelessWidget {
  const _HapusStaffDialog({required this.nama});

  final String nama;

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
              child: const Icon(Icons.person_remove_rounded,
                  color: AppColors.error, size: 32),
            ),
            const SizedBox(height: AppSpacing.x4),
            Text(
              'Hapus akun pegawai?',
              style: AppTypography.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppSpacing.x2),
            Text.rich(
              TextSpan(
                text: 'Akun ',
                children: [
                  TextSpan(
                    text: nama,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  const TextSpan(
                    text: ' akan dihapus permanen dan tidak dapat login lagi.',
                  ),
                ],
              ),
              style: AppTypography.textTheme.bodySmall?.copyWith(
                color: AppColors.onSurfaceVariant,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppSpacing.x5),
            Row(
              children: [
                Expanded(
                  child: _DialogBtn(
                    label: 'Batal',
                    filled: false,
                    color: AppColors.onSurfaceVariant,
                    onTap: () => Navigator.of(context).pop(false),
                  ),
                ),
                const SizedBox(width: AppSpacing.x3),
                Expanded(
                  child: _DialogBtn(
                    label: 'Hapus',
                    filled: true,
                    color: AppColors.error,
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

class _DialogBtn extends StatelessWidget {
  const _DialogBtn({
    required this.label,
    required this.color,
    required this.filled,
    required this.onTap,
  });

  final String label;
  final Color color;
  final bool filled;
  final VoidCallback onTap;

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
          height: 46,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: AppRadius.md,
            border: filled ? null : Border.all(color: color),
          ),
          child: Text(
            label,
            style: AppTypography.textTheme.titleSmall?.copyWith(
              color: fg,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ),
    );
  }
}

// ── AppBar buttons ────────────────────────────────────────────────────────────

class _HamburgerButton extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.primary,
      borderRadius: AppRadius.md,
      child: InkWell(
        onTap: () => Scaffold.of(context).openDrawer(),
        borderRadius: AppRadius.md,
        child: const SizedBox(
          width: 45,
          height: 45,
          child: Icon(Icons.menu_rounded, color: AppColors.onPrimary, size: 28),
        ),
      ),
    );
  }
}

class _AppBarButton extends StatelessWidget {
  const _AppBarButton({
    required this.label,
    required this.onTap,
    this.icon,
    this.filled = false,
  });

  final String label;
  final VoidCallback onTap;
  final IconData? icon;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: filled ? AppColors.tertiary : Colors.transparent,
      borderRadius: AppRadius.sm,
      child: InkWell(
        onTap: onTap,
        borderRadius: AppRadius.sm,
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.x4,
            vertical: AppSpacing.x2,
          ),
          decoration: filled
              ? null
              : BoxDecoration(
                  border: Border.all(color: AppColors.onSecondary),
                  borderRadius: AppRadius.sm,
                ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Icon(icon, color: AppColors.onTertiary, size: 18),
                const SizedBox(width: AppSpacing.x1),
              ],
              Text(
                label,
                style: AppTypography.textTheme.labelLarge?.copyWith(
                  color: filled ? AppColors.onTertiary : AppColors.onSecondary,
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

// ── Add icon button ───────────────────────────────────────────────────────────

class _AddIconButton extends StatelessWidget {
  const _AddIconButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.primary,
      borderRadius: AppRadius.sm,
      child: InkWell(
        onTap: onTap,
        borderRadius: AppRadius.sm,
        child: const SizedBox(
          width: 40,
          height: 40,
          child: Icon(Icons.add_rounded, color: AppColors.onPrimary, size: 22),
        ),
      ),
    );
  }
}

// ── Staff item row ────────────────────────────────────────────────────────────

class _StaffItem extends StatelessWidget {
  const _StaffItem({
    required this.staff,
    required this.onTap,
    required this.onDelete,
  });

  final _StaffData staff;
  final VoidCallback onTap;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final color = staff.role.color;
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
                width: 42,
                height: 42,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.15),
                  shape: BoxShape.circle,
                ),
                child: Text(
                  _initials(staff.nama),
                  style: AppTypography.textTheme.titleSmall?.copyWith(
                    color: color,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.x3),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      staff.nama,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Row(
                      children: [
                        Icon(Icons.badge_outlined,
                            size: 13, color: AppColors.onSurfaceVariant),
                        const SizedBox(width: 4),
                        Flexible(
                          child: Text(
                            staff.idAkses,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.textTheme.bodySmall?.copyWith(
                              color: AppColors.onSurfaceVariant,
                            ),
                          ),
                        ),
                        if (staff.email.isNotEmpty) ...[
                          const SizedBox(width: AppSpacing.x2),
                          Icon(Icons.email_outlined,
                              size: 13, color: AppColors.onSurfaceVariant),
                          const SizedBox(width: 4),
                          Flexible(
                            child: Text(
                              staff.email,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style:
                                  AppTypography.textTheme.bodySmall?.copyWith(
                                color: AppColors.onSurfaceVariant,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.x2),
              IconButton(
                onPressed: onDelete,
                icon: const Icon(Icons.delete_outline_rounded,
                    color: AppColors.error, size: 22),
                tooltip: 'Hapus',
                visualDensity: VisualDensity.compact,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Tambah Staff sheet ────────────────────────────────────────────────────────

class _TambahStaffSheet extends StatefulWidget {
  const _TambahStaffSheet({
    required this.onTambah,
    this.preselectedRole,
  });

  final _StaffRole? preselectedRole;

  /// Mengembalikan `null` bila sukses, atau pesan error untuk ditampilkan
  /// (sheet tetap terbuka agar user bisa memperbaiki input).
  final Future<String?> Function(_StaffData) onTambah;

  @override
  State<_TambahStaffSheet> createState() => _TambahStaffSheetState();
}

class _TambahStaffSheetState extends State<_TambahStaffSheet> {
  late _StaffRole _selectedRole;
  final _namaCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _idAksesCtrl = TextEditingController();
  final _kataSandiCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _selectedRole = widget.preselectedRole ?? _StaffRole.supervisor;
  }

  @override
  void dispose() {
    _namaCtrl.dispose();
    _emailCtrl.dispose();
    _idAksesCtrl.dispose();
    _kataSandiCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.of(context).viewInsets.bottom;
    return Padding(
      padding: EdgeInsets.only(bottom: bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _SheetHeader(title: 'Tambah Staff', onClose: () => Navigator.pop(context)),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.x4,
                0,
                AppSpacing.x4,
                AppSpacing.x2,
              ),
              child: Container(
                padding: const EdgeInsets.all(AppSpacing.x3),
                decoration: BoxDecoration(
                  color: AppColors.error.withValues(alpha: 0.10),
                  borderRadius: AppRadius.sm,
                  border: Border.all(
                      color: AppColors.error.withValues(alpha: 0.4)),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.error_outline_rounded,
                        size: 18, color: AppColors.error),
                    const SizedBox(width: AppSpacing.x2),
                    Expanded(
                      child: Text(
                        _error!,
                        style: AppTypography.textTheme.bodySmall?.copyWith(
                          color: AppColors.error,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          Flexible(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.x4,
                vertical: AppSpacing.x4,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _SheetField(
                    label: 'Nama Staff',
                    required: true,
                    controller: _namaCtrl,
                  ),
                  const SizedBox(height: AppSpacing.x4),
                  _SheetField(
                    label: 'Email',
                    controller: _emailCtrl,
                    keyboardType: TextInputType.emailAddress,
                    helper: 'Opsional',
                  ),
                  const SizedBox(height: AppSpacing.x4),
                  _RoleSelector(
                    selected: _selectedRole,
                    onChanged: (r) => setState(() => _selectedRole = r),
                    required: true,
                    locked: widget.preselectedRole != null,
                  ),
                  const SizedBox(height: AppSpacing.x4),
                  _SheetField(
                    label: 'ID Akses (Username Login)',
                    required: true,
                    controller: _idAksesCtrl,
                    helper: 'Dipakai untuk login. Huruf, angka, dan underscore '
                        'saja — tanpa spasi.',
                  ),
                  const SizedBox(height: AppSpacing.x4),
                  _SheetField(
                    label: 'Kata Sandi',
                    required: true,
                    controller: _kataSandiCtrl,
                    obscureText: true,
                    helper: 'Minimal 6 karakter',
                  ),
                ],
              ),
            ),
          ),
          _BottomAction(
            label: _submitting ? 'Menambahkan…' : 'Tambah',
            onTap: _submitting ? () {} : _onTambah,
          ),
        ],
      ),
    );
  }

  bool _submitting = false;
  String? _error;

  Future<void> _onTambah() async {
    if (_submitting) return;
    final nama = _namaCtrl.text.trim();
    final idAkses = _idAksesCtrl.text.trim();
    final email = _emailCtrl.text.trim();
    final sandi = _kataSandiCtrl.text;

    // Validasi klien dengan pesan yang jelas (mencegah 422 dari server).
    String? err;
    if (nama.isEmpty) {
      err = 'Nama staff wajib diisi';
    } else if (idAkses.isEmpty) {
      err = 'ID Akses (username login) wajib diisi';
    } else if (!_usernameRe.hasMatch(idAkses)) {
      err = 'ID Akses hanya boleh huruf, angka, dan underscore (tanpa spasi)';
    } else if (sandi.length < 6) {
      err = 'Kata sandi minimal 6 karakter';
    } else if (email.isNotEmpty && !_emailRe.hasMatch(email)) {
      err = 'Format email tidak valid';
    }
    if (err != null) {
      setState(() => _error = err);
      return;
    }

    setState(() {
      _submitting = true;
      _error = null;
    });
    final result = await widget.onTambah(
      _StaffData(
        nama: nama,
        idAkses: idAkses,
        role: _selectedRole,
        email: email,
        kataSandi: sandi,
      ),
    );
    if (!mounted) return;
    if (result != null) {
      setState(() {
        _submitting = false;
        _error = result;
      });
      return;
    }
    Navigator.pop(context);
  }
}

// ── Edit Staff sheet ──────────────────────────────────────────────────────────

class _EditStaffSheet extends StatefulWidget {
  const _EditStaffSheet({required this.staff});

  final _StaffData staff;

  @override
  State<_EditStaffSheet> createState() => _EditStaffSheetState();
}

class _EditStaffSheetState extends State<_EditStaffSheet> {
  late _StaffRole _selectedRole;
  late final TextEditingController _namaCtrl;
  late final TextEditingController _emailCtrl;

  @override
  void initState() {
    super.initState();
    _selectedRole = widget.staff.role;
    _namaCtrl = TextEditingController(text: widget.staff.nama);
    _emailCtrl = TextEditingController(text: widget.staff.email);
  }

  @override
  void dispose() {
    _namaCtrl.dispose();
    _emailCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.of(context).viewInsets.bottom;
    return Padding(
      padding: EdgeInsets.only(bottom: bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _SheetHeader(
            title: widget.staff.nama,
            onClose: () => Navigator.pop(context),
          ),
          Flexible(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.x4,
                vertical: AppSpacing.x4,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _SheetField(label: 'Nama Staff', controller: _namaCtrl),
                  const SizedBox(height: AppSpacing.x4),
                  _SheetField(
                    label: 'Email',
                    controller: _emailCtrl,
                    keyboardType: TextInputType.emailAddress,
                  ),
                  const SizedBox(height: AppSpacing.x4),
                  _RoleSelector(
                    selected: _selectedRole,
                    onChanged: (r) => setState(() => _selectedRole = r),
                  ),
                  const SizedBox(height: AppSpacing.x4),
                  _HapusButton(onTap: _onHapus),
                ],
              ),
            ),
          ),
          _BottomAction(label: 'Simpan', onTap: _onSimpan),
        ],
      ),
    );
  }

  void _onHapus() {
    Navigator.pop(context, const _EditResult.deleted());
  }

  void _onSimpan() {
    final nama = _namaCtrl.text.trim();
    if (nama.isEmpty) return;
    Navigator.pop(
      context,
      _EditResult.saved(
        _StaffData(
          nama: nama,
          idAkses: widget.staff.idAkses,
          role: _selectedRole,
          email: _emailCtrl.text.trim(),
          kataSandi: widget.staff.kataSandi,
        ),
      ),
    );
  }
}

// ── Shared sheet widgets ──────────────────────────────────────────────────────

class _SheetHeader extends StatelessWidget {
  const _SheetHeader({required this.title, required this.onClose});

  final String title;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.x4,
        vertical: AppSpacing.x4,
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          Text(
            title,
            style: AppTypography.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.bold,
              color: AppColors.onSurface,
            ),
          ),
          const SizedBox(width: AppSpacing.x2),
          InkWell(
            onTap: onClose,
            borderRadius: AppRadius.full,
            child: const Icon(Icons.close_rounded, size: 24),
          ),
        ],
      ),
    );
  }
}

class _SheetField extends StatelessWidget {
  const _SheetField({
    required this.label,
    required this.controller,
    this.required = false,
    this.keyboardType,
    this.obscureText = false,
    this.helper,
  });

  final String label;
  final TextEditingController controller;
  final bool required;
  final TextInputType? keyboardType;
  final bool obscureText;
  final String? helper;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              label,
              style: AppTypography.textTheme.bodyMedium?.copyWith(
                color: AppColors.onSurface,
              ),
            ),
            if (required)
              Text(
                ' *',
                style: AppTypography.textTheme.bodyMedium?.copyWith(
                  color: AppColors.error,
                ),
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.x2),
        TextField(
          controller: controller,
          keyboardType: keyboardType,
          obscureText: obscureText,
          style: AppTypography.textTheme.bodyMedium?.copyWith(
            color: AppColors.onSurface,
          ),
          decoration: InputDecoration(
            contentPadding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.x4,
              vertical: AppSpacing.x3,
            ),
            border: OutlineInputBorder(
              borderRadius: AppRadius.sm,
              borderSide: const BorderSide(color: AppColors.outline),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: AppRadius.sm,
              borderSide: const BorderSide(color: AppColors.outline),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: AppRadius.sm,
              borderSide: const BorderSide(color: AppColors.primary),
            ),
          ),
        ),
        if (helper != null) ...[
          const SizedBox(height: AppSpacing.x1),
          Text(
            helper!,
            style: AppTypography.textTheme.bodySmall?.copyWith(
              color: AppColors.onSurfaceVariant,
            ),
          ),
        ],
      ],
    );
  }
}

class _RoleSelector extends StatelessWidget {
  const _RoleSelector({
    required this.selected,
    required this.onChanged,
    this.required = false,
    this.locked = false,
  });

  final _StaffRole selected;
  final ValueChanged<_StaffRole> onChanged;
  final bool required;
  final bool locked;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              'Role',
              style: AppTypography.textTheme.bodyMedium?.copyWith(
                color: AppColors.onSurface,
              ),
            ),
            if (required)
              Text(
                ' *',
                style: AppTypography.textTheme.bodyMedium?.copyWith(
                  color: AppColors.error,
                ),
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.x2),
        Row(
          children: _StaffRole.values.map((role) {
            final isSelected = role == selected;
            return Expanded(
              child: GestureDetector(
                onTap: locked ? null : () => onChanged(role),
                child: Container(
                  margin: EdgeInsets.only(
                    right: role != _StaffRole.gudang ? AppSpacing.x2 : 0,
                  ),
                  padding: const EdgeInsets.symmetric(
                    vertical: AppSpacing.x3,
                  ),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? AppColors.primary
                        : locked
                            ? AppColors.surfaceContainerHighest
                            : Colors.transparent,
                    border: Border.all(
                      color: isSelected ? AppColors.primary : AppColors.outline,
                    ),
                    borderRadius: AppRadius.sm,
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    role.label,
                    style: AppTypography.textTheme.bodySmall?.copyWith(
                      color: isSelected
                          ? AppColors.onPrimary
                          : AppColors.onSurfaceVariant,
                      fontWeight:
                          isSelected ? FontWeight.bold : FontWeight.normal,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }
}

class _HapusButton extends StatelessWidget {
  const _HapusButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.x4),
        decoration: BoxDecoration(
          color: AppColors.error,
          borderRadius: AppRadius.sm,
        ),
        alignment: Alignment.center,
        child: Text(
          'Hapus Staff',
          style: AppTypography.textTheme.titleSmall?.copyWith(
            color: AppColors.onError,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }
}

class _BottomAction extends StatelessWidget {
  const _BottomAction({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.x5),
        color: Colors.green.shade600,
        alignment: Alignment.center,
        child: Text(
          label,
          style: AppTypography.textTheme.titleMedium?.copyWith(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }
}

// ── Kehadiran sheet ───────────────────────────────────────────────────────────

class _KehadiranSheet extends StatefulWidget {
  const _KehadiranSheet();

  @override
  State<_KehadiranSheet> createState() => _KehadiranSheetState();
}

class _KehadiranSheetState extends State<_KehadiranSheet> {
  final _searchCtrl = TextEditingController();
  final _datasource = OwnerAbsensiRemoteDatasource();
  DateTime? _selectedDate;
  String _searchQuery = '';
  List<OwnerAbsensiRecord> _records = const [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final data = await _datasource.fetchAbsensi(date: _selectedDate);
      if (!mounted) return;
      setState(() {
        _records = data;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _records = const [];
        _loading = false;
      });
    }
  }

  List<OwnerAbsensiRecord> get _filtered {
    if (_searchQuery.isEmpty) return _records;
    final q = _searchQuery.toLowerCase();
    return _records.where((r) => r.nama.toLowerCase().contains(q)).toList();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: MediaQuery.sizeOf(context).height * 0.85,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _SheetHeader(
            title: 'Kehadiran',
            onClose: () => Navigator.pop(context),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.x4,
              vertical: AppSpacing.x3,
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.search_rounded,
                  color: AppColors.onSurfaceVariant,
                  size: 20,
                ),
                const SizedBox(width: AppSpacing.x2),
                Expanded(
                  child: TextField(
                    controller: _searchCtrl,
                    onChanged: (q) => setState(() => _searchQuery = q),
                    style: AppTypography.textTheme.bodyMedium?.copyWith(
                      color: AppColors.onSurface,
                    ),
                    decoration: InputDecoration(
                      hintText: 'Cari',
                      hintStyle: AppTypography.textTheme.bodyMedium?.copyWith(
                        color: AppColors.onSurfaceVariant,
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.x3,
                        vertical: AppSpacing.x2,
                      ),
                      filled: true,
                      fillColor: AppColors.surfaceContainerHighest,
                      border: OutlineInputBorder(
                        borderRadius: AppRadius.sm,
                        borderSide: BorderSide.none,
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: AppRadius.sm,
                        borderSide: BorderSide.none,
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: AppRadius.sm,
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.x2),
                Material(
                  color: AppColors.primary,
                  borderRadius: AppRadius.sm,
                  child: InkWell(
                    onTap: () async {
                      final picked = await showDatePicker(
                        context: context,
                        initialDate: _selectedDate ?? DateTime.now(),
                        firstDate: DateTime(2020),
                        lastDate: DateTime.now(),
                      );
                      if (picked != null) {
                        setState(() => _selectedDate = picked);
                        await _load();
                      }
                    },
                    borderRadius: AppRadius.sm,
                    child: const Padding(
                      padding: EdgeInsets.all(AppSpacing.x2),
                      child: Icon(
                        Icons.calendar_today_rounded,
                        color: AppColors.onPrimary,
                        size: 20,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.x2),
                Material(
                  color: AppColors.primary,
                  borderRadius: AppRadius.sm,
                  child: InkWell(
                    onTap: () {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Fitur belum tersedia')),
                      );
                    },
                    borderRadius: AppRadius.sm,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.x3,
                        vertical: AppSpacing.x2,
                      ),
                      child: Text(
                        'Export Excel',
                        style: AppTypography.textTheme.labelMedium?.copyWith(
                          color: AppColors.onPrimary,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: Builder(
              builder: (_) {
                if (_loading) {
                  return const Center(child: CircularProgressIndicator());
                }
                final records = _filtered;
                if (records.isEmpty) {
                  return Center(
                    child: Text(
                      'Belum ada data kehadiran',
                      style: AppTypography.textTheme.bodyMedium?.copyWith(
                        color: AppColors.onSurfaceVariant,
                      ),
                    ),
                  );
                }
                return ListView.builder(
                  padding: const EdgeInsets.all(AppSpacing.x4),
                  itemCount: records.length,
                  itemBuilder: (_, i) => Padding(
                    padding: EdgeInsets.only(
                      bottom: i == records.length - 1 ? 0 : AppSpacing.x3,
                    ),
                    child: _AttendanceCard(record: records[i]),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _AttendanceCard extends StatelessWidget {
  const _AttendanceCard({required this.record});

  final OwnerAbsensiRecord record;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: AppRadius.md,
        border: Border.all(color: AppColors.outlineVariant),
      ),
      padding: const EdgeInsets.all(AppSpacing.x3),
      child: Row(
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
              _initials(record.nama),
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
                Text(
                  record.nama,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 2),
                Row(
                  children: [
                    Icon(Icons.event_rounded,
                        size: 13, color: AppColors.onSurfaceVariant),
                    const SizedBox(width: 4),
                    Flexible(
                      child: Text(
                        record.tanggal,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.textTheme.bodySmall?.copyWith(
                          color: AppColors.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.x2),
          _TimeBlock(
            label: 'Masuk',
            time: _shortTime(record.jamMasuk),
            color: AppColors.tertiary,
            icon: Icons.login_rounded,
          ),
          const SizedBox(width: AppSpacing.x2),
          _TimeBlock(
            label: 'Keluar',
            time: _shortTime(record.jamKeluar),
            color: record.jamKeluar == '-'
                ? AppColors.onSurfaceVariant
                : AppColors.error,
            icon: Icons.logout_rounded,
          ),
        ],
      ),
    );
  }
}

class _TimeBlock extends StatelessWidget {
  const _TimeBlock({
    required this.label,
    required this.time,
    required this.color,
    required this.icon,
  });

  final String label;
  final String time;
  final Color color;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 78,
      padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.x2, vertical: AppSpacing.x2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: AppRadius.sm,
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 12, color: color),
              const SizedBox(width: 4),
              Text(
                label,
                style: AppTypography.textTheme.labelSmall?.copyWith(
                  color: color,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 2),
          Text(
            time,
            style: AppTypography.textTheme.titleSmall?.copyWith(
              color: AppColors.onSurface,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }
}

// ── Pengaturan sheet ──────────────────────────────────────────────────────────

class _PengaturanSheet extends StatefulWidget {
  const _PengaturanSheet();

  @override
  State<_PengaturanSheet> createState() => _PengaturanSheetState();
}

class _PengaturanSheetState extends State<_PengaturanSheet> {
  final _ds = PengaturanRemoteDatasource();
  final _jarakCtrl = TextEditingController(text: '100');
  final _mapController = MapController();

  bool _batasiArea = false;
  double? _lat;
  double? _lng;
  bool _loading = true;
  bool _saving = false;

  static const _fallback = LatLng(-7.4558, 112.7183);

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final d = await _ds.fetchGrup('absensi');
      if (!mounted) return;
      setState(() {
        _batasiArea = d['batasiArea'] as bool? ?? false;
        _jarakCtrl.text =
            '${(d['jarakMaksimumMeter'] as num?)?.toInt() ?? 100}';
        _lat = (d['latitude'] as num?)?.toDouble();
        _lng = (d['longitude'] as num?)?.toDouble();
        _loading = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  void dispose() {
    _jarakCtrl.dispose();
    _mapController.dispose();
    super.dispose();
  }

  LatLng get _center =>
      (_lat != null && _lng != null) ? LatLng(_lat!, _lng!) : _fallback;

  Future<void> _simpan() async {
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    setState(() => _saving = true);
    try {
      await _ds.simpanGrup('absensi', {
        'batasiArea': _batasiArea,
        'jarakMaksimumMeter': int.tryParse(_jarakCtrl.text.trim()) ?? 100,
        'latitude': _lat,
        'longitude': _lng,
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _saving = false);
      messenger.showSnackBar(
          const SnackBar(content: Text('Gagal menyimpan pengaturan')));
      return;
    }
    if (!mounted) return;
    navigator.pop();
    messenger.showSnackBar(const SnackBar(
      content: Text('Pengaturan absensi disimpan'),
      backgroundColor: AppColors.tertiary,
      behavior: SnackBarBehavior.floating,
    ));
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const SizedBox(
        height: 220,
        child: Center(child: CircularProgressIndicator()),
      );
    }
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _SheetHeader(
          title: 'Pengaturan Absensi',
          onClose: () => Navigator.pop(context),
        ),
        Flexible(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.x4),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    border: Border.all(color: AppColors.outlineVariant),
                    borderRadius: AppRadius.md,
                  ),
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.x4,
                    AppSpacing.x2,
                    AppSpacing.x3,
                    AppSpacing.x2,
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.my_location_rounded,
                          size: 20, color: AppColors.primary),
                      const SizedBox(width: AppSpacing.x3),
                      Expanded(
                        child: Text(
                          'Batasi area absensi di sekitar lokasi toko',
                          style: AppTypography.textTheme.bodyMedium?.copyWith(
                            color: AppColors.onSurface,
                          ),
                        ),
                      ),
                      Switch(
                        value: _batasiArea,
                        onChanged: (v) => setState(() => _batasiArea = v),
                        activeThumbColor: AppColors.primary,
                        activeTrackColor:
                            AppColors.primary.withValues(alpha: 0.5),
                      ),
                    ],
                  ),
                ),
                if (_batasiArea) ...[
                  const SizedBox(height: AppSpacing.x4),
                  Text(
                    'Jarak Maksimum',
                    style: AppTypography.textTheme.bodyMedium?.copyWith(
                      color: AppColors.onSurface,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.x2),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _jarakCtrl,
                          keyboardType: TextInputType.number,
                          style: AppTypography.textTheme.bodyMedium?.copyWith(
                            color: AppColors.onSurface,
                          ),
                          decoration: InputDecoration(
                            isDense: true,
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.x3,
                              vertical: AppSpacing.x3,
                            ),
                            border: OutlineInputBorder(
                              borderRadius: AppRadius.sm,
                              borderSide:
                                  const BorderSide(color: AppColors.outline),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: AppRadius.sm,
                              borderSide:
                                  const BorderSide(color: AppColors.outline),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: AppRadius.sm,
                              borderSide: const BorderSide(
                                  color: AppColors.primary, width: 2),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.x2),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.x4,
                          vertical: AppSpacing.x3,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.background,
                          border: Border.all(color: AppColors.outlineVariant),
                          borderRadius: AppRadius.sm,
                        ),
                        child: Text(
                          'Meter',
                          style: AppTypography.textTheme.bodyMedium?.copyWith(
                            color: AppColors.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.x4),
                  Row(
                    children: [
                      Text(
                        'Lokasi Toko',
                        style: AppTypography.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: AppColors.onSurface,
                        ),
                      ),
                      const Spacer(),
                      Text(
                        _lat == null
                            ? 'Ketuk peta untuk menandai'
                            : '${_lat!.toStringAsFixed(5)}, ${_lng!.toStringAsFixed(5)}',
                        style: AppTypography.textTheme.bodySmall?.copyWith(
                          color: AppColors.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.x2),
                  ClipRRect(
                    borderRadius: AppRadius.sm,
                    child: SizedBox(
                      height: 240,
                      child: FlutterMap(
                        mapController: _mapController,
                        options: MapOptions(
                          initialCenter: _center,
                          initialZoom: 15,
                          onTap: (_, latlng) => setState(() {
                            _lat = latlng.latitude;
                            _lng = latlng.longitude;
                          }),
                        ),
                        children: [
                          TileLayer(
                            urlTemplate:
                                'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                            userAgentPackageName: 'com.resto_pos',
                          ),
                          if (_lat != null && _lng != null)
                            MarkerLayer(
                              markers: [
                                Marker(
                                  point: LatLng(_lat!, _lng!),
                                  child: const Icon(
                                    Icons.location_on,
                                    color: AppColors.error,
                                    size: 36,
                                  ),
                                ),
                              ],
                            ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.x4),
                ],
              ],
            ),
          ),
        ),
        _BottomAction(
          label: _saving ? 'Menyimpan…' : 'Simpan',
          onTap: _saving ? () {} : _simpan,
        ),
      ],
    );
  }
}
