// models/user_model.dart
class UserModel {
  final String? email;
  final String fname;
  final String lname;
  final String? phoneNumber;
  final String? address;
  final String? pickupArea;
  final String? serviceAreaId;
  final String? serviceAreaName;
  final Map<String, dynamic>? selectedSubscription;

  UserModel({
    this.email,
    required this.fname,
    required this.lname,
    this.phoneNumber,
    this.address,
    this.pickupArea,
    this.serviceAreaId,
    this.serviceAreaName,
    this.selectedSubscription,
  });

  factory UserModel.fromMap(Map<String, dynamic> map) {
    return UserModel(
      email: map['email'] ?? '',
      fname: map['fname'] ?? '',
      lname: map['lname'] ?? '',
      phoneNumber: map['phone_number'] ?? '',
      address: map['address'] is String ? map['address'] as String : null,
      pickupArea: map['pickupArea'] is String
          ? map['pickupArea'] as String
          : null,
      serviceAreaId: map['serviceAreaId'] is String
          ? map['serviceAreaId'] as String
          : null,
      serviceAreaName: map['serviceAreaName'] is String
          ? map['serviceAreaName'] as String
          : null,
      selectedSubscription: map['selectedSubscription'] != null
          ? Map<String, dynamic>.from(map['selectedSubscription'])
          : null,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'email': email,
      'fname': fname,
      'lname': lname,
      'phone_number': phoneNumber,
      'address': address,
      'pickupArea': pickupArea,
      'serviceAreaId': serviceAreaId,
      'serviceAreaName': serviceAreaName,
      'selectedSubscription': selectedSubscription,
    };
  }
}
