import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:jivodsr/core/network/dio_client.dart';
import 'package:jivodsr/features/shops/domain/entities/shop_section.dart';
import 'package:jivodsr/features/shops/data/datasources/shops_remote_datasource.dart';
import 'package:jivodsr/features/shops/domain/entities/shops_page.dart';

final shopsRemoteDatasourceProvider = Provider<ShopsRemoteDatasource>(
  (ref) => ShopsRemoteDatasource(ref.watch(dioProvider)),
);

final shopsProvider = FutureProvider.autoDispose.family<ShopPage, ShopSection>((
  ref,
  section,
){
  return ref
      .watch(shopsRemoteDatasourceProvider)
      .getShops(section: section, page: 1);
 }
);

