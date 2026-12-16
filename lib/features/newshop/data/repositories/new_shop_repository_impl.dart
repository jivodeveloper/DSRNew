import 'package:jivodsr/features/newshop/data/datasources/new_shop_remote_datasource.dart';
import 'package:jivodsr/features/newshop/domain/entities/new_shop_request.dart';
import 'package:jivodsr/features/newshop/domain/entities/shop_beat.dart';
import 'package:jivodsr/features/newshop/domain/repositories/new_shop_repository.dart';

class NewShopRepositoryImpl implements NewShopRepository {
  const NewShopRepositoryImpl(this._remote);
  final NewShopRemoteDatasource _remote;

  @override
  Future<List<ShopBeat>> getBeats() => _remote.getBeats();

  @override
  Future<void> submitRequest(NewShopRequest request) =>
      _remote.submitRequest(request);
}
