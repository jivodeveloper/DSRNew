import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:jivodsr/core/config/env.dart';
import 'package:jivodsr/core/network/interceptors/error_interceptor.dart';
import 'package:jivodsr/core/network/interceptors/logging_interceptors.dart';
import 'package:jivodsr/core/network/interceptors/auth_interceptors.dart';
import 'package:jivodsr/core/providers/core_providers.dart';
import 'package:jivodsr/features/auth/presentation/providers/auth_providers.dart';

final dioProvider = Provider<Dio>((ref) {
  final dio = Dio(
    BaseOptions(
      baseUrl: Env.baseUrl,
      connectTimeout: const Duration(seconds: 15),
      receiveTimeout: const Duration(seconds: 15),
      sendTimeout: const Duration(seconds: 15),
      headers: {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
      },
    ),
  );

  dio.interceptors.addAll([
    AuthInterceptors(
      ref.watch(secureProviders),
      dio,
      onSessionExpired: () =>
          ref.read(authControllerProvider.notifier).logout(),
    ),
    if (kDebugMode) LoggingInterceptors(),
    ErrorInterceptor(),
  ]);

  return dio;
});
