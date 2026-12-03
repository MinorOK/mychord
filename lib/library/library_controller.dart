import 'dart:async';

import 'package:flutter/foundation.dart';

import '../catalog.dart';
import '../song.dart';

final _whitespace = RegExp(r'\s+', unicode: true);

String searchKey(String value) => value.toLowerCase().replaceAll(_whitespace, '');

typedef SearchOption = ({String title, String? artist, Song? song});

enum LibraryStatus { loading, ready, failed }

class LibraryController extends ChangeNotifier {
  LibraryController(this._catalog, {required VoidCallback onAuthError}) {
    _auth = _catalog.authChanges.listen((_) {
      _role = SongbookRole.viewer;
      unawaited(refresh());
    }, onError: (Object _) => onAuthError());
    unawaited(refresh());
  }

  final Catalog _catalog;
  late final StreamSubscription<void> _auth;
  int _request = 0;

  LibraryStatus _status = LibraryStatus.loading;
  SongbookRole _role = SongbookRole.viewer;
  List<Song> _songs = const [];
  Map<String, String> _artists = const {};

  LibraryStatus get status => _status;
  SongbookRole get role => _role;
  List<Song> get songs => _songs;
  Map<String, String> get artists => _artists;

  Future<void> refresh() async {
    final request = ++_request;
    _status = LibraryStatus.loading;
    notifyListeners();

    try {
      final songs = await _catalog.songs();
      if (request != _request) return;
      final role = await _catalog.role();
      if (request != _request) return;

      final names = <String, String>{};
      for (final song in songs) {
        names.putIfAbsent(searchKey(song.artist), () => song.artist.trim());
      }
      final sortedKeys = names.keys.toList()..sort();
      _artists = Map.unmodifiable({for (final key in sortedKeys) key: names[key]!});
      _songs = List.unmodifiable(songs);
      _role = role;
      _status = LibraryStatus.ready;
    } catch (_) {
      if (request != _request) return;
      _status = LibraryStatus.failed;
    }
    notifyListeners();
  }

  Song? songById(String? id) =>
      id == null ? null : _songs.where((song) => song.id == id).firstOrNull;

  List<SearchOption> suggestions(String text) {
    final query = searchKey(text);
    if (query.isEmpty) return const [];
    return [
      for (final artist in _artists.entries)
        if (artist.key.contains(query))
          (title: artist.value, artist: artist.key, song: null),
      for (final song in _songs)
        if (searchKey(song.title).contains(query) || searchKey(song.artist).contains(query))
          (title: song.title, artist: null, song: song),
    ];
  }

  @override
  void dispose() {
    // Pending requests from this controller cannot update a replaced or closed page.
    _request++;
    unawaited(_auth.cancel());
    super.dispose();
  }
}
