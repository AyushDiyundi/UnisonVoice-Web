import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:unison_voice/controller/talk_controller.dart';
import 'package:unison_voice/services/service_router.dart';
import 'package:unison_voice/services/speech_translation_service.dart';
import 'package:unison_voice/services/service_router_protocol.dart';
import 'package:unison_voice/services/audio_capture.dart';

/// Fake AudioCapture that records its lifecycle: how often start/stop ran,
/// and lets tests delay or fail start.
class FakeAudioCapture implements AudioCapture {
  FakeAudioCapture({this.startDelay = Duration.zero, this.startThrows = false});

  final Duration startDelay;
  final bool startThrows;
  int startCount = 0;
  int stopCount = 0;
  void Function(Uint8List pcm)? onFrame;

  @override
  Future<void> start(void Function(Uint8List pcm) onFrame) async {
    startCount++;
    this.onFrame = onFrame;
    if (startDelay > Duration.zero) {
      await Future<void>.delayed(startDelay);
    }
    if (startThrows) throw StateError('mic busy');
  }

  @override
  Future<void> stop() async {
    stopCount++;
  }
}

class _StubRouter implements ServiceRouterProtocol {
  @override
  Future<void> startSession({required bool cloudConsent}) async {}

  @override
  void recordFrame(Uint8List pcm) {}

  @override
  Future<RoutedUtterance> completeUtterance({required bool cloudConsent}) async =>
      const RoutedUtterance(
        result: TranscriptResult(
          raw: 'r', normalized: 'R.', candidates: ['R.'], confidence: 0.9,
        ),
        source: UtteranceSource.cloud,
      );

  @override
  Future<Uint8List?> synthesize(String text) async => null;

  @override
  String? get liveHeardText => null;

  @override
  int get shadowBufferLength => 0;
}

TalkController _controller(FakeAudioCapture capture) =>
    TalkController(router: _StubRouter(), cloudConsent: true, capture: capture);

void main() {
  testWidgets('stop after a normal press stops the microphone', (tester) async {
    final capture = FakeAudioCapture();
    final controller = _controller(capture);
    addTearDown(controller.dispose);
    await tester.pumpWidget(const SizedBox.shrink());
    await controller.startListening();
    expect(capture.startCount, 1);
    controller.stopListening();
    await tester.pump();
    expect(capture.stopCount, 1, reason: 'stop() must run on release');
  });

  testWidgets('release before start completes still stops the microphone',
      (tester) async {
    final capture = FakeAudioCapture(startDelay: Duration(milliseconds: 400));
    final controller = _controller(capture);
    addTearDown(controller.dispose);
    await tester.pumpWidget(const SizedBox.shrink());

    final starting = controller.startListening();
    // The user lets go while startSession/capture.start is still running.
    controller.stopListening();
    await tester.pump(const Duration(milliseconds: 500));
    await starting;
    expect(capture.stopCount, 1,
        reason: 'the mic must be stopped as soon as starting finishes');
  });

  testWidgets('dispose while listening stops the microphone', (tester) async {
    final capture = FakeAudioCapture();
    final controller = _controller(capture);
    await tester.pumpWidget(const SizedBox.shrink());
    await controller.startListening();
    controller.dispose();
    expect(capture.stopCount, 1, reason: 'dispose must stop the mic');
  });

  testWidgets('two presses in a row stop and restart the microphone',
      (tester) async {
    final capture = FakeAudioCapture();
    final controller = _controller(capture);
    addTearDown(controller.dispose);
    await tester.pumpWidget(const SizedBox.shrink());

    await controller.startListening();
    controller.stopListening();
    await tester.pump();
    expect(capture.stopCount, 1);

    controller.reset();
    await controller.startListening();
    expect(capture.startCount, 2);
    controller.stopListening();
    await tester.pump();
    expect(capture.stopCount, 2, reason: 'the second release stops it again');
  });
}
