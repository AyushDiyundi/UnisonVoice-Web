import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';

import 'package:unison_voice/services/demo_mode.dart';
import 'package:unison_voice/services/demo_services.dart';
import 'package:unison_voice/services/speech_translation_service.dart';

void main() {
  group('resolveDemoTalkOptions', () {
    test('normal build ignores the demo query parameter', () {
      final options = resolveDemoTalkOptions(demoMode: false, demo: 'error');
      expect(options.simulateError, isFalse);
      expect(options.forceOffline, isFalse);
    });

    test('demo build with demo=error simulates the error state', () {
      final options = resolveDemoTalkOptions(demoMode: true, demo: 'error');
      expect(options.simulateError, isTrue);
      expect(options.forceOffline, isFalse);
    });

    test('demo build with demo=offline forces the offline engine', () {
      final options = resolveDemoTalkOptions(demoMode: true, demo: 'offline');
      expect(options.forceOffline, isTrue);
      expect(options.simulateError, isFalse);
    });

    test('demo build without parameter keeps normal behaviour', () {
      final options = resolveDemoTalkOptions(demoMode: true, demo: null);
      expect(options.simulateError, isFalse);
      expect(options.forceOffline, isFalse);
    });
  });

  group('DemoCloudSpeechTranslationService', () {
    test('processing stays visible long enough by default (3 s)', () {
      expect(
        DemoCloudSpeechTranslationService().simulateDelay,
        const Duration(seconds: 3),
      );
    });

    test('completes an utterance without any network dependency', () async {
      final cloud = DemoCloudSpeechTranslationService(
        simulateDelay: Duration.zero,
      );
      await cloud.start(const SessionConfig(deviceToken: 'demo', cloudConsent: true));
      cloud.addFrame(Uint8List(3200));
      final result = await cloud.finishUtterance();

      expect(result.raw, isNotEmpty);
      expect(result.normalized, isNotEmpty);
      expect(result.candidates, isNotEmpty);
      expect(result.confidence, greaterThan(0.8));
    });

    test('cycles through distinct sample utterances', () async {
      final cloud = DemoCloudSpeechTranslationService(
        simulateDelay: Duration.zero,
      );
      await cloud.start(const SessionConfig(deviceToken: 'demo', cloudConsent: true));
      final first = await cloud.finishUtterance();
      final second = await cloud.finishUtterance();
      expect(first.raw, isNot(second.raw));
    });

    test('synthesize stays local and returns no audio bytes', () async {
      final cloud = DemoCloudSpeechTranslationService(
        simulateDelay: Duration.zero,
      );
      await cloud.start(const SessionConfig(deviceToken: 'demo', cloudConsent: true));
      final wav = await cloud.synthesize('Zwei Brötchen, bitte.');
      expect(wav, isNull);
    });
  });

  group('SimulatedSpeechOutput', () {
    test('returns no WAV bytes (playback is simulated, not spoken)', () async {
      final tts = SimulatedSpeechOutput(delay: Duration.zero);
      final wav = await tts.synthesizeWav('Ich brauche Hilfe.');
      expect(wav, isNull);
    });
  });

  group('DemoConnectivityProbe', () {
    test('reports online without making a network request', () async {
      final probe = DemoConnectivityProbe();
      expect(await probe.isOnline(), isTrue);
    });
  });
}
