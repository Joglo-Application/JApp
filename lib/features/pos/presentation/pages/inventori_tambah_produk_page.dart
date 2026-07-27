import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../owner/domain/entities/stok_gudang_item.dart';
import '../../../supplier/presentation/widgets/foto_source_picker.dart';
import '../../data/datasources/menu_remote_datasource.dart';
import '../../domain/entities/create_menu_params.dart';
import '../../domain/entities/menu_resep_input.dart';
import '../widgets/inventori/inventori_form_widgets.dart';

class InventoriTambahProdukPage extends StatefulWidget {
  const InventoriTambahProdukPage({super.key});

  @override
  State<InventoriTambahProdukPage> createState() =>
      _InventoriTambahProdukPageState();
}

class _InventoriTambahProdukPageState extends State<InventoriTambahProdukPage> {
  final _namaCtrl = TextEditingController();
  final _hargaCtrl = TextEditingController();
  final _stokCtrl = TextEditingController();
  final _peringatanStokCtrl = TextEditingController();
  final _royaltyCtrl = TextEditingController();
  final _catatanCtrl = TextEditingController();

  Uint8List? _pickedImageBytes; // untuk pratinjau web-safe (Image.memory)
  String? _pickedFileName; // nama berkas foto (untuk content-type saat unggah)
  String? _kategori;
  bool _produkKhusus = false;
  bool _tampilkanDiPos = false;
  DateTimeRange? _tanggalKhusus;
  final List<ResepEntry> _resepEntries = [];

  static const _kategoriList = [
    'Makanan',
    'Minuman',
    'Snack',
    'Dessert',
    'Lainnya',
  ];

  // POST /menus needs nama, kategori and harga, so all three are required.
  bool get _canSave =>
      _namaCtrl.text.trim().isNotEmpty &&
      _kategori != null &&
      (int.tryParse(_hargaCtrl.text) ?? 0) > 0;

