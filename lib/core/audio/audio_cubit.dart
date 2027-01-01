import 'package:flutter_bloc/flutter_bloc.dart';

import '../services/audio_service.dart';

/// State is the asset key of the clip being played, or null when silent.
class AudioCubit extends Cubit<String?> {
  AudioCubit(this._audio) : super(_audio.playing.value) {
    _audio.playing.addListener(_sync);
  }

  final AudioService _audio;

  void _sync() => emit(_audio.playing.value);

  Future<void> toggle(String asset, {double volume = 1}) =>
      state == asset ? _audio.stop() : _audio.play(asset, volume: volume);

  Future<void> stop() => _audio.stop();

  @override
  Future<void> close() {
    _audio.playing.removeListener(_sync);
    return super.close();
  }
}
