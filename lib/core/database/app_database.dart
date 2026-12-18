import 'package:path/path.dart';
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';

/// NODOS uygulamasının SQLite veritabanı yardımcı sınıfı.
///
/// Tekrar kullanılabilir tek bir [Database] nesnesi sunar ve tüm tablo
/// oluşturma / sürüm yönetimini merkezileştirir.
class AppDatabase {
  AppDatabase._();

  /// Uygulama genelinde paylaşılan tek örnek.
  static final AppDatabase instance = AppDatabase._();

  static const String _dbName = 'nodos_chain.db';
  static const int _version = 1;

  Database? _db;
  Future<Database>? _opening;

  /// Veritabanını açar (yoksa oluşturur) ve aynı bağlantıyı döndürür.
  /// Eşzamanlı ilk çağrılarda çift açılmayı önler.
  Future<Database> get database async {
    if (_db != null && _db!.isOpen) return _db!;
    _opening ??= _initDb();
    try {
      _db = await _opening!;
      return _db!;
    } finally {
      _opening = null;
    }
  }

  Future<Database> _initDb() async {
    final documentsDir = await getApplicationDocumentsDirectory();
    final dbPath = join(documentsDir.path, _dbName);

    return openDatabase(
      dbPath,
      version: _version,
      onConfigure: (db) async {
        // FOREIGN KEY ve ON DELETE CASCADE kurallarının çalışması için zorunludur.
        await db.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    // Alışkanlıklar tablosu
    await db.execute('''
      CREATE TABLE habits (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        category TEXT NOT NULL,
        icon_code INTEGER NOT NULL,
        color INTEGER NOT NULL,
        target_days INTEGER NOT NULL DEFAULT 30,
        created_date TEXT NOT NULL,
        is_active INTEGER NOT NULL DEFAULT 1
      )
    ''');

    // Alışkanlık tamamlama geçmişi tablosu
    // date alanı 'YYYY-MM-DD' biçiminde saklanır (UNIQUE kısıtlaması ve sorgular için).
    await db.execute('''
      CREATE TABLE habit_completions (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        habit_id INTEGER NOT NULL,
        date TEXT NOT NULL,
        completed INTEGER NOT NULL DEFAULT 1,
        created_at TEXT NOT NULL DEFAULT (datetime('now')),
        FOREIGN KEY (habit_id) REFERENCES habits(id) ON DELETE CASCADE,
        UNIQUE(habit_id, date)
      )
    ''');

    await db.execute('''
      CREATE INDEX idx_habit_completions_habit_id
      ON habit_completions(habit_id)
    ''');

    await db.execute('''
      CREATE INDEX idx_habit_completions_date
      ON habit_completions(date)
    ''');
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    // Gelecekteki sürüm geçişleri burada tanımlanacak.
  }

  /// Veritabanını kapatır (test / dispose için).
  Future<void> close() async {
    if (_db != null) {
      await _db!.close();
      _db = null;
    }
  }
}
