import 'package:sqflite_common/sqlite_api.dart';
import 'package:sqflite_common_ffi_web/sqflite_ffi_web.dart';

DatabaseFactory get localDatabaseFactory => databaseFactoryFfiWeb;

Future<String> getLocalDatabasePath() async => 'garbage_collection.db';
