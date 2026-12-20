import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../catalog/catalog.dart';
import 'widgets.dart';
import 'editor.dart';

class Browse extends ConsumerStatefulWidget {
  const Browse({super.key, this.id, this.highlight});
  final String? id, highlight;
  @override
  ConsumerState<Browse> createState() => _BrowseState();
}

class _BrowseState extends ConsumerState<Browse> {
  bool grid = true;
  final selectedKey = GlobalKey();
  @override
  void initState() {
    super.initState();
    if (widget.highlight != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final target = selectedKey.currentContext;
        if (target != null) Scrollable.ensureVisible(target, alignment: 0.5);
      });
    }
  }

  Future<void> add() async {
    final id = widget.id;
    if (id == null) {
      context.push('/editor/folder');
      return;
    }
    final type = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final item in [
              ('folder', Icons.create_new_folder_outlined, 'New folder'),
              ('document', Icons.note_add_outlined, 'Add document'),
              ('batch', Icons.playlist_add, 'Add multiple documents'),
            ])
              ListTile(
                leading: Icon(item.$2),
                title: Text(item.$3),
                onTap: () => Navigator.pop(context, item.$1),
              ),
          ],
        ),
      ),
    );
    if (mounted && type != null) context.push('/editor/$type?parent=$id');
  }

  @override
  Widget build(BuildContext context) {
    final data = ref.watch(catalogProvider), id = widget.id;
    final current = data.records[id], home = id == null;
    if (!home && current == null) {
      return Scaffold(
        appBar: AppBar(),
        body: const Center(child: Text('Folder deleted')),
      );
    }
    final items = data.children(id),
        folders = items.where((e) => e.isFolder).toList(),
        docs = items.where((e) => !e.isFolder).toList();
    return Scaffold(
      appBar: AppBar(
        title: home
            ? const Row(
                children: [
                  DecoratedBox(
                    decoration: BoxDecoration(
                      color: teal,
                      borderRadius: BorderRadius.all(Radius.circular(10)),
                    ),
                    child: Padding(
                      padding: EdgeInsets.all(7),
                      child: Icon(
                        Icons.folder_open_outlined,
                        color: Colors.white,
                        size: 22,
                      ),
                    ),
                  ),
                  SizedBox(width: 9),
                  Text(
                    'FolderFind',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      letterSpacing: -.6,
                    ),
                  ),
                ],
              )
            : Text(current!.name),
        actions: home
            ? [
                IconButton(
                  tooltip: 'Settings',
                  onPressed: () => context.push('/settings'),
                  icon: const Icon(Icons.settings_outlined),
                ),
              ]
            : [
                IconButton(
                  tooltip: 'Search',
                  onPressed: () => context.push('/search'),
                  icon: const Icon(Icons.search),
                ),
                PopupMenuButton<String>(
                  onSelected: (choice) {
                    if (choice == 'edit') {
                      context.push('/editor/folder?id=$id');
                    } else {
                      confirmDelete(context, ref, current!);
                    }
                  },
                  itemBuilder: (_) => const [
                    PopupMenuItem(value: 'edit', child: Text('Edit folder')),
                    PopupMenuItem(
                      value: 'delete',
                      child: Text('Delete folder'),
                    ),
                  ],
                ),
              ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: add,
        icon: const Icon(Icons.add),
        label: Text(home ? 'Add folder' : 'Add'),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 108),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (home) ...[
                Material(
                  color: mist,
                  borderRadius: BorderRadius.circular(30),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(30),
                    onTap: () => context.push('/search'),
                    child: const Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 15,
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.search),
                          SizedBox(width: 10),
                          Expanded(child: Text('Search folders & documents')),
                        ],
                      ),
                    ),
                  ),
                ),
              ] else ...[
                Wrap(
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    TextButton(
                      onPressed: () => context.go('/'),
                      child: const Text('Home'),
                    ),
                    for (final ancestor in data.path(id)) ...[
                      const Icon(Icons.chevron_right, size: 15),
                      if (ancestor.id == id)
                        Text(ancestor.name)
                      else
                        TextButton(
                          onPressed: () => openEntry(context, ancestor),
                          child: Text(ancestor.name),
                        ),
                    ],
                  ],
                ),
                if (current!.picture != null)
                  Picture(
                    current,
                    height: docs.isNotEmpty && folders.isNotEmpty ? 85 : 150,
                    expandable: true,
                  ),
                if (current.note.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    child: Text(current.note),
                  ),
              ],
              if (items.isEmpty)
                home
                    ? const EmptyState(
                        'Where do you keep your papers?',
                        'Start with a room, a wardrobe or just one file.',
                      )
                    : const EmptyState(
                        'This folder is empty',
                        'Add a subfolder or list the papers you keep here.',
                      ),
              if (folders.isNotEmpty) ...[
                Heading(
                  home ? 'My folders' : 'Folders',
                  action: IconButton(
                    tooltip: grid ? 'List view' : 'Grid view',
                    icon: Icon(
                      grid ? Icons.format_list_bulleted : Icons.grid_view,
                    ),
                    onPressed: () => setState(() => grid = !grid),
                  ),
                ),
                if (grid)
                  LayoutBuilder(
                    builder: (context, bounds) {
                      final columns = (bounds.maxWidth / 155).floor().clamp(
                        2,
                        4,
                      );
                      return Wrap(
                        runSpacing: 12,
                        spacing: 12,
                        children: [
                          for (final e in folders)
                            SizedBox(
                              width:
                                  (bounds.maxWidth - 12 * (columns - 1)) /
                                  columns,
                              child: Card.outlined(
                                margin: EdgeInsets.zero,
                                clipBehavior: Clip.antiAlias,
                                child: InkWell(
                                  onTap: () => openEntry(context, e),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: [
                                      Picture(
                                        e,
                                        height: docs.isEmpty ? 108 : 72,
                                      ),
                                      Padding(
                                        padding: const EdgeInsets.fromLTRB(
                                          10,
                                          9,
                                          8,
                                          10,
                                        ),
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              e.name,
                                              style: const TextStyle(
                                                fontSize: 15,
                                                fontWeight: FontWeight.w600,
                                              ),
                                            ),
                                            Text(
                                              counts(data, e.id),
                                              style: Theme.of(
                                                context,
                                              ).textTheme.bodySmall,
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                        ],
                      );
                    },
                  )
                else
                  for (final e in folders)
                    RecordRow(e, subtitle: counts(data, e.id)),
              ],
              if (docs.isNotEmpty) ...[
                Heading('Documents (${docs.length})'),
                for (final e in docs)
                  RecordRow(
                    e,
                    key: e.id == widget.highlight
                        ? selectedKey
                        : ValueKey(e.id),
                    subtitle: e.note,
                    selected: e.id == widget.highlight,
                  ),
              ],
              if (home)
                const Padding(
                  padding: EdgeInsets.only(top: 20),
                  child: Text(
                    'Preview · Changes reset when the app restarts.',
                    style: TextStyle(fontSize: 12),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
