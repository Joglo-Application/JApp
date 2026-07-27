import 'dart:io';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/config/api_config.dart';
import '../../../../core/router/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../owner/data/datasources/stok_gudang_remote_datasource.dart';
import '../../../owner/domain/entities/stok_gudang_item.dart';
import '../../../supplier/presentation/widgets/foto_source_picker.dart';
import '../../data/datasources/menu_remote_datasource.dart';
import '../../domain/entities/inventori_item.dart';
import '../../domain/entities/menu_resep_input.dart';
import '../../domain/entities/product.dart';
import '../../domain/entities/update_menu_params.dart';
import '../providers/inventori_provider.dart';
import '../widgets/inventori/inventori_form_widgets.dart';

/// Navigation payload for [AppRoutes.inventoriEditItem] (passed via
/// `GoRouterState.extra`, following the pattern used by `VoucherEditArgs`).
class InventoriEditItemArgs {
  const InventoriEditItemArgs({required this.item, this.menu});

  final InventoriItem item;

  /// Richer `GET /menus` record (harga, isActive) for [item], when available.
  final Product? menu;
}

/// Edit screen for an existing inventori/menu item.
///
/// Nama, Kategori, Harga jual toko and Royalty Point are locked by default
/// and unlock one at a time via their pencil button; the top-level Simpan
/// button is the only thing that actually persists changes (`PATCH
/// /menus/{id}`), matching the flow in the design handoff.
class InventoriEditItemPage extends StatefulWidget {
  const InventoriEditItemPage({super.key, required this.item, this.menu});

  final InventoriItem item;

  /// Richer `GET /menus` record (harga, isActive) for [item], when available.
  final Product? menu;

  @override
  State<InventoriEditItemPage> createState() => _InventoriEditItemPageState();
}

class _InventoriEditItemPageState extends State<InventoriEditItemPage> {
  late final _namaCtrl = TextEditingController(text: widget.item.nama);
  late final _hargaCtrl = TextEditingController(
    text: widget.menu != null ? widget.menu!.price.toInt().toString() : '',
  );
  late final _stokCtrl = TextEditingController(
    text: widget.item.qtyStok.toString(),
  );
  late final _peringatanStokCtrl = TextEditingController(
    text: widget.item.qtyTahan.toString(),
  );
  final _royaltyCtrl = TextEditingController();

  Uint8List? _pickedImageBytes; // pratinjau web-safe (Image.memory)
  String? _pickedFileName; // nama berkas foto (untuk content-type saat unggah)
  late String? _kategori = widget.item.kategori;
  bool _produkKhusus = false;
  late bool _tampilkanDiPos = widget.menu?.isAvailable ?? true;
  DateTimeRange? _tanggalKhusus;
  final List<ResepEntry> _resepEntries = [];

  /// Jadi `true` begitu ada perubahan apa pun di halaman ini; Simpan baru aktif
  /// setelah ini menyala (mula-mula disabled).
  bool _dirty = false;

  /// Resep dimuat dari server saat halaman dibuka (GET /menus/{id}/resep).
  bool _loadingResep = true;

  static const _kategoriList = [
    'Makanan',
    'Minuman',
    'Snack',
    'Dessert',
    'Lainnya',
  ];

  bool get _canSave =>
      _dirty &&
      _namaCtrl.text.trim().isNotEmpty &&
      _kategori != null &&
      (int.tryParse(_hargaCtrl.text) ?? 0) > 0;

  /// Tandai halaman berubah lalu bangun ulang (memperbarui status Simpan).
  void _markDirty() => setState(() => _dirty = true);

  @override
  void initState() {
    super.initState();
    // Field teks di-set nilai awalnya sebelum listener dipasang, jadi listener
    // hanya menyala pada perubahan dari pengguna.
    _namaCtrl.addListener(_markDirty);
    _hargaCtrl.addListener(_markDirty);
    _royaltyCtrl.addListener(_markDirty);
    _loadResep();
  }

