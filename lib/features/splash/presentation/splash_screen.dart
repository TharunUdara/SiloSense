import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:video_player/video_player.dart';

import '../../silo_monitor/presentation/screens/silo_dashboard_shell.dart';

/// Full-screen animated video splash screen that transitions into the main dashboard.
class SplashScreen extends StatefulWidget {
  const SplashScreen({
    super.key,
    this.enable3dModelViewer = true,
  });

  final bool enable3dModelViewer;

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  static const Color _backgroundColor = Color(0xFF111822);
  static const Duration _maxSplashDuration = Duration(milliseconds: 4500);
  static const Duration _fadeTransitionDuration = Duration(milliseconds: 350);

  late final VideoPlayerController _controller;
  Timer? _fallbackTimer;
  bool _isInitialized = false;
  bool _videoStarted = false;
  bool _hasNavigated = false;

  @override
  void initState() {
    super.initState();
    _fallbackTimer = Timer(_maxSplashDuration, _navigateToDashboard);
    _controller = VideoPlayerController.asset('assets/videos/splash_intro.mp4');
    _initializeAndPlay();
  }

  Future<void> _initializeAndPlay() async {
    try {
      await _controller.initialize();
      if (!mounted || _hasNavigated) return;

      await _controller.setVolume(0.0);
      await _controller.setPlaybackSpeed(1.0);
      await _controller.setLooping(false);

      _controller.addListener(_onVideoProgress);
      await _controller.play();
      _videoStarted = true;

      if (mounted) {
        setState(() {
          _isInitialized = true;
        });
      }
    } catch (_) {
      _navigateToDashboard();
    }
  }

  void _onVideoProgress() {
    if (!_videoStarted || _hasNavigated || !mounted) return;
    final value = _controller.value;
    if (!value.isInitialized) return;

    if (value.duration > Duration.zero &&
        !value.isPlaying &&
        value.position >= value.duration) {
      _navigateToDashboard();
    }
  }

  void _navigateToDashboard() {
    if (_hasNavigated || !mounted) return;
    _hasNavigated = true;
    _fallbackTimer?.cancel();

    Navigator.of(context).pushReplacement(
      PageRouteBuilder<void>(
        transitionDuration: _fadeTransitionDuration,
        pageBuilder: (_, _, _) => SiloDashboardShell(
          enable3dModelViewer: widget.enable3dModelViewer,
        ),
        transitionsBuilder: (_, animation, _, child) {
          return FadeTransition(
            opacity: CurvedAnimation(
              parent: animation,
              curve: Curves.easeInOut,
            ),
            child: child,
          );
        },
      ),
    );
  }

  @override
  void dispose() {
    _fallbackTimer?.cancel();
    _controller.removeListener(_onVideoProgress);
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final videoSize = _controller.value.size;
    final canRenderVideo =
        _isInitialized && videoSize.width > 0 && videoSize.height > 0;

    return Scaffold(
      backgroundColor: _backgroundColor,
      body: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _navigateToDashboard,
        child: SizedBox.expand(
          child: ColoredBox(
            color: _backgroundColor,
            child: canRenderVideo
                ? FittedBox(
                    fit: BoxFit.cover,
                    clipBehavior: Clip.hardEdge,
                    child: SizedBox(
                      width: videoSize.width,
                      height: videoSize.height,
                      child: VideoPlayer(_controller),
                    ),
                  )
                : const SizedBox.shrink(),
          ),
        ),
      ),
    );
  }
}
