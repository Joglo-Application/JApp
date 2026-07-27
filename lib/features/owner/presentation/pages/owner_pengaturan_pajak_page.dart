import 'package:flutter/material.dart';

import '../../../../core/network/api_exception.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../data/datasources/pengaturan_remote_datasource.dart';
import '../widgets/pengaturan/pengaturan_form_widgets.dart';

class OwnerPengaturanPajakPage extends StatefulWidget {
  const OwnerPengaturanPajakPage({super.key});

  @override
  State<OwnerPengaturanPajakPage> createState() =>
      _OwnerPengaturanPajakPageState();
}

class _OwnerPengaturanPajakPageState extends State<OwnerPengaturanPajakPage> {
  bool _pajakTokoAktif = true;
  bool _biayaLayananAktif = true;
  bool _ppnAktif = false;
  bool _taxAktif = false;

  final _namaPajakController = TextEditingController(text: 'Pajak Toko');
  final _persentasePajakController = TextEditingController(text: '2');
  final _persentaseBiayaLayananController = TextEditingController(text: '2');
  final _persentasePpnController = TextEditingController(text: '2');
  final _persentaseTaxController = TextEditingController(text: '2');

  final _datasource = PengaturanRemoteDatasource();
  bool _menyimpan = false;

  @override
  void initState() {
    super.initState();
    _muat();
  }

  Future<void> _muat() async {
    try {
      final d = await _datasource.fetchGrup('pajak');
      if (!mounted) return;
      setState(() {
        _pajakTokoAktif = d['pajakAktif'] == true;
        _biayaLayananAktif = d['biayaLayananAktif'] == true;
        _ppnAktif = d['ppnAktif'] == true;
        _taxAktif = d['taxAktif'] == true;
        _namaPajakController.text = (d['namaPajak'] ?? 'Pajak Toko').toString();
        _persentasePajakController.text = _teks(d['pajakPersen']);
        _persentaseBiayaLayananController.text = _teks(d['biayaLayananPersen']);
        _persentasePpnController.text = _teks(d['ppnPersen']);
        _persentaseTaxController.text = _teks(d['taxPersen']);
      });
    } on ApiException {
      // Biarkan nilai bawaan form bila gagal dimuat.
    }
  }

  static String _teks(dynamic v) => ((v as num?) ?? 0).toString();

  static double _angka(TextEditingController c) =>
      double.tryParse(c.text.trim().replaceAll(',', '.')) ?? 0;

