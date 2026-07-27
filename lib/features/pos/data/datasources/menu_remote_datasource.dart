import 'package:dio/dio.dart';

import '../../../../core/network/api_client.dart';
import '../../domain/entities/create_menu_params.dart';
import '../../domain/entities/update_menu_params.dart';
import '../models/menu_model.dart';

/// Satu baris resep sebuah menu, hasil `GET /menus/{id}/resep`.
class ResepBahan {
  const ResepBahan({
    required this.bahanId,
    required this.nama,
    required this.satuan,
    required this.jumlahPakai,
  });

  final int bahanId;
  final String nama;
  final String satuan;
  final double jumlahPakai;
}

abstract class MenuRemoteDatasource {
  Future<List<MenuModel>> fetchMenus();

  Future<MenuModel> createMenu(CreateMenuParams params);

  Future<MenuModel> updateMenu(UpdateMenuParams params);

  /// Mengunggah gambar (POST /upload) dan mengembalikan URL publiknya.
  Future<String> uploadFoto({
    required List<int> bytes,
    required String namaFile,
  });

  /// Resep (bahan + jumlah pakai) sebuah menu.
  Future<List<ResepBahan>> fetchResep(int menuId);
}

class MenuRemoteDatasourceImpl implements MenuRemoteDatasource {
  MenuRemoteDatasourceImpl({ApiClient? client})
    : _client = client ?? ApiClient.instance;

  final ApiClient _client;

  static const int _pageSize = 100;

  @override
  Future<List<MenuModel>> fetchMenus() async {
    try {
      final models = <MenuModel>[];
      var page = 1;
      var totalPages = 1;

      do {
        final res = await _client.dio.get<Map<String, dynamic>>(
          '/menus',
          queryParameters: {'page': page, 'limit': _pageSize},
        );
        final body = res.data!;
        final rows = body['data'] as List<dynamic>;
        models.addAll(
          rows.map((e) => MenuModel.fromJson(e as Map<String, dynamic>)),
        );

        final meta = body['meta'] as Map<String, dynamic>?;
        totalPages = (meta?['totalPages'] as num?)?.toInt() ?? 1;
        page++;
      } while (page <= totalPages);

      return models;
    } catch (e) {
      throw _client.toApiException(e);
    }
  }

  @override
  Future<MenuModel> createMenu(CreateMenuParams params) async {
    try {
      final res = await _client.dio.post<Map<String, dynamic>>(
        '/menus',
        data: {
          'namaMenu': params.namaMenu,
          'kategori': params.kategori,
          'harga': params.harga,
          'isActive': params.isActive,
          'stok': params.stok,
          'stokMinimum': params.stokMinimum,
          'isProdukKhusus': params.isProdukKhusus,
          if (params.royaltyPoint != null) 'royaltyPoint': params.royaltyPoint,
          if (params.isProdukKhusus && params.produkKhususMulai != null)
            'produkKhususMulai': params.produkKhususMulai,
          if (params.isProdukKhusus && params.produkKhususSelesai != null)
            'produkKhususSelesai': params.produkKhususSelesai,
          if (params.catatan != null && params.catatan!.isNotEmpty)
            'catatan': params.catatan,
          if (params.imageUrl != null && params.imageUrl!.isNotEmpty)
            'imageUrl': params.imageUrl,
          if (params.resep.isNotEmpty)
            'resep': params.resep
                .map(
                  (r) => {'bahanId': r.bahanId, 'jumlahPakai': r.jumlahPakai},
                )
                .toList(),
        },
      );
      final data = res.data!['data'] as Map<String, dynamic>;
      return MenuModel.fromJson(data);
    } catch (e) {
      throw _client.toApiException(e);
    }
  }

  @override
  Future<MenuModel> updateMenu(UpdateMenuParams params) async {
    try {
      final res = await _client.dio.patch<Map<String, dynamic>>(
        '/menus/${params.id}',
        data: {
          'namaMenu': params.namaMenu,
          'kategori': params.kategori,
          'harga': params.harga,
          'isActive': params.isActive,
          'isProdukKhusus': params.isProdukKhusus,
          if (params.royaltyPoint != null) 'royaltyPoint': params.royaltyPoint,
          if (params.isProdukKhusus && params.produkKhususMulai != null)
            'produkKhususMulai': params.produkKhususMulai,
          if (params.isProdukKhusus && params.produkKhususSelesai != null)
            'produkKhususSelesai': params.produkKhususSelesai,
          if (params.catatan != null && params.catatan!.isNotEmpty)
            'catatan': params.catatan,
          if (params.imageUrl != null && params.imageUrl!.isNotEmpty)
            'imageUrl': params.imageUrl,
          if (params.resep.isNotEmpty)
            'resep': params.resep
                .map(
                  (r) => {'bahanId': r.bahanId, 'jumlahPakai': r.jumlahPakai},
                )
                .toList(),
        },
      );
      final data = res.data!['data'] as Map<String, dynamic>;
      return MenuModel.fromJson(data);
    } catch (e) {
      throw _client.toApiException(e);
    }
  }

  @override
  Future<String> uploadFoto({
    required List<int> bytes,
    required String namaFile,
  }) async {
    // POST /upload (multipart). Dikirim sebagai bytes supaya bekerja di web.
    try {
      final ext = namaFile.split('.').last.toLowerCase();
      final subtype = switch (ext) {
        'png' => 'png',
        'webp' => 'webp',
        _ => 'jpeg',
      };
      final form = FormData.fromMap({
        'file': MultipartFile.fromBytes(
          bytes,
          filename: namaFile,
          contentType: DioMediaType('image', subtype),
        ),
      });
      final res = await _client.dio.post<Map<String, dynamic>>(
        '/upload',
        data: form,
      );
      final data = res.data?['data'] as Map<String, dynamic>? ?? const {};
      return (data['url'] ?? '').toString();
    } catch (e) {
      throw _client.toApiException(e);
    }
  }

  @override
  Future<List<ResepBahan>> fetchResep(int menuId) async {
    try {
      final res = await _client.dio.get<Map<String, dynamic>>(
        '/menus/$menuId/resep',
      );
      final rows = res.data?['data'] as List<dynamic>? ?? const [];
      return rows.map((e) {
        final m = e as Map<String, dynamic>;
        return ResepBahan(
          bahanId: (m['bahanId'] as num).toInt(),
          nama: (m['namaBahan'] ?? '').toString(),
          satuan: (m['satuan'] ?? '').toString(),
          jumlahPakai: double.tryParse('${m['jumlahPakai']}') ?? 0,
        );
      }).toList();
    } catch (e) {
      throw _client.toApiException(e);
    }
  }
}
