// ignore_for_file: use_super_parameters
import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:sqflite_common/sqlite_api.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'sqlite_database_factory.dart';

/// A point in time, stored as milliseconds since the Unix epoch.
class Timestamp implements Comparable<Timestamp> {
  final int millisecondsSinceEpoch;

  const Timestamp.fromMillisecondsSinceEpoch(this.millisecondsSinceEpoch);

  factory Timestamp.fromDate(DateTime date) =>
      Timestamp.fromMillisecondsSinceEpoch(date.millisecondsSinceEpoch);

  factory Timestamp.now() => Timestamp.fromDate(DateTime.now());

  DateTime toDate() =>
      DateTime.fromMillisecondsSinceEpoch(millisecondsSinceEpoch);

  @override
  int compareTo(Timestamp other) =>
      millisecondsSinceEpoch.compareTo(other.millisecondsSinceEpoch);

  @override
  bool operator ==(Object other) =>
      other is Timestamp &&
      other.millisecondsSinceEpoch == millisecondsSinceEpoch;

  @override
  int get hashCode => millisecondsSinceEpoch.hashCode;
}

/// Placeholder values that are resolved when a document is written.
class FieldValue {
  const FieldValue._();

  static FieldValue serverTimestamp() => const FieldValue._();
}

class SetOptions {
  final bool merge;
  const SetOptions({this.merge = false});
}

class LocalDatabaseException implements Exception {
  final String message;
  const LocalDatabaseException(this.message);

  @override
  String toString() => message;
}

class DocumentSnapshot<T extends Object?> {
  final String id;
  final Map<String, dynamic>? _data;

  DocumentSnapshot._(this.id, this._data);

  bool get exists => _data != null;

  T? data() => _data as T?;

  dynamic get(String field) => _data?[field];

  dynamic operator [](String field) => _data?[field];
}

class QueryDocumentSnapshot<T extends Object?> extends DocumentSnapshot<T> {
  QueryDocumentSnapshot._(String id, Map<String, dynamic> data)
    : super._(id, data);

  @override
  T data() => _data as T;
}

class QuerySnapshot<T extends Object?> {
  final List<QueryDocumentSnapshot<T>> docs;

  QuerySnapshot._(this.docs);

  int get size => docs.length;
}

class AggregateQuerySnapshot {
  final int? count;
  AggregateQuerySnapshot._(this.count);
}

class AggregateQuery {
  final Query _query;
  AggregateQuery._(this._query);

  Future<AggregateQuerySnapshot> get() async {
    final snapshot = await _query.get();
    return AggregateQuerySnapshot._(snapshot.size);
  }
}

class _Filter {
  const _Filter({required this.field, this.isEqualTo, this.whereIn});

  final String field;
  final Object? isEqualTo;
  final List<Object?>? whereIn;

  bool matches(Map<String, dynamic> data) {
    final actual = data[field];
    if (whereIn != null) {
      return whereIn!.any((value) => _equals(actual, value));
    }
    return _equals(actual, isEqualTo);
  }
}

class Query<T extends Object?> {
  final LocalDatabase _db;
  final String _collection;
  final List<_Filter> _filters;
  final List<(String, bool)> _orders;
  final int? _limit;

  Query._(
    this._db,
    this._collection, [
    this._filters = const [],
    this._orders = const [],
    this._limit,
  ]);

  Query<T> where(String field, {Object? isEqualTo, List<Object?>? whereIn}) {
    final filter = _Filter(
      field: field,
      isEqualTo: isEqualTo,
      whereIn: whereIn,
    );
    return Query._(_db, _collection, [..._filters, filter], _orders, _limit);
  }

  Query<T> orderBy(String field, {bool descending = false}) => Query._(
    _db,
    _collection,
    _filters,
    [..._orders, (field, descending)],
    _limit,
  );

  Query<T> limit(int count) =>
      Query._(_db, _collection, _filters, _orders, count);

  AggregateQuery count() => AggregateQuery._(this);

  Future<QuerySnapshot<T>> get() async {
    await _db._ensureLoaded();
    if (_db._remoteClient != null) {
      return _db._queryRemote<T>(_collection, _filters, _orders, _limit);
    }
    return _run();
  }

  Stream<QuerySnapshot<T>> snapshots() =>
      _db._watch(_collection, () async => get());

  QuerySnapshot<T> _run() {
    final entries = _db
        ._collectionData(_collection)
        .entries
        .where(
          (entry) => _filters.every((filter) => filter.matches(entry.value)),
        );
    final rows = entries.toList();

    if (_orders.isNotEmpty) {
      rows.sort((a, b) {
        for (final (field, descending) in _orders) {
          final result = _compare(a.value[field], b.value[field]);
          if (result != 0) return descending ? -result : result;
        }
        return 0;
      });
    }

    final limited = _limit == null ? rows : rows.take(_limit).toList();
    return QuerySnapshot._([
      for (final row in limited)
        QueryDocumentSnapshot._(
          row.key,
          _clone(row.value) as Map<String, dynamic>,
        ),
    ]);
  }
}

