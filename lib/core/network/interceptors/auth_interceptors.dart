import 'package:dio/dio.dart';
import 'package:jivodsr/core/storage/secure_storage.dart';

class AuthInterceptors extends Interceptor {
  AuthInterceptors(this._storage, this._dio, {required this.onSessionExpired})
    : _refreshDio = Dio(
        BaseOptions(
          baseUrl: _dio.options.baseUrl,
          connectTimeout: const Duration(seconds: 15),
          receiveTimeout: const Duration(seconds: 15),
          sendTimeout: const Duration(seconds: 15),
        ),
      );

  final SecureStorageService _storage;
  final Dio _dio;
  final Dio _refreshDio;
  final Future<void> Function() onSessionExpired;

  Future<String>? _refreshing;

  bool _isPublic(RequestOptions options) {
    final path = options.uri.path;
    return path.endsWith('/auth/login/') ||
        path.endsWith('/auth/token/refresh/');
  }

  @override
  void onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    try {
      if (!_isPublic(options)) {
        final token = await _storage.getAccessToken();

        if (token != null && token.isNotEmpty) {
          options.headers['Authorization'] = 'Bearer $token';
        }
      }

      handler.next(options);
    } catch (error) {
      handler.reject(
        DioException(
          requestOptions: options,
          error: error,
          message: 'Unable to read the saved token.',
        ),
      );
    }
  }

  Future<String> _rotateTokens() async {
    try {
      final refresh = await _storage.getRefreshToken();

      if (refresh == null || refresh.isEmpty) {
        await onSessionExpired();
        throw StateError('Please sign in again.');
      }

      final response = await _refreshDio.post<Map<String, dynamic>>(
        'auth/token/refresh/',
        data: {'refresh': refresh},
      );

      final access = response.data?['access'];
      final newRefresh = response.data?['refresh'];

      if (access is! String ||
          access.isEmpty ||
          newRefresh is! String ||
          newRefresh.isEmpty) {
        throw const FormatException('Invalid token refresh response.');
      }

      await _storage.saveTokens(accessToken: access, refreshToken: newRefresh);

      return access;
    } on DioException catch (error) {
      // An outage does not mean the session is invalid.
      if (error.response?.statusCode == 400 ||
          error.response?.statusCode == 401) {
        await onSessionExpired();
      }
      rethrow;
    } finally {
      _refreshing = null;
    }
  }

  @override
  void onError(DioException error, ErrorInterceptorHandler handler) async {
    final request = error.requestOptions;

    if (error.response?.statusCode != 401 || _isPublic(request)) {
      handler.next(error);
      return;
    }

    try {
      if (request.extra['authRetried'] == true) {
        await onSessionExpired();
        handler.next(error);
        return;
      }

      // Another request may already have refreshed the token.
      final storedAccess = await _storage.getAccessToken();

      final String access;
      if (storedAccess != null &&
          storedAccess.isNotEmpty &&
          request.headers['Authorization'] != 'Bearer $storedAccess') {
        access = storedAccess;
      } else {
        // Concurrent requests share one refresh operation.
        access = await (_refreshing ??= _rotateTokens());
      }

      final retry = request.copyWith(
        headers: {...request.headers, 'Authorization': 'Bearer $access'},
        extra: {...request.extra, 'authRetried': true},
        data: request.data is FormData
            ? (request.data as FormData).clone()
            : request.data,
      );

      final response = await _dio.fetch<dynamic>(retry);
      handler.resolve(response);
    } on DioException catch (retryError) {
      handler.next(retryError);
    } catch (cause) {
      handler.next(
        DioException(
          requestOptions: request,
          error: cause,
          message: 'Unable to restore the session.',
        ),
      );
    }
  }
}
