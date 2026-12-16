import 'dart:async';
import 'dart:io';
import 'dart:math' as math;
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:on_audio_query_forked/on_audio_query.dart';
import 'package:provider/provider.dart';
import 'package:nix/core/hive_keys.dart';
import 'package:nix/models/music/track.dart';
import 'package:nix/models/music/playlist.dart';
import 'package:nix/providers/music_provider.dart';
import 'package:nix/providers/current_music_provider.dart';
import 'package:nix/ui/screens/music/artists_page.dart';

class TrackStat {
  final Track track;
  final int playCount;
  final DateTime? lastPlayed;

  const TrackStat({
    required this.track,
    required this.playCount,
    this.lastPlayed,
  });
}

class ArtistStat {
  final String artistName;
  final int totalPlayCount;
  final int trackCount;

  const ArtistStat({
    required this.artistName,
    required this.totalPlayCount,
    required this.trackCount,
  });
}

class HistoryStat {
  final Track track;
  final DateTime lastPlayed;

  const HistoryStat({required this.track, required this.lastPlayed});
}

class StatsController extends ChangeNotifier {
  int _selectedTabIndex = 0;
  int get selectedTabIndex => _selectedTabIndex;

  List<TrackStat> _topSongs = [];
  List<ArtistStat> _topArtists = [];
  List<HistoryStat> _playbackHistory = [];

  int _totalPlayCount = 0;
  Duration _totalListeningTime = Duration.zero;
  int _uniqueArtistsCount = 0;

  StreamSubscription<Track>? _trackPlayedSubscription;
  StreamSubscription<BoxEvent>? _playCountsSubscription;
  StreamSubscription<BoxEvent>? _playHistorySubscription;
  StreamSubscription<BoxEvent>? _playDurationsSubscription;
  MusicProvider? _musicProvider;

  List<TrackStat> get topSongs => _topSongs;
  List<ArtistStat> get topArtists => _topArtists;
  List<HistoryStat> get playbackHistory => _playbackHistory;

  int get totalPlayCount => _totalPlayCount;
  Duration get totalListeningTime => _totalListeningTime;
  int get uniqueArtistsCount => _uniqueArtistsCount;
  TrackStat? get topSong => _topSongs.isNotEmpty ? _topSongs.first : null;
  ArtistStat? get topArtist =>
      _topArtists.isNotEmpty ? _topArtists.first : null;

  void setTabIndex(int index) {
    if (_selectedTabIndex != index) {
      _selectedTabIndex = index;
      notifyListeners();
    }
  }

  List<TrackStat> get sortedTopSongs => _topSongs;
  List<ArtistStat> get sortedTopArtists => _topArtists;
  List<HistoryStat> get sortedPlaybackHistory => _playbackHistory;

  Timer? _debounceTimer;

  void _scheduleDebouncedCalculation() {
    _debounceTimer?.cancel();
    _debounceTimer = Timer(const Duration(milliseconds: 300), () {
      calculateStats();
    });
  }

  /// Initialize real-time listeners for automatic stats refresh
  void init(
    MusicProvider musicProvider,
    CurrentMusicProvider currentMusicProvider,
  ) {
    _musicProvider = musicProvider;
    calculateStats();

    // 1. Listen to when a track starts playing
    _trackPlayedSubscription = currentMusicProvider.onTrackPlayedStream.listen((
      _,
    ) {
      _scheduleDebouncedCalculation();
    });

    // 2. Listen to Hive Box changes for real-time play counts, history, and duration updates
    if (Hive.isBoxOpen(HiveKeys.playCountsBox)) {
      _playCountsSubscription = Hive.box<int>(HiveKeys.playCountsBox)
          .watch()
          .listen((_) {
            _scheduleDebouncedCalculation();
          });
    }

    if (Hive.isBoxOpen(HiveKeys.playHistoryBox)) {
      _playHistorySubscription = Hive.box<int>(HiveKeys.playHistoryBox)
          .watch()
          .listen((_) {
            _scheduleDebouncedCalculation();
          });
    }

    if (Hive.isBoxOpen(HiveKeys.playDurationsBox)) {
      _playDurationsSubscription = Hive.box<int>(HiveKeys.playDurationsBox)
          .watch()
          .listen((_) {
            _scheduleDebouncedCalculation();
          });
    }
  }

