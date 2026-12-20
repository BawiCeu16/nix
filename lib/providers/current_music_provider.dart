import 'dart:async';
import 'dart:io';
import 'dart:math' as math;
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:material_ui/material_ui.dart';
import 'package:just_audio/just_audio.dart';
import 'package:audio_service/audio_service.dart';
import 'package:hive/hive.dart';
import 'package:on_audio_query_forked/on_audio_query.dart';

import 'package:nix/models/music/track.dart';
import 'package:nix/models/music/playlist.dart';
import 'package:nix/core/hive_keys.dart';
import 'package:nix/providers/settings_provider.dart';
import 'package:nix/services/background_worker.dart';

/// Loading states for the audio player.
enum AudioLoadingState { idle, loading, loaded, error }

/// Result of a queue operation, used by the UI to show appropriate feedback.
enum QueueResult {
  /// Track was successfully added.
  success,

  /// The track is already in the queue.
  duplicate,

  /// The operation failed for an unexpected reason.
  error,
}

/// Core audio playback engine and state manager.
/// Acts as the BaseAudioHandler for audio_service to enable background playback.
class CurrentMusicProvider extends BaseAudioHandler with ChangeNotifier {
  final AudioPlayer _audioPlayer = AudioPlayer();
  final OnAudioQuery _audioQuery = OnAudioQuery();
  SettingsProvider? _settingsProvider;

  void updateSettings(SettingsProvider settings) {
    _settingsProvider = settings;
    // Keep native skip silence in sync
    _audioPlayer.setSkipSilenceEnabled(settings.skipSilence);
  }

  /// Synchronize the playback engine with the full library for Auto-Play capabilities.
  void updateLibrary(List<Track> tracks) {
    _libraryTracks = List.from(tracks);
    notifyListeners();
  }

  Track? _currentTrack;
  Playlist? _currentPlaylist;
  Track? _shuffledNextTrack;
  bool _isShuffleEnabled = false;
  LoopMode _loopMode = LoopMode.off;
  List<Track> _libraryTracks = [];
  int _cachedTrackIndex = -1;

  int _getCurrentTrackIndex() {
    final track = _currentTrack;
    final playlist = _currentPlaylist;
    if (track == null || playlist == null) {
      _cachedTrackIndex = -1;
      return -1;
    }
    final tracks = playlist.tracks;
    if (_cachedTrackIndex >= 0 &&
        _cachedTrackIndex < tracks.length &&
        tracks[_cachedTrackIndex].id == track.id) {
      return _cachedTrackIndex;
    }
    _cachedTrackIndex = tracks.indexWhere((t) => t.id == track.id);
    return _cachedTrackIndex;
  }

  void _updateShuffledNextTrack() {
    if (!_isShuffleEnabled ||
        _currentPlaylist == null ||
        _currentPlaylist!.tracks.length <= 1) {
      _shuffledNextTrack = null;
      return;
    }
    final available = _currentPlaylist!.tracks
        .where((t) => t.id != _currentTrack?.id)
        .toList();
    if (available.isEmpty) {
      _shuffledNextTrack = null;
      return;
    }
    _shuffledNextTrack = available[math.Random().nextInt(available.length)];
  }

  // Stream for signaling when a track starts playing
  final StreamController<Track> _onTrackPlayedController =
      StreamController<Track>.broadcast();
  Stream<Track> get onTrackPlayedStream => _onTrackPlayedController.stream;

  Future<void> Function()? onBeforePlayNext;
  void Function()? onAfterPlayNext;
  Future<void> Function()? onBeforePlayPrevious;
  void Function()? onAfterPlayPrevious;

  bool _isTransitioning = false;

  AudioLoadingState _audioLoadingState = AudioLoadingState.idle;
  Color? _dynamicSeedColor;

  /// Token used to synchronize background tasks like artwork extraction.
  /// Incremented every time a new track is selected to start playing.
  int _playbackSelectionToken = 0;

  // Getters
  Track? get currentTrack => _currentTrack;
  Playlist? get currentPlaylist => _currentPlaylist;
  bool get isShuffleEnabled => _isShuffleEnabled;
  bool get isRepeatEnabled => _loopMode != LoopMode.off;
  AudioLoadingState get audioLoading => _audioLoadingState;
  Color? get dynamicSeedColor => _dynamicSeedColor;

  LoopMode get loopMode => _loopMode;
  bool get isRepeatOne => _loopMode == LoopMode.one;

