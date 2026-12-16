// test/e2e/e2e_test_harness.dart
//
// Shared E2E Test Harness for Nix Music Application.
// Provides isolated temporary Hive storage across all 9 boxes,
// complete provider coverage across all 8 providers, deterministic test fixtures,
// and viewport/orientation manipulation utilities for landscape verification.

import 'dart:io';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:provider/provider.dart';

import 'package:nix/core/hive_keys.dart';
import 'package:nix/models/music/track.dart';
import 'package:nix/models/music/album.dart';
import 'package:nix/models/music/artist.dart';
import 'package:nix/models/music/playlist.dart';
import 'package:nix/providers/artwork_provider.dart';
import 'package:nix/providers/current_music_provider.dart';
import 'package:nix/providers/lyrics_provider.dart';
import 'package:nix/providers/music_provider.dart';
import 'package:nix/providers/settings_provider.dart';
import 'package:nix/providers/sleep_timer_provider.dart';
import 'package:nix/providers/user_provider.dart';
import 'package:nix/providers/will_pop_provider.dart';

/// Standard viewport resolutions for responsive landscape and portrait testing.
class E2EResolutions {
  const E2EResolutions._();

  static const Size phoneLandscapeCompact = Size(640, 360); // 16:9 compact phone
  static const Size phoneLandscapeStandard = Size(844, 390); // 19.5:9 modern iPhone
  static const Size phoneLandscapeLarge = Size(915, 412); // 20:9 standard Android
  static const Size tabletLandscape = Size(1280, 800); // 16:10 10" tablet
  static const Size phoneLandscapeUltraWide = Size(960, 320); // 3:1 ultra short/wide
  static const Size phoneLandscapeMultiWindow = Size(800, 300); // 2.67:1 split screen
  static const Size breakpointPre = Size(599, 400); // Below 600px width
  static const Size breakpointPost = Size(600, 400); // At 600px width
  static const Size squareRatio = Size(600, 600); // 1:1 square aspect ratio
  static const Size phonePortrait = Size(390, 844); // Standard portrait baseline

  // Compatibility aliases
  static const Size compactPhone = phoneLandscapeCompact;
  static const Size modernIPhone = phoneLandscapeStandard;
  static const Size standardAndroid = phoneLandscapeLarge;
  static const Size tablet = tabletLandscape;
  static const Size ultraShort = phoneLandscapeUltraWide;
  static const Size multiWindow = phoneLandscapeMultiWindow;
}

typedef BoundaryResolutions = E2EResolutions;

/// Cutout, notch, and virtual keyboard inset profiles.
class InsetProfiles {
  const InsetProfiles._();

  static const FakeViewPadding zero = FakeViewPadding.zero;
  static const FakeViewPadding iPhoneLandscape = FakeViewPadding(
    left: 48,
    right: 48,
    bottom: 21,
  );
  static const FakeViewPadding iPhoneAsymmetricNotch = FakeViewPadding(
    left: 59,
    right: 0,
    bottom: 21,
  );
  static const FakeViewPadding androidPunchHole = FakeViewPadding(
    left: 36,
    right: 0,
    bottom: 24,
  );
  static const FakeViewPadding keyboardDefault = FakeViewPadding(bottom: 220);
  static const FakeViewPadding keyboardHeavy = FakeViewPadding(bottom: 260);
  static const FakeViewPadding keyboardExtreme = FakeViewPadding(bottom: 280);
}

/// Test double for [CurrentMusicProvider] that runs without platform audio channels.
class TestCurrentMusicProvider extends CurrentMusicProvider {
  Track? _customTrack;
  Playlist? _customPlaylist;
  bool _customIsPlaying = false;
  Duration _customPosition = Duration.zero;
  Duration? _customDuration;

  void setTrackForTest(
    Track? track, {
    Playlist? playlist,
    bool playing = true,
  }) {
    _customTrack = track;
    if (playlist != null) {
      _customPlaylist = playlist;
    } else if (track != null) {
      _customPlaylist = Playlist(
        id: 'test_playlist_${track.id}',
        name: 'Test Queue',
        tracks: [track],
        createdAt: DateTime.now(),
      );
    } else {
      _customPlaylist = null;
    }
    _customIsPlaying = playing;
    _customDuration =
        track != null ? Duration(milliseconds: track.duration) : null;
    notifyListeners();
  }

