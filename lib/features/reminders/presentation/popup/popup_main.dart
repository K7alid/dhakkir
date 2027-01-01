import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:window_manager/window_manager.dart';

import 'package:dhakkir/features/reminders/presentation/popup/popup_card.dart';
import 'package:dhakkir/features/reminders/domain/popup_exit.dart';

/// Entry point of the short-lived popup process. The native runner has already
/// made the window frameless, unfocusable and (on Linux) transparent.
Future<void> popupMain(List<String> args) async {
  // Whatever happens to the animation or to the parent, no card is left over.
  Timer(const Duration(minutes: 5), () => exit(popupTimedOut));
  try {
    WidgetsFlutterBinding.ensureInitialized();
    final data = (jsonDecode(utf8.decode(base64Url.decode(args.first))) as Map)
        .cast<String, Object?>();
    final app = _PopupApp(
      prompt: data['prompt'] as String? ?? '',
      text: data['text'] as String? ?? '',
      seconds: (data['seconds'] as num?)?.toInt() ?? 8,
      dark: data['dark'] as bool? ?? false,
    );
    await windowManager.ensureInitialized();
    runApp(app);
  } catch (_) {
    exit(1);
  }
}

class _PopupApp extends StatefulWidget {
  const _PopupApp({
    required this.prompt,
    required this.text,
    required this.seconds,
    required this.dark,
  });

  final String prompt;
  final String text;
  final int seconds;
  final bool dark;

  @override
  State<_PopupApp> createState() => _PopupAppState();
}

class _PopupAppState extends State<_PopupApp> with TickerProviderStateMixin {
  /// Room around the card for its shadow, where the window is transparent.
  static final double _margin = Platform.isLinux ? 16 : 0;

  final _card = GlobalKey();
  late final _life = AnimationController(
    vsync: this,
    duration: Duration(seconds: widget.seconds.clamp(2, 120)),
  );
  late final _entrance = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 240),
    reverseDuration: const Duration(milliseconds: 160),
  );
  bool _closing = false;

  @override
  void initState() {
    super.initState();
    _life.addStatusListener((s) {
      if (s == AnimationStatus.completed) _close(popupTimedOut);
    });
    WidgetsBinding.instance.addPostFrameCallback((_) => _place());
  }

  /// Fits the window to the card, moves it to the top right corner of the
  /// primary work area, then lets the card in.
  Future<void> _place() async {
    try {
      final card = _card.currentContext!.size!;
      final size = Size(card.width + _margin * 2, card.height + _margin * 2);
      await windowManager.setSize(size);
      await windowManager.setAlignment(Alignment.topRight);
      final at = await windowManager.getPosition();
      final gap = 16 - _margin;
      await windowManager.setPosition(at + Offset(-gap, gap));
    } catch (_) {
      // A badly placed card still reminds.
    }
    // window_manager's show() always takes the focus on Windows, so the
    // runner shows the card itself.
    if (Platform.isWindows) {
      await const MethodChannel('dhakkir/window').invokeMethod('showPopup');
    }
    if (!mounted) return;
    unawaited(_entrance.forward());
    unawaited(_life.forward());
  }

  Future<void> _close(int code) async {
    if (_closing) return;
    _closing = true;
    _life.stop();
    await _entrance.reverse();
    exit(code);
  }

  @override
  Widget build(BuildContext context) {
    final slide = CurvedAnimation(
      parent: _entrance,
      curve: Curves.easeOutCubic,
    );
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: popupTheme(widget.dark),
      color: Colors.transparent,
      home: Directionality(
        textDirection: TextDirection.rtl,
        child: Material(
          type: MaterialType.transparency,
          child: OverflowBox(
            alignment: Alignment.topCenter,
            minHeight: 0,
            maxHeight: 640,
            minWidth: PopupCard.width + _margin * 2,
            maxWidth: PopupCard.width + _margin * 2,
            child: Padding(
              padding: EdgeInsets.all(_margin),
              child: FadeTransition(
                opacity: slide,
                child: SlideTransition(
                  position: Tween(
                    begin: const Offset(0, -0.08),
                    end: Offset.zero,
                  ).animate(slide),
                  child: MouseRegion(
                    onEnter: (_) {
                      if (!_closing) _life.stop();
                    },
                    onExit: (_) {
                      if (!_closing && _entrance.value > 0) _life.forward();
                    },
                    child: PopupCard(
                      key: _card,
                      prompt: widget.prompt,
                      text: widget.text,
                      dark: widget.dark,
                      // Windows rounds the window itself, without alpha.
                      radius: Platform.isWindows ? 0 : 20,
                      life: _life,
                      onClose: () => _close(popupDismissed),
                      onQuiet: () => _close(popupPauseHour),
                      onOpen: () => _close(popupOpenApp),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
