import 'package:material_ui/material_ui.dart';
import 'package:hive/hive.dart';
import 'package:nix/core/hive_keys.dart';
import 'package:nix/models/settings/artwork_quality.dart';
import 'package:nix/models/settings/timer_gesture.dart';
import 'package:nix/providers/settings_provider.dart';

/// Handles low-level Hive box reads, writes, and defaults for application settings.
///
/// Caches decoded settings in memory per open Hive box instance so high-frequency
/// readers (5Hz position ticks, scrolling list tiles, artwork widgets) avoid
/// repeated synchronous box lookups and `Enum.values` scans.
class SettingsRepository {
  Box? _cachedBox;
  final Map<String, Object?> _cache = {};

  Box get _box {
    final box = Hive.box(HiveKeys.settingsBox);
    if (!identical(_cachedBox, box)) {
      _cachedBox = box;
      _cache.clear();
    }
    return box;
  }

  T _readCached<T>(String key, T Function(Box box) loader) {
    final box = _box;
    if (_cache.containsKey(key)) {
      return _cache[key] as T;
    }
    final value = loader(box);
    _cache[key] = value;
    return value;
  }

  Future<void> _writeCached<T>(String key, T cachedValue, Object rawValue) {
    final box = _box;
    _cache[key] = cachedValue;
    return box.put(key, rawValue);
  }

  // Auto Play
  bool get autoPlay => _readCached(
    HiveKeys.autoPlay,
    (b) => b.get(HiveKeys.autoPlay, defaultValue: false) as bool,
  );
  Future<void> setAutoPlay(bool value) =>
      _writeCached(HiveKeys.autoPlay, value, value);

  // Theme Mode
  ThemeMode get themeMode => _readCached(HiveKeys.themeMode, (b) {
    final String mode = b.get(HiveKeys.themeMode, defaultValue: 'system');
    return ThemeMode.values.firstWhere(
      (e) => e.name == mode,
      orElse: () => ThemeMode.system,
    );
  });

  Future<void> setThemeMode(ThemeMode mode) =>
      _writeCached(HiveKeys.themeMode, mode, mode.name);

  // Accent Color Mode
  AccentColorMode get accentColorMode =>
      _readCached(HiveKeys.accentColorMode, (b) {
        final String mode = b.get(
          HiveKeys.accentColorMode,
          defaultValue: 'dynamic',
        );
        return AccentColorMode.values.firstWhere(
          (e) => e.name == mode,
          orElse: () => AccentColorMode.dynamic,
        );
      });

  Future<void> setAccentColorMode(AccentColorMode mode) =>
      _writeCached(HiveKeys.accentColorMode, mode, mode.name);

  // Custom Accent Color
  Color get customAccentColor => _readCached(HiveKeys.customAccentColor, (b) {
    final int colorValue = b.get(
      HiveKeys.customAccentColor,
      defaultValue: Colors.blue.toARGB32(),
    );
    return Color(colorValue);
  });

  Future<void> setCustomAccentColor(Color color) =>
      _writeCached(HiveKeys.customAccentColor, color, color.toARGB32());

  // Swipe to Dismiss
  bool get swipeToDismiss => _readCached(
    HiveKeys.swipeToDismiss,
    (b) => b.get(HiveKeys.swipeToDismiss, defaultValue: true) as bool,
  );
  Future<void> setSwipeToDismiss(bool value) =>
      _writeCached(HiveKeys.swipeToDismiss, value, value);

  // Minimum Duration
  int get minDuration => _readCached(
    HiveKeys.minDuration,
    (b) => b.get(HiveKeys.minDuration, defaultValue: 60) as int,
  );
  Future<void> setMinDuration(int seconds) =>
      _writeCached(HiveKeys.minDuration, seconds, seconds);

  // Artist Grid Columns
  int get artistGridCrossAxisCount => _readCached(
    HiveKeys.artistGridCrossAxisCount,
    (b) => b.get(HiveKeys.artistGridCrossAxisCount, defaultValue: 2) as int,
  );
  Future<void> setArtistGridCrossAxisCount(int count) =>
      _writeCached(HiveKeys.artistGridCrossAxisCount, count, count);

  // Library - Save Ascending
  bool get saveAscending => _readCached(
    HiveKeys.saveAscending,
    (b) => b.get(HiveKeys.saveAscending, defaultValue: false) as bool,
  );
  Future<void> setSaveAscending(bool value) =>
      _writeCached(HiveKeys.saveAscending, value, value);