  Future<void> _simpan() async {
    if (_menyimpan) return;
    setState(() => _menyimpan = true);
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    try {
      await _datasource.simpanGrup('pajak', {
        'pajakAktif': _pajakTokoAktif,
        'namaPajak': _namaPajakController.text.trim(),
        'pajakPersen': _angka(_persentasePajakController),
        // Layar ini berbasis persen → kunci tipe ke 'percent', me-reset override
        // Rupiah (amount) yang mungkin sempat diset dari POS.
        'pajakTipe': 'percent',
        'biayaLayananAktif': _biayaLayananAktif,
        'biayaLayananPersen': _angka(_persentaseBiayaLayananController),
        'biayaLayananTipe': 'percent',
        'ppnAktif': _ppnAktif,
        'ppnPersen': _angka(_persentasePpnController),
        'taxAktif': _taxAktif,
        'taxPersen': _angka(_persentaseTaxController),
      });
      navigator.pop();
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _menyimpan = false);
      messenger.showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  @override
  void dispose() {
    _namaPajakController.dispose();
    _persentasePajakController.dispose();
    _persentaseBiayaLayananController.dispose();
    _persentasePpnController.dispose();
    _persentaseTaxController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surface,
      body: SafeArea(
        child: Column(
          children: [
            PengaturanDetailTopBar(
              title: 'Pajak & Biaya',
              onSave: _simpan,
              onClose: () => Navigator.of(context).pop(),
            ),
            const Divider(height: 1, thickness: 1, color: AppColors.outlineVariant),
            Expanded(
              child: ColoredBox(
                color: AppColors.background,
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(AppSpacing.x4),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const _FormulaBanner(),
                      const SizedBox(height: AppSpacing.x4),

                      _TaxCard(
                        icon: Icons.storefront_rounded,
                        title: 'Pajak Toko',
                        aktif: _pajakTokoAktif,
                        onChanged: (v) => setState(() => _pajakTokoAktif = v),
                        fields: [
                          _LabeledField(
                            label: 'Nama Pajak',
                            controller: _namaPajakController,
                          ),
                          const SizedBox(height: AppSpacing.x3),
                          _LabeledField(
                            label: 'Persentase Pajak',
                            controller: _persentasePajakController,
                            isPercent: true,
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.x3),

                      _TaxCard(
                        icon: Icons.room_service_rounded,
                        title: 'Biaya Layanan',
                        aktif: _biayaLayananAktif,
                        onChanged: (v) =>
                            setState(() => _biayaLayananAktif = v),
                        fields: [
                          _LabeledField(
                            label: 'Persentase Biaya Layanan',
                            controller: _persentaseBiayaLayananController,
                            isPercent: true,
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.x3),

                      _TaxCard(
                        icon: Icons.receipt_long_rounded,
                        title: 'PPN',
                        aktif: _ppnAktif,
                        notApplied: true,
                        onChanged: (v) => setState(() => _ppnAktif = v),
                        fields: [
                          _LabeledField(
                            label: 'Persentase PPN',
                            controller: _persentasePpnController,
                            isPercent: true,
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.x3),

                      _TaxCard(
                        icon: Icons.percent_rounded,
                        title: 'TAX',
                        aktif: _taxAktif,
                        notApplied: true,
                        onChanged: (v) => setState(() => _taxAktif = v),
                        fields: [
                          _LabeledField(
                            label: 'Persentase TAX',
                            controller: _persentaseTaxController,
                            isPercent: true,
                          ),
                        ],
                      ),

                      const SizedBox(height: AppSpacing.x8),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Banner rumus ──────────────────────────────────────────────────────────────

class _FormulaBanner extends StatelessWidget {
  const _FormulaBanner();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.x3),
      decoration: BoxDecoration(
        color: AppColors.primary.withValues(alpha: 0.08),
        borderRadius: AppRadius.md,
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.25)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.info_outline_rounded, size: 18, color: AppColors.primary),
          const SizedBox(width: AppSpacing.x2),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Total di POS dihitung dari:',
                  style: AppTypography.textTheme.bodySmall?.copyWith(
                    color: AppColors.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Subtotal + Biaya Layanan + Pajak Toko − Diskon',
                  style: AppTypography.textTheme.bodyMedium?.copyWith(
                    color: AppColors.onSurface,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ── Kartu seksi pajak/biaya ───────────────────────────────────────────────────

class _TaxCard extends StatelessWidget {
  const _TaxCard({
    required this.icon,
    required this.title,
    required this.aktif,
    required this.onChanged,
    required this.fields,
    this.notApplied = false,
  });

  final IconData icon;
  final String title;
  final bool aktif;
  final ValueChanged<bool> onChanged;
  final List<Widget> fields;

  /// True untuk PPN/TAX yang belum dipakai perhitungan POS.
  final bool notApplied;

  @override
  Widget build(BuildContext context) {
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
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.x4,
              AppSpacing.x3,
              AppSpacing.x3,
              AppSpacing.x3,
            ),
            child: Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.12),
                    borderRadius: AppRadius.sm,
                  ),
                  child: Icon(icon, size: 20, color: AppColors.primary),
                ),
                const SizedBox(width: AppSpacing.x3),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: AppTypography.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      if (notApplied) ...[
                        const SizedBox(height: 2),
                        Row(
                          children: [
                            Icon(Icons.info_outline_rounded,
                                size: 12, color: AppColors.warning),
                            const SizedBox(width: 4),
                            Text(
                              'Belum diterapkan di POS',
                              style: AppTypography.textTheme.labelSmall
                                  ?.copyWith(
                                color: AppColors.warning,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
                Switch(
                  value: aktif,
                  onChanged: onChanged,
                  activeThumbColor: AppColors.primary,
                  activeTrackColor: AppColors.primary.withValues(alpha: 0.5),
                ),
              ],
            ),
          ),
          const Divider(height: 1, color: AppColors.outlineVariant),
          Padding(
            padding: const EdgeInsets.all(AppSpacing.x4),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: fields,
            ),
          ),
        ],
      ),
    );
  }
}

// ── Field berlabel ────────────────────────────────────────────────────────────

class _LabeledField extends StatelessWidget {
  const _LabeledField({
    required this.label,
    required this.controller,
    this.isPercent = false,
  });

  final String label;
  final TextEditingController controller;
  final bool isPercent;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: AppTypography.textTheme.bodySmall?.copyWith(
            color: AppColors.onSurfaceVariant,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: AppSpacing.x2),
        TextField(
          controller: controller,
          keyboardType:
              isPercent ? TextInputType.number : TextInputType.text,
          style: AppTypography.textTheme.bodyMedium,
          decoration: InputDecoration(
            isDense: true,
            suffixText: isPercent ? '%' : null,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.x3,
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
              borderSide: const BorderSide(color: AppColors.primary, width: 2),
            ),
          ),
        ),
      ],
    );
  }
}
