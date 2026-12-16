import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:jivodsr/features/auth/presentation/providers/auth_providers.dart';
import 'package:jivodsr/features/newshop/domain/entities/new_shop_draft.dart';

final newShopFormProvider =
    NotifierProvider<NewShopFormController, NewShopDraft>(
      NewShopFormController.new,
    );

class NewShopFormController extends Notifier<NewShopDraft> {
  @override
  NewShopDraft build() {
    ref.watch(authControllerProvider);
    return const NewShopDraft();
  }

  void updateName(String value) => state = state.copyWith(name: value);
  void updateContactPerson(String value) =>
      state = state.copyWith(contactPerson: value);
  void updateBeat(int value) => state = state.copyWith(beatId: value);
  void updateMobileNo(String value) => state = state.copyWith(mobileNo: value);
  void updateAddress(String value) => state = state.copyWith(address: value);
  void clear() => state = const NewShopDraft();
}