  /// Returns whether there is a valid next track to skip/swipe to.
  bool get hasNextTrack {
    if (_currentPlaylist == null || _currentTrack == null) return false;
    final tracks = _currentPlaylist!.tracks;
    if (tracks.length <= 1) {
      if (_loopMode == LoopMode.all) return true;
      if (_settingsProvider?.autoPlay == true && _libraryTracks.length > 1) {
        return true;
      }
      return false;
    }
    if (_isShuffleEnabled) return true;
    final currentIndex = _getCurrentTrackIndex();
    if (currentIndex != -1 && currentIndex < tracks.length - 1) return true;
    if (_loopMode == LoopMode.all) return true;
    if (_settingsProvider?.autoPlay == true && _libraryTracks.isNotEmpty) {
      return true;
    }
    return false;
  }

  /// Returns whether there is a valid previous track to skip/swipe to.
  bool get hasPreviousTrack {
    if (_currentPlaylist == null || _currentTrack == null) return false;
    final tracks = _currentPlaylist!.tracks;
    if (tracks.length <= 1) {
      if (_loopMode == LoopMode.all) return true;
      return false;
    }
    if (_isShuffleEnabled) return true;
    final currentIndex = _getCurrentTrackIndex();
    if (currentIndex > 0) return true;
    if (_loopMode == LoopMode.all) return true;
    return false;
  }

  /// Returns the track that is scheduled to play next.
  Track? get nextTrack {
    if (_currentPlaylist == null || _currentTrack == null) return null;
    final tracks = _currentPlaylist!.tracks;
    if (tracks.length <= 1) {
      if (_loopMode == LoopMode.all) return _currentTrack;
      return null;
    }

    if (_isShuffleEnabled) {
      if (_shuffledNextTrack == null) {
        _updateShuffledNextTrack();
      }
      return _shuffledNextTrack;
    }

    final currentIndex = _getCurrentTrackIndex();

    // 1. Check for next track in playlist
    if (currentIndex != -1 && currentIndex < tracks.length - 1) {
      return tracks[currentIndex + 1];
    }

    // 2. Check for Repeat
    if (_loopMode == LoopMode.all && tracks.isNotEmpty) {
      return tracks[0];
    }

    return null;
  }

  /// Returns the track that played previously.
  Track? get previousTrack {
    if (_currentPlaylist == null || _currentTrack == null) return null;
    final tracks = _currentPlaylist!.tracks;
    if (tracks.length <= 1) {
      if (_loopMode == LoopMode.all) return _currentTrack;
      return null;
    }

    if (_isShuffleEnabled) {
      final currentIndex = _getCurrentTrackIndex();
      if (currentIndex > 0) return tracks[currentIndex - 1];
      if (_loopMode == LoopMode.all && tracks.isNotEmpty) return tracks.last;
      return null;
    }

    final currentIndex = _getCurrentTrackIndex();

    if (currentIndex > 0) {
      return tracks[currentIndex - 1];
    } else if (_loopMode == LoopMode.all && tracks.isNotEmpty) {
      return tracks.last;
    }
    return null;
  }

  /// Returns true if a track is loaded and the MiniPlayer should be visible.
  bool get showMiniPlayer => _currentTrack != null;

  // Legacy API compatibility
  Track? get playing => _currentTrack;
  bool get isPlaying =>
      _audioPlayer.playing &&
      _audioPlayer.processingState != ProcessingState.completed;
  Duration get position => _audioPlayer.position;
  Duration? get duration => _audioPlayer.duration;
  double get progress => duration != null && duration!.inMilliseconds > 0
      ? (position.inMilliseconds / duration!.inMilliseconds).clamp(0.0, 1.0)
      : 0.0;

  Stream<PlayerState>? _cachedIsPlayingSource;
  Stream<bool>? _cachedIsPlayingStream;

  Stream<bool> get isPlayingStream {
    final source = playerStateStream;
    if (!source.isBroadcast) {
      return source
          .map(
            (state) =>
                state.playing &&
                state.processingState != ProcessingState.completed,
          )
          .distinct();
    }
    if (!identical(source, _cachedIsPlayingSource) ||
        _cachedIsPlayingStream == null) {
      _cachedIsPlayingSource = source;
      _cachedIsPlayingStream = source
          .map(
            (state) =>
                state.playing &&
                state.processingState != ProcessingState.completed,
          )
          .distinct()
          .asBroadcastStream(onCancel: (sub) => sub.cancel());
    }
    return _cachedIsPlayingStream!;
  }
  Stream<Duration> get positionStream => _audioPlayer.positionStream;
  Stream<Duration?> get durationStream => _audioPlayer.durationStream;
  Stream<PlayerState> get playerStateStream => _audioPlayer.playerStateStream;

