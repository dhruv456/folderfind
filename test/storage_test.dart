import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:folderfind/catalog/catalog.dart';
import 'package:folderfind/catalog/storage.dart';
import 'package:folderfind/catalog/photos.dart';

class TestPhotos extends PhotoStore {
  final staged = <String>{};
  bool deletionBlocked = false;

  @override
  Future<void> verify(String reference) async {
    if (!staged.contains(reference)) throw const FileSystemException();
  }

  @override
  Future<void> delete(String reference) async {
    if (deletionBlocked) throw const FileSystemException();
    staged.remove(reference);
  }

  @override
  Future<void> prune(Set<String> keep) async => staged.retainAll(keep);
}

void main() {
  late Directory dir;
  late File file;
  late TestPhotos photos;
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
  Future<EncryptedRepository> open([Uint8List? secret]) =>
      EncryptedRepository.open(file, secret ?? key, photos: photos);
  setUp(() async {
    photos = TestPhotos();
    dir = await Directory.systemTemp.createTemp('folderfind-test');
    file = File('${dir.path}/catalog.db');
  });
  tearDown(() async => dir.delete(recursive: true));

  test('reopening encrypted storage preserves edits, pictures, notes and deletions', () async {
    var db = await open();
    expect(db.read().records, isEmpty);
    await db.write(Catalog([root, document]));
    await db.close();
    final bytes = await file.readAsBytes();
    expect(latin1.decode(bytes), isNot(contains('SQLite format 3')));
    expect(latin1.decode(bytes), isNot(contains(document.name)));
    db = await open();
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
    db = await open();
    expect(db.read().records.values.single.name, 'Other drawer');
    await db.close();
  });

  test('wrong key fails without replacing existing data', () async {
    var db = await open();
    await db.write(Catalog([root]));
    await db.close();
    await expectLater(open(Uint8List(32)), throwsA(anything));
    db = await open();
    expect(db.read().records.values.single.name, root.name);
    await db.close();
  });

  test('invalid batch rolls back and parent deletion is restricted', () async {
    var db = await open();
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
    db = await open();
    expect(db.read().records.keys, ['folder', 'doc']);
    await db.close();
  });

  const first = 'photo:v1:first', second = 'photo:v1:second';
  const old = Entry('doc', 'folder', 'Paper', picture: first);
  const replacement = Entry('doc', 'folder', 'Paper', picture: second);

  test(
    'replacement requires a complete pair and a successful database commit',
    () async {
      var db = await open();
      photos.staged.add(first);
      await db.write(Catalog([root, old]));
      await expectLater(
        db.write(Catalog([root, replacement])),
        throwsA(isA<FileSystemException>()),
      );
      expect(db.read().records['doc']!.picture, first);
      photos.staged.add(second);
      await expectLater(
        db.write(
          Catalog([
            root,
            replacement,
            const Entry('bad', 'doc', 'Invalid child'),
          ]),
        ),
        throwsA(anything),
      );
      expect(photos.staged, {first, second});
      await db.close();
      await expectLater(open(Uint8List(32)), throwsA(anything));
      expect(photos.staged, {first, second});
      db = await open();
      expect(photos.staged, {first});
      expect(db.read().records['doc']!.picture, first);
      expect(db.read().records['folder']!.picture, 'wood');
      await db.close();
    },
  );

  test(
    'replacement, removal and deletion clean only unreferenced photos',
    () async {
      final db = await open();
      const other = Entry('other', 'folder', 'Paper', picture: first);
      photos.staged.addAll([first, second]);
      await db.write(Catalog([root, old, other]));
      await db.write(Catalog([root, replacement, other]));
      expect(photos.staged, {first, second});
      await db.write(Catalog([root, document, other]));
      expect(photos.staged, {first});
      await db.write(Catalog([root, document]));
      expect(photos.staged, isEmpty);
      await db.close();
    },
  );

  test('restart retries cleanup if interrupted after the commit', () async {
    var db = await open();
    photos.staged.addAll([first, second]);
    await db.write(Catalog([root, old]));
    photos.deletionBlocked = true;
    await db.write(Catalog([root, replacement]));
    expect(photos.staged, {first, second});
    await db.close();
    db = await open();
    expect(db.read().records['doc']!.picture, second);
    expect(photos.staged, {second});
    await db.close();
  });
}
