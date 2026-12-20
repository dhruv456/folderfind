import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

bool isPhoto(String? value) => value?.startsWith('photo:v1:') ?? false;

class CameraDenied implements Exception {}

class Camera {
  const Camera();
  static const _channel = MethodChannel('folderfind/camera');

  Future<bool> allowed() async =>
      await _channel.invokeMethod<bool>('allowed') ?? false;

  Future<void> settings() => _channel.invokeMethod<void>('settings');

  // Null means the user cancelled. A returned reference belongs to the
  // editor until it is committed to the catalog.
  Future<String?> capture() async {
    try {
      final result = await _channel.invokeMethod<String>('capture');
      if (result != null && !isPhoto(result)) throw StateError('Invalid photo');
      return result;
    } on PlatformException catch (error) {
      if (error.code == 'denied') throw CameraDenied();
      rethrow;
    }
  }
}

class PhotoStore {
  const PhotoStore();
  static const _channel = MethodChannel('folderfind/photos');

  Future<Uint8List?> read(String reference, {required bool thumbnail}) =>
      _channel.invokeMethod<Uint8List>('read', {
        'reference': reference,
        'thumbnail': thumbnail,
      });

  Future<void> verify(String reference) =>
      _channel.invokeMethod<void>('verify', reference);

  Future<void> delete(String reference) =>
      _channel.invokeMethod<void>('delete', reference);

  Future<void> prune(Set<String> keep) =>
      _channel.invokeMethod<void>('prune', keep.toList());
}

// A failed cleanup must never turn an already committed save into a retry.
// Startup retries abandoned deletions after the encrypted catalog opens.
extension PhotoCleanup on PhotoStore {
  Future<void> discard(String? reference) async {
    if (reference == null || !isPhoto(reference)) return;
    try {
      await delete(reference);
    } on Exception {
      // Leave encrypted files for startup cleanup.
    }
  }
}

final cameraProvider = Provider((ref) => const Camera());
final photoStoreProvider = Provider((ref) => const PhotoStore());
