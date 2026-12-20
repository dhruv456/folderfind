import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../catalog/catalog.dart';
import 'widgets.dart';

Future<void> confirmDelete(
  BuildContext context,
  WidgetRef ref,
  Entry entry,
) async {
  final data = ref.read(catalogProvider);
  final blocked = data.children(entry.id).isNotEmpty;
  final ok = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(blocked ? 'Folder isn’t empty' : 'Delete ${entry.name}?'),
      content: Text(
        blocked
            ? '${entry.name} contains ${counts(data, entry.id)}. Only empty folders can be deleted.'
            : '${data.location(entry.id)}\n\nThis also removes any attached photo. You can’t undo this.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: Text(blocked ? 'View contents' : 'Cancel'),
        ),
        if (!blocked)
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(
              'Delete',
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ),
      ],
    ),
  );
  if (!context.mounted || ok != true) return;
  final controller = ref.read(catalogProvider.notifier);
  try {
    await controller.remove(entry.id);
    if (context.mounted) context.pop();
  } catch (_) {
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: const Text('Couldn’t delete. Please try again.')),
    );
  }
}

class Editor extends ConsumerStatefulWidget {
  const Editor({super.key, required this.type, this.id, this.parent});
  final String type;
  final String? id, parent;
  @override
  ConsumerState<Editor> createState() => _EditorState();
}

class _EditorState extends ConsumerState<Editor> {
  late final TextEditingController name, note;
  late final String? parent;
  FolderIcon? icon;
  String? picture;
  bool get folder => widget.type == 'folder';
  bool get batch => widget.type == 'batch';
  bool get editing => widget.id != null;
  @override
  void initState() {
    super.initState();
    final old = ref.read(catalogProvider).records[widget.id];
    name = TextEditingController(text: old?.name);
    note = TextEditingController(text: old?.note);
    icon = folder ? old?.icon ?? FolderIcon.folder : null;
    picture = old?.picture;
    parent = old?.parent ?? widget.parent;
  }

  @override
  void dispose() {
    name.dispose();
    note.dispose();
    super.dispose();
  }

  Future<void> chooseIcon() async {
    final choice = await showModalBottomSheet<FolderIcon>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: SingleChildScrollView(
          child: Column(
            children: [
              Text(
                'Choose an icon',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              Wrap(
                alignment: WrapAlignment.center,
                children: [
                  for (final option in FolderIcon.values)
                    SizedBox(
                      width: MediaQuery.sizeOf(context).width / 3.1,
                      child: TextButton(
                        onPressed: () => Navigator.pop(context, option),
                        style: TextButton.styleFrom(
                          backgroundColor: icon == option ? mint : null,
                        ),
                        child: Column(
                          children: [Icon(symbols[option]), Text(option.name)],
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
    if (choice != null && mounted) setState(() => icon = choice);
  }

  Future<void> choosePhoto() async {
    final result = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              const Heading('Preview with a sample photo'),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final asset
                      in folder
                          ? ['bed', 'wood', 'shelf', 'file', 'office', 'safe']
                          : ['paper'])
                    InkWell(
                      onTap: () => Navigator.pop(context, asset),
                      child: Picture(
                        Entry('sample', null, asset, picture: asset),
                        width: 126,
                        height: 88,
                      ),
                    ),
                ],
              ),
              if (picture != null)
                TextButton(
                  onPressed: () => Navigator.pop(context, ''),
                  child: const Text('Remove photo'),
                ),
            ],
          ),
        ),
      ),
    );
    if (mounted && result != null) {
      setState(() => picture = result.isEmpty ? null : result);
    }
  }

  bool saving = false;
  Future<void> save() async {
    if (saving) return;
    if (ref.read(catalogProvider).records.isEmpty) {
      final ok = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Only on this phone'),
          content: const Text(
            'Your catalog is encrypted on this phone. Uninstalling FolderFind, clearing app data or losing this phone can erase your records. There is no backup yet.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Continue'),
            ),
          ],
        ),
      );
      if (ok != true || !mounted) return;
    }
    setState(() => saving = true);
    final controller = ref.read(catalogProvider.notifier);
    try {
      if (batch) {
        await controller.batch(parent!, name.text);
      } else {
        await controller.save(
          id: widget.id,
          parent: parent,
          name: name.text,
          note: note.text,
          icon: icon,
          picture: picture,
        );
      }
      if (mounted) context.pop();
    } catch (_) {
      if (!mounted) return;
      setState(() => saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Couldn’t save. Your input is still here.'),
          action: SnackBarAction(
            label: 'Retry',
            onPressed: () {
              if (mounted) save();
            },
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final type = folder ? 'folder' : 'document',
        title = batch
            ? 'Add multiple documents'
            : editing
            ? 'Edit $type'
            : folder
            ? 'New folder'
            : 'Add document';
    final location = ref.watch(catalogProvider).location(parent);
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  Container(
                    decoration: BoxDecoration(
                      color: mist,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    padding: const EdgeInsets.all(14),
                    child: Text('Saving in\n$location'),
                  ),
                  const SizedBox(height: 22),
                  TextField(
                    controller: name,
                    onChanged: (_) => setState(() {}),
                    minLines: batch ? 6 : 1,
                    maxLines: batch ? 12 : 1,
                    decoration: InputDecoration(
                      labelText: batch
                          ? 'Document names'
                          : folder
                          ? 'Folder name *'
                          : 'Document name *',
                      alignLabelWithHint: true,
                      helperText: batch
                          ? 'One name per line. Add notes and photos later.'
                          : null,
                      helperMaxLines: 2,
                    ),
                  ),
                  if (!batch) ...[
                    const SizedBox(height: 20),
                    TextField(
                      controller: note,
                      maxLines: 3,
                      decoration: InputDecoration(
                        labelText: folder
                            ? 'Description (optional)'
                            : 'Notes (optional)',
                        alignLabelWithHint: true,
                      ),
                    ),
                    if (folder)
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: Icon(symbols[icon]),
                        title: const Text('Folder icon'),
                        subtitle: Text(icon!.name),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: chooseIcon,
                      ),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: picture == null
                          ? const Icon(Icons.add_photo_alternate_outlined)
                          : Picture(
                              Entry(
                                'sample',
                                null,
                                name.text,
                                picture: picture,
                              ),
                              width: 58,
                            ),
                      title: Text(
                        picture == null
                            ? 'Add sample photo (optional)'
                            : 'Change photo',
                      ),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: choosePhoto,
                    ),
                    Text(
                      folder
                          ? 'Include a nearby landmark or a file label to help you recognize it.'
                          : 'A name alone is enough. A photo may reveal personal details.',
                    ),
                  ],
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: SizedBox(
                width: double.infinity,
                height: 50,
                child: FilledButton(
                  onPressed: saving || name.text.trim().isEmpty ? null : save,
                  child: Text(
                    batch
                        ? 'Save ${count(documentNames(name.text).length, 'document')}'
                        : editing
                        ? 'Save changes'
                        : 'Save $type',
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
