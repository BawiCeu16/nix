import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:nix/models/music/track.dart';
import 'package:nix/providers/settings_provider.dart';
import 'package:nix/providers/current_music_provider.dart';
import 'package:nix/services/lyrics_service.dart';

/// Reactive provider managing active track lyrics state and position synchronization.
class LyricsProvider with ChangeNotifier {
  final LyricsService _service;

  LyricsProvider({LyricsService? service})
    : _service = service ?? LyricsService();

  SettingsProvider? _settingsProvider;
  CurrentMusicProvider? _currentMusicProvider;

  String? _plainLyrics;
  List<LyricLine>? _syncedLyrics;
  bool _isLoading = false;
  int? _fetchedTrackId;
  int? _lastKnownTrackId;
  int _fetchGeneration = 0;
  int _currentIndex = -1;
  bool _activeSync = false;

  static const Duration _playbackSyncLead = Duration(milliseconds: 220);
  static const Duration _subTickScheduleWindow = Duration(milliseconds: 600);

  StreamSubscription<Duration>? _positionSubscription;
  StreamSubscription<bool>? _playingSubscription;
  Timer? _nextLineTimer;

  // Getters
  String? get plainLyrics => _plainLyrics;
  List<LyricLine>? get syncedLyrics => _syncedLyrics;
  bool get isLoading => _isLoading;
  int? get fetchedTrackId => _fetchedTrackId;
  int get currentIndex => _currentIndex;
  bool get activeSync => _activeSync;

  void update(SettingsProvider settings, CurrentMusicProvider currentMusic) {
    _settingsProvider = settings;
    final int? newTrackId = currentMusic.currentTrack?.id;
    final bool trackChanged = newTrackId != _lastKnownTrackId;
    _lastKnownTrackId = newTrackId;
    _currentMusicProvider = currentMusic;

    if (trackChanged) {
      _fetchGeneration++;
      _isLoading = false;
      _fetchedTrackId = null;
      _plainLyrics = null;
      _syncedLyrics = null;
      _currentIndex = -1;
      _cancelPositionSubscription();

      if (_activeSync) {
        Future.microtask(() {
          if (_currentMusicProvider?.currentTrack?.id == newTrackId &&
              _activeSync) {
            checkAndFetch();
          }
        });
      } else if (currentMusic.currentTrack != null) {
        final Track nextTrack = currentMusic.currentTrack!;
        final int gen = _fetchGeneration;
        Future.microtask(() => _prewarmCachedLyrics(nextTrack, gen));
      }
    }
  }

  Future<void> _prewarmCachedLyrics(Track track, int gen) async {
    if (gen != _fetchGeneration ||
        _currentMusicProvider?.currentTrack?.id != track.id ||
        track.id == _fetchedTrackId) {
      return;
    }
    final cacheKey = _service.getCacheKey(track.title, track.artist);
    final cached = _service.getCachedLyrics(cacheKey);
    if (cached == null) return;
    if (gen != _fetchGeneration ||
        _currentMusicProvider?.currentTrack?.id != track.id) {
      return;
    }
    _fetchedTrackId = track.id;
    _isLoading = false;
    await _handleLyricsDataAsync(cached, expectedGen: gen, trackId: track.id);
  }

  void setActiveSync(bool active) {
    if (_activeSync == active) return;
    _activeSync = active;

    if (_activeSync) {
      checkAndFetch();
      _updatePositionListener();
    } else {
      _cancelPositionSubscription();
    }
  }

  void checkAndFetch() {
    final track = _currentMusicProvider?.currentTrack;
    if (track == null) return;

    final cacheKey = _service.getCacheKey(track.title, track.artist);
    final cached = _service.getCachedLyrics(cacheKey);

    if (cached != null) {
      if (track.id != _fetchedTrackId) {
        _fetchedTrackId = track.id;
        _isLoading = false;
        final int gen = _fetchGeneration;
        _handleLyricsDataAsync(cached, expectedGen: gen, trackId: track.id);
      }
      return;
    }

    if (_activeSync && track.id != _fetchedTrackId) {
      fetchLyrics(track);
    }
  }

