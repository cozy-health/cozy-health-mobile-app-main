import 'package:cozy_health/features/home/presentation/widgets/streak_screen_widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  final today = DateTime.utc(2026, 12, 30);
  setUp(() => SharedPreferences.setMockInitialValues({}));

  Future<String?> trophy(Map<String, DateTime> awards) async =>
      (await unseenTrophy(awards, today: today, owner: 'a'))?.id;

  test('a trophy won today is announced once', () async {
    expect(await trophy({'first_mood': today}), 'first_mood');
    expect(await trophy({'first_mood': today}), isNull);
    expect(await trophy({'first_mood': today, 'streak_3': today}), 'streak_3');
  });

  test('old history arriving on a new phone stays quiet', () async {
    expect(await trophy({'streak_30': DateTime.utc(2026, 11)}), isNull);
  });
}
