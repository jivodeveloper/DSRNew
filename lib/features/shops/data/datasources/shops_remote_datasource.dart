import 'package:dio/dio.dart';
import 'package:jivodsr/features/shops/domain/entities/shop_section.dart';
import 'package:jivodsr/features/shops/domain/entities/shops_page.dart';

class ShopsRemoteDatasource {
  ShopsRemoteDatasource(this._dio);

  final Dio _dio;

  Future<ShopPage> getShops({
    required ShopSection section,
    String? search,
    int? page,
    int? pageSize,
  }) async {
    final path = switch (section) {
      ShopSection.allShops => 'sales/user/all-shops/',
      ShopSection.beat => 'sales/user/today-shops/',
      ShopSection.distributors => 'sales/user/distributors/',
      ShopSection.uncovered => 'sales/user/uncovered-shops/',
    };
    
    final response = await _dio.get<Map<String, dynamic>>(
      path,
      queryParameters: {
        if (search != null && search.trim().isNotEmpty) 'search': search.trim(),
        if (page != null) 'page': page,
        if (pageSize != null) 'page_size': pageSize,
      },
    );

    final data = response.data;

    if (data == null) {
      throw const FormatException('Shop response is empty.');
    }

    return ShopPage.fromJson(data);
  }

  
}
