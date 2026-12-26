import 'dart:typed_data';

import 'offline_service.dart';
import 'sample_phrases.dart';
import 'speech_translation_service.dart';

/// Demo-only engines (DEMO_MODE builds): no socket, no probe request, no
/// platform TTS — the online flow is shown with canned results and playback
/// is simulated. See docs/plugging-in-models.md for the real backends.

/// Always-online probe without any network request (the real probe would try
/// the server health endpoint and fail on a static host).
class DemoConnectivityProbe implements ConnectivityProbe {
  @override
  Future<bool> isOnline() async => true;
}

/// Fixed German sample utterances cycling per utterance; high confidence so
/// the demo shows the intended cloud-quality flow.
class DemoCloudSpeechTranslationService
    implements SpeechTranslationService, LiveTranscriptSource {
  DemoCloudSpeechTranslationService({
    this.simulateDelay = const Duration(seconds: 3),
  });

  /// Pause so the processing state (breathing wave) stays visible.
  final Duration simulateDelay;

  int _utterance = 0;
  int _frames = 0;

  /// Canned results per sample phrase: normalized sentence + alternatives.
  /// The raw forms come from sample_phrases.dart (single source of truth).
  static const _results = [
    (
      normalized: 'Zwei Brötchen, bitte.',
      candidates: ['Zwei Brötchen, bitte.', 'Zwei Brötchen?'],
    ),
    (
      normalized: 'Ich brauche Hilfe.',
      candidates: ['Ich brauche Hilfe.', 'Brauche Hilfe.'],
    ),
    (
      normalized: 'Ich möchte einen Termin vereinbaren.',
      candidates: [
        'Ich möchte einen Termin vereinbaren.',
        'Termin vereinbaren?',
      ],
    ),
  ];

  static List<({String raw, String normalized, List<String> candidates})>
  get _samples => [
        for (var i = 0; i < _results.length; i++)
          (
            raw: sampleRawPhrases[i % sampleRawPhrases.length],
            normalized: _results[i].normalized,
            candidates: _results[i].candidates,
          ),
      ];

  @override
  Future<void> start(SessionConfig cfg) async {}

  @override
  void addFrame(Uint8List pcm) => _frames++;

  /// Progressive reveal of the current sample while the user speaks.
  @override
  String? get liveTranscript {
    final raw = _samples[_utterance % _samples.length].raw;
    final shown = ((raw.length * _frames / 12).round()).clamp(0, raw.length);
    return shown == 0 ? null : raw.substring(0, shown);
  }

  @override
  Future<TranscriptResult> finishUtterance() async {
    await Future<void>.delayed(simulateDelay);
    final sample = _samples[_utterance++ % _samples.length];
    return TranscriptResult(
      raw: sample.raw,
      normalized: sample.normalized,
      candidates: sample.candidates,
      confidence: 0.92,
    );
  }

  @override
  Future<Uint8List?> synthesize(String text) async {
    await Future<void>.delayed(simulateDelay);
    return null; // Playback is simulated; nothing is spoken or sent.
  }

  @override
  Future<void> close() async {}
}

/// Speech output that speaks nothing: it only holds the speaking state for a
/// moment so the UI shows the simulated playback (Stop button, badge).
class SimulatedSpeechOutput implements SpeechOutput {
  SimulatedSpeechOutput({this.delay = const Duration(milliseconds: 1500)});

  final Duration delay;

  @override
  Future<Uint8List?> synthesizeWav(String text) async {
    await Future<void>.delayed(delay);
    return null;
  }
}
