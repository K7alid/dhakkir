import 'dart:async';
import 'dart:ffi';
import 'dart:io';

import 'package:ffi/ffi.dart';
import 'package:flutter/foundation.dart';

import 'package:dhakkir/core/audio/audio_service.dart';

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
      ],
    ),
  ];

  /// Tries the players in order. One that is missing, or that fails at once
  /// (cannot decode the file), hands over to the next.
  Future<void> _playLinux(
    String asset,
    String file,
    double volume,
    int serial, [
    int from = 0,
  ]) async {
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
      unawaited(
        p.exitCode.then((code) async {
          if (serial != _serial) return;
          _process = null;
          if (code != 0 && started.elapsed < const Duration(seconds: 1)) {
            await _playLinux(asset, file, volume, serial, i + 1);
          } else {
            _playing.value = null;
          }
        }),
      );
      return;
    }
    if (serial == _serial) _playing.value = null;
  }

  void _playMci(String asset, String file, double volume, int serial) {
    final mci = _mci ??= _Mci();
    final opened =
        mci.send(
          'open "${mci.shortPath(file)}" type mpegvideo alias dhakkir',
        ) !=
        null;
    if (!opened) return;
    mci.send('setaudio dhakkir volume to ${(volume * 1000).round()}');
    if (mci.send('play dhakkir') == null) return _closeMci();
    _playing.value = asset;
    _poll = Timer.periodic(const Duration(milliseconds: 250), (_) {
      if (serial == _serial && mci.busy('dhakkir')) {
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

typedef _SendNative =
    Uint32 Function(Pointer<Utf16>, Pointer<Utf16>, Uint32, IntPtr);
typedef _SendDart = int Function(Pointer<Utf16>, Pointer<Utf16>, int, int);
typedef _CommandNative =
    Uint32 Function(Uint32, Uint32, UintPtr, Pointer<Void>);
typedef _CommandDart = int Function(int, int, int, Pointer<Void>);
typedef _ShortPathNative =
    Uint32 Function(Pointer<Utf16>, Pointer<Utf16>, Uint32);
typedef _ShortPathDart = int Function(Pointer<Utf16>, Pointer<Utf16>, int);

/// MCI_STATUS_PARMS.
final class _StatusParms extends Struct {
  @UintPtr()
  external int callback;
  @UintPtr()
  external int result;
  @Uint32()
  external int item;
  @Uint32()
  external int track;
}

class _Mci {
  static final _winmm = DynamicLibrary.open('winmm.dll');
  final _send = _winmm.lookupFunction<_SendNative, _SendDart>('mciSendStringW');
  final _command = _winmm.lookupFunction<_CommandNative, _CommandDart>(
    'mciSendCommandW',
  );
  final _device = _winmm
      .lookupFunction<
        Uint32 Function(Pointer<Utf16>),
        int Function(Pointer<Utf16>)
      >('mciGetDeviceIDW');
  final _shortPath = DynamicLibrary.open(
    'kernel32.dll',
  ).lookupFunction<_ShortPathNative, _ShortPathDart>('GetShortPathNameW');

  /// Whether [alias] is open and has not stopped yet. Asked by number, since
  /// the mode names in MCI's text replies may be translated.
  bool busy(String alias) {
    const mciStatus = 0x814, statusItem = 0x100, statusMode = 4;
    const modeStop = 525;
    final name = alias.toNativeUtf16();
    final parms = calloc<_StatusParms>();
    try {
      final id = _device(name);
      if (id == 0) return false;
      parms.ref.item = statusMode;
      return _command(id, mciStatus, statusItem, parms.cast()) == 0 &&
          parms.ref.result != modeStop;
    } finally {
      malloc.free(name);
      calloc.free(parms);
    }
  }

  /// MCI refuses long file names, so those go in their 8.3 form if they have
  /// one.
  String shortPath(String file) {
    const length = 1024;
    if (file.length < 120) return file;
    final long = file.toNativeUtf16();
    final short = calloc<Uint16>(length).cast<Utf16>();
    try {
      final n = _shortPath(long, short, length);
      return n > 0 && n < length ? short.toDartString() : file;
    } finally {
      malloc.free(long);
      calloc.free(short);
    }
  }

  /// The reply of an MCI command, or null when it failed.
  String? send(String command) {
    const length = 128;
    final text = command.toNativeUtf16();
    final reply = calloc<Uint16>(length).cast<Utf16>();
    try {
      return _send(text, reply, length, 0) == 0 ? reply.toDartString() : null;
    } finally {
      malloc.free(text);
      calloc.free(reply);
    }
  }
}
