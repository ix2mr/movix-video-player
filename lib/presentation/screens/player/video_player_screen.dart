import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:media_kit/media_kit.dart';
import 'package:media_kit_video/media_kit_video.dart';

import '../../../core/localization/app_localizations.dart';
import '../../../core/platform/movix_native_bridge.dart';
import '../../../core/theme/movix_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../domain/entities/app_settings.dart';
import '../../../domain/entities/video_item.dart';
import '../../providers/app_providers.dart';
import '../../widgets/add_to_playlist_sheet.dart';
import '../../widgets/video_info_sheet.dart';
import 'audio_equalizer_sheet.dart';
import 'player_more_sheet.dart';
import 'subtitle_sheet.dart';

class VideoPlayerScreen extends ConsumerStatefulWidget {
  final VideoItem video;
  final List<VideoItem> playlist;
  final int initialIndex;

  const VideoPlayerScreen({
    super.key,
    required this.video,
    this.playlist = const [],
    this.initialIndex = 0,
  });

  @override
  ConsumerState<VideoPlayerScreen> createState() => _VideoPlayerScreenState();
}

class _VideoPlayerScreenState extends ConsumerState<VideoPlayerScreen>
    with WidgetsBindingObserver {
  late Player _player;
  late VideoController _controller;

  late VideoItem _currentVideo;
  late int _currentIndex;

  bool _isPlaying = false;
  bool _isBuffering = true;
  bool _hasError = false;
  String? _errorMessage;
  bool _showCoverPreview = true;

  Duration _position = Duration.zero;
  Duration _duration = Duration.zero;
  double _playbackSpeed = 1.0;
  AspectRatioMode _aspectRatio = AspectRatioMode.fit;
  RotationMode _rotationMode = RotationMode.autoSensor;
  bool _isLocked = false;
  bool _cinemaMode = false;
  bool _controlsVisible = true;

  // Subtitle & EQ state
  late SubtitleSettings _subtitleSettings;
  EqualizerSettings _eqSettings = const EqualizerSettings();

  // Sleep Timer
  Timer? _sleepTimer;
  int? _sleepMinutesRemaining;
  bool _stopAtEndOfVideo = false;

  // A-B Loop
  Duration? _loopPointA;
  Duration? _loopPointB;

  // Gestures HUD
  double _volume = 0.5;
  double _brightness = 0.5;
  String? _hudLabel;
  IconData? _hudIcon;
  double? _hudProgress;
  Timer? _hudTimer;
  Timer? _hideControlsTimer;
  Timer? _saveProgressTimer;

  // Horizontal seek gesture
  bool _isDraggingSeek = false;
  Duration _dragSeekTarget = Duration.zero;
  double _dragStartX = 0;

  final List<StreamSubscription<dynamic>> _subs = [];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);

    final settings = ref.read(settingsProvider);
    _currentVideo = widget.video;
    _currentIndex = widget.initialIndex;
    _aspectRatio = settings.defaultAspectRatio;
    _rotationMode = settings.defaultRotationMode;
    _cinemaMode = settings.cinemaModeDefault;
    _subtitleSettings = settings.subtitleSettings;

    _player = Player(
      configuration: const PlayerConfiguration(
        bufferSize: 64 * 1024 * 1024, // 64MB buffer for large 4K/MKV files
      ),
    );

    _controller = VideoController(
      _player,
      configuration: VideoControllerConfiguration(
        enableHardwareAcceleration: settings.hardwareAcceleration,
      ),
    );

    _enterFullscreen();
    _initSystemControls();
    _bindPlayerStreams();
    _openVideo(_currentVideo);

    _saveProgressTimer = Timer.periodic(
      const Duration(seconds: 5),
      (_) => _persistProgress(),
    );
  }

  Future<void> _enterFullscreen() async {
    await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    await _applyRotationMode(_rotationMode, showToast: false);
  }

  Future<void> _applyRotationMode(
    RotationMode mode, {
    bool showToast = true,
  }) async {
    setState(() => _rotationMode = mode);
    switch (mode) {
      case RotationMode.autoSensor:
        await SystemChrome.setPreferredOrientations([
          DeviceOrientation.portraitUp,
          DeviceOrientation.landscapeLeft,
          DeviceOrientation.landscapeRight,
        ]);
        break;
      case RotationMode.landscape:
        await SystemChrome.setPreferredOrientations([
          DeviceOrientation.landscapeLeft,
          DeviceOrientation.landscapeRight,
        ]);
        break;
      case RotationMode.reverseLandscape:
        await SystemChrome.setPreferredOrientations([
          DeviceOrientation.landscapeRight,
        ]);
        break;
      case RotationMode.portrait:
        await SystemChrome.setPreferredOrientations([
          DeviceOrientation.portraitUp,
        ]);
        break;
    }
    if (showToast && mounted) {
      final l10n = AppLocalizations.of(context);
      _showHud(
        _rotationIcon(mode),
        _rotationLabel(l10n, mode),
      );
    }
  }

  void _quickFlipRotation() {
    // MX Player-style 1-tap instant flip between Portrait and Landscape
    final currentOrientation = MediaQuery.of(context).orientation;
    if (currentOrientation == Orientation.portrait) {
      _applyRotationMode(RotationMode.landscape);
    } else {
      _applyRotationMode(RotationMode.portrait);
    }
    _scheduleHideControls();
  }

  IconData _rotationIcon(RotationMode mode) {
    switch (mode) {
      case RotationMode.autoSensor:
        return Icons.screen_rotation_rounded;
      case RotationMode.landscape:
      case RotationMode.reverseLandscape:
        return Icons.stay_current_landscape_rounded;
      case RotationMode.portrait:
        return Icons.stay_current_portrait_rounded;
    }
  }

  String _rotationLabel(AppLocalizations l10n, RotationMode mode) {
    switch (mode) {
      case RotationMode.autoSensor:
        return l10n.t('rotation_auto');
      case RotationMode.landscape:
        return l10n.t('rotation_landscape');
      case RotationMode.reverseLandscape:
        return l10n.t('rotation_reverse_landscape');
      case RotationMode.portrait:
        return l10n.t('rotation_portrait');
    }
  }

  void _showRotationModeSheet() {
    final l10n = AppLocalizations.of(context);
    showModalBottomSheet(
      context: context,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                l10n.t('screen_rotation'),
                style:
                    const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 10),
              for (final mode in RotationMode.values)
                ListTile(
                  dense: true,
                  leading: Icon(
                    _rotationIcon(mode),
                    color: _rotationMode == mode
                        ? MovixColors.accentCrimson
                        : MovixColors.textSecondary,
                  ),
                  title: Text(_rotationLabel(l10n, mode)),
                  trailing: _rotationMode == mode
                      ? const Icon(Icons.check_rounded,
                          color: MovixColors.accentCrimson)
                      : null,
                  onTap: () {
                    Navigator.pop(ctx);
                    _applyRotationMode(mode);
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _initSystemControls() async {
    _volume = await MovixNativeBridge.getSystemVolume();
    _brightness = await MovixNativeBridge.getWindowBrightness();

    _subs.add(
      MovixNativeBridge.headsetEvents.listen((event) {
        if (event == 'disconnected' &&
            ref.read(settingsProvider).pauseOnHeadsetDisconnect) {
          _player.pause();
        }
      }),
    );
  }

  void _bindPlayerStreams() {
    _subs.add(_player.stream.playing.listen((playing) {
      if (!mounted) return;
      setState(() {
        _isPlaying = playing;
        if (playing) _showCoverPreview = false;
      });
      if (playing) _scheduleHideControls();
    }));

    _subs.add(_player.stream.buffering.listen((buffering) {
      if (!mounted) return;
      setState(() => _isBuffering = buffering);
    }));

    _subs.add(_player.stream.position.listen((pos) {
      if (!mounted) return;
      if (!_isDraggingSeek) {
        setState(() => _position = pos);
      }
      // Enforce A-B Loop
      if (_loopPointA != null &&
          _loopPointB != null &&
          pos >= _loopPointB!) {
        _player.seek(_loopPointA!);
      }
    }));

    _subs.add(_player.stream.duration.listen((dur) {
      if (!mounted) return;
      setState(() => _duration = dur);
    }));

    _subs.add(_player.stream.completed.listen((completed) {
      if (!mounted || !completed) return;
      _persistProgress();
      if (_stopAtEndOfVideo) {
        _player.pause();
        setState(() => _stopAtEndOfVideo = false);
        return;
      }
      if (widget.playlist.isNotEmpty &&
          _currentIndex + 1 < widget.playlist.length) {
        _playIndex(_currentIndex + 1);
      }
    }));

    _subs.add(_player.stream.error.listen((err) {
      if (!mounted || err.isEmpty) return;
      setState(() {
        _hasError = true;
        _errorMessage = err;
        _isBuffering = false;
      });
    }));
  }

  Future<void> _openVideo(VideoItem video) async {
    setState(() {
      _hasError = false;
      _errorMessage = null;
      _isBuffering = true;
      _showCoverPreview = true;
      _loopPointA = null;
      _loopPointB = null;
    });

    try {
      final saved = ref.read(userDataProvider).progressMap[video.path];
      await _player.open(Media(video.path), play: true);

      if (saved != null &&
          saved.positionMs > 3000 &&
          saved.progressRatio < 0.96) {
        await Future<void>.delayed(const Duration(milliseconds: 350));
        await _player.seek(Duration(milliseconds: saved.positionMs));
      }

      await _applySubtitleDelay(_subtitleSettings.delaySeconds);
      _scheduleHideControls();
    } catch (e) {
      if (mounted) {
        setState(() {
          _hasError = true;
          _errorMessage = e.toString();
          _isBuffering = false;
        });
      }
    }
  }

  void _playIndex(int index) {
    if (index < 0 || index >= widget.playlist.length) return;
    _persistProgress();
    setState(() {
      _currentIndex = index;
      _currentVideo = widget.playlist[index];
    });
    _openVideo(_currentVideo);
  }

  Future<void> _persistProgress() async {
    if (_duration.inMilliseconds <= 0) return;
    await ref.read(userDataProvider.notifier).saveProgress(
          videoPath: _currentVideo.path,
          positionMs: _position.inMilliseconds,
          durationMs: _duration.inMilliseconds,
        );
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final bgPlay = ref.read(settingsProvider).backgroundPlayback;
    if (state == AppLifecycleState.paused) {
      _persistProgress();
      if (!bgPlay && _isPlaying) {
        _player.pause();
      }
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _persistProgress();
    _hideControlsTimer?.cancel();
    _hudTimer?.cancel();
    _sleepTimer?.cancel();
    _saveProgressTimer?.cancel();
    for (final s in _subs) {
      s.cancel();
    }
    _player.dispose();
    MovixNativeBridge.resetWindowBrightness();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    SystemChrome.setPreferredOrientations([
      DeviceOrientation.portraitUp,
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
    ]);
    super.dispose();
  }

  void _scheduleHideControls() {
    _hideControlsTimer?.cancel();
    if (!_controlsVisible || _isLocked) return;
    _hideControlsTimer = Timer(const Duration(seconds: 4), () {
      if (mounted && _isPlaying && !_isDraggingSeek) {
        setState(() => _controlsVisible = false);
      }
    });
  }

  void _toggleControls() {
    setState(() => _controlsVisible = !_controlsVisible);
    if (_controlsVisible) _scheduleHideControls();
  }

  void _showHud(IconData icon, String label, {double? progress}) {
    _hudTimer?.cancel();
    setState(() {
      _hudIcon = icon;
      _hudLabel = label;
      _hudProgress = progress;
    });
    _hudTimer = Timer(const Duration(milliseconds: 1100), () {
      if (mounted) {
        setState(() {
          _hudLabel = null;
          _hudIcon = null;
          _hudProgress = null;
        });
      }
    });
  }

  void _seekRelative(int seconds) {
    final target = Duration(
      milliseconds: (_position.inMilliseconds + seconds * 1000)
          .clamp(0, _duration.inMilliseconds > 0 ? _duration.inMilliseconds : 1),
    );
    _player.seek(target);
    _showHud(
      seconds >= 0 ? Icons.forward_10_rounded : Icons.replay_10_rounded,
      '${seconds >= 0 ? '+' : ''}${seconds}s',
    );
    _scheduleHideControls();
  }

  Future<void> _applySubtitleDelay(double seconds) async {
    try {
      final platform = _player.platform;
      if (platform is NativePlayer) {
        await platform.setProperty('sub-delay', seconds.toStringAsFixed(2));
      }
    } catch (_) {}
  }

  Future<void> _applyEqualizer(EqualizerSettings eq) async {
    setState(() => _eqSettings = eq);
    try {
      final platform = _player.platform;
      if (platform is NativePlayer) {
        if (!eq.enabled) {
          await platform.setProperty('af', '');
        } else {
          // 5-band lavfi equalizer filter supported natively by libmpv
          const freqs = [60, 230, 910, 3600, 14000];
          final filters = List.generate(
            5,
            (i) =>
                'equalizer=f=${freqs[i]}:width_type=o:width=1.5:g=${eq.bands[i].toStringAsFixed(1)}',
          ).join(',');
          await platform.setProperty('af', 'lavfi=[$filters]');
        }
      }
    } catch (_) {}
  }

  void _setSleepTimer(int? minutes, {bool endOfVideo = false}) {
    _sleepTimer?.cancel();
    setState(() {
      _sleepMinutesRemaining = minutes;
      _stopAtEndOfVideo = endOfVideo;
    });
    if (minutes != null && minutes > 0) {
      _sleepTimer = Timer(Duration(minutes: minutes), () {
        if (mounted) {
          _player.pause();
          setState(() => _sleepMinutesRemaining = null);
        }
      });
    }
  }

  BoxFit _boxFitForMode() {
    switch (_aspectRatio) {
      case AspectRatioMode.fit:
        return BoxFit.contain;
      case AspectRatioMode.fill:
        return BoxFit.cover;
      case AspectRatioMode.stretch:
        return BoxFit.fill;
      default:
        return BoxFit.contain;
    }
  }

  double? _forcedAspectRatio() {
    switch (_aspectRatio) {
      case AspectRatioMode.ratio16x9:
        return 16 / 9;
      case AspectRatioMode.ratio4x3:
        return 4 / 3;
      case AspectRatioMode.cinema21x9:
        return 21 / 9;
      default:
        return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final forcedRatio = _forcedAspectRatio();
    final thumbAsync = _currentVideo.isNetworkStream
        ? const AsyncValue<String?>.data(null)
        : ref.watch(videoThumbnailProvider(_currentVideo.path));

    Widget videoView = Video(
      controller: _controller,
      controls: NoVideoControls,
      fit: _boxFitForMode(),
      subtitleViewConfiguration: SubtitleViewConfiguration(
        style: TextStyle(
          fontSize: _subtitleSettings.fontSize,
          color: _subtitleSettings.textColor,
          fontWeight:
              _subtitleSettings.bold ? FontWeight.w700 : FontWeight.w500,
          backgroundColor: Colors.black
              .withValues(alpha: _subtitleSettings.backgroundOpacity),
          height: 1.35,
        ),
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 32),
      ),
    );

    if (forcedRatio != null) {
      videoView = Center(
        child: AspectRatio(
          aspectRatio: forcedRatio,
          child: videoView,
        ),
      );
    }

    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        fit: StackFit.expand,
        children: [
          // 1. Video Surface
          videoView,

          // 2. Cinema Cover Preview before playback starts
          if (_showCoverPreview && !_hasError)
            Positioned.fill(
              child: Container(
                color: Colors.black,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    thumbAsync.maybeWhen(
                      data: (path) => path != null && File(path).existsSync()
                          ? Opacity(
                              opacity: 0.45,
                              child: Image.file(File(path), fit: BoxFit.cover),
                            )
                          : const SizedBox.shrink(),
                      orElse: () => const SizedBox.shrink(),
                    ),
                    Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const CircularProgressIndicator(
                            color: MovixColors.accentCrimson,
                            strokeWidth: 3,
                          ),
                          const SizedBox(height: 14),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 32),
                            child: Text(
                              _currentVideo.title,
                              textAlign: TextAlign.center,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),

          // 3. Touch Gesture Layer (Tap, Double-tap Seek, Brightness/Volume/Seek Swipe)
          Positioned.fill(
            child: GestureDetector(
              behavior: HitTestBehavior.translucent,
              onTap: _toggleControls,
              onDoubleTapDown: (details) {
                if (_isLocked) return;
                final width = MediaQuery.of(context).size.width;
                if (details.localPosition.dx < width * 0.4) {
                  _seekRelative(-10);
                } else if (details.localPosition.dx > width * 0.6) {
                  _seekRelative(10);
                } else {
                  _player.playOrPause();
                }
              },
              onVerticalDragUpdate: (details) {
                if (_isLocked) return;
                final size = MediaQuery.of(context).size;
                final delta = -details.delta.dy / (size.height * 0.65);
                if (details.localPosition.dx < size.width / 2) {
                  _brightness = (_brightness + delta).clamp(0.01, 1.0);
                  MovixNativeBridge.setWindowBrightness(_brightness);
                  _showHud(
                    Icons.brightness_6_rounded,
                    '${l10n.t('brightness')} ${(_brightness * 100).round()}%',
                    progress: _brightness,
                  );
                } else {
                  _volume = (_volume + delta).clamp(0.0, 1.0);
                  MovixNativeBridge.setSystemVolume(_volume);
                  _showHud(
                    _volume == 0
                        ? Icons.volume_off_rounded
                        : Icons.volume_up_rounded,
                    '${l10n.t('volume')} ${(_volume * 100).round()}%',
                    progress: _volume,
                  );
                }
              },
              onHorizontalDragStart: (details) {
                if (_isLocked || _duration.inMilliseconds <= 0) return;
                _isDraggingSeek = true;
                _dragStartX = details.localPosition.dx;
                _dragSeekTarget = _position;
              },
              onHorizontalDragUpdate: (details) {
                if (!_isDraggingSeek || _isLocked) return;
                final dx = details.localPosition.dx - _dragStartX;
                final deltaSec = (dx / 4).round();
                final targetMs = (_position.inMilliseconds + deltaSec * 1000)
                    .clamp(0, _duration.inMilliseconds);
                setState(() {
                  _dragSeekTarget = Duration(milliseconds: targetMs);
                });
                _showHud(
                  deltaSec >= 0
                      ? Icons.fast_forward_rounded
                      : Icons.fast_rewind_rounded,
                  '${MovixFormatters.formatDuration(_dragSeekTarget)} (${deltaSec >= 0 ? '+' : ''}${deltaSec}s)',
                );
              },
              onHorizontalDragEnd: (_) {
                if (!_isDraggingSeek) return;
                _isDraggingSeek = false;
                _player.seek(_dragSeekTarget);
              },
            ),
          ),

          // 4. Buffering Indicator
          if (_isBuffering && !_showCoverPreview && !_hasError)
            const Center(
              child: CircularProgressIndicator(
                color: MovixColors.accentCrimson,
              ),
            ),

          // 5. Error State
          if (_hasError)
            Center(
              child: Container(
                margin: const EdgeInsets.all(24),
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: MovixColors.surface.withValues(alpha: 0.94),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: MovixColors.error.withValues(alpha: 0.5)),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.error_outline_rounded,
                        color: MovixColors.error, size: 42),
                    const SizedBox(height: 10),
                    Text(
                      l10n.t('playback_error'),
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    if (_errorMessage != null) ...[
                      const SizedBox(height: 6),
                      Text(
                        _errorMessage!,
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: MovixColors.textSecondary,
                          fontSize: 12,
                        ),
                      ),
                    ],
                    const SizedBox(height: 16),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        OutlinedButton(
                          onPressed: () => Navigator.pop(context),
                          child: Text(l10n.t('cancel')),
                        ),
                        const SizedBox(width: 12),
                        FilledButton.icon(
                          onPressed: () => _openVideo(_currentVideo),
                          style: FilledButton.styleFrom(
                            backgroundColor: MovixColors.accentCrimson,
                          ),
                          icon: const Icon(Icons.refresh_rounded, size: 18),
                          label: Text(l10n.t('retry')),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),

          // 6. Gesture HUD Pill (Brightness / Volume / Seek)
          if (_hudLabel != null)
            Center(
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.78),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: Colors.white12),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(_hudIcon, color: MovixColors.accentAmber, size: 28),
                    const SizedBox(height: 6),
                    Text(
                      _hudLabel!,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    if (_hudProgress != null) ...[
                      const SizedBox(height: 8),
                      SizedBox(
                        width: 120,
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(4),
                          child: LinearProgressIndicator(
                            value: _hudProgress,
                            minHeight: 4,
                            backgroundColor: Colors.white24,
                            valueColor: const AlwaysStoppedAnimation<Color>(
                              MovixColors.accentCrimson,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),

          // 7. Screen Locked Overlay
          if (_isLocked && _controlsVisible)
            Positioned(
              left: 20,
              top: 0,
              bottom: 0,
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    FloatingActionButton.small(
                      heroTag: 'unlock_btn',
                      backgroundColor: Colors.black.withValues(alpha: 0.75),
                      onPressed: () {
                        setState(() => _isLocked = false);
                        _scheduleHideControls();
                      },
                      child: const Icon(Icons.lock_open_rounded,
                          color: MovixColors.accentAmber),
                    ),
                    const SizedBox(height: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.7),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        l10n.t('screen_locked'),
                        style: const TextStyle(
                            color: Colors.white70, fontSize: 11),
                      ),
                    ),
                  ],
                ),
              ),
            ),

          // 8. Full Controls Overlay
          if (!_isLocked)
            IgnorePointer(
              ignoring: !_controlsVisible,
              child: AnimatedOpacity(
                opacity: _controlsVisible ? 1.0 : 0.0,
                duration: const Duration(milliseconds: 220),
                child: _buildControlsOverlay(l10n),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildControlsOverlay(AppLocalizations l10n) {
    final userData = ref.watch(userDataProvider);
    final isFav = userData.favorites.contains(_currentVideo.path);
    final maxMs =
        _duration.inMilliseconds > 0 ? _duration.inMilliseconds.toDouble() : 1.0;
    final currentMs = (_isDraggingSeek ? _dragSeekTarget : _position)
        .inMilliseconds
        .toDouble()
        .clamp(0.0, maxMs);

    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Colors.black.withValues(alpha: _cinemaMode ? 0.6 : 0.78),
            Colors.transparent,
            Colors.transparent,
            Colors.black.withValues(alpha: _cinemaMode ? 0.65 : 0.85),
          ],
          stops: const [0.0, 0.25, 0.72, 1.0],
        ),
      ),
      child: SafeArea(
        child: Column(
          children: [
            // --- TOP BAR ---
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              child: Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.arrow_back_rounded,
                        color: Colors.white),
                    onPressed: () => Navigator.pop(context),
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          _currentVideo.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        if (!_cinemaMode)
                          Row(
                            children: [
                              if (_loopPointA != null && _loopPointB != null)
                                _statusChip(l10n.t('ab_loop_active')),
                              if (_sleepMinutesRemaining != null)
                                _statusChip(
                                    '${_sleepMinutesRemaining}m ⏱'),
                              if (_stopAtEndOfVideo)
                                _statusChip(l10n.t('timer_end_of_video')),
                            ],
                          ),
                      ],
                    ),
                  ),
                  if (!_cinemaMode) ...[
                    IconButton(
                      tooltip: l10n.t('favorites'),
                      icon: Icon(
                        isFav
                            ? Icons.favorite_rounded
                            : Icons.favorite_border_rounded,
                        color: isFav ? MovixColors.accentCrimson : Colors.white,
                      ),
                      onPressed: () => ref
                          .read(userDataProvider.notifier)
                          .toggleFavorite(_currentVideo.path),
                    ),
                    IconButton(
                      tooltip: l10n.t('pip_mode'),
                      icon: const Icon(Icons.picture_in_picture_alt_rounded,
                          color: Colors.white),
                      onPressed: () => MovixNativeBridge.enterPictureInPicture(),
                    ),
                    IconButton(
                      tooltip: l10n.t('cast'),
                      icon: const Icon(Icons.cast_rounded, color: Colors.white),
                      onPressed: () async {
                        final ok = await MovixNativeBridge.openCastSettings();
                        if (mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                l10n.t(ok ? 'cast_opened' : 'cast_unavailable'),
                              ),
                            ),
                          );
                        }
                      },
                    ),
                  ],
                  IconButton(
                    tooltip: l10n.t('cinema_mode'),
                    icon: Icon(
                      _cinemaMode
                          ? Icons.theaters_rounded
                          : Icons.theaters_outlined,
                      color:
                          _cinemaMode ? MovixColors.accentAmber : Colors.white,
                    ),
                    onPressed: () {
                      setState(() => _cinemaMode = !_cinemaMode);
                      _showHud(
                        Icons.theaters_rounded,
                        l10n.t(
                            _cinemaMode ? 'cinema_mode_on' : 'cinema_mode_off'),
                      );
                    },
                  ),
                  IconButton(
                    icon: const Icon(Icons.more_vert_rounded,
                        color: Colors.white),
                    onPressed: _openMoreSheet,
                  ),
                ],
              ),
            ),

            // --- CENTER TRANSPORT CONTROLS + MX-STYLE FLOATING ROTATE BUTTON ---
            Expanded(
              child: Stack(
                children: [
                  Center(
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        if (widget.playlist.length > 1)
                          IconButton(
                            iconSize: 30,
                            color: _currentIndex > 0
                                ? Colors.white
                                : Colors.white30,
                            icon: const Icon(Icons.skip_previous_rounded),
                            onPressed: _currentIndex > 0
                                ? () => _playIndex(_currentIndex - 1)
                                : null,
                          ),
                        const SizedBox(width: 8),
                        IconButton(
                          iconSize: 38,
                          color: Colors.white,
                          icon: const Icon(Icons.replay_10_rounded),
                          onPressed: () => _seekRelative(-10),
                        ),
                        const SizedBox(width: 22),
                        GestureDetector(
                          onTap: () {
                            _player.playOrPause();
                            _scheduleHideControls();
                          },
                          child: Container(
                            width: 68,
                            height: 68,
                            decoration: BoxDecoration(
                              gradient: MovixColors.brandGradient,
                              shape: BoxShape.circle,
                              boxShadow: [
                                BoxShadow(
                                  color: MovixColors.accentCrimson
                                      .withValues(alpha: 0.45),
                                  blurRadius: 20,
                                ),
                              ],
                            ),
                            child: Icon(
                              _isPlaying
                                  ? Icons.pause_rounded
                                  : Icons.play_arrow_rounded,
                              color: Colors.white,
                              size: 40,
                            ),
                          ),
                        ),
                        const SizedBox(width: 22),
                        IconButton(
                          iconSize: 38,
                          color: Colors.white,
                          icon: const Icon(Icons.forward_10_rounded),
                          onPressed: () => _seekRelative(10),
                        ),
                        const SizedBox(width: 8),
                        if (widget.playlist.length > 1)
                          IconButton(
                            iconSize: 30,
                            color: _currentIndex + 1 < widget.playlist.length
                                ? Colors.white
                                : Colors.white30,
                            icon: const Icon(Icons.skip_next_rounded),
                            onPressed: _currentIndex + 1 < widget.playlist.length
                                ? () => _playIndex(_currentIndex + 1)
                                : null,
                          ),
                      ],
                    ),
                  ),
                  // Floating MX Player-style Quick Rotate Button (Tap = flip, Hold = modes)
                  Positioned(
                    left: 16,
                    bottom: 8,
                    child: Tooltip(
                      message: l10n.t('rotation_hint'),
                      child: Material(
                        color: Colors.black.withValues(alpha: 0.58),
                        shape: const CircleBorder(
                          side: BorderSide(color: Colors.white24, width: 1),
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: InkWell(
                          onTap: _quickFlipRotation,
                          onLongPress: _showRotationModeSheet,
                          child: Padding(
                            padding: const EdgeInsets.all(11),
                            child: Icon(
                              _rotationIcon(_rotationMode),
                              color: _rotationMode == RotationMode.autoSensor
                                  ? Colors.white
                                  : MovixColors.accentAmber,
                              size: 22,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // --- BOTTOM SEEK BAR & TOOLS ---
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      Text(
                        MovixFormatters.formatDuration(
                          _isDraggingSeek ? _dragSeekTarget : _position,
                        ),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Expanded(
                        child: Slider(
                          value: currentMs,
                          min: 0,
                          max: maxMs,
                          onChangeStart: (_) {
                            _hideControlsTimer?.cancel();
                            setState(() => _isDraggingSeek = true);
                          },
                          onChanged: (v) {
                            setState(() {
                              _dragSeekTarget =
                                  Duration(milliseconds: v.round());
                            });
                          },
                          onChangeEnd: (v) {
                            setState(() => _isDraggingSeek = false);
                            _player.seek(Duration(milliseconds: v.round()));
                            _scheduleHideControls();
                          },
                        ),
                      ),
                      Text(
                        MovixFormatters.formatDuration(_duration),
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                  if (!_cinemaMode)
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          _bottomAction(
                            icon: Icons.lock_outline_rounded,
                            label: l10n.t('screen_locked').split(' ').first,
                            onTap: () => setState(() => _isLocked = true),
                          ),
                          _bottomAction(
                            icon: Icons.speed_rounded,
                            label: '${_playbackSpeed}x',
                            onTap: _showSpeedSheet,
                          ),
                          _bottomAction(
                            icon: Icons.subtitles_rounded,
                            label: l10n.t('subtitles'),
                            onTap: _openSubtitleSheet,
                          ),
                          _bottomAction(
                            icon: Icons.audiotrack_rounded,
                            label: l10n.t('audio'),
                            onTap: _openAudioEqSheet,
                          ),
                          _bottomAction(
                            icon: Icons.aspect_ratio_rounded,
                            label: _aspectRatioLabel(l10n, _aspectRatio),
                            onTap: _cycleAspectRatio,
                          ),
                          _bottomAction(
                            icon: _rotationIcon(_rotationMode),
                            label: _rotationLabel(l10n, _rotationMode),
                            onTap: _showRotationModeSheet,
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _statusChip(String text) {
    return Container(
      margin: const EdgeInsets.only(right: 6, top: 2),
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: MovixColors.accentCrimson.withValues(alpha: 0.35),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        text,
        style: const TextStyle(color: Colors.white, fontSize: 10),
      ),
    );
  }

  Widget _bottomAction({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: () {
        onTap();
        _scheduleHideControls();
      },
      borderRadius: BorderRadius.circular(10),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: Colors.white, size: 18),
            const SizedBox(width: 5),
            Text(
              label,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 12,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _aspectRatioLabel(AppLocalizations l10n, AspectRatioMode mode) {
    switch (mode) {
      case AspectRatioMode.fit:
        return l10n.t('aspect_fit');
      case AspectRatioMode.fill:
        return l10n.t('aspect_fill');
      case AspectRatioMode.stretch:
        return l10n.t('aspect_stretch');
      case AspectRatioMode.ratio16x9:
        return l10n.t('aspect_16_9');
      case AspectRatioMode.ratio4x3:
        return l10n.t('aspect_4_3');
      case AspectRatioMode.cinema21x9:
        return l10n.t('aspect_21_9');
    }
  }

  void _cycleAspectRatio() {
    final nextIdx = (_aspectRatio.index + 1) % AspectRatioMode.values.length;
    setState(() => _aspectRatio = AspectRatioMode.values[nextIdx]);
    final l10n = AppLocalizations.of(context);
    _showHud(
      Icons.aspect_ratio_rounded,
      _aspectRatioLabel(l10n, _aspectRatio),
    );
  }

  void _showSpeedSheet() {
    final l10n = AppLocalizations.of(context);
    const speeds = [0.25, 0.5, 0.75, 1.0, 1.25, 1.5, 1.75, 2.0, 2.5, 3.0];
    showModalBottomSheet(
      context: context,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                l10n.t('speed'),
                style:
                    const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 14),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: speeds.map((s) {
                  final selected = (_playbackSpeed - s).abs() < 0.01;
                  return ChoiceChip(
                    label: Text('${s}x'),
                    selected: selected,
                    selectedColor: MovixColors.accentCrimson,
                    onSelected: (_) {
                      setState(() => _playbackSpeed = s);
                      _player.setRate(s);
                      Navigator.pop(ctx);
                    },
                  );
                }).toList(),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _openSubtitleSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (_) => SubtitleSheet(
        player: _player,
        settings: _subtitleSettings,
        onSettingsChanged: (updated) {
          setState(() => _subtitleSettings = updated);
          _applySubtitleDelay(updated.delaySeconds);
          ref.read(settingsProvider.notifier).update(
                (s) => s.copyWith(subtitleSettings: updated),
              );
        },
      ),
    );
  }

  void _openAudioEqSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (_) => AudioEqualizerSheet(
        player: _player,
        eqSettings: _eqSettings,
        onEqChanged: _applyEqualizer,
      ),
    );
  }

  void _openMoreSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (_) => PlayerMoreSheet(
        video: _currentVideo,
        sleepMinutes: _sleepMinutesRemaining,
        stopAtEndOfVideo: _stopAtEndOfVideo,
        loopPointA: _loopPointA,
        loopPointB: _loopPointB,
        currentPosition: _position,
        cinemaMode: _cinemaMode,
        onSelectSleepTimer: (mins, endOfVideo) =>
            _setSleepTimer(mins, endOfVideo: endOfVideo),
        onSetPointA: () => setState(() => _loopPointA = _position),
        onSetPointB: () {
          if (_loopPointA != null && _position > _loopPointA!) {
            setState(() => _loopPointB = _position);
          }
        },
        onClearLoop: () => setState(() {
          _loopPointA = null;
          _loopPointB = null;
        }),
        onToggleCinemaMode: () => setState(() => _cinemaMode = !_cinemaMode),
        onEnterPip: () => MovixNativeBridge.enterPictureInPicture(),
        onShowInfo: () => showVideoInfoSheet(context, _currentVideo),
        onAddToPlaylist: () =>
            showAddToPlaylistSheet(context, ref, _currentVideo),
      ),
    );
  }
}
