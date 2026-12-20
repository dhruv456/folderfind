import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'catalog/catalog.dart';
import 'catalog/demo.dart';
import 'ui/browse.dart';
import 'ui/details.dart';
import 'ui/editor.dart';
import 'ui/widgets.dart';

void main() {
  const demo = bool.fromEnvironment('DEMO', defaultValue: true);
  runApp(
    ProviderScope(
      overrides: [
        repositoryProvider.overrideWithValue(
          MemoryRepository(Catalog(demo ? demoEntries : [])),
        ),
      ],
      child: const FolderFind(),
    ),
  );
}

final routerProvider = Provider<GoRouter>((ref) {
  final router = GoRouter(
    routes: [
      GoRoute(path: '/', builder: (_, s) => const Browse()),
      GoRoute(
        path: '/folder/:id',
        builder: (_, s) => Browse(
          id: s.pathParameters['id'],
          highlight: s.uri.queryParameters['show'],
        ),
      ),
      GoRoute(
        path: '/document/:id',
        builder: (_, s) => DocumentView(s.pathParameters['id']!),
      ),
      GoRoute(path: '/search', builder: (_, s) => const SearchPage()),
      GoRoute(path: '/settings', builder: (_, s) => const SettingsPage()),
      GoRoute(
        path: '/editor/:type',
        builder: (_, s) => Editor(
          type: s.pathParameters['type']!,
          id: s.uri.queryParameters['id'],
          parent: s.uri.queryParameters['parent'],
        ),
      ),
    ],
  );
  ref.onDispose(router.dispose);
  return router;
});

class FolderFind extends ConsumerWidget {
  const FolderFind({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scheme = ColorScheme.fromSeed(seedColor: teal).copyWith(
      primary: teal,
      surface: paper,
      onSurface: ink,
      surfaceContainerHighest: mist,
    );
    return MaterialApp.router(
      title: 'FolderFind',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: scheme,
        scaffoldBackgroundColor: paper,
        appBarTheme: const AppBarTheme(
          backgroundColor: paper,
          foregroundColor: ink,
          centerTitle: false,
          scrolledUnderElevation: 0,
        ),
        floatingActionButtonTheme: const FloatingActionButtonThemeData(
          backgroundColor: teal,
          foregroundColor: Colors.white,
          elevation: 2,
        ),
        inputDecorationTheme: const InputDecorationTheme(
          border: OutlineInputBorder(
            borderRadius: BorderRadius.all(Radius.circular(12)),
          ),
        ),
      ),
      routerConfig: ref.watch(routerProvider),
    );
  }
}
