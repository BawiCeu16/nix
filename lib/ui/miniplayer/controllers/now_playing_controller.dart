import 'dart:async';
import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/gestures.dart';
import 'package:provider/provider.dart';

import 'package:nix/core/math_utils.dart';
import 'package:nix/core/haptic_utils.dart';
import 'package:nix/core/motion.dart';
import 'package:nix/providers/will_pop_provider.dart';
import 'package:nix/providers/current_music_provider.dart';
import 'package:nix/providers/settings_provider.dart';
import 'package:nix/models/music/track.dart';
import 'package:nix/ui/miniplayer/models/animation_data.dart';

/// Active gesture mode for gesture locking.
enum ActiveGesture { none, vertical, horizontal }

/// Calculates animation values, thresholds, and physics curves for the NowPlaying sheet.
class NowPlayingPhysics {
  static const Curve bouncingCurve = NixCurves.bouncing;
  static const double headRoom = 50.0;
  static const double actuationOffset = 100.0;
  static const double deadSpace = 100.0;
  static const double sActuationMulti = 1.5;

  /// Dynamically computes touch deadspace at the bottom of the viewport.
  /// In portrait (navBarHeight > 0), reserves navBarHeight + bottomInset.
  /// In landscape (navBarHeight == 0), reserves only bottomInset (or 0.0),
  /// completely eliminating touch deadzones on the landscape miniplayer.
  static double getDeadSpace({
    required double navBarHeight,
    required double bottomInset,
  }) {
    return navBarHeight > 0 ? (navBarHeight + bottomInset) : bottomInset;
  }

  /// Computes compact bottom-up vertical offsets for Portrait (`!isLandscape`)
  /// lyrics-on mode, keeping balanced clearance across the three bottom rows
  /// while maximizing vertical space for lyrics.
  static ({
    double controlsBottom,
    double sliderBottom,
    double artBottom,
    double trackInfoContainerBottom,
    double lyricsSectionBottom,
  })
  portraitLyricsOffsets({
    required double maxOffset,
    required double bottomInset,
    double sliderEstimatedHeight = 56.0,
    double controlsHeight = 70.0,
    double artSize = 60.0,
  }) {
    final double controlsToSliderGap = (maxOffset * 0.010).clamp(8.0, 11.0);
    final double sliderToArtGap = (maxOffset * 0.010).clamp(7.0, 10.0);
    final double safeBottomClearance = math.max(0.0, bottomInset) * 0.75;
    final double controlsBottom =
        safeBottomClearance + (maxOffset * 0.032).clamp(24.0, 36.0);
    final double sliderBottom =
        controlsBottom + controlsHeight + controlsToSliderGap;
    final double artBottom =
        sliderBottom + sliderEstimatedHeight + sliderToArtGap;
    // Align TrackInfo's 82px (+8px vertical padding -> center at +49px)
    // vertically with the 60px artwork thumbnail (center at artBottom + 30px).
    final double trackInfoContainerBottom = artBottom - 19.0;
    final double lyricsSectionBottom = artBottom + artSize + 6.0;
    return (
      controlsBottom: controlsBottom,
      sliderBottom: sliderBottom,
      artBottom: artBottom,
      trackInfoContainerBottom: trackInfoContainerBottom,
      lyricsSectionBottom: lyricsSectionBottom,
    );
  }

  /// Applies staged offset clamping based on active sheet position and user settings.
  static double applyStagedClamping({
    required double currentOffset,
    required double prevOffset,
    required double maxOffset,
    required SettingsProvider settings,
  }) {
    double lowerBound = -1.1 * headRoom;
    double upperBound = maxOffset * 2;

    if (prevOffset < 10.0 && settings.swipeToDismiss) {
      lowerBound = -0.11 * maxOffset;
      upperBound = maxOffset;
    } else if (prevOffset < maxOffset - 10.0) {
      upperBound = maxOffset;
    } else if (prevOffset > maxOffset + 10.0) {
      lowerBound = maxOffset;
    }

    return currentOffset.clamp(lowerBound, upperBound);
  }