  Future<void> fetchLyrics(Track track) async {
    final int gen = ++_fetchGeneration;
    _isLoading = true;
    _plainLyrics = null;
    _syncedLyrics = null;
    _currentIndex = -1;
    _fetchedTrackId = track.id;
    notifyListeners();

    try {
      final saveOffline = _settingsProvider?.saveLyricsOffline ?? true;
      final data = await _service.fetchLyrics(track, saveOffline: saveOffline);
      if (gen != _fetchGeneration ||
          _currentMusicProvider?.currentTrack?.id != track.id) {
        return;
      }

      if (data != null) {
        _isLoading = false;
        await _handleLyricsDataAsync(
          data,
          expectedGen: gen,
          trackId: track.id,
        );
      } else {
        _isLoading = false;
        _plainLyrics = "Lyrics not found.";
        _syncedLyrics = null;
        _currentIndex = -1;
        _cancelPositionSubscription();
        notifyListeners();
      }
    } catch (e) {
      if (gen != _fetchGeneration ||
          _currentMusicProvider?.currentTrack?.id != track.id) {
        return;
      }
      _isLoading = false;
      _plainLyrics = "Error fetching lyrics.";
      _syncedLyrics = null;
      _currentIndex = -1;
      _cancelPositionSubscription();
      notifyListeners();
    } finally {
      if (gen == _fetchGeneration && _isLoading) {
        _isLoading = false;
        notifyListeners();
      }
    }
  }

  Future<void> _handleLyricsDataAsync(
    Map<String, dynamic> data, {
    required int expectedGen,
    required int trackId,
  }) async {
    final rawSynced = data['syncedLyrics']?.toString().trim();
    if (rawSynced != null && rawSynced.isNotEmpty) {
      final parsed = await _service.parseLrcAsync(rawSynced);
      if (expectedGen != _fetchGeneration ||
          _currentMusicProvider?.currentTrack?.id != trackId) {
        return;
      }
      if (parsed.isNotEmpty) {
        _syncedLyrics = parsed;
        _plainLyrics = null;
        _updatePositionListener(notifyOnIndexChange: false);
        notifyListeners();
        return;
      }
    }
    _applyPlainOrEmptyLyricsData(data);
  }

  void _handleLyricsData(Map<String, dynamic> data) {
    final rawSynced = data['syncedLyrics']?.toString().trim();
    if (rawSynced != null && rawSynced.isNotEmpty) {
      final parsed = _service.parseLrc(rawSynced);
      if (parsed.isNotEmpty) {
        _syncedLyrics = parsed;
        _plainLyrics = null;
        _updatePositionListener(notifyOnIndexChange: false);
        notifyListeners();
        return;
      }
    }
    _applyPlainOrEmptyLyricsData(data);
  }

  void _applyPlainOrEmptyLyricsData(Map<String, dynamic> data) {
    final plainRaw = data['plainLyrics']?.toString().trim();
    if (plainRaw != null && plainRaw.isNotEmpty) {
      _plainLyrics = plainRaw;
    } else if (data['instrumental'] == true) {
      _plainLyrics = "Instrumental track.";
    } else {
      _plainLyrics = "Lyrics not found.";
    }
    _syncedLyrics = null;
    _currentIndex = -1;
    _updatePositionListener(notifyOnIndexChange: false);
    notifyListeners();
  }

  void _updatePositionListener({bool notifyOnIndexChange = true}) {
    final currentMusic = _currentMusicProvider;
    if (currentMusic == null) return;

    final isLyricsVisible = _activeSync;

    if (isLyricsVisible && _syncedLyrics != null) {
      final currentPos = currentMusic.position;
      _updateIndexForPosition(currentPos, notify: notifyOnIndexChange);

      _positionSubscription ??= currentMusic.positionStream.listen((pos) {
        _updateIndexForPosition(pos);
      });
      _playingSubscription ??= currentMusic.isPlayingStream.listen((playing) {
        if (!playing) {
          _cancelNextLineTimer();
        } else {
          _updateIndexForPosition(currentMusic.position);
        }
      });
    } else {
      _cancelPositionSubscription();
    }
  }

