import 'package:jivodsr/features/shops/domain/entities/shop_section.dart';
import 'package:jivodsr/features/shops/domain/entities/shops_page.dart';

abstract interface class ShopsRepository {
  Future<ShopPage> getShops({
    required ShopSection section,
    String? search,
    int? page,
    int? pageSize
  });
  
}