  void calculateStats([MusicProvider? musicProvider]) {
    final music = musicProvider ?? _musicProvider;
    if (music == null) return;

    final allTracks = music.tracks;
    final trackMap = {for (final t in allTracks) t.id: t};

    // 1. Play Counts
    final Map<int, int> playCounts = {};
    if (Hive.isBoxOpen(HiveKeys.playCountsBox)) {
      final box = Hive.box<int>(HiveKeys.playCountsBox);
      for (final key in box.keys) {
        if (key is int) {
          final count = box.get(key) ?? 0;
          if (count > 0) playCounts[key] = count;
        }
      }
    }

    // 2. History Timestamps
    final Map<int, int> historyTimestamps = {};
    if (Hive.isBoxOpen(HiveKeys.playHistoryBox)) {
      final box = Hive.box<int>(HiveKeys.playHistoryBox);
      for (final key in box.keys) {
        if (key is int) {
          final ts = box.get(key) ?? 0;
          if (ts > 0) historyTimestamps[key] = ts;
        }
      }
    }

    // 3. Actual Play Durations (in ms)
    final Map<int, int> actualPlayDurations = {};
    if (Hive.isBoxOpen(HiveKeys.playDurationsBox)) {
      final box = Hive.box<int>(HiveKeys.playDurationsBox);
      for (final key in box.keys) {
        if (key is int) {
          final ms = box.get(key) ?? 0;
          if (ms > 0) actualPlayDurations[key] = ms;
        }
      }
    }

    // --- Process Top Songs & Actual Listening Time ---
    final List<TrackStat> songStats = [];
    int sumPlays = 0;
    int totalMsListened = 0;

    playCounts.forEach((trackId, count) {
      final track = trackMap[trackId];
      if (track != null) {
        sumPlays += count;

        // Use exact actual recorded listen duration if available, else estimate from track.duration * count
        final recordedMs = actualPlayDurations[trackId];
        totalMsListened += recordedMs ?? (track.duration * count);

        final ts = historyTimestamps[trackId];
        songStats.add(
          TrackStat(
            track: track,
            playCount: count,
            lastPlayed: ts != null
                ? DateTime.fromMillisecondsSinceEpoch(ts)
                : null,
          ),
        );
      }
    });

    songStats.sort((a, b) => b.playCount.compareTo(a.playCount));
    _topSongs = songStats;
    _totalPlayCount = sumPlays;
    _totalListeningTime = Duration(milliseconds: totalMsListened);

    // --- Process Top Artists ---
    final Map<String, int> artistPlays = {};
    final Map<String, Set<int>> artistTrackIds = {};

    for (final stat in songStats) {
      final artist = stat.track.artist.trim();
      if (artist.isEmpty || artist == '<unknown>') continue;

      artistPlays[artist] = (artistPlays[artist] ?? 0) + stat.playCount;
      artistTrackIds.putIfAbsent(artist, () => {}).add(stat.track.id);
    }

    final List<ArtistStat> artistStats = artistPlays.entries.map((e) {
      return ArtistStat(
        artistName: e.key,
        totalPlayCount: e.value,
        trackCount: artistTrackIds[e.key]?.length ?? 0,
      );
    }).toList();

    artistStats.sort((a, b) => b.totalPlayCount.compareTo(a.totalPlayCount));
    _topArtists = artistStats;
    _uniqueArtistsCount = artistStats.length;

    // --- Process History ---
    final List<HistoryStat> historyList = [];
    historyTimestamps.forEach((trackId, ts) {
      final track = trackMap[trackId];
      if (track != null) {
        historyList.add(
          HistoryStat(
            track: track,
            lastPlayed: DateTime.fromMillisecondsSinceEpoch(ts),
          ),
        );
      }
    });

    historyList.sort((a, b) => b.lastPlayed.compareTo(a.lastPlayed));
    _playbackHistory = historyList;

    notifyListeners();
  }

  final Map<int, Color> _artistColorCache = {};
  final Set<int> _extractingTrackIds = {};

