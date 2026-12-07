import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:garbage_collection_app/data/local_db.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class LocalUser {
  final String uid;
  final String? email;

  const LocalUser({required this.uid, this.email});
}

class LocalAuthException implements Exception {
  final String message;
  const LocalAuthException(this.message);

  @override
  String toString() => message;
}

/// Email and password accounts stored on this device.
///
/// Passwords are stored as salted, iterated SHA-256 hashes in a separate
/// collection. The first account created on a fresh install becomes the admin.
class LocalAuth {
  LocalAuth._();

  static final LocalAuth instance = LocalAuth._();

  static const _sessionKey = 'local_auth_uid';
  static const _credentials = 'auth_credentials';
  static const _hashRounds = 5000;
  static const minPasswordLength = 6;

  final LocalDatabase _db = LocalDatabase.instance;
  final StreamController<LocalUser?> _changes = StreamController.broadcast();
  Future<void>? _initializing;
  LocalUser? _current;
  bool _isPasswordRecovery = false;
  StreamSubscription<AuthState>? _remoteAuthSubscription;

  LocalUser? get currentUser => _current;
  bool get isPasswordRecovery => _isPasswordRecovery;

  Future<void> init() => _initializing ??= _restoreSession();

  Future<void> _restoreSession() async {
    if (_db.isRemote) {
      final auth = Supabase.instance.client.auth;
      _current = _fromSupabaseUser(auth.currentUser);
      _remoteAuthSubscription ??= auth.onAuthStateChange.listen((event) {
        _isPasswordRecovery = event.event == AuthChangeEvent.passwordRecovery;
        _current = _fromSupabaseUser(event.session?.user);
        _changes.add(_current);
      });
      return;
    }

    await _db.init();
    final prefs = await SharedPreferences.getInstance();
    final uid = prefs.getString(_sessionKey);
    if (uid == null) return;

    final profile = await _db.collection('users').doc(uid).get();
    if (!profile.exists) {
      if (!await prefs.remove(_sessionKey)) {
        throw const LocalAuthException('Could not clear the sign-in session.');
      }
      return;
    }
    _current = LocalUser(uid: uid, email: profile.get('email') as String?);
  }

  Stream<LocalUser?> authStateChanges() {
    late StreamController<LocalUser?> controller;
    StreamSubscription<LocalUser?>? subscription;

    controller = StreamController<LocalUser?>(
      onListen: () async {
        await init();
        if (controller.isClosed) return;
        controller.add(_current);
        subscription = _changes.stream.listen(controller.add);
      },
      onCancel: () => subscription?.cancel(),
    );

    return controller.stream;
  }

  Future<LocalUser> register({
    required String email,
    required String password,
    Map<String, dynamic> profile = const {},
  }) async {
    await init();
    final normalized = _normalizeEmail(email);
    _validateEmail(normalized);
    if (password.length < minPasswordLength) {
      throw const LocalAuthException(
        'Password must be at least $minPasswordLength characters.',
      );
    }

    if (_db.isRemote) {
      final response = await Supabase.instance.client.auth.signUp(
        email: normalized,
        password: password,
        data: {...profile, 'role': 'customer'},
      );
      final user = response.user;
      if (user == null) {
        throw const LocalAuthException(
          'Account creation did not return a user.',
        );
      }
      final localUser = LocalUser(uid: user.id, email: user.email);
      if (response.session != null) {
        _current = localUser;
        _changes.add(localUser);
      }
      return localUser;
    }

    if (await _findUserId(normalized) != null) {
      throw const LocalAuthException(
        'An account with this email already exists.',
      );
    }

    final users = _db.collection('users');
    final isFirstAccount = (await users.limit(1).get()).docs.isEmpty;
    final reference = users.doc();

    await reference.set({
      ...profile,
      'email': normalized,
      'role': isFirstAccount ? 'admin' : 'customer',
      'createdAt': FieldValue.serverTimestamp(),
    });
    await _storePassword(reference.id, password);
    return _startSession(reference.id, normalized);
  }

  Future<LocalUser> signIn(
    String email,
    String password, {
    bool rememberMe = true,
  }) async {
    await init();
    final normalized = _normalizeEmail(email);
    if (_db.isRemote) {
      final response = await Supabase.instance.client.auth.signInWithPassword(
        email: normalized,
        password: password,
      );
      final user = response.user;
      if (user == null) {
        throw const LocalAuthException('Incorrect email or password.');
      }
      final localUser = LocalUser(uid: user.id, email: user.email);
      _current = localUser;
      _changes.add(localUser);
      return localUser;
    }

    final uid = await _findUserId(normalized);
    final credential = uid == null
        ? null
        : await _db.collection(_credentials).doc(uid).get();

    if (uid == null ||
        credential == null ||
        !credential.exists ||
        !_matches(password, credential.data()!)) {
      throw const LocalAuthException('Incorrect email or password.');
    }
    return _startSession(uid, normalized, rememberMe: rememberMe);
  }

