import 'package:jivodsr/features/salesentry/domain/entities/status.dart';
import 'package:jivodsr/features/salesentry/domain/entities/sales_image.dart';
import 'package:jivodsr/features/salesentry/domain/entities/sales_report.dart';

abstract interface class SalesRepository {
  Future<List<SalesStatus>> getStatuses();

  Future<void> savePromoterSales({
    required int personId,
    required int retailerId,
    required List<Map<String, dynamic>> items,
    required SalesImage image1,
    required SalesImage image2,
    SalesImage? image3,
  });

  Future<SalesReportPage> getSalesReport({int page = 1});
}
