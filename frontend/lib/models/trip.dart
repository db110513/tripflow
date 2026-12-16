class Trip {
  final String id;
  final String title;
  final String destination;
  final DateTime? startDate;
  final DateTime? endDate;
  final double? price;
  final String? description;
  final List<String> chosenBy;

  const Trip({
    required this.id,
    required this.title,
    required this.destination,
    this.startDate,
    this.endDate,
    this.price,
    this.description,
    this.chosenBy = const [],
  });

  bool isChosenBy(String? userId) {
    if (userId == null || userId.isEmpty) return false;
    return chosenBy.contains(userId);
  }

  factory Trip.fromJson(Map<String, dynamic> json) {
    final rawChosen = json['chosenBy'];
    final parsedChosen = rawChosen is List
        ? rawChosen
            .map((item) => item is Map ? item['_id']?.toString() : item?.toString())
            .whereType<String>()
            .where((id) => id.isNotEmpty)
            .toList()
        : <String>[];

    return Trip(
      id: (json['_id'] ?? json['id'] ?? '').toString(),
      title: (json['title'] ?? '').toString(),
      destination: (json['destination'] ?? '').toString(),
      startDate: json['startDate'] != null
          ? DateTime.tryParse(json['startDate'].toString())
          : null,
      endDate: json['endDate'] != null
          ? DateTime.tryParse(json['endDate'].toString())
          : null,
      price: json['price'] != null
          ? double.tryParse(json['price'].toString())
          : null,
      description: json['description']?.toString(),
      chosenBy: parsedChosen,
    );
  }
}