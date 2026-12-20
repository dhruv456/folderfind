import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter/services.dart' show MethodChannel;

import 'catalog.dart';

class _Database extends GeneratedDatabase {
  _Database(super.executor);

  @override
  int get schemaVersion => 1;
  @override
  Iterable<TableInfo<Table, Object?>> get allTables => const [];

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (_) async {
      await customStatement('''
       CREATE TABLE entries (
         id TEXT PRIMARY KEY NOT NULL,
         parent TEXT REFERENCES entries(id) ON DELETE RESTRICT,
         name TEXT NOT NULL CHECK(length(trim(name)) > 0),
         note TEXT NOT NULL,
         icon TEXT,
         picture TEXT,
         CHECK (icon IS NOT NULL OR parent IS NOT NULL)
       )
     ''');
      await customStatement('CREATE INDEX by_parent ON entries(parent)');
      await customStatement('''
       CREATE TRIGGER folder_parent BEFORE INSERT ON entries
       WHEN NEW.parent IS NOT NULL AND NOT EXISTS
       (SELECT 1 FROM entries WHERE id=NEW.parent AND icon IS NOT NULL)
       BEGIN SELECT RAISE(ABORT,'Invalid parent folder'); END
     ''');
      await customStatement('''
       CREATE TRIGGER fixed_location BEFORE UPDATE ON entries
       WHEN OLD.parent IS NOT NEW.parent OR (OLD.icon IS NULL) != (NEW.icon IS NULL)
       BEGIN SELECT RAISE(ABORT,'Cannot move or change type'); END
     ''');
    },
  );
}

class EncryptedRepository implements CatalogRepository {
  EncryptedRepository._(this._db, this._catalog);
  final _Database _db;
  Catalog _catalog;

  static Future<EncryptedRepository> onDevice() async {
    const channel = MethodChannel('folderfind/storage');
    final config = await channel.invokeMapMethod<String, Object>('open');
    return open(File(config!['path'] as String), config['key'] as Uint8List);
  }

  static Future<EncryptedRepository> open(File file, Uint8List key) async {
    if (key.length != 32) throw StateError('Invalid storage key');
    final secret = base64Encode(key);
    final db = _Database(
      NativeDatabase.createInBackground(
        file,
        setup: (raw) {
          if (raw.select('PRAGMA cipher').isEmpty) {
            throw StateError('Encrypted SQLite unavailable');
          }
          // Base64 has no quotes. Never interpolate user input into a pragma.
          raw.execute("PRAGMA key = '$secret'");
          raw.execute('PRAGMA foreign_keys = ON');
          raw.execute('PRAGMA temp_store = MEMORY');
          raw.execute('PRAGMA secure_delete = ON');
        },
      ),
    );
    try {
      final rows = await db
          .customSelect('SELECT * FROM entries ORDER BY rowid')
          .get();
      final catalog = Catalog(
        rows.map((row) {
          final icon = row.readNullable<String>('icon');
          return Entry(
            row.read<String>('id'),
            row.readNullable<String>('parent'),
            row.read<String>('name'),
            icon: icon == null ? null : FolderIcon.values.byName(icon),
            note: row.read<String>('note'),
            picture: row.readNullable<String>('picture'),
          );
        }),
      );
      return EncryptedRepository._(db, catalog);
    } catch (_) {
      await db.close();
      rethrow;
    }
  }

  @override
  Catalog read() => _catalog;

  @override
  Future<void> write(Catalog next) async {
    final previous = _catalog.records;
    await _db.transaction(() async {
      for (final e in next.records.values) {
        if (identical(e, previous[e.id])) continue;
        await _db.customStatement(
          '''
         INSERT INTO entries(id,parent,name,note,icon,picture) VALUES(?,?,?,?,?,?)
         ON CONFLICT(id) DO UPDATE SET parent=excluded.parent,name=excluded.name,
           note=excluded.note,icon=excluded.icon,picture=excluded.picture
       ''',
          [e.id, e.parent, e.name, e.note, e.icon?.name, e.picture],
        );
      }
      for (final id in previous.keys) {
        if (!next.records.containsKey(id)) {
          await _db.customStatement('DELETE FROM entries WHERE id=?', [id]);
        }
      }
    });
    _catalog = next;
  }

  Future<void> close() => _db.close();
}
