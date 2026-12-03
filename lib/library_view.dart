import 'package:material_ui/material_ui.dart';
import 'library/library_controller.dart';
import 'song.dart';

class LibraryView extends StatelessWidget {
  const LibraryView({
    super.key,
    required this.songs,
    required this.artists,
    required this.artist,
    required this.onArtist,
    required this.onSong,
    this.onAdd,
  });

  final List<Song> songs;
  final Map<String, String> artists;
  final String? artist;
  final ValueChanged<String> onArtist;
  final ValueChanged<Song> onSong;
  final VoidCallback? onAdd;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final artistPage = artist != null;
    final visibleSongs = artistPage
        ? songs.where((song) => searchKey(song.artist) == artist).toList()
        : songs;

    return Center(child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 1000),
      child: CustomScrollView(
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 24, 20, 16),
            sliver: SliverToBoxAdapter(child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  Expanded(child: Text(
                    artistPage ? artists[artist] ?? 'ศิลปิน' : 'เพลงทั้งหมด',
                    style: theme.textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.bold),
                  )),
                  if (onAdd != null) FilledButton.icon(
                    onPressed: onAdd, icon: const Icon(Icons.add), label: const Text('เพิ่มเพลง'),
                  ),
                ]),
                if (!artistPage && artists.isNotEmpty) ...[
                  const SizedBox(height: 20),
                  Text('ศิลปิน', style: theme.textTheme.titleMedium),
                  const SizedBox(height: 8),
                  Wrap(spacing: 8, runSpacing: 4, children: [
                    for (final entry in artists.entries)
                      ActionChip(
                        avatar: const Icon(Icons.person_outline, size: 18),
                        label: Text(entry.value, overflow: TextOverflow.ellipsis),
                        onPressed: () => onArtist(entry.key),
                      ),
                  ]),
                  const SizedBox(height: 20),
                ],
                Text(
                  visibleSongs.isEmpty ? 'ยังไม่มีเพลงในหน้านี้' : '${visibleSongs.length} เพลง',
                  style: theme.textTheme.titleSmall?.copyWith(color: colors.onSurfaceVariant),
                ),
              ],
            )),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
            sliver: SliverList.builder(
              itemCount: visibleSongs.length,
              itemBuilder: (context, index) {
                final song = visibleSongs[index];
                return Card(
                  elevation: 0,
                  color: colors.surfaceContainerLow,
                  margin: const EdgeInsets.only(bottom: 8),
                  child: ListTile(
                    leading: Icon(Icons.graphic_eq, color: colors.primary),
                    title: Text(song.title),
                    subtitle: artistPage ? null : Align(
                      alignment: Alignment.centerLeft,
                      child: TextButton(
                        onPressed: () => onArtist(searchKey(song.artist)),
                        style: TextButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 4)),
                        child: Text(song.artist),
                      ),
                    ),
                    trailing: Text(song.key, style: TextStyle(color: colors.onSurfaceVariant)),
                    onTap: () => onSong(song),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    ));
  }
}
