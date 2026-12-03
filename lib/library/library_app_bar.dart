import 'package:material_ui/material_ui.dart';

import '../catalog.dart';
import '../display_settings.dart';

class LibraryAppBar extends StatelessWidget implements PreferredSizeWidget {
  const LibraryAppBar({
    super.key,
    required this.wide,
    required this.searchField,
    required this.settings,
    required this.role,
    required this.signedIn,
    required this.onHome,
    required this.onManageEditors,
    required this.onAccount,
  });

  final bool wide;
  final Widget searchField;
  final DisplaySettings settings;
  final SongbookRole role;
  final bool signedIn;
  final VoidCallback onHome;
  final VoidCallback? onManageEditors;
  final VoidCallback? onAccount;

  @override
  Size get preferredSize => Size.fromHeight(kToolbarHeight + (wide ? 0 : 58));

  @override
  Widget build(BuildContext context) => AppBar(
        automaticallyImplyLeading: false,
        title: LayoutBuilder(builder: (context, constraints) {
          final showName = constraints.maxWidth >= 145;
          final brand = Image.asset(
            'assets/brand-mark.png',
            width: 32,
            height: 32,
            excludeFromSemantics: true,
          );
          final homeButton = Tooltip(
            message: 'กลับหน้าแรก',
            child: Semantics(
              label: showName ? null : 'mychord',
              child: TextButton(
                onPressed: onHome,
                style: TextButton.styleFrom(
                  foregroundColor: Colors.white,
                  minimumSize: const Size(40, 48),
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                ),
                child: showName ? Row(mainAxisSize: MainAxisSize.min, children: [
                  brand,
                  const SizedBox(width: 8),
                  const Flexible(child: Text('mychord', overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontFamily: 'serif', fontWeight: FontWeight.bold, fontSize: 26))),
                ]) : brand,
              ),
            ),
          );
          if (!showName) return homeButton;
          return Row(mainAxisSize: MainAxisSize.min, children: [
            homeButton,
            if (wide) ...[
              const SizedBox(width: 24),
              Flexible(child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 500),
                child: searchField,
              )),
            ],
          ]);
        }),
        bottom: wide ? null : PreferredSize(
          preferredSize: const Size.fromHeight(58),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 10),
            child: searchField,
          ),
        ),
        actions: [
          IconButton(
            tooltip: settings.dark ? 'เปลี่ยนเป็นโหมดสว่าง' : 'เปลี่ยนเป็นโหมดมืด',
            icon: Icon(settings.dark ? Icons.light_mode_outlined : Icons.dark_mode_outlined),
            onPressed: () => settings.setDark(!settings.dark),
          ),
          if (onManageEditors != null) IconButton(
            tooltip: 'จัดการสิทธิ์',
            onPressed: onManageEditors,
            icon: const Icon(Icons.manage_accounts_outlined),
          ),
          if (onAccount != null) TextButton(
            style: TextButton.styleFrom(foregroundColor: Colors.white), onPressed: onAccount,
            child: Text(signedIn ? 'ออกจากระบบ · ${role.name}' : 'เข้าด้วย Google'),
          ),
        ],
      );
}
