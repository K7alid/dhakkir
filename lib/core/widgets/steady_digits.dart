import 'package:flutter/material.dart';

import 'package:dhakkir/core/theme/theme.dart';

/// Digits in equal cells, so a running clock does not shiver.
class SteadyDigits extends StatelessWidget {
  const SteadyDigits(
    this.text, {
    super.key,
    required this.size,
    required this.color,
    this.weight = 300,
  });

  final String text;
  final double size;
  final double weight;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final style = uiText(size, weight: weight, color: color, height: 1.25);
    return Row(
      mainAxisSize: MainAxisSize.min,
      textDirection: TextDirection.ltr,
      children: [
        for (final ch in text.characters)
          SizedBox(
            width: size * (ch == ':' ? .28 : .55),
            child: Text(
              ch,
              textAlign: TextAlign.center,
              softWrap: false,
              overflow: TextOverflow.visible,
              textScaler: TextScaler.noScaling,
              style: style,
            ),
          ),
      ],
    );
  }
}
