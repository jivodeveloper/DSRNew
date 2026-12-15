class SalesStatus {
  const SalesStatus({
    required this.value,
    required this.label,
    required this.requiresItems,
  });

  final String value;
  final String label;
  final bool requiresItems;

  factory SalesStatus.fromJson(Map<String, dynamic> json) => SalesStatus(
    value: json['value'] as String,
    label: json['label'] as String,
    requiresItems: json['requiresItems'] as bool,
  );
}
