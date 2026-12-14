import 'package:jivodsr/features/salesentry/data/datasource/sales_remote_datasource.dart';
import 'package:jivodsr/features/salesentry/domain/entities/status.dart';
import 'package:jivodsr/features/salesentry/domain/entities/sales_image.dart';
import 'package:jivodsr/features/salesentry/domain/entities/sales_report.dart';
import 'package:jivodsr/features/salesentry/domain/repositories/sales_repository.dart';

class SalesRepositoryImpl implements SalesRepository {
  const SalesRepositoryImpl(this._remote);
  final SalesRemoteDataSource _remote;

  @override
  Future<List<SalesStatus>> getStatuses() => _remote.getallstatus();

  @override
  Future<SalesReportPage> getSalesReport({int page = 1}) =>
      _remote.getsalesreport(page: page);

  @override
  Future<void> savePromoterSales({
    required int personId,
    required int retailerId,
    required List<Map<String, dynamic>> items,
    required SalesImage image1,
    required SalesImage image2,
    SalesImage? image3,
  }) {
    return _remote.savepromotersales(
      personId: personId,
      retailerId: retailerId,
      items: items,
      image1: image1,
      image2: image2,
      image3: image3,
    );
  }
}
