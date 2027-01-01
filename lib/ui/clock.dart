import 'dart:async';

import 'package:flutter/widgets.dart';

/// The UI's idea of now; replaced in tests to draw any hour.
DateTime Function() uiNow = DateTime.now;

/// Rebuilds [builder] on a fixed beat, but only while it can be seen: the
/// timer stops whenever an ancestor [TickerMode] is off (hidden window,
/// other tab, covered route).
class Beat extends StatefulWidget {
  const Beat({
    super.key,
    this.every = const Duration(seconds: 1),
    required this.builder,
  });

  final Duration every;
  final Widget Function(BuildContext context, DateTime now) builder;

  @override
  State<Beat> createState() => _BeatState();
}

class _BeatState extends State<Beat> {
  Timer? _timer;

  void _sync(bool enabled) {
    if (enabled == (_timer != null)) return;
    _timer?.cancel();
    _timer = enabled
        ? Timer.periodic(widget.every, (_) => setState(() {}))
        : null;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync(TickerMode.of(context));
  }

  @override
  void didUpdateWidget(Beat old) {
    super.didUpdateWidget(old);
    if (old.every != widget.every) {
      _sync(false);
      _sync(TickerMode.of(context));
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.builder(context, uiNow());
}
