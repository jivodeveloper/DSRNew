import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:jivodsr/core/network/dio_client.dart';
import 'package:jivodsr/core/utils/location_service.dart';
import 'package:jivodsr/features/auth/presentation/providers/auth_providers.dart';
import 'package:jivodsr/features/newshop/data/datasources/new_shop_remote_datasource.dart';
import 'package:jivodsr/features/newshop/data/repositories/new_shop_repository_impl.dart';
import 'package:jivodsr/features/newshop/domain/entities/new_shop_request.dart';
import 'package:jivodsr/features/newshop/domain/entities/shop_beat.dart';
import 'package:jivodsr/features/newshop/domain/repositories/new_shop_repository.dart';

final newShopRepositoryProvider = Provider<NewShopRepository>(
  (ref) =>
      NewShopRepositoryImpl(NewShopRemoteDatasource(ref.watch(dioProvider))),
);

final newShopBeatsProvider = FutureProvider.autoDispose<List<ShopBeat>>((ref) {
  ref.watch(authControllerProvider);
  return ref.watch(newShopRepositoryProvider).getBeats();
});

final newShopLocationProvider = Provider(
  (ref) => LocationService.currentPosition,
);

final newShopSubmissionProvider =
    AsyncNotifierProvider<NewShopSubmissionController, void>(
      NewShopSubmissionController.new,
    );

class NewShopSubmissionController extends AsyncNotifier<void> {
  @override
  void build() {
    ref.watch(authControllerProvider);
  }

  Future<bool> submit(NewShopRequest request) async {
    if (state.isLoading) return false;
    state = const AsyncLoading();
    state = await AsyncValue.guard(
      () => ref.read(newShopRepositoryProvider).submitRequest(request),
    );
    return !state.hasError;
  }
}
