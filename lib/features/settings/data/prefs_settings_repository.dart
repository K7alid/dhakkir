import 'package:shared_preferences/shared_preferences.dart';

import '../domain/app_settings.dart';

class PrefsSettingsRepository implements SettingsRepository {
  PrefsSettingsRepository(this._prefs);

  final SharedPreferences _prefs;

  @override
  AppSettings load() => AppSettings(
        appearance:
            Appearance.values.asNameMap()[_prefs.getString('themeMode')] ??
                Appearance.system,
        textScale: _prefs.getDouble('textScale') ?? 1,
        onboarded: _prefs.getBool('onboarded') ?? false,
      );

  @override
  Future<void> save(AppSettings s) => Future.wait([
        _prefs.setString('themeMode', s.appearance.name),
        _prefs.setDouble('textScale', s.textScale),
        _prefs.setBool('onboarded', s.onboarded),
      ]);
}
