import 'package:jivodsr/features/newshop/domain/entities/new_shop_request.dart';
import 'package:jivodsr/features/newshop/domain/entities/shop_beat.dart';

abstract interface class NewShopRepository {
  Future<List<ShopBeat>> getBeats();
  Future<void> submitRequest(NewShopRequest request);
}
