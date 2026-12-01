import 'package:flutter/material.dart';
import 'package:fake_bits_gallery/main.dart';
import 'package:fake_bits_gallery/widgets/catalog_visual_preview.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('Animate-UI style site renders Home and navigates into Docs',
      (tester) async {
    tester.view.physicalSize = const Size(1400, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(const FlutterBitsGalleryApp());
    await tester.pump(const Duration(milliseconds: 150));

    expect(find.text('Fake Bits'), findsWidgets);
    expect(find.text('浏览全部组件'), findsOneWidget);

    // Switch centerpiece Home stage tab (AI -> Infinite Canvas)
    final homeScrollable = find
        .descendant(
          of: find.byType(CustomScrollView),
          matching: find.byType(Scrollable),
        )
        .first;
    await tester.scrollUntilVisible(
      find.text('无限画布').first,
      300,
      scrollable: homeScrollable,
    );
    await tester.pump(const Duration(milliseconds: 200));
    await tester.tap(find.text('无限画布').first);
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text('Fake Bits Spatial Board'), findsOneWidget);

    // Scroll back up to Hero CTA and navigate to Docs in Chinese (opens Split Text)
    await tester.scrollUntilVisible(
      find.text('浏览全部组件'),
      -300,
      scrollable: homeScrollable,
    );
    await tester.pump(const Duration(milliseconds: 200));
    await tester.tap(find.text('浏览全部组件'));
    await tester.pump(const Duration(milliseconds: 200));

    expect(find.text('Split Text'), findsWidgets);
    expect(find.text('实时调参'), findsWidgets);
    expect(find.text('安装'), findsWidgets);
    expect(find.text('Blur'), findsOneWidget);

    // Switch effect select chip from Rise -> Blur and verify Usage updates live
    await tester.ensureVisible(find.text('Blur'));
    await tester.tap(find.text('Blur'));
    await tester.pump(const Duration(milliseconds: 150));
    expect(find.textContaining('SplitTextEffect.blur'), findsWidgets);

    // Clicking sidebar category pill ('卡片') switches BOTH sidebar AND right page
    await tester.tap(find.text('卡片'));
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text('卡片与 3D'), findsWidgets);
    expect(find.text('Split Text'), findsNothing);

    // Clicking top navbar 'AI 与画布' syncs sidebar scope & switches page to AI Prompt Composer
    await tester.tap(find.text('AI 与画布').first);
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text('AI Prompt Composer'), findsWidgets);
    expect(find.text('画布'), findsWidgets);
    expect(find.text('工作流'), findsWidgets);

    // Clicking sidebar category pill '工作流' inside AI & Canvas switches page directly
    await tester.tap(find.text('工作流').first);
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text('Workflow Node Editor'), findsWidgets);

    // Clicking top navbar '微组件' syncs sidebar scope & switches page to Widgets Dashboard
    await tester.tap(find.text('微组件').first);
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text('Widgets Bento Overview'), findsWidgets);

    // Clicking top navbar '文档' cleanly returns to Core Docs section
    await tester.tap(find.text('文档').first);
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text('Split Text'), findsWidgets);

    // Open All Components visual catalog in ZH (lazy SliverGrid with live previews)
    await tester.tap(find.text('组件库'));
    await tester.pump(const Duration(milliseconds: 250));
    expect(find.text('全部组件'), findsOneWidget);
    expect(find.text('Lanyard Card'), findsWidgets);
    expect(find.text('Slosh Gauge'), findsWidgets);
    expect(find.byType(CatalogVisualPreview), findsWidgets);

    // Toggle language 中 -> EN live and verify UI flips to English
    await tester.tap(find.text('EN'));
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text('All Components'), findsOneWidget);
    expect(find.text('Components'), findsOneWidget);

    // Navigate to Icons Library page in EN and inspect an icon
    await tester.tap(find.text('Icons'));
    await tester.pump(const Duration(milliseconds: 250));
    expect(find.text('Fake Bits Animated Icons'), findsOneWidget);
    expect(find.text('Wired Outline'), findsOneWidget);
    await tester.ensureVisible(find.text('Search'));
    await tester.tap(find.text('Search'));
    await tester.pump(const Duration(milliseconds: 180));
    expect(find.textContaining('BitsIcons.search'), findsWidgets);

    // Toggle Dark -> Light mode live across site shell and return Home cleanly
    await tester.tap(find.byIcon(Icons.light_mode_outlined));
    await tester.pump(const Duration(milliseconds: 200));
    await tester.tap(find.text('Home').first);
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text('Explore Components'), findsOneWidget);
  });
}
