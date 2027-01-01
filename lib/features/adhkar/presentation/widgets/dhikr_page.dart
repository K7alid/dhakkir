import 'package:flutter/material.dart';

import 'package:dhakkir/core/settings/settings_cubit.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:dhakkir/features/adhkar/domain/adhkar.dart';
import 'package:dhakkir/core/theme/theme.dart';

/// One dhikr at reading size: centred when it fits, scrolling when it does
/// not. A tap anywhere on it counts.
class DhikrPage extends StatelessWidget {
  const DhikrPage({
    super.key,
    required this.dhikr,
    required this.onTap,
    this.wide = false,
  });

  final Dhikr dhikr;
  final VoidCallback onTap;
  final bool wide;

  @override
  Widget build(BuildContext context) {
    final t = Tokens.of(context);
    final scale = context.select((SettingsCubit c) => c.state.textScale);
    final length = dhikr.text.length;
    final short = length < 170;
    final size =
        switch (length) {
          < 32 => 46.0,
          < 70 => 36.0,
          < 170 => 30.0,
          _ => 26.0,
        } +
        (wide ? 5 : 0);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      excludeFromSemantics: true,
      onTap: onTap,
      child: ShaderMask(
        blendMode: BlendMode.dstIn,
        shaderCallback: (r) => LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: const [
            Color(0x00000000),
            Color(0xFF000000),
            Color(0xFF000000),
            Color(0x00000000),
          ],
          stops: [0, 14 / r.height, 1 - 28 / r.height, 1],
        ).createShader(r),
        child: LayoutBuilder(
          builder: (context, box) => SingleChildScrollView(
            padding: const EdgeInsets.symmetric(vertical: 18),
            child: ConstrainedBox(
              constraints: BoxConstraints(
                minHeight: (box.maxHeight - 36).clamp(0, double.infinity),
              ),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: Insets.measure),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          dhikr.text,
                          textAlign: short ? TextAlign.center : TextAlign.start,
                          style: dhikrText(
                            size * scale,
                            color: t.ink,
                            height: 2,
                          ),
                        ),
                        if (dhikr.note != null) ...[
                          const SizedBox(height: 18),
                          Text(
                            dhikr.note!,
                            textAlign: short
                                ? TextAlign.center
                                : TextAlign.start,
                            style: uiText(14, color: t.inkSoft, height: 1.7),
                          ),
                        ],
                      ],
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
