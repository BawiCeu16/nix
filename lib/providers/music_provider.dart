import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:hive/hive.dart';
import 'package:nix/models/music/track.dart';
import 'package:nix/models/music/album.dart';
import 'package:nix/models/music/artist.dart';
import 'package:nix/models/music/playlist.dart';
import 'package:nix/core/hive_keys.dart';
import 'package:nix/providers/current_music_provider.dart';
import 'package:nix/services/media_library_service.dart';
import 'package:nix/services/playlist_repository.dart';

/// Reactive provider managing device audio tracks, albums, artists, user playlists, and caches.
class MusicProvider extends ChangeNotifier {
  final MediaLibraryService _libraryService = MediaLibraryService();
  final PlaylistRepository _playlistRepo = PlaylistRepository();

  List<Track> _tracks = [];
  List<Album> _albums = [];
  List<Artist> _artists = [];
  Map<String, int> _albumFirstTrackId = {};
  final List<Playlist> _playlists = [];

  // Indexed lookups lazily synchronized against current tracks/albums references
  // (works seamlessly for subclasses such as TestMusicProvider that override getters).
  List<Track>? _indexedTracksRef;
  List<Album>? _indexedAlbumsRef;
  Map<int, Track> _trackById = {};
  Map<String, List<Track>> _tracksByAlbum = {};
  Map<String, List<Track>> _tracksByArtist = {};
  Map<String, int> _artistFirstTrackId = {};
  Map<String, int> _artistFirstTrackIdLower = {};
  Map<String, List<Album>> _albumsByArtist = {};

  bool _isLoading = false;
  final bool _hasScanned = false;
  String? _error;
  DateTime? _lastScanned;

  Playlist? _recentlyPlayedCache;
  Playlist? _topPlayedCache;
  Playlist? _favoritesCache;
  StreamSubscription<Track>? _playbackSubscription;
  StreamSubscription<BoxEvent>? _favoritesSubscription;
  bool _isUpdatingFavorite = false;
  CurrentMusicProvider? _currentMusic;

  void _ensureTrackIndices() {
    final currentTracks = tracks;
    if (identical(_indexedTracksRef, currentTracks)) return;
    _indexedTracksRef = currentTracks;
    final byId = <int, Track>{};
    final byAlbum = <String, List<Track>>{};
    final byArtist = <String, List<Track>>{};
    final firstByArtist = <String, int>{};
    final firstByArtistLower = <String, int>{};

    for (final track in currentTracks) {
      byId[track.id] = track;
      byAlbum.putIfAbsent(track.album, () => []).add(track);
      byArtist.putIfAbsent(track.artist, () => []).add(track);
      firstByArtist.putIfAbsent(track.artist, () => track.id);
      final normalizedArtist = track.artist.trim().toLowerCase();
      if (normalizedArtist.isNotEmpty) {
        firstByArtistLower.putIfAbsent(normalizedArtist, () => track.id);
      }
    }

    _trackById = byId;
    _tracksByAlbum = byAlbum;
    _tracksByArtist = byArtist;
    _artistFirstTrackId = firstByArtist;
    _artistFirstTrackIdLower = firstByArtistLower;
  }

  void _ensureAlbumIndices() {
    final currentAlbums = albums;
    if (identical(_indexedAlbumsRef, currentAlbums)) return;
    _indexedAlbumsRef = currentAlbums;
    final byArtist = <String, List<Album>>{};
    for (final album in currentAlbums) {
      byArtist.putIfAbsent(album.artist, () => []).add(album);
    }
    _albumsByArtist = byArtist;
  }

  // Getters
  List<Track> get tracks => _tracks;
  List<Album> get albums => _albums;
  List<Artist> get artists => _artists;
  Map<String, int> get albumFirstTrackId => _albumFirstTrackId;
  List<Playlist> get playlists => _playlists;
  DateTime? get lastScanned => _lastScanned;
  bool get isLoading => _isLoading;
  bool get hasScanned => _hasScanned;
  String? get error => _error;

