import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../privacy.dart';

class PrivacySetting extends ConsumerStatefulWidget {
  const PrivacySetting({super.key});

  @override
  ConsumerState<PrivacySetting> createState() => _PrivacySettingState();
}

class _PrivacySettingState extends ConsumerState<PrivacySetting> {
  late final AppLifecycleListener listener;
  bool busy = false;

  @override
  void initState() {
    super.initState();
    listener = AppLifecycleListener(onResume: refresh);
  }

  void refresh() => ref.invalidate(privacyStatusProvider);

  @override
  void dispose() {
    listener.dispose();
    super.dispose();
  }

  Future<void> perform(Future<void> Function(AndroidPrivacy) action) async {
    if (busy) return;
    setState(() => busy = true);
    try {
      await action(ref.read(privacyProvider));
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Couldn’t complete that action. Try again.'),
          ),
        );
      }
    } finally {
      if (mounted) {
        refresh();
        setState(() => busy = false);
      }
    }
  }

  Future<void> toggle(AndroidPrivacy privacy) async {
    final status = await privacy.status();
    if (!mounted) return;
    if (!status.enabled) {
      final accepted = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(
            status.secure ? 'Enable app lock?' : 'Set a screen lock first',
          ),
          content: Text(
            status.secure
                ? 'Use biometrics or your device PIN, pattern or password whenever you reopen FolderFind. Screenshots and screen recording will be blocked.'
                : 'Anyone with this phone could open your folders. Set up a device screen lock to use app lock.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(
                status.secure ? 'Enable app lock' : 'Open Android settings',
              ),
            ),
          ],
        ),
      );
      if (accepted != true || !mounted) return;
      if (!status.secure) return privacy.settings();
    }
    final changed = await privacy.setEnabled(!status.enabled);
    if (!changed && mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('App lock is still on.')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(privacyStatusProvider);
    final status = state.value;
    if (status == null) {
      return ListTile(
        leading: const Icon(Icons.lock_outline),
        title: const Text('App lock'),
        subtitle: Text(
          state.hasError
              ? 'Couldn’t check app lock. Tap to retry.'
              : 'Checking…',
        ),
        onTap: state.hasError ? refresh : null,
      );
    }
    return Column(
      children: [
        SwitchListTile(
          secondary: const Icon(Icons.lock_outline),
          title: const Text('App lock'),
          subtitle: Text(
            status.enabled
                ? 'On · Authenticate when reopening'
                : status.secure
                ? 'Off · Use your device screen lock'
                : 'Off · No screen lock. Anyone with this phone can open your folders.',
          ),
          value: status.enabled,
          onChanged: busy ? null : (_) => perform(toggle),
        ),
        if (status.enabled)
          ListTile(
            leading: const Icon(Icons.fingerprint),
            title: const Text('Lock now'),
            onTap: busy ? null : () => perform((privacy) => privacy.lock()),
          ),
      ],
    );
  }
}
