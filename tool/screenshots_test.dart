// Redraws docs/screenshots with the real content:
//   flutter test tool/screenshots_test.dart
import 'dart:io';
import 'dart:ui' as ui;

import 'package:dhakkir/core/widgets/clock.dart';
import 'package:dhakkir/features/adhkar/presentation/screens/reader_screen.dart';
import 'package:dhakkir/features/reminders/domain/reminder_engine.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

import '../test/ui_support.dart';

const _phone = Size(412, 915), _desk = Size(1280, 800);
const _key = ValueKey('shot');

void main() {
  setUpAll(loadFonts);

  void shot(
    String name, {
    Size size = _phone,
    bool dark = false,
    int hour = 16,
    String? tab,
    int? category,
    int item = 0,
    int taps = 0,
  }) => testWidgets(name, (t) async {
    setView(t, size);
    debugDefaultTargetPlatformOverride = size == _phone
        ? TargetPlatform.android
        : TargetPlatform.linux;
    final now = DateTime(2027, 1, 12, hour, 24);
    uiNow = () => now;
    final (deps, _, _) = await makeApp(
      prefs: {
        'themeMode': dark ? 'dark' : 'light',
        'favorites': ['1', '27', '34'],
      },
      status: EngineStatus(
        nextFire: now.add(const Duration(minutes: 6, seconds: 18)),
      ),
    );
    await t.pumpWidget(RepaintBoundary(key: _key, child: app(deps)));
    await t.pump(const Duration(seconds: 3));
    if (tab != null) await t.tap(find.text(tab).last);
    if (category != null) {
      openReader(
        t.element(find.byType(Scaffold).first),
        deps.library.state.library.category(category)!,
        start: item,
      );
    }
    await t.pump();
    await t.pump(const Duration(seconds: 1));
    for (var i = 0; i < taps; i++) {
      await t.tapAt(size.center(Offset.zero));
      await t.pump(const Duration(milliseconds: 400));
    }
    final box = t.renderObject<RenderRepaintBoundary>(find.byKey(_key));
    await t.runAsync(() async {
      final image = await box.toImage(pixelRatio: 1.5);
      final png = await image.toByteData(format: ui.ImageByteFormat.png);
      File(
        'docs/screenshots/$name.png',
      ).writeAsBytesSync(png!.buffer.asUint8List());
    });
    await t.pumpWidget(const SizedBox());
    debugDefaultTargetPlatformOverride = null;
    uiNow = DateTime.now;
  });

  shot('home');
  shot('home_night', dark: true, hour: 21);
  shot('reader', category: 1, item: 16, taps: 37, hour: 18);
  shot('reminders', tab: 'التذكير');
  shot('library', tab: 'الأذكار', dark: true);
  shot('desktop', size: _desk, hour: 18);
}
