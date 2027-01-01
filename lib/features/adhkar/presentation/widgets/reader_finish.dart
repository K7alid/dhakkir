import 'package:flutter/material.dart';

import 'package:dhakkir/core/art/mihrab_painter.dart';
import 'package:dhakkir/core/art/sky.dart';
import 'package:dhakkir/core/widgets/clock.dart';
import 'package:dhakkir/core/theme/theme.dart';
import 'package:dhakkir/features/adhkar/presentation/widgets/category_tile.dart';
import 'package:dhakkir/features/adhkar/presentation/cubit/reader_cubit.dart';

/// The last page: the light comes to rest under the keystone.
class ReaderFinish extends StatelessWidget {
  const ReaderFinish({
    super.key,
    required this.session,
    required this.onResume,
    required this.onRestart,
  });

  final ReaderState session;
  final ValueChanged<int> onResume;
  final VoidCallback onRestart;

  @override
  Widget build(BuildContext context) {
    final t = Tokens.of(context);
    final left = session.length - session.completed;
    final whole = left == 0;
    final now = uiNow();
    final still = MediaQuery.disableAnimationsOf(context);
    return LayoutBuilder(
      builder: (context, box) => SingleChildScrollView(
        child: ConstrainedBox(
          constraints: BoxConstraints(
            minHeight: box.maxHeight,
            minWidth: box.maxWidth,
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                TweenAnimationBuilder(
                  tween: Tween(begin: still ? .5 : .12, end: whole ? .5 : .3),
                  duration: Duration(milliseconds: still ? 0 : 1800),
                  curve: Curves.easeOutCubic,
                  builder: (context, p, _) => CustomPaint(
                    size: Size(232, (box.maxHeight * .5).clamp(220, 330)),
                    painter: MihrabPainter(
                      sky: Sky.at(now),
                      tokens: t,
                      dark: Theme.of(context).brightness == Brightness.dark,
                      progress: p,
                      moon: moonPhase(now),
                      footing: 44,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  whole ? 'تقبّل الله منك' : 'بقي ${arDhikrCount(left)}',
                  textAlign: TextAlign.center,
                  style: uiText(24, weight: 600, color: t.ink),
                ),
                const SizedBox(height: 6),
                Text(
                  whole
                      ? 'أتممت «${session.category.title}».'
                      : 'يمكنك أن تكمل من حيث توقفت.',
                  textAlign: TextAlign.center,
                  style: uiText(15, color: t.inkSoft, height: 1.7),
                ),
                const SizedBox(height: 26),
                Wrap(
                  alignment: WrapAlignment.center,
                  spacing: 12,
                  runSpacing: 12,
                  children: [
                    FilledButton(
                      onPressed: whole
                          ? () => Navigator.of(context).maybePop()
                          : () => onResume(session.firstUnfinished),
                      child: Text(
                        whole ? 'العودة إلى الأذكار' : 'إكمال ما بقي',
                      ),
                    ),
                    OutlinedButton(
                      onPressed: onRestart,
                      child: const Text('البدء من جديد'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