  List<Color> getDistinctArtistColors(
    List<ArtistStat> top5Artists,
    ColorScheme colorScheme,
  ) {
    final List<Color?> rawColors = [];
    for (int i = 0; i < top5Artists.length; i++) {
      final trackId = getFirstTrackIdForArtist(top5Artists[i].artistName);
      if (trackId != null && _artistColorCache.containsKey(trackId)) {
        rawColors.add(_artistColorCache[trackId]);
      } else if (trackId != null && Hive.isBoxOpen(HiveKeys.colorCacheBox)) {
        final cachedInt = Hive.box<int>(HiveKeys.colorCacheBox).get(trackId);
        if (cachedInt != null) {
          final c = Color(cachedInt);
          _artistColorCache[trackId] = c;
          rawColors.add(c);
        } else {
          _extractColorForTrack(trackId);
          rawColors.add(null);
        }
      } else {
        rawColors.add(null);
      }
    }

    return generateDistinctColors(rawColors, colorScheme);
  }

  static List<Color> _buildNixPalette(ColorScheme colorScheme) {
    final primaryHsv = HSVColor.fromColor(colorScheme.primary);
    final isDark = colorScheme.brightness == Brightness.dark;

    final baseSat = math.max(primaryHsv.saturation, isDark ? 0.65 : 0.55);
    final baseVal = math.max(primaryHsv.value, isDark ? 0.85 : 0.70);

    return [
      colorScheme.primary,
      if (colorScheme.tertiary != colorScheme.primary &&
          colorScheme.tertiary != colorScheme.secondary)
        colorScheme.tertiary
      else
        primaryHsv
            .withHue((primaryHsv.hue + 72.0) % 360.0)
            .withSaturation(baseSat)
            .withValue(baseVal)
            .toColor(),
      primaryHsv
          .withHue((primaryHsv.hue + 144.0) % 360.0)
          .withSaturation(baseSat)
          .withValue(baseVal)
          .toColor(),
      if (colorScheme.secondary != colorScheme.primary)
        colorScheme.secondary
      else
        primaryHsv
            .withHue((primaryHsv.hue + 216.0) % 360.0)
            .withSaturation(baseSat)
            .withValue(baseVal)
            .toColor(),
      primaryHsv
          .withHue((primaryHsv.hue + 288.0) % 360.0)
          .withSaturation(baseSat)
          .withValue(baseVal)
          .toColor(),
    ];
  }

  static List<Color> generateDistinctColors(
    List<Color?> rawColors,
    ColorScheme colorScheme,
  ) {
    final count = rawColors.length;
    if (count == 0) return [];

    final nixPalette = _buildNixPalette(colorScheme);
    final List<Color> result = [];

    for (int i = 0; i < count; i++) {
      final raw = rawColors[i];
      Color choice;

      if (raw != null && _isVibrantAndDistinct(raw, result)) {
        choice = raw;
      } else {
        choice = nixPalette[i % nixPalette.length];
        int attempts = 0;
        while (!_isDistinct(choice, result) && attempts < nixPalette.length) {
          final hsv = HSVColor.fromColor(choice);
          choice = hsv.withHue((hsv.hue + 72.0) % 360.0).toColor();
          attempts++;
        }
      }
      result.add(choice);
    }

    return result;
  }

  static bool _isVibrantAndDistinct(Color color, List<Color> existing) {
    final hsv = HSVColor.fromColor(color);
    if (hsv.saturation < 0.22 || hsv.value < 0.22) return false;
    return _isDistinct(color, existing);
  }

  static bool _isDistinct(Color candidate, List<Color> existing) {
    final candHsv = HSVColor.fromColor(candidate);
    for (final c in existing) {
      final cHsv = HSVColor.fromColor(c);
      final hueDiff = (candHsv.hue - cHsv.hue).abs();
      final minHueDiff = (hueDiff > 180.0) ? (360.0 - hueDiff) : hueDiff;
      if (minHueDiff < 35.0 &&
          (candHsv.saturation - cHsv.saturation).abs() < 0.35) {
        return false;
      }
    }
    return true;
  }

  Color getArtistColor(int trackId, int index, ColorScheme colorScheme) {
    if (_artistColorCache.containsKey(trackId)) {
      return _artistColorCache[trackId]!;
    }

    if (Hive.isBoxOpen(HiveKeys.colorCacheBox)) {
      final cache = Hive.box<int>(HiveKeys.colorCacheBox);
      final cachedInt = cache.get(trackId);
      if (cachedInt != null) {
        final color = Color(cachedInt);
        _artistColorCache[trackId] = color;
        return color;
      }
    }

    _extractColorForTrack(trackId);
    return getFallbackPaletteColor(index, colorScheme);
  }

