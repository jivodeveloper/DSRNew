import 'package:jivodsr/features/distributorStock/opening/domain/enities/distributor.dart';
import 'package:jivodsr/features/distributorStock/opening/domain/enities/opening_stock_submission.dart';

abstract interface class DistributorStockRepo {
  Future<DistributorPage> getDistributor();
  Future<void> saveOpeningStock(OpeningStockSubmission submission);
}
