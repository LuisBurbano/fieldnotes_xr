import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:path_provider/path_provider.dart';
import 'package:sembast/sembast.dart';
import 'package:sembast/sembast_io.dart';   // IO (Android/iOS)
import 'package:sembast_web/sembast_web.dart';

class AppDatabase {
  AppDatabase._();
  static final AppDatabase instance = AppDatabase._();

  Database? _db;

  Future<Database> database() async {
    if (_db != null) return _db!;
    if (kIsWeb) {
      // Web: IndexedDB
      final factory = databaseFactoryWeb;
      _db = await factory.openDatabase('fieldnotes_db');
    } else {
      // Android/iOS: archivo en disco (persistente)
      final dir = await getApplicationDocumentsDirectory();
      final dbPath = '${dir.path}/fieldnotes.db';
      _db = await databaseFactoryIo.openDatabase(dbPath);
    }
    return _db!;
  }
}
