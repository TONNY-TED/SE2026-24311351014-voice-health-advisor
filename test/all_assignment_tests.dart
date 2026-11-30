import 'package:flutter_test/flutter_test.dart';

import 'package:healthcare_assistant/patterns/chain/difficulty_breathing_handler.dart';
import 'package:healthcare_assistant/patterns/chain/seizure_handler.dart';
import 'package:healthcare_assistant/patterns/chain/bleeding_handler.dart';
import 'package:healthcare_assistant/patterns/chain/stroke_handler.dart';
import 'package:healthcare_assistant/patterns/chain/default_handler.dart';

import 'package:healthcare_assistant/patterns/strategy/english_speech_strategy.dart';
import 'package:healthcare_assistant/patterns/strategy/chichewa_speech_strategy.dart';

import 'package:healthcare_assistant/patterns/repository/local_health_repository.dart';

void main() {
  group('Chain Of Responsibility Tests', () {
    late DifficultyBreathingHandler breathing;
    late SeizureHandler seizure;
    late BleedingHandler bleeding;
    late StrokeHandler stroke;
    late DefaultHandler fallback;

    setUp(() {
      breathing = DifficultyBreathingHandler();
      seizure = SeizureHandler();
      bleeding = BleedingHandler();
      stroke = StrokeHandler();
      fallback = DefaultHandler();

      breathing.setNext(seizure);
      seizure.setNext(bleeding);
      bleeding.setNext(stroke);
      stroke.setNext(fallback);
    });

    test('Detects difficulty breathing', () {
      expect(breathing.handle('my child has difficulty breathing'), true);
    });

    test('Detects seizure', () {
      expect(breathing.handle('my child had a seizure'), true);
    });

    test('Detects severe bleeding', () {
      expect(breathing.handle('there is severe bleeding'), true);
    });

    test('Detects stroke symptoms', () {
      expect(breathing.handle('patient has slurred speech'), true);
    });

    test('Ignores non-emergency query', () {
      expect(breathing.handle('how can i sleep better'), false);
    });
  });

  group('Strategy Pattern Tests', () {
    test('English language code', () {
      final strategy = EnglishSpeechStrategy();

      expect(strategy.languageCode, 'en-US');
    });

    test('Chichewa language code', () {
      final strategy = ChichewaSpeechStrategy();

      expect(strategy.languageCode, 'ny-MW');
    });

    test('English text processing', () {
      final strategy = EnglishSpeechStrategy();

      expect(strategy.processText('hello'), 'hello');
    });

    test('Chichewa text processing', () {
      final strategy = ChichewaSpeechStrategy();

      expect(strategy.processText('moni'), 'moni');
    });
  });

  group('Repository Pattern Tests', () {
    test('Local repository creation', () {
      final repository = LocalHealthRepository();

      expect(repository, isNotNull);
    });
  });
}
