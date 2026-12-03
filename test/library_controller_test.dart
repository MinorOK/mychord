import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:mychord/catalog.dart';
import 'package:mychord/library/library_controller.dart';
import 'package:mychord/song.dart';

class _PendingCatalog extends Catalog {
  _PendingCatalog() : super(null);

  final sessions = StreamController<void>.broadcast(sync: true);
  final songRequests = <Completer<List<Song>>>[];
  final roleRequests = <Completer<SongbookRole>>[];

  @override
  Stream<void> get authChanges => sessions.stream;

  @override
  Future<List<Song>> songs() {
    final request = Completer<List<Song>>();
    songRequests.add(request);
    return request.future;
  }

  @override
  Future<SongbookRole> role() {
    final request = Completer<SongbookRole>();
    roleRequests.add(request);
    return request.future;
  }
}

void main() {
  late _PendingCatalog catalog;
  late LibraryController library;

  setUp(() {
    catalog = _PendingCatalog();
    library = LibraryController(catalog, onAuthError: () => fail('Unexpected auth error'));
  });

  tearDown(() async {
    library.dispose();
    await catalog.sessions.close();
  });

  test('changing accounts clears edit access and ignores a late role response', () async {
    catalog.songRequests.single.complete(sampleSongs);
    await pumpEventQueue();
    catalog.roleRequests.single.complete(SongbookRole.admin);
    await pumpEventQueue();
    expect(library.role.canEdit, isTrue);

    final oldRefresh = library.refresh();
    catalog.songRequests.last.complete(sampleSongs);
    await pumpEventQueue();
    final oldRole = catalog.roleRequests.last;

    catalog.sessions.add(null);
    expect(library.role.canEdit, isFalse);
    expect(library.status, LibraryStatus.loading);
    catalog.songRequests.last.complete([sampleSongs.last]);
    await pumpEventQueue();
    catalog.roleRequests.last.complete(SongbookRole.viewer);
    await pumpEventQueue();

    oldRole.complete(SongbookRole.admin);
    await oldRefresh;
    expect(library.status, LibraryStatus.ready);
    expect(library.role, SongbookRole.viewer);
    expect(library.songs, [sampleSongs.last]);
    expect(library.suggestions('eveningwalk').single.song, sampleSongs.last);
  });

  test('retries after a failed load and rebuilds the artist list', () async {
    catalog.songRequests.single.completeError(StateError('offline'));
    await pumpEventQueue();
    expect(library.status, LibraryStatus.failed);

    final retry = library.refresh();
    const songs = [
      Song('a', 'A', 'Back Number', 'C', '[C]', 1),
      Song('b', 'B', 'back  number', 'C', '[C]', 1),
    ];
    catalog.songRequests.last.complete(songs);
    await pumpEventQueue();
    catalog.roleRequests.single.complete(SongbookRole.editor);
    await retry;
    expect(library.status, LibraryStatus.ready);
    expect(library.artists, {'backnumber': 'Back Number'});
    expect(library.suggestions(' BACK number ').map((hit) => hit.title), ['Back Number', 'A', 'B']);
  });
}
