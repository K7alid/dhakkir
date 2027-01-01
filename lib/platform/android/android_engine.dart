import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../core/models/adhkar.dart';
import '../../core/models/reminder_config.dart';
import '../../core/services/reminder_engine.dart';

class AndroidEngine implements ReminderEngine {
  
  final _status = ValueNotifier(const EngineStatus());
  final _open = StreamController<String>.broadcast();
  @override
  ValueListenable<EngineStatus> get status => _status;
  @override
  Stream<String> get onOpenReminder => _open.stream;
  @override
  Future<void> init() async {}
  @override
  Future<void> apply(ReminderConfig config, List<Reminder> catalogue) async =>
      _status.value = EngineStatus(nextFire: config.nextFire(DateTime.now()));
  @override
  Future<void> fireNow([String? reminderId]) async {}
  @override
  Future<void> pauseUntil(DateTime? until) async {}
  @override
  Future<void> requestPermission(EnginePermission permission) async {}
  @override
  Future<void> refresh() async {}
}
