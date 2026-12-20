import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' show lerpDouble;
import 'package:material_ui/material_ui.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';
import 'package:loading_indicator_m3e/loading_indicator_m3e.dart';
import 'package:nix/core/math_utils.dart';
import 'package:nix/core/motion.dart';
import 'package:nix/ui/miniplayer/controllers/now_playing_controller.dart';
import 'package:nix/ui/widgets/buttons/expressive_tone_button.dart';
import 'package:nix/ui/widgets/dialogs/nix_dialog.dart';
import 'package:nix/ui/miniplayer/models/animation_data.dart';
import 'package:nix/providers/current_music_provider.dart';
import 'package:nix/providers/lyrics_provider.dart';
import 'package:nix/services/lyrics_service.dart';
import 'package:nix/models/music/track.dart';
import 'package:provider/provider.dart';
import 'package:flutter_remix/flutter_remix.dart';
import 'package:nix_design/nix_design.dart' show NixListView, NixListItem;
import 'package:nix/ui/widgets/buttons/nix_icon_button.dart';
import 'package:nix/ui/widgets/buttons/expressive_button.dart';

class LyricsSection extends StatefulWidget {
  final Animation<double> lyricsAnim;
  final PlayerAnimationData data;
  final double maxOffset;
  final double topInset;
  final double bottomInset;
  final Track? track;
  final bool isLandscape;

  const LyricsSection({
    super.key,
    required this.lyricsAnim,
    required this.data,
    required this.maxOffset,
    required this.topInset,
    this.bottomInset = 0.0,
    required this.track,
    this.isLandscape = false,
  });

  @override
  State<LyricsSection> createState() => _LyricsSectionState();
}

class _WaveFrameNotifier extends ChangeNotifier {
  void notify() => notifyListeners();
}

