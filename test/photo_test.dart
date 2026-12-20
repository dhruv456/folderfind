import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:folderfind/catalog/catalog.dart';
import 'package:folderfind/catalog/photos.dart';
import 'package:folderfind/main.dart';
import 'package:folderfind/ui/widgets.dart';
import 'package:material_ui/material_ui.dart';

class FakeCamera extends Camera {
  bool denied = false;
  int attempts = 0, settingsOpened = 0;
  String? result;

  @override
  Future<bool> allowed() async => !denied;
  @override
  Future<void> settings() async => settingsOpened++;
  @override
  Future<String?> capture() async {
    attempts++;
    if (denied) throw CameraDenied();
    return result;
  }
}

class FakePhotos extends PhotoStore {
  final deleted = <String>[];
  final reads = <(String, bool)>[];
  @override
  Future<void> delete(String reference) async => deleted.add(reference);

  @override
  Future<Uint8List?> read(String reference, {required bool thumbnail}) async {
    reads.add((reference, thumbnail));
    if (reference == 'photo:v1:missing') throw Exception();
    return base64Decode(
      'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNk+A8AAQUBAScY42YAAAAASUVORK5CYII=',
    );
  }
}

Future<void> tap(WidgetTester tester, String text) async {
  final target = find.text(text).last;
  await tester.ensureVisible(target);
  await tester.pumpAndSettle();
  await tester.tap(target);
  await tester.pumpAndSettle();
}

void main() {
  const original = 'photo:v1:original', draft = 'photo:v1:draft';
  late FakeCamera camera;
  late FakePhotos photos;
  late MemoryRepository repository;

  Future<void> launch(WidgetTester tester, {String? picture}) async {
    camera = FakeCamera();
    photos = FakePhotos();
    repository = MemoryRepository(
      Catalog([
        const Entry('room', null, 'Room', icon: FolderIcon.room),
        Entry('doc', 'room', 'Warranty', picture: picture),
      ]),
    );
    tester.view.physicalSize = const Size(360, 760);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          repositoryProvider.overrideWithValue(repository),
          photoStoreProvider.overrideWithValue(photos),
          cameraProvider.overrideWithValue(camera),
        ],
        child: const FolderFind(),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> editDocument(WidgetTester tester) async {
    await tap(tester, 'Room');
    await tap(tester, 'Warranty');
    await tester.tap(find.byTooltip('Edit document'));
    await tester.pumpAndSettle();
  }

  testWidgets('choose a wardrobe illustration without opening the camera', (
    t,
  ) async {
    await launch(t);
    camera.denied = true;
    await tap(t, 'Add folder');
    await t.enterText(find.byType(TextField).first, 'Left wardrobe');
    await tap(t, 'Add image (optional)');
    expect(find.text('Bedroom'), findsOneWidget);
    expect(find.text('White wardrobe'), findsOneWidget);
    expect(find.text('Green wardrobe'), findsOneWidget);
    expect(find.text('Paper'), findsNothing);
    await tap(t, 'Brown wardrobe');
    await tap(t, 'Change image');
    expect(find.byIcon(Icons.check_circle), findsOneWidget);
    await tap(t, 'Cancel');
    await tap(t, 'Save folder');
    expect(repository.read().search('Left wardrobe').single.picture, 'wood');
    expect(camera.attempts, 0);
    expect(photos.reads, isEmpty);
    expect(photos.deleted, isEmpty);
  });

  testWidgets('a document can replace a photo with paper only on Save', (
    t,
  ) async {
    await launch(t, picture: original);
    await editDocument(t);
    await tap(t, 'Change image');
    expect(find.text('Bedroom'), findsNothing);
    await tap(t, 'Paper');
    expect(repository.read().records['doc']!.picture, original);
    expect(photos.deleted, isEmpty);
    await tap(t, 'Save changes');
    expect(repository.read().records['doc']!.picture, 'paper');
    expect(camera.attempts, 0);
  });

  testWidgets(
    'switching to an illustration discards only the unsaved capture',
    (t) async {
      await launch(t, picture: original);
      await editDocument(t);
      camera.result = draft;
      await tap(t, 'Change image');
      await tap(t, 'Take photo');
      await tap(t, 'Change image');
      await tap(t, 'Paper');
      await t.binding.handlePopRoute();
      await t.pumpAndSettle();
      expect(repository.read().records['doc']!.picture, original);
      expect(photos.deleted, [draft]);
      expect(camera.attempts, 1);
    },
  );

  testWidgets('denial offers settings and preserves name-only entry', (
    t,
  ) async {
    await launch(t);
    camera.denied = true;
    await tap(t, 'Add folder');
    await t.enterText(find.byType(TextField).first, 'Shelf');
    expect(camera.attempts, 0);
    await tap(t, 'Add image (optional)');
    await tap(t, 'Take photo');
    await tap(t, 'Open settings');
    expect(camera.settingsOpened, 1);
    await tap(t, 'Add image (optional)');
    await tap(t, 'Take photo');
    await tap(t, 'Continue without camera');
    await tap(t, 'Save folder');
    expect(repository.read().search('Shelf').single.picture, isNull);
  });

  testWidgets('cancelled retake and editor Back protect the saved image', (
    t,
  ) async {
    await launch(t, picture: original);
    await editDocument(t);
    camera.result = draft;
    await tap(t, 'Change image');
    await tap(t, 'Take photo');
    camera.result = null;
    await tap(t, 'Change image');
    await tap(t, 'Take photo');
    expect(photos.deleted, isEmpty);
    expect(t.widget<Picture>(find.byType(Picture)).entry.picture, draft);
    await t.binding.handlePopRoute();
    await t.pumpAndSettle();
    expect(photos.deleted, [draft]);
    expect(repository.read().records['doc']!.picture, original);
  });

  testWidgets('photo removal is confirmed and only committed on Save', (
    t,
  ) async {
    await launch(t, picture: original);
    await editDocument(t);
    await tap(t, 'Change image');
    await tap(t, 'Remove image');
    await tap(t, 'Cancel');
    await tap(t, 'Change image');
    await tap(t, 'Remove image');
    await tap(t, 'Remove image');
    expect(repository.read().records['doc']!.picture, original);
    await tap(t, 'Save changes');
    expect(repository.read().records['doc']!.picture, isNull);
    expect(camera.attempts, 0);
  });

  testWidgets('saved capture uses thumbnails until the viewer opens', (
    t,
  ) async {
    await launch(t);
    await editDocument(t);
    camera.result = draft;
    await tap(t, 'Add image (optional)');
    await tap(t, 'Take photo');
    await tap(t, 'Save changes');
    expect(repository.read().records['doc']!.picture, draft);
    expect(photos.deleted, isEmpty);
    expect(photos.reads, isNotEmpty);
    expect(photos.reads, everyElement((draft, true)));
    await t.tap(find.byType(Picture).first);
    await t.pumpAndSettle();
    expect(photos.reads.last, (draft, false));
    expect(find.byType(InteractiveViewer), findsOneWidget);
  });

  testWidgets('missing private image falls back to an icon', (t) async {
    await launch(t, picture: 'photo:v1:missing');
    await tap(t, 'Room');
    await tap(t, 'Warranty');
    expect(find.byIcon(Icons.description_outlined), findsOneWidget);
    expect(find.text('Where to find it'), findsOneWidget);
  });
}
