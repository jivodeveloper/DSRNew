import 'package:dio/dio.dart';
import 'package:jivodsr/core/error/app_exception.dart';
import 'package:jivodsr/features/distributorStock/opening/domain/enities/distributor.dart';

class DistributorStockRemoteDatasource {
  DistributorStockRemoteDatasource(this._dio);

  final Dio _dio;

  Future<DistributorPage> getDistributors({int page = 1}) async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        'distributor/user/distributors/',
        queryParameters: {'page': page},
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
