import 'package:cozy_health/core/models/mood_entry.dart';
import 'package:cozy_health/features/mood_check_in/presentation/screens/mood_feeling_screen.dart';
import 'package:flutter_test/flutter_test.dart';

MoodEntry entry(String id, DateTime at) => MoodEntry(
  id: id,
  mood: 'Happy',
  intensity: 3,
  createdAt: at,
  updatedAt: at,
);

void main() {
  final morning = DateTime(2026, 12, 30, 9);

  test('the first check-in of a day opens the streak', () {
    final saved = entry('a', morning);
    final yesterday = entry('b', DateTime(2026, 12, 29, 22));
    expect(isFirstCheckInOfDay(saved, [saved, yesterday]), isTrue);
  });

  test('a second check-in the same day does not', () {
    final saved = entry('a', morning.add(const Duration(hours: 5)));
    expect(isFirstCheckInOfDay(saved, [saved, entry('b', morning)]), isFalse);
  });
}
