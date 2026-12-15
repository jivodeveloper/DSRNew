import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:jivodsr/core/network/dio_client.dart';
import 'package:jivodsr/features/distributorStock/opening/data/datasources/distributor_stock_remote_datasource.dart';
import 'package:jivodsr/features/distributorStock/opening/data/repositories/distri_repo_impl.dart';
import 'package:jivodsr/features/distributorStock/opening/domain/enities/distributor.dart';
import 'package:jivodsr/features/distributorStock/opening/domain/enities/opening_stock_submission.dart';
import 'package:jivodsr/features/distributorStock/opening/domain/repositories/distributor_stock_repo.dart';

final openingStockImagePickerProvider = Provider<ImagePicker>(
  (ref) => ImagePicker(),
);

final openingStockRemoteDataSource = Provider<DistributorStockRemoteDatasource>(
  (ref) {
    return DistributorStockRemoteDatasource(ref.watch(dioProvider));
  },
);

final openingRepositoryProvider = Provider<DistributorStockRepo>((ref) {
  return DistriRepoImpl(ref.watch(openingStockRemoteDataSource));
});

final distributorOptionsProvider =
    FutureProvider.autoDispose<List<Distributor>>((ref) async {
      final repository = ref.watch(openingRepositoryProvider);
      final result = await repository.getDistributor();
      return result.results;
    });

final saveOpeningStockProvider = FutureProvider.autoDispose
    .family<void, OpeningStockSubmission>((ref, data) async {
      final repository = ref.watch(openingRepositoryProvider);
      await repository.saveOpeningStock(data);
    });
