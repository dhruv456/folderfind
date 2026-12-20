import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../catalog/catalog.dart';
import 'editor.dart';
import 'widgets.dart';

class SearchPage extends ConsumerStatefulWidget {
  const SearchPage({super.key});
  @override
  ConsumerState<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends ConsumerState<SearchPage> {
  final field = TextEditingController();
  @override
  void dispose() {
    field.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final data = ref.watch(catalogProvider),
        query = field.text.trim().toLowerCase(),
        matches = data.search(query);
    void change(String s) => setState(() => field.text = s);
    return Scaffold(
      appBar: AppBar(
        title: TextField(
          controller: field,
          autofocus: true,
          decoration: const InputDecoration(
            border: InputBorder.none,
            hintText: 'Search everywhere',
          ),
          onChanged: (_) => setState(() {}),
        ),
        actions: [
          IconButton(
            tooltip: 'Clear search',
            onPressed: () => change(''),
            icon: const Icon(Icons.close),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (query.isEmpty) ...[
            const EmptyState(
              'Search everywhere',
              'Find a folder or document by name, description or notes.',
              icon: Icons.search,
            ),
            for (final suggestion in ['10th', 'Passport', 'Wardrobe'])
              if (data.search(suggestion).isNotEmpty)
                ListTile(
                  leading: const Icon(Icons.search),
                  title: Text(suggestion),
                  onTap: () => change(suggestion),
                ),
          ] else if (matches.isEmpty) ...[
            const EmptyState(
              'No matches',
              'Try another word or check the spelling.',
              icon: Icons.search_off,
            ),
            FilledButton(
              onPressed: () => change(''),
              child: const Text('Clear search'),
            ),
            TextButton(
              onPressed: () => context.go('/'),
              child: const Text('Browse folders'),
            ),
          ] else ...[
            Heading(count(matches.length, 'result')),
            for (final e in matches)
              RecordRow(
                e,
                subtitle: [
                  data.location(e.parent),
                  if (e.note.toLowerCase().contains(query)) e.note,
                ].join('\n'),
              ),
          ],
        ],
      ),
    );
  }
}

class DocumentView extends ConsumerWidget {
  const DocumentView(this.id, {super.key});
  final String id;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(catalogProvider), entry = data.records[id];
    if (entry == null) {
      return Scaffold(
        appBar: AppBar(),
        body: const Center(child: Text('Document deleted')),
      );
    }
    final path = data.path(entry.parent);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Document'),
        actions: [
          IconButton(
            tooltip: 'Edit document',
            onPressed: () => context.push('/editor/document?id=$id'),
            icon: const Icon(Icons.edit_outlined),
          ),
          IconButton(
            tooltip: 'Delete document',
            onPressed: () => confirmDelete(context, ref, entry),
            icon: const Icon(Icons.delete_outline),
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(18),
          children: [
            if (entry.picture != null)
              Picture(entry, height: 180, expandable: true),
            Text(entry.name, style: Theme.of(context).textTheme.titleLarge),
            if (entry.note.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(entry.note),
              ),
            const SizedBox(height: 16),
            const Heading('Where to find it'),
            for (final e in path) ...[
              Row(
                children: [
                  Picture(e, width: 83, height: 66, expandable: true),
                  Expanded(
                    child: ListTile(
                      title: Text(e.name),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => openEntry(context, e),
                    ),
                  ),
                ],
              ),
              if (e != path.last)
                const Align(
                  alignment: Alignment.centerLeft,
                  child: Padding(
                    padding: EdgeInsets.only(left: 32),
                    child: Icon(Icons.arrow_downward, size: 18, color: teal),
                  ),
                ),
            ],
            const SizedBox(height: 20),
            OutlinedButton(
              onPressed: () => context.push('/folder/${entry.parent}?show=$id'),
              child: const Text('View folder contents'),
            ),
          ],
        ),
      ),
    );
  }
}

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Settings')),
    body: ListView(
      padding: const EdgeInsets.all(16),
      children: const [
        Heading('Encrypted storage'),
        Text(
          'Your catalog stays on this phone. Uninstalling FolderFind or clearing app data deletes it. There is no backup yet.',
        ),
        Heading('Privacy'),
        ListTile(
          leading: Icon(Icons.lock_outline),
          title: Text('App lock'),
          subtitle: Text('Unavailable in this preview'),
        ),
        ListTile(
          leading: Icon(Icons.camera_alt_outlined),
          title: Text('Camera'),
          subtitle: Text('Sample illustrations only. No camera access.'),
        ),
      ],
    ),
  );
}
