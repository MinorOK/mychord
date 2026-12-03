import 'package:material_ui/material_ui.dart';

import '../catalog.dart';
import '../display_settings.dart';
import '../editor.dart';
import '../editor_access.dart';
import '../library_view.dart';
import '../reader.dart';
import '../song.dart';
import 'library_app_bar.dart';
import 'library_controller.dart';
import 'library_search.dart';

class LibraryPage extends StatefulWidget {
  const LibraryPage(this.catalog, this.settings, {super.key});
  final Catalog catalog;
  final DisplaySettings settings;
  @override
  State<LibraryPage> createState() => _LibraryPageState();
}

class _LibraryPageState extends State<LibraryPage> {
  late LibraryController library;
  final search = TextEditingController();
  final searchFocus = FocusNode();
  ({String? artist, String? songId}) screen = (artist: null, songId: null);

  @override
  void initState() {
    super.initState();
    library = _createController();
  }

  LibraryController _createController() => LibraryController(
    widget.catalog,
    onAuthError: () {
      if (mounted) tell('เข้าสู่ระบบไม่สำเร็จ ลองอีกครั้ง');
    },
  );

  @override
  void didUpdateWidget(LibraryPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.catalog != widget.catalog) {
      library.dispose();
      library = _createController();
    }
  }

  @override
  void dispose() {
    library.dispose();
    search.dispose();
    searchFocus.dispose();
    super.dispose();
  }

  void open({String? artist, String? songId}) {
    final previous = screen;
    final next = (artist: artist, songId: songId);
    FocusScope.of(context).unfocus();
    if (previous == next) {
      search.clear();
      return;
    }
    ModalRoute.of(context)!.addLocalHistoryEntry(LocalHistoryEntry(
      impliesAppBarDismissal: false,
      onRemove: () {
        if (!mounted) return;
        setState(() {
          screen = previous;
          search.clear();
        });
      },
    ));
    setState(() {
      screen = next;
      search.clear();
    });
  }

  void goHome() {
    FocusScope.of(context).unfocus();
    Navigator.of(context).popUntil((route) => !route.willHandlePopInternally);
    setState(() {
      screen = (artist: null, songId: null);
      search.clear();
    });
  }

  void tell(String text) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> account() async {
    final catalog = widget.catalog;
    try {
      if (catalog.signedIn) {
        await catalog.signOut();
      } else {
        await catalog.signIn();
      }
    } catch (_) {
      if (mounted) tell('เชื่อมต่อบัญชีไม่สำเร็จ กรุณาลองใหม่');
    }
  }

  Future<void> edit(Song? song) async {
    final saved = await Navigator.push<Song>(context, MaterialPageRoute(builder: (_) => SongEditor(widget.catalog, song)));
    if (saved == null || !mounted) return;
    open(songId: saved.id);
    await library.refresh();
  }

  Widget _content() {
    switch (library.status) {
      case LibraryStatus.loading:
        return const Center(child: CircularProgressIndicator());
      case LibraryStatus.failed:
        return Center(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Text('โหลดคลังเพลงไม่สำเร็จ ตรวจการเชื่อมต่อและการตั้งค่าฐานข้อมูล'),
            TextButton(onPressed: library.refresh, child: const Text('ลองใหม่')),
          ]),
        );
      case LibraryStatus.ready:
        final song = library.songById(screen.songId);
        if (song != null) {
          return Reader(
            key: ValueKey(song.id),
            song: song,
            settings: widget.settings,
            onEdit: library.role.canEdit ? () => edit(song) : null,
            onArtist: () => open(artist: searchKey(song.artist)),
          );
        }
        return LibraryView(
          key: PageStorageKey(screen.artist ?? 'library'),
          songs: library.songs,
          artists: library.artists,
          artist: screen.artist,
          onArtist: (key) => open(artist: key),
          onSong: (song) => open(songId: song.id),
          onAdd: library.role.canEdit ? () => edit(null) : null,
        );
    }
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: library,
    builder: (context, _) => Scaffold(
      appBar: LibraryAppBar(
        wide: MediaQuery.sizeOf(context).width >= 850,
        settings: widget.settings,
        role: library.role,
        signedIn: widget.catalog.signedIn,
        onHome: goHome,
        onAccount: widget.catalog.demo ? null : account,
        onManageEditors: library.role == SongbookRole.admin
            ? () => showDialog<void>(
                context: context,
                builder: (_) => EditorAccess(widget.catalog),
              )
            : null,
        searchField: LibrarySearch(
          library: library,
          controller: search,
          focusNode: searchFocus,
          onSelected: (option) => open(artist: option.artist, songId: option.song?.id),
        ),
      ),
      body: SafeArea(child: _content()),
    ),
  );
}
