import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../data/models/app_settings.dart';
import '../../../data/repositories/settings_repository.dart';

class SettingsController extends StateNotifier<AsyncValue<AppSettings>> {
  SettingsController(this._repository) : super(const AsyncLoading()) {
    load();
  }

  final SettingsRepository _repository;

  Future<void> load() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() => _repository.load());
  }

  Future<void> updateSettings(AppSettings settings) async {
    // Optimistically update the UI
    state = AsyncValue.data(settings);
    try {
      await _repository.save(settings);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }
}