class CollectionReference<T extends Object?> extends Query<T> {
  final String id;

  CollectionReference._(LocalDatabase db, String name)
    : id = name,
      super._(db, name);

  DocumentReference<T> doc([String? documentId]) =>
      DocumentReference._(_db, _collection, documentId ?? _newId());

  Future<DocumentReference<T>> add(Map<String, dynamic> data) async {
    final reference = doc();
    await reference.set(data);
    return reference;
  }
}

class DocumentReference<T extends Object?> {
  final LocalDatabase _db;
  final String _collection;
  final String id;

  DocumentReference._(this._db, this._collection, this.id);

  Future<DocumentSnapshot<T>> get() async {
    await _db._ensureLoaded();
    if (_db._remoteClient != null) {
      final data = await _db._readRemoteDocument(_collection, id);
      return DocumentSnapshot._(id, data);
    }
    return _read();
  }

  Future<void> set(Map<String, dynamic> data, [SetOptions? options]) async {
    await _db._ensureLoaded();
    if (_db._remoteClient != null) {
      final resolved = _resolve(data) as Map<String, dynamic>;
      final current = options?.merge == true
          ? await _db._readRemoteDocument(_collection, id)
          : null;
      await _db._writeRemote(_collection, id, {...?current, ...resolved});
      return;
    }
    final documents = _db._collectionData(_collection);
    final resolved = _resolve(data) as Map<String, dynamic>;
    final value = options?.merge == true && documents[id] != null
        ? {...documents[id]!, ...resolved}
        : resolved;
    await _db._commit(_collection, id, value);
  }

  Future<void> update(Map<String, dynamic> data) async {
    await _db._ensureLoaded();
    if (_db._remoteClient != null) {
      final existing = await _db._readRemoteDocument(_collection, id);
      if (existing == null) {
        throw LocalDatabaseException('No document $id in $_collection.');
      }
      await _db._writeRemote(_collection, id, {
        ...existing,
        ..._resolve(data) as Map<String, dynamic>,
      });
      return;
    }
    final documents = _db._collectionData(_collection);
    final existing = documents[id];
    if (existing == null) {
      throw LocalDatabaseException('No document $id in $_collection.');
    }
    await _db._commit(_collection, id, {
      ...existing,
      ..._resolve(data) as Map<String, dynamic>,
    });
  }

  Future<void> delete() async {
    await _db._ensureLoaded();
    if (_db._remoteClient != null) {
      await _db._deleteRemote(_collection, id);
      return;
    }
    if (_db._collectionData(_collection).containsKey(id)) {
      await _db._commit(_collection, id, null);
    }
  }

  Stream<DocumentSnapshot<T>> snapshots() =>
      _db._watch(_collection, () async => get());

  DocumentSnapshot<T> _read() {
    final data = _db._collectionData(_collection)[id];
    return DocumentSnapshot._(
      id,
      data == null ? null : _clone(data) as Map<String, dynamic>,
    );
  }
}

/// A small on-device document database with a Firestore-shaped API.
class LocalDatabase {
  LocalDatabase._();

  static final LocalDatabase instance = LocalDatabase._();

  static const _legacyStorageKey = 'local_db_v1';

  final Map<String, Map<String, Map<String, dynamic>>> _data = {};
  final StreamController<String> _changes = StreamController.broadcast();
  Database? _sqlite;
  Future<void>? _loading;
  Future<void> _saveChain = Future.value();
  DatabaseFactory? _testFactory;
  String? _testPath;
  SupabaseClient? _remoteClient;

  bool get isRemote => _remoteClient != null;

  void configureRemoteBackend(SupabaseClient client) {
    if (_loading != null) {
      throw StateError('The database has already been initialized.');
    }
    _remoteClient = client;
  }

  Future<void> init() => _ensureLoaded();

  @visibleForTesting
  void configureForTesting({
    required DatabaseFactory factory,
    required String path,
  }) {
    if (_loading != null) {
      throw StateError('The database has already been initialized.');
    }
    _remoteClient = null;
    _testFactory = factory;
    _testPath = path;
  }

  CollectionReference<Map<String, dynamic>> collection(String name) =>
      CollectionReference<Map<String, dynamic>>._(this, name);

  Future<void> _ensureLoaded() {
    if (_remoteClient != null) {
      return _loading ??= Future<void>.value();
    }
    return _loading ??= _load();
  }

