import 'dart:io';
import 'dart:ui' as ui;

import 'package:dhakkir/features/reminders/presentation/popup/popup_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> _font(String family, List<String> files) async {
  final loader = FontLoader(family);
  for (final f in files) {
    loader.addFont(
      File(
        'assets/fonts/$f',
      ).readAsBytes().then((b) => ByteData.sublistView(b)),
    );
  }
  await loader.load();
}

/// Set DHAKKIR_SHOTS to a directory to get PNGs of the card.
void main() {
  testWidgets('popup card grows with the dhikr, light and dark', (t) async {
    await t.runAsync(() async {
      await _font('Amiri', ['Amiri-Regular.ttf']);
      await _font('ReadexPro', ['ReadexPro.ttf']);
    });
    t.view.physicalSize = const Size(900, 1400);
    t.view.devicePixelRatio = 2;
    addTearDown(t.view.reset);
    final heights = <double>[];
    const long =
        'سُبْحَانَ اللَّهِ وَبِحَمْدِهِ عَدَدَ خَلْقِهِ وَرِضَا نَفْسِهِ '
        'وَزِنَةَ عَرْشِهِ وَمِدَادَ كَلِمَاتِهِ، سُبْحَانَ اللَّهِ الْعَظِيمِ';
    for (final (name, dark, text) in [
      (
        'light',
        false,
        'اللَّهُمَّ صَلِّ وَسَلِّمْ عَلَىٰ نَبِيِّنَا مُحَمَّدٍ',
      ),
      ('dark', true, long),
    ]) {
      final key = GlobalKey();
      await t.pumpWidget(
        MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: popupTheme(dark),
          home: Directionality(
            textDirection: TextDirection.rtl,
            child: Center(
              child: RepaintBoundary(
                key: key,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: PopupCard(
                    prompt: 'صلِّ على النبي ﷺ',
                    text: text,
                    dark: dark,
                    life: const AlwaysStoppedAnimation(0.3),
                    onClose: () {},
                    onQuiet: () {},
                    onOpen: () {},
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);
      heights.add(t.getSize(find.byType(PopupCard)).height);
      final dir = Platform.environment['DHAKKIR_SHOTS'];
      if (dir != null) {
        await t.runAsync(() async {
          final image =
              await (key.currentContext!.findRenderObject()
                      as RenderRepaintBoundary)
                  .toImage(pixelRatio: 2);
          final png = await image.toByteData(format: ui.ImageByteFormat.png);
          await File(
            '$dir/popup_$name.png',
          ).writeAsBytes(png!.buffer.asUint8List());
        });
      }
    }
    expect(heights[1], greaterThan(heights[0]));
  });
}