  bool _isCurrentTrackFavorite() {
    final track = _currentTrack;
    if (track == null || !Hive.isBoxOpen(HiveKeys.favoritesBox)) {
      return false;
    }
    return Hive.box<int>(HiveKeys.favoritesBox).containsKey(track.id);
  }

  MediaControl _getFavoriteControl() {
    final isFav = _isCurrentTrackFavorite();
    return MediaControl.custom(
      androidIcon: isFav
          ? 'drawable/ic_favorite'
          : 'drawable/ic_favorite_border',
      label: isFav ? 'Unfavorite' : 'Favorite',
      name: 'favorite',
    );
  }

  void _updatePlaybackState() {
    final state = _audioPlayer.playerState;
    final repeatMode = switch (_audioPlayer.loopMode) {
      LoopMode.off => AudioServiceRepeatMode.none,
      LoopMode.one => AudioServiceRepeatMode.one,
      LoopMode.all => AudioServiceRepeatMode.all,
    };
    final shuffleMode = _isShuffleEnabled
        ? AudioServiceShuffleMode.all
        : AudioServiceShuffleMode.none;

    final currentTrack = _currentTrack;
    final currentPlaylist = _currentPlaylist;
    final int? queueIndex = (currentTrack != null && currentPlaylist != null)
        ? _getCurrentTrackIndex()
        : null;

    final isActuallyPlaying =
        state.playing && state.processingState != ProcessingState.completed;

    const processingStateMap = {
      ProcessingState.idle: AudioProcessingState.idle,
      ProcessingState.loading: AudioProcessingState.loading,
      ProcessingState.buffering: AudioProcessingState.buffering,
      ProcessingState.ready: AudioProcessingState.ready,
      ProcessingState.completed: AudioProcessingState.completed,
    };

    final audioProcessingState = currentTrack == null
        ? AudioProcessingState.idle
        : (processingStateMap[state.processingState] ??
              AudioProcessingState.idle);

    playbackState.add(
      PlaybackState(
        controls: [
          MediaControl.skipToPrevious,
          if (isActuallyPlaying) MediaControl.pause else MediaControl.play,
          MediaControl.skipToNext,
          _getFavoriteControl(),
        ],
        systemActions: const {
          MediaAction.seek,
          MediaAction.seekForward,
          MediaAction.seekBackward,
          MediaAction.setRepeatMode,
          MediaAction.setShuffleMode,
        },
        androidCompactActionIndices: const [0, 1, 2],
        processingState: audioProcessingState,
        playing: isActuallyPlaying,
        repeatMode: repeatMode,
        shuffleMode: shuffleMode,
        updatePosition: _audioPlayer.position,
        bufferedPosition: _audioPlayer.bufferedPosition,
        speed: _audioPlayer.speed,
        queueIndex: queueIndex != null && queueIndex >= 0 ? queueIndex : null,
      ),
    );
  }

