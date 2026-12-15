import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:omranha/stage/stage_view.dart';

import '../helpers.dart';

/// The path a real phone takes at start-up: HomeScreen loads its own stage assets from the bundle
/// (no preloaded assets). A wrong folder name (stage0 vs stage1) once left the phone on a black
/// screen, so this exercises the real loader for every stage.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadCairo);

  Future<void> waitForStageView(WidgetTester t) async {
    for (var i = 0; i < 100; i++) {
      await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
      await t.pump(const Duration(milliseconds: 50));
      if (find.byType(StageView).evaluate().isNotEmpty) return;
    }
    fail('StageView never appeared (assets did not load)');
  }

  testWidgets('HomeScreen loads the real assets of every stage by itself', (t) async {
    await setScreen(t, 360, 800, dpr: 3);
    final engine = newEngine(seed: 3);
    final app = newApp(engine: engine);
    await t.pumpWidget(wrapHome(app));
    await t.pump();
    expect(find.text('Loading…'), findsOneWidget);
    await waitForStageView(t);
    expect(find.text('Loading…'), findsNothing);
    expect(t.takeException(), isNull);

    for (final stage in [1, 2]) {
      engine.startStage(stage);
      await t.pump();
      expect(find.byType(StageView), findsNothing, reason: 'stage ${stage + 1} is loading');
      await waitForStageView(t);
      await t.pump(const Duration(milliseconds: 300));
      expect(t.takeException(), isNull, reason: 'stage ${stage + 1}');
    }
    await t.pumpWidget(const SizedBox());
  });
}
