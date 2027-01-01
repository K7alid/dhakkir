import 'dart:io';

import 'package:flutter/material.dart';

import 'core/app_controller.dart';
import 'core/data/adhkar_repository.dart';
import 'platform/android/android_audio.dart';
import 'platform/android/android_engine.dart';
import 'platform/desktop/desktop_audio.dart';
import 'platform/desktop/desktop_engine.dart';
import 'platform/desktop/desktop_host.dart';
import 'platform/desktop/popup_main.dart';
import 'ui/app.dart';

Future<void> main(List<String> args) async {
  // The desktop popup card is a short-lived second process, see popup_main.dart.
  if (args.firstOrNull == '--popup') return popupMain(args.sublist(1));

  WidgetsFlutterBinding.ensureInitialized();
  final repo = await AdhkarRepository.load();
  final desktop = Platform.isLinux || Platform.isWindows;
  final audio = desktop ? DesktopAudio() : AndroidAudio();
  final controller = await AppController.create(
    repo: repo,
    audio: audio,
    engine: desktop ? DesktopEngine(audio) : AndroidEngine(),
  );
  if (desktop) {
    await DesktopHost.start(controller, hidden: args.contains('--hidden'));
  }
  runApp(AppScope(controller: controller, child: const DhakkirApp()));
}
