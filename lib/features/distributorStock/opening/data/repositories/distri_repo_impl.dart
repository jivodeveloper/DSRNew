import 'package:jivodsr/features/distributorStock/opening/data/datasources/distributor_stock_remote_datasource.dart';
import 'package:jivodsr/features/distributorStock/opening/domain/enities/distributor.dart';
import 'package:jivodsr/features/distributorStock/opening/domain/enities/opening_stock_submission.dart';
import 'package:jivodsr/features/distributorStock/opening/domain/repositories/distributor_stock_repo.dart';

class DistriRepoImpl implements DistributorStockRepo {
  DistriRepoImpl(this._remoteDataSource);

  final DistributorStockRemoteDatasource _remoteDataSource;

  @override
  Future<DistributorPage> getDistributor() {
    return _remoteDataSource.getDistributors();
  }

  @override
  Future<void> saveOpeningStock(OpeningStockSubmission submission) {
    return _remoteDataSource.saveOpeningStock(submission);
  }
}