  Future<void> init() async {
    // Set up audio player
    await _syncAudioPlayerLoopMode();

    bool? lastPlayerPlaying;
    ProcessingState? lastProcessingState;
    _audioPlayer.playerStateStream.listen((state) {
      if (state.processingState == ProcessingState.completed) {
        playNext();
      }
      if (lastPlayerPlaying == state.playing &&
          lastProcessingState == state.processingState) {
        return;
      }
      lastPlayerPlaying = state.playing;
      lastProcessingState = state.processingState;
      notifyListeners();
      _updatePlaybackState();
    });

    // Native High-Fidelity Skip Silence (Android only)
    await _audioPlayer.setSkipSilenceEnabled(
      _settingsProvider?.skipSilence ?? false,
    );

    int pendingDurationDeltaMs = 0;
    int lastDurationFlushTimestamp = 0;
    int? savedPosTrackId;
    int? savedPosMs;
    bool clearedSavedPosForSegment = false;

    void flushPlayDuration(int trackId) {
      if (pendingDurationDeltaMs > 0 &&
          Hive.isBoxOpen(HiveKeys.playDurationsBox)) {
        final box = Hive.box<int>(HiveKeys.playDurationsBox);
        final currentMs = box.get(trackId) ?? 0;
        box.put(trackId, currentMs + pendingDurationDeltaMs);
        pendingDurationDeltaMs = 0;
      }
    }

    // Consolidated single Position Stream Listener for high-performance zero-lag audio ticks
    _audioPlayer.positionStream.listen((pos) {
      final currentTrack = _currentTrack;
      if (currentTrack == null) {
        _lastPlaybackPosition = null;
        return;
      }
      if (savedPosTrackId != currentTrack.id) {
        savedPosTrackId = currentTrack.id;
        savedPosMs = null;
        clearedSavedPosForSegment = false;
      }

      final isPlaying = _audioPlayer.playing;
      final duration = _audioPlayer.duration;
      final settings = _settingsProvider;

      // 1. Resume position saving (cached in memory between 3s flushes to avoid 5Hz Hive reads)
      if (settings?.resumeFromPlayedDuration == true && duration != null) {
        final posMs = pos.inMilliseconds;
        final durMs = duration.inMilliseconds;
        final remainingMs = durMs - posMs;

        if (Hive.isBoxOpen(HiveKeys.trackPositionsBox)) {
          final positionBox = Hive.box<int>(HiveKeys.trackPositionsBox);
          if (pos.inSeconds > 5 && remainingMs > 5000) {
            savedPosMs ??= positionBox.get(currentTrack.id);
            if (savedPosMs == null || (savedPosMs! - posMs).abs() >= 3000) {
              positionBox.put(currentTrack.id, posMs);
              savedPosMs = posMs;
              clearedSavedPosForSegment = false;
            }
          } else if (remainingMs <= 5000 || pos.inSeconds <= 5) {
            if (!clearedSavedPosForSegment) {
              if (positionBox.containsKey(currentTrack.id)) {
                positionBox.delete(currentTrack.id);
              }
              savedPosMs = null;
              clearedSavedPosForSegment = true;
            }
          }
        }
      }

      // 2. Smart Skip Silence check
      if (settings?.skipSilence == true &&
          duration != null &&
          isPlaying &&
          hasNextTrack &&
          !_isTransitioning &&
          _audioPlayer.processingState == ProcessingState.ready) {
        final remaining = duration.inMilliseconds - pos.inMilliseconds;
        if (remaining > 0 && remaining < 3000) {
          playNext();
        }
      }

      // 3. Batched Play Duration Tracking (Flushes every 3s instead of every tick)
      if (isPlaying) {
        final last = _lastPlaybackPosition;
        _lastPlaybackPosition = pos;
        if (last != null) {
          final delta = pos.inMilliseconds - last.inMilliseconds;
          if (delta > 10 && delta < 3000) {
            pendingDurationDeltaMs += delta;
            final nowMs = DateTime.now().millisecondsSinceEpoch;
            if (nowMs - lastDurationFlushTimestamp >= 3000) {
              lastDurationFlushTimestamp = nowMs;
              flushPlayDuration(currentTrack.id);
            }
          }
        }
      } else {
        _lastPlaybackPosition = null;
        if (pendingDurationDeltaMs > 0) {
          flushPlayDuration(currentTrack.id);
        }
      }
    });
  }

  Duration? _lastPlaybackPosition;

