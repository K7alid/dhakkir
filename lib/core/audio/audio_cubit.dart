import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:dhakkir/core/audio/audio_service.dart';

/// What the user is listening to inside the app. State is the asset key of the
/// clip being played, or null when silent.
class AudioCubit extends Cubit<String?> {
  AudioCubit(this._audio, {required double Function() volume})
    : _volume = volume,
      super(_audio.playing.value) {
    _audio.playing.addListener(_sync);
  }

  final AudioService _audio;

  /// Asked at every play, so it always follows the user's setting.
  final double Function() _volume;

  void _sync() => emit(_audio.playing.value);

  Future<void> toggle(String asset) =>
      state == asset ? _audio.stop() : _audio.play(asset, volume: _volume());

  Future<void> stop() => _audio.stop();

  @override
  Future<void> close() {
    _audio.playing.removeListener(_sync);
    return super.close();
  }
}