  /// Transforms raw progress value into fully computed [PlayerAnimationData].
  static PlayerAnimationData calculateAnimationData({
    required double progressValue,
    required double maxOffset,
    required double topInset,
    required double bottomInset,
    double navBarHeight = 80.0,
    required bool bounceUp,
    required bool bounceDown,
  }) {
    final double clampedProgressValue = progressValue.clamp(0, 1);
    final double inverseProgressValue = 1 - progressValue;
    final double inverseClampedProgressValue = 1 - clampedProgressValue;

    final double reverseProgressValue = inverseAboveOne(progressValue);
    final double reverseClampedProgressValue = reverseProgressValue.clamp(0, 1);

    final double queueProgressValue = progressValue.clamp(1.0, 3.0) - 1.0;
    final double queueClampedProgressValue = queueProgressValue.clamp(0.0, 1.0);

    final double bounceProgressValue = !bounceUp
        ? !bounceDown
              ? reverseProgressValue
              : 1 - (progressValue - 1)
        : progressValue;
    final double bounceClampedProgressValue = bounceProgressValue.clamp(
      0.0,
      1.0,
    );

    final BorderRadius borderRadius = BorderRadius.only(
      topLeft: Radius.circular(20.0 + 6.0 * progressValue),
      topRight: Radius.circular(20.0 + 6.0 * progressValue),
      bottomLeft: Radius.circular(
        20.0 * (1 - progressValue * 10 + 9).clamp(0, 1),
      ),
      bottomRight: Radius.circular(
        20.0 * (1 - progressValue * 10 + 9).clamp(0, 1),
      ),
    );

    final double bottomOffset =
        (-navBarHeight * inverseClampedProgressValue +
            progressValue.clamp(-1, 0) * -200) -
        (bottomInset * inverseClampedProgressValue);

    final double opacity = (bounceClampedProgressValue * 5 - 4).clamp(0, 1);
    final double fastOpacity = (bounceClampedProgressValue * 10 - 9).clamp(
      0,
      1,
    );
    final double topRowOpacity = reverseClampedProgressValue;

    double panelHeight = maxOffset / 1.6;
    if (progressValue > 1.0) {
      panelHeight = rangeProgress(
        a: panelHeight,
        b: maxOffset / 1.6 - 100.0 - topInset,
        c: queueClampedProgressValue,
      );
    }

    return PlayerAnimationData(
      progress: progressValue,
      clampedProgress: clampedProgressValue,
      inverseProgress: inverseProgressValue,
      inverseClampedProgress: inverseClampedProgressValue,
      reverseProgress: reverseProgressValue,
      reverseClampedProgress: reverseClampedProgressValue,
      queueProgress: queueProgressValue,
      queueClampedProgress: queueClampedProgressValue,
      bounceProgress: bounceProgressValue,
      bounceClampedProgress: bounceClampedProgressValue,
      opacity: opacity,
      fastOpacity: fastOpacity,
      topRowOpacity: topRowOpacity,
      bottomOffset: bottomOffset,
      panelHeight: panelHeight,
      borderRadius: borderRadius,
    );
  }
}

/// Controller managing all physics, gesture locks, animation controllers, and state calculations for the NowPlaying sheet.
class NowPlayingController with ChangeNotifier {
  // Vertical Physics State
  double offset = 0.0;
  double prevOffset = 0.0;
  late Size screenSize;
  late double maxOffset;
  late double topInset;
  late double bottomInset;
  double navBarHeight = 80.0;
  double navRailWidth = 0.0;
  bool _dimensionsInitialized = false;
  VelocityTracker velocity = VelocityTracker.withKind(PointerDeviceKind.touch);

  /// Dynamically calculates deadSpace based on orientation insets.
  double get deadSpace => NowPlayingPhysics.getDeadSpace(
    navBarHeight: navBarHeight,
    bottomInset: bottomInset,
  );

  bool bounceUp = false;
  bool bounceDown = false;

  // Horizontal Physics (Track Swiping) State
  double sOffset = 0.0;
  double sPrevOffset = 0.0;
  double stParallax = 1.0;
  double siParallax = 1.0;
  late double sMaxOffset;
  late AnimationController sAnim;

  // Queue View Scroll Controller
  late ScrollController queueScrollController;

  // Playback & Lyrics Animation Controllers
  late AnimationController playPauseAnim;
  late AnimationController lyricsAnim;

  // Gesture Locking & Drag State
  ActiveGesture activeGesture = ActiveGesture.none;
  bool isReordering = false;
  bool isFingerDown = false;
  double startY = 0.0;

  late AnimationController _sheetAnimation;
  CurrentMusicProvider? _currentMusic;
  SettingsProvider? _settingsProvider;
  WillPopProvider? _willPopProvider;
  bool Function()? _registeredPopper;
  StreamSubscription<bool>? _playingStreamSub;
  StreamSubscription<Track>? _trackPlayedSub;
  bool _isSnapping = false;
  bool _isDisposed = false;

  SettingsProvider _readSettings(BuildContext context) =>
      _settingsProvider ??= context.read<SettingsProvider>();

  CurrentMusicProvider _readMusic(BuildContext context) =>
      _currentMusic ??= context.read<CurrentMusicProvider>();

