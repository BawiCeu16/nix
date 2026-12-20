import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:nix/models/music/album.dart';
import 'package:nix/models/music/track.dart';
import 'package:nix/models/music/playlist.dart';
import 'package:nix/providers/current_music_provider.dart';
import 'package:nix/ui/screens/music/albums_page.dart';

enum AlbumSort { name, artist, trackCount }

class AlbumsPageController extends ChangeNotifier {
  AlbumSort _sort = AlbumSort.name;
  AlbumSort get sort => _sort;

  bool _isAscending = true;
  bool get isAscending => _isAscending;

  List<Album>? _lastSource;
  AlbumSort? _lastSort;
  bool? _lastAscending;
  List<Album> _cachedSorted = const [];

  void setSort(AlbumSort newSort) {
    if (_sort != newSort) {
      _sort = newSort;
      notifyListeners();
    }
  }

  void toggleOrder() {
    _isAscending = !_isAscending;
    notifyListeners();
  }

  List<Album> getSortedAlbums(List<Album> albums) {
    if (identical(albums, _lastSource) &&
        _sort == _lastSort &&
        _isAscending == _lastAscending) {
      return _cachedSorted;
    }

    final list = List<Album>.from(albums);
    switch (_sort) {
      case AlbumSort.name:
        list.sort((a, b) => a.title.compareTo(b.title));
        break;
      case AlbumSort.artist:
        list.sort((a, b) => a.artist.compareTo(b.artist));
        break;
      case AlbumSort.trackCount:
        list.sort((a, b) => b.numOfSongs.compareTo(a.numOfSongs));
        break;
    }

    _lastSource = albums;
    _lastSort = _sort;
    _lastAscending = _isAscending;
    return _cachedSorted = _isAscending ? list : list.reversed.toList();
  }

  void openAlbumDetails(
    BuildContext context,
    String albumTitle,
    String albumArtist,
  ) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) =>
            AlbumTracksPage(albumTitle: albumTitle, albumArtist: albumArtist),
      ),
    );
  }

  void playAlbumTrack(
    BuildContext context,
    Track track,
    List<Track> albumTracks,
    String albumTitle,
  ) {
    final audio = context.read<CurrentMusicProvider>();
    final pl = Playlist(
      id: 'album_$albumTitle',
      name: albumTitle,
      tracks: albumTracks,
      createdAt: DateTime.now(),
    );
    audio.playTrack(track, playlist: pl);
  }

  void shuffleAlbum(
    BuildContext context,
    List<Track> albumTracks,
    String albumTitle,
  ) {
    if (albumTracks.isEmpty) return;
    final audio = context.read<CurrentMusicProvider>();
    final pl = Playlist(
      id: 'album_$albumTitle',
      name: albumTitle,
      tracks: albumTracks,
      createdAt: DateTime.now(),
    );
    final shuffled = List<Track>.from(albumTracks)..shuffle();
    if (!audio.isShuffleEnabled) audio.toggleShuffle();
    audio.playTrack(shuffled.first, playlist: pl);
  }
}