  @override
  void initState() {
    super.initState();
    _namaCtrl.addListener(() => setState(() {}));
    _hargaCtrl.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _namaCtrl.dispose();
    _hargaCtrl.dispose();
    _stokCtrl.dispose();
    _peringatanStokCtrl.dispose();
    _royaltyCtrl.dispose();
    _catatanCtrl.dispose();
    for (final e in _resepEntries) {
      e.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surface,
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(context),
            Expanded(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // ── Kiri: blok unggah foto ──
                  Padding(
                    padding: const EdgeInsets.all(AppSpacing.x4),
                    child: SizedBox(width: 480, child: _buildFotoSection()),
                  ),
                  // ── Kanan: form (tidak diubah) ──
                  Expanded(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.x4,
                        vertical: AppSpacing.x4,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildNamaSection(),
                          _sectionDivider(),
                          _buildKategoriSection(),
                          _sectionDivider(),
                          _buildHargaSection(),
                          _sectionDivider(),
                          _buildLacakInventoriSection(),
                          _sectionDivider(),
                          _buildResepMakananSection(),
                          _sectionDivider(),
                          _buildRoyaltySection(),
                          _sectionDivider(),
                          _buildProdukKhususSection(),
                          _sectionDivider(),
                          _buildTampilkanDiPosSection(),
                          _sectionDivider(),
                          _buildCatatanSection(),
                          const SizedBox(height: AppSpacing.x8),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _sectionDivider() => const Padding(
    padding: EdgeInsets.symmetric(vertical: AppSpacing.x4),
    child: Divider(height: 1, thickness: 1, color: AppColors.outlineVariant),
  );

  Widget _buildHeader(BuildContext context) {
    return Container(
      color: AppColors.primary,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.x4,
        vertical: AppSpacing.x3,
      ),
      child: Row(
        children: [
          SimpanButton(enabled: _canSave, onTap: _onSimpan),
          const Spacer(),
          Text(
            'Tambahkan Produk',
            style: AppTypography.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w600,
              color: AppColors.onPrimary,
            ),
          ),
          const SizedBox(width: AppSpacing.x2),
          InkWell(
            onTap: () => context.pop(),
            borderRadius: AppRadius.full,
            child: const Padding(
              padding: EdgeInsets.all(AppSpacing.x1),
              child: Icon(
                Icons.close_rounded,
                size: 24,
                color: AppColors.onPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFotoSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SectionLabel('Foto'),
        const SizedBox(height: AppSpacing.x3),
        GestureDetector(
          onTap: _pickImage,
          child: _DashedBorder(
            radius: 12,
            color: AppColors.primary,
            child: Container(
              width: double.infinity,
              height: 440,
              decoration: BoxDecoration(
                color: AppColors.primaryContainer.withValues(alpha: 0.25),
                borderRadius: AppRadius.md,
              ),
              clipBehavior: Clip.antiAlias,
              // Image.memory bekerja di web maupun mobile (Image.file tidak di web).
              child: _pickedImageBytes != null
                  ? Image.memory(_pickedImageBytes!, fit: BoxFit.cover)
                  : Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(
                          Icons.cloud_upload_outlined,
                          size: 48,
                          color: AppColors.primary,
                        ),
                        const SizedBox(height: AppSpacing.x3),
                        Text(
                          'Upload Foto',
                          style: AppTypography.textTheme.bodyMedium?.copyWith(
                            color: AppColors.primary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.x2),
                        Text(
                          'JPEG, PNG, atau WebP · maks 5 MB',
                          style: AppTypography.textTheme.bodySmall?.copyWith(
                            color: AppColors.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
            ),
          ),
        ),
      ],
    );
  }

  Future<void> _pickImage() async {
    // Pilih sumber (kamera/galeri) + persetujuan kamera lewat helper bersama.
    final file = await pickFotoFromSource(context);
    if (file == null) return;
    final bytes = await file.readAsBytes();
    if (!mounted) return;
    setState(() {
      _pickedImageBytes = bytes;
      _pickedFileName = file.name;
    });
  }

  Widget _buildNamaSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SectionLabel('Nama', isRequired: true),
        const SizedBox(height: AppSpacing.x3),
        OutlinedInput(controller: _namaCtrl),
      ],
    );
  }

  Widget _buildKategoriSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SectionLabel('Kategori', isRequired: true),
        const SizedBox(height: AppSpacing.x3),
        GestureDetector(
          onTap: _pickKategori,
          child: Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.x4,
              vertical: AppSpacing.x3,
            ),
            decoration: BoxDecoration(
              border: Border.all(color: AppColors.outline),
              borderRadius: AppRadius.sm,
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.keyboard_arrow_down_rounded,
                  color: AppColors.onSurfaceVariant,
                  size: 20,
                ),
                const SizedBox(width: AppSpacing.x2),
                Text(
                  _kategori ?? 'Pilih kategori',
                  style: AppTypography.textTheme.bodyMedium?.copyWith(
                    color: _kategori != null
                        ? AppColors.onSurface
                        : AppColors.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildHargaSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SectionLabel('Harga jual toko', isRequired: true),
        const SizedBox(height: AppSpacing.x3),
        OutlinedInput(
          controller: _hargaCtrl,
          keyboardType: TextInputType.number,
          prefix: 'IDR  ',
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
        ),
      ],
    );
  }

  Widget _buildLacakInventoriSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SectionLabel('Lacak inventori', isRequired: true),
        const SizedBox(height: AppSpacing.x3),
        SubLabel('Jumlah stok tersedia saat ini'),
        const SizedBox(height: AppSpacing.x2),
        OutlinedInput(
          controller: _stokCtrl,
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
        ),
        const SizedBox(height: AppSpacing.x3),
        SubLabel('Peringatan sisa stok'),
        const SizedBox(height: AppSpacing.x2),
        OutlinedInput(
          controller: _peringatanStokCtrl,
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
        ),
      ],
    );
  }

  Widget _buildResepMakananSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const SectionLabel('Resep Makanan', isRequired: true),
            const Spacer(),
            TambahSmallButton(onTap: _pilihBahan),
          ],
        ),
        if (_resepEntries.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.x3),
          for (int i = 0; i < _resepEntries.length; i++) ...[
            ResepEntryRow(
              entry: _resepEntries[i],
              onRemove: () => setState(() {
                _resepEntries[i].dispose();
                _resepEntries.removeAt(i);
              }),
            ),
            if (i < _resepEntries.length - 1)
              const SizedBox(height: AppSpacing.x3),
          ],
        ],
      ],
    );
  }

  Widget _buildRoyaltySection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SectionLabel('Royalty Point', isRequired: true),
        const SizedBox(height: AppSpacing.x3),
        OutlinedInput(
          controller: _royaltyCtrl,
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
        ),
      ],
    );
  }

  Widget _buildProdukKhususSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              'Produk Khusus',
              style: AppTypography.textTheme.bodyMedium?.copyWith(
                color: AppColors.onSurface,
              ),
            ),
            const Spacer(),
            Switch(
              value: _produkKhusus,
              onChanged: (v) => setState(() {
                _produkKhusus = v;
                if (!v) _tanggalKhusus = null;
              }),
              activeTrackColor: AppColors.primary,
              activeThumbColor: AppColors.onPrimary,
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.x2),
        GestureDetector(
          onTap: _produkKhusus ? _pickTanggal : null,
          child: Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.x4,
              vertical: AppSpacing.x3,
            ),
            decoration: BoxDecoration(
              border: Border.all(
                color: _produkKhusus
                    ? AppColors.outline
                    : AppColors.outlineVariant,
              ),
              borderRadius: AppRadius.sm,
              color: _produkKhusus ? null : AppColors.surfaceContainerHighest,
            ),
            child: Row(
              children: [
                Icon(
                  Icons.calendar_month_rounded,
                  size: 20,
                  color: _produkKhusus
                      ? AppColors.onSurface
                      : AppColors.onSurfaceVariant,
                ),
                const SizedBox(width: AppSpacing.x2),
                Text(
                  _tanggalKhusus != null
                      ? '${_formatDate(_tanggalKhusus!.start)} - ${_formatDate(_tanggalKhusus!.end)}'
                      : 'Pilih Tanggal',
                  style: AppTypography.textTheme.bodyMedium?.copyWith(
                    color: _produkKhusus && _tanggalKhusus != null
                        ? AppColors.onSurface
                        : AppColors.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildTampilkanDiPosSection() {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Tampilkan di POS',
                style: AppTypography.textTheme.bodyMedium?.copyWith(
                  color: AppColors.onSurface,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: AppSpacing.x1),
              Text(
                'Pesanan Secara tidak Langsung akan Tampil di POS',
                style: AppTypography.textTheme.bodySmall?.copyWith(
                  color: AppColors.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
        Switch(
          value: _tampilkanDiPos,
          onChanged: (v) => setState(() => _tampilkanDiPos = v),
          activeTrackColor: AppColors.primary,
          activeThumbColor: AppColors.onPrimary,
        ),
      ],
    );
  }

  Widget _buildCatatanSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SectionLabel('Catatan'),
        const SizedBox(height: AppSpacing.x3),
        OutlinedInput(controller: _catatanCtrl, maxLines: 3),
      ],
    );
  }

  Future<void> _pilihBahan() async {
    final item = await context.push<StokGudangItem>(
      AppRoutes.inventoriPilihBahan,
    );
    if (item != null) setState(() => _resepEntries.add(ResepEntry(item)));
  }

  void _pickKategori() {
    showDialog<void>(
      context: context,
      builder: (_) => KategoriDialog(
        selected: _kategori,
        options: _kategoriList,
        onSelect: (k) => setState(() => _kategori = k),
      ),
    );
  }

  Future<void> _pickTanggal() async {
    final picked = await showDateRangePicker(
      context: context,
      initialDateRange: _tanggalKhusus,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (picked != null) setState(() => _tanggalKhusus = picked);
  }

  String _formatDate(DateTime dt) =>
      '${dt.day.toString().padLeft(2, '0')}/${dt.month.toString().padLeft(2, '0')}/${dt.year}';

  Future<void> _onSimpan() async {
    if (!_canSave) return;
    final messenger = ScaffoldMessenger.of(context);
    final navigator = GoRouter.of(context);

    // Foto (bila ada) diunggah dulu; URL-nya disimpan bersama menu.
    String? imageUrl;
    if (_pickedImageBytes != null) {
      try {
        imageUrl = await MenuRemoteDatasourceImpl().uploadFoto(
          bytes: _pickedImageBytes!,
          namaFile: _pickedFileName ?? 'foto.jpg',
        );
      } catch (_) {
        messenger.showSnackBar(
          const SnackBar(content: Text('Foto gagal diunggah, coba lagi')),
        );
        return;
      }
    }

    // Sent to POST /menus: nama, kategori, harga, lacak inventori
    // (stok/stokMinimum), resep, royalty point, produk khusus + tanggal,
    // catatan, dan imageUrl.
    final resep = _resepEntries
        .map(
          (e) => MenuResepInput(
            bahanId: e.item.bahanId,
            jumlahPakai: double.tryParse(e.jumlah.text.trim()) ?? 0,
          ),
        )
        .where((r) => r.jumlahPakai > 0)
        .toList();

    // Produk khusus only counts when a date range is set (backend requires it).
    final isKhusus = _produkKhusus && _tanggalKhusus != null;
    final catatan = _catatanCtrl.text.trim();

    navigator.pop(
      CreateMenuParams(
        namaMenu: _namaCtrl.text.trim(),
        kategori: _kategori!,
        harga: int.tryParse(_hargaCtrl.text) ?? 0,
        stok: int.tryParse(_stokCtrl.text) ?? 0,
        stokMinimum: int.tryParse(_peringatanStokCtrl.text) ?? 0,
        resep: resep,
        royaltyPoint: int.tryParse(_royaltyCtrl.text.trim()),
        isProdukKhusus: isKhusus,
        produkKhususMulai: isKhusus ? _apiDate(_tanggalKhusus!.start) : null,
        produkKhususSelesai: isKhusus ? _apiDate(_tanggalKhusus!.end) : null,
        catatan: catatan.isEmpty ? null : catatan,
        imageUrl: imageUrl,
      ),
    );
  }

  /// `YYYY-MM-DD` for the API (the display helper uses dd/MM/yyyy).
  String _apiDate(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
}

// ── Dashed border ─────────────────────────────────────────────────────────────

class _DashedBorder extends StatelessWidget {
  const _DashedBorder({
    required this.child,
    required this.radius,
    required this.color,
  });
  final Widget child;
  final double radius;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _DashedRRectPainter(radius: radius, color: color),
      child: child,
    );
  }
}

class _DashedRRectPainter extends CustomPainter {
  _DashedRRectPainter({required this.radius, required this.color});
  final double radius;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1.6
      ..style = PaintingStyle.stroke;
    const dash = 6.0;
    const gap = 5.0;
    final source = Path()
      ..addRRect(
        RRect.fromRectAndRadius(Offset.zero & size, Radius.circular(radius)),
      );
    final dashed = Path();
    for (final metric in source.computeMetrics()) {
      var distance = 0.0;
      while (distance < metric.length) {
        final next = distance + dash;
        dashed.addPath(
          metric.extractPath(distance, next.clamp(0.0, metric.length)),
          Offset.zero,
        );
        distance = next + gap;
      }
    }
    canvas.drawPath(dashed, paint);
  }

  @override
  bool shouldRepaint(_DashedRRectPainter oldDelegate) =>
      oldDelegate.radius != radius || oldDelegate.color != color;
}