  Color getFallbackPaletteColor(int index, ColorScheme colorScheme) {
    final palette = _buildNixPalette(colorScheme);
    return palette[index % palette.length];
  }

  Future<void> _extractColorForTrack(int trackId) async {
    if (_extractingTrackIds.contains(trackId)) return;
    _extractingTrackIds.add(trackId);

    try {
      final isTest = Platform.environment.containsKey('FLUTTER_TEST');
      if (isTest) return;

      final isMobile = !kIsWeb && (Platform.isAndroid || Platform.isIOS);
      if (!isMobile) return;

      final audioQuery = OnAudioQuery();
      final bytes = await audioQuery.queryArtwork(
        trackId,
        ArtworkType.AUDIO,
        size: 100,
      );

      if (bytes != null && bytes.isNotEmpty) {
        final scheme = await ColorScheme.fromImageProvider(
          provider: MemoryImage(bytes),
        );
        final extractedColor = scheme.primary;
        _artistColorCache[trackId] = extractedColor;

        if (Hive.isBoxOpen(HiveKeys.colorCacheBox)) {
          await Hive.box<int>(
            HiveKeys.colorCacheBox,
          ).put(trackId, extractedColor.toARGB32());
        }
        notifyListeners();
      }
    } catch (_) {
      // Ignore extraction errors gracefully
    } finally {
      _extractingTrackIds.remove(trackId);
    }
  }

  int? getFirstTrackIdForArtist(String artistName) {
    final tracks = _musicProvider?.tracks;
    if (tracks == null) return null;
    for (final t in tracks) {
      if (t.artist.trim().toLowerCase() == artistName.trim().toLowerCase()) {
        return t.id;
      }
    }
    return null;
  }

  void openArtistDetails(BuildContext context, String artistName) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ArtistTracksPage(artistName: artistName),
      ),
    );
  }

  void playTrack(
    BuildContext context,
    Track track, [
    List<Track>? playlistContext,
  ]) {
    final player = context.read<CurrentMusicProvider>();
    final playlist = playlistContext != null && playlistContext.isNotEmpty
        ? Playlist(
            id: 'stats_playlist',
            name: 'Listening Stats',
            tracks: playlistContext,
            createdAt: DateTime.now(),
          )
        : null;
    player.playTrack(track, playlist: playlist);
  }

  static String formatDuration(Duration duration) {
    final hours = duration.inHours;
    final minutes = duration.inMinutes.remainder(60);

    if (hours > 0) {
      return '${hours}h ${minutes}m';
    } else if (minutes > 0) {
      return '${minutes}m';
    } else if (duration.inSeconds > 0) {
      return '${duration.inSeconds}s';
    } else {
      return '0m';
    }
  }

  static String formatRelativeTime(DateTime time) {
    final now = DateTime.now();
    final diff = now.difference(time);

    if (diff.inSeconds < 60) {
      return 'Just now';
    } else if (diff.inMinutes < 60) {
      return '${diff.inMinutes}m ago';
    } else if (diff.inHours < 24) {
      return '${diff.inHours}h ago';
    } else if (diff.inDays == 1) {
      return 'Yesterday';
    } else if (diff.inDays < 7) {
      return '${diff.inDays}d ago';
    } else {
      return '${time.day}/${time.month}/${time.year}';
    }
  }

  static String formatDateAdded(int dateAdded) {
    if (dateAdded <= 0) return 'Unknown';
    // If in seconds (< 100000000000), convert to ms
    final ms = dateAdded < 100000000000 ? dateAdded * 1000 : dateAdded;
    final dt = DateTime.fromMillisecondsSinceEpoch(ms);
    return '${dt.day}/${dt.month}/${dt.year}';
  }

  @override
  void dispose() {
    _debounceTimer?.cancel();
    _trackPlayedSubscription?.cancel();
    _playCountsSubscription?.cancel();
    _playHistorySubscription?.cancel();
    _playDurationsSubscription?.cancel();
    super.dispose();
  }
}
