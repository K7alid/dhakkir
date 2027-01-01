import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:dhakkir/core/audio/audio_cubit.dart';
import 'package:dhakkir/core/audio/audio_service.dart';
import 'package:dhakkir/core/lifecycle/app_visibility.dart';
import 'package:dhakkir/core/settings/prefs_settings_repository.dart';
import 'package:dhakkir/core/settings/settings_cubit.dart';
import 'package:dhakkir/features/adhkar/data/asset_adhkar_repository.dart';
import 'package:dhakkir/features/adhkar/presentation/cubit/library_cubit.dart';
import 'package:dhakkir/features/reminders/data/asset_reminder_repository.dart';
import 'package:dhakkir/features/reminders/domain/reminder_engine.dart';
import 'package:dhakkir/features/reminders/presentation/cubit/reminders_cubit.dart';

/// The composition root: the one place that names concrete classes. A new
/// feature adds its repository and cubit here.
class AppDependencies {
  AppDependencies._({
    required this.settings,
    required this.audio,
    required this.library,
    required this.reminders,
  });

  final SettingsCubit settings;
  final AudioCubit audio;
  final LibraryCubit library;
  final RemindersCubit reminders;
  final AppVisibility visibility = AppVisibility();

  /// Loads everything and starts the reminders, so that they run from the very
  /// first launch.
  static Future<AppDependencies> create({
    required ReminderEngine engine,
    required AudioService audio,
    AssetBundle? assets,
  }) async {
    final bundle = assets ?? rootBundle;
    final prefs = await SharedPreferences.getInstance();
    final reminders = RemindersCubit(
      AssetReminderRepository(bundle, prefs),
      engine,
    );
    final library = LibraryCubit(AssetAdhkarRepository(bundle, prefs));
    await Future.wait([reminders.start(), library.load()]);
    return AppDependencies._(
      settings: SettingsCubit(PrefsSettingsRepository(prefs)),
      audio: AudioCubit(audio, volume: () => reminders.state.config.volume),
      library: library,
      reminders: reminders,
    );
  }

  Widget provideTo(Widget app) => MultiBlocProvider(
    providers: [
      BlocProvider.value(value: settings),
      BlocProvider.value(value: audio),
      BlocProvider.value(value: library),
      BlocProvider.value(value: reminders),
    ],
    child: app,
  );
}
