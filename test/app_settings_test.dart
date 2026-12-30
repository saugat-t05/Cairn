import 'package:cairn/view/settings.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('in-app notifications are on by default', () {
    expect(AppSettings.fromMap(null).inApp, isTrue);
    // Settings saved before this switch existed.
    expect(
      AppSettings.fromMap({
        'notifications': {'social': false},
      }).inApp,
      isTrue,
    );
  });

  test('turning in-app notifications off is saved', () {
    final off = const AppSettings().copyWith(inApp: false);
    final loaded = AppSettings.fromMap(off.toMap());
    expect(loaded.inApp, isFalse);
    expect(loaded.social, isTrue);
  });
}
