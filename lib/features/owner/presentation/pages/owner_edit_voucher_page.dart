import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/network/api_exception.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../pos/data/datasources/promo_remote_datasource.dart';

class VoucherEditArgs {
  const VoucherEditArgs({
    required this.promoId,
    required this.kode,
    required this.nama,
    required this.tipe,
    required this.nilai,
    this.maxDiskon,
    this.mulai,
    this.berakhir,
    this.isActive = true,
  });

  final int promoId;
  final String kode;
  final String nama;
  final String tipe; // 'amount' | 'percent'
  final double nilai;
  final int? maxDiskon;
  final String? mulai;
  final String? berakhir;
  final bool isActive;
}

enum _DiskonType { nominal, persen }

String _rp(num v) {
  final s = v.round().toString();
  final buf = StringBuffer('Rp ');
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) buf.write('.');
    buf.write(s[i]);
  }
  return buf.toString();
}

class OwnerEditVoucherPage extends StatefulWidget {
  const OwnerEditVoucherPage({super.key, required this.args});

  final VoucherEditArgs args;

  @override
  State<OwnerEditVoucherPage> createState() => _OwnerEditVoucherPageState();
}

class _OwnerEditVoucherPageState extends State<OwnerEditVoucherPage> {
  final _datasource = PromoRemoteDatasource();

  late final TextEditingController _kodeController;
  late final TextEditingController _namaController;
  late final TextEditingController _jumlahDiskonController;
  late final TextEditingController _maxDiskonController;

  late _DiskonType _diskonType;
  late DateTime _tanggalAktif;
  late DateTime _tanggalKedaluwarsa;
  late bool _tanpaKedaluwarsa;
  bool _saving = false;

  static const _months = [
    'Januari', 'Februari', 'Maret', 'April', 'Mei', 'Juni',
    'Juli', 'Agustus', 'September', 'Oktober', 'November', 'Desember',
  ];
  static const _days = [
    'Minggu', 'Senin', 'Selasa', 'Rabu', 'Kamis', 'Jumat', 'Sabtu',
  ];

  String _formatDateFull(DateTime dt) =>
      '${_days[dt.weekday % 7]}, ${dt.day} ${_months[dt.month - 1]} ${dt.year}';

  @override
  void initState() {
    super.initState();
    final a = widget.args;
    _kodeController = TextEditingController(text: a.kode);
    _namaController = TextEditingController(text: a.nama);
    _diskonType =
        a.tipe == 'percent' ? _DiskonType.persen : _DiskonType.nominal;
    _jumlahDiskonController =
        TextEditingController(text: a.nilai.round().toString());
    _maxDiskonController =
        TextEditingController(text: a.maxDiskon?.toString() ?? '');
    _tanggalAktif = DateTime.tryParse(a.mulai ?? '') ?? DateTime.now();
    _tanpaKedaluwarsa = a.berakhir == null;
    _tanggalKedaluwarsa =
        DateTime.tryParse(a.berakhir ?? '') ?? DateTime.now();
  }

