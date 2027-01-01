import 'package:flutter/foundation.dart';

/// Plays one bundled clip at a time. Starting a clip stops the previous one.
abstract class AudioService {
  /// Asset key of the clip being played, or null when silent. Returns to null
  /// by itself when a clip finishes.
  ValueListenable<String?> get playing;

  /// [asset] is a Flutter asset key, [volume] is 0..1. Completes once playback
  /// has started; throws nothing, a missing player is reported as silence.
  Future<void> play(String asset, {double volume = 1});

  Future<void> stop();
}
