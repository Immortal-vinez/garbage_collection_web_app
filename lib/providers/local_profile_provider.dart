import 'package:flutter/foundation.dart';
import 'package:garbage_collection_app/data/local_db.dart';
import 'package:shared_preferences/shared_preferences.dart';

class LocalProfileProvider extends ChangeNotifier {
  LocalProfileProvider({required this.profileId});

  final String profileId;

  String firstName = '';
  String lastName = '';
  String phoneNumber = '';
  String address = '';
  bool isLoaded = false;
  bool _disposed = false;

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  Future<void> load() async {
    final reference = LocalDatabase.instance.collection('users').doc(profileId);
    final snapshot = await reference.get();
    if (!snapshot.exists) {
      throw const LocalDatabaseException('User profile not found.');
    }

    final preferences = await SharedPreferences.getInstance();
    final legacyKeys = {
      'fname': 'profile_${profileId}_first_name',
      'lname': 'profile_${profileId}_last_name',
      'phone_number': 'profile_${profileId}_phone_number',
      'address': 'profile_${profileId}_address',
    };
    final legacy = <String, dynamic>{};
    for (final entry in legacyKeys.entries) {
      final value = preferences.getString(entry.value);
      if (value != null) legacy[entry.key] = value;
    }
    if (legacy.isNotEmpty) {
      await reference.update(legacy);
      for (final key in legacyKeys.values) {
        if (preferences.containsKey(key) && !await preferences.remove(key)) {
          throw const LocalDatabaseException(
            'Could not migrate local profile.',
          );
        }
      }
    }

    final data = {...snapshot.data()!, ...legacy};
    firstName = data['fname'] as String? ?? '';
    lastName = data['lname'] as String? ?? '';
    phoneNumber = data['phone_number'] as String? ?? '';
    address = data['address'] as String? ?? '';
    isLoaded = true;
    if (!_disposed) notifyListeners();
  }

  Future<void> save({
    required String firstName,
    required String lastName,
    required String phoneNumber,
    required String address,
  }) async {
    final data = {
      'fname': firstName.trim(),
      'lname': lastName.trim(),
      'phone_number': phoneNumber.trim(),
      'address': address.trim(),
    };
    await LocalDatabase.instance
        .collection('users')
        .doc(profileId)
        .update(data);
    this.firstName = data['fname']!;
    this.lastName = data['lname']!;
    this.phoneNumber = data['phone_number']!;
    this.address = data['address']!;
    isLoaded = true;
    if (!_disposed) notifyListeners();
  }
}