  // Library - Save Sort
  bool get saveSort => _readCached(
    HiveKeys.saveSort,
    (b) => b.get(HiveKeys.saveSort, defaultValue: false) as bool,
  );
  Future<void> setSaveSort(bool value) =>
      _writeCached(HiveKeys.saveSort, value, value);

  // Haptic Feedback
  bool get enableHaptics => _readCached(
    HiveKeys.enableHaptics,
    (b) => b.get(HiveKeys.enableHaptics, defaultValue: true) as bool,
  );
  Future<void> setEnableHaptics(bool value) =>
      _writeCached(HiveKeys.enableHaptics, value, value);

  // Haptic Force
  HapticForce get hapticForce => _readCached(HiveKeys.hapticForce, (b) {
    final String force = b.get(HiveKeys.hapticForce, defaultValue: 'medium');
    return HapticForce.values.firstWhere(
      (e) => e.name == force,
      orElse: () => HapticForce.medium,
    );
  });

  Future<void> setHapticForce(HapticForce force) =>
      _writeCached(HiveKeys.hapticForce, force, force.name);

  // Playback Speed
  double get playbackSpeed => _readCached(
    HiveKeys.playbackSpeed,
    (b) => (b.get(HiveKeys.playbackSpeed, defaultValue: 1.0) as num).toDouble(),
  );
  Future<void> setPlaybackSpeed(double value) =>
      _writeCached(HiveKeys.playbackSpeed, value, value);

  // Reset Speed on New Track
  bool get resetSpeedOnNewTrack => _readCached(
    HiveKeys.resetSpeedOnNewTrack,
    (b) => b.get(HiveKeys.resetSpeedOnNewTrack, defaultValue: true) as bool,
  );
  Future<void> setResetSpeedOnNewTrack(bool value) =>
      _writeCached(HiveKeys.resetSpeedOnNewTrack, value, value);

  // Skip Silence
  bool get skipSilence => _readCached(
    HiveKeys.skipSilence,
    (b) => b.get(HiveKeys.skipSilence, defaultValue: false) as bool,
  );
  Future<void> setSkipSilence(bool value) =>
      _writeCached(HiveKeys.skipSilence, value, value);

  // Up Next Indicator
  bool get upNextIndicator => _readCached(
    HiveKeys.upNextIndicator,
    (b) => b.get(HiveKeys.upNextIndicator, defaultValue: true) as bool,
  );
  Future<void> setUpNextIndicator(bool value) =>
      _writeCached(HiveKeys.upNextIndicator, value, value);

  // Up Next Indicator Time
  int get upNextIndicatorTime => _readCached(
    HiveKeys.upNextIndicatorTime,
    (b) => b.get(HiveKeys.upNextIndicatorTime, defaultValue: 20) as int,
  );
  Future<void> setUpNextIndicatorTime(int seconds) =>
      _writeCached(HiveKeys.upNextIndicatorTime, seconds, seconds);

  // Appearance - AMOLED Mode
  bool get useAmoledMode => _readCached(
    HiveKeys.useAmoledMode,
    (b) => b.get(HiveKeys.useAmoledMode, defaultValue: false) as bool,
  );
  Future<void> setUseAmoledMode(bool value) =>
      _writeCached(HiveKeys.useAmoledMode, value, value);

  // Appearance - Artwork Shape
  ArtworkShape get artworkShape => _readCached(HiveKeys.artworkShape, (b) {
    final String shape = b.get(HiveKeys.artworkShape, defaultValue: 'rounded');
    return ArtworkShape.values.firstWhere(
      (e) => e.name == shape,
      orElse: () => ArtworkShape.rounded,
    );
  });

  Future<void> setArtworkShape(ArtworkShape shape) =>
      _writeCached(HiveKeys.artworkShape, shape, shape.name);

  // Appearance - Artwork Quality
  NixArtworkQuality get artworkQuality =>
      _readCached(HiveKeys.artworkQuality, (b) {
        final String quality = b.get(
          HiveKeys.artworkQuality,
          defaultValue: 'high',
        );
        return NixArtworkQuality.values.firstWhere(
          (e) => e.name == quality,
          orElse: () => NixArtworkQuality.high,
        );
      });

