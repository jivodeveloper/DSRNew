import 'package:dio/dio.dart';
import 'package:jivodsr/core/error/app_exception.dart';
import 'package:jivodsr/features/newshop/domain/entities/new_shop_request.dart';
import 'package:jivodsr/features/newshop/domain/entities/shop_beat.dart';

class NewShopRemoteDatasource {
  const NewShopRemoteDatasource(this._dio);

  final Dio _dio;

  Future<List<ShopBeat>> getBeats() async {
    try {
      final response = await _dio.get<List<dynamic>>('attendance/user/beats/');
      final data = response.data;
      if (data == null) throw const UnknownException('Beat response is empty.');
      return List.unmodifiable(
        data.map((row) => ShopBeat.fromJson(row as Map<String, dynamic>)),
      );
    } on DioException catch (error) {
      throw _requestError(error, 'Unable to load beats. Please try again.');
    } on TypeError {
      throw const UnknownException('Beat response is invalid.');
    }
  }

  Future<void> submitRequest(NewShopRequest request) async {
    try {
      await _dio.post<void>(
        'retailers/requests/mine/',
        data: request.toJson(),
        options: Options(contentType: Headers.jsonContentType),
      );
    } on DioException catch (error) {
      throw _requestError(
        error,
        'Unable to submit the shop request. Please try again.',
      );
    }
  }

  AppException _requestError(DioException error, String fallback) {
    final body = error.response?.data;
    final status = error.response?.statusCode;
    if (body is Map && (status == 400 || status == 403 || status == 422)) {
      final message = _validationMessage(body);
      if (message.isNotEmpty) {
        return ServerException(message, statusCode: status);
      }
    }
    return error.error is AppException
        ? error.error as AppException
        : UnknownException(fallback);
  }

  String _validationMessage(Object? value) {
    if (value is String) return value;
    if (value is List) {
      return value
          .map(_validationMessage)
          .where((message) => message.isNotEmpty)
          .join(' ');
    }
    if (value is Map) {
      return value.entries
          .map((entry) {
            final message = _validationMessage(entry.value);
            return message.isEmpty ? '' : '${entry.key}: $message';
          })
          .where((message) => message.isNotEmpty)
          .join('\n');
    }
    return '';
  }
}
