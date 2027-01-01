import 'dart:async';
import 'dart:convert';

import 'package:dhakkir/core/app_controller.dart';
import 'package:dhakkir/core/data/adhkar_repository.dart';
import 'package:dhakkir/core/models/adhkar.dart';
import 'package:dhakkir/core/models/reminder_config.dart';
import 'package:dhakkir/core/services/audio_service.dart';
import 'package:dhakkir/core/services/reminder_engine.dart';
import 'package:dhakkir/ui/app.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class FakeAudio implements AudioService {
  final _playing = ValueNotifier<String?>(null);
  @override
  ValueListenable<String?> get playing => _playing;
  @override
  Future<void> play(String asset, {double volume = 1}) async =>
      _playing.value = asset;
  @override
  Future<void> stop() async => _playing.value = null;
}

class FakeEngine implements ReminderEngine {
  FakeEngine([EngineStatus status = const EngineStatus()])
    : status = ValueNotifier(status);

  final applied = <ReminderConfig>[];
  final requested = <EnginePermission>[];
  final opens = StreamController<String>.broadcast();
  int fired = 0;
  int refreshed = 0;

  @override
  final ValueNotifier<EngineStatus> status;
  @override
  Stream<String> get onOpenReminder => opens.stream;
  @override
  Future<void> init() async {}
  @override
  Future<void> apply(ReminderConfig config, List<Reminder> catalogue) async =>
      applied.add(config);
  @override
  Future<void> fireNow([String? reminderId]) async => fired++;
  @override
  Future<void> pauseUntil(DateTime? until) async => status.value = EngineStatus(
    nextFire: status.value.nextFire,
    pausedUntil: until,
    permissions: status.value.permissions,
  );
  @override
  Future<void> requestPermission(EnginePermission permission) async =>
      requested.add(permission);
  @override
  Future<void> refresh() async => refreshed++;
}

/// Registers the bundled fonts, which widget tests otherwise replace with
/// boxes, so that layout is measured with real Arabic metrics.
Future<void> loadFonts() async {
  TestWidgetsFlutterBinding.ensureInitialized();
  final manifest =
      jsonDecode(await rootBundle.loadString('FontManifest.json')) as List;
  for (final family in manifest.cast<Map>()) {
    final loader = FontLoader(family['family'] as String);
    for (final f in (family['fonts'] as List).cast<Map>()) {
      loader.addFont(rootBundle.load(f['asset'] as String));
    }
    await loader.load();
  }
}

Future<AdhkarRepository> loadRepo() => AdhkarRepository.load();

Future<(AppController, FakeEngine, FakeAudio)> makeController(
  AdhkarRepository repo, {
  EngineStatus status = const EngineStatus(),
  bool onboarded = true,
  ReminderConfig? config,
  Map<String, Object> prefs = const {},
}) async {
  SharedPreferences.setMockInitialValues({
    'onboarded': onboarded,
    if (config != null) 'reminderConfig': config.encode(),
    ...prefs,
  });
  final engine = FakeEngine(status);
  final audio = FakeAudio();
  final c = await AppController.create(
    repo: repo,
    engine: engine,
    audio: audio,
  );
  return (c, engine, audio);
}

void setView(WidgetTester tester, Size size, {double textScale = 1}) {
  tester.view
    ..physicalSize = size
    ..devicePixelRatio = 1;
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearAllTestValues);
}

Widget app(AppController c) =>
    AppScope(controller: c, child: const DhakkirApp());
