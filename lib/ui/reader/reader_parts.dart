import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/app_controller.dart';
import '../../core/arabic.dart';
import '../../core/models/adhkar.dart';
import '../theme.dart';
import '../widgets/controls.dart';
import 'reader_session.dart';

/// How far through the category, one segment per dhikr.
class ReaderProgress extends StatelessWidget {
  const ReaderProgress(this.session, {super.key});

  final ReaderSession session;

  @override
  Widget build(BuildContext context) {
    final t = Tokens.of(context);
    final n = session.length;
    final gap = n > 30 ? 1.5 : 4.0;
    return ExcludeSemantics(
      child: SizedBox(
        height: 4,
        child: Row(
          children: [
            for (var i = 0; i < n; i++)
              Expanded(
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 220),
                  margin: EdgeInsetsDirectional.only(end: i == n - 1 ? 0 : gap),
                  decoration: BoxDecoration(
                    color: session.isComplete(i)
                        ? t.primary
                        : (i == session.index ? t.inkSoft : t.line),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class CopyButton extends StatelessWidget {
  const CopyButton(this.dhikr, {super.key});

  final Dhikr dhikr;

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: 'نسخ النص',
    icon: Icon(Icons.copy_rounded, size: 21, color: Tokens.of(context).ink),
    onPressed: () async {
      final bar = ScaffoldMessenger.of(context);
      await Clipboard.setData(ClipboardData(text: dhikr.text));
      bar
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text('نُسخ الذكر', textAlign: TextAlign.center),
            duration: Duration(milliseconds: 1400),
          ),
        );
    },
  );
}

/// Slider for the dhikr text size, with a small and a large letter at its ends.
class TextSizeSlider extends StatelessWidget {
  const TextSizeSlider({super.key});

  @override
  Widget build(BuildContext context) {
    final t = Tokens.of(context);
    final c = AppScope.of(context);
    Widget letter(double size) => ExcludeSemantics(
      child: Text('ذ', style: dhikrText(size, color: t.ink, height: 1.4)),
    );
    return Row(
      children: [
        letter(18),
        Expanded(
          child: Slider(
            value: c.textScale,
            min: .8,
            max: 1.8,
            divisions: 10,
            semanticFormatterCallback: (v) =>
                'حجم الخط ${arDigits((v * 100).round())} بالمئة',
            onChanged: c.setTextScale,
          ),
        ),
        letter(32),
      ],
    );
  }
}

void showTextSize(BuildContext context) => showModalBottomSheet<void>(
  context: context,
  barrierColor: Colors.transparent,
  elevation: 12,
  builder: (context) => SafeArea(
    child: Padding(
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: const [SectionTitle('حجم خط الذكر'), TextSizeSlider()],
      ),
    ),
  ),
);

/// Desktop: every dhikr of the category, for jumping around.
class ReaderIndex extends StatefulWidget {
  const ReaderIndex({super.key, required this.session, required this.onPick});

  final ReaderSession session;
  final ValueChanged<int> onPick;

  @override
  State<ReaderIndex> createState() => _ReaderIndexState();
}

class _ReaderIndexState extends State<ReaderIndex> {
  static const _row = 56.0;

  late final _scroll = ScrollController(
    initialScrollOffset: math.max(0, (widget.session.index - 3) * _row),
  );
  late var _at = widget.session.index;

  @override
  void didUpdateWidget(ReaderIndex old) {
    super.didUpdateWidget(old);
    final at = widget.session.index;
    if (at == _at) return;
    _at = at;
    WidgetsBinding.instance.addPostFrameCallback((_) => _follow(at));
  }

  /// Keeps the current line in view, moving only when it has to.
  void _follow(int at) {
    if (!mounted || !_scroll.hasClients) return;
    final p = _scroll.position;
    final top = at * _row;
    if (top >= p.pixels && top + 2 * _row <= p.pixels + p.viewportDimension) {
      return;
    }
    final to = (top - p.viewportDimension / 3).clamp(0.0, p.maxScrollExtent);
    MediaQuery.disableAnimationsOf(context)
        ? _scroll.jumpTo(to)
        : _scroll.animateTo(
            to,
            duration: const Duration(milliseconds: 260),
            curve: Curves.easeOutCubic,
          );
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = Tokens.of(context);
    final session = widget.session;
    return ListView.builder(
      controller: _scroll,
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 24),
      itemCount: session.length,
      itemBuilder: (context, i) {
        final on = i == session.index;
        final done = session.isComplete(i);
        return Material(
          color: on ? t.surface : t.surface.withValues(alpha: 0),
          borderRadius: BorderRadius.circular(Insets.radius),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            canRequestFocus: false,
            onTap: () => widget.onPick(i),
            child: SizedBox(
              height: _row,
              child: Row(
                children: [
                  SizedBox(
                    width: 48,
                    child: Center(
                      child: done
                          ? Icon(
                              Icons.check_rounded,
                              size: 20,
                              color: t.primary,
                            )
                          : Text(
                              arDigits(i + 1),
                              style: uiText(
                                14,
                                weight: on ? 600 : 400,
                                color: on ? t.ink : t.inkSoft,
                              ),
                            ),
                    ),
                  ),
                  Expanded(
                    child: Text(
                      session.category.items[i].text,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: dhikrText(17, color: on ? t.ink : t.inkSoft),
                    ),
                  ),
                  const SizedBox(width: 12),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