  /// Muat resep tersimpan (GET /menus/{id}/resep) lalu cocokkan ke stok gudang
  /// agar info stok/unit-nya akurat. Tidak menandai halaman "berubah".
  Future<void> _loadResep() async {
    final menuId =
        int.tryParse(InventoriProvider.menuIdOf(widget.item.id)) ?? 0;
    if (menuId <= 0) {
      setState(() => _loadingResep = false);
      return;
    }
    try {
      final resep = await MenuRemoteDatasourceImpl().fetchResep(menuId);
      final stok = await StokGudangRemoteDatasourceImpl().fetchStokGudang();
      final byId = {for (final m in stok) m.bahanId: m.toEntity()};
      final entries = resep.map((r) {
        final item =
            byId[r.bahanId] ??
            StokGudangItem(
              id: 'STK-${r.bahanId}',
              bahanId: r.bahanId,
              nama: r.nama,
              kategori: '',
              unitProduk: r.satuan,
              qtyStok: 0,
              qtyTahan: 0,
            );
        final entry = ResepEntry(
          item,
          initialJumlah: _fmtJumlah(r.jumlahPakai),
        );
        // Mengubah jumlah bahan menandai halaman berubah (Simpan aktif).
        entry.jumlah.addListener(_markDirty);
        return entry;
      }).toList();
      if (!mounted) return;
      setState(() {
        _resepEntries.addAll(entries);
        _loadingResep = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loadingResep = false);
    }
  }

  static String _fmtJumlah(double v) =>
      v == v.roundToDouble() ? v.toInt().toString() : v.toString();

  @override
  void dispose() {
    _namaCtrl.dispose();
    _hargaCtrl.dispose();
    _stokCtrl.dispose();
    _peringatanStokCtrl.dispose();
    _royaltyCtrl.dispose();
    for (final e in _resepEntries) {
      e.dispose();
    }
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
                      padding: const EdgeInsets.all(AppSpacing.x4),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _card([
                            _buildNamaSection(),
                            _sectionDivider(),
                            _buildKategoriSection(),
                            _sectionDivider(),
                            _buildHargaSection(),
                          ]),
                          _card([
                            _buildLacakInventoriSection(),
                            _sectionDivider(),
                            _buildResepMakananSection(),
                          ]),
                          _card([
                            _buildRoyaltySection(),
                            _sectionDivider(),
                            _buildProdukKhususSection(),
                            _sectionDivider(),
                            _buildTampilkanDiPosSection(),
                          ]),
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

  Widget _card(List<Widget> children) => Container(
    margin: const EdgeInsets.only(bottom: AppSpacing.x3),
    padding: const EdgeInsets.all(AppSpacing.x4),
    decoration: BoxDecoration(
      color: AppColors.surface,
      borderRadius: AppRadius.md,
      border: Border.all(color: AppColors.outlineVariant),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: children,
    ),
  );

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
            'Edit Item',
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
              child: _buildFotoPreview() ?? _buildFotoPlaceholder(),
            ),
          ),
        ),
      ],
    );
  }

  /// Pratinjau foto: foto baru yang dipilih menang (web-safe via Image.memory);
  /// lalu foto lokal lama (mobile), lalu foto dari server (imageUrl). `null`
  /// bila tak ada foto → pemanggil menampilkan placeholder.
  Widget? _buildFotoPreview() {
    if (_pickedImageBytes != null) {
      return Image.memory(_pickedImageBytes!, fit: BoxFit.cover);
    }
    // Image.file tidak didukung di web; hanya dipakai di mobile.
    if (!kIsWeb && widget.item.localImagePath != null) {
      return Image.file(File(widget.item.localImagePath!), fit: BoxFit.cover);
    }
    // Foto tersimpan di server (URL relatif diubah jadi absolut dulu).
    final url = ApiConfig.resolveImageUrl(widget.item.imageUrl);
    if (url != null) {
      return Image.network(
        url,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => _buildFotoPlaceholder(),
      );
    }
    return null;
  }

  Widget _buildFotoPlaceholder() {
    return Column(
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
      _dirty = true;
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
                Icon(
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
        Row(
          children: [
            const SectionLabel('Lacak inventori', isRequired: true),
            const Spacer(),
            Text(
              '* Tidak dapat di Edit',
              style: AppTypography.textTheme.labelMedium?.copyWith(
                color: AppColors.error,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.x3),
        const SubLabel('Jumlah stok tersedia saat ini'),
        const SizedBox(height: AppSpacing.x2),
        OutlinedInput(
          controller: _stokCtrl,
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          enabled: false,
        ),
        const SizedBox(height: AppSpacing.x3),
        const SubLabel('Peringatan sisa stok'),
        const SizedBox(height: AppSpacing.x2),
        OutlinedInput(
          controller: _peringatanStokCtrl,
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          enabled: false,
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
        if (_loadingResep)
          const Padding(
            padding: EdgeInsets.only(top: AppSpacing.x3),
            child: Center(
              child: SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            ),
          )
        else if (_resepEntries.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.x3),
          for (int i = 0; i < _resepEntries.length; i++) ...[
            ResepEntryRow(
              entry: _resepEntries[i],
              onRemove: () => setState(() {
                _resepEntries[i].dispose();
                _resepEntries.removeAt(i);
                _dirty = true;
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
                _dirty = true;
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
          onChanged: (v) => setState(() {
            _tampilkanDiPos = v;
            _dirty = true;
          }),
          activeTrackColor: AppColors.primary,
          activeThumbColor: AppColors.onPrimary,
        ),
      ],
    );
  }

  Future<void> _pilihBahan() async {
    final sudahAda = _resepEntries.map((e) => e.item.bahanId).toList();
    final item = await context.push<StokGudangItem>(
      AppRoutes.inventoriPilihBahan,
      extra: sudahAda,
    );
    if (item == null || !mounted) return;
    // Cegah bahan ganda dalam satu resep, dan bahan yang stoknya habis.
    if (sudahAda.contains(item.bahanId) || item.qtyStok <= 0) return;
    final entry = ResepEntry(item)..jumlah.addListener(_markDirty);
    setState(() {
      _resepEntries.add(entry);
      _dirty = true;
    });
  }

  void _pickKategori() {
    showDialog<void>(
      context: context,
      builder: (_) => KategoriDialog(
        selected: _kategori,
        options: _kategoriList,
        onSelect: (k) => setState(() {
          _kategori = k;
          _dirty = true;
        }),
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
    if (picked != null) {
      setState(() {
        _tanggalKhusus = picked;
        _dirty = true;
      });
    }
  }

  String _formatDate(DateTime dt) =>
      '${dt.day.toString().padLeft(2, '0')}/${dt.month.toString().padLeft(2, '0')}/${dt.year}';

  Future<void> _onSimpan() async {
    if (!_canSave) return;
    final messenger = ScaffoldMessenger.of(context);
    final navigator = GoRouter.of(context);

    // Foto baru (bila ada) diunggah dulu; URL-nya dikirim bersama perubahan.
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

    final resep = _resepEntries
        .map(
          (e) => MenuResepInput(
            bahanId: e.item.bahanId,
            jumlahPakai: double.tryParse(e.jumlah.text.trim()) ?? 0,
          ),
        )
        .where((r) => r.jumlahPakai > 0)
        .toList();

    final isKhusus = _produkKhusus && _tanggalKhusus != null;

    navigator.pop(
      UpdateMenuParams(
        // Inventori id "INV-###" → menuId untuk PATCH /menus/{id}.
        id: InventoriProvider.menuIdOf(widget.item.id),
        namaMenu: _namaCtrl.text.trim(),
        kategori: _kategori!,
        harga: int.tryParse(_hargaCtrl.text) ?? 0,
        isActive: _tampilkanDiPos,
        resep: resep,
        royaltyPoint: int.tryParse(_royaltyCtrl.text.trim()),
        isProdukKhusus: isKhusus,
        produkKhususMulai: isKhusus ? _apiDate(_tanggalKhusus!.start) : null,
        produkKhususSelesai: isKhusus ? _apiDate(_tanggalKhusus!.end) : null,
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