  Future<void> playTrack(Track track, {Playlist? playlist}) async {
    _lastPlaybackPosition = null;
    // 1. PHASE 1: Immediate State Update (Synchronous-like)
    _playbackSelectionToken++;
    final int currentToken = _playbackSelectionToken;

    try {
      _audioLoadingState = AudioLoadingState.loading;
      _currentTrack = track;
      _currentPlaylist = playlist ?? _getDefaultPlaylistForTrack(track);
      _cachedTrackIndex = -1;
      _getCurrentTrackIndex();
      _updateShuffledNextTrack();

      // Synchronously apply cached dynamic seed color in the SAME frame/notification
      // as _currentTrack to avoid a second full-app MaterialApp theme rebuild.
      final int? cachedSeed = Hive.isBoxOpen(HiveKeys.colorCacheBox)
          ? Hive.box<int>(HiveKeys.colorCacheBox).get(track.id)
          : null;
      if (cachedSeed != null) {
        _dynamicSeedColor = Color(cachedSeed);
      }

      _updatePlaybackState();
      notifyListeners();

      // Immediately publish basic MediaItem so notification / lockscreen reflects track change
      mediaItem.add(
        MediaItem(
          id: track.uri,
          album: track.album,
          title: track.title,
          artist: track.artist,
          duration: Duration(milliseconds: track.duration),
        ),
      );

      // 2. PHASE 2: Parallel Execution Branches
      // We don't await the background tasks to ensure the audio starts ASAP.

      unawaited(() async {
        try {
          final isNetworkUrl =
              track.uri.startsWith('http://') ||
              track.uri.startsWith('https://');
          final source = isNetworkUrl
              ? AudioSource.uri(Uri.parse(track.uri))
              : AudioSource.file(track.uri);

          Duration? initialPosition;
          if (_settingsProvider?.resumeFromPlayedDuration == true) {
            final positionBox = Hive.box<int>(HiveKeys.trackPositionsBox);
            final savedMs = positionBox.get(track.id);
            if (savedMs != null) {
              initialPosition = Duration(milliseconds: savedMs);
            }
          }

          await _audioPlayer.setAudioSource(
            source,
            initialPosition: initialPosition,
          );
          await _syncAudioPlayerLoopMode();
          if (currentToken == _playbackSelectionToken) {
            await _audioPlayer.play();
            if (_audioLoadingState != AudioLoadingState.loaded) {
              _audioLoadingState = AudioLoadingState.loaded;
              notifyListeners();
            }
          }
        } catch (e) {
          if (currentToken == _playbackSelectionToken) {
            _audioLoadingState = AudioLoadingState.error;
            notifyListeners();
          }
          debugPrint('Audio branch error: $e');
        }
      }());

      // Branch B: Theming & Visuals (Parallel — only extract async on cache miss)
      if (cachedSeed == null) {
        _updateDynamicSeedColorForTrack(track, currentToken);
      }

      // Branch C: Metadata & System Integration (Parallel)
      unawaited(() async {
        try {
          final isMobile = !kIsWeb && (Platform.isAndroid || Platform.isIOS);
          Uint8List? artworkBytes;
          if (isMobile) {
            artworkBytes = await _audioQuery.queryArtwork(
              track.id,
              ArtworkType.AUDIO,
            );
          }

          if (currentToken != _playbackSelectionToken) return;

          String? artPath;
          if (artworkBytes != null) {
            final tempDir = await getTemporaryDirectory();
            final file = File(
              '${tempDir.path}/${track.id}_${artworkBytes.length}.png',
            );
            if (!await file.exists()) {
              await file.writeAsBytes(artworkBytes);
            }
            artPath = file.path;
          }

          if (currentToken == _playbackSelectionToken) {
            final updatedMediaItem = MediaItem(
              id: track.uri,
              album: track.album,
              title: track.title,
              artist: track.artist,
              duration: Duration(milliseconds: track.duration),
              artUri: artPath != null ? Uri.file(artPath) : null,
            );
            mediaItem.add(updatedMediaItem);
          }
        } catch (e) {
          debugPrint('Metadata branch error: $e');
        }
      }());

      // Branch D: History & Persistence (Fire-and-forget)
      unawaited(() async {
        try {
          final historyBox = Hive.box<int>(HiveKeys.playHistoryBox);
          await historyBox.put(track.id, DateTime.now().millisecondsSinceEpoch);

          final countsBox = Hive.box<int>(HiveKeys.playCountsBox);
          final currentCount = countsBox.get(track.id, defaultValue: 0) ?? 0;
          await countsBox.put(track.id, currentCount + 1);

          if (currentToken == _playbackSelectionToken) {
            _onTrackPlayedController.add(track);
          }
        } catch (e) {
          debugPrint('History branch error: $e');
        }
      }());

      // 3. PHASE 3: Post-playback adjustments
      // Apply speed from settings AFTER the player has started
      if (_settingsProvider?.resetSpeedOnNewTrack == true &&
          (_settingsProvider?.playbackSpeed ?? 1.0) != 1.0) {
        _settingsProvider?.setPlaybackSpeed(1.0);
      }
      _audioPlayer.setSpeed(_settingsProvider?.playbackSpeed ?? 1.0);
    } catch (e) {
      debugPrint('Global playTrack error: $e');
      _audioLoadingState = AudioLoadingState.error;
      notifyListeners();
    } finally {
      Future.delayed(const Duration(milliseconds: 100), () {
        if (currentToken == _playbackSelectionToken) {
          _isTransitioning = false;
        }
      });
    }
  }

  /// Optimized color extraction for dynamic theming.
  /// Checks persistent cache first, falls back to low-quality artwork query.
  Future<void> _updateDynamicSeedColorForTrack(
    Track track,
    int? requestToken,
  ) async {
    final cache = Hive.box<int>(HiveKeys.colorCacheBox);
    final cachedColor = cache.get(track.id);

      if (cachedColor != null) {
      // Guard: Only apply if this is still the current request
      if (requestToken != null && requestToken != _playbackSelectionToken) {
        return;
      }

      final nextColor = Color(cachedColor);
      if (_dynamicSeedColor != nextColor) {
        _dynamicSeedColor = nextColor;
        notifyListeners();
      }
      return;
    }

    try {
      final isMobile = !kIsWeb && (Platform.isAndroid || Platform.isIOS);
      Uint8List? extractBytes;
      if (isMobile) {
        extractBytes = await _audioQuery.queryArtwork(
          track.id,
          ArtworkType.AUDIO,
          size: 64,
        );
      }

      // Guard: Check token after async boundary
      if (requestToken != null && requestToken != _playbackSelectionToken) {
        return;
      }

      if (extractBytes != null) {
        final seedArgb = await BackgroundWorker.extractSeedArgbFromEncodedBytes(
          extractBytes,
        );

        // Final guard before updating state
        if (requestToken != null && requestToken != _playbackSelectionToken) {
          return;
        }

        if (seedArgb != null) {
          final nextColor = Color(seedArgb);
          await cache.put(track.id, seedArgb);
          if (_dynamicSeedColor != nextColor) {
            _dynamicSeedColor = nextColor;
            notifyListeners();
          }
          return;
        }
      }
      if (requestToken == null || requestToken == _playbackSelectionToken) {
        if (_dynamicSeedColor != null) {
          _dynamicSeedColor = null;
          notifyListeners();
        }
      }
    } catch (e) {
      debugPrint('Error extracting palette for ${track.id}: $e');
    }
  }