  Future<QuerySnapshot<T>> _queryRemote<T extends Object?>(
    String collection,
    List<_Filter> filters,
    List<(String, bool)> orders,
    int? limit,
  ) async {
    dynamic query = _remoteClient!
        .from('app_documents')
        .select('id,payload')
        .eq('collection', collection);
    for (final filter in filters) {
      final column = 'payload->>${filter.field}';
      if (filter.whereIn != null) {
        query = query.inFilter(
          column,
          filter.whereIn!.map(_filterValue).toList(),
        );
      } else if (filter.isEqualTo != null) {
        query = query.eq(column, _filterValue(filter.isEqualTo));
      }
    }
    for (final (field, descending) in orders) {
      query = query.order('payload->>$field', ascending: !descending);
    }
    if (limit != null) query = query.limit(limit);

    final rows = await query;
    final documents = <QueryDocumentSnapshot<T>>[];
    for (final row in rows as List) {
      final payload = _decode(row['payload']) as Map;
      final data = Map<String, dynamic>.from(payload);
      if (!filters.every((filter) => filter.matches(data))) continue;
      documents.add(QueryDocumentSnapshot._(row['id'] as String, data));
    }
    return QuerySnapshot._(documents);
  }

  Future<Map<String, dynamic>?> _readRemoteDocument(
    String collection,
    String id,
  ) async {
    final row = await _remoteClient!
        .from('app_documents')
        .select('payload')
        .eq('collection', collection)
        .eq('id', id)
        .maybeSingle();
    if (row == null) return null;
    return Map<String, dynamic>.from(_decode(row['payload']) as Map);
  }

  Future<void> _writeRemote(
    String collection,
    String id,
    Map<String, dynamic> data,
  ) async {
    final client = _remoteClient!;
    final existing = await client
        .from('app_documents')
        .select('id')
        .eq('collection', collection)
        .eq('id', id)
        .maybeSingle();
    final row = {'collection': collection, 'id': id, 'payload': _encode(data)};
    if (existing == null) {
      await client.from('app_documents').insert(row);
    } else {
      await client
          .from('app_documents')
          .update({'payload': row['payload']})
          .eq('collection', collection)
          .eq('id', id);
    }
  }

  Future<void> _deleteRemote(String collection, String id) async {
    await _remoteClient!
        .from('app_documents')
        .delete()
        .eq('collection', collection)
        .eq('id', id);
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final factory = _testFactory ?? localDatabaseFactory;
    final dbPath = _testPath ?? await getLocalDatabasePath();
    final database = await factory.openDatabase(
      dbPath,
      options: OpenDatabaseOptions(
        version: 1,
        onCreate: (db, _) async {
          await db.execute('''
            CREATE TABLE documents (
              collection TEXT NOT NULL,
              document_id TEXT NOT NULL,
              data TEXT NOT NULL,
              PRIMARY KEY (collection, document_id)
            )
          ''');
        },
      ),
    );
    _sqlite = database;

    final rows = await database.query('documents');
    for (final row in rows) {
      final collection = row['collection']! as String;
      final id = row['document_id']! as String;
      final value = _decode(jsonDecode(row['data']! as String)) as Map;
      _collectionData(collection)[id] = Map<String, dynamic>.from(value);
    }

    String? legacyRaw;
    if (rows.isEmpty) {
      legacyRaw = prefs.getString(_legacyStorageKey);
      if (legacyRaw != null) {
        final decoded = _decode(jsonDecode(legacyRaw)) as Map<String, dynamic>;
        for (final entry in decoded.entries) {
          _data[entry.key] = {
            for (final doc in (entry.value as Map<String, dynamic>).entries)
              doc.key: Map<String, dynamic>.from(doc.value as Map),
          };
        }
      }
    }

    _seedDefaults();
    if (rows.isEmpty) {
      await database.transaction((txn) async {
        for (final collection in _data.entries) {
          for (final document in collection.value.entries) {
            await txn.insert('documents', {
              'collection': collection.key,
              'document_id': document.key,
              'data': jsonEncode(_encode(document.value)),
            });
          }
        }
      });
    }
    if (legacyRaw != null && !await prefs.remove(_legacyStorageKey)) {
      throw const LocalDatabaseException(
        'Data was migrated, but the old local copy could not be removed.',
      );
    }
  }

  Map<String, Map<String, dynamic>> _collectionData(String name) =>
      _data.putIfAbsent(name, () => {});

  Future<void> _commit(
    String collection,
    String id,
    Map<String, dynamic>? value,
  ) {
    final encoded = value == null ? null : jsonEncode(_encode(value));
    final save = _saveChain.then((_) async {
      final database = _sqlite;
      if (database == null) {
        throw const LocalDatabaseException('The local database is not open.');
      }
      await database.transaction((txn) async {
        if (encoded == null) {
          await txn.delete(
            'documents',
            where: 'collection = ? AND document_id = ?',
            whereArgs: [collection, id],
          );
        } else {
          await txn.insert('documents', {
            'collection': collection,
            'document_id': id,
            'data': encoded,
          }, conflictAlgorithm: ConflictAlgorithm.replace);
        }
      });
      if (value == null) {
        _collectionData(collection).remove(id);
      } else {
        _collectionData(collection)[id] = value;
      }
      _changes.add(collection);
    });
    _saveChain = save.then<void>(
      (_) {},
      onError: (Object _, StackTrace stack) {},
    );
    return save;
  }

