import '../../../../core/network/api_client.dart';
import '../../domain/entities/owner_transaksi_detail.dart';
import '../../domain/entities/owner_transaksi_item.dart';

/// Sumber data transaksi Owner — membaca `GET /pesanan`.
abstract interface class OwnerTransaksiRemoteDatasource {
  Future<List<OwnerTransaksiItem>> fetchByStatus(String status, {int limit});

  /// Detail satu pesanan (`GET /pesanan/:id`).
  Future<OwnerTransaksiDetail> fetchDetail(int pesananId);
}

class OwnerTransaksiRemoteDatasourceImpl
    implements OwnerTransaksiRemoteDatasource {
  OwnerTransaksiRemoteDatasourceImpl({ApiClient? client})
      : _client = client ?? ApiClient.instance;

  final ApiClient _client;

  @override
  Future<List<OwnerTransaksiItem>> fetchByStatus(
    String status, {
    int limit = 100,
  }) async {
    try {
      final res = await _client.dio.get<Map<String, dynamic>>(
        '/pesanan',
        queryParameters: {'status': status, 'limit': limit},
      );
      final rows = res.data?['data'] as List<dynamic>? ?? const [];
      return rows
          .map((e) =>
              OwnerTransaksiItem.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (e) {
      throw _client.toApiException(e);
    }
  }

  @override
  Future<OwnerTransaksiDetail> fetchDetail(int pesananId) async {
    try {
      final res = await _client.dio
          .get<Map<String, dynamic>>('/pesanan/$pesananId');
      return OwnerTransaksiDetail.fromJson(
          res.data!['data'] as Map<String, dynamic>);
    } catch (e) {
      throw _client.toApiException(e);
    }
  }
}
