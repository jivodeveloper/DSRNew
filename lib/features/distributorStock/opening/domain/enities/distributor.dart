class Distributor {
  const Distributor({
    required this.id,
    required this.label,
    required this.name,
    required this.stockLocked,
    this.state,
  });

  final int id;
  final String label;
  final String name;
  final String? state;
  final bool stockLocked;

  factory Distributor.fromJson(Map<String, dynamic> json) {
    return Distributor(
      id: (json['id'] as num).toInt(),
      label: json['label'] as String,
      name: json['name'] as String,
      state: json['state'] as String?,
      stockLocked: json['stockLocked'] as bool,
    );
  }
}

class DistributorPage {
  const DistributorPage({
    required this.count,
    required this.results,
    this.next,
    this.previous,
  });

  final int count;
  final List<Distributor> results;
  final String? next;
  final String? previous;

  bool get hasNextPage => next != null;

  factory DistributorPage.fromJson(Map<String, dynamic> json) {
    return DistributorPage(
      count: (json['count'] as num).toInt(),
      next: json['next'] as String?,
      previous: json['previous'] as String?,
      results: List<Distributor>.unmodifiable(
        (json['results'] as List).map(
          (item) => Distributor.fromJson(item as Map<String, dynamic>),
        ),
      ),
    );
  }
}
