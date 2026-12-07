import 'package:jivodsr/features/distributorStock/opening/domain/enities/distributor.dart';

abstract interface class DistributorStockRepo {
  Future<DistributorPage> getDistributor();
  Future<DistributorPage> saveOpeningStock(Map<String, dynamic> data);
}
