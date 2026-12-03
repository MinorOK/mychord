import 'package:supabase_flutter/supabase_flutter.dart';
import 'song.dart';

enum SongbookRole {
  viewer, editor, admin;

  bool get canEdit => this == editor || this == admin;
}

class Catalog {
  const Catalog(this._client);
  final SupabaseClient? _client;

  bool get demo => _client == null;
  bool get signedIn => _client?.auth.currentUser != null;

  Stream<void> get authChanges =>
      _client?.auth.onAuthStateChange.map<void>((_) {}) ??
      const Stream<void>.empty();

  Future<void> signIn() async {
    await _client!.auth.signInWithOAuth(
      OAuthProvider.google,
      redirectTo: Uri.base.resolve('.').toString(),
    );
  }

  Future<void> signOut() => _client!.auth.signOut();

  Future<void> setEditor(String email, {required bool enabled}) async {
    try {
      await _client!.rpc('set_songbook_editor', params: {
        'member_email': email,
        'enabled': enabled,
      });
    } on PostgrestException catch (e) {
      if (e.code == 'P0002') throw const MemberNotFound();
      rethrow;
    }
  }

  Future<List<Song>> songs() async {
    if (demo) return sampleSongs;
    const size = 100;
    final result = <Song>[];
    for (var offset = 0; ; offset += size) {
      final rows = await _client!.from('songs').select().order('title')
          .order('id').range(offset, offset + size - 1);
      result.addAll(rows.map(Song.fromJson));
      if (rows.length < size) return result;
    }
  }

  Future<SongbookRole> role() async {
    if (!signedIn) return SongbookRole.viewer;
    final value = await _client!.rpc('songbook_role');
    return switch (value) {
      'admin' => SongbookRole.admin,
      'editor' => SongbookRole.editor,
      _ => SongbookRole.viewer,
    };
  }

  Future<Song> save(String id, Song? previous, String title, String artist, String key, String chart) async {
    final values = {'title': title, 'artist': artist, 'original_key': key, 'chart': chart};
    final table = _client!.from('songs');
    if (previous == null) {
      try {
        return Song.fromJson(await table.insert({'id': id, ...values}).select().single());
      } on PostgrestException catch (e) {
        if (e.code != '23505') rethrow;
        // A retry can arrive after the original insert succeeded.
        final row = await table.select().eq('id', id).single();
        if (values.entries.any((entry) => row[entry.key] != entry.value)) {
          throw const SaveConflict();
        }
        return Song.fromJson(row);
      }
    }
    final row = await table.update(values).eq('id', previous.id)
        .eq('revision', previous.revision).select().maybeSingle();
    if (row == null) throw const SaveConflict();
    return Song.fromJson(row);
  }
}

class SaveConflict implements Exception {
  const SaveConflict();
}

class MemberNotFound implements Exception {
  const MemberNotFound();
}
