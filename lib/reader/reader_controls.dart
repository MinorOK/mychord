import 'package:material_ui/material_ui.dart';

import '../display_settings.dart';

class ReaderControls extends StatelessWidget {
  const ReaderControls(this.settings, {super.key});
  final DisplaySettings settings;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final label = theme.textTheme.labelLarge;
    final size = settings.size;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        child: Wrap(spacing: 28, runSpacing: 8, children: [
          Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('ขนาดคอร์ดและเนื้อร้อง', style: label),
            const SizedBox(height: 4),
            Row(mainAxisSize: MainAxisSize.min, children: [
              Tooltip(message: 'ลดขนาดตัวอักษร', child: OutlinedButton(
                onPressed: size > DisplaySettings.minSize ? () => settings.setSize(size - 1) : null,
                child: const Text('A−'),
              )),
              SizedBox(width: 40, child: Text('$size', textAlign: TextAlign.center)),
              Tooltip(message: 'เพิ่มขนาดตัวอักษร', child: OutlinedButton(
                onPressed: size < DisplaySettings.maxSize ? () => settings.setSize(size + 1) : null,
                child: const Text('A+'),
              )),
            ]),
          ]),
          Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(settings.centerChart ? 'คอลัมน์ · กึ่งกลางใช้ 1 คอลัมน์' : 'คอลัมน์', style: label),
            const SizedBox(height: 4),
            SegmentedButton<int>(
              showSelectedIcon: false,
              style: const ButtonStyle(
                padding: WidgetStatePropertyAll(EdgeInsets.symmetric(horizontal: 8)),
                minimumSize: WidgetStatePropertyAll(Size(40, 40)),
              ),
              segments: [
                for (var n = 1; n <= DisplaySettings.maxColumns; n++)
                  ButtonSegment(value: n, label: Text('$n'), tooltip: '$n คอลัมน์'),
              ],
              selected: {settings.chartColumns},
              onSelectionChanged: settings.centerChart ? null : (values) => settings.setColumns(values.single),
            ),
          ]),
          Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('จัดแนวคอร์ด', style: label),
            const SizedBox(height: 4),
            SegmentedButton<bool>(
              showSelectedIcon: false,
              segments: const [
                ButtonSegment(value: false, label: Text('ชิดซ้าย')),
                ButtonSegment(value: true, label: Text('กึ่งกลาง')),
              ],
              selected: {settings.centerChart},
              onSelectionChanged: (values) => settings.setCenterChart(values.single),
            ),
          ]),
        ]),
      ),
    );
  }
}
