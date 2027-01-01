import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:dhakkir/features/reminders/domain/reminder.dart';
import 'package:dhakkir/features/reminders/domain/reminder_config.dart';
import 'package:dhakkir/features/reminders/domain/reminder_engine.dart';
import 'package:dhakkir/features/reminders/domain/reminder_repository.dart';

@immutable
class RemindersState {
  const RemindersState({
    this.config = const ReminderConfig(),
    this.catalogue = const [],
    this.engine = const EngineStatus(),
  });

  final ReminderConfig config;
  final List<Reminder> catalogue;
  final EngineStatus engine;

  bool get isPaused => engine.pausedUntil != null;

  List<Reminder> get selected => [
    for (final r in catalogue)
      if (config.reminderIds.contains(r.id)) r,
  ];

  RemindersState copyWith({ReminderConfig? config, EngineStatus? engine}) =>
      RemindersState(
        config: config ?? this.config,
        catalogue: catalogue,
        engine: engine ?? this.engine,
      );
}

/// Owns the reminder settings and mirrors what the platform engine reports.
class RemindersCubit extends Cubit<RemindersState> {
  RemindersCubit(this._repository, this._engine)
    : super(const RemindersState());

  final ReminderRepository _repository;
  final ReminderEngine _engine;

  Stream<String> get onOpenReminder => _engine.onOpenReminder;

  /// Starts delivery. Runs on every launch, the first one included.
  Future<void> start() async {
    final catalogue = await _repository.catalogue();
    emit(
      RemindersState(
        config: await _repository.loadConfig(),
        catalogue: catalogue,
        engine: _engine.status.value,
      ),
    );
    _engine.status.addListener(_syncEngine);
    await _engine.init();
    await _engine.apply(state.config, catalogue);
  }

  void _syncEngine() => emit(state.copyWith(engine: _engine.status.value));

  Future<void> update(ReminderConfig config) async {
    emit(state.copyWith(config: config));
    await _repository.saveConfig(config);
    await _engine.apply(config, state.catalogue);
  }

  Future<void> remindNow([String? id]) => _engine.fireNow(id);

  Future<void> pauseFor(Duration duration) =>
      _engine.pauseUntil(DateTime.now().add(duration));

  Future<void> resume() => _engine.pauseUntil(null);

  Future<void> requestPermission(EnginePermission permission) =>
      _engine.requestPermission(permission);

  Future<void> refresh() => _engine.refresh();

  @override
  Future<void> close() {
    _engine.status.removeListener(_syncEngine);
    return super.close();
  }
}
