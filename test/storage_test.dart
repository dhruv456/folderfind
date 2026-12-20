import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:folderfind/catalog/catalog.dart';
import 'package:folderfind/catalog/storage.dart';

void main() {
  late Directory dir;
  late File file;
  final key = Uint8List.fromList(List.generate(32, (i) => i));
  const root = Entry(
    'folder',
    null,
    'Important records',
    icon: FolderIcon.wardrobe,
    picture: 'wood',
  );
  const document = Entry(
    'doc',
    'folder',
    'Private warranty 982136',
    note: 'Desk drawer',
  );
  setUp(() async {
    dir = await Directory.systemTemp.createTemp('folderfind-test');
    file = File('${dir.path}/catalog.db');
  });
  tearDown(() async => dir.delete(recursive: true));

  test('reopening encrypted storage preserves edits, pictures, notes and deletions', () async {
    var db = await EncryptedRepository.open(file, key);
    expect(db.read().records, isEmpty);
    await db.write(Catalog([root, document]));
    await db.close();
    final bytes = await file.readAsBytes();
    expect(latin1.decode(bytes), isNot(contains('SQLite format 3')));
    expect(latin1.decode(bytes), isNot(contains(document.name)));
    db = await EncryptedRepository.open(file, key);
    expect(db.read().records['folder']!.picture, 'wood');
    expect(db.read().records['doc']!.note, 'Desk drawer');
    expect(
      db.read().location('doc'),
      'Important records → Private warranty 982136',
    );
    await db.write(
      Catalog([
        const Entry('folder', null, 'Other drawer', icon: FolderIcon.drawer),
      ]),
    );
    await db.close();
    db = await EncryptedRepository.open(file, key);
    expect(db.read().records.values.single.name, 'Other drawer');
    await db.close();
  });

  test('wrong key fails without replacing existing data', () async {
    var db = await EncryptedRepository.open(file, key);
    await db.write(Catalog([root]));
    await db.close();
    await expectLater(
      EncryptedRepository.open(file, Uint8List(32)),
      throwsA(anything),
    );
    db = await EncryptedRepository.open(file, key);
    expect(db.read().records.values.single.name, root.name);
    await db.close();
  });

  test('invalid batch rolls back and parent deletion is restricted', () async {
    var db = await EncryptedRepository.open(file, key);
    await db.write(Catalog([root, document]));
    await expectLater(db.write(Catalog([document])), throwsA(anything));
    await expectLater(
      db.write(
        Catalog([
          root,
          document,
          const Entry('ok', 'folder', 'One'),
          const Entry('bad', 'doc', 'Two'),
        ]),
      ),
      throwsA(anything),
    );
    expect(db.read().records.keys, ['folder', 'doc']);
    await db.close();
    db = await EncryptedRepository.open(file, key);
    expect(db.read().records.keys, ['folder', 'doc']);
    await db.close();
  });
}
