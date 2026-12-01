import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:fake_bits/fake_bits.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Widget wrap(Widget child) {
    return MaterialApp(
      home: Scaffold(body: Center(child: child)),
    );
  }

  testWidgets('HoloCard handles hover, tilt, and clean settle', (tester) async {
    await tester.pumpWidget(
      wrap(
        const HoloCard(
          width: 240,
          height: 320,
          child: ColoredBox(color: Colors.deepPurple),
        ),
      ),
    );

    final gesture = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await gesture.addPointer(location: Offset.zero);
    addTearDown(gesture.removePointer);

    final center = tester.getCenter(find.byType(HoloCard));
    await gesture.moveTo(center + const Offset(40, -30));
    await tester.pump(const Duration(milliseconds: 120));

    await gesture.moveTo(Offset.zero);
    await tester.pumpAndSettle();
    expect(find.byType(HoloCard), findsOneWidget);
  });

  testWidgets('SpotlightCard, ElectricBorder, and TiltedCard render and respond',
      (tester) async {
    await tester.pumpWidget(
      wrap(
        Column(
          mainAxisSize: MainAxisSize.min,
          children: const [
            SpotlightCard(child: Text('Spot')),
            ElectricBorder(child: Text('Electric')),
            ElectricBorder(
              style: ElectricBorderStyle.comet,
              child: Text('Comet'),
            ),
            TiltedCard(
              width: 120,
              height: 120,
              captionText: 'Tip',
              child: ColoredBox(color: Colors.indigo),
            ),
          ],
        ),
      ),
    );

    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('Spot'), findsOneWidget);
    expect(find.text('Electric'), findsOneWidget);
    expect(find.text('Comet'), findsOneWidget);
  });

  testWidgets('Magnet, InteractiveDock, and ClickSpark handle pointer interactions',
      (tester) async {
    var dockTapped = false;
    await tester.pumpWidget(
      wrap(
        ClickSpark(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Magnet(child: Text('Pull')),
              InteractiveDock(
                items: [
                  DockItem(
                    icon: Icons.home,
                    label: 'Home',
                    onTap: () => dockTapped = true,
                  ),
                  DockItem(
                    icon: Icons.settings,
                    label: 'Settings',
                    onTap: () {},
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );

    await tester.tap(find.byIcon(Icons.home));
    await tester.pump(const Duration(milliseconds: 200));
    await tester.pumpAndSettle();

    expect(dockTapped, isTrue);
  });

  testWidgets('Text animations render and complete cleanly', (tester) async {
    await tester.pumpWidget(
      wrap(
        const Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SplitText('Hello Bits'),
            BlurText('Focus Clear'),
            ShinyText('Metallic'),
            DecryptedText(
              'SECRET',
              trigger: DecryptTrigger.onMount,
              speed: Duration(milliseconds: 10),
            ),
          ],
        ),
      ),
    );

    await tester.pump(const Duration(milliseconds: 250));
    expect(find.byType(SplitText), findsOneWidget);
    expect(find.byType(BlurText), findsOneWidget);
    expect(find.byType(ShinyText), findsOneWidget);
    expect(find.byType(DecryptedText), findsOneWidget);
  });

  testWidgets('Background widgets mount and dispose cleanly', (tester) async {
    await tester.pumpWidget(
      wrap(
        const SizedBox(
          width: 300,
          height: 300,
          child: Stack(
            children: [
              AuroraBackground(),
              SilkBackground(),
              ParticlesBackground(particleCount: 20),
            ],
          ),
        ),
      ),
    );

    await tester.pump(const Duration(milliseconds: 100));
    expect(find.byType(AuroraBackground), findsOneWidget);
    expect(find.byType(SilkBackground), findsOneWidget);
    expect(find.byType(ParticlesBackground), findsOneWidget);
  });

  testWidgets('BounceCards, FuzzyText, and Ghost BitsButton regressions',
      (tester) async {
    await tester.pumpWidget(
      BitsTheme(
        data: BitsThemeData.light(),
        child: MaterialApp(
          home: Scaffold(
            body: Center(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    BitsButton(
                      label: 'Ghost Action',
                      variant: BitsButtonVariant.ghost,
                      onPressed: () {},
                    ),
                    const FuzzyText(
                      '404 · SIGNAL LOST',
                      style: TextStyle(fontSize: 36, fontWeight: FontWeight.w900),
                    ),
                    BounceCards(
                      cards: const [
                        ColoredBox(color: Colors.indigo),
                        ColoredBox(color: Colors.purple),
                        ColoredBox(color: Colors.pink),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );

    final gesture = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await gesture.addPointer(location: Offset.zero);
    addTearDown(gesture.removePointer);

    // Hover Ghost button -> background stays transparent
    await gesture.moveTo(tester.getCenter(find.text('Ghost Action')));
    await tester.pump(const Duration(milliseconds: 200));
    final ghostContainer = tester.widget<AnimatedContainer>(
      find.descendant(
        of: find.byType(BitsButton),
        matching: find.byType(AnimatedContainer),
      ),
    );
    expect((ghostContainer.decoration! as BoxDecoration).color, Colors.transparent);

    // Hover BounceCards -> triggers spring animation without layout error
    await gesture.moveTo(tester.getCenter(find.byType(BounceCards)));
    await tester.pump(const Duration(milliseconds: 180));
    await gesture.moveTo(Offset.zero);
    await tester.pump(const Duration(milliseconds: 250));

    expect(find.byType(FuzzyText), findsOneWidget);
    expect(find.byType(BounceCards), findsOneWidget);
  });

  testWidgets('BitsCalendar switches month and year views cleanly',
      (tester) async {
    DateTime? picked;
    await tester.pumpWidget(
      wrap(
        BitsCalendar(
          initialMonth: DateTime(2026, 11),
          onDateSelected: (d) => picked = d,
        ),
      ),
    );

    expect(find.text('November'), findsOneWidget);
    expect(find.text('2026'), findsOneWidget);

    // Click year header -> decade grid
    await tester.tap(find.text('2026'));
    await tester.pumpAndSettle();
    expect(find.text('2020'), findsOneWidget);

    // Pick year 2020 -> transitions to 12-month grid
    await tester.tap(find.text('2020'));
    await tester.pumpAndSettle();
    expect(find.text('Mar'), findsOneWidget);

    // Pick Mar -> transitions back to March 2020 day grid
    await tester.tap(find.text('Mar'));
    await tester.pumpAndSettle();
    expect(find.text('March'), findsOneWidget);
    expect(find.text('2020'), findsOneWidget);

    await tester.tap(find.text('15').first);
    await tester.pump();
    expect(picked, DateTime(2020, 3, 15));
  });

  testWidgets('BitsNumberInput, BitsRangeSlider, BitsMultiSelect, and Pagination',
      (tester) async {
    double count = 5;
    RangeValues range = const RangeValues(20, 80);
    Set<String> tags = {'a'};
    int page = 1;

    await tester.pumpWidget(
      wrap(
        StatefulBuilder(
          builder: (context, setState) => SizedBox(
            width: 480,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                BitsNumberInput(
                  value: count,
                  min: 0,
                  max: 10,
                  onChanged: (v) => setState(() => count = v),
                ),
                BitsRangeSlider(
                  values: range,
                  onChanged: (v) => setState(() => range = v),
                ),
                BitsMultiSelect<String>(
                  selectedValues: tags,
                  options: const [
                    BitsSelectOption(value: 'a', label: 'Alpha'),
                    BitsSelectOption(value: 'b', label: 'Beta'),
                  ],
                  onChanged: (v) => setState(() => tags = v),
                ),
                BitsPagination(
                  currentPage: page,
                  totalPages: 20,
                  showQuickJumper: true,
                  onPageChanged: (p) => setState(() => page = p),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    // Increment number input
    await tester.tap(find.byIcon(Icons.add_rounded));
    await tester.pump();
    expect(count, 6);

    // Ellipsis forward jump (+5)
    await tester.tap(find.text('•••'));
    await tester.pump();
    expect(page, 6);
  });

  testWidgets('AI, Infinite Canvas, Workflow Editor, and Micro-Widgets render cleanly',
      (tester) async {
    String? submitted;
    await tester.pumpWidget(
      BitsTheme(
        data: BitsThemeData.light(preset: BitsColorPreset.vercel),
        child: MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  AiPromptComposer(
                    placeholder: 'Ask anything...',
                    onSend: (v) => submitted = v,
                  ),
                  const AiThinkingBlock(
                    durationLabel: '1.2s',
                    steps: ['Plan', 'Verify'],
                  ),
                  SizedBox(
                    width: 480,
                    height: 240,
                    child: BitsInfiniteCanvas(
                      items: const [
                        CanvasItem(
                          id: 'n1',
                          position: Offset(40, 40),
                          size: Size(140, 80),
                          child: CanvasStickyNote(initialText: 'Canvas note'),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(
                    width: 480,
                    height: 240,
                    child: BitsWorkflowEditor(
                      nodes: [
                        WorkflowNode(
                          id: 'w1',
                          title: 'Start',
                          type: WorkflowNodeType.trigger,
                          position: Offset(20, 60),
                        ),
                        WorkflowNode(
                          id: 'w2',
                          title: 'Finish',
                          type: WorkflowNodeType.output,
                          position: Offset(240, 60),
                        ),
                      ],
                      edges: [
                        WorkflowEdge(id: 'e1', sourceId: 'w1', targetId: 'w2'),
                      ],
                    ),
                  ),
                  const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      BitsClockWidget(city: 'Zurich', width: 205, dialSize: 100),
                      SizedBox(width: 12),
                      BitsSparklineCard(
                        label: 'Installs',
                        value: '18,420',
                        delta: '+24%',
                        width: 210,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );

    await tester.pump(const Duration(milliseconds: 120));
    expect(find.byType(AiPromptComposer), findsOneWidget);
    expect(find.byType(AiThinkingBlock), findsOneWidget);
    expect(find.byType(BitsInfiniteCanvas), findsOneWidget);
    expect(find.byType(BitsWorkflowEditor), findsOneWidget);
    expect(find.byType(BitsClockWidget), findsOneWidget);
    expect(find.byType(BitsSparklineCard), findsOneWidget);
    expect(submitted, isNull);
  });

  testWidgets('React Bits & Aceternity UI 1:1 components render and respond',
      (tester) async {
    await tester.pumpWidget(
      BitsTheme(
        data: BitsThemeData.dark(preset: BitsColorPreset.vercel),
        child: MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const SplitFlapText(text: 'BITS', length: 4),
                  const SloshGauge(value: 64),
                  const SizedBox(
                    width: 280,
                    height: 360,
                    child: LanyardCard(width: 160, height: 220, bandLength: 80),
                  ),
                  Card3DContainer(
                    child: Card3DBody(
                      width: 260,
                      child: const Card3DItem(
                        translateZ: 40,
                        child: Text('Float 3D'),
                      ),
                    ),
                  ),
                  const EvervaultCard(text: 'hover', width: 220, height: 220),
                  const Pin3D(
                    title: '/bits',
                    width: 220,
                    height: 160,
                    child: Text('Pinned'),
                  ),
                  MovingBorderButton(
                    label: 'Orbit CTA',
                    onPressed: () {},
                  ),
                  const CompareSlider(
                    width: 320,
                    height: 180,
                    firstChild: ColoredBox(color: Colors.black),
                    secondChild: ColoredBox(color: Colors.blueGrey),
                  ),
                  const SizedBox(
                    width: 360,
                    height: 220,
                    child: LampContainer(child: Text('Lamp')),
                  ),
                  const SizedBox(
                    width: 360,
                    height: 180,
                    child: BackgroundRippleGrid(autoRipple: false),
                  ),
                  const SizedBox(
                    width: 360,
                    height: 180,
                    child: MeteorsBackground(count: 6),
                  ),
                  const TextGenerateEffect(words: 'Hello Aceternity'),
                  const FlipWords(words: ['fast', 'fluid']),
                ],
              ),
            ),
          ),
        ),
      ),
    );

    await tester.pump(const Duration(milliseconds: 160));
    expect(find.byType(SplitFlapText), findsOneWidget);
    expect(find.byType(SloshGauge), findsOneWidget);
    expect(find.byType(LanyardCard), findsOneWidget);
    expect(find.byType(Card3DContainer), findsOneWidget);
    expect(find.byType(EvervaultCard), findsOneWidget);
    expect(find.byType(Pin3D), findsOneWidget);
    expect(find.byType(MovingBorderButton), findsOneWidget);
    expect(find.byType(CompareSlider), findsOneWidget);
    expect(find.byType(LampContainer), findsOneWidget);
    expect(find.byType(BackgroundRippleGrid), findsOneWidget);
    expect(find.byType(MeteorsBackground), findsOneWidget);
    expect(find.byType(TextGenerateEffect), findsOneWidget);
    expect(find.byType(FlipWords), findsOneWidget);
  });

  testWidgets('P0/P1 Aceternity expansion and P2 Micro physics widgets render cleanly',
      (tester) async {
    await tester.pumpWidget(
      BitsTheme(
        data: BitsThemeData.dark(preset: BitsColorPreset.vercel),
        child: MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const SizedBox(
                    width: 360,
                    height: 180,
                    child: AceternityBackgroundBeams(beamCount: 8),
                  ),
                  const SizedBox(
                    width: 360,
                    height: 140,
                    child: SparklesCore(particleDensity: 24),
                  ),
                  const SizedBox(
                    width: 360,
                    height: 140,
                    child: VortexBackground(particleCount: 30),
                  ),
                  const SizedBox(
                    width: 360,
                    height: 140,
                    child: AceternitySpotlight(dualBeam: true),
                  ),
                  const SizedBox(
                    width: 480,
                    height: 240,
                    child: WorldMap(showPulse: true),
                  ),
                  const GlareCard(
                    width: 240,
                    height: 200,
                    child: Text('Linear Foil'),
                  ),
                  const HoldButton(label: 'Hold'),
                  SquishSwitch(value: true, onChanged: (_) {}),
                  SpringCheck(value: true, label: 'Done', onChanged: (_) {}),
                  const TearTicket(width: 280),
                  CometDial(value: 0.5, onChanged: (_) {}),
                  PulseHeart(liked: true, count: 42, onChanged: (_) {}),
                  PeekRating(rating: 4, onChanged: (_) {}),
                  const FlipCard(
                    width: 180,
                    height: 120,
                    front: Text('Front'),
                    back: Text('Back'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );

    await tester.pump(const Duration(milliseconds: 160));
    expect(find.byType(AceternityBackgroundBeams), findsOneWidget);
    expect(find.byType(SparklesCore), findsOneWidget);
    expect(find.byType(VortexBackground), findsOneWidget);
    expect(find.byType(AceternitySpotlight), findsOneWidget);
    expect(find.byType(WorldMap), findsOneWidget);
    expect(find.byType(GlareCard), findsOneWidget);
    expect(find.byType(HoldButton), findsOneWidget);
    expect(find.byType(SquishSwitch), findsOneWidget);
    expect(find.byType(SpringCheck), findsOneWidget);
    expect(find.byType(TearTicket), findsOneWidget);
    expect(find.byType(CometDial), findsOneWidget);
    expect(find.byType(PulseHeart), findsOneWidget);
    expect(find.byType(PeekRating), findsOneWidget);
    expect(find.byType(FlipCard), findsOneWidget);
  });

  testWidgets('BitsTheme locale switches BitsCalendar between EN and ZH',
      (tester) async {
    await tester.pumpWidget(
      BitsTheme(
        data: BitsThemeData.light(locale: BitsLocale.zh),
        child: MaterialApp(
          home: Scaffold(
            body: Center(
              child: BitsCalendar(initialMonth: DateTime(2026, 11)),
            ),
          ),
        ),
      ),
    );
    expect(find.text('11月'), findsOneWidget);
    expect(find.text('今天'), findsOneWidget);
    expect(find.text('日'), findsOneWidget);

    await tester.pumpWidget(
      BitsTheme(
        data: BitsThemeData.light(locale: BitsLocale.en),
        child: MaterialApp(
          home: Scaffold(
            body: Center(
              child: BitsCalendar(initialMonth: DateTime(2026, 11)),
            ),
          ),
        ),
      ),
    );
    expect(find.text('November'), findsOneWidget);
    expect(find.text('Today'), findsOneWidget);
    expect(find.text('Su'), findsOneWidget);
  });

  testWidgets('BitsIcon renders all 60 animated icons across 6 styles cleanly',
      (tester) async {
    expect(BitsIcons.all.length, 60);

    // Ensure unique IDs across the entire icon catalog.
    final ids = BitsIcons.all.map((e) => e.id).toSet();
    expect(ids.length, 60);

    final controller = BitsIconController();
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      BitsTheme(
        data: BitsThemeData.light(),
        child: MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Wrap(
                    spacing: 4,
                    runSpacing: 4,
                    children: [
                      for (final icon in BitsIcons.all)
                        BitsIcon(
                          icon,
                          size: 28,
                          progress: 0.45,
                        ),
                    ],
                  ),
                  Wrap(
                    spacing: 6,
                    children: [
                      for (final style in BitsIconStyle.values)
                        BitsIcon(
                          BitsIcons.bell,
                          size: 32,
                          style: style,
                          stroke: BitsIconStroke.bold,
                          trigger: BitsIconTrigger.manual,
                          controller: style == BitsIconStyle.wiredOutline
                              ? controller
                              : null,
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );

    await tester.pump();
    controller.scrubTo(0.6);
    await tester.pump();
    expect(controller.progress, closeTo(0.6, 0.001));

    controller.play(fromStart: true);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 220));
    expect(controller.progress, greaterThan(0.0));
  });

  testWidgets('FakeBitsLogo and FakeBitsWordmark render all variants cleanly',
      (tester) async {
    await tester.pumpWidget(
      BitsTheme(
        data: BitsThemeData.light(),
        child: const MaterialApp(
          home: Scaffold(
            body: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  FakeBitsLogo(size: 48, variant: FakeBitsLogoVariant.framed),
                  FakeBitsLogo(size: 32, variant: FakeBitsLogoVariant.bare),
                  FakeBitsLogo(
                    size: 24,
                    variant: FakeBitsLogoVariant.monochrome,
                  ),
                  FakeBitsWordmark(showTagline: true),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    expect(find.byType(FakeBitsLogo), findsNWidgets(4));
    expect(find.byType(FakeBitsWordmark), findsOneWidget);
    expect(find.text('Fake'), findsOneWidget);
    expect(find.text('Bits'), findsOneWidget);
  });

  testWidgets(
      'BitsDataTable avoids hover bg on static rows and never flashes dark mid-hover',
      (tester) async {
    final lightTheme = BitsThemeData.light(preset: BitsColorPreset.vercel);

    // 1. Static read-only table (onRowTap == null, selectable == false): no hover fill
    await tester.pumpWidget(
      BitsTheme(
        data: lightTheme,
        child: MaterialApp(
          home: Scaffold(
            body: Center(
              child: SizedBox(
                width: 480,
                child: BitsDataTable<String>(
                  rows: const ['Alpha', 'Beta'],
                  columns: [
                    BitsTableColumn<String>(
                      id: 'name',
                      label: 'Name',
                      cellBuilder: (_, s) => Text(s),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );

    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: Offset.zero);
    addTearDown(mouse.removePointer);

    await mouse.moveTo(tester.getCenter(find.text('Alpha')));
    await tester.pump(const Duration(milliseconds: 55));

    final staticRowContainer = tester.widget<AnimatedContainer>(
      find
          .ancestor(
            of: find.text('Alpha'),
            matching: find.byType(AnimatedContainer),
          )
          .first,
    );
    final staticBg = (staticRowContainer.decoration! as BoxDecoration).color!;
    expect(staticBg.a, equals(0.0));

    // 2. Interactive table: mid-transition color preserves light hover RGB (no black lerp flash)
    await tester.pumpWidget(
      BitsTheme(
        data: lightTheme,
        child: MaterialApp(
          home: Scaffold(
            body: Center(
              child: SizedBox(
                width: 480,
                child: BitsDataTable<String>(
                  rows: const ['Gamma'],
                  onRowTap: (_) {},
                  columns: [
                    BitsTableColumn<String>(
                      id: 'name',
                      label: 'Name',
                      cellBuilder: (_, s) => Text(s),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );

    await mouse.moveTo(Offset.zero);
    await tester.pumpAndSettle();
    await mouse.moveTo(tester.getCenter(find.text('Gamma')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 55));

    final animatedBox = tester.widget<Container>(
      find
          .descendant(
            of: find
                .ancestor(
                  of: find.text('Gamma'),
                  matching: find.byType(AnimatedContainer),
                )
                .first,
            matching: find.byType(Container),
          )
          .first,
    );
    final midColor = (animatedBox.decoration! as BoxDecoration).color!;
    // Target is light surfaceHover (#EAEAEA): RGB must stay bright (>= 0.85), never dipping dark
    expect(midColor.r, greaterThan(0.85));
    expect(midColor.g, greaterThan(0.85));
    expect(midColor.b, greaterThan(0.85));
  });

  testWidgets('Expanded Neural AI suite (19 components) renders cleanly',
      (tester) async {
    tester.view.physicalSize = const Size(1280, 960);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(
      BitsTheme(
        data: BitsThemeData.dark(preset: BitsColorPreset.linear),
        child: MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  const AiLiveOrbHUD(
                    state: AiOrbPresenceState.vision,
                    subtitle: 'Inspecting shader uniforms...',
                  ),
                  const SizedBox(height: 16),
                  const AiAgentOrchestrator(
                    goal: 'Verify multi-agent topology',
                    agents: [
                      AiAgentNode(
                        id: 'a1',
                        name: 'Planner',
                        role: 'Architect',
                        status: AiAgentNodeStatus.completed,
                        currentTask: 'Done',
                        tokensUsed: 1200,
                        latencyMs: 320,
                        logs: ['Planned'],
                      ),
                      AiAgentNode(
                        id: 'a2',
                        name: 'Coder',
                        role: 'Engineer',
                        status: AiAgentNodeStatus.executing,
                        currentTask: 'Building',
                        tokensUsed: 2400,
                        latencyMs: 540,
                        logs: ['Compiling'],
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  AiArtifactCanvas(
                    title: 'Demo Artifact',
                    versions: [
                      AiArtifactVersion(
                        versionLabel: 'v1',
                        summary: 'Initial',
                        code: 'void main() {}',
                        previewBuilder: (_) => const Text('Preview'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  const AiDiffReviewer(
                    filename: 'main.dart',
                    hunks: [
                      AiDiffHunk(
                        id: 'h1',
                        header: '@@ -1,1 +1,2 @@',
                        lines: [
                          AiDiffLine(
                            kind: AiDiffLineKind.removed,
                            oldLineNumber: 1,
                            content: 'old();',
                          ),
                          AiDiffLine(
                            kind: AiDiffLineKind.added,
                            newLineNumber: 1,
                            content: 'updated();',
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  const AiApprovalGate(
                    actionTitle: 'Deploy Web Build',
                    command: 'flutter build web --release',
                    riskLevel: AiRiskLevel.high,
                    impacts: [
                      AiApprovalImpactItem(
                        label: 'Pages',
                        detail: 'Publishes static site',
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  const AiResearchCitationPanel(
                    query: 'Impeller shaders',
                    sourcesScanned: 12,
                    claims: [
                      AiGroundedClaim(
                        claim: 'Compiles ahead of time.',
                        sourceIndices: [1],
                        confidence: 0.96,
                      ),
                    ],
                    sources: [
                      AiResearchSource(
                        index: 1,
                        title: 'Flutter Shaders',
                        domain: 'docs.flutter.dev',
                        snippet: 'FragmentProgram AOT compilation.',
                        relevance: 0.98,
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  const AiMemoryVault(
                    entries: [
                      AiMemoryEntry(
                        id: 'mem1',
                        title: 'Zero Deps',
                        content: 'No external packages.',
                        scope: AiMemoryScope.global,
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  const AiPromptTemplateLab(
                    template: 'Review {{target}} as {{role}}.',
                    variables: [
                      AiPromptVariable(
                        key: 'target',
                        label: 'Target',
                        value: 'AI Suite',
                        presets: ['AI Suite', 'Shaders'],
                      ),
                      AiPromptVariable(
                        key: 'role',
                        label: 'Role',
                        value: 'Architect',
                        presets: ['Architect'],
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  const AiQuickRewriteBar(),
                  const SizedBox(height: 12),
                  const Wrap(
                    spacing: 8,
                    children: [
                      AiTokenSpeedMeter(),
                      AiConfidencePill(score: 0.92),
                    ],
                  ),
                  const SizedBox(height: 12),
                  const AiSlashCommandPalette(maxHeight: 180),
                  const SizedBox(height: 16),
                  const AiThinkingBlock(
                    isThinking: true,
                    initialViewMode: AiThinkingViewMode.neuralMap,
                    initiallyExpanded: true,
                    steps: ['Step 1', 'Step 2', 'Step 3'],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );

    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));

    expect(find.byType(AiLiveOrbHUD), findsOneWidget);
    expect(find.byType(AiAgentOrchestrator), findsOneWidget);
    expect(find.byType(AiArtifactCanvas), findsOneWidget);
    expect(find.byType(AiDiffReviewer), findsOneWidget);
    expect(find.byType(AiApprovalGate), findsOneWidget);
    expect(find.byType(AiResearchCitationPanel), findsOneWidget);
    expect(find.byType(AiMemoryVault), findsOneWidget);
    expect(find.byType(AiPromptTemplateLab), findsOneWidget);
    expect(find.byType(AiQuickRewriteBar), findsOneWidget);
    expect(find.byType(AiTokenSpeedMeter), findsOneWidget);
    expect(find.byType(AiConfidencePill), findsOneWidget);
    expect(find.byType(AiSlashCommandPalette), findsOneWidget);
    expect(find.byType(AiThinkingBlock), findsOneWidget);
  });

  testWidgets(
      'BitsCommandPalette scrolls smoothly across 160+ grouped items without jumping',
      (tester) async {
    BitsCommandItem? chosen;
    final items = List<BitsCommandItem>.generate(
      162,
      (i) => BitsCommandItem(
        id: 'cmd_$i',
        title: 'Component $i',
        subtitle: 'Interactive demo item #$i',
        group: 'Group ${i ~/ 15}',
        icon: Icons.widgets_outlined,
        onSelect: () {},
      ),
    );

    await tester.pumpWidget(
      BitsTheme(
        data: BitsThemeData.dark(preset: BitsColorPreset.linear),
        child: MaterialApp(
          home: Scaffold(
            body: Center(
              child: BitsCommandPalette(
                items: items,
                onItemSelected: (item) => chosen = item,
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();

    // Drag-scroll smoothly downward multiple times and verify monotonic offset
    final listFinder = find.byType(ListView);
    expect(listFinder, findsOneWidget);
    final scrollable = tester.state<ScrollableState>(
      find.descendant(of: listFinder, matching: find.byType(Scrollable)),
    );

    await tester.drag(listFinder, const Offset(0, -320));
    await tester.pump(const Duration(milliseconds: 50));
    final offset1 = scrollable.position.pixels;
    expect(offset1, greaterThan(100));

    await tester.drag(listFinder, const Offset(0, -320));
    await tester.pump(const Duration(milliseconds: 50));
    final offset2 = scrollable.position.pixels;
    expect(offset2, greaterThan(offset1));

    // Keyboard down + Enter selects exact item #1 cleanly (no index corruption)
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.pump(const Duration(milliseconds: 150));
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pump();
    expect(chosen?.id, equals('cmd_1'));
  });
}
