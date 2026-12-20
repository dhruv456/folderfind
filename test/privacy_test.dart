import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:folderfind/privacy.dart';
import 'package:folderfind/ui/privacy_setting.dart';
import 'package:material_ui/material_ui.dart';

class FakePrivacy implements AndroidPrivacy {
  bool enabled = false, secure = true, verified = false;
  int settingsOpened = 0, locks = 0, changes = 0;

  @override
  Future<PrivacyStatus> status() async => (enabled: enabled, secure: secure);

  @override
  Future<bool> setEnabled(bool value) async {
    changes++;
    if (!secure || (!value && !verified)) return false;
    enabled = value;
    return true;
  }

  @override
  Future<void> settings() async => settingsOpened++;

  @override
  Future<void> lock() async => locks++;
}

void main() {
  late FakePrivacy api;
  Future<void> show(WidgetTester t) async {
    api = FakePrivacy();
    await t.pumpWidget(
      ProviderScope(
        overrides: [privacyProvider.overrideWithValue(api)],
        child: const MaterialApp(home: Scaffold(body: PrivacySetting())),
      ),
    );
    await t.pumpAndSettle();
  }

  Future<void> tap(WidgetTester t, String label) async {
    await t.tap(find.text(label));
    await t.pumpAndSettle();
  }

  testWidgets('35–36 confirm enable, lock now and verify before disabling', (
    t,
  ) async {
    await show(t);
    expect(find.text('Lock now'), findsNothing);
    await tap(t, 'App lock');
    await tap(t, 'Cancel');
    expect(api.changes, 0);
    await tap(t, 'App lock');
    await tap(t, 'Enable app lock');
    await tap(t, 'Lock now');
    expect(api.locks, 1);
    await tap(t, 'App lock');
    expect(find.text('App lock is still on.'), findsOneWidget);
    expect(find.text('Lock now'), findsOneWidget);
    api.verified = true;
    await tap(t, 'App lock');
    expect(find.text('Lock now'), findsNothing);
    expect(api.changes, 3);
  });

  testWidgets('37 setup is optional and returning never enables silently', (
    t,
  ) async {
    await show(t);
    Future<void> resume() async {
      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await t.pumpAndSettle();
    }

    api.secure = false;
    await resume();
    expect(find.textContaining('Anyone with this phone'), findsOneWidget);
    await tap(t, 'App lock');
    await tap(t, 'Open Android settings');
    expect(api.settingsOpened, 1);
    api.secure = true;
    await resume();
    expect(api.changes, 0);
    await tap(t, 'App lock');
    expect(find.text('Enable app lock?'), findsOneWidget);
  });
}
