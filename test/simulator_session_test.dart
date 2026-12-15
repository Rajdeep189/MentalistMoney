import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:moneyman/core/database/local_prefs.dart';
import 'package:moneyman/core/theme/theme_controller.dart';
import 'package:moneyman/core/utils/amount_parser.dart';
import 'package:moneyman/providers/session_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('amount parsing is exact and rejects invalid or negative values', () {
    expect(parseMinor('1245890.50'), 124589050);
    expect(parseMinor('0.01'), 1);
    expect(parseMinor('12.1'), 1210);
    expect(parseMinor('-1'), isNull);
    expect(parseMinor('1.001'), isNull);
    expect(parseMinor('1e4'), isNull);
  });
  test('setup persists a salted verifier and locks on next launch', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await LocalPrefs.open();
    final container = ProviderContainer(overrides: [localPrefsProvider.overrideWithValue(prefs)]);
    expect(container.read(sessionProvider).setup, false);
    await container.read(sessionProvider.notifier).finish(name: 'Ada', pin: '1234', lock: true);
    expect(container.read(sessionProvider).locked, false);
    expect(container.read(sessionProvider.notifier).verify('1234'), true);
    expect(container.read(sessionProvider.notifier).verify('1111'), false);
    expect(prefs.getString('pin.hash'), isNot('1234'));
    container.dispose();
    final restarted = ProviderContainer(overrides: [localPrefsProvider.overrideWithValue(prefs)]);
    expect(restarted.read(sessionProvider).setup, true);
    expect(restarted.read(sessionProvider).locked, true);
    expect(restarted.read(sessionProvider).name, 'Ada');
    restarted.read(sessionProvider.notifier).unlock();
    expect(restarted.read(sessionProvider).locked, false);
    restarted.dispose();
  });
}
