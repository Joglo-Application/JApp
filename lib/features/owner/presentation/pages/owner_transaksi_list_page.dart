import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../data/datasources/owner_transaksi_remote_datasource.dart';
import '../../domain/entities/owner_transaksi_detail.dart';
import '../../domain/entities/owner_transaksi_item.dart';

enum _TransaksiTab { pesanan, selesai, retur, dibatalkan }

String _tabLabel(_TransaksiTab t) => switch (t) {
  _TransaksiTab.pesanan => 'Pesanan',
  _TransaksiTab.selesai => 'Selesai',
  _TransaksiTab.retur => 'Retur',
  _TransaksiTab.dibatalkan => 'Dibatalkan',
};

/// Status BE yang di-query untuk tiap tab.
String _tabStatus(_TransaksiTab t) => switch (t) {
  _TransaksiTab.pesanan => 'in_progress',
  _TransaksiTab.selesai => 'completed',
  _TransaksiTab.retur => 'completed',
  _TransaksiTab.dibatalkan => 'cancelled',
};

String _rp(int v) {
  final s = v.abs().toString();
  final buf = StringBuffer(v < 0 ? '-Rp ' : 'Rp ');
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) buf.write('.');
    buf.write(s[i]);
  }
  return buf.toString();
}

const _months = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'Mei',
  'Jun',
  'Jul',
  'Agu',
  'Sep',
  'Okt',
  'Nov',
  'Des',
];
String _fmtDate(DateTime d) => '${d.day} ${_months[d.month - 1]} ${d.year}';

String _orderTypeLabel(String? t) => switch (t) {
  'dine_in' => 'Dine In',
  'take_away' => 'Take Away',
  'gofood' => 'GoFood',
  'grabfood' => 'GrabFood',
  'shopeefood' => 'ShopeeFood',
  _ => '-',
};

class OwnerTransaksiListPage extends StatefulWidget {
  const OwnerTransaksiListPage({super.key});

  @override
  State<OwnerTransaksiListPage> createState() => _OwnerTransaksiListPageState();
}

class _OwnerTransaksiListPageState extends State<OwnerTransaksiListPage> {
  final _ds = OwnerTransaksiRemoteDatasourceImpl();
  final _searchController = TextEditingController();

