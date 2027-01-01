enum Appearance { system, light, dark }

class AppSettings {
  const AppSettings({
    this.appearance = Appearance.system,
    this.textScale = 1,
    this.onboarded = false,
  });

  final Appearance appearance;

  /// Multiplier for dhikr text only, 0.8..1.8.
  final double textScale;
  final bool onboarded;

  AppSettings copyWith(
          {Appearance? appearance, double? textScale, bool? onboarded}) =>
      AppSettings(
        appearance: appearance ?? this.appearance,
        textScale: textScale ?? this.textScale,
        onboarded: onboarded ?? this.onboarded,
      );
}

abstract class SettingsRepository {
  AppSettings load();
  Future<void> save(AppSettings settings);
}
