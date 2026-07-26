/// Wire model for items returned by `GET /meja`.
///
/// Pengelompokan meja mengikuti **area** (lantai/zona yang dibuat owner di
/// Layout Toko) via [areaId]/[areaNama]; [zona] (string lama) hanya dipakai
/// bila meja belum dikaitkan ke area.
class MejaModel {
  const MejaModel({
    required this.mejaId,
    required this.nomor,
    required this.status,
    this.zona,
    this.areaId,
    this.areaNama,
    this.areaUrutan,
  });

  final int mejaId;
  final String nomor;
  final String? zona;

  /// Backend status: available | occupied | reserved | blocked.
  final String status;

  /// Kaitan ke area (lantai/zona) dari Layout Toko.
  final int? areaId;
  final String? areaNama;
  final int? areaUrutan;

  /// Nama grup untuk ditampilkan di POS: nama area bila ada, jika tidak zona.
  /// Null bila meja belum punya keduanya (jatuh ke grup default di layar).
  String? get grup => areaNama ?? zona;

  factory MejaModel.fromJson(
    Map<String, dynamic> json, {
    String? areaNama,
    int? areaUrutan,
  }) {
    return MejaModel(
      mejaId: (json['mejaId'] as num).toInt(),
      nomor: (json['nomor'] ?? '').toString(),
      zona: json['zona'] as String?,
      status: (json['status'] ?? 'available').toString(),
      areaId: (json['areaId'] as num?)?.toInt(),
      areaNama: areaNama,
      areaUrutan: areaUrutan,
    );
  }
}