class _LyricsSectionState extends State<LyricsSection>
    with TickerProviderStateMixin {
  static const int _waterfallStepUs = 28000; // 28ms per visible line from top
  static const int _maxWaterfallRank = 10;
  static const int _maxWaterfallDelayUs = _waterfallStepUs * _maxWaterfallRank;
  static const int _historyRetentionUs = _maxWaterfallDelayUs + 140000;

  final ScrollController _scrollController = ScrollController();
  final GlobalKey _contentColumnKey = GlobalKey();
  final _WaveFrameNotifier _waveNotifier = _WaveFrameNotifier();

  late final SingleMotionController _scrollMotion;
  late final Ticker _waveTicker;

  LyricsProvider? _lyricsProvider;
  List<LyricLine>? _measuredLyricsRef;
  List<GlobalKey> _lineKeys = const [];
  List<double> _lineCenters = const [];
  List<double> _lineBottoms = const [];

  final List<({int us, double offset})> _scrollHistory = [];
  Duration _lastTickerElapsed = Duration.zero;
  int _clockUs = 0;
  int _lastMotionSampleUs = 0;
  int _firstVisibleIndex = 0;

  double _lastViewportHeight = 0.0;
  double _lastViewportWidth = 0.0;
  double _lastCenterPad = 0.0;
  bool _metricsDirty = true;
  bool _measureScheduled = false;
  bool _needsInitialJump = true;
  int? _pendingAnimateToIndex;
  bool _isProgrammaticJump = false;
  bool _waveSuppressedByUser = false;

  int _lastScrolledIndex = -1;
  bool _userScrolled = false;
  bool _isPlayerAbove = true;
  Timer? _scrollResumeTimer;

  bool? _lastSyncedVisible;
  bool _syncScheduled = false;

  @override
  void initState() {
    super.initState();
    _scrollMotion = SingleMotionController(
      vsync: this,
      motion: NixSprings.lyricsScroll,
      initialValue: 0.0,
      velocityTracking: const VelocityTracking.off(),
    )..addListener(_onScrollMotionChanged);
    _waveTicker = createTicker(_onWaveTick);
    widget.lyricsAnim.addListener(_onLyricsAnimChanged);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _syncVisibilityNow();
      }
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final newProvider = Provider.of<LyricsProvider>(context, listen: false);
    if (_lyricsProvider != newProvider) {
      _lyricsProvider?.removeListener(_onLyricsProviderChanged);
      _lyricsProvider = newProvider;
      _lyricsProvider?.addListener(_onLyricsProviderChanged);
    }
  }

  @override
  void didUpdateWidget(covariant LyricsSection oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.lyricsAnim != widget.lyricsAnim) {
      oldWidget.lyricsAnim.removeListener(_onLyricsAnimChanged);
      widget.lyricsAnim.addListener(_onLyricsAnimChanged);
    }
    if (oldWidget.track?.id != widget.track?.id) {
      _lastScrolledIndex = -1;
      _userScrolled = false;
      _isPlayerAbove = true;
      _needsInitialJump = true;
      _pendingAnimateToIndex = null;
      _metricsDirty = true;
      _scrollResumeTimer?.cancel();
      _scrollMotion.stop(canceled: true);
      _clearWave();
    }
    _scheduleSyncVisibility();
  }

  @override
  void dispose() {
    _scrollResumeTimer?.cancel();
    if (_waveTicker.isActive) {
      _waveTicker.stop();
    }
    _waveTicker.dispose();
    _scrollMotion.removeListener(_onScrollMotionChanged);
    _scrollMotion.dispose();
    _waveNotifier.dispose();
    _scrollController.dispose();
    _lyricsProvider?.removeListener(_onLyricsProviderChanged);
    widget.lyricsAnim.removeListener(_onLyricsAnimChanged);
    super.dispose();
  }

  void _onLyricsAnimChanged() {
    _syncVisibilityNow();
  }

  void _scheduleSyncVisibility() {
    final bool isLyricsVisible =
        widget.lyricsAnim.value > 0 && widget.data.bounceClampedProgress > 0;
    if (_lastSyncedVisible == isLyricsVisible || _syncScheduled) return;
    _syncScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _syncScheduled = false;
      if (mounted) {
        _syncVisibilityNow();
      }
    });
  }

  void _syncVisibilityNow() {
    if (!mounted) return;
    final bool isLyricsVisible =
        widget.lyricsAnim.value > 0 && widget.data.bounceClampedProgress > 0;
    if (_lastSyncedVisible == isLyricsVisible) return;
    _lastSyncedVisible = isLyricsVisible;
    if (!isLyricsVisible) {
      _lastScrolledIndex = -1;
      _userScrolled = false;
      _needsInitialJump = true;
      _pendingAnimateToIndex = null;
      _scrollResumeTimer?.cancel();
      _scrollMotion.stop(canceled: true);
      _clearWave();
    } else {
      _needsInitialJump = true;
      _metricsDirty = true;
    }
    context.read<LyricsProvider>().setActiveSync(isLyricsVisible);
  }

  void _ensureLineKeys(List<LyricLine>? lyrics) {
    final int count = lyrics?.length ?? 0;
    if (identical(lyrics, _measuredLyricsRef) && _lineKeys.length == count) {
      return;
    }
    _measuredLyricsRef = lyrics;
    _lineKeys = List<GlobalKey>.generate(count, (_) => GlobalKey());
    _lineCenters = const [];
    _lineBottoms = const [];
    _lastCenterPad = 0.0;
    _metricsDirty = true;
    _needsInitialJump = true;
  }

  void _schedulePostLayoutMeasure() {
    if (_measureScheduled) return;
    _measureScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _measureScheduled = false;
      if (!mounted) return;
      final bool measured = _measureAllLineMetrics();
      if (!measured) return;

      final int targetIdx =
          _pendingAnimateToIndex ?? (_lyricsProvider?.currentIndex ?? -1);
      final int safeTarget = targetIdx < 0
          ? 0
          : targetIdx.clamp(0, _lineKeys.length - 1);

      if (_needsInitialJump) {
        _needsInitialJump = false;
        _pendingAnimateToIndex = null;
        if (!_userScrolled) {
          _jumpToLineCentered(safeTarget);
        } else {
          _updatePlayerAboveState();
        }
      } else if (_pendingAnimateToIndex != null && !_userScrolled) {
        final idx = _pendingAnimateToIndex!;
        _pendingAnimateToIndex = null;
        _animateToLineCentered(idx);
      } else if (_userScrolled) {
        _updatePlayerAboveState();
      }
    });
  }

  bool _measureAllLineMetrics() {
    final contentContext = _contentColumnKey.currentContext;
    if (contentContext == null) return false;
    final contentBox = contentContext.findRenderObject() as RenderBox?;
    if (contentBox == null || !contentBox.attached) return false;

    final int count = _lineKeys.length;
    if (count == 0) {
      _lineCenters = const [];
      _lineBottoms = const [];
      _metricsDirty = false;
      return true;
    }

    final centers = List<double>.filled(count, 0.0);
    final bottoms = List<double>.filled(count, 0.0);

    for (int i = 0; i < count; i++) {
      final lineBox =
          _lineKeys[i].currentContext?.findRenderObject() as RenderBox?;
      if (lineBox == null || !lineBox.attached) {
        return false;
      }
      final offset = lineBox.localToGlobal(Offset.zero, ancestor: contentBox);
      final height = lineBox.size.height;
      centers[i] = offset.dy + height * 0.5;
      bottoms[i] = offset.dy + height;
    }

    _lineCenters = centers;
    _lineBottoms = bottoms;
    _metricsDirty = false;
    return true;
  }

  double _targetScrollOffsetForLine(int index) {
    if (!_scrollController.hasClients || _lineCenters.isEmpty) return 0.0;
    final int safeIndex = (index < 0 ? 0 : index).clamp(
      0,
      _lineCenters.length - 1,
    );
    final double vh = _lastViewportHeight > 0.0
        ? _lastViewportHeight
        : _scrollController.position.viewportDimension;
    final double raw = _lineCenters[safeIndex] - vh * 0.5;
    final pos = _scrollController.position;
    return raw.clamp(pos.minScrollExtent, pos.maxScrollExtent);
  }

  void _jumpToLineCentered(int index) {
    if (!_scrollController.hasClients) return;
    final double target = _targetScrollOffsetForLine(index);
    _scrollMotion.stop(canceled: true);
    _scrollMotion.value = target;
    _isProgrammaticJump = true;
    _scrollController.jumpTo(target);
    _isProgrammaticJump = false;
    _lastScrolledIndex = index;
    _updateFirstVisibleIndex(target);
    _clearWave();
  }

  void _animateToLineCentered(int index) {
    if (!mounted || _userScrolled) return;
    if (_metricsDirty || !_scrollController.hasClients) {
      _pendingAnimateToIndex = index;
      _schedulePostLayoutMeasure();
      return;
    }
    final double target = _targetScrollOffsetForLine(index);
    final double current = _scrollController.offset;
    _lastScrolledIndex = index;

    if ((target - current).abs() < 0.5) {
      _updateFirstVisibleIndex(current);
      return;
    }

    _waveSuppressedByUser = false;
    if (!_scrollMotion.isAnimating) {
      _scrollMotion.value = current;
      if (!_waveTicker.isActive) {
        _scrollHistory.clear();
        _scrollHistory.add((us: _clockUs, offset: current));
        _lastMotionSampleUs = _clockUs;
      }
    }

    final double distance = (target - current).abs();
    _scrollMotion.motion = distance > 220.0
        ? NixSprings.lyricsSeekScroll
        : NixSprings.lyricsScroll;

    _scrollMotion.animateTo(target);
    if (!_waveTicker.isActive) {
      _lastTickerElapsed = Duration.zero;
      _waveTicker.start();
    }
  }

  void _onScrollMotionChanged() {
    if (_waveSuppressedByUser || !_scrollController.hasClients) return;
    final pos = _scrollController.position;
    final double clamped = _scrollMotion.value.clamp(
      pos.minScrollExtent,
      pos.maxScrollExtent,
    );
    _isProgrammaticJump = true;
    _scrollController.jumpTo(clamped);
    _isProgrammaticJump = false;
    _updateFirstVisibleIndex(clamped);
  }

  void _onWaveTick(Duration elapsed) {
    final int stepUs = math.max(
      0,
      (elapsed - _lastTickerElapsed).inMicroseconds,
    );
    _lastTickerElapsed = elapsed;
    _clockUs += stepUs;

    if (_waveSuppressedByUser) {
      _clearWave();
      return;
    }

    final double currentOffset = _scrollController.hasClients
        ? _scrollController.offset
        : _scrollMotion.value;
    if (_scrollMotion.isAnimating) {
      _lastMotionSampleUs = _clockUs;
    }

    if (_scrollHistory.isNotEmpty && _scrollHistory.last.us == _clockUs) {
      _scrollHistory[_scrollHistory.length - 1] = (
        us: _clockUs,
        offset: currentOffset,
      );
    } else {
      _scrollHistory.add((us: _clockUs, offset: currentOffset));
    }

    final int cutoffUs = _clockUs - _historyRetentionUs;
    while (_scrollHistory.length > 2 && _scrollHistory[1].us <= cutoffUs) {
      _scrollHistory.removeAt(0);
    }

    _updateFirstVisibleIndex(currentOffset);
    _waveNotifier.notify();

    if (!_scrollMotion.isAnimating &&
        (_clockUs - _lastMotionSampleUs) >= _maxWaterfallDelayUs) {
      _clearWave();
    }
  }

  void _clearWave() {
    if (_waveTicker.isActive) {
      _waveTicker.stop();
    }
    _scrollHistory.clear();
    _waveNotifier.notify();
  }

  void _updateFirstVisibleIndex(double scrollOffset) {
    if (_lineBottoms.isEmpty) {
      _firstVisibleIndex = 0;
      return;
    }
    int low = 0;
    int high = _lineBottoms.length - 1;
    int first = _lineBottoms.length - 1;
    while (low <= high) {
      final mid = (low + high) >> 1;
      if (_lineBottoms[mid] > scrollOffset + 2.0) {
        first = mid;
        high = mid - 1;
      } else {
        low = mid + 1;
      }
    }
    _firstVisibleIndex = first;
  }

  double _sampleHistoryAt(int targetUs, {required double fallback}) {
    if (_scrollHistory.isEmpty) return fallback;
    if (targetUs <= _scrollHistory.first.us) {
      return _scrollHistory.first.offset;
    }
    final last = _scrollHistory.last;
    if (targetUs >= last.us) {
      return last.offset;
    }
    int low = 0;
    int high = _scrollHistory.length - 1;
    while (low + 1 < high) {
      final mid = (low + high) >> 1;
      if (_scrollHistory[mid].us <= targetUs) {
        low = mid;
      } else {
        high = mid;
      }
    }
    final a = _scrollHistory[low];
    final b = _scrollHistory[high];
    final int span = b.us - a.us;
    if (span <= 0) return b.offset;
    final double frac = ((targetUs - a.us) / span).clamp(0.0, 1.0);
    return a.offset + (b.offset - a.offset) * frac;
  }

  /// Computes the staggered vertical waterfall offset for line [index] so the
  /// topmost visible line moves first and lower lines cascade smoothly behind.
  double _waveOffsetForLine(int index) {
    if (_waveSuppressedByUser || _userScrolled || _scrollHistory.isEmpty) {
      return 0.0;
    }
    if (index <= _firstVisibleIndex) return 0.0;

    final int rank = (index - _firstVisibleIndex).clamp(0, _maxWaterfallRank);
    if (rank == 0) return 0.0;

    final int delayUs = rank * _waterfallStepUs;
    final double currentOffset = _scrollController.hasClients
        ? _scrollController.offset
        : 0.0;
    final double delayedOffset = _sampleHistoryAt(
      _clockUs - delayUs,
      fallback: currentOffset,
    );
    final double rawDy = currentOffset - delayedOffset;
    return rawDy.clamp(-12.0, 40.0);
  }

  void _onLyricsProviderChanged() {
    final provider = _lyricsProvider;
    if (provider == null || !mounted) return;

    final currentIndex = provider.currentIndex;
    if (_userScrolled) {
      _updatePlayerAboveState();
    }
    if (currentIndex != _lastScrolledIndex) {
      if (currentIndex >= 0) {
        _animateToLineCentered(currentIndex);
      } else if (provider.syncedLyrics != null &&
          provider.syncedLyrics!.isNotEmpty) {
        // Seeking back into intro before timestamp 0: return cleanly to top line.
        _animateToLineCentered(0);
      }
    }
  }

  /// Updates the directional arrow of `"Scroll to playing"` to match whether
  /// recentering the active lyric (or line 0 during intro) scrolls up or down.
  void _updatePlayerAboveState({ScrollDirection? scrollDirection}) {
    final provider = _lyricsProvider;
    if (provider == null || !_userScrolled || !_scrollController.hasClients) {
      return;
    }
    if (_metricsDirty || _lineCenters.isEmpty) {
      _schedulePostLayoutMeasure();
      return;
    }

    final int currentIdx = provider.currentIndex;
    final int effectiveIdx = (currentIdx < 0 ? 0 : currentIdx).clamp(
      0,
      _lineCenters.length - 1,
    );
    final double targetOffset = _targetScrollOffsetForLine(effectiveIdx);
    final double currentOffset = _scrollController.offset;
    final double delta = currentOffset - targetOffset;

    final bool isAbove;
    if (delta.abs() >= 2.0) {
      isAbove = delta > 0.0;
    } else if (scrollDirection == ScrollDirection.reverse) {
      isAbove = true;
    } else if (scrollDirection == ScrollDirection.forward) {
      isAbove = false;
    } else {
      isAbove = _isPlayerAbove;
    }

    if (_isPlayerAbove != isAbove && mounted) {
      setState(() {
        _isPlayerAbove = isAbove;
      });
    }
  }

  void _beginUserScroll({ScrollDirection? scrollDirection}) {
    _scrollResumeTimer?.cancel();
    _waveSuppressedByUser = true;
    _scrollMotion.stop(canceled: true);
    _clearWave();
    if (!_userScrolled && mounted) {
      setState(() => _userScrolled = true);
    }
    _updatePlayerAboveState(scrollDirection: scrollDirection);
  }

  void _scrollToCurrentTrack() {
    _scrollResumeTimer?.cancel();
    setState(() => _userScrolled = false);
    final provider = _lyricsProvider;
    if (provider != null) {
      final int idx = provider.currentIndex >= 0 ? provider.currentIndex : 0;
      _animateToLineCentered(idx);
    }
  }

  void _showManualSearchDialog(BuildContext context, Track? track) {
    if (track == null) return;

    NixDialog.show(
      context: context,
      title: 'Find Lyrics Manually',
      children: [
        _ManualSearchDialogContent(
          initialTitle: track.title,
          initialArtist: track.artist,
          onSubmit: (title, artist) =>
              _performManualSearch(title, artist, track),
        ),
      ],
    );
  }

  Future<void> _performManualSearch(
    String title,
    String artist,
    Track track,
  ) async {
    final lyricsProvider = context.read<LyricsProvider>();
    final results = await lyricsProvider.searchLyrics(title, artist);

    if (!mounted) return;
    if (results != null && results.isNotEmpty) {
      final cacheKey = lyricsProvider.getCacheKey(track.title, track.artist);
      _showSearchResultsDialog(context, results, cacheKey);
    } else {
      lyricsProvider.setLyricsNotFound();
    }
  }

  void _showSearchResultsDialog(
    BuildContext context,
    List results,
    String cacheKey,
  ) {
    NixDialog.show(
      context: context,
      title: 'Select Lyrics',
      children: [
        Builder(
          builder: (dialogContext) {
            final mediaQuery = MediaQuery.of(dialogContext);
            final availableHeight =
                (mediaQuery.size.height - mediaQuery.viewInsets.bottom).clamp(
                  0.0,
                  double.infinity,
                );
            final isLandscape = mediaQuery.size.width > mediaQuery.size.height;
            final isConstrained = availableHeight < 360.0 || isLandscape;

            final double dynamicMax = availableHeight * 0.48;
            final double minClamped = (availableHeight * 0.25).clamp(
              36.0,
              120.0,
            );
            final double listMaxHeight = math.min(
              350.0,
              math.max(minClamped, dynamicMax),
            );

            return ConstrainedBox(
              constraints: BoxConstraints(maxHeight: listMaxHeight),
              child: NixListView.builder(
                enableContainer: false,
                padding: EdgeInsets.zero,
                outerItemRadius: 16.0,
                shrinkWrap: true,
                enableAppearAnimation: false,
                enableItemTransitions: false,
                itemCount: results.length,
                itemBuilder: (itemContext, index) {
                  final result = results[index];
                  final trackName = result['trackName'] ?? 'Unknown Track';
                  final artistName = result['artistName'] ?? 'Unknown Artist';
                  final albumName = result['albumName'] ?? 'Unknown Album';
                  final hasSynced =
                      result['syncedLyrics'] != null &&
                      result['syncedLyrics'].toString().isNotEmpty;

                  return NixListItem(
                    backgroundColor: Theme.of(itemContext).colorScheme.surface,
                    contentPadding: isConstrained
                        ? const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          )
                        : const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 10,
                          ),
                    title: Text(
                      trackName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    subtitle: Text(
                      '$artistName • $albumName',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    trailing: hasSynced
                        ? const Icon(FlutterRemix.timer_line, size: 16)
                        : null,
                    onTap: () {
                      Navigator.of(dialogContext, rootNavigator: true).pop();
                      dialogContext.read<LyricsProvider>().selectManualLyrics(
                        Map<String, dynamic>.from(result as Map),
                        cacheKey,
                      );
                    },
                  );
                },
              ),
            );
          },
        ),
        const SizedBox(height: 12),
        Builder(
          builder: (dialogContext) {
            return SizedBox(
              width: double.infinity,
              child: ExpressiveToneButton(
                onPressed: () =>
                    Navigator.of(dialogContext, rootNavigator: true).pop(),
                child: const Text('Cancel'),
              ),
            );
          },
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final bool isVisible =
        widget.data.bounceClampedProgress > 0 &&
        widget.lyricsAnim.value > 0 &&
        (!widget.isLandscape || widget.data.queueClampedProgress < 1.0);
    if (!isVisible) {
      return const SizedBox.shrink();
    }

    final track = widget.track;
    final currentMusic = context.read<CurrentMusicProvider>();
    final lyricsState = context
        .select<
          LyricsProvider,
          ({
            bool isLoading,
            List<LyricLine>? syncedLyrics,
            String? plainLyrics,
            int currentIndex,
          })
        >(
          (p) => (
            isLoading: p.isLoading,
            syncedLyrics: p.syncedLyrics,
            plainLyrics: p.plainLyrics,
            currentIndex: p.currentIndex,
          ),
        );

    final isLoading = lyricsState.isLoading;
    final syncedLyrics = lyricsState.syncedLyrics;
    final plainLyrics = lyricsState.plainLyrics;
    final currentIndex = lyricsState.currentIndex;

    _ensureLineKeys(syncedLyrics);

    final topPosition = widget.topInset + 68.0;
    final portraitLyrics = NowPlayingPhysics.portraitLyricsOffsets(
      maxOffset: widget.maxOffset,
      bottomInset: widget.bottomInset,
    );
    final double targetBottom = math.min(
      math.max(0.0, portraitLyrics.lyricsSectionBottom),
      math.max(0.0, widget.maxOffset - topPosition - 80.0),
    );
    final double rawBottom = math.max(
      0.0,
      rangeProgress(
        a: (widget.maxOffset / 3.6) + 108.0,
        b: portraitLyrics.lyricsSectionBottom,
        c: widget.lyricsAnim.value,
      ),
    );
    final bottomPosition = math.min(
      rawBottom,
      math.max(0.0, widget.maxOffset - topPosition - 80.0),
    );
    final double settledPortraitHeight = math.max(
      80.0,
      widget.maxOffset - topPosition - targetBottom,
    );

    final List<double> fadeStops = widget.isLandscape
        ? const [0.0, 0.12, 0.88, 1.0]
        : const [0.0, 0.15, 0.85, 1.0];

    final double fadeOpacity = (widget.lyricsAnim.value * widget.data.opacity)
        .clamp(0.0, 1.0);
    final Color maskMidColor = fadeOpacity >= 0.999
        ? Colors.black
        : Colors.black.withValues(alpha: fadeOpacity);

    final Widget innerBody = isLoading
        ? const LoadingIndicatorM3E()
        : syncedLyrics != null
        ? LayoutBuilder(
            builder: (context, constraints) {
              final double vh = constraints.hasBoundedHeight
                  ? constraints.maxHeight
                  : 360.0;
              final double vw = constraints.hasBoundedWidth
                  ? constraints.maxWidth
                  : 320.0;
              final double centerPad = math.max(32.0, vh * 0.5);
              final bool widthChanged = (vw - _lastViewportWidth).abs() > 0.5;
              final bool heightChanged = (vh - _lastViewportHeight).abs() > 0.5;

              if (!widthChanged &&
                  heightChanged &&
                  !_metricsDirty &&
                  _lineCenters.length == syncedLyrics.length &&
                  _lineBottoms.length == syncedLyrics.length &&
                  _lastCenterPad > 0.0) {
                final double padDelta = centerPad - _lastCenterPad;
                if (padDelta.abs() > 0.05) {
                  for (int i = 0; i < _lineCenters.length; i++) {
                    _lineCenters[i] += padDelta;
                    _lineBottoms[i] += padDelta;
                  }
                }
              } else if (widthChanged) {
                _metricsDirty = true;
              }

              _lastViewportHeight = vh;
              _lastViewportWidth = vw;
              _lastCenterPad = centerPad;

              if (_metricsDirty || _needsInitialJump) {
                _schedulePostLayoutMeasure();
              } else if (heightChanged && !_userScrolled) {
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  if (mounted && !_userScrolled && !_metricsDirty) {
                    _jumpToLineCentered(_lyricsProvider?.currentIndex ?? 0);
                  }
                });
              }

              return RepaintBoundary(
                child: NotificationListener<ScrollNotification>(
                  onNotification: (notification) {
                    if (_isProgrammaticJump) return false;
                    if (notification is ScrollStartNotification &&
                        notification.dragDetails != null) {
                      _beginUserScroll();
                    } else if (notification is UserScrollNotification) {
                      _scrollResumeTimer?.cancel();
                      if (notification.direction != ScrollDirection.idle) {
                        _beginUserScroll(
                          scrollDirection: notification.direction,
                        );
                      } else if (_userScrolled) {
                        _updatePlayerAboveState();
                        _scrollResumeTimer = Timer(
                          const Duration(seconds: 5),
                          () {
                            if (mounted && _userScrolled) {
                              _scrollToCurrentTrack();
                            }
                          },
                        );
                      }
                    } else if ((notification is ScrollUpdateNotification ||
                            notification is ScrollEndNotification) &&
                        _userScrolled) {
                      _updatePlayerAboveState();
                    }
                    return false;
                  },
                  child: SingleChildScrollView(
                    controller: _scrollController,
                    physics: const NixSpringScrollPhysics(
                      springMotion: NixSprings.lyricsScroll,
                    ),
                    child: Padding(
                      key: _contentColumnKey,
                      padding: EdgeInsets.symmetric(vertical: centerPad),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          for (
                            int index = 0;
                            index < syncedLyrics.length;
                            index++
                          )
                            _SyncedLyricLineItem(
                              key: _lineKeys[index],
                              text: syncedLyrics[index].text,
                              isCurrent: index == currentIndex,
                              isPast: currentIndex >= 0 && index < currentIndex,
                              isLandscape: widget.isLandscape,
                              waveNotifier: _waveNotifier,
                              waveOffsetGetter: () => _waveOffsetForLine(index),
                              onTap: () {
                                _scrollResumeTimer?.cancel();
                                setState(() => _userScrolled = false);
                                currentMusic.seek(syncedLyrics[index].time);
                                _animateToLineCentered(index);
                              },
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            },
          )
        : SingleChildScrollView(
            physics: const NixSpringScrollPhysics(),
            padding: const EdgeInsets.symmetric(
              vertical: 50.0,
              horizontal: 8.0,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  plainLyrics ??
                      "Lyrics not found for\n${track?.title ?? 'this track'}",
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: widget.isLandscape ? 17.0 : 18.0,
                    height: 1.7,
                    fontWeight: FontWeight.w500,
                    color: Theme.of(
                      context,
                    ).colorScheme.onSurface.withValues(alpha: 0.8),
                  ),
                ),
                const SizedBox(height: 24),
                ExpressiveButton(
                  onPressed: () => _showManualSearchDialog(context, track),
                  child: const Text('Find Manually'),
                ),
              ],
            ),
          );

    final Widget paddedContent = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10.0),
      child: Center(child: innerBody),
    );

    final Widget maskedViewport = ClipRRect(
      borderRadius: BorderRadius.circular(24.0),
      child: ShaderMask(
        shaderCallback: (Rect rect) {
          return LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Colors.transparent,
              maskMidColor,
              maskMidColor,
              Colors.transparent,
            ],
            stops: fadeStops,
          ).createShader(rect);
        },
        blendMode: BlendMode.dstIn,
        child: widget.isLandscape
            ? paddedContent
            : LayoutBuilder(
                builder: (context, outerConstraints) {
                  return OverflowBox(
                    alignment: Alignment.topCenter,
                    minWidth: outerConstraints.minWidth,
                    maxWidth: outerConstraints.maxWidth,
                    minHeight: settledPortraitHeight,
                    maxHeight: settledPortraitHeight,
                    child: paddedContent,
                  );
                },
              ),
      ),
    );

    final Widget lyricsContent = Stack(
      children: [
        maskedViewport,
        if (syncedLyrics != null)
          Positioned(
            bottom: 20,
            left: 0,
            right: 0,
            child: IgnorePointer(
              ignoring: !_userScrolled,
              child: Center(
                child: SingleMotionBuilder(
                  value: _userScrolled ? 1.0 : 0.0,
                  motion: NixSprings.lyricsLineHighlight,
                  builder: (context, progress, child) {
                    final double opacity = (progress * fadeOpacity).clamp(
                      0.0,
                      1.0,
                    );
                    if (opacity <= 0.001) return const SizedBox.shrink();
                    final double slideY = (1.0 - progress) * 44.0;
                    return Opacity(
                      opacity: opacity >= 0.999 ? 1.0 : opacity,
                      child: Transform.translate(
                        offset: Offset(0, slideY),
                        child: child,
                      ),
                    );
                  },
                  child: NixIconButton(
                    onPressed: _scrollToCurrentTrack,
                    icon: SingleMotionBuilder(
                      value: _isPlayerAbove ? 1.0 : 0.0,
                      motion: NixSprings.choiceChip,
                      builder: (context, t, _) {
                        final bool showUp = t >= 0.5;
                        final double progress = t.clamp(0.0, 1.0);
                        final double angle = showUp
                            ? math.pi * (1.0 - t)
                            : -math.pi * t;
                        final double scale =
                            1.0 - 0.12 * (1.0 - (2.0 * progress - 1.0).abs());
                        return Transform.rotate(
                          angle: angle,
                          child: Transform.scale(
                            scale: scale,
                            child: Icon(
                              showUp
                                  ? FlutterRemix.arrow_up_line
                                  : FlutterRemix.arrow_down_line,
                            ),
                          ),
                        );
                      },
                    ),
                    tooltip: 'Scroll to playing',
                    size: 52,
                  ),
                ),
              ),
            ),
          ),
      ],
    );

    if (widget.isLandscape) {
      return lyricsContent;
    }

    return Positioned(
      top: topPosition,
      bottom: bottomPosition,
      left: 16.0,
      right: 16.0,
      child: lyricsContent,
    );
  }
}

