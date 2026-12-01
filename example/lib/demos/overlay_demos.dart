import 'package:flutter/material.dart';
import 'package:fake_bits/fake_bits.dart';

import 'demo_entry.dart';

List<DemoSpec> buildOverlayDemos() => [
      DemoSpec(
        id: 'bits_tabs',
        title: 'Tabs & Accordion',
        subtitle: '平滑滑动药丸/下划线标签栏 + 旋转箭头手风琴面板',
        badge: 'Navigation',
        category: DemoCategory.overlays,
        builder: (context, _) => const _TabsAccordionDemo(),
        code: '''BitsTabs(
  selectedIndex: index,
  onChanged: (i) => setState(() => index = i),
  items: const [
    BitsTabItem(label: 'Overview', icon: Icons.dashboard_outlined),
    BitsTabItem(label: 'Shaders', badge: '9'),
  ],
)''',
      ),
      DemoSpec(
        id: 'bits_overlays',
        title: 'Dialog, Sheet & Toast',
        subtitle: '毛玻璃背景模态框、侧边滑出抽屉与可堆叠桌面浮动通知',
        badge: 'Overlays',
        category: DemoCategory.overlays,
        builder: (context, _) => const _OverlaysDemo(),
        code: '''BitsToast.show(
  context,
  title: 'Deployment Succeeded',
  description: 'macOS release artifact built in 18s.',
  variant: BitsToastVariant.success,
);''',
      ),
      DemoSpec(
        id: 'bits_popover_menu',
        title: 'Popover, Tooltip & Dropdown',
        subtitle: '点击定位浮层、悬停提示框与带快捷键徽标的桌面操作菜单',
        badge: 'Overlays',
        category: DemoCategory.overlays,
        builder: (context, _) => const _PopoverMenuDemo(),
        code: '''BitsDropdownMenu(
  items: [
    BitsMenuItem(label: 'Duplicate', icon: Icons.copy, shortcut: '⌘D', onTap: () {}),
    BitsMenuItem(label: 'Delete', icon: Icons.delete, destructive: true, onTap: () {}),
  ],
  child: BitsButton(label: 'Actions', variant: BitsButtonVariant.outline),
)''',
      ),
      DemoSpec(
        id: 'bits_command_palette',
        title: 'Command Palette (⌘K)',
        subtitle: '支持实时搜索、分组过滤、方向键上下选择与回车执行的命令面板',
        badge: 'Desktop UX',
        category: DemoCategory.overlays,
        builder: (context, _) => const _CommandPaletteDemo(),
        code: '''showBitsCommandPalette(
  context: context,
  items: [
    BitsCommandItem(id: '1', title: 'New Workspace', group: 'Actions', shortcut: '⌘N', onSelect: () {}),
  ],
);''',
      ),
      DemoSpec(
        id: 'bits_stepper',
        title: 'Stepper',
        subtitle: 'React Bits 风格步骤条：动态进度连线、圆点状态切换与内容过渡',
        badge: 'React Bits · UI',
        category: DemoCategory.overlays,
        builder: (context, _) => const _StepperDemo(),
        code: '''BitsStepper(
  steps: [
    BitsStep(title: 'Design', content: Text('Choose tokens')),
    BitsStep(title: 'Motion', content: Text('Configure springs')),
    BitsStep(title: 'Ship', content: Text('Compile to Impeller')),
  ],
)''',
      ),
      DemoSpec(
        id: 'bits_data_table',
        title: 'Data Table, Breadcrumb & Pagination',
        subtitle: '支持列排序与多选的桌面数据表格 + 面包屑导航 + 分页器',
        badge: 'Data Display',
        category: DemoCategory.overlays,
        builder: (context, _) => const _DataTableDemo(),
        code: '''BitsDataTable<RowModel>(
  rows: rows,
  selectable: true,
  columns: [
    BitsTableColumn(label: 'Component', cellBuilder: (r) => Text(r.name), sortBy: (r) => r.name),
  ],
)''',
      ),
      DemoSpec(
        id: 'bits_calendar',
        title: 'Calendar Date Picker',
        subtitle: '极简桌面月历选择器，支持单选与日期区间选择',
        badge: 'Date Picker',
        category: DemoCategory.overlays,
        builder: (context, _) => const _CalendarDemo(),
        code: '''BitsCalendar(
  selectedDate: date,
  onDateSelected: (d) => setState(() => date = d),
)''',
      ),
    ];

