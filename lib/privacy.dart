import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

typedef PrivacyStatus = ({bool enabled, bool secure});

class AndroidPrivacy {
  static const _channel = MethodChannel('folderfind/privacy');

  Future<PrivacyStatus> status() async {
    final data = await _channel.invokeMapMethod<String, bool>('status');
    return (enabled: data!['enabled']!, secure: data['secure']!);
  }

  Future<bool> setEnabled(bool value) async =>
      await _channel.invokeMethod<bool>(value ? 'enable' : 'disable') ?? false;

  Future<void> settings() => _channel.invokeMethod('settings');
  Future<void> lock() => _channel.invokeMethod('lock');
}

final privacyProvider = Provider((ref) => AndroidPrivacy());
final privacyStatusProvider = FutureProvider.autoDispose(
  (ref) => ref.watch(privacyProvider).status(),
);
