import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:mime/mime.dart';
import 'package:jivodsr/core/error/app_exception.dart';
import 'package:jivodsr/features/salesentry/domain/entities/status.dart';
import 'package:jivodsr/features/salesentry/domain/entities/sales_image.dart';
import 'package:jivodsr/features/salesentry/domain/entities/sales_report.dart';

class SalesRemoteDataSource {
  SalesRemoteDataSource(this._dio);
  final Dio _dio;

  Future<void> saveSalesDataSource() async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        'distributor/distributors/',
      );

      final data = response.data;
      if (data == null || data.isEmpty) {
        throw const UnknownException('Distributor response is empty.');
      }
    } on DioException catch (e) {
      final error = e.error;

      if (error is AppException) {
        throw error;
      }

      throw const UnknownException('Unable to load distributors.');
    }
  }

  Future<List<SalesStatus>> getallstatus() async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        'sales/user/statuses/',
      );

      final statuses = response.data?['statuses'];
      if (statuses is! List) {
        throw const UnknownException('Visit status response is invalid.');
      }
      return List.unmodifiable(
        statuses.map(
          (status) => SalesStatus.fromJson(status as Map<String, dynamic>),
        ),
      );
    } on DioException catch (e) {
      final error = e.error;

      if (error is AppException) {
        throw error;
      }

      throw const UnknownException('Unable to load visit statuses.');
    }
  }

  Future<void> savepromotersales({
    required int personId,
    required int retailerId,
    required List<Map<String, dynamic>> items,
    required SalesImage image1,
    required SalesImage image2,
    SalesImage? image3,
  }) async {
    final payload = jsonEncode({
      'personId': personId,
      'retailerId': retailerId,
      'items': items,
    });
    if (kDebugMode) {
      debugPrint('Promoter sales request payload: $payload');
      debugPrint(
        'Promoter sales files: image1=${image1.name} '
        '(${image1.bytes.length} bytes), image2=${image2.name} '
        '(${image2.bytes.length} bytes)'
        '${image3 == null ? '' : ', image3=${image3.name} (${image3.bytes.length} bytes)'}',
      );
    }
    MultipartFile file(SalesImage image) => MultipartFile.fromBytes(
      image.bytes,
      filename: image.name,
      contentType: DioMediaType.parse(
        lookupMimeType(image.name, headerBytes: image.bytes) ??
            'application/octet-stream',
      ),
    );
    try {
      await _dio.post<void>(
        'sales/user/promoter/entries/',
        data: FormData.fromMap({
          'payload': payload,
          'image1': file(image1),
          'image2': file(image2),
          if (image3 != null) 'image3': file(image3),
        }),
        options: Options(contentType: Headers.multipartFormDataContentType),
      );
    } on DioException catch (e) {
      final body = e.response?.data;
      if (e.response?.statusCode != 401 &&
          body is Map &&
          body['detail'] is String) {
        throw ServerException(
          body['detail'] as String,
          statusCode: e.response?.statusCode,
        );
      }
      final error = e.error;

      if (error is AppException) {
        throw error;
      }

      throw const UnknownException('Unable to save promoter sales.');
    }
  }

  Future<SalesReportPage> getsalesreport({int page = 1}) async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        'sales/user/reports/',
        queryParameters: {'page': page},
      );
      final data = response.data;
      if (data == null) {
        throw const UnknownException('Sales report response is empty.');
      }
      return SalesReportPage.fromJson(data);
    } on DioException catch (e) {
      final error = e.error;

      if (error is AppException) {
        throw error;
      }
      throw const UnknownException('Unable to load sales report.');
    } on TypeError {
      throw const UnknownException('Sales report response is invalid.');
    } on FormatException {
      throw const UnknownException('Sales report response is invalid.');
    }
  }
}