  Future<void> setArtworkQuality(NixArtworkQuality quality) =>
      _writeCached(HiveKeys.artworkQuality, quality, quality.name);

  // Appearance - CD Artwork Style
  bool get useCdArtworkStyle => _readCached(
    HiveKeys.useCdArtworkStyle,
    (b) => b.get(HiveKeys.useCdArtworkStyle, defaultValue: true) as bool,
  );
  Future<void> setUseCdArtworkStyle(bool value) =>
      _writeCached(HiveKeys.useCdArtworkStyle, value, value);

  // Appearance - Split CD
  bool get splitCdWhenHalfOpen => _readCached(
    HiveKeys.splitCdWhenHalfOpen,
    (b) => b.get(HiveKeys.splitCdWhenHalfOpen, defaultValue: true) as bool,
  );
  Future<void> setSplitCdWhenHalfOpen(bool value) =>
      _writeCached(HiveKeys.splitCdWhenHalfOpen, value, value);

  // Appearance - Rotate CD
  bool get rotateCdWhenPlaying => _readCached(
    HiveKeys.rotateCdWhenPlaying,
    (b) => b.get(HiveKeys.rotateCdWhenPlaying, defaultValue: true) as bool,
  );
  Future<void> setRotateCdWhenPlaying(bool value) =>
      _writeCached(HiveKeys.rotateCdWhenPlaying, value, value);

  // Appearance - CD Rotation Speed
  double get cdRotationSpeed => _readCached(
    HiveKeys.cdRotationSpeed,
    (b) => (b.get(HiveKeys.cdRotationSpeed) as num?)?.toDouble() ?? 20.0,
  );
  Future<void> setCdRotationSpeed(double speed) =>
      _writeCached(HiveKeys.cdRotationSpeed, speed, speed);

  // Appearance - Timer Gesture
  TimerGesture get timerGesture => _readCached(HiveKeys.timerGesture, (b) {
    final String gesture = b.get(
      HiveKeys.timerGesture,
      defaultValue: 'longPress',
    );
    return TimerGesture.values.firstWhere(
      (e) => e.name == gesture,
      orElse: () => TimerGesture.longPress,
    );
  });

  Future<void> setTimerGesture(TimerGesture gesture) =>
      _writeCached(HiveKeys.timerGesture, gesture, gesture.name);

  // Appearance - Swipe to Change Track
  bool get swipeToChangeTrack => _readCached(
    HiveKeys.swipeToChangeTrack,
    (b) => b.get(HiveKeys.swipeToChangeTrack, defaultValue: true) as bool,
  );
  Future<void> setSwipeToChangeTrack(bool value) =>
      _writeCached(HiveKeys.swipeToChangeTrack, value, value);

  // Appearance - Fast Swipe Artwork
  bool get fastSwipeArtwork => _readCached(
    HiveKeys.fastSwipeArtwork,
    (b) => b.get(HiveKeys.fastSwipeArtwork, defaultValue: true) as bool,
  );
  Future<void> setFastSwipeArtwork(bool value) =>
      _writeCached(HiveKeys.fastSwipeArtwork, value, value);

  // Appearance - Track Swipe Action
  TrackSwipeAction get trackSwipeAction =>
      _readCached(HiveKeys.trackSwipeAction, (b) {
        final String action = b.get(
          HiveKeys.trackSwipeAction,
          defaultValue: 'playPlayback',
        );
        return TrackSwipeAction.values.firstWhere(
          (e) => e.name == action,
          orElse: () => TrackSwipeAction.playPlayback,
        );
      });

  Future<void> setTrackSwipeAction(TrackSwipeAction action) =>
      _writeCached(HiveKeys.trackSwipeAction, action, action.name);

  // Appearance - Miniplayer Shadow
  bool get showMiniplayerShadow => _readCached(
    HiveKeys.showMiniplayerShadow,
    (b) => b.get(HiveKeys.showMiniplayerShadow, defaultValue: true) as bool,
  );
  Future<void> setShowMiniplayerShadow(bool value) =>
      _writeCached(HiveKeys.showMiniplayerShadow, value, value);

  // Appearance - Miniplayer Shadow Style
  String get miniplayerShadowStyle => _readCached(
    HiveKeys.miniplayerShadowStyle,
    (b) => b.get(HiveKeys.miniplayerShadowStyle, defaultValue: 'expressive') as String,
  );
  Future<void> setMiniplayerShadowStyle(String style) =>
      _writeCached(HiveKeys.miniplayerShadowStyle, style, style);

