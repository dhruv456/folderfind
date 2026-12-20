import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:folderfind/catalog/catalog.dart';
import 'package:folderfind/main.dart';
import 'package:folderfind/ui/widgets.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('first frame shows progress until the catalog is ready', (
    t,
  ) async {
    final opening = Completer<CatalogRepository>();
    await t.pumpWidget(StorageGate(open: () => opening.future));

    expect(t.widget<Scaffold>(find.byType(Scaffold)).backgroundColor, teal);
    expect(find.text('FolderFind'), findsOneWidget);
    expect(find.bySemanticsLabel('Opening your catalog'), findsOneWidget);
    expect(find.text('Add folder'), findsNothing);

    opening.complete(MemoryRepository(Catalog([])));
    await t.pumpAndSettle();
    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(find.text('Add folder'), findsOneWidget);
  });

  testWidgets('failed unlock stays private and Retry shows progress again', (
    t,
  ) async {
    final retry = Completer<CatalogRepository>();
    var attempts = 0;
    await t.pumpWidget(
      StorageGate(
        open: () async {
          if (++attempts == 1) throw StateError('Private failure detail');
          return retry.future;
        },
      ),
    );
    await t.pumpAndSettle();
    expect(find.text('Storage unavailable'), findsOneWidget);
    expect(find.textContaining('Private failure detail'), findsNothing);
    expect(find.text('Add folder'), findsNothing);

    await t.tap(find.text('Retry'));
    await t.pump();
    expect(find.text('Retry'), findsNothing);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    retry.complete(MemoryRepository(Catalog([])));
    await t.pumpAndSettle();
    expect(find.text('Add folder'), findsOneWidget);
    expect(attempts, 2);
  });
}
