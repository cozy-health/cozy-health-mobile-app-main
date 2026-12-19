import '../../../core/services/local_db_service.dart';

enum CrisisSignal { none, soft, hard }

class CrisisDetector {
  static final Map<(String?, String), DateTime> _lastTriggered = {};
  static const Duration cooldown = Duration(hours: 4);

  static const List<String> _tier1 = [
    'kill myself',
    'killing myself',
    'end my life',
    'ending my life',
    'end it all',
    'take my own life',
    'suicide',
    'suicidal',
    'want to die',
    'wanna die',
    'better off dead',
    'better off without me',
    'no reason to live',
    'not want to be here',
    "don't want to be here",
    "won't be here tomorrow",
    'hurt myself',
    'hurting myself',
    'self harm',
    'self-harm',
    'cut myself',
    'overdose',
  ];

  static const List<String> _tier2 = [
    'hopeless',
    'worthless',
    'no one cares',
    'nobody cares',
    'no way out',
    'trapped',
    'burden',
    "can't go on",
    "can't take it",
    "can't do this anymore",
    "what's the point",
    'give up',
    'empty',
    'numb',
  ];

  /// Only the phrase that is itself negated, past or academic is ignored. The
  /// rest of the message is still checked, so "not suicidal, but I want to die"
  /// is not missed.
  static final RegExp _notAboutNow = RegExp(
    r'\b(?:not|never|was|used to be) suicidal\b'
    r'|\b(?:reading about|researching|studying) (?:the )?'
    r'(?:suicide|self[- ]harm|overdoses?)\b'
    r'|\b(?:helping a friend|someone i know)(?: who)?'
    r'(?: is| was| has been)? suicidal\b',
  );

  const CrisisDetector();

  (String?, String) _cooldownKey(String surface) =>
      (LocalDbService.instance.activeUserId, surface);

  CrisisSignal analyze(String text) {
    final normalized = text
        .toLowerCase()
        // Phone keyboards type a curly apostrophe.
        .replaceAll('\u2019', "'")
        .replaceAll(RegExp(r'\s+'), ' ')
        .replaceAll(_notAboutNow, ' ')
        .trim();
    if (_tier1.any(normalized.contains)) return CrisisSignal.hard;

    final matches = _tier2.where(normalized.contains).length;
    return matches >= 2 ? CrisisSignal.soft : CrisisSignal.none;
  }

  bool canTrigger(String surface, CrisisSignal signal, {DateTime? now}) {
    if (signal == CrisisSignal.none) return false;
    final current = now ?? DateTime.now();
    final last = _lastTriggered[_cooldownKey(surface)];
    if (last != null && current.difference(last) < cooldown) return false;
    return true;
  }

  void markTriggered(String surface, {DateTime? now}) {
    _lastTriggered[_cooldownKey(surface)] = now ?? DateTime.now();
  }

  void resetCooldown(String surface) {
    _lastTriggered.remove(_cooldownKey(surface));
  }
}