  // Appearance - Miniplayer Shadow Opacity
  double get miniplayerShadowOpacity => _readCached(
    HiveKeys.miniplayerShadowOpacity,
    (b) =>
        (b.get(HiveKeys.miniplayerShadowOpacity, defaultValue: 1.0) as num)
            .toDouble(),
  );
  Future<void> setMiniplayerShadowOpacity(double value) =>
      _writeCached(HiveKeys.miniplayerShadowOpacity, value, value);

  // Appearance - Auto Scroll Queue
  bool get autoScrollQueue => _readCached(
    HiveKeys.autoScrollQueue,
    (b) => b.get(HiveKeys.autoScrollQueue, defaultValue: true) as bool,
  );
  Future<void> setAutoScrollQueue(bool value) =>
      _writeCached(HiveKeys.autoScrollQueue, value, value);

  // Playback - Queue Lock
  bool get isQueueLocked => _readCached(
    HiveKeys.isQueueLocked,
    (b) => b.get(HiveKeys.isQueueLocked, defaultValue: false) as bool,
  );
  Future<void> setIsQueueLocked(bool value) =>
      _writeCached(HiveKeys.isQueueLocked, value, value);

  // Lyrics - Save Offline
  bool get saveLyricsOffline => _readCached(
    HiveKeys.saveLyricsOffline,
    (b) => b.get(HiveKeys.saveLyricsOffline, defaultValue: true) as bool,
  );
  Future<void> setSaveLyricsOffline(bool value) =>
      _writeCached(HiveKeys.saveLyricsOffline, value, value);

  // Appearance - SnackBar Position
  SnackBarPosition get snackbarPosition =>
      _readCached(HiveKeys.snackbarPosition, (b) {
        final String position = b.get(
          HiveKeys.snackbarPosition,
          defaultValue: 'bottom',
        );
        return SnackBarPosition.values.firstWhere(
          (e) => e.name == position,
          orElse: () => SnackBarPosition.bottom,
        );
      });

  Future<void> setSnackbarPosition(SnackBarPosition position) =>
      _writeCached(HiveKeys.snackbarPosition, position, position.name);

  // Appearance - SnackBar Dismissible
  bool get snackbarSwipeToDismiss => _readCached(
    HiveKeys.snackbarSwipeToDismiss,
    (b) => b.get(HiveKeys.snackbarSwipeToDismiss, defaultValue: true) as bool,
  );
  Future<void> setSnackbarSwipeToDismiss(bool value) =>
      _writeCached(HiveKeys.snackbarSwipeToDismiss, value, value);

  // Search History
  List<String> get searchHistory => _readCached(HiveKeys.searchHistory, (b) {
    final List<dynamic> history = b.get(
      HiveKeys.searchHistory,
      defaultValue: [],
    );
    return List<String>.unmodifiable(history.cast<String>());
  });

  Future<void> addSearchQuery(String query) async {
    if (query.isEmpty) return;
    final List<String> history = List<String>.from(searchHistory);
    history.remove(query);
    history.insert(0, query);
    if (history.length > 10) history.removeLast();
    await _writeCached(
      HiveKeys.searchHistory,
      List<String>.unmodifiable(history),
      history,
    );
  }

  Future<void> removeSearchQuery(String query) async {
    final List<String> history = List<String>.from(searchHistory);
    if (!history.remove(query)) return;
    await _writeCached(
      HiveKeys.searchHistory,
      List<String>.unmodifiable(history),
      history,
    );
  }

  Future<void> clearSearchHistory() async {
    if (searchHistory.isEmpty) return;
    await _writeCached(
      HiveKeys.searchHistory,
      const <String>[],
      const <String>[],
    );
  }

  // Playback - Resume from Played Duration
  bool get resumeFromPlayedDuration => _readCached(
    HiveKeys.resumeFromPlayedDuration,
    (b) => b.get(HiveKeys.resumeFromPlayedDuration, defaultValue: true) as bool,
  );
  Future<void> setResumeFromPlayedDuration(bool value) =>
      _writeCached(HiveKeys.resumeFromPlayedDuration, value, value);

  /// Clears the Hive settings box and in-memory cache.
  Future<void> resetToDefaults() async {
    _cache.clear();
    await _box.clear();
  }
}
