/// Detail lengkap sebuah pesanan (dari `GET /pesanan/:id`).
class OwnerTransaksiDetail {
  const OwnerTransaksiDetail({
    required this.pesananId,
    required this.tanggal,
    required this.status,
    required this.subtotal,
    required this.serviceCharge,
    required this.pajak,
    required this.diskon,
    required this.total,
    required this.items,
    this.customerNama,
    this.orderType,
    this.jumlahTamu,
    this.catatan,
    this.returAt,
    this.returAlasan,
    this.pembayaran,
  });

  final int pesananId;
  final DateTime tanggal;
  final String status;
  final int subtotal;
  final int serviceCharge;
  final int pajak;
  final int diskon;
  final int total;
  final List<OwnerTransaksiDetailItem> items;
  final String? customerNama;
  final String? orderType;
  final int? jumlahTamu;
  final String? catatan;
  final DateTime? returAt;
  final String? returAlasan;
  final OwnerTransaksiPembayaran? pembayaran;

  bool get isReturned => returAt != null;
  String get kode => 'TRX-${pesananId.toString().padLeft(4, '0')}';

  factory OwnerTransaksiDetail.fromJson(Map<String, dynamic> j) {
    DateTime? parse(dynamic v) =>
        v == null ? null : DateTime.tryParse(v as String)?.toLocal();
    final rawItems = j['items'] as List<dynamic>? ?? const [];
    final rawBayar = j['pembayaran'] as Map<String, dynamic>?;
    int i(dynamic v) => (v as num?)?.toInt() ?? 0;
    return OwnerTransaksiDetail(
      pesananId: i(j['pesananId']),
      tanggal: parse(j['tanggal']) ?? parse(j['createdAt']) ?? DateTime(2000),
      status: (j['status'] as String?) ?? 'in_progress',
      subtotal: i(j['subtotal']),
      serviceCharge: i(j['serviceCharge']),
      pajak: i(j['pajak']),
      diskon: i(j['diskon']),
      total: i(j['total']),
      customerNama: j['customerNama'] as String?,
      orderType: j['orderType'] as String?,
      jumlahTamu: (j['jumlahTamu'] as num?)?.toInt(),
      catatan: j['catatan'] as String?,
      returAt: parse(j['returAt']),
      returAlasan: j['returAlasan'] as String?,
      items: rawItems
          .map((e) =>
              OwnerTransaksiDetailItem.fromJson(e as Map<String, dynamic>))
          .toList(),
      pembayaran: rawBayar == null
          ? null
          : OwnerTransaksiPembayaran.fromJson(rawBayar),
    );
  }
}

class OwnerTransaksiDetailItem {
  const OwnerTransaksiDetailItem({
    required this.nama,
    required this.jumlah,
    required this.hargaSatuan,
    required this.subtotal,
    this.catatan,
  });

  final String nama;
  final int jumlah;
  final int hargaSatuan;
  final int subtotal;
  final String? catatan;

  factory OwnerTransaksiDetailItem.fromJson(Map<String, dynamic> j) {
    return OwnerTransaksiDetailItem(
      nama: (j['namaMenu'] as String?) ??
          (j['namaCustom'] as String?) ??
          'Item',
      jumlah: (j['jumlah'] as num?)?.toInt() ?? 0,
      hargaSatuan: (j['hargaSatuan'] as num?)?.toInt() ?? 0,
      subtotal: (j['subtotal'] as num?)?.toInt() ?? 0,
      catatan: j['catatan'] as String?,
    );
  }
}

class OwnerTransaksiPembayaran {
  const OwnerTransaksiPembayaran({
    required this.metode,
    required this.jumlahBayar,
    required this.kembalian,
  });

  final String metode;
  final int jumlahBayar;
  final int kembalian;

  factory OwnerTransaksiPembayaran.fromJson(Map<String, dynamic> j) {
    return OwnerTransaksiPembayaran(
      metode: (j['metode'] as String?) ?? '-',
      jumlahBayar: (j['jumlahBayar'] as num?)?.toInt() ?? 0,
      kembalian: (j['kembalian'] as num?)?.toInt() ?? 0,
    );
  }
}
