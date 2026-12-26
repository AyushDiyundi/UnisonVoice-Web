import 'package:flutter/foundation.dart' show kIsWeb;

import '../controller/talk_controller.dart';
import 'cloud_service.dart';
import 'server_endpoint.dart';
import 'connectivity.dart';
import 'demo_mode.dart';
import 'demo_services.dart';
import 'offline_service.dart';
import 'phrase_matcher.dart';
import 'sample_phrases.dart';
import 'audio_capture.dart';
import 'record_capture.dart';
import 'service_router.dart';
import 'system_voice_tts.dart';

/// Production wiring: the real router over the cloud protocol and the
/// offline engine. Fake backends on both sides until the real models are
/// plugged in (ASR_BACKEND=fake etc., see docs/plugging-in-models.md).
/// Single source of truth for the backend endpoint (http + ws spellings).
const serverHost = 'localhost:8000';

TalkController defaultTalkController({
  bool cloudConsent = true,
  bool simulateError = false,
}) {
  if (kDemoMode) {
    // Demo build: no socket, no probe request, no platform TTS. The online
    // flow runs against the canned demo cloud; offline stays selectable via
    // consent or ?demo=offline.
    final router = ServiceRouter(
      cloud: DemoCloudSpeechTranslationService(),
      offline: _offlineEngine(tts: SimulatedSpeechOutput()),
      connectivity: DemoConnectivityProbe(),
      ackTimeout: const Duration(
        seconds: 4,
      ), // above the 3 s demo processing pause
    );
    return TalkController(
      router: router,
      cloudConsent: cloudConsent,
      simulateError: simulateError,
    );
  }
  final cloud = CloudSpeechTranslationService(
    socket: WebSocketConnection(),
    serverUri: () => Uri.parse('ws://$defaultServerHost/ws/translate'),
  );
  final router = ServiceRouter(
    cloud: cloud,
    offline: _offlineEngine(tts: PlatformSystemVoiceTts()),
    connectivity: buildProbe(Uri.parse('http://$defaultServerHost/health')),
    ackTimeout: const Duration(
      milliseconds: 1200,
    ), // v3 ACK guard (configurable)
  );
  // Mic capture per platform: the record package has no web implementation,
  // so the browser keeps the synthetic source until the getUserMedia capture
  // lands (handover task 7c). Mobile uses the real microphone.
  final AudioCapture capture = kIsWeb ? SyntheticAudioCapture() : RecordAudioCapture();
  return TalkController(
    router: router,
    cloudConsent: cloudConsent,
    simulateError: simulateError,
    capture: capture,
  );
}

OfflineSpeechTranslationService _offlineEngine({required SpeechOutput tts}) {
  return OfflineSpeechTranslationService(
    matcher: PhraseMatcher(
      phrases: sampleMatcherPhrases,
      vocabulary: const ['Hilfe', 'Brötchen', 'Termin', 'Arzt'],
    ),
    tts: tts,
  );
}
