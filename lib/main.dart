import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'catalog/catalog.dart';
import 'catalog/storage.dart';
import 'ui/browse.dart';
import 'ui/details.dart';
import 'ui/editor.dart';
import 'ui/widgets.dart';

void main() => runApp(const StorageGate());

class StorageGate extends StatefulWidget {
  const StorageGate({super.key, this.open = EncryptedRepository.onDevice});
  final Future<CatalogRepository> Function() open;
  @override
  State<StorageGate> createState() => _StorageGateState();
}

class _StorageGateState extends State<StorageGate> {
  late Future<CatalogRepository> opening = widget.open();

  @override
  Widget build(BuildContext context) => FutureBuilder<CatalogRepository>(
    key: ObjectKey(opening),
    future: opening,
    builder: (context, snapshot) {
      if (snapshot.hasData) {
        return ProviderScope(
          overrides: [
            repositoryProvider.overrideWithValue(snapshot.requireData),
          ],
          child: const FolderFind(),
        );
      }
      return MaterialApp(
        debugShowCheckedModeBanner: false,
        home: Scaffold(
          backgroundColor: snapshot.hasError ? paper : teal,
          body: Center(
            child: snapshot.hasError
                ? Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const EmptyState(
                        'Storage unavailable',
                        'Unlock this phone and retry. Do not uninstall FolderFind or clear its data.',
                        icon: Icons.lock_outline,
                      ),
                      FilledButton(
                        onPressed: () {
                          final retry = widget.open();
                          setState(() {
                            opening = retry;
                          });
                        },
                        child: const Text('Retry'),
                      ),
                    ],
                  )
                : const Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'FolderFind',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 30,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      SizedBox(height: 24),
                      SizedBox.square(
                        dimension: 24,
                        child: CircularProgressIndicator(
                          color: mint,
                          strokeWidth: 3,
                          semanticsLabel: 'Opening your catalog',
                        ),
                      ),
                    ],
                  ),
          ),
        ),
      );
    },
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
