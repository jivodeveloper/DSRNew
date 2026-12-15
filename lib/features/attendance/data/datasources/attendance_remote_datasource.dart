import 'package:dio/dio.dart';

class AttendanceRemoteDatasource {
  AttendanceRemoteDatasource(this._dio);

  final Dio _dio;

  Future<void> punch({
    required String status,
    required int personId,
    required double latitude,
    required double longitude,
    required double accuracy,
    int? beatId,
    int? retailerId,
    MultipartFile? selfie,
    String? address,
  }) async {
    final fields = <String, dynamic>{
      'status': status,
      'personId': personId,
      'latitude': latitude.toString(),
      'longitude': longitude.toString(),
      'accuracy': accuracy.toString(),
      'beatId': ?beatId,
      'retailerId': ?retailerId,
      'address': ?address,
    };

    final response = await _dio.post<Map<String, dynamic>>(
      'attendance/user/punch/',
      data: selfie == null
          ? fields
          : FormData.fromMap({...fields, 'imgpath': selfie}),
      options: Options(
        contentType: selfie == null
            ? Headers.jsonContentType
            : Headers.multipartFormDataContentType,
      ),
    );

    if (response.statusCode != 201 || response.data?['result'] != 'DONE') {
      throw StateError('Attendance was not confirmed by the server.');
    }
  }

  Future<List<({int id, String name})>> getBeats() async {
    final response = await _dio.get<List<dynamic>>('attendance/user/beats/');

    return (response.data ?? []).map((item) {
      final json = item as Map<String, dynamic>;

      return (
        id: (json['beatId'] as num).toInt(),
        name: json['beatName'] as String,
      );
    }).toList();
  }

  Future<Map<String, dynamic>> getToday() async {
    final response = await _dio.get<Map<String, dynamic>>(
      'attendance/user/today/',
    );

    final data = response.data;

    if (data == null) {
      throw const FormatException('Today attendance response is empty');
    }

    return data;
  }

  Future<Map<String, dynamic>> getMonth() async {
    final response = await _dio.get<Map<String, dynamic>>(
      'attendance/user/month/',
    );
    final data = response.data;
    if (data == null) {
      throw const FormatException('Monthly attendance response is empty.');
    }
    return data;
  }

  Future<List<({int id, String name})>> getPromoterShops() async {
    final response = await _dio.get<List<dynamic>>('attendance/user/shops/');

    return (response.data ?? []).map((item) {
      final json = item as Map<String, dynamic>;

      return (
        id: (json['retailerId'] as num).toInt(),
        name: json['retailerName'] as String,
      );
    }).toList();
  }
}