  @override
  Track? get currentTrack => _customTrack ?? super.currentTrack;

  @override
  Playlist? get currentPlaylist => _customPlaylist ?? super.currentPlaylist;

  @override
  bool get isPlaying =>
      _customTrack != null ? _customIsPlaying : super.isPlaying;

  @override
  bool get showMiniPlayer => currentTrack != null;

  @override
  Duration get position =>
      _customTrack != null ? _customPosition : super.position;

  @override
  Duration? get duration =>
      _customTrack != null ? _customDuration : super.duration;

  @override
  Future<void> play() async {
    _customIsPlaying = true;
    notifyListeners();
  }

  @override
  Future<void> pause() async {
    _customIsPlaying = false;
    notifyListeners();
  }

  @override
  Future<void> playTrack(Track track, {Playlist? playlist}) async {
    setTrackForTest(track, playlist: playlist, playing: true);
  }

  @override
  Future<void> playPlaylist(Playlist playlist, {int initialIndex = 0}) async {
    final track = playlist.tracks.isNotEmpty
        ? playlist.tracks[initialIndex]
        : null;
    if (track != null) {
      setTrackForTest(track, playlist: playlist, playing: true);
    }
  }

  @override
  Future<void> playNext() async {
    final playlist = currentPlaylist;
    final track = currentTrack;
    if (playlist != null && track != null) {
      final idx = playlist.tracks.indexWhere((t) => t.id == track.id);
      if (idx != -1 && idx < playlist.tracks.length - 1) {
        setTrackForTest(
          playlist.tracks[idx + 1],
          playlist: playlist,
          playing: true,
        );
        return;
      }
    }
    await super.playNext();
  }

  @override
  Future<void> playPrevious() async {
    final playlist = currentPlaylist;
    final track = currentTrack;
    if (playlist != null && track != null) {
      final idx = playlist.tracks.indexWhere((t) => t.id == track.id);
      if (idx > 0) {
        setTrackForTest(
          playlist.tracks[idx - 1],
          playlist: playlist,
          playing: true,
        );
        return;
      }
    }
    await super.playPrevious();
  }

  @override
  Future<void> seek(Duration position) async {
    _customPosition = position;
    notifyListeners();
  }
}

/// Test double for [MusicProvider] providing controllable test library fixtures.
class TestMusicProvider extends MusicProvider {
  List<Track>? _customTracks;
  List<Album>? _customAlbums;
  List<Artist>? _customArtists;
  List<Playlist>? _customPlaylists;
  Map<String, int>? _customAlbumFirstTrackId;

  void setTestLibrary({
    List<Track>? tracks,
    List<Album>? albums,
    List<Artist>? artists,
    List<Playlist>? playlists,
    Map<String, int>? albumFirstTrackId,
  }) {
    if (tracks != null) _customTracks = List.from(tracks);
    if (albums != null) _customAlbums = List.from(albums);
    if (artists != null) _customArtists = List.from(artists);
    if (playlists != null) _customPlaylists = List.from(playlists);
    if (albumFirstTrackId != null) {
      _customAlbumFirstTrackId = Map.from(albumFirstTrackId);
    }
    notifyListeners();
  }

  @override
  List<Track> get tracks => _customTracks ?? super.tracks;

  @override
  List<Album> get albums => _customAlbums ?? super.albums;

  @override
  List<Artist> get artists => _customArtists ?? super.artists;

  @override
  List<Playlist> get playlists => _customPlaylists ?? super.playlists;

  @override
  Map<String, int> get albumFirstTrackId =>
      _customAlbumFirstTrackId ?? super.albumFirstTrackId;

  @override
  Future<void> createPlaylist(
    String name,
    List<Track> tracks, {
    int? icon,
    int? color,
  }) async {
    _customPlaylists ??= List.from(super.playlists);
    final playlist = Playlist(
      id: 'pl_${DateTime.now().millisecondsSinceEpoch}',
      name: name,
      tracks: List.from(tracks),
      createdAt: DateTime.now(),
    );
    _customPlaylists!.add(playlist);
    notifyListeners();
  }

  @override
  Future<void> renamePlaylist(
    String playlistId,
    String newName, {
    int? icon,
    int? color,
  }) async {
    _customPlaylists ??= List.from(super.playlists);
    final idx = _customPlaylists!.indexWhere((p) => p.id == playlistId);
    if (idx != -1) {
      _customPlaylists![idx] = _customPlaylists![idx].copyWith(name: newName);
      notifyListeners();
    }
  }

