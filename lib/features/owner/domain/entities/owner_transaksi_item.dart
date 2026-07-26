/// Satu baris transaksi/pesanan pada layar Owner → Transaksi.
class OwnerTransaksiItem {
  const OwnerTransaksiItem({
    required this.pesananId,
    required this.tanggal,
    required this.total,
    required this.status,
    this.customerNama,
    this.orderType,
    this.returAt,
  });

  final int pesananId;
  final DateTime tanggal;
  final int total;
  final String status; // pending | in_progress | completed | cancelled
  final String? customerNama;
  final String? orderType; // dine_in | take_away | gofood | ...
  final DateTime? returAt;

  bool get isReturned => returAt != null;

  /// Kode transaksi konsisten dengan BE (`TRX-0001`).
  String get kode => 'TRX-${pesananId.toString().padLeft(4, '0')}';

  factory OwnerTransaksiItem.fromJson(Map<String, dynamic> j) {
    DateTime? parse(dynamic v) =>
        v == null ? null : DateTime.tryParse(v as String)?.toLocal();
    return OwnerTransaksiItem(
      pesananId: (j['pesananId'] as num).toInt(),
      tanggal: parse(j['tanggal']) ?? parse(j['createdAt']) ?? DateTime(2000),
      total: (j['total'] as num?)?.toInt() ?? 0,
      status: (j['status'] as String?) ?? 'in_progress',
      customerNama: j['customerNama'] as String?,
      orderType: j['orderType'] as String?,
      returAt: parse(j['returAt']),
    );
  }
}