  /// Returns whether [globalPosition] is inside the collapsed Miniplayer container bounds.
  /// If the player is already expanded beyond miniplayer threshold, returns true.
  bool isInsideMiniplayer(Offset globalPosition) {
    if (offset > maxOffset * 0.4) return true;
    try {
      final data = calculateAnimationData(_sheetAnimation.value);
      final double hPadding =
          12.0 * (1 - data.clampedProgress * 10 + 9).clamp(0.0, 1.0);
      final double vPadding = 12.0 * data.inverseClampedProgress;
      final double containerHeight = rangeProgress(
        a: 82.0,
        b: data.panelHeight,
        c: data.progress.clamp(0.0, 3.0),
      );
      final double bottom = screenSize.height + data.bottomOffset - vPadding;
      final double top = bottom - containerHeight;
      final double left = navRailWidth + hPadding;
      final double right = screenSize.width - hPadding;

      final rect = Rect.fromLTRB(left, top, right, bottom);
      return rect.contains(globalPosition);
    } catch (_) {
      return true;
    }
  }

  AnimationController? _swipeFadeAnim;
  AnimationController get swipeFadeAnim => _swipeFadeAnim ?? sAnim;
  set swipeFadeAnim(AnimationController value) => _swipeFadeAnim = value;

  /// Returns whether a track swipe (next/previous) is currently active or animating.
  bool get isSwipingTrack =>
      activeGesture == ActiveGesture.horizontal ||
      _isSnapping ||
      (_swipeFadeAnim != null && _swipeFadeAnim!.value > 0.001) ||
      sAnim.value.abs() > 0.001;

  @visibleForTesting
  void setSheetAnimationForTesting(AnimationController controller) {
    _sheetAnimation = controller;
  }

