import 'package:material_ui/material_ui.dart';
import 'package:nix/models/settings/artwork_quality.dart';
import 'package:nix/models/settings/timer_gesture.dart';
import 'package:nix/services/settings_repository.dart';

enum AccentColorMode { dynamic, device, custom }

enum ArtworkShape { rounded, circle }

enum NavbarStyle { floating, standard }

enum SnackBarPosition { top, bottom }

enum TrackSwipeAction { none, playPlayback }

enum HapticForce { light, medium, heavy }

enum MiniplayerShadowStyle { classic, expressive }

/// Manages app-wide settings state and delegates persistence to [SettingsRepository].
class SettingsProvider with ChangeNotifier {
  final SettingsRepository _repo = SettingsRepository();
  bool _isDisposed = false;
  MiniplayerShadowStyle? _cachedShadowStyle;

  void _update<T>(T currentValue, T newValue, Future<void> Function(T) writer) {
    if (_isDisposed || currentValue == newValue) return;
    writer(newValue).then((_) {
      if (!_isDisposed) notifyListeners();
    });
  }

  // Auto Play
  bool get autoPlay => _repo.autoPlay;
  void setAutoPlay(bool value) => _update(autoPlay, value, _repo.setAutoPlay);

  // Theme Mode
  ThemeMode get themeMode => _repo.themeMode;
  void setThemeMode(ThemeMode mode) =>
      _update(themeMode, mode, _repo.setThemeMode);

  // Accent Color Mode
  AccentColorMode get accentColorMode => _repo.accentColorMode;
  void setAccentColorMode(AccentColorMode mode) =>
      _update(accentColorMode, mode, _repo.setAccentColorMode);

  // Custom Accent Color
  Color get customAccentColor => _repo.customAccentColor;
  void setCustomAccentColor(Color color) {
    if (_isDisposed || customAccentColor.toARGB32() == color.toARGB32()) return;
    _repo.setCustomAccentColor(color).then((_) {
      if (!_isDisposed) notifyListeners();
    });
  }

  // Swipe to Dismiss
  bool get swipeToDismiss => _repo.swipeToDismiss;
  void setSwipeToDismiss(bool value) =>
      _update(swipeToDismiss, value, _repo.setSwipeToDismiss);

  // Minimum Duration
  int get minDuration => _repo.minDuration;
  void setMinDuration(int seconds) =>
      _update(minDuration, seconds, _repo.setMinDuration);

  // Artist Grid Columns
  int get artistGridCrossAxisCount => _repo.artistGridCrossAxisCount;
  void setArtistGridCrossAxisCount(int count) => _update(
    artistGridCrossAxisCount,
    count,
    _repo.setArtistGridCrossAxisCount,
  );

  // Library - Save Ascending
  bool get saveAscending => _repo.saveAscending;
  void setSaveAscending(bool value) =>
      _update(saveAscending, value, _repo.setSaveAscending);

  // Library - Save Sort
  bool get saveSort => _repo.saveSort;
  void setSaveSort(bool value) => _update(saveSort, value, _repo.setSaveSort);

  // Haptic Feedback
  bool get enableHaptics => _repo.enableHaptics;
  void setEnableHaptics(bool value) =>
      _update(enableHaptics, value, _repo.setEnableHaptics);

  // Haptic Force
  HapticForce get hapticForce => _repo.hapticForce;
  void setHapticForce(HapticForce force) =>
      _update(hapticForce, force, _repo.setHapticForce);

  // Playback Speed
  double get playbackSpeed => _repo.playbackSpeed;
  void setPlaybackSpeed(double value) =>
      _update(playbackSpeed, value, _repo.setPlaybackSpeed);

  // Reset Speed on New Track
  bool get resetSpeedOnNewTrack => _repo.resetSpeedOnNewTrack;
  void setResetSpeedOnNewTrack(bool value) =>
      _update(resetSpeedOnNewTrack, value, _repo.setResetSpeedOnNewTrack);

  // Skip Silence
  bool get skipSilence => _repo.skipSilence;
  void setSkipSilence(bool value) =>
      _update(skipSilence, value, _repo.setSkipSilence);

  // Up Next Indicator
  bool get upNextIndicator => _repo.upNextIndicator;
  void setUpNextIndicator(bool value) =>
      _update(upNextIndicator, value, _repo.setUpNextIndicator);

  // Up Next Indicator Time
  int get upNextIndicatorTime => _repo.upNextIndicatorTime;
  void setUpNextIndicatorTime(int seconds) =>
      _update(upNextIndicatorTime, seconds, _repo.setUpNextIndicatorTime);

  // Appearance - AMOLED Mode
  bool get useAmoledMode => _repo.useAmoledMode;
  void setUseAmoledMode(bool value) =>
      _update(useAmoledMode, value, _repo.setUseAmoledMode);

  // Appearance - Artwork Shape
  ArtworkShape get artworkShape => _repo.artworkShape;
  void setArtworkShape(ArtworkShape shape) =>
      _update(artworkShape, shape, _repo.setArtworkShape);

  // Appearance - Artwork Quality
  NixArtworkQuality get artworkQuality => _repo.artworkQuality;
  void setArtworkQuality(NixArtworkQuality quality) =>
      _update(artworkQuality, quality, _repo.setArtworkQuality);

  // Appearance - CD Artwork Style
  bool get useCdArtworkStyle => _repo.useCdArtworkStyle;
  void setUseCdArtworkStyle(bool value) =>
      _update(useCdArtworkStyle, value, _repo.setUseCdArtworkStyle);