class _SyncedLyricLineItem extends StatefulWidget {
  final String text;
  final bool isCurrent;
  final bool isPast;
  final bool isLandscape;
  final Listenable waveNotifier;
  final double Function() waveOffsetGetter;
  final VoidCallback onTap;

  const _SyncedLyricLineItem({
    super.key,
    required this.text,
    required this.isCurrent,
    required this.isPast,
    required this.isLandscape,
    required this.waveNotifier,
    required this.waveOffsetGetter,
    required this.onTap,
  });

  @override
  State<_SyncedLyricLineItem> createState() => _SyncedLyricLineItemState();
}

class _SyncedLyricLineItemState extends State<_SyncedLyricLineItem>
    with SingleTickerProviderStateMixin {
  BoundedSingleMotionController? _highlightController;

  @override
  void didUpdateWidget(covariant _SyncedLyricLineItem oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isCurrent != oldWidget.isCurrent) {
      final controller = _highlightController ??= BoundedSingleMotionController(
        vsync: this,
        motion: NixSprings.lyricsLineHighlight,
        initialValue: oldWidget.isCurrent ? 1.0 : 0.0,
        lowerBound: 0.0,
        upperBound: 1.0,
      );
      controller.animateTo(widget.isCurrent ? 1.0 : 0.0);
    }
  }

  @override
  void dispose() {
    _highlightController?.dispose();
    super.dispose();
  }

  Widget _buildStyledLine(BuildContext context, double activeT) {
    final colorScheme = Theme.of(context).colorScheme;
    final double baseFontSize = widget.isLandscape ? 20.0 : 22.0;
    final double clampedT = activeT.clamp(0.0, 1.0);
    final double scale = lerpDouble(0.94, 1.06, activeT)!;
    final double baseAlpha = widget.isPast ? 0.40 : 0.56;
    final double textAlpha = lerpDouble(baseAlpha, 1.0, clampedT)!;
    final Color color = Color.lerp(
      colorScheme.onSurface.withValues(alpha: textAlpha),
      colorScheme.primary,
      clampedT,
    )!;

    return Transform.scale(
      scale: scale,
      alignment: Alignment.center,
      child: SizedBox(
        width: double.infinity,
        child: Text(
          widget.text,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: baseFontSize,
            height: 1.48,
            fontWeight: FontWeight.w700,
            color: color,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final controller = _highlightController;
    final Widget lineBody = controller == null
        ? _buildStyledLine(context, widget.isCurrent ? 1.0 : 0.0)
        : AnimatedBuilder(
            animation: controller,
            builder: (context, _) =>
                _buildStyledLine(context, controller.value),
          );

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14.0, vertical: 7.0),
      child: AnimatedBuilder(
        animation: widget.waveNotifier,
        builder: (context, child) {
          return Transform.translate(
            offset: Offset(0, widget.waveOffsetGetter()),
            child: child,
          );
        },
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: widget.onTap,
          child: lineBody,
        ),
      ),
    );
  }
}

