import 'package:dio/dio.dart';
import 'package:jivodsr/core/error/app_exception.dart';
import 'package:jivodsr/features/distributorStock/opening/domain/enities/distributor.dart';

class DistributorStockRemoteDatasource {
  DistributorStockRemoteDatasource(this._dio);

  final Dio _dio;

  Future<DistributorPage> getDistributors() async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        'distributor/distributors/',
      );

      final data = response.data;
      if (data == null || data.isEmpty) {
        throw const UnknownException('Distributor response is empty.');
      }
      return DistributorPage.fromJson(data);
    } on DioException catch (e) {
      final error = e.error;

      if (error is AppException) {
        throw error;
      }

      throw const UnknownException('Unable to load distributors.');
    }
  }

  Future<DistributorPage> saveOpeningStock(Map<String, dynamic> payload) async {
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        'distributor/entrities/',
        data: payload,
      );

      final data = response.data;
      if (data == null || data.isEmpty) {
        throw const UnknownException('Distributor response is empty.');
      }
      return DistributorPage.fromJson(data);
    } on DioException catch (e) {
      final error = e.error;

      if (error is AppException) {
        throw error;
      }

      throw const UnknownException('Unable to load distributors.');
    }
  }
}
