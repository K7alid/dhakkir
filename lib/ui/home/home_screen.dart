import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/app_controller.dart';
import '../clock.dart';
import '../theme.dart';
import 'home_arch.dart';
import 'home_sections.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, required this.onEditReminders});

  final VoidCallback onEditReminders;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _flash = ValueNotifier(0);

  @override
  void dispose() {
    _flash.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) =>
        box.maxWidth >= 740 ? _wide(context, box) : _narrow(context, box),
  );

  Widget _narrow(BuildContext context, BoxConstraints box) {
    final safe = MediaQuery.paddingOf(context);
    final width = math.min(box.maxWidth - 2 * Insets.page, 460.0);
    final height = math.min(
      width * 1.24,
      math.max(330.0, (box.maxHeight - safe.top) * .6),
    );
    return ListView(
      padding: EdgeInsets.fromLTRB(Insets.page, safe.top + 6, Insets.page, 32),
      children: [
        // Laid out upwards so that the arch paints first: its light falls on
        // the wall behind the header, not over it.
        Column(
          verticalDirection: VerticalDirection.up,
          children: [
            SizedBox(
              width: width,
              height: height,
              child: HomeArch(flash: _flash),
            ),
            const PermissionNotice(),
            const SizedBox(height: 4),
            const _MasterSwitch(name: true),
          ],
        ),
        const SizedBox(height: 14),
        _Actions(onFired: () => _flash.value++),
        const SizedBox(height: 28),
        Repeating(onEdit: widget.onEditReminders),
        const SizedBox(height: 24),
        const Suggested(),
      ],
    );
  }

  Widget _wide(BuildContext context, BoxConstraints box) {
    final height = math.min(box.maxHeight - 56, 820.0);
    final width = math.min(height * .78, box.maxWidth * .48);
    return Row(
      children: [
        const SizedBox(width: 40),
        SizedBox(
          width: width,
          child: Center(
            child: SizedBox(
              height: math.min(height, width * 1.34),
              child: HomeArch(flash: _flash),
            ),
          ),
        ),
        const SizedBox(width: 56),
        Expanded(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: ListView(
                shrinkWrap: true,
                padding: const EdgeInsets.symmetric(vertical: 36),
                children: [
                  const _MasterSwitch(name: false),
                  const SizedBox(height: 12),
                  const PermissionNotice(),
                  _Actions(onFired: () => _flash.value++),
                  const SizedBox(height: 32),
                  Repeating(onEdit: widget.onEditReminders),
                  const SizedBox(height: 28),
                  const Suggested(),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(width: 40),
      ],
    );
  }
}

class _MasterSwitch extends StatelessWidget {
  const _MasterSwitch({required this.name});

  /// Phones show the app's name here; desktops have it on the rail.
  final bool name;

  @override
  Widget build(BuildContext context) {
    final t = Tokens.of(context);
    final c = AppScope.of(context);
    final on = c.config.enabled;
    void set(bool v) => c.updateConfig(c.config.copyWith(enabled: v));
    return ValueListenableBuilder(
      valueListenable: c.engine.status,
      builder: (context, status, _) {
        final paused = status.pausedUntil?.isAfter(uiNow()) ?? false;
        final state = !on
            ? 'التذكير متوقف'
            : (paused ? 'صامت مؤقتًا' : 'التذكير يعمل');
        return _row(t, state, on, set);
      },
    );
  }

  Widget _row(Tokens t, String state, bool on, ValueChanged<bool> set) => Row(
    children: [
      Expanded(
        child: name
            ? Semantics(
                header: true,
                label: 'ذكّر',
                excludeSemantics: true,
                child: Text(
                  'ذَكِّر',
                  style: dhikrText(30, color: t.ink, height: 1.7),
                ),
              )
            : Text(state, style: uiText(24, weight: 600, color: t.ink)),
      ),
      if (name) Text(state, style: uiText(13.5, weight: 500, color: t.inkSoft)),
      const SizedBox(width: 10),
      Semantics(
        label: 'التذكير',
        child: Switch(value: on, onChanged: set),
      ),
    ],
  );
}

class _Actions extends StatelessWidget {
  const _Actions({required this.onFired});

  final VoidCallback onFired;

  @override
  Widget build(BuildContext context) {
    final c = AppScope.of(context);
    if (!c.config.enabled) {
      return FilledButton(
        onPressed: () => c.updateConfig(c.config.copyWith(enabled: true)),
        child: const Text('تشغيل التذكير'),
      );
    }
    return ValueListenableBuilder(
      valueListenable: c.engine.status,
      builder: (context, status, _) {
        final paused = status.pausedUntil?.isAfter(uiNow()) ?? false;
        Widget label(String s) =>
            FittedBox(fit: BoxFit.scaleDown, child: Text(s, maxLines: 1));
        return Row(
          children: [
            Expanded(
              child: FilledButton(
                onPressed: () {
                  HapticFeedback.lightImpact();
                  onFired();
                  c.engine.fireNow();
                },
                child: label('ذكّرني الآن'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: OutlinedButton(
                onPressed: () => c.engine.pauseUntil(
                  paused ? null : uiNow().add(const Duration(hours: 1)),
                ),
                child: label(paused ? 'استئناف التذكير' : 'صمت لساعة'),
              ),
            ),
          ],
        );
      },
    );
  }
}