  @override
  Future<void> reorderPlaylistTracks(
    String playlistId,
    int oldIndex,
    int newIndex,
  ) async {
    _customPlaylists ??= List.from(super.playlists);
    final playlist = _customPlaylists!.firstWhere((p) => p.id == playlistId);
    if (oldIndex < newIndex) newIndex -= 1;
    final track = playlist.tracks.removeAt(oldIndex);
    playlist.tracks.insert(newIndex, track);
    notifyListeners();
  }

  @override
  List<Track> searchTracks(String query) {
    if (query.isEmpty) return tracks;
    final q = query.toLowerCase();
    return tracks
        .where(
          (t) =>
              t.title.toLowerCase().contains(q) ||
              t.artist.toLowerCase().contains(q) ||
              t.album.toLowerCase().contains(q),
        )
        .toList();
  }

  @override
  List<Album> searchAlbums(String query) {
    if (query.isEmpty) return albums;
    final q = query.toLowerCase();
    return albums
        .where(
          (a) =>
              a.title.toLowerCase().contains(q) ||
              a.artist.toLowerCase().contains(q),
        )
        .toList();
  }

  @override
  List<Artist> searchArtists(String query) {
    if (query.isEmpty) return artists;
    final q = query.toLowerCase();
    return artists.where((a) => a.name.toLowerCase().contains(q)).toList();
  }

  @override
  List<Track> getTracksByAlbum(String albumTitle) {
    return tracks.where((t) => t.album == albumTitle).toList();
  }

  @override
  List<Track> getTracksByArtist(String artistName) {
    return tracks.where((t) => t.artist == artistName).toList();
  }

  @override
  List<Album> getAlbumsByArtist(String artistName) {
    return albums.where((a) => a.artist == artistName).toList();
  }

  @override
  Future<void> scanDevice({List<String>? customFolders}) async {}
}

/// Encapsulates the initialized test context with isolated storage and providers.
class E2ETestContext {
  final Directory tempDir;
  final SettingsProvider settingsProvider;
  final TestCurrentMusicProvider currentMusicProvider;
  final TestMusicProvider musicProvider;
  final UserProvider userProvider;
  final SleepTimerProvider sleepTimerProvider;
  final ArtworkProvider artworkProvider;
  final LyricsProvider lyricsProvider;
  final WillPopProvider willPopProvider;

  const E2ETestContext({
    required this.tempDir,
    required this.settingsProvider,
    required this.currentMusicProvider,
    required this.musicProvider,
    required this.userProvider,
    required this.sleepTimerProvider,
    required this.artworkProvider,
    required this.lyricsProvider,
    required this.willPopProvider,
  });
}

/// Initializes hermetic Hive storage with all 9 boxes and all 8 application providers.
Future<E2ETestContext> setUpE2ETest({
  bool completedOnboarding = true,
  List<Track>? initialTracks,
  List<Album>? initialAlbums,
  List<Artist>? initialArtists,
  List<Playlist>? initialPlaylists,
  Map<String, int>? initialAlbumFirstTrackId,
}) async {
  final tempDir = Directory.systemTemp.createTempSync('nix_e2e_');
  Hive.init(tempDir.path);

  // Open all 9 boxes required across the Nix application
  await Future.wait([
    Hive.openBox(HiveKeys.settingsBox),
    Hive.openBox<int>(HiveKeys.colorCacheBox),
    Hive.openBox(HiveKeys.lyricsBox),
    Hive.openBox<int>(HiveKeys.trackPositionsBox),
    Hive.openBox<int>(HiveKeys.favoritesBox),
    Hive.openBox<String>(HiveKeys.playlistsBox),
    Hive.openBox<int>(HiveKeys.playHistoryBox),
    Hive.openBox<int>(HiveKeys.playCountsBox),
    Hive.openBox<int>(HiveKeys.playDurationsBox),
  ]);

  // Seed onboarding state
  await Hive.box(
    HiveKeys.settingsBox,
  ).put(HiveKeys.onboarding, completedOnboarding);

  final settings = SettingsProvider();
  final currentMusic = TestCurrentMusicProvider();
  currentMusic.updateSettings(settings);

  final music = TestMusicProvider();
  music.setTestLibrary(
    tracks: initialTracks,
    albums: initialAlbums,
    artists: initialArtists,
    playlists: initialPlaylists,
    albumFirstTrackId: initialAlbumFirstTrackId,
  );

  final lyrics = LyricsProvider()..update(settings, currentMusic);
  final user = UserProvider();
  final sleepTimer = SleepTimerProvider();
  final artwork = ArtworkProvider();
  final willPop = WillPopProvider();

  return E2ETestContext(
    tempDir: tempDir,
    settingsProvider: settings,
    currentMusicProvider: currentMusic,
    musicProvider: music,
    userProvider: user,
    sleepTimerProvider: sleepTimer,
    artworkProvider: artwork,
    lyricsProvider: lyrics,
    willPopProvider: willPop,
  );
}

