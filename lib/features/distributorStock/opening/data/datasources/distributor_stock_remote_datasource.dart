import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:mime/mime.dart';
import 'package:jivodsr/core/error/app_exception.dart';
import 'package:jivodsr/features/distributorStock/opening/domain/enities/distributor.dart';
import 'package:jivodsr/features/distributorStock/opening/domain/enities/opening_stock_submission.dart';

class DistributorStockRemoteDatasource {
  DistributorStockRemoteDatasource(this._dio);

  final Dio _dio;

  Future<DistributorPage> getDistributors() async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        'distributor/user/distributors/',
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

  Future<void> saveOpeningStock(OpeningStockSubmission submission) async {
    try {
      final mimeType = lookupMimeType(
        submission.billFilename,
        headerBytes: submission.billBytes,
      );
      final response = await _dio.post<Map<String, dynamic>>(
        'distributor/user/entries/',
        data: FormData.fromMap({
          'payload': jsonEncode(submission.payload),
          'bill': MultipartFile.fromBytes(
            submission.billBytes,
            filename: submission.billFilename,
            contentType: DioMediaType.parse(
              mimeType ?? 'application/octet-stream',
            ),
          ),
        }),
        options: Options(contentType: Headers.multipartFormDataContentType),
      );

      final data = response.data;
      if (data == null || data.isEmpty) {
        throw const UnknownException('Stock entry response is empty.');
      }
    } on DioException catch (e) {
      final body = e.response?.data;
      if (e.response?.statusCode == 400 && body is Map) {
        final message = _validationMessage(body);
        if (message.isNotEmpty) {
          throw ServerException(message, statusCode: 400);
        }
      }
      final error = e.error;

      if (error is AppException) {
        throw error;
      }

      throw const UnknownException('Unable to save opening stock.');
    }
  }

  String _validationMessage(Object? value) {
    if (value is String) return value;
    if (value is List) {
      return value
          .map(_validationMessage)
          .where((text) => text.isNotEmpty)
          .join(' ');
    }
    if (value is Map) {
      return value.entries
          .map((entry) {
            final message = _validationMessage(entry.value);
            return message.isEmpty ? '' : '${entry.key}: $message';
          })
          .where((text) => text.isNotEmpty)
          .join('\n');
    }
    return '';
  }
}
