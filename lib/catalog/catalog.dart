import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

enum FolderIcon {
  folder,
  room,
  wardrobe,
  shelf,
  drawer,
  box,
  file,
  bag,
  locker,
}

class Entry {
  const Entry(
    this.id,
    this.parent,
    this.name, {
    this.icon,
    this.note = '',
    this.picture,
  });
  final String id, name, note;
  final String? parent, picture;
  final FolderIcon? icon;
  bool get isFolder => icon != null;
}

List<String> documentNames(String raw) =>
    raw.split('\n').map((s) => s.trim()).where((s) => s.isNotEmpty).toList();

class Catalog {
  Catalog(Iterable<Entry> entries)
    : records = Map.unmodifiable({for (final e in entries) e.id: e});
  final Map<String, Entry> records;

  List<Entry> children(String? parent) =>
      records.values.where((e) => e.parent == parent).toList();

  List<Entry> path(String? id) {
    final result = <Entry>[];
    while (id != null) {
      final entry = records[id]!;
      result.add(entry);
      id = entry.parent;
    }
    return result.reversed.toList();
  }

  String location(String? id) =>
      id == null ? 'Home' : path(id).map((e) => e.name).join(' → ');

  List<Entry> search(String input) {
    final query = input.trim().toLowerCase();
    if (query.isEmpty) return [];
    final exact = <Entry>[], names = <Entry>[], notes = <Entry>[];
    for (final e in records.values) {
      final name = e.name.toLowerCase();
      if (!e.isFolder && name == query) {
        exact.add(e);
      } else if (name.contains(query)) {
        names.add(e);
      } else if (e.note.toLowerCase().contains(query)) {
        notes.add(e);
      }
    }
    return [...exact, ...names, ...notes];
  }
}

abstract interface class CatalogRepository {
  Catalog read();
  Future<void> write(Catalog next);
}

class MemoryRepository implements CatalogRepository {
  MemoryRepository(this._data);
  Catalog _data;
  @override
  Catalog read() => _data;
  @override
  Future<void> write(Catalog next) async {
    _data = next;
  }
}

final repositoryProvider = Provider<CatalogRepository>(
  (ref) => throw StateError('Storage has not opened'),
);
final catalogProvider = NotifierProvider<CatalogController, Catalog>(
  CatalogController.new,
);

class CatalogController extends Notifier<Catalog> {
  @override
  Catalog build() => ref.watch(repositoryProvider).read();

  bool _writing = false;
  Future<void> _commit(Iterable<Entry> entries) async {
    if (_writing) throw StateError('A write is already in progress.');
    _writing = true;
    try {
      final next = Catalog(entries);
      await ref.read(repositoryProvider).write(next);
      state = next;
    } finally {
      _writing = false;
    }
  }

  void _validateParent(String? parent, bool folder) {
    if (parent == null ? !folder : state.records[parent]?.isFolder != true) {
      throw StateError('Choose an existing folder.');
    }
  }

  Future<void> save({
    String? id,
    String? parent,
    required String name,
    FolderIcon? icon,
    String note = '',
    String? picture,
  }) {
    _validateParent(parent, icon != null);
    if (name.trim().isEmpty) throw ArgumentError('Enter a name.');
    final old = state.records[id];
    if (id != null &&
        (old == null ||
            old.parent != parent ||
            old.isFolder != (icon != null))) {
      throw StateError('The original record or location changed.');
    }
    final item = Entry(
      id ?? const Uuid().v4(),
      parent,
      name.trim(),
      icon: icon,
      note: note.trim(),
      picture: picture,
    );
    return _commit({...state.records, item.id: item}.values);
  }

  Future<void> batch(String parent, String raw) {
    _validateParent(parent, false);
    final names = documentNames(raw);
    if (names.isEmpty) throw ArgumentError('Enter a document name.');
    return _commit([
      ...state.records.values,
      for (final name in names) Entry(const Uuid().v4(), parent, name),
    ]);
  }

  Future<void> remove(String id) {
    if (state.children(id).isNotEmpty) {
      throw StateError('Only empty folders can be deleted.');
    }
    return _commit(state.records.values.where((e) => e.id != id));
  }
}
