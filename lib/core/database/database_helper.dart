import 'dart:io';
import 'package:path/path.dart';
import 'package:path_provider/path_provider.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._init();
  static Database? _database;

  DatabaseHelper._init();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB('klk_production.db');
    return _database!;
  }

  Future<Database> _initDB(String fileName) async {
    if (Platform.isWindows || Platform.isLinux || Platform.isMacOS) {
      sqfliteFfiInit();
      databaseFactory = databaseFactoryFfi;
    }

    final docsDir = await getApplicationDocumentsDirectory();
    final dbFolder = Directory(join(docsDir.path, 'KLK_Production_DB'));
    if (!await dbFolder.exists()) {
      await dbFolder.create(recursive: true);
    }

    final path = join(dbFolder.path, fileName);

    return await openDatabase(
      path,
      version: 2,
      onCreate: _createDB,
      onOpen: (db) async {
        final cols = await db.rawQuery('PRAGMA table_info(yarn_transactions)');
        final hasColor = cols.any((c) => c['name'] == 'color');
        if (!hasColor) {
          await db.execute(
              "ALTER TABLE yarn_transactions ADD COLUMN color TEXT NOT NULL DEFAULT ''");
        }
      },
    );
  }

  Future<void> _createDB(Database db, int version) async {
    await db.execute('''
      CREATE TABLE productions (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        date TEXT NOT NULL,
        model_code TEXT NOT NULL,
        quantity INTEGER NOT NULL,
        minutes REAL NOT NULL,
        minute_price REAL NOT NULL,
        yarn_kg REAL NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE payments (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        date TEXT NOT NULL,
        payment_type TEXT NOT NULL,
        description TEXT,
        amount REAL NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE yarn_transactions (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        date TEXT NOT NULL,
        type TEXT NOT NULL,
        color TEXT NOT NULL DEFAULT '',
        kg REAL NOT NULL
      )
    ''');
  }

  // Tüm yedek, PDF ve Excel çıktıları için ortak hedef klasör:
  // Desktop\KLK-FASON\Maçol-Triko\[subFolder]
  static Future<Directory> getTargetExportDir({String? subFolder}) async {
    final userProfile = Platform.environment['USERPROFILE'];
    String baseDesktop;

    if (userProfile != null) {
      final standardDesktop = Directory(join(userProfile, 'Desktop'));
      final oneDriveDesktop =
      Directory(join(userProfile, 'OneDrive', 'Desktop'));

      if (await standardDesktop.exists()) {
        baseDesktop = standardDesktop.path;
      } else if (await oneDriveDesktop.exists()) {
        baseDesktop = oneDriveDesktop.path;
      } else {
        baseDesktop = (await getApplicationDocumentsDirectory()).path;
      }
    } else {
      baseDesktop = (await getApplicationDocumentsDirectory()).path;
    }

    final targetPath = subFolder != null
        ? join(baseDesktop, 'KLK-FASON', 'Maçol-Triko', subFolder)
        : join(baseDesktop, 'KLK-FASON', 'Maçol-Triko');

    final dir = Directory(targetPath);
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    return dir;
  }

  // Manuel Yedekleme (Butona basıldığında çalışır)
  Future<String> backupDatabase() async {
    final db = await database;
    final currentPath = db.path;
    final backupDir = await getTargetExportDir(subFolder: 'Yedekler');

    final timestamp = DateTime.now()
        .toIso8601String()
        .replaceAll(':', '-')
        .split('.')
        .first;
    final backupPath = join(backupDir.path, 'klk_manuel_yedek_$timestamp.db');
    await File(currentPath).copy(backupPath);
    return backupPath;
  }

  // Aylık Otomatik Yedekleme (Uygulama açılışında o ayın yedeği yoksa alır)
  Future<String?> checkAndRunMonthlyAutoBackup() async {
    final db = await database;
    final currentPath = db.path;
    final backupDir = await getTargetExportDir(subFolder: 'Yedekler');

    final now = DateTime.now();
    final monthStr = now.month.toString().padLeft(2, '0');
    final monthlyFileName = 'klk_otomatik_yedek_${now.year}_$monthStr.db';
    final monthlyFile = File(join(backupDir.path, monthlyFileName));

    if (await monthlyFile.exists()) {
      return null;
    }

    await File(currentPath).copy(monthlyFile.path);
    return monthlyFile.path;
  }
}