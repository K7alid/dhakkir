import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:dhakkir/core/settings/settings_cubit.dart';
import 'package:dhakkir/core/theme/theme.dart';
import 'package:dhakkir/core/utils/arabic.dart';
import 'package:dhakkir/core/widgets/controls.dart';

/// Slider for the dhikr text size, with a small and a large letter at its ends.
class TextSizeSlider extends StatelessWidget {
  const TextSizeSlider({super.key});

  @override
  Widget build(BuildContext context) {
    final t = Tokens.of(context);
    final c = context.watch<SettingsCubit>();
    Widget letter(double size) => ExcludeSemantics(
      child: Text('ذ', style: dhikrText(size, color: t.ink, height: 1.4)),
    );
    return Row(
      children: [
        letter(18),
        Expanded(
          child: Slider(
            value: c.state.textScale,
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
