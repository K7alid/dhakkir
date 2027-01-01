import 'package:flutter/material.dart';

import '../../core/app_controller.dart';
import '../../core/arabic.dart';
import '../art/arch.dart';
import '../theme.dart';

/// Centres its child and stops it growing past a comfortable measure.
class Measure extends StatelessWidget {
  const Measure({super.key, this.max = Insets.measure, required this.child});

  final double max;
  final Widget child;

  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.topCenter,
    heightFactor: 1,
    child: ConstrainedBox(
      constraints: BoxConstraints(maxWidth: max),
      child: child,
    ),
  );
}

/// For a text button whose label should end on the page margin.
final flushEnd = TextButton.styleFrom(
  padding: const EdgeInsetsDirectional.only(start: 12),
);

class SectionTitle extends StatelessWidget {
  const SectionTitle(this.text, {super.key, this.trailing, this.hint});

  final String text;
  final String? hint;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final t = Tokens.of(context);
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 48),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Semantics(
                  header: true,
                  child: Text(
                    text,
                    style: uiText(17, weight: 600, color: t.ink),
                  ),
                ),
                if (hint != null)
                  Text(hint!, style: uiText(13, color: t.inkSoft)),
              ],
            ),
          ),
          if (trailing != null) trailing!,
        ],
      ),
    );
  }
}

/// A row of equal choices, one of them on.
class Choice<T> extends StatelessWidget {
  const Choice({
    super.key,
    required this.values,
    required this.value,
    required this.onChanged,
  });

  final Map<T, String> values;
  final T value;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    final t = Tokens.of(context);
    return Container(
      decoration: BoxDecoration(
        color: t.surface,
        border: Border.all(color: t.line),
        borderRadius: BorderRadius.circular(Insets.radius),
      ),
      child: Row(
        children: [
          for (final e in values.entries)
            Expanded(
              child: ChoiceTile(
                selected: e.key == value,
                onTap: () => onChanged(e.key),
                child: Text(e.value, textAlign: TextAlign.center),
              ),
            ),
        ],
      ),
    );
  }
}

/// A tappable block that fills with lapis when chosen.
class ChoiceTile extends StatelessWidget {
  const ChoiceTile({
    super.key,
    required this.selected,
    required this.onTap,
    required this.child,
    this.minHeight = 48,
    this.outlined = false,
  });

  final bool selected;
  final VoidCallback onTap;
  final Widget child;
  final double minHeight;
  final bool outlined;

  @override
  Widget build(BuildContext context) {
    final t = Tokens.of(context);
    final color = selected ? t.onPrimary : t.ink;
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: selected
            ? t.primary
            : t.surface.withValues(alpha: outlined ? 1 : 0),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(Insets.radius - 1),
          side: outlined && !selected
              ? BorderSide(color: t.line)
              : BorderSide.none,
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: minHeight),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
              child: Center(
                widthFactor: 1,
                heightFactor: 1,
                child: DefaultTextStyle.merge(
                  style: uiText(15, weight: selected ? 600 : 400, color: color),
                  child: child,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class SwitchRow extends StatelessWidget {
  const SwitchRow({
    super.key,
    required this.title,
    this.hint,
    required this.value,
    required this.onChanged,
  });

  final String title;
  final String? hint;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final t = Tokens.of(context);
    return SwitchListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(title, style: uiText(16, weight: 500, color: t.ink)),
      subtitle: hint == null
          ? null
          : Text(hint!, style: uiText(13, color: t.inkSoft)),
      value: value,
      onChanged: onChanged,
    );
  }
}

/// Plays one bundled clip and turns into a stop button meanwhile.
class PlayButton extends StatelessWidget {
  const PlayButton({
    super.key,
    required this.asset,
    required this.label,
    this.color,
  });

  final String asset;
  final String label;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final c = AppScope.of(context);
    final t = Tokens.of(context);
    return ValueListenableBuilder(
      valueListenable: c.audio.playing,
      builder: (context, playing, _) {
        final on = playing == asset;
        return IconButton(
          tooltip: on ? 'إيقاف الصوت' : label,
          onPressed: () => on
              ? c.audio.stop()
              : c.audio.play(asset, volume: c.config.volume),
          icon: Icon(
            on ? Icons.stop_rounded : Icons.play_arrow_rounded,
            size: 28,
            color: color ?? (on ? t.accent : t.primary),
          ),
        );
      },
    );
  }
}

/// A small arch holding a number: how many adhkar a category has.
class ArchBadge extends StatelessWidget {
  const ArchBadge(this.number, {super.key, this.active = false});

  final int number;
  final bool active;

  @override
  Widget build(BuildContext context) {
    final t = Tokens.of(context);
    return ExcludeSemantics(
      child: CustomPaint(
        size: const Size(34, 42),
        painter: _BadgePainter(
          active ? t.primary : t.surface,
          active ? t.primary : t.line,
        ),
        child: SizedBox(
          width: 34,
          height: 42,
          child: Align(
            alignment: const Alignment(0, .42),
            child: Text(
              arDigits(number),
              textScaler: TextScaler.noScaling,
              style: uiText(
                14,
                weight: 600,
                height: 1,
                color: active ? t.onPrimary : t.primary,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _BadgePainter extends CustomPainter {
  const _BadgePainter(this.fill, this.edge);

  final Color fill;
  final Color edge;

  @override
  void paint(Canvas canvas, Size size) {
    final p = Arch((Offset.zero & size).deflate(1)).outline();
    canvas.drawPath(p, Paint()..color = fill);
    canvas.drawPath(
      p,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..strokeJoin = StrokeJoin.round
        ..color = edge,
    );
  }

  @override
  bool shouldRepaint(_BadgePainter old) => old.fill != fill || old.edge != edge;
}