  void _updateIndexForPosition(Duration pos, {bool notify = true}) {
    final lyrics = _syncedLyrics;
    if (lyrics == null || lyrics.isEmpty) return;

    final bool isPlaying = _currentMusicProvider?.isPlaying ?? false;
    final Duration effectivePos = isPlaying ? pos + _playbackSyncLead : pos;

    int low = 0;
    int high = lyrics.length - 1;
    int newIndex = -1;

    while (low <= high) {
      final mid = (low + high) >> 1;
      if (lyrics[mid].time <= effectivePos) {
        newIndex = mid;
        low = mid + 1;
      } else {
        high = mid - 1;
      }
    }

    if (newIndex != _currentIndex) {
      _currentIndex = newIndex;
      if (notify) {
        notifyListeners();
      }
    }

    _scheduleNextLineBoundary(pos, newIndex, lyrics, isPlaying: isPlaying);
  }

  void _scheduleNextLineBoundary(
    Duration pos,
    int currentIdx,
    List<LyricLine> lyrics, {
    required bool isPlaying,
  }) {
    _cancelNextLineTimer();
    if (!isPlaying || !_activeSync) return;

    final int nextIdx = currentIdx + 1;
    if (nextIdx < 0 || nextIdx >= lyrics.length) return;

    final Duration triggerPos = lyrics[nextIdx].time - _playbackSyncLead;
    final Duration delta = triggerPos - pos;
    if (delta <= Duration.zero || delta > _subTickScheduleWindow) return;

    final double speed = (_settingsProvider?.playbackSpeed ?? 1.0).clamp(
      0.25,
      4.0,
    );
    final int wallDelayMs = (delta.inMilliseconds / speed).round();
    if (wallDelayMs <= 0) return;

    _nextLineTimer = Timer(Duration(milliseconds: wallDelayMs), () {
      _nextLineTimer = null;
      if (!_activeSync || _currentMusicProvider?.isPlaying != true) return;
      _updateIndexForPosition(pos + delta);
    });
  }

  void _cancelNextLineTimer() {
    _nextLineTimer?.cancel();
    _nextLineTimer = null;
  }

  void _cancelPositionSubscription() {
    _cancelNextLineTimer();
    _positionSubscription?.cancel();
    _positionSubscription = null;
    _playingSubscription?.cancel();
    _playingSubscription = null;
  }

  Future<List<dynamic>?> searchLyrics(String title, String artist) async {
    _isLoading = true;
    notifyListeners();

    try {
      final query = '$title $artist'.trim();
      return await _service.searchLyrics(query);
    } catch (e) {
      debugPrint('Error searching lyrics: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
    return null;
  }

  void selectManualLyrics(Map<String, dynamic> result, String cacheKey) {
    _fetchGeneration++;
    _isLoading = false;
    _fetchedTrackId = _currentMusicProvider?.currentTrack?.id;
    _handleLyricsData(result);
    final settings = _settingsProvider;
    if (settings?.saveLyricsOffline == true) {
      _service.saveLyricsToCache(cacheKey, result);
    }
  }

  void setLyricsNotFound() {
    _fetchGeneration++;
    _isLoading = false;
    _plainLyrics = "Lyrics not found.";
    _syncedLyrics = null;
    _currentIndex = -1;
    _cancelPositionSubscription();
    notifyListeners();
  }

  void setLyricsError() {
    _fetchGeneration++;
    _isLoading = false;
    _plainLyrics = "Error fetching lyrics.";
    _syncedLyrics = null;
    _currentIndex = -1;
    _cancelPositionSubscription();
    notifyListeners();
  }

  String getCacheKey(String title, String? artist) {
    return _service.getCacheKey(title, artist);
  }

  @override
  void dispose() {
    _cancelPositionSubscription();
    super.dispose();
  }
}
