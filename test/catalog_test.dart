import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:folderfind/catalog/catalog.dart';
import 'package:folderfind/catalog/demo.dart';

class FailedRepository extends MemoryRepository {
  FailedRepository() : super(Catalog(demoEntries));
  @override
  Future<void> write(Catalog next) => throw StateError('Out of space');
}

void main() {
  late ProviderContainer container;
  late CatalogController controller;
  Catalog read() => container.read(catalogProvider);
  setUp(() {
    container = ProviderContainer(
      overrides: [
        repositoryProvider.overrideWithValue(
          MemoryRepository(Catalog(demoEntries)),
        ),
      ],
    );
    controller = container.read(catalogProvider.notifier);
  });
  tearDown(() => container.dispose());

  test('only direct children count in Bedroom', () {
    final children = read().children('bedroom');
    expect(children.where((e) => e.isFolder), hasLength(3));
    expect(children.singleWhere((e) => !e.isFolder).name, 'AC warranty');
  });
  test('finds notes and same-name records, exact document first', () async {
    await controller.save(name: 'Passport', icon: FolderIcon.folder);
    final results = read().search('  PASSport ');
    expect(results.map((e) => e.id).take(2), ['passport1', 'passport2']);
    expect(read().location(results.first.parent), 'Home office → Desk drawer');
    expect(read().location(results[1].parent), 'Bank locker');
    expect(read().search('bedside').single.id, 'ac');
    expect(read().search('WINDOW').single.id, 'brown');
    expect(read().search(' '), isEmpty);
  });
  test(
    'renaming an ancestor changes the trail without mutating descendants',
    () async {
      final previous = read().records['10th'];
      await controller.save(
        id: 'bedroom',
        name: 'Main bedroom',
        icon: FolderIcon.room,
      );
      expect(
        read().location('blue'),
        'Main bedroom → Brown Wardrobe → Upper Left Shelf → Blue File',
      );
      expect(read().records['10th'], same(previous));
    },
  );
  test(
    'batch trims names, skips blanks and keeps duplicate IDs distinct',
    () async {
      await controller.batch('box', ' Test \r\n\nTest\n  ');
      final docs = read().children('box');
      expect(docs.map((e) => e.name), ['Test', 'Test']);
      expect(docs.first.id, isNot(docs.last.id));
    },
  );
  test(
    'invalid edits and nonempty folder deletion leave records untouched',
    () async {
      final before = read();
      expect(() => controller.remove('brown'), throwsStateError);
      expect(() => controller.save(name: 'Orphan'), throwsStateError);
      expect(
        () => controller.save(name: ' ', parent: 'blue'),
        throwsArgumentError,
      );
      expect(
        () => controller.save(name: 'Moved', id: 'ac', parent: 'blue'),
        throwsStateError,
      );
      expect(() => controller.batch('ac', 'Bad'), throwsStateError);
      expect(read(), same(before));
      await controller.remove('box');
      expect(read().records.containsKey('box'), isFalse);
    },
  );
  test('a failed batch leaves no partial records', () async {
    final scope = ProviderContainer(
      overrides: [repositoryProvider.overrideWithValue(FailedRepository())],
    );
    addTearDown(scope.dispose);
    await expectLater(
      scope.read(catalogProvider.notifier).batch('box', 'A\nB'),
      throwsStateError,
    );
    expect(scope.read(catalogProvider).children('box'), isEmpty);
  });
}
