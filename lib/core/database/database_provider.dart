import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nodos_chain_app/core/database/app_database.dart';
import 'package:sqflite/sqflite.dart';

/// Uygulama genelinde tek örneklik [AppDatabase] nesnesini sağlar.
final databaseProvider = Provider<AppDatabase>((ref) {
  return AppDatabase.instance;
});

/// Gerçek [Database] bağlantısını (sqflite) asenkron olarak sağlar.
/// İlk erişimde veritabanı açılır; aynı bağlantı tekrar tekrar kullanılır.
final sqliteDatabaseProvider = FutureProvider<Database>((ref) async {
  final appDb = ref.watch(databaseProvider);
  return appDb.database;
});