  /// Initializes animation controllers, scroll listeners, and poppers.
  void init({
    required TickerProvider vsync,
    required AnimationController sheetAnimation,
    required BuildContext context,
  }) {
    _sheetAnimation = sheetAnimation;
    _settingsProvider = context.read<SettingsProvider>();
    _currentMusic = context.read<CurrentMusicProvider>();

    sAnim = AnimationController(
      vsync: vsync,
      lowerBound: -1,
      upperBound: 1,
      value: 0.0,
    );

    _swipeFadeAnim = AnimationController(
      vsync: vsync,
      duration: const Duration(milliseconds: 180),
      value: 0.0,
    );

    queueScrollController = ScrollController();
    queueScrollController.addListener(() {
      if (!queueScrollController.hasClients) return;
      if (!isFingerDown) return;
      final double scrollOffset = queueScrollController.offset;
      if (scrollOffset < 0 &&
          queueScrollController.position.userScrollDirection ==
              ScrollDirection.forward) {
        if (offset >= maxOffset * 2 - 10.0) {
          queueScrollController.jumpTo(0.0);
          activeGesture = ActiveGesture.vertical;
          offset += scrollOffset;
          offset = applyStagedClamping(
            offset,
            context.read<SettingsProvider>(),
          );
          _sheetAnimation.animateTo(
            offset / maxOffset,
            duration: Duration.zero,
          );
          notifyListeners();
        }
      }
    });

    final bool initiallyPlaying = context
        .read<CurrentMusicProvider>()
        .isPlaying;
    playPauseAnim = AnimationController(
      vsync: vsync,
      duration: const Duration(milliseconds: 500),
      value: initiallyPlaying ? 1.0 : 0.0,
    );

    lyricsAnim = AnimationController(
      vsync: vsync,
      duration: const Duration(milliseconds: 300),
    );

    // Register back-button handler once mounted
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_isDisposed || !context.mounted) return;
      _willPopProvider = context.read<WillPopProvider>();
      _registeredPopper = () {
        if (_isDisposed || !context.mounted) return true;
        final double normalizedOffset =
            (_dimensionsInitialized && maxOffset > 0)
            ? (offset / maxOffset)
            : _sheetAnimation.value;
        final double progress = math.max(
          _sheetAnimation.value,
          normalizedOffset,
        );
        final bool isTargetingMini =
            _dimensionsInitialized &&
            maxOffset > 0 &&
            !isFingerDown &&
            offset <= maxOffset * 0.02;

        debugPrint(
          "NowPlaying Popper: Invoked. progress: $progress, offset: $offset, maxOffset: $maxOffset, lyrics: ${lyricsAnim.value}",
        );
        if (progress > 1.05) {
          if (!_dimensionsInitialized ||
              maxOffset <= 0 ||
              offset > maxOffset * 1.02) {
            snapToExpanded(context, haptic: false);
          }
          return false;
        }
        if (!isTargetingMini && progress > 0.5 && lyricsAnim.value > 0.5) {
          toggleLyrics();
          return false;
        }
        if (progress > 0.02) {
          if (!_dimensionsInitialized ||
              maxOffset <= 0 ||
              offset > maxOffset * 0.02) {
            snapToMini(context, haptic: true);
          }
          return false;
        }
        return true;
      };
      _willPopProvider!.registerPopper(_registeredPopper);
    });

    // Listen to player state & track changes
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_isDisposed || !context.mounted) return;
      final currentMusic = context.read<CurrentMusicProvider>();
      _currentMusic = currentMusic;
      _playingStreamSub = currentMusic.isPlayingStream.listen((playing) {
        if (playing) {
          playPauseAnim.forward();
        } else {
          playPauseAnim.reverse();
        }
      });

      currentMusic.onBeforePlayNext = () async {
        final isAppResumed =
            WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed;
        if (isAppResumed &&
            _sheetAnimation.value > 0.4 &&
            !_isSnapping &&
            currentMusic.hasNextTrack) {
          _isSnapping = true;
          sOffset = sMaxOffset;
          try {
            await sAnim
                .animateWithMotion(NixSprings.sheetSnap, target: 1.0)
                .timeout(
                  const Duration(milliseconds: 280),
                  onTimeout: () => 1.0,
                );
          } catch (_) {}
        }
      };

      currentMusic.onAfterPlayNext = () {
        sOffset = 0;
        sAnim.value = 0.0;
        _isSnapping = false;
      };

      currentMusic.onBeforePlayPrevious = () async {
        final isAppResumed =
            WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed;
        if (isAppResumed &&
            _sheetAnimation.value > 0.4 &&
            !_isSnapping &&
            currentMusic.hasPreviousTrack) {
          _isSnapping = true;
          sOffset = -sMaxOffset;
          try {
            await sAnim
                .animateWithMotion(NixSprings.sheetSnap, target: -1.0)
                .timeout(
                  const Duration(milliseconds: 280),
                  onTimeout: () => -1.0,
                );
          } catch (_) {}
        }
      };

      currentMusic.onAfterPlayPrevious = () {
        sOffset = 0;
        sAnim.value = 0.0;
        _isSnapping = false;
      };
    });
  }

  /// Updates viewport dimensions based on active layout context.
  void updateDimensions({
    required Size screenSize,
    required double topInset,
    required double bottomInset,
    double navBarHeight = 80.0,
    double navRailWidth = 0.0,
  }) {
    final double oldMaxOffset = _dimensionsInitialized ? maxOffset : 0.0;
    final double oldSMaxOffset = _dimensionsInitialized ? sMaxOffset : 0.0;

    this.screenSize = screenSize;
    maxOffset = screenSize.height;
    sMaxOffset = screenSize.width;
    this.topInset = topInset;
    this.bottomInset = bottomInset;
    this.navBarHeight = navBarHeight;
    this.navRailWidth = navRailWidth;

    if (!_dimensionsInitialized) {
      _dimensionsInitialized = true;
      if (_sheetAnimation.value < 0.0) {
        _sheetAnimation.value = 0.0;
      }
      offset = _sheetAnimation.value * maxOffset;
      prevOffset = offset;
      return;
    }

    final bool heightChanged = (oldMaxOffset - maxOffset).abs() > 0.001;
    final bool widthChanged = (oldSMaxOffset - sMaxOffset).abs() > 0.001;

    if (heightChanged) {
      // 1. Resynchronize vertical offset to normalized sheet progress
      offset = _sheetAnimation.value * maxOffset;

      // 2. Resynchronize prevOffset & startY
      if (isFingerDown && oldMaxOffset > 0.0) {
        prevOffset = (prevOffset / oldMaxOffset) * maxOffset;
        startY = (startY / oldMaxOffset) * maxOffset;
      } else {
        prevOffset = offset;
      }

      // 3. Reset velocity tracker to discard stale cross-orientation pointer deltas
      velocity = VelocityTracker.withKind(PointerDeviceKind.touch);
    }

    if (widthChanged) {
      if (sAnim.value.abs() > 0.001 ||
          activeGesture == ActiveGesture.horizontal) {
        sOffset = sAnim.value * sMaxOffset;
        if (oldSMaxOffset > 0.0) {
          sPrevOffset = (sPrevOffset / oldSMaxOffset) * sMaxOffset;
        } else {
          sPrevOffset = sOffset;
        }
      } else {
        sOffset = 0.0;
        sPrevOffset = 0.0;
      }
    }
  }

  double applyStagedClamping(double currentOffset, SettingsProvider settings) {
    return NowPlayingPhysics.applyStagedClamping(
      currentOffset: currentOffset,
      prevOffset: prevOffset,
      maxOffset: maxOffset,
      settings: settings,
    );
  }

  PlayerAnimationData calculateAnimationData(double progressValue) {
    return NowPlayingPhysics.calculateAnimationData(
      progressValue: progressValue,
      maxOffset: maxOffset,
      topInset: topInset,
      bottomInset: bottomInset,
      navBarHeight: navBarHeight,
      bounceUp: bounceUp,
      bounceDown: bounceDown,
    );
  }

  void togglePlay(BuildContext context) {
    final settings = context.read<SettingsProvider>();
    final currentMusic = context.read<CurrentMusicProvider>();
    if (currentMusic.isPlaying) {
      currentMusic.pause();
    } else {
      currentMusic.play();
    }
    HapticUtils.trigger(settings);
  }

  void toggleLyrics() {
    lyricsAnim.animateWithMotion(
      NixSprings.lyricsPanel,
      target: lyricsAnim.value > 0.5 ? 0.0 : 1.0,
    );
  }

  // --- Vertical Snapping ---
  void verticalSnapping(BuildContext context) {
    final distance = prevOffset - offset;
    final speed = velocity.getVelocity().pixelsPerSecond.dy;
    const threshold = 500.0;
    final double verticalVel = maxOffset > 0.0
        ? (-speed / maxOffset).clamp(-4.5, 4.5)
        : 0.0;

    if (prevOffset > maxOffset + 100.0) {
      if ((speed > threshold && distance > 10) ||
          distance > NowPlayingPhysics.actuationOffset) {
        snapToExpanded(context, initialVelocity: verticalVel);
      } else {
        snapToQueue(context, initialVelocity: verticalVel);
      }
    } else if (prevOffset < maxOffset - 100.0) {
      if (-speed > threshold || -distance > NowPlayingPhysics.actuationOffset) {
        snapToExpanded(context, initialVelocity: verticalVel);
      } else if (context.read<SettingsProvider>().swipeToDismiss &&
          offset < -NowPlayingPhysics.actuationOffset / 2) {
        snapToDismissed(context, initialVelocity: verticalVel);
      } else {
        snapToMini(context, initialVelocity: verticalVel);
      }
    } else {
      if (speed > threshold || distance > NowPlayingPhysics.actuationOffset) {
        snapToMini(context, initialVelocity: verticalVel);
      } else if (-speed > threshold ||
          -distance > NowPlayingPhysics.actuationOffset) {
        snapToQueue(context, initialVelocity: verticalVel);
      } else {
        snapToExpanded(context, initialVelocity: verticalVel);
      }
    }
  }

  void snapToExpanded(
    BuildContext context, {
    bool haptic = true,
    double initialVelocity = 0.0,
  }) {
    if (activeGesture == ActiveGesture.horizontal ||
        sAnim.value.abs() > 0.001 ||
        (_swipeFadeAnim != null && _swipeFadeAnim!.value > 0.0)) {
      activeGesture = ActiveGesture.none;
      sOffset = 0;
      sAnim.animateTo(0.0, duration: Duration.zero);
      _swipeFadeAnim?.value = 0.0;
    }
    offset = maxOffset;
    if (prevOffset < maxOffset) bounceUp = true;
    if (prevOffset > maxOffset) bounceDown = true;
    snap(context, haptic: haptic, initialVelocity: initialVelocity);
  }

  void snapToMini(
    BuildContext context, {
    bool haptic = true,
    double initialVelocity = 0.0,
  }) {
    if (activeGesture == ActiveGesture.horizontal ||
        sAnim.value.abs() > 0.001 ||
        (_swipeFadeAnim != null && _swipeFadeAnim!.value > 0.0)) {
      activeGesture = ActiveGesture.none;
      sOffset = 0;
      sAnim.animateTo(0.0, duration: Duration.zero);
      _swipeFadeAnim?.value = 0.0;
    }
    offset = 0;
    bounceDown = false;
    snap(context, haptic: haptic, initialVelocity: initialVelocity);
  }

  void snapToQueue(
    BuildContext context, {
    bool haptic = true,
    double initialVelocity = 0.0,
  }) {
    offset = maxOffset * 2;
    bounceUp = false;
    snap(context, haptic: haptic, initialVelocity: initialVelocity);
  }

  void snapToDismissed(
    BuildContext context, {
    bool haptic = true,
    double initialVelocity = 0.0,
  }) {
    offset = -0.1 * maxOffset;
    final settings = context.read<SettingsProvider>();
    _sheetAnimation
        .animateWithMotion(
          NixSprings.sheetSnap,
          target: -0.1,
          initialVelocity: initialVelocity,
        )
        .then((_) {
          if (haptic) {
            HapticUtils.trigger(settings, force: HapticForce.heavy);
          }
          context.read<CurrentMusicProvider>().stop();
        });
  }

  void snap(
    BuildContext context, {
    bool haptic = true,
    Curve? curve,
    double initialVelocity = 0.0,
  }) {
    final settings = _readSettings(context);
    final Motion motion = curve != null
        ? CurvedMotion(NixDurations.medium, curve)
        : NixSprings.sheetSnap;
    _sheetAnimation
        .animateWithMotion(
          motion,
          target: offset / maxOffset,
          initialVelocity: initialVelocity,
        )
        .then((_) {
          offset = _sheetAnimation.value * maxOffset;
          prevOffset = offset;
          if (haptic) {
            HapticUtils.trigger(settings);
          }
          bounceUp = false;
          bounceDown = false;
        });
  }

  // --- Horizontal Snapping ---
  void snapToPrev(BuildContext context, {double initialVelocity = 0.0}) {
    if (_isSnapping) return;
    final currentMusic = context.read<CurrentMusicProvider>();
    final settings = context.read<SettingsProvider>();

    if (!currentMusic.hasPreviousTrack) return;

    if (offset <= maxOffset * 0.4) {
      _isSnapping = true;
      notifyListeners();
      sOffset = -sMaxOffset;
      sAnim
          .animateWithMotion(
            NixSprings.trackSwipe,
            target: -1.0,
            initialVelocity: initialVelocity,
          )
          .then((_) async {
            currentMusic.playPrevious();
            sOffset = 0;
            sAnim.value = 0.0;
            HapticUtils.trigger(settings);
            _isSnapping = false;
            activeGesture = ActiveGesture.none;
            if (_swipeFadeAnim != null) {
              await _swipeFadeAnim!.animateWithMotion(
                NixSprings.effectsFast,
                target: 0.0,
              );
            }
            notifyListeners();
          });
      return;
    }

    final oldTrackId = currentMusic.currentTrack?.id;
    currentMusic.playPrevious().then((_) {
      if (currentMusic.currentTrack?.id != oldTrackId) {
        HapticUtils.trigger(settings);
      }
    });
  }

  void snapToCurrent({double initialVelocity = 0.0}) {
    activeGesture = ActiveGesture.none;
    sOffset = 0;
    notifyListeners();
    sAnim
        .animateWithMotion(
          NixSprings.trackSwipe,
          target: 0.0,
          initialVelocity: initialVelocity,
        )
        .then((_) async {
          if (_swipeFadeAnim != null) {
            await _swipeFadeAnim!.animateWithMotion(
              NixSprings.effectsFast,
              target: 0.0,
            );
          }
          activeGesture = ActiveGesture.none;
          notifyListeners();
        });
  }

  void snapToNext(BuildContext context, {double initialVelocity = 0.0}) {
    if (_isSnapping) return;
    final currentMusic = _readMusic(context);
    final settings = _readSettings(context);

    if (!currentMusic.hasNextTrack) return;

    if (offset <= maxOffset * 0.4) {
      _isSnapping = true;
      notifyListeners();
      sOffset = sMaxOffset;
      sAnim
          .animateWithMotion(
            NixSprings.trackSwipe,
            target: 1.0,
            initialVelocity: initialVelocity,
          )
          .then((_) async {
            currentMusic.playNext();
            sOffset = 0;
            sAnim.value = 0.0;
            HapticUtils.trigger(settings);
            _isSnapping = false;
            activeGesture = ActiveGesture.none;
            if (_swipeFadeAnim != null) {
              await _swipeFadeAnim!.animateWithMotion(
                NixSprings.effectsFast,
                target: 0.0,
              );
            }
            notifyListeners();
          });
      return;
    }

    final oldTrackId = currentMusic.currentTrack?.id;
    currentMusic.playNext().then((_) {
      if (currentMusic.currentTrack?.id != oldTrackId) {
        HapticUtils.trigger(settings);
      }
    });
  }

  // Pointer & Drag Handlers
  void onPointerDown(PointerDownEvent event) {
    isFingerDown = true;
    if (isReordering) return;
    if (event.position.dy > screenSize.height - deadSpace) {
      return;
    }
    startY = event.position.dy;
    activeGesture = ActiveGesture.none;
    if (sAnim.value.abs() <= 0.001 && !_isSnapping) {
      _swipeFadeAnim?.value = 0.0;
    }
    velocity.addPosition(event.timeStamp, event.position);
    offset = _sheetAnimation.value * maxOffset;
    prevOffset = offset;
    bounceUp = false;
    bounceDown = false;
    _pointerHandledVertical = false;
  }

  bool _pointerHandledVertical = false;

  double get _queueHandleLimit =>
      topInset + (screenSize.height <= 350.0 ? 84.0 : 114.0);

  void onPointerMove(PointerMoveEvent event, BuildContext context) {
    if (!isFingerDown) return;
    if (event.position.dy > screenSize.height - deadSpace) {
      return;
    }
    if (activeGesture == ActiveGesture.horizontal || isReordering) return;

    velocity.addPosition(event.timeStamp, event.position);

    final settings = _readSettings(context);
    final dy = event.delta.dy.abs();
    final dx = event.delta.dx.abs();

    if (activeGesture == ActiveGesture.none) {
      if (dy > dx && dy > 2) {
        if (offset >= maxOffset - 10.0) {
          final handleLimit = _queueHandleLimit;
          final bool isHandle = startY < handleLimit;
          if (!isHandle) return;
        }
        activeGesture = ActiveGesture.vertical;
      } else if (dx > dy && dx > 2) {
        if (offset > maxOffset + 10.0) return;
        if (offset <= maxOffset * 0.4 &&
            (!isInsideMiniplayer(event.position) ||
                !settings.swipeToChangeTrack)) {
          return;
        }
        activeGesture = ActiveGesture.horizontal;
        return;
      } else {
        return;
      }
    }

    final deltaY = event.delta.dy;
    final isUp = deltaY < 0;
    final isDown = deltaY > 0;

    if (offset >= maxOffset - 10.0) {
      final bool isAtTop =
          offset < (maxOffset * 2 - 10.0) ||
          !queueScrollController.hasClients ||
          queueScrollController.offset <= 0;
      final handleLimit = _queueHandleLimit;
      final bool isHandle = startY < handleLimit;

      if (!isHandle) {
        if (isUp && offset >= maxOffset * 2 - 1) return;
        if (isDown) {
          if (!isAtTop) return;
          final totalDy = event.position.dy - startY;
          if (totalDy < 20.0) return;
        }
      }
    }

    _pointerHandledVertical = true;
    offset -= deltaY;
    offset = applyStagedClamping(offset, settings);
    _sheetAnimation.animateTo(offset / maxOffset, duration: Duration.zero);
  }

  void onPointerUp(PointerUpEvent event, BuildContext context) {
    isFingerDown = false;
    _pointerHandledVertical = false;
    if (isReordering) return;
    if (activeGesture == ActiveGesture.vertical) {
      verticalSnapping(context);
      activeGesture = ActiveGesture.none;
    } else if (activeGesture == ActiveGesture.horizontal) {
      if (sAnim.value.abs() <= 0.001 && !_isSnapping) {
        activeGesture = ActiveGesture.none;
        _swipeFadeAnim?.value = 0.0;
      }
    }
  }

  void onPointerCancel(PointerCancelEvent event, BuildContext context) {
    isFingerDown = false;
    _pointerHandledVertical = false;
    if (isReordering) return;
    if (activeGesture == ActiveGesture.vertical) {
      verticalSnapping(context);
      activeGesture = ActiveGesture.none;
    } else if (activeGesture == ActiveGesture.horizontal) {
      activeGesture = ActiveGesture.none;
      if (sAnim.value.abs() > 0.001) {
        snapToCurrent();
      } else {
        _swipeFadeAnim?.value = 0.0;
      }
    }
  }

  void onTap(BuildContext context) {
    if (_sheetAnimation.value <
        (NowPlayingPhysics.actuationOffset / maxOffset)) {
      snapToExpanded(context);
    }
  }

  void onVerticalDragUpdate(DragUpdateDetails details, BuildContext context) {
    if (_pointerHandledVertical) return;
    if (activeGesture == ActiveGesture.horizontal || isReordering) return;
    if (details.globalPosition.dy > screenSize.height - deadSpace) {
      return;
    }
    if (activeGesture == ActiveGesture.none) {
      activeGesture = ActiveGesture.vertical;
    }
    final settings = _readSettings(context);
    final deltaY = details.primaryDelta ?? 0;
    final isUp = deltaY < 0;
    final isDown = deltaY > 0;

    if (offset >= maxOffset - 10.0) {
      final bool isAtTop =
          offset < (maxOffset * 2 - 10.0) ||
          !queueScrollController.hasClients ||
          queueScrollController.offset <= 0;
      final handleLimit = _queueHandleLimit;
      final bool isHandle = startY < handleLimit;

      if (!isHandle) {
        if (isUp && offset >= maxOffset * 2 - 1) return;
        if (isDown && !isAtTop) return;
      }
    }

    offset -= deltaY;
    offset = applyStagedClamping(offset, settings);
    _sheetAnimation.animateTo(offset / maxOffset, duration: Duration.zero);
  }

  void onVerticalDragEnd(DragEndDetails details, BuildContext context) {
    _pointerHandledVertical = false;
    activeGesture = ActiveGesture.none;
    verticalSnapping(context);
  }

  void onHorizontalDragStart(DragStartDetails details, BuildContext context) {
    if (offset > maxOffset) return;
    if (activeGesture == ActiveGesture.vertical) return;
    if (!_readSettings(context).swipeToChangeTrack) return;
    if (offset <= maxOffset * 0.4 &&
        !isInsideMiniplayer(details.globalPosition)) {
      return;
    }
    activeGesture = ActiveGesture.horizontal;
    sPrevOffset = sOffset;
    _swipeFadeAnim?.animateWithMotion(NixSprings.effectsFast, target: 1.0);
    notifyListeners();
  }

  void onHorizontalDragUpdate(DragUpdateDetails details, BuildContext context) {
    if (offset > maxOffset) return;
    final settings = _readSettings(context);
    if (!settings.swipeToChangeTrack) return;
    if (activeGesture == ActiveGesture.vertical) return;
    if (details.globalPosition.dy > screenSize.height - deadSpace) {
      return;
    }

    final currentMusic = _readMusic(context);
    final canNext = currentMusic.hasNextTrack;
    final canPrev = currentMusic.hasPreviousTrack;

    final double delta = details.primaryDelta ?? 0.0;
    sOffset -= delta;

    final double minClamp = canPrev ? -sMaxOffset : 0.0;
    final double maxClamp = canNext ? sMaxOffset : 0.0;

    sOffset = sOffset.clamp(minClamp, maxClamp);
    sAnim.animateTo(sOffset / sMaxOffset, duration: Duration.zero);
  }

  void onHorizontalDragEnd(DragEndDetails details, BuildContext context) {
    if (offset > maxOffset) return;
    activeGesture = ActiveGesture.none;
    final settings = _readSettings(context);
    if (!settings.swipeToChangeTrack) {
      snapToCurrent();
      return;
    }

    final currentMusic = _readMusic(context);
    final canNext = currentMusic.hasNextTrack;
    final canPrev = currentMusic.hasPreviousTrack;

    final distance = sPrevOffset - sOffset;
    final speed = velocity.getVelocity().pixelsPerSecond.dx;
    final double horizontalVel = sMaxOffset > 0.0
        ? (-speed / sMaxOffset).clamp(-8.0, 8.0)
        : 0.0;

    final double distanceThreshold = settings.fastSwipeArtwork
        ? 60.0
        : (NowPlayingPhysics.actuationOffset *
              NowPlayingPhysics.sActuationMulti);

    final double speedThreshold = settings.fastSwipeArtwork ? 400.0 : 1000.0;

    if (canPrev && (speed > speedThreshold || distance > distanceThreshold)) {
      snapToPrev(context, initialVelocity: horizontalVel);
    } else if (canNext &&
        (-speed > speedThreshold || -distance > distanceThreshold)) {
      snapToNext(context, initialVelocity: horizontalVel);
    } else {
      snapToCurrent(initialVelocity: horizontalVel);
    }
  }

  void onHorizontalDragCancel() {
    activeGesture = ActiveGesture.none;
    if (sAnim.value.abs() > 0.001) {
      snapToCurrent();
    } else {
      _swipeFadeAnim?.value = 0.0;
    }
  }

  @override
  void dispose() {
    _isDisposed = true;
    if (_registeredPopper != null) {
      _willPopProvider?.unregisterPopper(_registeredPopper!);
      _registeredPopper = null;
    }
    _willPopProvider = null;
    _playingStreamSub?.cancel();
    _trackPlayedSub?.cancel();
    if (_currentMusic != null) {
      _currentMusic!.onBeforePlayNext = null;
      _currentMusic!.onAfterPlayNext = null;
      _currentMusic!.onBeforePlayPrevious = null;
      _currentMusic!.onAfterPlayPrevious = null;
      _currentMusic = null;
    }
    sAnim.dispose();
    _swipeFadeAnim?.dispose();
    queueScrollController.dispose();
    playPauseAnim.dispose();
    lyricsAnim.dispose();
    super.dispose();
  }
}
