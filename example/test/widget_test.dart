import 'package:flutter/widgets.dart';
import 'package:fake_bits_gallery/main.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('Animate-UI style site renders Home and navigates into Docs',
      (tester) async {
    tester.view.physicalSize = const Size(1400, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(const FlutterBitsGalleryApp());
    await tester.pump(const Duration(milliseconds: 150));

    expect(find.text('Fake Bits'), findsOneWidget);
    expect(find.text('浏览全部组件'), findsOneWidget);

    // Switch centerpiece Home stage tab (AI -> Infinite Canvas)
    await tester.tap(find.text('无限画布').first);
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text('Fake Bits Spatial Board'), findsOneWidget);

    // Navigate to Docs in Chinese (opens Split Text)
    await tester.tap(find.text('浏览全部组件'));
    await tester.pump(const Duration(milliseconds: 200));

    expect(find.text('Split Text'), findsWidgets);
    expect(find.text('实时调参'), findsWidgets);
    expect(find.text('安装'), findsWidgets);
    expect(find.text('Blur'), findsOneWidget);

    // Switch effect select chip from Rise -> Blur and verify Usage updates live
    await tester.tap(find.text('Blur'));
    await tester.pump(const Duration(milliseconds: 150));
    expect(find.textContaining('SplitTextEffect.blur'), findsWidgets);

    // Open All Components visual catalog in ZH
    await tester.tap(find.text('组件库'));
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text('全部组件'), findsOneWidget);
    expect(find.text('Background Beams (Curved)'), findsOneWidget);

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
  });
}