  @override
  Future<void> play() async {
    if (_currentTrack != null) {
      if (_audioPlayer.processingState == ProcessingState.completed ||
          (_audioPlayer.duration != null &&
              _audioPlayer.position >= _audioPlayer.duration!)) {
        await _audioPlayer.seek(Duration.zero);
      }
      await _audioPlayer.play();
    }
  }

  @override
  Future<void> pause() async {
    await _audioPlayer.pause();
  }

  @override
  Future<void> stop() async {
    await _audioPlayer.stop();
    _currentTrack = null;
    _currentPlaylist = null;
    _audioLoadingState = AudioLoadingState.idle;
    _isTransitioning = false;
    _lastPlaybackPosition = null;
    _updatePlaybackState();
    notifyListeners();
  }

  @override
  Future<void> seek(Duration position) async {
    _lastPlaybackPosition = null;
    await _audioPlayer.seek(position);
  }

  @override
  Future<void> setSpeed(double speed) async {
    await _audioPlayer.setSpeed(speed);
    _settingsProvider?.setPlaybackSpeed(speed);
    notifyListeners();
  }

  @override
  Future<void> skipToNext() async => playNext();

  @override
  Future<void> skipToPrevious() async => playPrevious();

  @override
  Future<void> setRepeatMode(AudioServiceRepeatMode repeatMode) async {
    switch (repeatMode) {
      case AudioServiceRepeatMode.none:
        _loopMode = LoopMode.off;
        break;
      case AudioServiceRepeatMode.one:
        _loopMode = LoopMode.one;
        break;
      case AudioServiceRepeatMode.all:
      case AudioServiceRepeatMode.group:
        _loopMode = LoopMode.all;
        break;
    }
    await _syncAudioPlayerLoopMode();
    _updatePlaybackState();
    notifyListeners();
  }

  @override
  Future<void> setShuffleMode(AudioServiceShuffleMode shuffleMode) async {
    final enabled = shuffleMode != AudioServiceShuffleMode.none;
    if (_isShuffleEnabled != enabled) {
      _isShuffleEnabled = enabled;
      _updateShuffledNextTrack();
      _updatePlaybackState();
      notifyListeners();
    }
  }

  @override
  Future<void> customAction(String name, [Map<String, dynamic>? extras]) async {
    if (name == 'favorite') {
      await _toggleFavorite();
    } else {
      await super.customAction(name, extras);
    }
  }

  Future<void> _toggleFavorite() async {
    final track = _currentTrack;
    if (track == null || !Hive.isBoxOpen(HiveKeys.favoritesBox)) return;

    final box = Hive.box<int>(HiveKeys.favoritesBox);
    if (box.containsKey(track.id)) {
      await box.delete(track.id);
    } else {
      await box.put(track.id, DateTime.now().millisecondsSinceEpoch);
    }
    notifyFavoriteChanged();
  }

  /// Called when favorite status changes so the notification control is updated.
  void notifyFavoriteChanged() {
    _updatePlaybackState();
    notifyListeners();
  }

