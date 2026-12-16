import 'package:jivodsr/features/newshop/domain/entities/new_shop_draft.dart';

class NewShopRequest {
  const NewShopRequest({
    required this.draft,
    required this.latitude,
    required this.longitude,
    required this.beatId,
  });

  final NewShopDraft draft;
  final double latitude;
  final double longitude;
  final int beatId;

  Map<String, dynamic> toJson() => {
    'retailerName': draft.name.trim(),
    'address': draft.address.trim(),
    'contactPerson': draft.contactPerson.trim(),
    'mobileNo': draft.mobileNo.trim(),
    'latitude': latitude.toStringAsFixed(6),
    'longitude': longitude.toStringAsFixed(6),
    'beat': beatId,
  };
}
