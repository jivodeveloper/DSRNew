class NewShopDraft {
  const NewShopDraft({
    this.name = '',
    this.contactPerson = '',
    this.mobileNo = '',
    this.address = '',
    this.beatId,
  });

  final String name;
  final String contactPerson;
  final String mobileNo;
  final String address;
  final int? beatId;

  NewShopDraft copyWith({
    String? name,
    String? contactPerson,
    String? mobileNo,
    String? address,
    int? beatId,
  }) => NewShopDraft(
    name: name ?? this.name,
    contactPerson: contactPerson ?? this.contactPerson,
    mobileNo: mobileNo ?? this.mobileNo,
    address: address ?? this.address,
    beatId: beatId ?? this.beatId,
  );

  NewShopDraft get trimmed => NewShopDraft(
    name: name.trim(),
    contactPerson: contactPerson.trim(),
    mobileNo: mobileNo.trim(),
    address: address.trim(),
    beatId: beatId,
  );
}
