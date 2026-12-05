import 'package:flutter_test/flutter_test.dart';
import 'package:productionflow/features/settings/settings_model.dart';

import '../../fakes/fakes.dart';

void main() {
  test('dark mode is off until chosen', () async {
    final model = SettingsModel(MemorySettingsStore());

    await model.load();

    expect(model.dark, isFalse);
  });

  test('dark mode survives a restart (R20)', () async {
    final store = MemorySettingsStore();
    final model = SettingsModel(store);
    var notified = 0;
    model.addListener(() => notified++);

    await model.setDark(true);
    final restarted = SettingsModel(store);
    await restarted.load();

    expect(notified, 1);
    expect(restarted.dark, isTrue);
  });

  test('the profile photo path survives a restart (R32)', () async {
    final store = MemorySettingsStore();
    final model = SettingsModel(store);
    await model.load();
    expect(model.photoPath, isNull);

    await model.setPhotoPath('/documents/profile_1.jpg');
    final restarted = SettingsModel(store);
    await restarted.load();

    expect(restarted.photoPath, '/documents/profile_1.jpg');
  });
}
