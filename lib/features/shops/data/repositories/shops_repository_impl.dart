import 'package:jivodsr/features/shops/domain/entities/shop_section.dart';
import 'package:jivodsr/features/shops/data/datasources/shops_remote_datasource.dart';
import 'package:jivodsr/features/shops/domain/entities/shops_page.dart';
import 'package:jivodsr/features/shops/domain/repositories/shops_repository.dart';

class ShopsRepositoryImpl implements ShopsRepository {
  ShopsRepositoryImpl(this._remote);
    
  final ShopsRemoteDatasource _remote;

  @override
  Future<ShopPage> getShops({
    required ShopSection section,
    String? search,
    int? page,
    int? pageSize,
  }) {
    return _remote.getShops(
      section: section,
      search: search,
      page: page,
      pageSize: pageSize,
    );
  }
}
