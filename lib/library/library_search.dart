import 'package:material_ui/material_ui.dart';

import 'library_controller.dart';

class LibrarySearch extends StatelessWidget {
  const LibrarySearch({
    super.key,
    required this.library,
    required this.controller,
    required this.focusNode,
    required this.onSelected,
  });

  final LibraryController library;
  final TextEditingController controller;
  final FocusNode focusNode;
  final ValueChanged<SearchOption> onSelected;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Autocomplete<SearchOption>(
      textEditingController: controller,
      focusNode: focusNode,
      optionsMaxHeight: 320,
      optionsBuilder: (value) => library.suggestions(value.text),
      displayStringForOption: (option) => '${option.title} · ${option.song?.artist ?? 'ศิลปิน'}',
      onSelected: onSelected,
      fieldViewBuilder: (context, controller, focus, submit) => ValueListenableBuilder(
        valueListenable: controller,
        builder: (context, value, _) => TextField(
          controller: controller,
          focusNode: focus,
          textInputAction: TextInputAction.search,
          onSubmitted: (_) => submit(),
          decoration: InputDecoration(
            hintText: 'ค้นหาเพลงหรือศิลปิน',
            prefixIcon: const Icon(Icons.search),
            suffixIcon: value.text.isEmpty ? null : IconButton(
              tooltip: 'ล้างการค้นหา',
              onPressed: controller.clear,
              icon: const Icon(Icons.close),
            ),
            filled: true,
            fillColor: colors.surface,
            isDense: true,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(24), borderSide: BorderSide.none),
          ),
        ),
      ),
    );
  }
}