  /// Refreshes cached playlists (Recently Listened, Top Listened, Favorites).
  Future<void> refreshCaches() async {
    await _rebuildCaches();
    notifyListeners();
  }

  Playlist get recentlyPlayed =>
      _recentlyPlayedCache ??
      Playlist(
        id: 'recently_played',
        name: 'Recently Listened',
        tracks: [],
        createdAt: DateTime.now(),
      );

  Playlist get topPlayed =>
      _topPlayedCache ??
      Playlist(
        id: 'top_played',
        name: 'Top Listened',
        tracks: [],
        createdAt: DateTime.now(),
      );

  Playlist get favorites =>
      _favoritesCache ??
      Playlist(
        id: 'favorites',
        name: 'Favorites',
        tracks: [],
        createdAt: DateTime.now(),
      );

  Playlist _calculateRecentlyPlayed() {
    if (!Hive.isBoxOpen(HiveKeys.playHistoryBox)) {
      return Playlist(
        id: 'recently_played',
        name: 'Recently Listened',
        tracks: [],
        createdAt: DateTime.now(),
      );
    }
    _ensureTrackIndices();
    final history = Hive.box<int>(HiveKeys.playHistoryBox).toMap();
    final sortedEntries = history.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    final recentTracks = <Track>[];
    for (final entry in sortedEntries.take(50)) {
      final track = _trackById[entry.key];
      if (track != null) {
        recentTracks.add(track);
      }
    }

    return Playlist(
      id: 'recently_played',
      name: 'Recently Listened',
      tracks: recentTracks,
      createdAt: DateTime.now(),
    );
  }

  Playlist _calculateTopPlayed() {
    if (!Hive.isBoxOpen(HiveKeys.playCountsBox)) {
      return Playlist(
        id: 'top_played',
        name: 'Top Listened',
        tracks: [],
        createdAt: DateTime.now(),
      );
    }
    _ensureTrackIndices();
    final counts = Hive.box<int>(HiveKeys.playCountsBox).toMap();
    final sortedEntries = counts.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    final topTracks = <Track>[];
    for (final entry in sortedEntries.take(50)) {
      final track = _trackById[entry.key];
      if (track != null) {
        topTracks.add(track);
      }
    }

    return Playlist(
      id: 'top_played',
      name: 'Top Listened',
      tracks: topTracks,
      createdAt: DateTime.now(),
    );
  }

  Playlist _calculateFavorites() {
    if (!Hive.isBoxOpen(HiveKeys.favoritesBox)) {
      return Playlist(
        id: 'favorites',
        name: 'Favorites',
        tracks: [],
        createdAt: DateTime.now(),
      );
    }
    _ensureTrackIndices();
    final favoritesBox = Hive.box<int>(HiveKeys.favoritesBox);
    final entries = favoritesBox.toMap().entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final favoriteTracks = <Track>[];
    for (final entry in entries) {
      final track = _trackById[entry.key];
      if (track != null) {
        favoriteTracks.add(track);
      }
    }

    return Playlist(
      id: 'favorites',
      name: 'Favorites',
      tracks: favoriteTracks,
      createdAt: DateTime.now(),
    );
  }

  /// Initializes subscriptions and triggers the initial media scan.
  Future<void> init({
    List<String>? customFolders,
    CurrentMusicProvider? currentMusic,
  }) async {
    if (currentMusic != null) {
      _currentMusic = currentMusic;
      _playbackSubscription?.cancel();
      _playbackSubscription = currentMusic.onTrackPlayedStream.listen((_) {
        refreshCaches();
      });
    }
    if (Hive.isBoxOpen(HiveKeys.favoritesBox)) {
      _favoritesSubscription?.cancel();
      _favoritesSubscription = Hive.box<int>(HiveKeys.favoritesBox)
          .watch()
          .listen((_) {
            if (_isUpdatingFavorite) return;
            _favoritesCache = _calculateFavorites();
            notifyListeners();
          });
    }

    await scanDevice(customFolders: customFolders);
    if (_currentMusic != null) {
      _currentMusic!.updateLibrary(_tracks);
    }
  }

