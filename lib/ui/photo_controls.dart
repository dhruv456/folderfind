import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../catalog/catalog.dart';
import '../catalog/photos.dart';
import 'widgets.dart';

Future<void> _openSettings(BuildContext context, Camera camera) async {
  try {
    await camera.settings();
  } on Exception {
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Open FolderFind in Android app settings.')),
    );
  }
}

Future<String?> capturePhoto(BuildContext context, Camera camera) async {
  try {
    return await camera.capture();
  } on CameraDenied {
    if (!context.mounted) return null;
    final settings = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Camera access is off'),
        content: const Text(
          'You can save without a photo or allow camera access in Android settings.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Open settings'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Continue without camera'),
          ),
        ],
      ),
    );
    if (settings == true && context.mounted) {
      await _openSettings(context, camera);
    }
  } on Exception {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Couldn’t add the photo. Try again or continue without it.',
          ),
        ),
      );
    }
  }
  return null;
}

class PictureChoice {
  const PictureChoice.illustration(this.asset) : camera = false;
  const PictureChoice.takePhoto() : asset = null, camera = true;
  const PictureChoice.remove() : asset = null, camera = false;

  final String? asset;
  final bool camera;
  bool get removesImage => !camera && asset == null;
}

Future<PictureChoice?> choosePicture(
  BuildContext context, {
  required bool folder,
  required String? current,
}) async {
  final choices = folder ? folderIllustrations : documentIllustrations;
  final selection = await showModalBottomSheet<PictureChoice>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    useSafeArea: true,
    constraints: BoxConstraints(
      maxHeight: MediaQuery.sizeOf(context).height * .85,
      maxWidth: 640,
    ),
    builder: (context) => SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Heading(
              'Choose an image',
              action: TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Cancel'),
              ),
            ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.camera_alt_outlined, color: teal),
              title: const Text('Take photo'),
              onTap: () =>
                  Navigator.pop(context, const PictureChoice.takePhoto()),
            ),
            if (current != null)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.delete_outline),
                title: const Text('Remove image'),
                onTap: () =>
                    Navigator.pop(context, const PictureChoice.remove()),
              ),
            const Divider(),
            const Heading('Built-in illustrations'),
            LayoutBuilder(
              builder: (context, constraints) {
                final columns = (constraints.maxWidth / 148).floor().clamp(
                  1,
                  3,
                );
                final width =
                    (constraints.maxWidth - 12 * (columns - 1)) / columns;
                return Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: [
                    for (final item in choices.entries)
                      SizedBox(
                        width: width,
                        child: _IllustrationTile(
                          item.key,
                          item.value,
                          current == item.key,
                        ),
                      ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    ),
  );
  if (selection?.removesImage != true || !context.mounted) {
    return selection;
  }
  return showDialog<PictureChoice>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('Remove this image?'),
      content: const Text(
        'The name and other details will stay. Save your changes to finish.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        TextButton(
          onPressed: () => Navigator.pop(context, selection),
          style: TextButton.styleFrom(
            foregroundColor: Theme.of(context).colorScheme.error,
          ),
          child: const Text('Remove image'),
        ),
      ],
    ),
  );
}

class _IllustrationTile extends StatelessWidget {
  const _IllustrationTile(this.asset, this.label, this.selected);
  final String asset, label;
  final bool selected;

  @override
  Widget build(BuildContext context) => Semantics(
    selected: selected,
    button: true,
    child: InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: () => Navigator.pop(context, PictureChoice.illustration(asset)),
      child: Column(
        children: [
          ExcludeSemantics(
            child: AspectRatio(
              aspectRatio: 180 / 122,
              child: Picture(Entry('preview', null, label, picture: asset)),
            ),
          ),
          const SizedBox(height: 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (selected)
                const Icon(Icons.check_circle, color: teal, size: 18),
              if (selected) const SizedBox(width: 4),
              Flexible(child: Text(label, textAlign: TextAlign.center)),
            ],
          ),
        ],
      ),
    ),
  );
}

class CameraSetting extends ConsumerStatefulWidget {
  const CameraSetting({super.key});
  @override
  ConsumerState<CameraSetting> createState() => _CameraSettingState();
}

class _CameraSettingState extends ConsumerState<CameraSetting> {
  late final AppLifecycleListener listener;
  late Future<bool> allowed;

  @override
  void initState() {
    super.initState();
    allowed = ref.read(cameraProvider).allowed();
    listener = AppLifecycleListener(
      onResume: () =>
          setState(() => allowed = ref.read(cameraProvider).allowed()),
    );
  }

  @override
  void dispose() {
    listener.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<bool>(
    future: allowed,
    builder: (context, snapshot) => ListTile(
      leading: const Icon(Icons.camera_alt_outlined),
      title: const Text('Camera permission'),
      subtitle: Text(switch (snapshot.data) {
        true => 'Allowed · Manage in Android settings',
        false => 'Off · Photos are optional',
        null => 'Manage in Android settings',
      }),
      trailing: const Icon(Icons.open_in_new),
      onTap: () => _openSettings(context, ref.read(cameraProvider)),
    ),
  );
}
