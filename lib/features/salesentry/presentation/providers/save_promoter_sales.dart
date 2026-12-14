import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:jivodsr/features/salesentry/domain/entities/sales_image.dart';
import 'package:jivodsr/features/salesentry/presentation/providers/sales_providers.dart';

class SavePromoterSalesController extends AsyncNotifier<void> {
  @override
  void build() {}

  Future<void> save({
    required int personId,
    required int retailerId,
    required List<Map<String, dynamic>> items,
    required SalesImage image1,
    required SalesImage image2,
    SalesImage? image3,
  }) async {
    if (state.isLoading) return;

    state = const AsyncLoading();

    state = await AsyncValue.guard(() {
      return ref
          .read(salesRepositoryProvider)
          .savePromoterSales(
            personId: personId,
            retailerId: retailerId,
            items: items,
            image1: image1,
            image2: image2,
            image3: image3,
          );
    });
  }
}
