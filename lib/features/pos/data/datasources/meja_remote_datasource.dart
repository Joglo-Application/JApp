import '../../../../core/network/api_client.dart';
import '../models/meja_model.dart';

abstract class MejaRemoteDatasource {
  Future<List<MejaModel>> fetchMeja();

  /// PATCH /meja/{id}/status — status: available | occupied | reserved.
  Future<void> updateStatus(int mejaId, String status);
}

class MejaRemoteDatasourceImpl implements MejaRemoteDatasource {
  MejaRemoteDatasourceImpl({ApiClient? client})
      : _client = client ?? ApiClient.instance;

  final ApiClient _client;

  @override
  Future<List<MejaModel>> fetchMeja() async {
    // GET /area + GET /meja — meja dikelompokkan mengikuti area (Layout Toko).
    // Area di-fetch untuk memetakan areaId → nama/urutan, karena /meja hanya
    // mengembalikan areaId (bukan nama areanya).
    try {
      final areaRes = await _client.dio.get<Map<String, dynamic>>('/area');
      final areaRows = areaRes.data?['data'] as List<dynamic>? ?? const [];
      final areaNama = <int, String>{};
      final areaUrutan = <int, int>{};
      for (final a in areaRows.cast<Map<String, dynamic>>()) {
        final id = (a['areaId'] as num?)?.toInt();
        if (id == null) continue;
        areaNama[id] = (a['nama'] ?? '').toString();
        areaUrutan[id] = (a['urutan'] as num?)?.toInt() ?? 0;
      }

      final res = await _client.dio.get<Map<String, dynamic>>(
        '/meja',
        queryParameters: {'limit': 100},
      );
      final rows = res.data?['data'] as List<dynamic>? ?? const [];
      return rows.map((e) {
        final j = e as Map<String, dynamic>;
        final areaId = (j['areaId'] as num?)?.toInt();
        return MejaModel.fromJson(
          j,
          areaNama: areaId != null ? areaNama[areaId] : null,
          areaUrutan: areaId != null ? areaUrutan[areaId] : null,
        );
      }).toList();
    } catch (e) {
      throw _client.toApiException(e);
    }
  }

  @override
  Future<void> updateStatus(int mejaId, String status) async {
    try {
      await _client.dio.patch<Map<String, dynamic>>(
        '/meja/$mejaId/status',
        data: {'status': status},
      );
    } catch (e) {
      throw _client.toApiException(e);
    }
  }
}
