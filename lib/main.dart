import 'dart:io';

import 'package:flutter/material.dart';

import 'package:dhakkir/app/app.dart';
import 'package:dhakkir/app/dependencies.dart';
import 'package:dhakkir/app/desktop/desktop_host.dart';
import 'package:dhakkir/core/audio/android_audio.dart';
import 'package:dhakkir/core/audio/desktop_audio.dart';
import 'package:dhakkir/features/reminders/data/android_engine.dart';
import 'package:dhakkir/features/reminders/data/desktop_engine.dart';
import 'package:dhakkir/features/reminders/presentation/popup/popup_main.dart';

Future<void> main(List<String> args) async {
  // The desktop popup card is a short-lived second process, see popup_main.dart.
  if (args.firstOrNull == '--popup') return popupMain(args.sublist(1));

  WidgetsFlutterBinding.ensureInitialized();
  final AppDependencies deps;
  if (Platform.isAndroid) {
    deps = await AppDependencies.create(
      engine: AndroidEngine(),
      audio: AndroidAudio(),
    );
  } else {
    final audio = DesktopAudio();
    final engine = DesktopEngine(audio);
    deps = await AppDependencies.create(engine: engine, audio: audio);
    await DesktopHost.start(deps, engine, hidden: args.contains('--hidden'));
  }
  runApp(deps.provideTo(DhakkirApp(visibility: deps.visibility)));
}
