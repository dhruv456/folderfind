import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:folderfind/catalog/catalog.dart';
import 'package:folderfind/catalog/demo.dart';
import 'package:folderfind/main.dart';
import 'package:folderfind/ui/widgets.dart';

Future<void> launch(WidgetTester t, {bool empty = false}) async {
  t.view.physicalSize = const Size(360, 760);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.resetPhysicalSize);
  addTearDown(t.view.resetDevicePixelRatio);
  await t.pumpWidget(
    ProviderScope(
      overrides: [
        repositoryProvider.overrideWithValue(
          MemoryRepository(Catalog(empty ? [] : demoEntries)),
        ),
      ],
      child: const FolderFind(),
    ),
  );
  await t.pumpAndSettle();
}

Future<void> tap(WidgetTester t, String text) async {
  final target = find.text(text).last;
  await t.ensureVisible(target);
  await t.pumpAndSettle();
  await t.tap(target);
  await t.pumpAndSettle();
}

void main() {
  testWidgets('Bedroom shows both wardrobes and a loose document', (t) async {
    await launch(t);
    await tap(t, 'Bedroom');
    expect(find.text('Brown Wardrobe'), findsOneWidget);
    expect(find.text('Documents (1)'), findsOneWidget);
    await tap(t, 'AC warranty');
    expect(find.text('Where to find it'), findsOneWidget);
    expect(find.text('Bedroom'), findsOneWidget);
    expect(find.text('Brown Wardrobe'), findsNothing);
  });
  testWidgets('search, inspect a trail photo and locate the paper', (t) async {
    await launch(t);
    await tap(t, 'Search folders & documents');
    await t.enterText(find.byType(TextField), '10TH');
    await t.pumpAndSettle();
    await tap(t, 'Meera’s 10th Marksheet');
    expect(find.text('Upper Left Shelf'), findsOneWidget);
    await t.tap(find.byType(Picture).first);
    await t.pumpAndSettle();
    expect(find.byType(InteractiveViewer), findsOneWidget);
    await t.binding.handlePopRoute();
    await t.pumpAndSettle();
    await tap(t, 'View folder contents');
    expect(
      t
          .widgetList<RecordRow>(find.byType(RecordRow))
          .singleWhere((e) => e.selected)
          .entry
          .id,
      '10th',
    );
  });
  testWidgets('create a folder and add multiple papers', (t) async {
    await launch(t, empty: true);
    await tap(t, 'Add folder');
    await t.enterText(find.byType(TextField).first, 'Receipts');
    await t.pumpAndSettle();
    await tap(t, 'Save folder');
    await tap(t, 'Continue');
    await tap(t, 'Receipts');
    await tap(t, 'Add');
    await tap(t, 'Add multiple documents');
    await t.enterText(find.byType(TextField), 'Laptop\n\nMonitor');
    await t.pumpAndSettle();
    await tap(t, 'Save 2 documents');
    expect(find.text('Laptop'), findsOneWidget);
    expect(find.text('Monitor'), findsOneWidget);
  });

  testWidgets('edit and delete only one of two same-name documents', (t) async {
    await launch(t);
    await tap(t, 'Search folders & documents');
    await t.enterText(find.byType(TextField), 'PASS');
    await t.pumpAndSettle();
    expect(find.text('Passport'), findsNWidgets(2));
    await tap(t, 'Passport');
    await t.tap(find.byTooltip('Edit document'));
    await t.pumpAndSettle();
    await t.enterText(find.byType(TextField).first, 'Passport copy');
    await t.pumpAndSettle();
    await tap(t, 'Save changes');
    expect(find.text('Passport copy'), findsOneWidget);
    await t.tap(find.byTooltip('Delete document'));
    await t.pumpAndSettle();
    await tap(t, 'Cancel');
    expect(find.text('Passport copy'), findsOneWidget);
    await t.tap(find.byTooltip('Delete document'));
    await t.pumpAndSettle();
    await tap(t, 'Delete');
    expect(find.text('Passport'), findsOneWidget);
    expect(find.text('Home office → Desk drawer'), findsOneWidget);
  });

  testWidgets('no matches can be cleared without leaving search', (t) async {
    await launch(t);
    await tap(t, 'Search folders & documents');
    await t.enterText(find.byType(TextField), 'Bicycle');
    await t.pumpAndSettle();
    expect(find.text('No matches'), findsOneWidget);
    await tap(t, 'Clear search');
    expect(find.text('No matches'), findsNothing);
    expect(find.text('Passport'), findsOneWidget);
  });
}
