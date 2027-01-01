import 'dart:async';
import 'dart:ffi';
import 'dart:io';

import 'package:ffi/ffi.dart';
import 'package:flutter/foundation.dart';

import '../../core/services/audio_service.dart';

/// Plays bundled clips with what the OS already has: a command line player on
/// Linux, MCI on Windows.
class DesktopAudio implements AudioService {
  final _playing = ValueNotifier<String?>(null);
  Process? _process;
  _Mci? _mci;
  Timer? _poll;
  int _serial = 0;

  @override
  ValueListenable<String?> get playing => _playing;

  @override
  Future<void> play(String asset, {double volume = 1}) async {
    await stop();
    final serial = ++_serial;
    final file = [
      File(Platform.resolvedExecutable).parent.path,
      'data',
      'flutter_assets',
      ...asset.split('/'),
    ].join(Platform.pathSeparator);
    if (!File(file).existsSync()) return;
    final v = volume.clamp(0.0, 1.0);
    if (Platform.isWindows) {
      _playMci(asset, file, v, serial);
    } else {
      await _playLinux(asset, file, v, serial);
    }
  }

  @override
  Future<void> stop() async {
    _serial++;
    _process?.kill();
    _process = null;
    _closeMci();
    _playing.value = null;
  }

  static List<(String, List<String>)> _players(String file, double v) => [
        ('pw-play', ['--volume=$v', file]),
        ('paplay', ['--volume=${(v * 65536).round()}', file]),
        ('gst-play-1.0', ['-q', '--no-interactive', '--volume=$v', file]),
        (
          'ffplay',
          [
            '-nodisp',
            '-autoexit',
            '-loglevel',
            'quiet',
            '-volume',
            '${(v * 100).round()}',
            file,
          ]
        ),
      ];

  /// Tries the players in order. One that is missing, or that fails at once
  /// (cannot decode the file), hands over to the next.
  Future<void> _playLinux(
      String asset, String file, double volume, int serial,
      [int from = 0]) async {
    final players = _players(file, volume);
    for (var i = from; i < players.length; i++) {
      final Process p;
      try {
        p = await Process.start(players[i].$1, players[i].$2);
      } on ProcessException {
        continue;
      }
      if (serial != _serial) {
        p.kill();
        return;
      }
      p.stdout.drain<void>().ignore();
      p.stderr.drain<void>().ignore();
      _process = p;
      _playing.value = asset;
      final started = Stopwatch()..start();
      unawaited(p.exitCode.then((code) async {
        if (serial != _serial) return;
        _process = null;
        if (code != 0 && started.elapsed < const Duration(seconds: 1)) {
          await _playLinux(asset, file, volume, serial, i + 1);
        } else {
          _playing.value = null;
        }
      }));
      return;
    }
    if (serial == _serial) _playing.value = null;
  }

  void _playMci(String asset, String file, double volume, int serial) {
    final mci = _mci ??= _Mci();
    final opened = mci.send('open "$file" type mpegvideo alias dhakkir') != null;
    if (!opened) return;
    mci.send('setaudio dhakkir volume to ${(volume * 1000).round()}');
    if (mci.send('play dhakkir') == null) return _closeMci();
    _playing.value = asset;
    _poll = Timer.periodic(const Duration(milliseconds: 250), (_) {
      if (serial == _serial && mci.send('status dhakkir mode') == 'playing') {
        return;
      }
      _closeMci();
      _playing.value = null;
    });
  }

  void _closeMci() {
    _poll?.cancel();
    _poll = null;
    _mci?.send('close dhakkir');
  }
}

typedef _SendNative = Uint32 Function(
    Pointer<Utf16>, Pointer<Utf16>, Uint32, IntPtr);
typedef _SendDart = int Function(Pointer<Utf16>, Pointer<Utf16>, int, int);

class _Mci {
  final _SendDart _send = DynamicLibrary.open('winmm.dll')
      .lookupFunction<_SendNative, _SendDart>('mciSendStringW');

  /// The reply of an MCI command, or null when it failed.
  String? send(String command) {
    const length = 128;
    final text = command.toNativeUtf16();
    final reply = calloc<Uint16>(length).cast<Utf16>();
    try {
      return _send(text, reply, length, 0) == 0 ? reply.toDartString() : null;
    } finally {
      calloc.free(text);
      calloc.free(reply);
    }
  }
}