/// Closes all Hive boxes and purges temporary test directory.
Future<void> tearDownE2ETest(E2ETestContext context) async {
  await Hive.close();
  if (context.tempDir.existsSync()) {
    context.tempDir.deleteSync(recursive: true);
  }
}

/// Wraps a child widget with all 8 application providers and MaterialApp.
Widget wrapWithE2EProviders(
  Widget child,
  E2ETestContext ctx, {
  ThemeMode themeMode = ThemeMode.system,
}) {
  return MultiProvider(
    providers: [
      ChangeNotifierProvider<SettingsProvider>.value(
        value: ctx.settingsProvider,
      ),
      ChangeNotifierProvider<CurrentMusicProvider>.value(
        value: ctx.currentMusicProvider,
      ),
      ChangeNotifierProvider<MusicProvider>.value(value: ctx.musicProvider),
      ChangeNotifierProvider<LyricsProvider>.value(value: ctx.lyricsProvider),
      ChangeNotifierProvider<UserProvider>.value(value: ctx.userProvider),
      ChangeNotifierProvider<SleepTimerProvider>.value(
        value: ctx.sleepTimerProvider,
      ),
      ChangeNotifierProvider<ArtworkProvider>.value(value: ctx.artworkProvider),
      ChangeNotifierProvider<WillPopProvider>.value(
        value: ctx.willPopProvider,
      ),
    ],
    child: MaterialApp(
      debugShowCheckedModeBanner: false,
      themeMode: themeMode,
      theme: ThemeData.light(useMaterial3: true).copyWith(
        splashFactory: InkRipple.splashFactory,
      ),
      darkTheme: ThemeData.dark(useMaterial3: true).copyWith(
        splashFactory: InkRipple.splashFactory,
      ),
      builder: (context, child) {
        if (child == null) return const SizedBox.shrink();
        // TODO: Remove MaterialUiCompatibilityBridge once legacy UI
        // dependencies migrate to material_ui.
        // ignore: deprecated_member_use
        return MaterialUiCompatibilityBridge(child: child);
      },
      home: child,
    ),
  );
}

/// Deterministic test data fixtures.
class E2EFixtures {
  const E2EFixtures._();

  static Track createTrack({
    int id = 1,
    String title = 'Test Track',
    String artist = 'Test Artist',
    String album = 'Test Album',
    String uri = '/mock/music/track1.mp3',
    int duration = 215000,
    int size = 5242880,
    int dateAdded = 1600000000,
  }) {
    return Track(
      id: id,
      title: title,
      artist: artist,
      album: album,
      uri: uri,
      duration: duration,
      size: size,
      dateAdded: dateAdded,
    );
  }

  static List<Track> createTrackList(int count, {String prefix = 'Track'}) {
    return List.generate(
      count,
      (i) => createTrack(
        id: i + 1,
        title: '$prefix ${i + 1}',
        artist: 'Artist ${(i % 3) + 1}',
        album: 'Album ${(i % 2) + 1}',
        duration: 180000 + (i * 15000),
      ),
    );
  }

  static Album createAlbum({
    int id = 1,
    String title = 'Test Album',
    String artist = 'Test Artist',
    int numOfSongs = 8,
  }) {
    return Album(
      id: id,
      title: title,
      artist: artist,
      numOfSongs: numOfSongs,
    );
  }

  static List<Album> createAlbumList(int count) {
    return List.generate(
      count,
      (i) => createAlbum(
        id: i + 1,
        title: 'Album ${i + 1}',
        artist: 'Artist ${(i % 3) + 1}',
        numOfSongs: 5 + i,
      ),
    );
  }

