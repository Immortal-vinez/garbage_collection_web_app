import 'dart:developer' as developer;

import 'package:garbage_collection_app/data/local_auth.dart';
import 'package:garbage_collection_app/data/local_db.dart';
import 'package:garbage_collection_app/models/user_model.dart';
import 'package:garbage_collection_app/models/waste_category_model.dart';

class AccountService {
  final LocalAuth _auth = LocalAuth.instance;
  final LocalDatabase _database = LocalDatabase.instance;

  static UserModel? currentUser;

  Stream<List<WasteCategory>> watchWasteCategories() {
    return _database
        .collection('categories')
        .orderBy('name')
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map((doc) => WasteCategory.fromFirestore(doc.data(), doc.id))
              .toList(),
        );
  }

  Stream<bool> watchAdminAccess() {
    return watchUserRole().map((role) => role == 'admin');
  }

  Stream<String> watchUserRole() {
    return _auth.authStateChanges().asyncExpand((user) {
      if (user == null) return Stream.value('customer');
      return _database
          .collection('users')
          .doc(user.uid)
          .snapshots()
          .map((doc) {
            final role = doc.data()?['role'];
            return role is String ? role : 'customer';
          });
    });
  }

  Future<UserModel?> signUp({
    required String firstName,
    required String lastName,
    required String email,
    required String password,
    required String phone,
    required String address,
    required String pickupArea,
  }) async {
    try {
      final normalizedAddress = address.trim();
      if (normalizedAddress.isEmpty) {
        throw ArgumentError('Pickup address is required.');
      }
      final normalizedPickupArea = pickupArea.trim();
      if (normalizedPickupArea.isEmpty) {
        throw ArgumentError('Pickup area is required.');
      }

      final newUser = UserModel(
        fname: firstName.trim(),
        lname: lastName.trim(),
        phoneNumber: phone.trim(),
        email: email.trim(),
        address: normalizedAddress,
        pickupArea: normalizedPickupArea,
      );
      await _auth.register(
        email: email,
        password: password,
        profile: newUser.toMap(),
      );

      currentUser = newUser;
      return currentUser;
    } catch (error, stackTrace) {
      developer.log(
        'Error registering user',
        name: 'AccountService',
        error: error,
        stackTrace: stackTrace,
      );
      rethrow;
    }
  }

  Future<UserModel?> loginUser(
    String userEmail,
    String userPassword, {
    bool rememberMe = true,
  }) async {
    try {
      final user = await _auth.signIn(
        userEmail,
        userPassword,
        rememberMe: rememberMe,
      );
      final doc = await _database.collection('users').doc(user.uid).get();

      if (!doc.exists || doc.data() == null) {
        currentUser = null;
        return null;
      }

      currentUser = UserModel.fromMap(doc.data()!);
      return currentUser;
    } catch (error, stackTrace) {
      developer.log(
        'Login error',
        name: 'AccountService',
        error: error,
        stackTrace: stackTrace,
      );
      rethrow;
    }
  }

  Future<void> logout() async {
    await _auth.signOut();
    currentUser = null;
  }

  Future<void> sendPasswordReset(String email) =>
      _auth.sendPasswordReset(email);
}
