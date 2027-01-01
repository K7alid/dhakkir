import 'package:flutter/foundation.dart';

import '../../core/services/audio_service.dart';

class AndroidAudio implements AudioService {
  final _playing = ValueNotifier<String?>(null);
  @override
  ValueListenable<String?> get playing => _playing;
  @override
  Future<void> play(String asset, {double volume = 1}) async =>
      _playing.value = asset;
  @override
  Future<void> stop() async => _playing.value = null;
}