class _TabsAccordionDemo extends StatefulWidget {
  const _TabsAccordionDemo();
  @override
  State<_TabsAccordionDemo> createState() => _TabsAccordionDemoState();
}

class _TabsAccordionDemoState extends State<_TabsAccordionDemo> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 520,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          BitsTabs(
            selectedIndex: _tab,
            onChanged: (i) => setState(() => _tab = i),
            items: const [
              BitsTabItem(label: 'Overview', icon: Icons.dashboard_outlined),
              BitsTabItem(label: 'Shaders', icon: Icons.auto_awesome, badge: '9'),
              BitsTabItem(label: 'Tokens', icon: Icons.palette_outlined),
            ],
          ),
          const SizedBox(height: 22),
          const BitsAccordion(
            items: [
              BitsAccordionItem(
                title: 'How do GLSL shaders work in Flutter?',
                content: Text('Shaders compile directly via Impeller into native Metal/Vulkan pipelines at build time.'),
              ),
              BitsAccordionItem(
                title: 'Does it support both Dark and Light themes?',
                content: Text('Yes! Wrap your app in BitsTheme to switch every foundation component instantly.'),
              ),
              BitsAccordionItem(
                title: 'Zero external package dependencies?',
                content: Text('100% pure Flutter SDK and Dart math — no bloat or version conflicts.'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _OverlaysDemo extends StatelessWidget {
  const _OverlaysDemo();

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 14,
      runSpacing: 14,
      alignment: WrapAlignment.center,
      children: [
        BitsButton(
          label: 'Open Modal Dialog',
          leadingIcon: Icons.open_in_new_rounded,
          onPressed: () {
            showBitsDialog<void>(
              context: context,
              builder: (ctx) => BitsDialog(
                title: 'Publish Component Library?',
                description: 'All 95+ widgets and 9 GLSL shaders passed verification.',
                content: const Text('You can import package:fake_bits/fake_bits.dart in any Flutter project.'),
                actions: [
                  BitsButton(
                    label: 'Cancel',
                    variant: BitsButtonVariant.ghost,
                    onPressed: () => Navigator.of(ctx).pop(),
                  ),
                  BitsButton(
                    label: 'Confirm',
                    variant: BitsButtonVariant.glow,
                    onPressed: () => Navigator.of(ctx).pop(),
                  ),
                ],
              ),
            );
          },
        ),
        BitsButton(
          label: 'Open Right Sheet',
          leadingIcon: Icons.dock_rounded,
          variant: BitsButtonVariant.secondary,
          onPressed: () {
            showBitsSheet<void>(
              context: context,
              side: BitsSheetSide.right,
              builder: (ctx) => BitsSheetContent(
                title: 'Inspector Drawer',
                description: 'Slide-in frosted overlay sheet',
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const BitsAlert(
                      variant: BitsAlertVariant.info,
                      title: 'Native macOS Sheet',
                      description: 'Dismiss with Esc key or clicking outside.',
                    ),
                    const SizedBox(height: 16),
                    BitsButton(
                      label: 'Close Drawer',
                      variant: BitsButtonVariant.outline,
                      onPressed: () => Navigator.of(ctx).pop(),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
        BitsButton(
          label: 'Success Toast',
          variant: BitsButtonVariant.outline,
          onPressed: () => BitsToast.show(
            context,
            title: 'Shader Compiled',
            description: 'aurora.frag & holo_foil.frag running at 120 FPS.',
            variant: BitsToastVariant.success,
          ),
        ),
        BitsButton(
          label: 'Error Toast',
          variant: BitsButtonVariant.destructive,
          onPressed: () => BitsToast.show(
            context,
            title: 'Connection Dropped',
            description: 'Retrying remote SSH tunnel in 3 seconds...',
            variant: BitsToastVariant.error,
          ),
        ),
      ],
    );
  }
}

class _PopoverMenuDemo extends StatelessWidget {
  const _PopoverMenuDemo();

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 20,
      runSpacing: 16,
      alignment: WrapAlignment.center,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        BitsPopover(
          content: const SizedBox(
            width: 240,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Quick Config', style: TextStyle(fontWeight: FontWeight.w700)),
                SizedBox(height: 6),
                Text('Anchored via CompositedTransformFollower with outside-click dismiss.', style: TextStyle(fontSize: 12.5)),
              ],
            ),
          ),
          child: const BitsButton(label: 'Toggle Popover', leadingIcon: Icons.layers_outlined),
        ),
        BitsTooltip(
          message: 'Cmd+Shift+P · Open Command Palette',
          child: BitsButton(
            label: 'Hover for Tooltip',
            variant: BitsButtonVariant.secondary,
            onPressed: () {},
          ),
        ),
        BitsDropdownMenu(
          items: [
            BitsMenuItem(label: 'New File', icon: Icons.note_add_outlined, shortcut: '⌘N', onTap: () {}),
            BitsMenuItem(label: 'Duplicate', icon: Icons.copy_outlined, shortcut: '⌘D', onTap: () {}),
            const BitsMenuItem.divider(),
            BitsMenuItem(label: 'Delete', icon: Icons.delete_outline, shortcut: '⌫', destructive: true, onTap: () {}),
          ],
          child: const BitsButton(
            label: 'Dropdown Menu',
            leadingIcon: Icons.keyboard_arrow_down_rounded,
            variant: BitsButtonVariant.outline,
          ),
        ),
      ],
    );
  }
}

class _CommandPaletteDemo extends StatelessWidget {
  const _CommandPaletteDemo();

  @override
  Widget build(BuildContext context) {
    final items = [
      BitsCommandItem(
        id: 'new',
        title: 'Create New Component',
        subtitle: 'Scaffold widget + shader template',
        group: 'Actions',
        icon: Icons.add_box_outlined,
        shortcut: '⌘N',
        onSelect: () => BitsToast.show(context, title: 'Triggered: Create New Component'),
      ),
      BitsCommandItem(
        id: 'theme',
        title: 'Switch Theme Mode',
        subtitle: 'Toggle Dark Obsidian / Crisp Light',
        group: 'Appearance',
        icon: Icons.contrast_rounded,
        shortcut: '⌘T',
        onSelect: () => BitsToast.show(context, title: 'Triggered: Switch Theme Mode'),
      ),
      BitsCommandItem(
        id: 'build',
        title: 'Compile GLSL Shaders',
        subtitle: 'Validate with impellerc Metal backend',
        group: 'Build',
        icon: Icons.auto_awesome,
        shortcut: '⌘B',
        onSelect: () => BitsToast.show(context, title: 'Shaders compiled!', variant: BitsToastVariant.success),
      ),
    ];

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        BitsButton(
          label: 'Launch Command Palette (⌘K)',
          leadingIcon: Icons.search_rounded,
          variant: BitsButtonVariant.glow,
          onPressed: () => showBitsCommandPalette(context: context, items: items),
        ),
        const SizedBox(height: 12),
        const Text('支持实时搜索过滤、方向键导航和回车执行', style: TextStyle(fontSize: 12.5, color: Color(0xFF8C82A6))),
      ],
    );
  }
}