  _TransaksiTab _tab = _TransaksiTab.pesanan;
  String _query = '';
  List<OwnerTransaksiItem> _items = const [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final tab = _tab;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      var items = await _ds.fetchByStatus(_tabStatus(tab));
      // "Selesai" = completed belum diretur; "Retur" = completed sudah diretur.
      if (tab == _TransaksiTab.selesai) {
        items = items.where((e) => !e.isReturned).toList();
      } else if (tab == _TransaksiTab.retur) {
        items = items.where((e) => e.isReturned).toList();
      }
      if (!mounted || tab != _tab) return;
      setState(() {
        _items = items;
        _loading = false;
      });
    } catch (_) {
      if (!mounted || tab != _tab) return;
      setState(() {
        _error = 'Gagal memuat transaksi.';
        _loading = false;
      });
    }
  }

  void _selectTab(_TransaksiTab tab) {
    if (tab == _tab) return;
    setState(() {
      _tab = tab;
      _items = const [];
    });
    _load();
  }

  List<OwnerTransaksiItem> get _filtered {
    if (_query.trim().isEmpty) return _items;
    final q = _query.toLowerCase();
    return _items
        .where(
          (e) =>
              e.kode.toLowerCase().contains(q) ||
              (e.customerNama ?? '').toLowerCase().contains(q),
        )
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(context),
            _buildTabBar(),
            _buildActionBar(),
            const Divider(
              height: 1,
              thickness: 1,
              color: AppColors.outlineVariant,
            ),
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
          Icon(Icons.receipt_long_rounded, size: 22, color: AppColors.primary),
          const SizedBox(width: AppSpacing.x2),
          Text(
            'Transaksi',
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

  Widget _buildTabBar() {
    return Container(
      color: AppColors.surface,
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.x4,
        0,
        AppSpacing.x4,
        AppSpacing.x3,
      ),
      child: Container(
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: AppColors.background,
          borderRadius: AppRadius.md,
          border: Border.all(color: AppColors.outlineVariant),
        ),
        child: Row(
          children: _TransaksiTab.values.map(_buildTabButton).toList(),
        ),
      ),
    );
  }

  Widget _buildTabButton(_TransaksiTab tab) {
    final isActive = _tab == tab;
    return Expanded(
      child: GestureDetector(
        onTap: () => _selectTab(tab),
        behavior: HitTestBehavior.opaque,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.x2),
          decoration: BoxDecoration(
            color: isActive ? AppColors.primary : Colors.transparent,
            borderRadius: AppRadius.sm,
          ),
          child: Text(
            _tabLabel(tab),
            textAlign: TextAlign.center,
            style: AppTypography.textTheme.titleSmall?.copyWith(
              color: isActive
                  ? AppColors.onPrimary
                  : AppColors.onSurfaceVariant,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildActionBar() {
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
                  const Icon(
                    Icons.search_rounded,
                    size: 20,
                    color: AppColors.onSurfaceVariant,
                  ),
                  const SizedBox(width: AppSpacing.x2),
                  Expanded(
                    child: TextField(
                      controller: _searchController,
                      onChanged: (q) => setState(() => _query = q),
                      textAlignVertical: TextAlignVertical.center,
                      style: AppTypography.textTheme.bodyMedium,
                      decoration: InputDecoration(
                        hintText: 'Cari kode / pelanggan',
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
                      child: const Icon(
                        Icons.close_rounded,
                        size: 18,
                        color: AppColors.onSurfaceVariant,
                      ),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.x3),
          Material(
            color: AppColors.tertiary,
            borderRadius: AppRadius.md,
            child: InkWell(
              onTap: () => ScaffoldMessenger.of(context)
                ..hideCurrentSnackBar()
                ..showSnackBar(
                  const SnackBar(content: Text('Fitur export belum tersedia')),
                ),
              borderRadius: AppRadius.md,
              child: Container(
                height: 44,
                alignment: Alignment.center,
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.x4),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.file_download_rounded,
                      color: Colors.white,
                      size: 18,
                    ),
                    const SizedBox(width: AppSpacing.x2),
                    Text(
                      'Export Excel',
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
        icon: Icons.receipt_long_outlined,
        message: _query.isNotEmpty
            ? 'Tidak ada hasil untuk "$_query".'
            : 'Belum ada transaksi ${_tabLabel(_tab).toLowerCase()}.',
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.all(AppSpacing.x4),
      itemCount: rows.length,
      itemBuilder: (_, i) => Padding(
        padding: EdgeInsets.only(
          bottom: i == rows.length - 1 ? 0 : AppSpacing.x3,
        ),
        child: _TransaksiCard(item: rows[i], onTap: () => _openDetail(rows[i])),
      ),
    );
  }

  void _openDetail(OwnerTransaksiItem item) {
    showDialog<void>(
      context: context,
      builder: (_) => _TransaksiDetailDialog(
        ds: _ds,
        pesananId: item.pesananId,
        fallbackKode: item.kode,
      ),
    );
  }
}

// ── Card ─────────────────────────────────────────────────────────────────────

typedef _StatusStyle = ({String label, Color color, IconData icon});

_StatusStyle _statusStyleOf(String status, bool isReturned) {
  if (isReturned) {
    return (label: 'Retur', color: AppColors.warning, icon: Icons.undo_rounded);
  }
  return switch (status) {
    'in_progress' => (
      label: 'Aktif',
      color: Color(0xFF2196F3),
      icon: Icons.timelapse_rounded,
    ),
    'pending' => (
      label: 'Tertahan',
      color: AppColors.warning,
      icon: Icons.pause_circle_outline_rounded,
    ),
    'completed' => (
      label: 'Selesai',
      color: AppColors.tertiary,
      icon: Icons.check_circle_rounded,
    ),
    'cancelled' => (
      label: 'Dibatalkan',
      color: AppColors.error,
      icon: Icons.cancel_rounded,
    ),
    _ => (
      label: status,
      color: AppColors.onSurfaceVariant,
      icon: Icons.receipt_long_rounded,
    ),
  };
}

class _TransaksiCard extends StatelessWidget {
  const _TransaksiCard({required this.item, required this.onTap});

  final OwnerTransaksiItem item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final st = _statusStyleOf(item.status, item.isReturned);
    final customer =
        (item.customerNama == null || item.customerNama!.trim().isEmpty)
        ? 'Tanpa nama'
        : item.customerNama!;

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
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 42,
                height: 42,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: st.color.withValues(alpha: 0.12),
                  borderRadius: AppRadius.sm,
                ),
                child: Icon(st.icon, size: 22, color: st.color),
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
                            item.kode,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        const SizedBox(width: AppSpacing.x2),
                        _Badge(label: st.label, color: st.color),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.x1),
                    Row(
                      children: [
                        Icon(
                          Icons.event_rounded,
                          size: 13,
                          color: AppColors.onSurfaceVariant,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          _fmtDate(item.tanggal),
                          style: AppTypography.textTheme.bodySmall?.copyWith(
                            color: AppColors.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(width: AppSpacing.x3),
                        Icon(
                          Icons.person_outline_rounded,
                          size: 13,
                          color: AppColors.onSurfaceVariant,
                        ),
                        const SizedBox(width: 4),
                        Flexible(
                          child: Text(
                            customer,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.textTheme.bodySmall?.copyWith(
                              color: AppColors.onSurfaceVariant,
                            ),
                          ),
                        ),
                      ],
                    ),
                    if (item.orderType != null) ...[
                      const SizedBox(height: AppSpacing.x2),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.background,
                          borderRadius: AppRadius.full,
                          border: Border.all(color: AppColors.outlineVariant),
                        ),
                        child: Text(
                          _orderTypeLabel(item.orderType),
                          style: AppTypography.textTheme.labelSmall?.copyWith(
                            color: AppColors.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.x3),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    _rp(item.total),
                    style: AppTypography.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: AppColors.onSurface,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.x2),
                  const Icon(
                    Icons.chevron_right_rounded,
                    size: 18,
                    color: AppColors.onSurfaceVariant,
                  ),
                ],
              ),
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

// ── Detail dialog ──────────────────────────────────────────────────────────────

String _metodeLabel(String m) => switch (m.toLowerCase()) {
  'cash' => 'Tunai',
  'qris' => 'QRIS',
  'debit' => 'Kartu Debit',
  'credit' => 'Kartu Kredit',
  'transfer' => 'Transfer',
  _ => m,
};

class _TransaksiDetailDialog extends StatefulWidget {
  const _TransaksiDetailDialog({
    required this.ds,
    required this.pesananId,
    required this.fallbackKode,
  });

  final OwnerTransaksiRemoteDatasource ds;
  final int pesananId;
  final String fallbackKode;

  @override
  State<_TransaksiDetailDialog> createState() => _TransaksiDetailDialogState();
}

class _TransaksiDetailDialogState extends State<_TransaksiDetailDialog> {
  late Future<OwnerTransaksiDetail> _future;

  @override
  void initState() {
    super.initState();
    _future = widget.ds.fetchDetail(widget.pesananId);
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: AppRadius.lg),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 520, maxHeight: 640),
        child: FutureBuilder<OwnerTransaksiDetail>(
          future: _future,
          builder: (context, snap) {
            if (snap.connectionState == ConnectionState.waiting) {
              return const SizedBox(
                height: 220,
                child: Center(child: CircularProgressIndicator()),
              );
            }
            if (snap.hasError || !snap.hasData) {
              return _dialogFrame(
                title: widget.fallbackKode,
                st: (
                  label: '-',
                  color: AppColors.onSurfaceVariant,
                  icon: Icons.receipt_long_rounded,
                ),
                child: const Padding(
                  padding: EdgeInsets.all(AppSpacing.x8),
                  child: Center(child: Text('Gagal memuat detail transaksi.')),
                ),
              );
            }
            final d = snap.data!;
            return _dialogFrame(
              title: d.kode,
              st: _statusStyleOf(d.status, d.isReturned),
              child: _buildContent(d),
            );
          },
        ),
      ),
    );
  }

  Widget _dialogFrame({
    required String title,
    required _StatusStyle st,
    required Widget child,
  }) {
    return Column(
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
                  color: st.color.withValues(alpha: 0.12),
                  borderRadius: AppRadius.sm,
                ),
                child: Icon(st.icon, color: st.color, size: 22),
              ),
              const SizedBox(width: AppSpacing.x3),
              Expanded(
                child: Text(
                  title,
                  style: AppTypography.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              _Badge(label: st.label, color: st.color),
              const SizedBox(width: AppSpacing.x1),
              IconButton(
                onPressed: () => Navigator.of(context).pop(),
                icon: const Icon(Icons.close_rounded),
                color: AppColors.onSurfaceVariant,
              ),
            ],
          ),
        ),
        const Divider(height: 1),
        Flexible(child: child),
      ],
    );
  }

  Widget _buildContent(OwnerTransaksiDetail d) {
    final customer = (d.customerNama == null || d.customerNama!.trim().isEmpty)
        ? 'Tanpa nama'
        : d.customerNama!;
    return ListView(
      padding: const EdgeInsets.all(AppSpacing.x5),
      children: [
        // Meta
        _metaRow(Icons.event_rounded, 'Tanggal', _fmtDate(d.tanggal)),
        _metaRow(Icons.person_outline_rounded, 'Pelanggan', customer),
        _metaRow(
          Icons.storefront_rounded,
          'Tipe Order',
          _orderTypeLabel(d.orderType),
        ),
        if (d.jumlahTamu != null)
          _metaRow(Icons.groups_rounded, 'Jumlah Tamu', '${d.jumlahTamu}'),
        if (d.catatan != null && d.catatan!.trim().isNotEmpty)
          _metaRow(Icons.sticky_note_2_outlined, 'Catatan', d.catatan!),

        const SizedBox(height: AppSpacing.x4),
        _sectionTitle('Item (${d.items.length})'),
        const SizedBox(height: AppSpacing.x2),
        for (final it in d.items) _itemRow(it),

        const SizedBox(height: AppSpacing.x4),
        _sectionTitle('Rincian'),
        const SizedBox(height: AppSpacing.x2),
        _amountRow('Subtotal', _rp(d.subtotal)),
        _amountRow('Biaya Layanan', _rp(d.serviceCharge)),
        _amountRow('Pajak', _rp(d.pajak)),
        if (d.diskon > 0)
          _amountRow(
            'Diskon',
            '- ${_rp(d.diskon)}',
            valueColor: AppColors.error,
          ),
        const Padding(
          padding: EdgeInsets.symmetric(vertical: AppSpacing.x2),
          child: Divider(height: 1),
        ),
        _amountRow('Total', _rp(d.total), bold: true),

        if (d.pembayaran != null) ...[
          const SizedBox(height: AppSpacing.x4),
          _sectionTitle('Pembayaran'),
          const SizedBox(height: AppSpacing.x2),
          _amountRow('Metode', _metodeLabel(d.pembayaran!.metode)),
          _amountRow('Jumlah Bayar', _rp(d.pembayaran!.jumlahBayar)),
          _amountRow('Kembalian', _rp(d.pembayaran!.kembalian)),
        ],

        if (d.isReturned) ...[
          const SizedBox(height: AppSpacing.x4),
          Container(
            padding: const EdgeInsets.all(AppSpacing.x3),
            decoration: BoxDecoration(
              color: AppColors.warning.withValues(alpha: 0.10),
              borderRadius: AppRadius.sm,
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.undo_rounded, size: 18, color: AppColors.warning),
                const SizedBox(width: AppSpacing.x2),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Transaksi Diretur',
                        style: AppTypography.textTheme.labelLarge?.copyWith(
                          color: AppColors.warning,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      if (d.returAlasan != null &&
                          d.returAlasan!.trim().isNotEmpty)
                        Text(
                          d.returAlasan!,
                          style: AppTypography.textTheme.bodySmall?.copyWith(
                            color: AppColors.onSurfaceVariant,
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _sectionTitle(String t) => Text(
    t,
    style: AppTypography.textTheme.titleSmall?.copyWith(
      fontWeight: FontWeight.bold,
    ),
  );

  Widget _metaRow(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.x2),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 16, color: AppColors.onSurfaceVariant),
          const SizedBox(width: AppSpacing.x2),
          SizedBox(
            width: 96,
            child: Text(
              label,
              style: AppTypography.textTheme.bodySmall?.copyWith(
                color: AppColors.onSurfaceVariant,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: AppTypography.textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _itemRow(OwnerTransaksiDetailItem it) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.x2),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            constraints: const BoxConstraints(minWidth: 28),
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.12),
              borderRadius: AppRadius.sm,
            ),
            child: Text(
              '${it.jumlah}×',
              textAlign: TextAlign.center,
              style: AppTypography.textTheme.labelMedium?.copyWith(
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
                  it.nama,
                  style: AppTypography.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  '@ ${_rp(it.hargaSatuan)}',
                  style: AppTypography.textTheme.bodySmall?.copyWith(
                    color: AppColors.onSurfaceVariant,
                  ),
                ),
                if (it.catatan != null && it.catatan!.trim().isNotEmpty)
                  Text(
                    'Catatan: ${it.catatan}',
                    style: AppTypography.textTheme.bodySmall?.copyWith(
                      color: AppColors.onSurfaceVariant,
                      fontStyle: FontStyle.italic,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.x2),
          Text(
            _rp(it.subtotal),
            style: AppTypography.textTheme.bodyMedium?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _amountRow(
    String label,
    String value, {
    bool bold = false,
    Color? valueColor,
  }) {
    final base = bold
        ? AppTypography.textTheme.titleSmall
        : AppTypography.textTheme.bodyMedium;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: base?.copyWith(
              color: bold ? AppColors.onSurface : AppColors.onSurfaceVariant,
              fontWeight: bold ? FontWeight.bold : FontWeight.w400,
            ),
          ),
          Text(
            value,
            style: base?.copyWith(
              color: valueColor ?? AppColors.onSurface,
              fontWeight: bold ? FontWeight.bold : FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
