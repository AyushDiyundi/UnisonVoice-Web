import 'dart:async';

import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

import '../l10n/app_localizations.dart';
import '../theme/app_theme.dart';
import '../theme/brand.dart';

/// Launch animation: plays the brand intro video (muted, once), then reveals
/// the app with a short fade. Safety rules (Phase 4 approval):
/// - reduce-motion: skip the video entirely, show the static logo briefly.
/// - never blocks startup: init errors and a 6 s timeout fall through.
/// - the video controller is injectable so widget tests run without the
///   video_player platform code.
class IntroSplash extends StatefulWidget {
  const IntroSplash({required this.child, this.controllerFactory, super.key});

  final Widget child;

  /// Returns an initialised controller for the bundled intro video, or null
  /// to skip the video (tests, reduce-motion, failures).
  final Future<VideoPlayerController?> Function()? controllerFactory;

  @override
  State<IntroSplash> createState() => _IntroSplashState();
}

class _IntroSplashState extends State<IntroSplash> {
  VideoPlayerController? _controller;
  bool _reveal = false;
  Timer? _timeout;

  @override
  void initState() {
    super.initState();
    // Defer: reduce-motion reads MediaQuery, which is illegal in initState.
    WidgetsBinding.instance.addPostFrameCallback((_) => _start());
  }

  Future<void> _start() async {
    // Reduce-motion: skip the video, show the static logo briefly.
    if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) {
      _finishAfter(const Duration(milliseconds: 800));
      return;
    }
    try {
      final factory = widget.controllerFactory ?? _defaultFactory;
      final controller = await factory().timeout(const Duration(seconds: 6));
      if (controller == null || !mounted) {
        _finishAfter(Duration.zero);
        return;
      }
      _controller = controller;
      // No timeout on play(): on the web the future resolves only when
      // playback really starts, and a short cap turned the splash into the
      // static logo mid-load. The isCompleted listener ends the splash
      // normally; the hard cap below is the only guard.
      await controller.play();
      controller.addListener(_onVideoUpdate);
      // Hard fallback: whatever happens, the app proceeds after 30 s.
      _timeout = Timer(const Duration(seconds: 30), () => _revealNow());
    } on Object {
      _finishAfter(Duration.zero); // never block startup or offline mode
    }
  }

  Future<VideoPlayerController?> _defaultFactory() async {
    final controller = VideoPlayerController.asset('assets/video/logo-entre.mp4');
    await controller.initialize();
    await controller.setVolume(0); // always muted
    await controller.setLooping(false); // plays once
    return controller;
  }

  void _onVideoUpdate() {
    final controller = _controller;
    if (controller == null) return;
    if (controller.value.isCompleted && !_reveal) {
      _revealNow();
    }
  }

  void _finishAfter(Duration delay) {
    if (delay == Duration.zero) {
      _revealNow();
    } else {
      _timeout = Timer(delay, () => _revealNow());
    }
  }

  void _revealNow() {
    _timeout?.cancel();
    _timeout = null;
    _controller?.removeListener(_onVideoUpdate);
    _controller?.dispose();
    _controller = null;
    if (mounted && !_reveal) {
      setState(() => _reveal = true);
    }
  }

  @override
  void dispose() {
    _timeout?.cancel();
    _controller?.removeListener(_onVideoUpdate);
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = _controller;
    return Scaffold(
      backgroundColor: Brand.tiefsee,
      body: Center(
        child: _reveal
            ? AnimatedOpacity(
                opacity: 1,
                duration: const Duration(milliseconds: 300),
                child: widget.child,
              )
            : (controller != null && controller.value.isInitialized)
                ? AspectRatio(
                    aspectRatio: controller.value.aspectRatio,
                    child: VideoPlayer(controller),
                  )
                : Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Image.asset('assets/brand/icon.png', height: 96),
                      const SizedBox(height: 16),
                      Text(
                        'UNISON VOICE',
                        style: Theme.of(context).textTheme.headlineLarge?.copyWith(
                              color: Brand.weiss,
                              letterSpacing: 6,
                            ),
                      ),
                      const SizedBox(height: 8),
                      // l10n is absent in bare test wrappers; omit instead of crash.
                      if (AppLocalizations.of(context)?.coreLine case final tagline?)
                        Text(
                          tagline,
                          style: AppTypography.accent(context).copyWith(color: Brand.weiss),
                        ),
                    ],
                  ),
      ),
    );
  }
}
