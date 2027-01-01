import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'package:dhakkir/core/audio/audio_service.dart';

class AndroidAudio implements AudioService {
  AndroidAudio() {
    _channel.setMethodCallHandler((call) async {
      // A clip that was replaced in the meantime no longer matters.
      if (call.method == 'finished' &&
          (call.arguments as Map)['asset'] == _playing.value) {
        _playing.value = null;
      }
    });
  }

  static const _channel = MethodChannel('dhakkir/audio');

  final _playing = ValueNotifier<String?>(null);

  @override
  ValueListenable<String?> get playing => _playing;

  @override
  Future<void> play(String asset, {double volume = 1}) {
    _playing.value = asset;
    return _channel.invokeMethod('play', {'asset': asset, 'volume': volume});
  }

  @override
  Future<void> stop() {
    _playing.value = null;
    return _channel.invokeMethod('stop');
  }
}