  Future<void> playNext() async {
    if (_currentPlaylist == null || _currentTrack == null || _isTransitioning) {
      return;
    }

    if (!hasNextTrack) {
      _isTransitioning = true;
      try {
        await _audioPlayer.pause();
        await _audioPlayer.seek(Duration.zero);
        _lastPlaybackPosition = null;
        _updatePlaybackState();
        notifyListeners();
      } catch (e) {
        debugPrint('Error stopping at end of queue: $e');
      } finally {
        _isTransitioning = false;
      }
      return;
    }

    _isTransitioning = true; // Set guard immediately

    try {
      if (onBeforePlayNext != null) {
        try {
          await onBeforePlayNext!().timeout(
            const Duration(milliseconds: 300),
            onTimeout: () {},
          );
        } catch (e) {
          debugPrint('Error in onBeforePlayNext: $e');
        }
      }

      if (_isShuffleEnabled && _currentPlaylist!.tracks.length > 1) {
        if (_shuffledNextTrack == null) {
          _updateShuffledNextTrack();
        }
        final nextToPlay = _shuffledNextTrack;
        if (nextToPlay != null) {
          await playTrack(nextToPlay, playlist: _currentPlaylist);
          if (onAfterPlayNext != null) {
            onAfterPlayNext!();
          }
          return;
        }
      }

      final currentIndex = _currentPlaylist!.tracks.indexWhere(
        (t) => t.id == _currentTrack!.id,
      );
      if (currentIndex != -1 &&
          currentIndex < _currentPlaylist!.tracks.length - 1) {
        await playTrack(
          _currentPlaylist!.tracks[currentIndex + 1],
          playlist: _currentPlaylist,
        );
      } else if (_loopMode == LoopMode.all) {
        if (_currentPlaylist!.tracks.isNotEmpty) {
          await playTrack(
            _currentPlaylist!.tracks[0],
            playlist: _currentPlaylist,
          );
        } else {
          _isTransitioning = false;
        }
      } else if (_settingsProvider?.autoPlay == true) {
        // Auto-play: pick a random track from the ENTIRE library that isn't the current one
        if (_libraryTracks.isNotEmpty) {
          Track nextTrack;
          if (_libraryTracks.length > 1) {
            do {
              nextTrack =
                  _libraryTracks[math.Random().nextInt(_libraryTracks.length)];
            } while (nextTrack.id == _currentTrack?.id);
          } else {
            nextTrack = _libraryTracks[0];
          }

          await playTrack(nextTrack);
        } else {
          _isTransitioning = false;
        }
      } else {
        _isTransitioning = false; // Reset if nothing to play
      }

      if (onAfterPlayNext != null) {
        onAfterPlayNext!();
      }
    } catch (e) {
      debugPrint('Error in playNext: $e');
      _isTransitioning = false;
    }
  }

  Future<void> playPrevious() async {
    if (_currentPlaylist == null || _currentTrack == null || _isTransitioning) {
      return;
    }

    if (!hasPreviousTrack) {
      await _audioPlayer.seek(Duration.zero);
      return;
    }

    _isTransitioning = true; // Set guard immediately

    try {
      if (onBeforePlayPrevious != null) {
        try {
          await onBeforePlayPrevious!().timeout(
            const Duration(milliseconds: 300),
            onTimeout: () {},
          );
        } catch (e) {
          debugPrint('Error in onBeforePlayPrevious: $e');
        }
      }

      final currentIndex = _currentPlaylist!.tracks.indexWhere(
        (t) => t.id == _currentTrack!.id,
      );
      if (currentIndex > 0) {
        await playTrack(
          _currentPlaylist!.tracks[currentIndex - 1],
          playlist: _currentPlaylist,
        );
      } else if (_loopMode == LoopMode.all &&
          _currentPlaylist!.tracks.isNotEmpty) {
        await playTrack(
          _currentPlaylist!.tracks.last,
          playlist: _currentPlaylist,
        );
      } else {
        _isTransitioning = false;
      }

      if (onAfterPlayPrevious != null) {
        onAfterPlayPrevious!();
      }
    } catch (e) {
      debugPrint('Error in playPrevious: $e');
      _isTransitioning = false;
    }
  }

  QueueResult queueNext(Track track) {
    try {
      if (_currentPlaylist == null) {
        _currentPlaylist = _getDefaultPlaylistForTrack(track);
        notifyListeners();
        return QueueResult.success;
      }

      // GLOBAL Duplicate check
      if (_currentPlaylist!.tracks.any((t) => t.id == track.id)) {
        return QueueResult.duplicate;
      }

      final currentIndex = _getCurrentTrackIndex();
      final nextIndex = currentIndex + 1;

      final tracks = List<Track>.from(_currentPlaylist!.tracks);
      tracks.insert(nextIndex, track);
      _currentPlaylist = _currentPlaylist!.copyWith(tracks: tracks);
      _cachedTrackIndex = currentIndex;
      notifyListeners();
      return QueueResult.success;
    } catch (e) {
      debugPrint('Error in queueNext: $e');
      return QueueResult.error;
    }
  }

  QueueResult appendToQueue(Track track) {
    try {
      if (_currentPlaylist == null) {
        _currentPlaylist = _getDefaultPlaylistForTrack(track);
        notifyListeners();
        return QueueResult.success;
      }

      // GLOBAL Duplicate check
      if (_currentPlaylist!.tracks.any((t) => t.id == track.id)) {
        return QueueResult.duplicate;
      }

      final tracks = List<Track>.from(_currentPlaylist!.tracks)..add(track);
      _currentPlaylist = _currentPlaylist!.copyWith(tracks: tracks);
      notifyListeners();
      return QueueResult.success;
    } catch (e) {
      debugPrint('Error in appendToQueue: $e');
      return QueueResult.error;
    }
  }

