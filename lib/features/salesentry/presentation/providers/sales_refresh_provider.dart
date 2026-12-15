import 'package:flutter_riverpod/flutter_riverpod.dart';

final promoterSalesRefreshProvider =
    NotifierProvider<SalesRefreshController, int>(SalesRefreshController.new);

class SalesRefreshController extends Notifier<int> {
  @override
  int build() => 0;

  void refresh() => state++;
}