  Stream<S> _watch<S>(String collection, Future<S> Function() read) {
    late StreamController<S> controller;
    StreamSubscription<String>? subscription;
    StreamSubscription<List<Map<String, dynamic>>>? remoteSubscription;

    controller = StreamController<S>(
      onListen: () async {
        final client = _remoteClient;
        if (client != null) {
          remoteSubscription = client
              .from('app_documents')
              .stream(primaryKey: const ['collection', 'id'])
              .eq('collection', collection)
              .listen(
                (_) async {
                  try {
                    final next = await read();
                    if (!controller.isClosed) controller.add(next);
                  } catch (error) {
                    if (!controller.isClosed) controller.addError(error);
                  }
                },
                onError: (Object error, StackTrace stackTrace) {
                  if (!controller.isClosed) {
                    controller.addError(error, stackTrace);
                  }
                },
              );
          return;
        }
        try {
          final first = await read();
          if (controller.isClosed) return;
          controller.add(first);
        } catch (error) {
          if (!controller.isClosed) controller.addError(error);
        }
        if (controller.isClosed) return;
        subscription = _changes.stream
            .where((name) => name == collection)
            .listen((_) async {
              try {
                final next = await read();
                if (!controller.isClosed) controller.add(next);
              } catch (error) {
                if (!controller.isClosed) controller.addError(error);
              }
            });
      },
      onCancel: () async {
        await subscription?.cancel();
        await remoteSubscription?.cancel();
      },
    );

    return controller.stream;
  }

  Object? _filterValue(Object? value) {
    if (value is Timestamp) return value.millisecondsSinceEpoch.toString();
    if (value is DateTime) return value.millisecondsSinceEpoch.toString();
    return value?.toString();
  }

  void _seedDefaults() {
    final categories = _collectionData('categories');
    if (categories.isEmpty) {
      const names = [
        'Plastic',
        'Paper',
        'Glass',
        'Metal',
        'Organic',
        'E-waste',
      ];
      for (final name in names) {
        categories[name.toLowerCase()] = {'name': name};
      }
    }

    final areas = _collectionData('service_areas');
    if (areas.isEmpty) {
      areas['ndola-central'] = {
        'name': 'Ndola Central',
        'city': 'Ndola',
        'createdAt': Timestamp.now(),
        'updatedAt': Timestamp.now(),
      };
    }
  }
}

final Random _random = Random();

String _newId() {
  final time = DateTime.now().microsecondsSinceEpoch.toRadixString(36);
  final noise = _random.nextInt(0xFFFFFFFF).toRadixString(36);
  return '$time$noise';
}

bool _equals(Object? a, Object? b) => a == b;

int _compare(Object? a, Object? b) {
  if (a == null && b == null) return 0;
  if (a == null) return -1;
  if (b == null) return 1;
  if (a is num && b is num) return a.compareTo(b);
  if (a is String && b is String) return a.compareTo(b);
  if (a is Timestamp && b is Timestamp) return a.compareTo(b);
  if (a is bool && b is bool) return a == b ? 0 : (a ? 1 : -1);
  return a.toString().compareTo(b.toString());
}

Object? _clone(Object? value) {
  if (value is Map) {
    return {
      for (final entry in value.entries) '${entry.key}': _clone(entry.value),
    };
  }
  if (value is List) return [for (final item in value) _clone(item)];
  return value;
}

Object? _resolve(Object? value) {
  if (value is FieldValue) return Timestamp.now();
  if (value is DateTime) return Timestamp.fromDate(value);
  if (value is Map) {
    return {
      for (final entry in value.entries) '${entry.key}': _resolve(entry.value),
    };
  }
  if (value is List) return [for (final item in value) _resolve(item)];
  return value;
}

Object? _encode(Object? value) {
  if (value is Timestamp) return {'__ts': value.millisecondsSinceEpoch};
  if (value is Map) {
    return {
      for (final entry in value.entries) '${entry.key}': _encode(entry.value),
    };
  }
  if (value is List) return [for (final item in value) _encode(item)];
  return value;
}

Object? _decode(Object? value) {
  if (value is Map) {
    if (value.length == 1 && value['__ts'] is int) {
      return Timestamp.fromMillisecondsSinceEpoch(value['__ts'] as int);
    }
    return {
      for (final entry in value.entries) '${entry.key}': _decode(entry.value),
    };
  }
  if (value is List) return [for (final item in value) _decode(item)];
  return value;
}