  @override
  void dispose() {
    _kodeController.dispose();
    _namaController.dispose();
    _jumlahDiskonController.dispose();
    _maxDiskonController.dispose();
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
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(AppSpacing.x4),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _buildPreview(),
                    const SizedBox(height: AppSpacing.x4),
                    _Card(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _FormField(
                            label: 'Kode Voucher',
                            child: _OutlinedInput(
                              controller: _kodeController,
                              inputFormatters: [UpperCaseTextFormatter()],
                              onChanged: (_) => setState(() {}),
                            ),
                          ),
                          const SizedBox(height: AppSpacing.x4),
                          _FormField(
                            label: 'Nama Voucher',
                            child: _OutlinedInput(
                              controller: _namaController,
                              onChanged: (_) => setState(() {}),
                            ),
                          ),
                          const SizedBox(height: AppSpacing.x4),
                          _FormField(
                            label: 'Jumlah Diskon',
                            child: Row(
                              children: [
                                Expanded(
                                  child: _OutlinedInput(
                                    controller: _jumlahDiskonController,
                                    keyboardType: TextInputType.number,
                                    inputFormatters: [
                                      FilteringTextInputFormatter.digitsOnly
                                    ],
                                    onChanged: (_) => setState(() {}),
                                    prefix: _diskonType == _DiskonType.nominal
                                        ? 'Rp  '
                                        : null,
                                    suffix: _diskonType == _DiskonType.persen
                                        ? '%'
                                        : null,
                                  ),
                                ),
                                const SizedBox(width: AppSpacing.x2),
                                _DiskonTypeButton(
                                  icon: Icons.attach_money_rounded,
                                  active: _diskonType == _DiskonType.nominal,
                                  onTap: () => setState(
                                      () => _diskonType = _DiskonType.nominal),
                                ),
                                const SizedBox(width: AppSpacing.x2),
                                _DiskonTypeButton(
                                  icon: Icons.percent_rounded,
                                  active: _diskonType == _DiskonType.persen,
                                  onTap: () => setState(
                                      () => _diskonType = _DiskonType.persen),
                                ),
                              ],
                            ),
                          ),
                          if (_diskonType == _DiskonType.persen) ...[
                            const SizedBox(height: AppSpacing.x4),
                            _FormField(
                              label: 'Maks. Jumlah Diskon',
                              child: _OutlinedInput(
                                controller: _maxDiskonController,
                                keyboardType: TextInputType.number,
                                inputFormatters: [
                                  FilteringTextInputFormatter.digitsOnly
                                ],
                                prefix: 'Rp  ',
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.x4),
                    _Card(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _FormField(
                            label: 'Tanggal Aktif',
                            child: _DatePickerField(
                              value: _formatDateFull(_tanggalAktif),
                              onTap: () => _pickDate(
                                initial: _tanggalAktif,
                                onPicked: (d) =>
                                    setState(() => _tanggalAktif = d),
                              ),
                            ),
                          ),
                          const SizedBox(height: AppSpacing.x3),
                          Row(
                            children: [
                              Text(
                                'Tanpa Kedaluwarsa',
                                style: AppTypography.textTheme.bodyMedium
                                    ?.copyWith(color: AppColors.onSurface),
                              ),
                              const Spacer(),
                              Switch(
                                value: _tanpaKedaluwarsa,
                                onChanged: (v) =>
                                    setState(() => _tanpaKedaluwarsa = v),
                                activeThumbColor: AppColors.primary,
                                activeTrackColor:
                                    AppColors.primary.withValues(alpha: 0.5),
                              ),
                            ],
                          ),
                          if (!_tanpaKedaluwarsa) ...[
                            const SizedBox(height: AppSpacing.x2),
                            _FormField(
                              label: 'Tanggal Kedaluwarsa',
                              child: _DatePickerField(
                                value: _formatDateFull(_tanggalKedaluwarsa),
                                onTap: () => _pickDate(
                                  initial: _tanggalKedaluwarsa,
                                  onPicked: (d) => setState(
                                      () => _tanggalKedaluwarsa = d),
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            _buildBottomBar(context),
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
            'Edit Voucher',
            style: AppTypography.textTheme.titleMedium?.copyWith(
              color: AppColors.primary,
              fontWeight: FontWeight.bold,
            ),
          ),
          const Spacer(),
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

  /// Pratinjau voucher — mengikuti kartu di daftar.
  Widget _buildPreview() {
    final nilai = double.tryParse(_jumlahDiskonController.text.trim()) ?? 0;
    final label = _diskonType == _DiskonType.persen
        ? '${nilai.toStringAsFixed(0)}%'
        : _rp(nilai);
    final kode =
        _kodeController.text.trim().isEmpty ? '—' : _kodeController.text.trim();
    final nama = _namaController.text.trim().isEmpty
        ? 'Nama Voucher'
        : _namaController.text.trim();

    return Container(
      padding: const EdgeInsets.all(AppSpacing.x4),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            AppColors.primary.withValues(alpha: 0.12),
            AppColors.primary.withValues(alpha: 0.04),
          ],
        ),
        borderRadius: AppRadius.md,
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          Container(
            width: 64,
            height: 64,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: AppColors.primary,
              borderRadius: AppRadius.md,
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.local_offer_rounded,
                    size: 16, color: AppColors.onPrimary),
                const SizedBox(height: 2),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.textTheme.labelMedium?.copyWith(
                    color: AppColors.onPrimary,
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
                Text(
                  nama,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: AppSpacing.x2),
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.x2, vertical: 3),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: AppRadius.sm,
                    border: Border.all(
                        color: AppColors.primary.withValues(alpha: 0.4)),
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
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBottomBar(BuildContext context) {
    return Container(
      color: AppColors.surface,
      padding: const EdgeInsets.all(AppSpacing.x4),
      child: SafeArea(
        top: false,
        child: Row(
          children: [
            Expanded(
              child: _BottomButton(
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
              child: _BottomButton(
                label: _saving ? 'Menyimpan…' : 'Simpan',
                icon: Icons.check_rounded,
                color: AppColors.tertiary,
                filled: true,
                onTap: _saving ? null : _onSimpan,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _pickDate({
    required DateTime initial,
    required ValueChanged<DateTime> onPicked,
  }) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (picked != null) onPicked(picked);
  }

  String _isoDate(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  Future<void> _onSimpan() async {
    final kode = _kodeController.text.trim();
    final nama = _namaController.text.trim();
    final nilai = double.tryParse(_jumlahDiskonController.text.trim()) ?? 0;
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);

    if (kode.isEmpty || nama.isEmpty || nilai <= 0) {
      messenger.showSnackBar(const SnackBar(
          content: Text('Kode, nama, dan jumlah diskon wajib diisi')));
      return;
    }
    if (_diskonType == _DiskonType.persen && nilai > 100) {
      messenger.showSnackBar(const SnackBar(
          content: Text('Diskon persen tidak boleh lebih dari 100%')));
      return;
    }

    setState(() => _saving = true);
    try {
      await _datasource.updatePromo(
        widget.args.promoId,
        kode: kode,
        nama: nama,
        tipe: _diskonType == _DiskonType.persen ? 'percent' : 'amount',
        nilai: nilai,
        maxDiskon: _diskonType == _DiskonType.persen
            ? int.tryParse(_maxDiskonController.text.trim())
            : null,
        mulai: _isoDate(_tanggalAktif),
        berakhir: _tanpaKedaluwarsa ? null : _isoDate(_tanggalKedaluwarsa),
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      messenger.showSnackBar(SnackBar(content: Text(e.message)));
      return;
    }
    if (!mounted) return;
    messenger.showSnackBar(const SnackBar(
      content: Text('Voucher berhasil diperbarui'),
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
      await _datasource.deletePromo(widget.args.promoId);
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

// ── Layout helpers ────────────────────────────────────────────────────────────

class _Card extends StatelessWidget {
  const _Card({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.x4),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: AppRadius.md,
        border: Border.all(color: AppColors.outlineVariant),
      ),
      child: child,
    );
  }
}

class _FormField extends StatelessWidget {
  const _FormField({required this.label, required this.child});

  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: AppTypography.textTheme.bodyMedium?.copyWith(
            color: AppColors.onSurface,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: AppSpacing.x2),
        child,
      ],
    );
  }
}

class _OutlinedInput extends StatelessWidget {
  const _OutlinedInput({
    required this.controller,
    this.keyboardType,
    this.inputFormatters,
    this.prefix,
    this.suffix,
    this.onChanged,
  });

  final TextEditingController controller;
  final TextInputType? keyboardType;
  final List<TextInputFormatter>? inputFormatters;
  final String? prefix;
  final String? suffix;
  final ValueChanged<String>? onChanged;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      keyboardType: keyboardType,
      inputFormatters: inputFormatters,
      onChanged: onChanged,
      style: AppTypography.textTheme.bodyMedium?.copyWith(
        color: AppColors.onSurface,
      ),
      decoration: InputDecoration(
        prefixText: prefix,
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
}

class _DatePickerField extends StatelessWidget {
  const _DatePickerField({required this.value, required this.onTap});

  final String value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.x3,
          vertical: AppSpacing.x3,
        ),
        decoration: BoxDecoration(
          border: Border.all(color: AppColors.outline),
          borderRadius: AppRadius.sm,
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                value,
                style: AppTypography.textTheme.bodyMedium?.copyWith(
                  color: AppColors.onSurface,
                ),
              ),
            ),
            const Icon(Icons.calendar_month_rounded,
                color: AppColors.primary, size: 22),
          ],
        ),
      ),
    );
  }
}

class _DiskonTypeButton extends StatelessWidget {
  const _DiskonTypeButton({
    required this.icon,
    required this.active,
    required this.onTap,
  });

  final IconData icon;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 48,
        height: 48,
        decoration: BoxDecoration(
          color: active ? AppColors.primary : AppColors.background,
          borderRadius: AppRadius.sm,
          border: Border.all(
            color: active ? AppColors.primary : AppColors.outline,
          ),
        ),
        child: Icon(
          icon,
          color: active ? AppColors.onPrimary : AppColors.onSurfaceVariant,
          size: 22,
        ),
      ),
    );
  }
}

class _BottomButton extends StatelessWidget {
  const _BottomButton({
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
          height: 52,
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
              'Hapus voucher ini?',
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
                  child: _BottomButton(
                    label: 'Batal',
                    icon: Icons.close_rounded,
                    color: AppColors.onSurfaceVariant,
                    filled: false,
                    onTap: () => Navigator.of(context).pop(false),
                  ),
                ),
                const SizedBox(width: AppSpacing.x3),
                Expanded(
                  child: _BottomButton(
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

class UpperCaseTextFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) =>
      newValue.copyWith(text: newValue.text.toUpperCase());
}