  static Artist createArtist({
    int id = 1,
    String name = 'Test Artist',
    int numberOfAlbums = 2,
    int numberOfTracks = 10,
  }) {
    return Artist(
      id: id,
      name: name,
      numberOfAlbums: numberOfAlbums,
      numberOfTracks: numberOfTracks,
    );
  }

  static List<Artist> createArtistList(int count) {
    return List.generate(
      count,
      (i) => createArtist(
        id: i + 1,
        name: 'Artist ${i + 1}',
        numberOfAlbums: 1 + (i % 3),
        numberOfTracks: 4 + (i * 2),
      ),
    );
  }

  static Playlist createPlaylist({
    String id = 'playlist_test_1',
    String name = 'Test Playlist',
    List<Track>? tracks,
  }) {
    return Playlist(
      id: id,
      name: name,
      tracks: tracks ?? createTrackList(4),
      createdAt: DateTime.now(),
    );
  }
}

/// Viewport and Orientation assertion & manipulation helpers.
extension E2ETesterExtensions on WidgetTester {
  /// Sets landscape dimensions and registers automatic reset tearDown.
  void setLandscape([
    Size size = E2EResolutions.phoneLandscapeStandard,
    FakeViewPadding? padding,
    FakeViewPadding? insets,
  ]) {
    view.physicalSize = size;
    view.devicePixelRatio = 1.0;
    if (padding != null) view.viewPadding = padding;
    if (insets != null) view.viewInsets = insets;
    addTearDown(() {
      view.resetPhysicalSize();
      view.resetDevicePixelRatio();
      view.resetViewPadding();
      view.resetViewInsets();
    });
  }

  /// Sets portrait dimensions and registers automatic reset tearDown.
  void setPortrait([
    Size size = E2EResolutions.phonePortrait,
    FakeViewPadding? padding,
    FakeViewPadding? insets,
  ]) {
    view.physicalSize = size;
    view.devicePixelRatio = 1.0;
    if (padding != null) view.viewPadding = padding;
    if (insets != null) view.viewInsets = insets;
    addTearDown(() {
      view.resetPhysicalSize();
      view.resetDevicePixelRatio();
      view.resetViewPadding();
      view.resetViewInsets();
    });
  }

  /// Sets arbitrary viewport with optional insets and padding.
  void setViewport(
    Size size, {
    FakeViewPadding? padding,
    FakeViewPadding? insets,
  }) {
    view.physicalSize = size;
    view.devicePixelRatio = 1.0;
    if (padding != null) view.viewPadding = padding;
    if (insets != null) view.viewInsets = insets;
    addTearDown(() {
      view.resetPhysicalSize();
      view.resetDevicePixelRatio();
      view.resetViewPadding();
      view.resetViewInsets();
    });
  }

  /// Rotates the device to landscape and settles all layout animation frames.
  Future<void> rotateToLandscape([
    Size size = E2EResolutions.phoneLandscapeStandard,
  ]) async {
    view.physicalSize = size;
    await pump();
    await pumpAndSettle();
  }

  /// Rotates the device to portrait and settles all layout animation frames.
  Future<void> rotateToPortrait([
    Size size = E2EResolutions.phonePortrait,
  ]) async {
    view.physicalSize = size;
    await pump();
    await pumpAndSettle();
  }

  /// Simulates virtual software keyboard popping up with bottom view insets.
  Future<void> setKeyboardInset(double bottomInset) async {
    view.viewInsets = FakeViewPadding(bottom: bottomInset);
    await pump();
    await pumpAndSettle();
  }

  /// Pumps a bounded sequence of frames to drive a route transition
  /// (e.g. pushReplacement) to completion without stalling on background tickers.
  Future<void> pumpRouteTransition({
    int frames = 15,
    Duration step = const Duration(milliseconds: 20),
  }) async {
    await pump();
    for (int i = 0; i < frames; i++) {
      await pump(step);
    }
  }

  /// Asserts that no RenderFlex overflow exception or unhandled error occurred.
  void expectNoOverflow() {
    final exception = takeException();
    expect(
      exception,
      isNull,
      reason: 'Expected no layout exception, but encountered: $exception',
    );
  }

  void assertNoOverflow() => expectNoOverflow();
}