  /// Creates the account as an admin, or restores admin role and password if
  /// it already exists. Intended for development builds only.
  Future<void> ensureAdmin(String email, String password) async {
    await init();
    if (_db.isRemote) {
      throw StateError(
        'Create the first administrator through the Supabase SQL editor.',
      );
    }
    final normalized = _normalizeEmail(email);
    _validateEmail(normalized);

    final existing = await _findUserId(normalized);
    if (existing != null) {
      await _db.collection('users').doc(existing).update({'role': 'admin'});
      await _storePassword(existing, password);
      return;
    }

    final reference = _db.collection('users').doc();
    await reference.set({
      'email': normalized,
      'role': 'admin',
      'fname': 'Admin',
      'lname': '',
      'createdAt': FieldValue.serverTimestamp(),
    });
    await _storePassword(reference.id, password);
  }

  Future<void> signOut() async {
    await init();
    if (_db.isRemote) {
      await Supabase.instance.client.auth.signOut();
      _current = null;
      _changes.add(null);
      return;
    }
    final prefs = await SharedPreferences.getInstance();
    if (!await prefs.remove(_sessionKey)) {
      throw const LocalAuthException('Could not clear the sign-in session.');
    }
    _current = null;
    _changes.add(null);
  }

  Future<void> resetPassword(String uid, String newPassword) async {
    await init();
    if (_db.isRemote) {
      throw const LocalAuthException(
        'Passwords must be reset through an email recovery link.',
      );
    }
    if (newPassword.length < minPasswordLength) {
      throw const LocalAuthException(
        'Password must be at least $minPasswordLength characters.',
      );
    }
    await _storePassword(uid, newPassword);
  }

  Future<void> sendPasswordReset(String email) async {
    await init();
    if (!_db.isRemote) {
      throw const LocalAuthException(
        'Email password recovery is only available with the Supabase backend.',
      );
    }
    await Supabase.instance.client.auth.resetPasswordForEmail(
      _normalizeEmail(email),
    );
  }

  Future<void> updateCurrentPassword(String newPassword) async {
    await init();
    if (newPassword.length < minPasswordLength) {
      throw const LocalAuthException(
        'Password must be at least $minPasswordLength characters.',
      );
    }
    if (!_db.isRemote || currentUser == null) {
      throw const LocalAuthException('No signed-in account is available.');
    }
    await Supabase.instance.client.auth.updateUser(
      UserAttributes(password: newPassword),
    );
    _isPasswordRecovery = false;
    _changes.add(_current);
  }

  Future<LocalUser> _startSession(
    String uid,
    String email, {
    bool rememberMe = true,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    if (rememberMe) {
      if (!await prefs.setString(_sessionKey, uid)) {
        throw const LocalAuthException('Could not save your sign-in session.');
      }
    } else {
      if (!await prefs.remove(_sessionKey)) {
        throw const LocalAuthException(
          'Could not update your sign-in session.',
        );
      }
    }
    final user = LocalUser(uid: uid, email: email);
    _current = user;
    _changes.add(user);
    return user;
  }

  Future<String?> _findUserId(String email) async {
    final result = await _db
        .collection('users')
        .where('email', isEqualTo: email)
        .limit(1)
        .get();
    return result.docs.isEmpty ? null : result.docs.first.id;
  }

  LocalUser? _fromSupabaseUser(User? user) {
    if (user == null) return null;
    return LocalUser(uid: user.id, email: user.email);
  }

  Future<void> _storePassword(String uid, String password) async {
    final salt = _randomSalt();
    await _db.collection(_credentials).doc(uid).set({
      'salt': salt,
      'hash': _hash(password, salt),
    });
  }

  bool _matches(String password, Map<String, dynamic> credential) {
    final salt = credential['salt'] as String?;
    final expected = credential['hash'] as String?;
    if (salt == null || expected == null) return false;
    final actual = _hash(password, salt);
    if (actual.length != expected.length) return false;
    var diff = 0;
    for (var i = 0; i < actual.length; i++) {
      diff |= actual.codeUnitAt(i) ^ expected.codeUnitAt(i);
    }
    return diff == 0;
  }

  String _hash(String password, String salt) {
    var digest = sha256.convert(utf8.encode('$salt:$password')).bytes;
    for (var i = 0; i < _hashRounds; i++) {
      digest = sha256.convert([...digest, ...utf8.encode(salt)]).bytes;
    }
    return base64Url.encode(digest);
  }

  String _randomSalt() {
    final random = Random.secure();
    return base64Url.encode(List<int>.generate(16, (_) => random.nextInt(256)));
  }

  String _normalizeEmail(String email) => email.trim().toLowerCase();

  void _validateEmail(String email) {
    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email)) {
      throw const LocalAuthException('Enter a valid email address.');
    }
  }
}
