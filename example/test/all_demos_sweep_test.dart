import 'package:fake_bits/fake_bits.dart';
import 'package:fake_bits_gallery/demos/aceternity_demos.dart';
import 'package:fake_bits_gallery/demos/aceternity_p1_demos.dart';
import 'package:fake_bits_gallery/demos/ai_demos.dart';
import 'package:fake_bits_gallery/demos/background_demos.dart';
import 'package:fake_bits_gallery/demos/canvas_workflow_demos.dart';
import 'package:fake_bits_gallery/demos/cards_demos.dart';
import 'package:fake_bits_gallery/demos/cursor_demos.dart';
import 'package:fake_bits_gallery/demos/demo_entry.dart';
import 'package:fake_bits_gallery/demos/foundation_demos.dart';
import 'package:fake_bits_gallery/demos/icons_demos.dart';
import 'package:fake_bits_gallery/demos/micro_demos.dart';
import 'package:fake_bits_gallery/demos/overlay_demos.dart';
import 'package:fake_bits_gallery/demos/react_bits_flagships_demos.dart';
import 'package:fake_bits_gallery/demos/text_demos.dart';
import 'package:fake_bits_gallery/demos/widgets_demos.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('Every DemoSpec renders in Docs stage without layout errors',
      (tester) async {
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final allDemos = <DemoSpec>[
      ...buildReactBitsFlagshipDemos(),
      ...buildAceternityDemos(),
      ...buildAceternityExpansionDemos(),
      ...buildMicroDemos(),
      ...buildTextDemos(),
      ...buildCardsDemos(),
      ...buildCursorDemos(),
      ...buildBackgroundDemos(),
      ...buildAiDemos(),
      ...buildCanvasAndWorkflowDemos(),
      ...buildWidgetsDemos(),
      ...buildIconsDemos(),
      ...buildFoundationDemos(),
      ...buildOverlayDemos(),
    ];

    final failures = <String>[];

    for (final demo in allDemos) {
      final errors = <FlutterErrorDetails>[];
      final oldHandler = FlutterError.onError;
      FlutterError.onError = (details) {
        errors.add(details);
      };

      try {
        await tester.pumpWidget(
          BitsTheme(
            data: BitsThemeData.dark(preset: BitsColorPreset.linear),
            child: MaterialApp(
              home: Scaffold(
                body: Center(
                  child: SizedBox(
                    width: 820,
                    height: demo.stageHeight,
                    child: DemoParamScope(
                      onUpdateParam: (_, _) {},
                      child: Builder(
                        builder: (context) {
                          if (demo.fullBleed) {
                            return demo.buildStage(
                              context,
                              demo.initialParams(),
                              0,
                            );
                          }
                          return Center(
                            child: Padding(
                              padding: const EdgeInsets.all(24),
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: demo.buildStage(
                                  context,
                                  demo.initialParams(),
                                  0,
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 60));
      } catch (e) {
        failures.add('${demo.id}: THREW $e');
      } finally {
        FlutterError.onError = oldHandler;
      }

      if (errors.isNotEmpty) {
        final first = errors.first.exceptionAsString().split('\n').first;
        failures.add('${demo.id} (${errors.length} errors): $first');
      }
    }

    // Tear down last widget cleanly
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();

    expect(
      failures,
      isEmpty,
      reason: 'Found ${failures.length}/${allDemos.length} demos with errors:\n'
          '${failures.join('\n')}',
    );
  });
}
