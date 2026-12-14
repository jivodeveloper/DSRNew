import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:jivodsr/core/network/dio_client.dart';
import 'package:jivodsr/features/auth/presentation/providers/auth_providers.dart';
import 'package:jivodsr/features/salesentry/data/datasource/sales_remote_datasource.dart';
import 'package:jivodsr/features/salesentry/data/repositories/sales_repository_impl.dart';
import 'package:jivodsr/features/salesentry/domain/entities/status.dart';
import 'package:jivodsr/features/salesentry/domain/entities/sales_report.dart';
import 'package:jivodsr/features/salesentry/domain/repositories/sales_repository.dart';
import 'package:jivodsr/features/salesentry/presentation/providers/save_promoter_sales.dart';

final salesRemoteDatasourceProvider = Provider<SalesRemoteDataSource>(
  (ref) => SalesRemoteDataSource(ref.watch(dioProvider)),
);

final salesRepositoryProvider = Provider<SalesRepository>(
  (ref) => SalesRepositoryImpl(ref.watch(salesRemoteDatasourceProvider)),
);

final salesStatusesProvider = FutureProvider.autoDispose<List<SalesStatus>>((
  ref,
) {
  ref.watch(authControllerProvider);
  return ref.watch(salesRepositoryProvider).getStatuses();
});

final savePromoterSalesProvider =
    AsyncNotifierProvider<SavePromoterSalesController, void>(
      SavePromoterSalesController.new,
    );

final salesReportProvider = FutureProvider.autoDispose
    .family<SalesReportPage, int>((ref, page) {
      ref.watch(authControllerProvider);
      return ref.watch(salesRepositoryProvider).getSalesReport(page: page);
    });
