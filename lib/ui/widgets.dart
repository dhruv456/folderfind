import 'package:material_ui/material_ui.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';

import '../catalog/catalog.dart';

const teal = Color(0xff086758),
    ink = Color(0xff182e2d),
    mist = Color(0xffeff4f1),
    paper = Color(0xfffcfdfb),
    mint = Color(0xffd2f1e6);
const symbols = {
  FolderIcon.folder: Icons.folder_outlined,
  FolderIcon.room: Icons.bed_outlined,
  FolderIcon.wardrobe: Icons.door_sliding_outlined,
  FolderIcon.shelf: Icons.shelves,
  FolderIcon.drawer: Icons.inventory_2_outlined,
  FolderIcon.box: Icons.archive_outlined,
  FolderIcon.file: Icons.folder_copy_outlined,
  FolderIcon.bag: Icons.backpack_outlined,
  FolderIcon.locker: Icons.lock_outline,
};

String count(int n, String label) => '$n $label${n == 1 ? '' : 's'}';
String counts(Catalog data, String id) {
  final children = data.children(id),
      folders = children.where((e) => e.isFolder).length;
  return '${count(folders, 'folder')} · ${count(children.length - folders, 'document')}';
}

void openEntry(BuildContext context, Entry e) =>
    context.push('/${e.isFolder ? 'folder' : 'document'}/${e.id}');

class Heading extends StatelessWidget {
  const Heading(this.text, {super.key, this.action});
  final String text;
  final Widget? action;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 8),
    child: Row(
      children: [
        Expanded(
          child: Text(
            text,
            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
          ),
        ),
        ?action,
      ],
    ),
  );
}

class Picture extends StatelessWidget {
  const Picture(
    this.entry, {
    super.key,
    this.width,
    this.height = 56,
    this.expandable = false,
  });
  final Entry entry;
  final double? width;
  final double height;
  final bool expandable;
  @override
  Widget build(BuildContext context) {
    final asset = entry.picture;
    final image = ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: Container(
        width: width,
        height: height,
        color: mist,
        child: asset == null
            ? Icon(
                symbols[entry.icon] ?? Icons.description_outlined,
                color: teal,
                size: 28,
              )
            : SvgPicture.asset(
                'assets/demo/$asset.svg',
                fit: BoxFit.cover,
                semanticsLabel: entry.name,
              ),
      ),
    );
    if (!expandable || asset == null) return image;
    return Semantics(
      button: true,
      label: 'Enlarge ${entry.name}',
      child: InkWell(
        onTap: () => showDialog<void>(
          context: context,
          builder: (context) => Dialog.fullscreen(
            child: Scaffold(
              appBar: AppBar(title: Text(entry.name)),
              body: Center(
                child: InteractiveViewer(
                  maxScale: 5,
                  child: SvgPicture.asset(
                    'assets/demo/$asset.svg',
                    width: MediaQuery.sizeOf(context).width,
                    semanticsLabel: entry.name,
                  ),
                ),
              ),
            ),
          ),
        ),
        child: image,
      ),
    );
  }
}

class RecordRow extends StatelessWidget {
  const RecordRow(
    this.entry, {
    super.key,
    this.subtitle = '',
    this.selected = false,
  });
  final Entry entry;
  final String subtitle;
  final bool selected;
  @override
  Widget build(BuildContext context) => ListTile(
    contentPadding: const EdgeInsets.symmetric(horizontal: 5, vertical: 4),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    selected: selected,
    selectedTileColor: mint,
    leading: Picture(entry, width: 52, height: 50),
    title: Text(
      entry.name,
      style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
    ),
    subtitle: subtitle.isEmpty ? null : Text(subtitle),
    trailing: const Icon(Icons.chevron_right),
    onTap: () => openEntry(context, entry),
  );
}

class EmptyState extends StatelessWidget {
  const EmptyState(
    this.title,
    this.hint, {
    super.key,
    this.icon = Icons.create_new_folder_outlined,
  });
  final String title, hint;
  final IconData icon;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 42, horizontal: 16),
    child: Column(
      children: [
        CircleAvatar(
          radius: 36,
          backgroundColor: mint,
          child: Icon(icon, size: 35, color: teal),
        ),
        const SizedBox(height: 18),
        Text(
          title,
          style: Theme.of(context).textTheme.titleLarge,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 8),
        Text(hint, textAlign: TextAlign.center),
      ],
    ),
  );
}