class _ManualSearchDialogContent extends StatefulWidget {
  final String initialTitle;
  final String initialArtist;
  final void Function(String title, String artist) onSubmit;

  const _ManualSearchDialogContent({
    required this.initialTitle,
    required this.initialArtist,
    required this.onSubmit,
  });

  @override
  State<_ManualSearchDialogContent> createState() =>
      _ManualSearchDialogContentState();
}

class _ManualSearchDialogContentState
    extends State<_ManualSearchDialogContent> {
  late final TextEditingController _titleController;
  late final TextEditingController _artistController;

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController(text: widget.initialTitle);
    _artistController = TextEditingController(text: widget.initialArtist);
  }

  @override
  void dispose() {
    _titleController.dispose();
    _artistController.dispose();
    super.dispose();
  }

  void _submit(BuildContext dialogContext) {
    final title = _titleController.text.trim();
    final artist = _artistController.text.trim();
    if (title.isEmpty && artist.isEmpty) return;
    Navigator.of(dialogContext, rootNavigator: true).pop();
    widget.onSubmit(title, artist);
  }

  @override
  Widget build(BuildContext context) {
    final mediaQuery = MediaQuery.of(context);
    final availableHeight =
        (mediaQuery.size.height - mediaQuery.viewInsets.bottom).clamp(
          0.0,
          double.infinity,
        );
    final isLandscape = mediaQuery.size.width > mediaQuery.size.height;
    final isConstrained = availableHeight < 360.0 || isLandscape;
    final double fieldGap = isConstrained ? 8.0 : 16.0;
    final double buttonGap = isConstrained ? 12.0 : 20.0;
    final bool useSideBySide = isLandscape && mediaQuery.size.width >= 480.0;

    final Widget titleField = TextField(
      controller: _titleController,
      textInputAction: TextInputAction.next,
      decoration: InputDecoration(
        labelText: 'Title',
        isDense: isConstrained,
        contentPadding: isConstrained
            ? const EdgeInsets.symmetric(horizontal: 12, vertical: 8)
            : null,
      ),
    );

    final Widget artistField = TextField(
      controller: _artistController,
      textInputAction: TextInputAction.search,
      onSubmitted: (_) => _submit(context),
      decoration: InputDecoration(
        labelText: 'Artist',
        isDense: isConstrained,
        contentPadding: isConstrained
            ? const EdgeInsets.symmetric(horizontal: 12, vertical: 8)
            : null,
      ),
    );

    final Widget formInputs = useSideBySide
        ? Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: titleField),
              const SizedBox(width: 12),
              Expanded(child: artistField),
            ],
          )
        : Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              titleField,
              SizedBox(height: fieldGap),
              artistField,
            ],
          );

    final double formMaxHeight = math.min(
      250.0,
      math.max(48.0, availableHeight * 0.55),
    );

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        ConstrainedBox(
          constraints: BoxConstraints(maxHeight: formMaxHeight),
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            child: formInputs,
          ),
        ),
        SizedBox(height: buttonGap),
        Row(
          children: [
            Expanded(
              child: ExpressiveToneButton(
                onPressed: () =>
                    Navigator.of(context, rootNavigator: true).pop(),
                child: const Text('Cancel'),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: ExpressiveButton(
                onPressed: () => _submit(context),
                child: const Text('Search'),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
