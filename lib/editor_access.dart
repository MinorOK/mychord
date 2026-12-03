import 'package:material_ui/material_ui.dart';

import 'catalog.dart';

class EditorAccess extends StatefulWidget {
  const EditorAccess(this.catalog, {super.key});
  final Catalog catalog;
  @override
  State<EditorAccess> createState() => _EditorAccessState();
}

class _EditorAccessState extends State<EditorAccess> {
  final email = TextEditingController();
  bool busy = false;
  String message = '';
  @override
  void dispose() { email.dispose(); super.dispose(); }

  Future<void> change(bool enabled) async {
    if (email.text.trim().isEmpty || busy) return;
    final address = email.text.trim();
    setState(() { busy = true; message = ''; });
    try {
      await widget.catalog.setEditor(address, enabled: enabled);
      if (mounted) setState(() { message = enabled ? 'ให้สิทธิ์ Editor แก่ $address แล้ว' : 'ตอนนี้ $address เป็น Viewer'; });
    } catch (e) {
      if (mounted) setState(() { message = e is MemberNotFound
          ? 'ไม่พบบัญชีนี้ ให้เจ้าของอีเมลเข้าด้วย Google ครั้งแรกก่อน'
          : 'เปลี่ยนสิทธิ์ไม่สำเร็จ กรุณาตรวจบัญชีและสิทธิ์ Admin'; });
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('จัดการสิทธิ์ Editor'),
    content: SizedBox(width: 360, child: Column(mainAxisSize: MainAxisSize.min, children: [
      TextField(controller: email, enabled: !busy, keyboardType: TextInputType.emailAddress,
        decoration: const InputDecoration(labelText: 'อีเมลผู้ที่เคยเข้าด้วย Google')),
      if (message.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 12), child: Text(message)),
    ])),
    actions: [
      TextButton(onPressed: () => Navigator.pop(context), child: const Text('ปิด')),
      TextButton(onPressed: busy ? null : () => change(false), child: const Text('ถอนสิทธิ์')),
      FilledButton(onPressed: busy ? null : () => change(true), child: const Text('ให้สิทธิ์')),
    ],
  );
}
