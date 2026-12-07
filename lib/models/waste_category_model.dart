class WasteCategory {
  final String id;
  final String name;

  const WasteCategory({required this.id, required this.name});

  factory WasteCategory.fromFirestore(Map<String, dynamic> data, String id) {
    final name = data['name'];
    if (name is! String || name.trim().isEmpty) {
      throw FormatException('Waste category $id must have a non-empty name.');
    }

    return WasteCategory(id: id, name: name.trim());
  }
}