  /// Moves an existing track in the queue to the 'Play Next' position.
  void moveTrackToPlayNext(Track track) {
    if (_currentPlaylist == null) return;

    final index = _currentPlaylist!.tracks.indexWhere((t) => t.id == track.id);
    if (index != -1) {
      final tracks = List<Track>.from(_currentPlaylist!.tracks);
      final t = tracks.removeAt(index);
      final currentIndex = _currentTrack != null
          ? tracks.indexWhere((s) => s.id == _currentTrack!.id)
          : -1;
      tracks.insert(currentIndex + 1, t);
      _currentPlaylist = _currentPlaylist!.copyWith(tracks: tracks);
      _cachedTrackIndex = currentIndex;
      notifyListeners();
    }
  }

  void removeFromQueue(int index) {
    if (_currentPlaylist != null &&
        index >= 0 &&
        index < _currentPlaylist!.tracks.length) {
      final tracks = List<Track>.from(_currentPlaylist!.tracks);
      final removedTrack = tracks.removeAt(index);
      _currentPlaylist = _currentPlaylist!.copyWith(tracks: tracks);
      _cachedTrackIndex = -1;
      if (removedTrack == _currentTrack) {
        if (_currentPlaylist!.tracks.isNotEmpty) {
          playNext();
        } else {
          stop();
        }
      }
      notifyListeners();
    }
  }

  void reorderQueue(int oldIndex, int newIndex) {
    if (_currentPlaylist == null) return;
    final tracks = List<Track>.from(_currentPlaylist!.tracks);
    if (oldIndex < 0 || oldIndex >= tracks.length) return;
    if (newIndex < 0 || newIndex >= tracks.length) return;
    final track = tracks.removeAt(oldIndex);
    tracks.insert(newIndex, track);
    _currentPlaylist = _currentPlaylist!.copyWith(tracks: tracks);
    _cachedTrackIndex = -1;
    notifyListeners();
  }

  void shuffleQueue() {
    if (_currentPlaylist != null && _currentPlaylist!.tracks.isNotEmpty) {
      final tracks = List<Track>.from(_currentPlaylist!.tracks)..shuffle();
      _currentPlaylist = _currentPlaylist!.copyWith(tracks: tracks);
      _cachedTrackIndex = -1;
      notifyListeners();
    }
  }

  void clearQueue() {
    if (_currentPlaylist != null) {
      _currentPlaylist = _currentPlaylist!.copyWith(tracks: []);
      _cachedTrackIndex = -1;
      stop();
    }
  }

  void updatePlaylist(Playlist playlist) {
    _currentPlaylist = playlist;
    _cachedTrackIndex = -1;
    notifyListeners();
  }

  Playlist _getDefaultPlaylistForTrack(Track track) {
    if (_libraryTracks.isNotEmpty &&
        _libraryTracks.any((t) => t.id == track.id)) {
      return Playlist(
        id: 'library_queue_${track.id}',
        name: 'All Tracks',
        tracks: List.from(_libraryTracks),
        createdAt: DateTime.now(),
      );
    }
    return Playlist(
      id: 'single_${track.id}',
      name: track.title,
      tracks: [track],
      createdAt: DateTime.now(),
    );
  }

  void toggleShuffle() {
    _isShuffleEnabled = !_isShuffleEnabled;
    _updateShuffledNextTrack();
    _updatePlaybackState();
    notifyListeners();
  }

  Future<void> _syncAudioPlayerLoopMode() async {
    // Only pass LoopMode.one to native player when repeating a single track.
    // For LoopMode.all (Repeat Queue), keep native player at LoopMode.off so that
    // ProcessingState.completed is emitted at track completion, allowing playNext() to loop the queue.
    final nativeMode = _loopMode == LoopMode.one ? LoopMode.one : LoopMode.off;
    await _audioPlayer.setLoopMode(nativeMode);
  }

  Future<void> toggleRepeat() async {
    if (_loopMode == LoopMode.off) {
      _loopMode = LoopMode.all;
    } else if (_loopMode == LoopMode.all) {
      _loopMode = LoopMode.one;
    } else {
      _loopMode = LoopMode.off;
    }
    await _syncAudioPlayerLoopMode();
    _updatePlaybackState();
    notifyListeners();
  }

  @override
  void dispose() {
    _onTrackPlayedController.close();
    _audioPlayer.dispose();
    super.dispose();
  }
}
