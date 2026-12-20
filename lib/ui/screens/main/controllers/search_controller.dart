import 'package:material_ui/material_ui.dart';
import 'package:nix/models/music/track.dart';
import 'package:nix/models/music/artist.dart';
import 'package:nix/models/music/album.dart';
import 'package:nix/models/music/playlist.dart';
import 'package:nix/providers/music_provider.dart';
import 'package:nix/providers/settings_provider.dart';

enum SearchFilter { tracks, artists, playlists, albums }

/// Controller managing search state, filtering, and query execution for SearchPage.
class SearchPageController with ChangeNotifier {
  final TextEditingController searchInputController = TextEditingController();
  SearchFilter _selectedFilter = SearchFilter.tracks;

  List<Track> _searchResults = [];
  List<Artist> _searchArtists = [];
  List<Playlist> _searchPlaylists = [];
  List<Album> _searchAlbums = [];

  String _activeQuery = '';
  MusicProvider? _activeMusic;
  int? _lastLibrarySig;
  final Set<SearchFilter> _computedFilters = {};

  SearchFilter get selectedFilter => _selectedFilter;
  List<Track> get searchResults => _searchResults;
  List<Artist> get searchArtists => _searchArtists;
  List<Playlist> get searchPlaylists => _searchPlaylists;
  List<Album> get searchAlbums => _searchAlbums;

  bool get isCurrentFilterEmpty {
    switch (_selectedFilter) {
      case SearchFilter.tracks:
        return _searchResults.isEmpty;
      case SearchFilter.artists:
        return _searchArtists.isEmpty;
      case SearchFilter.playlists:
        return _searchPlaylists.isEmpty;
      case SearchFilter.albums:
        return _searchAlbums.isEmpty;
    }
  }

  void _computeFilter(SearchFilter filter, String query, MusicProvider music) {
    switch (filter) {
      case SearchFilter.tracks:
        _searchResults = music.searchTracks(query);
      case SearchFilter.artists:
        _searchArtists = music.searchArtists(query);
      case SearchFilter.playlists:
        final lowerQuery = query.toLowerCase();
        _searchPlaylists = music.playlists
            .where((p) => p.name.toLowerCase().contains(lowerQuery))
            .toList();
      case SearchFilter.albums:
        _searchAlbums = music.searchAlbums(query);
    }
    _computedFilters.add(filter);
  }

  void setFilter(SearchFilter filter) {
    if (_selectedFilter == filter) return;
    _selectedFilter = filter;
    if (_activeQuery.isNotEmpty &&
        _activeMusic != null &&
        !_computedFilters.contains(filter)) {
      _computeFilter(filter, _activeQuery, _activeMusic!);
    }
    notifyListeners();
  }

  void syncLibrarySignature(MusicProvider music, int signature) {
    if (_lastLibrarySig == signature) return;
    _lastLibrarySig = signature;
    if (_activeQuery.isNotEmpty) {
      _activeMusic = music;
      _computedFilters.clear();
      _computeFilter(_selectedFilter, _activeQuery, music);
    }
  }

  void onSearchChanged(String query, MusicProvider music) {
    _activeQuery = query;
    _activeMusic = music;
    _computedFilters.clear();

    if (query.isEmpty) {
      _searchResults = [];
      _searchArtists = [];
      _searchPlaylists = [];
      _searchAlbums = [];
      notifyListeners();
      return;
    }

    _computeFilter(_selectedFilter, query, music);
    notifyListeners();
  }

  void submitSearch(String query, SettingsProvider settings) {
    if (query.trim().isEmpty) return;
    settings.addSearchQuery(query.trim());
  }

  void clearSearch(MusicProvider music) {
    searchInputController.clear();
    onSearchChanged('', music);
  }

  void setQuery(String query, MusicProvider music, SettingsProvider settings) {
    searchInputController.text = query;
    searchInputController.selection = TextSelection.fromPosition(
      TextPosition(offset: query.length),
    );
    onSearchChanged(query, music);
    submitSearch(query, settings);
  }

  @override
  void dispose() {
    searchInputController.dispose();
    super.dispose();
  }
}