  // Appearance - Split CD
  bool get splitCdWhenHalfOpen => _repo.splitCdWhenHalfOpen;
  void setSplitCdWhenHalfOpen(bool value) =>
      _update(splitCdWhenHalfOpen, value, _repo.setSplitCdWhenHalfOpen);

  // Appearance - Rotate CD
  bool get rotateCdWhenPlaying => _repo.rotateCdWhenPlaying;
  void setRotateCdWhenPlaying(bool value) =>
      _update(rotateCdWhenPlaying, value, _repo.setRotateCdWhenPlaying);

  // Appearance - CD Rotation Speed
  double get cdRotationSpeed => _repo.cdRotationSpeed;
  void setCdRotationSpeed(double speed) =>
      _update(cdRotationSpeed, speed, _repo.setCdRotationSpeed);

  // Appearance - Timer Gesture
  TimerGesture get timerGesture => _repo.timerGesture;
  void setTimerGesture(TimerGesture gesture) =>
      _update(timerGesture, gesture, _repo.setTimerGesture);

  // Appearance - Swipe to Change Track
  bool get swipeToChangeTrack => _repo.swipeToChangeTrack;
  void setSwipeToChangeTrack(bool value) =>
      _update(swipeToChangeTrack, value, _repo.setSwipeToChangeTrack);

  // Appearance - Fast Swipe Artwork
  bool get fastSwipeArtwork => _repo.fastSwipeArtwork;
  void setFastSwipeArtwork(bool value) =>
      _update(fastSwipeArtwork, value, _repo.setFastSwipeArtwork);

  // Appearance - Track Swipe Action
  TrackSwipeAction get trackSwipeAction => _repo.trackSwipeAction;
  void setTrackSwipeAction(TrackSwipeAction action) =>
      _update(trackSwipeAction, action, _repo.setTrackSwipeAction);

  // Appearance - Miniplayer Shadow
  bool get showMiniplayerShadow => _repo.showMiniplayerShadow;
  void setShowMiniplayerShadow(bool value) =>
      _update(showMiniplayerShadow, value, _repo.setShowMiniplayerShadow);

  // Appearance - Miniplayer Shadow Style
  MiniplayerShadowStyle get miniplayerShadowStyle {
    final styleName = _repo.miniplayerShadowStyle;
    if (_cachedShadowStyle != null && _cachedShadowStyle!.name == styleName) {
      return _cachedShadowStyle!;
    }
    return _cachedShadowStyle = MiniplayerShadowStyle.values.firstWhere(
      (e) => e.name == styleName,
      orElse: () => MiniplayerShadowStyle.expressive,
    );
  }

  void setMiniplayerShadowStyle(MiniplayerShadowStyle style) {
    if (_isDisposed || miniplayerShadowStyle == style) return;
    _cachedShadowStyle = style;
    _repo.setMiniplayerShadowStyle(style.name).then((_) {
      if (!_isDisposed) notifyListeners();
    });
  }

  // Appearance - Miniplayer Shadow Opacity
  double get miniplayerShadowOpacity => _repo.miniplayerShadowOpacity;
  void setMiniplayerShadowOpacity(double value) =>
      _update(miniplayerShadowOpacity, value, _repo.setMiniplayerShadowOpacity);

  // Appearance - Auto Scroll Queue
  bool get autoScrollQueue => _repo.autoScrollQueue;
  void setAutoScrollQueue(bool value) =>
      _update(autoScrollQueue, value, _repo.setAutoScrollQueue);

  // Playback - Queue Lock
  bool get isQueueLocked => _repo.isQueueLocked;
  void setIsQueueLocked(bool value) =>
      _update(isQueueLocked, value, _repo.setIsQueueLocked);

  // Lyrics - Save Offline
  bool get saveLyricsOffline => _repo.saveLyricsOffline;
  void setSaveLyricsOffline(bool value) =>
      _update(saveLyricsOffline, value, _repo.setSaveLyricsOffline);

  // Appearance - SnackBar Position
  SnackBarPosition get snackbarPosition => _repo.snackbarPosition;
  void setSnackbarPosition(SnackBarPosition position) =>
      _update(snackbarPosition, position, _repo.setSnackbarPosition);

  // Appearance - SnackBar Dismissible
  bool get snackbarSwipeToDismiss => _repo.snackbarSwipeToDismiss;
  void setSnackbarSwipeToDismiss(bool value) =>
      _update(snackbarSwipeToDismiss, value, _repo.setSnackbarSwipeToDismiss);

  // Search History
  List<String> get searchHistory => _repo.searchHistory;

  void addSearchQuery(String query) {
    if (_isDisposed || query.isEmpty) return;
    _repo.addSearchQuery(query).then((_) {
      if (!_isDisposed) notifyListeners();
    });
  }

  void removeSearchQuery(String query) {
    if (_isDisposed) return;
    _repo.removeSearchQuery(query).then((_) {
      if (!_isDisposed) notifyListeners();
    });
  }

  void clearSearchHistory() {
    if (_isDisposed || searchHistory.isEmpty) return;
    _repo.clearSearchHistory().then((_) {
      if (!_isDisposed) notifyListeners();
    });
  }

  // Playback - Resume from Played Duration
  bool get resumeFromPlayedDuration => _repo.resumeFromPlayedDuration;
  void setResumeFromPlayedDuration(bool value) => _update(
    resumeFromPlayedDuration,
    value,
    _repo.setResumeFromPlayedDuration,
  );

  /// Resets ALL settings to factory defaults.
  void resetToDefaults() {
    if (_isDisposed) return;
    _cachedShadowStyle = null;
    _repo.resetToDefaults().then((_) {
      if (!_isDisposed) notifyListeners();
    });
  }

  @override
  void dispose() {
    _isDisposed = true;
    super.dispose();
  }
}