  /// Completely resets the music library by clearing Hive boxes and re-scanning.
  Future<void> resetLibrary() async {
    _isLoading = true;
    notifyListeners();

    try {
      if (Hive.isBoxOpen(HiveKeys.playHistoryBox)) {
        await Hive.box<int>(HiveKeys.playHistoryBox).clear();
      }
      if (Hive.isBoxOpen(HiveKeys.playCountsBox)) {
        await Hive.box<int>(HiveKeys.playCountsBox).clear();
      }
      if (Hive.isBoxOpen(HiveKeys.favoritesBox)) {
        await Hive.box<int>(HiveKeys.favoritesBox).clear();
      }
      await _playlistRepo.clearAll();

      _isLoading = false;
      await scanDevice();
    } catch (e) {
      debugPrint('Error resetting library: $e');
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Scans the device for valid audio files and builds the library state via [MediaLibraryService].
  Future<void> scanDevice({List<String>? customFolders}) async {
    if (_isLoading) return;

    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final parsed = await _libraryService.scanDevice(
        customFolders: customFolders,
      );

      _tracks = parsed.tracks;
      _albums = parsed.albums;
      _artists = parsed.artists;
      _albumFirstTrackId = parsed.albumFirstTrackId;
      _ensureTrackIndices();
      _ensureAlbumIndices();

      _loadPlaylists();
      await _rebuildCaches();
      _lastScanned = DateTime.now();
    } catch (e) {
      _error = 'Failed to scan device: $e';
      debugPrint('Error querying MediaStore: $e');
    }

    _isLoading = false;
    if (_currentMusic != null) {
      _currentMusic!.updateLibrary(_tracks);
    }
    notifyListeners();
  }

  Future<void> _rebuildCaches() async {
    _recentlyPlayedCache = _calculateRecentlyPlayed();
    _topPlayedCache = _calculateTopPlayed();
    _favoritesCache = _calculateFavorites();
  }

  void _loadPlaylists() {
    _playlists.clear();
    _ensureTrackIndices();
    _playlists.addAll(
      _playlistRepo.loadPlaylists(_tracks, trackById: _trackById),
    );
  }

  // Favorites management
  bool isFavorite(Track track) {
    if (!Hive.isBoxOpen(HiveKeys.favoritesBox)) return false;
    return Hive.box<int>(HiveKeys.favoritesBox).containsKey(track.id);
  }

  /// Toggles the favorite status for a [track].
  Future<void> toggleFavorite(Track track) async {
    final box = Hive.box<int>(HiveKeys.favoritesBox);

    _isUpdatingFavorite = true;
    try {
      if (box.containsKey(track.id)) {
        await box.delete(track.id);
      } else {
        await box.put(track.id, DateTime.now().millisecondsSinceEpoch);
      }
      // Allow any microtask-queued Hive watch events triggered by this edit
      // to flush under the suppression guard, then recompute/notify once.
      await Future<void>.delayed(Duration.zero);
    } finally {
      _isUpdatingFavorite = false;
    }
    _favoritesCache = _calculateFavorites();
    _currentMusic?.notifyFavoriteChanged();
    notifyListeners();
  }

  // Playlist management
  Future<void> createPlaylist(
    String name,
    List<Track> tracks, {
    int? icon,
    int? color,
  }) async {
    final playlist = Playlist(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      name: name,
      tracks: List.from(tracks),
      createdAt: DateTime.now(),
    );

    _playlists.add(playlist);
    _playlists.sort(
      (a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()),
    );
    notifyListeners();
    await _playlistRepo.savePlaylist(playlist);
  }

  Future<bool> addTrackToPlaylist(String playlistId, Track track) async {
    final playlist = _playlists.firstWhere((p) => p.id == playlistId);
    if (!playlist.tracks.contains(track)) {
      playlist.tracks.add(track);
      notifyListeners();
      await _playlistRepo.savePlaylist(playlist);
      return true;
    }
    return false;
  }

  Future<void> removeTrackFromPlaylist(String playlistId, Track track) async {
    final playlist = _playlists.firstWhere((p) => p.id == playlistId);
    playlist.tracks.remove(track);
    notifyListeners();
    await _playlistRepo.savePlaylist(playlist);
  }

  Future<void> deletePlaylist(String playlistId) async {
    _playlists.removeWhere((p) => p.id == playlistId);
    notifyListeners();
    await _playlistRepo.deletePlaylist(playlistId);
  }

  Future<void> renamePlaylist(
    String playlistId,
    String newName, {
    int? icon,
    int? color,
  }) async {
    final index = _playlists.indexWhere((p) => p.id == playlistId);
    if (index != -1) {
      _playlists[index] = _playlists[index].copyWith(name: newName);
      notifyListeners();
      await _playlistRepo.savePlaylist(_playlists[index]);
    }
  }

  Future<void> reorderPlaylistTracks(
    String playlistId,
    int oldIndex,
    int newIndex,
  ) async {
    final playlist = _playlists.firstWhere((p) => p.id == playlistId);
    if (oldIndex < newIndex) {
      newIndex -= 1;
    }
    final track = playlist.tracks.removeAt(oldIndex);
    playlist.tracks.insert(newIndex, track);
    notifyListeners();
    await _playlistRepo.savePlaylist(playlist);
  }

  // Search & filtering queries
  List<Track> searchTracks(String query) {
    if (query.isEmpty) return _tracks;
    final q = query.toLowerCase();
    return _tracks
        .where(
          (track) =>
              track.title.toLowerCase().contains(q) ||
              track.artist.toLowerCase().contains(q) ||
              track.album.toLowerCase().contains(q),
        )
        .toList();
  }

  List<Album> searchAlbums(String query) {
    if (query.isEmpty) return _albums;
    final q = query.toLowerCase();
    return _albums
        .where(
          (album) =>
              album.title.toLowerCase().contains(q) ||
              album.artist.toLowerCase().contains(q),
        )
        .toList();
  }

  List<Artist> searchArtists(String query) {
    if (query.isEmpty) return _artists;
    final q = query.toLowerCase();
    return _artists
        .where((artist) => artist.name.toLowerCase().contains(q))
        .toList();
  }

  /// Returns the [Track] with [id] in O(1) using the cached track index.
  Track? getTrackById(int id) {
    _ensureTrackIndices();
    return _trackById[id];
  }

  /// Returns the first track ID belonging to [artistName] in O(1),
  /// with a trimmed case-insensitive fallback.
  int? getFirstTrackIdForArtist(String artistName) {
    _ensureTrackIndices();
    final exact = _artistFirstTrackId[artistName];
    if (exact != null) return exact;
    final trimmed = artistName.trim().toLowerCase();
    return _artistFirstTrackIdLower[trimmed];
  }

  List<Track> getTracksByAlbum(String albumTitle) {
    _ensureTrackIndices();
    return _tracksByAlbum[albumTitle] ?? const [];
  }

  List<Track> getTracksByArtist(String artistName) {
    _ensureTrackIndices();
    return _tracksByArtist[artistName] ?? const [];
  }

  List<Album> getAlbumsByArtist(String artistName) {
    _ensureAlbumIndices();
    return _albumsByArtist[artistName] ?? const [];
  }

  @override
  void dispose() {
    _playbackSubscription?.cancel();
    _favoritesSubscription?.cancel();
    super.dispose();
  }
}
