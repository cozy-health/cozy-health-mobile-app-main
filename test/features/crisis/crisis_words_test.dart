import 'package:cozy_health/features/crisis/services/crisis_detector.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const detector = CrisisDetector();

  test('a harmless phrase does not hide a real warning beside it', () {
    for (final text in [
      'I am not suicidal but I want to die',
      'I used to be happy and now I want to die',
      'Studying for exams is making me want to die',
      'Researching how to kill myself',
      'I don’t want to be here anymore',
      'suicidal',
    ]) {
      expect(detector.analyze(text), CrisisSignal.hard, reason: text);
    }
  });

  test('talk about the past, research or a friend is not flagged', () {
    for (final text in [
      'I am not suicidal',
      'I used to be suicidal',
      'Reading about suicide for my course',
      'I am helping a friend who is suicidal',
      'I enjoyed a quiet walk in the park',
    ]) {
      expect(detector.analyze(text), CrisisSignal.none, reason: text);
    }
  });
}
