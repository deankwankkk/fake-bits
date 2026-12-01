import 'package:flutter/material.dart';
import 'package:fake_bits/fake_bits.dart';

import 'demo_entry.dart';

List<DemoSpec> buildWidgetsDemos() => [
      DemoSpec(
        id: 'widgets_dashboard',
        title: 'Widgets Bento Overview',
        subtitle: '桌面与仪表盘小组件全家桶：瑞士时钟、天气、趋势 KPI、专注计时、系统监控与状态脉冲',
        badge: '10 Micro-Widgets',
        category: DemoCategory.widgets,
        stageHeight: 540,
        builder: (_, _) => const SizedBox(
          width: 780,
          child: Wrap(
            spacing: 16,
            runSpacing: 16,
            alignment: WrapAlignment.center,
            children: [
              BitsClockWidget(city: 'Tokyo', width: 220, dialSize: 120),
              BitsWeatherWidget(location: 'Zurich', temperature: 17, high: 20, low: 11, width: 240),
              BitsSparklineCard(label: 'Active Users', value: '24,891', delta: '+18.4%', width: 260),
              BitsSystemMonitorWidget(width: 240),
              BitsStatusPulse(serviceName: 'Edge Shaders', uptimePercent: '99.99%', width: 260),
              BitsChecklistWidget(title: 'Release Checklist', width: 240),
            ],
          ),
        ),
        code: '''Wrap(
  spacing: 16,
  children: const [
    BitsClockWidget(city: 'Tokyo'),
    BitsWeatherWidget(location: 'Zurich', temperature: 17),
    BitsSparklineCard(label: 'Active Users', value: '24,891', delta: '+18.4%'),
  ],
)''',
      ),
      DemoSpec(
        id: 'clock_widget',
        title: 'Studio Clock',
        subtitle: '瑞士/Braun 风格实时表盘与数字模式一键切换，平滑扫秒指针',
        badge: 'Live Ticker',
        category: DemoCategory.widgets,
        stageHeight: 360,
        builder: (_, _) => const Wrap(
          spacing: 20,
          children: [
            BitsClockWidget(city: 'Zurich', initialMode: BitsClockMode.analog),
            BitsClockWidget(city: 'Shanghai', initialMode: BitsClockMode.digital),
          ],
        ),
        code: '''BitsClockWidget(city: 'Zurich', initialMode: BitsClockMode.analog)''',
      ),
      DemoSpec(
        id: 'weather_widget',
        title: 'Weather Micro-Widget',
        subtitle: '纯矢量绘制天气图标、等宽大温度读数与 4 时段迷你预报',
        badge: 'Vector Glyph',
        category: DemoCategory.widgets,
        stageHeight: 360,
        builder: (_, _) => const Wrap(
          spacing: 18,
          children: [
            BitsWeatherWidget(location: 'San Francisco', temperature: 19, condition: WeatherCondition.sunny),
            BitsWeatherWidget(location: 'London', temperature: 12, high: 14, low: 8, condition: WeatherCondition.rainy),
          ],
        ),
        code: '''BitsWeatherWidget(location: 'San Francisco', temperature: 19)''',
      ),
      DemoSpec(
        id: 'sparkline_card',
        title: 'Sparkline KPI Card',
        subtitle: '带鼠标悬停沿平滑贝塞尔曲线实时追踪读数的 KPI 指标卡',
        badge: 'Interactive Chart',
        category: DemoCategory.widgets,
        stageHeight: 340,
        builder: (_, _) => const Wrap(
          spacing: 18,
          children: [
            BitsSparklineCard(label: 'Net Revenue', value: r'$48,290', delta: '+14.2%', width: 290),
            BitsSparklineCard(
              label: 'P95 Latency',
              value: '34 ms',
              delta: '-8.6%',
              isPositive: true,
              data: [52, 49, 51, 46, 44, 41, 39, 38, 36, 34],
              width: 290,
            ),
          ],
        ),
        code: '''BitsSparklineCard(label: 'Net Revenue', value: r'\$48,290', delta: '+14.2%')''',
      ),
      DemoSpec(
        id: 'heatmap_widget',
        title: 'Activity Heatmap',
        subtitle: 'GitHub 风格 16×7 贡献热力图，鼠标悬停显示每格数值与详情',
        badge: 'Data Grid',
        category: DemoCategory.widgets,
        stageHeight: 340,
        builder: (_, _) => const BitsHeatmapWidget(
          title: 'Commit Activity',
          subtitle: 'Last 16 weeks',
          width: 440,
        ),
        code: '''BitsHeatmapWidget(title: 'Commit Activity', weeks: 16)''',
      ),
      DemoSpec(
        id: 'media_player_widget',
        title: 'Media Player Widget',
        subtitle: '几何专辑封面、5 柱跳动均衡器、播放切歌与可拖拽进度条',
        badge: 'Audio UI',
        category: DemoCategory.widgets,
        stageHeight: 360,
        builder: (_, _) => const BitsMediaPlayerWidget(initialPlaying: true, width: 320),
        code: '''BitsMediaPlayerWidget(initialPlaying: true)''',
      ),
      DemoSpec(
        id: 'pomodoro_widget',
        title: 'Pomodoro Focus Timer',
        subtitle: '环形进度专注计时器，支持 Focus 25m / Break 5m 切换与倒计时控制',
        badge: 'Timer Ring',
        category: DemoCategory.widgets,
        stageHeight: 380,
        builder: (_, _) => const BitsPomodoroWidget(width: 260),
        code: '''BitsPomodoroWidget(focusDuration: Duration(minutes: 25))''',
      ),
      DemoSpec(
        id: 'system_monitor_widget',
        title: 'System Monitor',
        subtitle: 'CPU / 内存 / GPU 实时遥测仪表小组件，支持暂停/开启实时采样波动',
        badge: 'Telemetry',
        category: DemoCategory.widgets,
        stageHeight: 340,
        builder: (_, _) => const BitsSystemMonitorWidget(width: 320),
        code: '''BitsSystemMonitorWidget(cpuUsage: 0.38, memoryUsage: 0.62, gpuUsage: 0.26)''',
      ),
      DemoSpec(
        id: 'checklist_widget',
        title: 'Checklist Widget',
        subtitle: '带进度条、勾选删除线动画与内联快捷新增的轻量待办小组件',
        badge: 'Interactive List',
        category: DemoCategory.widgets,
        stageHeight: 360,
        builder: (_, _) => const BitsChecklistWidget(title: 'Today Tasks', width: 320),
        code: '''BitsChecklistWidget(title: 'Today Tasks')''',
      ),
      DemoSpec(
        id: 'shortcut_status',
        title: 'Keycap Shortcuts & Status Pulse',
        subtitle: '实体键帽快捷键徽标 + 雷达脉冲服务健康与 30 天在线率条',
        badge: 'Micro UI',
        category: DemoCategory.widgets,
        stageHeight: 360,
        builder: (_, _) => const Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Wrap(
              spacing: 16,
              runSpacing: 12,
              children: [
                BitsShortcutHint(keys: ['⌘', 'K'], label: 'Command'),
                BitsShortcutHint(keys: ['⇧', '⌘', 'P'], label: 'Actions'),
                BitsShortcutHint(keys: ['Esc'], label: 'Close'),
              ],
            ),
            SizedBox(height: 26),
            Wrap(
              spacing: 16,
              runSpacing: 14,
              children: [
                BitsStatusPulse(
                  serviceName: 'Inference API',
                  status: BitsServiceStatus.operational,
                  uptimePercent: '99.98%',
                  width: 280,
                ),
                BitsStatusPulse(
                  serviceName: 'Edge Sync',
                  status: BitsServiceStatus.degraded,
                  uptimePercent: '98.40%',
                  latencyMs: 142,
                  width: 280,
                ),
              ],
            ),
          ],
        ),
        code: '''BitsShortcutHint(keys: ['⌘', 'K'], label: 'Command')
BitsStatusPulse(serviceName: 'Inference API', status: BitsServiceStatus.operational)''',
      ),
    ];