class _StepperDemo extends StatelessWidget {
  const _StepperDemo();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 520,
      child: BitsStepper(
        onCompleted: () => BitsToast.show(
          context,
          title: 'Setup Complete!',
          variant: BitsToastVariant.success,
        ),
        steps: const [
          BitsStep(
            title: 'Tokens',
            content: Text('Configure primary accent, border radius, and light/dark surfaces with BitsTheme.'),
          ),
          BitsStep(
            title: 'Motion',
            content: Text('Enable spring physics, 3D tilt cards, and zero-idle custom cursors.'),
          ),
          BitsStep(
            title: 'Shaders',
            content: Text('Attach GPU-accelerated Aurora, Silk, Orb, or Balatro backgrounds.'),
          ),
        ],
      ),
    );
  }
}

class _DataTableDemo extends StatefulWidget {
  const _DataTableDemo();
  @override
  State<_DataTableDemo> createState() => _DataTableDemoState();
}

class _DataTableDemoState extends State<_DataTableDemo> {
  int _page = 1;
  int _pageSize = 10;
  final _rows = const [
    ('HoloCard', 'GLSL + 3D', '120 fps', 'Ready'),
    ('AuroraBackground', 'GLSL Shader', '120 fps', 'Ready'),
    ('SplashCursor', 'Fluid Canvas', '120 fps', 'Ready'),
    ('BitsDataTable', 'Foundation', '60/120 fps', 'Ready'),
    ('BitsCalendar', 'Date / Year', '60/120 fps', 'Ready'),
    ('BitsMultiSelect', 'Combobox', '60/120 fps', 'Ready'),
    ('ElasticSlider', 'Spring', '120 fps', 'Ready'),
    ('SilkBackground', 'GLSL Shader', '120 fps', 'Ready'),
  ];

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 660,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          BitsBreadcrumb(
            items: [
              BitsBreadcrumbItem(label: 'Packages', onTap: () {}),
              BitsBreadcrumbItem(label: 'fake_bits', onTap: () {}),
              const BitsBreadcrumbItem(label: 'DataTable'),
            ],
          ),
          const SizedBox(height: 14),
          BitsDataTable<(String, String, String, String)>(
            rows: _rows,
            selectable: true,
            searchable: true,
            searchHint: 'Search component or engine...',
            pageSize: 4,
            columns: [
              BitsTableColumn(
                id: 'name',
                label: 'Component',
                cellBuilder: (_, r) => Text(r.$1, style: const TextStyle(fontWeight: FontWeight.w600)),
                sortComparator: (a, b) => a.$1.compareTo(b.$1),
              ),
              BitsTableColumn(
                id: 'engine',
                label: 'Engine',
                cellBuilder: (_, r) => Text(r.$2),
                sortComparator: (a, b) => a.$2.compareTo(b.$2),
              ),
              BitsTableColumn(
                id: 'target',
                label: 'Target',
                cellBuilder: (_, r) => Text(r.$3),
              ),
              BitsTableColumn(
                id: 'status',
                label: 'Status',
                cellBuilder: (_, r) => BitsBadge(label: r.$4, variant: BitsBadgeVariant.success, showDot: true),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Center(
            child: BitsPagination(
              currentPage: _page,
              totalPages: 24,
              showFirstLast: true,
              showQuickJumper: true,
              pageSize: _pageSize,
              pageSizeOptions: const [10, 20, 50],
              onPageSizeChanged: (s) => setState(() => _pageSize = s),
              onPageChanged: (p) => setState(() => _page = p),
            ),
          ),
        ],
      ),
    );
  }
}

