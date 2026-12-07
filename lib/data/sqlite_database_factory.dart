import 'package:sqflite_common/sqlite_api.dart';

import 'sqlite_database_factory_io.dart'
    if (dart.library.js_interop) 'sqlite_database_factory_web.dart'
    as platform;

DatabaseFactory get localDatabaseFactory => platform.localDatabaseFactory;

Future<String> getLocalDatabasePath() => platform.getLocalDatabasePath();
