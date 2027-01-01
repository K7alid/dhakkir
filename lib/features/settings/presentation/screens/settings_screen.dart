import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'package:dhakkir/features/reminders/presentation/cubit/reminders_cubit.dart';
import 'package:dhakkir/core/settings/settings_cubit.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:dhakkir/core/settings/app_settings.dart';
import 'package:dhakkir/core/settings/text_size_slider.dart';
import 'package:dhakkir/core/theme/theme.dart';
import 'package:dhakkir/core/widgets/controls.dart';
import 'package:dhakkir/features/reminders/presentation/widgets/permission_row.dart';

bool get isDesktop => switch (defaultTargetPlatform) {
  TargetPlatform.linux ||
  TargetPlatform.windows ||
  TargetPlatform.macOS => true,
  _ => false,
};

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final t = Tokens.of(context);
    final c = context.watch<RemindersCubit>();
    final s = context.watch<SettingsCubit>();
    final safe = MediaQuery.paddingOf(context);
    final wide = MediaQuery.sizeOf(context).width >= Insets.wide;
    const gap = SizedBox(height: 30);

    final look = [
      const SectionTitle('المظهر'),
      Choice<Appearance>(
        values: const {
          Appearance.system: 'مثل الجهاز',
          Appearance.light: 'فاتح',
          Appearance.dark: 'داكن',
        },
        value: s.state.appearance,
        onChanged: s.setAppearance,
      ),
      gap,
      const SectionTitle('حجم خط الذكر'),
      const TextSizeSlider(),
      const SizedBox(height: 4),
      ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 118),
        child: Center(
          child: Text(
            c.state.catalogue.first.text,
            textAlign: TextAlign.center,
            style: dhikrText(26 * s.state.textScale, color: t.ink),
          ),
        ),
      ),
    ];
    final system = [
      if (isDesktop) ...[
        const SectionTitle('الجهاز'),
        SwitchRow(
          title: 'التشغيل مع بدء الجهاز',
          hint: 'يعمل بهدوء بجانب الساعة دون أن يفتح نافذته',
          value: c.state.config.launchAtStartup,
          onChanged: (v) =>
              c.update(c.state.config.copyWith(launchAtStartup: v)),
        ),
        gap,
      ],
      if (c.state.engine.permissions.isNotEmpty) ...[
        const SectionTitle('أذونات الجهاز'),
        const PermissionList(),
        gap,
      ],
      const SectionTitle('عن ذَكِّر'),
      Text(
        'مذكّر صوتي بالأذكار يعمل في الخلفية، ومعه أبواب «حصن المسلم» للقراءة. '
        'لا حساب ولا إعلانات، ولا يحتاج إلى الإنترنت.',
        style: uiText(15, color: t.ink, height: 1.8),
      ),
      const SizedBox(height: 12),
      Text(
        'نصوص الأذكار من كتاب «حصن المسلم» للشيخ سعيد بن علي بن وهف القحطاني، '
        'وتسجيلاتها من موقع hisnmuslim.com، وبعض مقاطع التذكير من تطبيق «التقوى» '
        'مفتوح المصدر.',
        style: uiText(14, color: t.inkSoft, height: 1.8),
      ),
      Align(
        alignment: AlignmentDirectional.centerStart,
        child: TextButton(
          style: TextButton.styleFrom(padding: EdgeInsets.zero),
          onPressed: () =>
              showLicensePage(context: context, applicationName: 'ذَكِّر'),
          child: const Text('رخص الخطوط والمكتبات'),
        ),
      ),
    ];

    Widget column(List<Widget> children) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: children,
    );
    return ListView(
      padding: wide
          ? const EdgeInsets.fromLTRB(40, 32, 40, 40)
          : EdgeInsets.fromLTRB(Insets.page, safe.top + 16, Insets.page, 36),
      children: [
        Measure(
          max: wide ? 1120 : Insets.measure,
          child: column([
            Semantics(
              header: true,
              child: Text(
                'الإعدادات',
                style: uiText(24, weight: 600, color: t.ink),
              ),
            ),
            const SizedBox(height: 14),
            if (wide)
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: column(look)),
                  const SizedBox(width: 72),
                  Expanded(child: column(system)),
                ],
              )
            else ...[
              ...look,
              gap,
              ...system,
            ],
          ]),
        ),
      ],
    );
  }
}
