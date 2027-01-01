import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:dhakkir/core/settings/app_settings.dart';

class SettingsCubit extends Cubit<AppSettings> {
  SettingsCubit(this._repository) : super(_repository.load());

  final SettingsRepository _repository;

  Future<void> setAppearance(Appearance value) =>
      _save(state.copyWith(appearance: value));

  Future<void> setTextScale(double value) =>
      _save(state.copyWith(textScale: value.clamp(0.8, 1.8)));

  Future<void> finishOnboarding() => _save(state.copyWith(onboarded: true));

  Future<void> _save(AppSettings next) {
    emit(next);
    return _repository.save(next);
  }
}
