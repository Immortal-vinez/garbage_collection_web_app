class SubscriptionModel {
  final String id;
  final String name;
  final double price;
  final String duration;

  SubscriptionModel({
    required this.id,
    required this.name,
    required this.price,
    required this.duration,
  });

  // Factory constructor to create a model from Firestore document
 factory SubscriptionModel.fromFirestore(
    Map<String, dynamic> data,
    String docId,
  ) {
    double parsedPrice = 0.0;

    if (data['price'] is int) {
      parsedPrice = (data['price'] as int).toDouble();
    } else if (data['price'] is double) {
      parsedPrice = data['price'];
    } else if (data['price'] is String) {
      parsedPrice = double.tryParse(data['price']) ?? 0.0;
    }

    return SubscriptionModel(
      id: docId,
      name: data['name'] ?? '',
      price: parsedPrice,
      duration: data['duration'] ?? '',
    );
  }

  // To save back to Firestore
  Map<String, dynamic> toMap() {
    return {'name': name, 'price': price, 'duration': duration};
  }
}
