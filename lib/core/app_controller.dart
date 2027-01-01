import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'data/adhkar_repository.dart';
import 'models/reminder_config.dart';
import 'services/audio_service.dart';
import 'services/reminder_engine.dart';

/// App-wide state: user settings plus the services the UI talks to.
class AppController extends ChangeNotifier {
  AppController._(this._prefs, this.repo, this.engine, this.audio);

  final SharedPreferences _prefs;
  final AdhkarRepository repo;
  final ReminderEngine engine;
  final AudioService audio;

  late ReminderConfig _config;
  ReminderConfig get config => _config;

  late ThemeMode _themeMode;
  ThemeMode get themeMode => _themeMode;

  /// Multiplier for dhikr text only, 0.8..1.8.
  late double _textScale;
  double get textScale => _textScale;

  late Set<int> _favorites;
  Set<int> get favorites => _favorites;

  bool get onboarded => _prefs.getBool('onboarded') ?? false;

  /// False while the desktop window is hidden in the tray; the app stops
  /// every animation then so that idling costs nothing.
  final ValueNotifier<bool> visible = ValueNotifier(true);

  static Future<AppController> create({
    required AdhkarRepository repo,
    required ReminderEngine engine,
    required AudioService audio,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final c = AppController._(prefs, repo, engine, audio);
    final raw = prefs.getString('reminderConfig');
    c._config = raw == null
        ? ReminderConfig(reminderIds: [for (final r in repo.reminders) r.id])
        : ReminderConfig.decode(raw);
    c._themeMode =
        ThemeMode.values.asNameMap()[prefs.getString('themeMode')] ??
            ThemeMode.system;
    c._textScale = prefs.getDouble('textScale') ?? 1;
    c._favorites = {
      for (final s in prefs.getStringList('favorites') ?? const <String>[])
        int.parse(s),
    };
    await engine.init();
    // Reminders run from the very first launch, before onboarding is finished.
    await engine.apply(c._config, repo.reminders);
    return c;
  }

  Future<void> updateConfig(ReminderConfig config) async {
    _config = config;
    notifyListeners();
    await _prefs.setString('reminderConfig', config.encode());
    await engine.apply(config, repo.reminders);
  }

  Future<void> finishOnboarding() async {
    await _prefs.setBool('onboarded', true);
    notifyListeners();
    await engine.apply(_config, repo.reminders);
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    _themeMode = mode;
    notifyListeners();
    await _prefs.setString('themeMode', mode.name);
  }

  Future<void> setTextScale(double scale) async {
    _textScale = scale.clamp(0.8, 1.8);
    notifyListeners();
    await _prefs.setDouble('textScale', _textScale);
  }

  Future<void> toggleFavorite(int categoryId) async {
    _favorites = {..._favorites};
    if (!_favorites.remove(categoryId)) _favorites.add(categoryId);
    notifyListeners();
    await _prefs
        .setStringList('favorites', [for (final f in _favorites) '$f']);
  }
}

/// `AppScope.of(context)` rebuilds the caller when settings change.
class AppScope extends InheritedNotifier<AppController> {
  const AppScope({
    super.key,
    required AppController controller,
    required super.child,
  }) : super(notifier: controller);

  static AppController of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AppScope>()!.notifier!;

  /// Without subscribing to changes.
  static AppController read(BuildContext context) =>
      context.getInheritedWidgetOfExactType<AppScope>()!.notifier!;
}