class _CalendarDemo extends StatefulWidget {
  const _CalendarDemo();
  @override
  State<_CalendarDemo> createState() => _CalendarDemoState();
}

class _CalendarDemoState extends State<_CalendarDemo> {
  DateTime? _selected = DateTime.now();
  BitsDateRange? _range;
  bool _rangeMode = false;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 28,
      runSpacing: 20,
      crossAxisAlignment: WrapCrossAlignment.start,
      alignment: WrapAlignment.center,
      children: [
        SizedBox(
          width: 280,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              BitsDatePicker(
                label: '弹出式日期选择框（支持切换年/月）',
                value: _selected,
                onChanged: (d) => setState(() => _selected = d),
              ),
              const SizedBox(height: 18),
              BitsDatePicker(
                label: '日期区间选择框',
                placeholder: 'Select date range...',
                rangeSelection: true,
                selectedRange: _range,
                onRangeChanged: (r) => setState(() => _range = r),
              ),
              const SizedBox(height: 18),
              BitsSwitch(
                value: _rangeMode,
                label: '右侧日历开启区间模式',
                onChanged: (v) => setState(() => _rangeMode = v),
              ),
            ],
          ),
        ),
        BitsCalendar(
          selectedDate: _selected,
          rangeSelection: _rangeMode,
          selectedRange: _range,
          showClearButton: true,
          onDateSelected: (d) => setState(() => _selected = d),
          onRangeSelected: (r) => setState(() => _range = r),
          onCleared: () => setState(() {
            _selected = null;
            _range = null;
          }),
        ),
      ],
    );
  }
}
