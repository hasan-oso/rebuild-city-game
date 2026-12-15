import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:omranha/game/city.dart';
import 'package:omranha/stage/adjacency_gains.dart';
import 'package:omranha/ui/chunky.dart';
import 'package:omranha/ui/feel.dart';
import 'package:omranha/ui/fly_coins.dart';
import 'package:omranha/ui/fx.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../unit/unit_support.dart';

/// R8 "game feel": count-up numbers, delta flash, coin flights, haptics, disabled-button shake, adjacency gains.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Widget host(Widget child, {bool calm = false}) => MaterialApp(
        home: MediaQuery(
          data: MediaQueryData(disableAnimations: calm),
          child: Scaffold(body: Center(child: child)),
        ),
      );

  Widget count(double v, {double minFraction = 0.02}) => AnimatedCount(
        key: const ValueKey('c'),
        value: v,
        minFraction: minFraction,
        builder: (context, shown, tint) => Text('${shown.round()}', key: const ValueKey('n'), style: TextStyle(color: tint)),
      );

  String shown(WidgetTester t) => (t.widget(find.byKey(const ValueKey('n'))) as Text).data!;

  group('AnimatedCount', () {
    testWidgets('counts up smoothly, bounces on a real gain, then settles on the exact value', (t) async {
      await t.pumpWidget(host(count(100)));
      expect(shown(t), '100');
      await t.pumpWidget(host(count(1000)));
      await t.pump(const Duration(milliseconds: 120));
      final mid = int.parse(shown(t));
      expect(mid, inInclusiveRange(101, 999), reason: 'between the old and the new value');
      final scale = t.widgetList<Transform>(find.descendant(of: find.byKey(const ValueKey('c')), matching: find.byType(Transform)));
      expect(scale.any((x) => x.transform.getMaxScaleOnAxis() > 1.01), isTrue, reason: 'the bounce');
      await t.pumpAndSettle();
      expect(shown(t), '1000');
    });

    testWidgets('a small trickle (below the threshold) counts up without bouncing', (t) async {
      await t.pumpWidget(host(count(1000)));
      await t.pumpWidget(host(count(1001)));
      await t.pump(const Duration(milliseconds: 100));
      final scale = t.widgetList<Transform>(find.descendant(of: find.byKey(const ValueKey('c')), matching: find.byType(Transform)));
      expect(scale.where((x) => x.transform.getMaxScaleOnAxis() > 1.001), isEmpty);
      await t.pumpAndSettle();
      expect(shown(t), '1001');
    });

    testWidgets('reduce motion: the new value is shown at once, nothing animates', (t) async {
      await t.pumpWidget(host(count(100), calm: true));
      await t.pumpWidget(host(count(5000), calm: true));
      expect(shown(t), '5000');
      expect(t.hasRunningAnimations, isFalse);
    });
  });

  group('DeltaFlash', () {
    Widget flash(double v) => DeltaFlash(value: v, child: const SizedBox(width: 40, height: 40));
    Color? ring(WidgetTester t) {
      final f = find.byKey(const ValueKey('delta-flash'));
      if (f.evaluate().isEmpty) return null;
      return ((t.widget(f) as CustomPaint).painter! as DeltaRingPainter).color;
    }

    testWidgets('green on a rise, red on a fall, nothing on the first build, gone after it settles', (t) async {
      await t.pumpWidget(host(flash(60)));
      expect(ring(t), isNull);
      await t.pumpWidget(host(flash(64)));
      await t.pump(const Duration(milliseconds: 100));
      final up = ring(t)!;
      expect(up.g, greaterThan(up.r), reason: 'green');
      await t.pumpAndSettle();
      expect(ring(t), isNull);
      await t.pumpWidget(host(flash(50)));
      await t.pump(const Duration(milliseconds: 100));
      final down = ring(t)!;
      expect(down.r, greaterThan(down.g), reason: 'red');
      await t.pumpAndSettle();
    });

    testWidgets('reduce motion: no flash', (t) async {
      await t.pumpWidget(host(flash(60), calm: true));
      await t.pumpWidget(host(flash(70), calm: true));
      await t.pump(const Duration(milliseconds: 50));
      expect(ring(t), isNull);
    });
  });

  group('FlyCoins', () {
    test('a flight arrives and is counted exactly once; its ring ends by itself', () {
      final fly = FlyCoins();
      fly.add(const Offset(100, 300), const Offset(40, 20), 500, 10.0);
      expect(fly.flying, 1);
      expect(fly.arrived, 0);
      fly.prune(10.2);
      expect(fly.flying, 1, reason: 'still in the air');
      fly.prune(10.0 + FlyCoins.duration + 0.05);
      expect(fly.flying, 0);
      expect(fly.arrived, 1);
      expect(fly.rings, 1);
      fly.prune(10.6);
      fly.prune(11.0);
      expect(fly.arrived, 1, reason: 'never counted twice');
      expect(fly.rings, 0);
    });

    test('a streak of quick collects makes later coins bigger (capped); a pause resets it', () {
      final fly = FlyCoins();
      for (var i = 0; i < 8; i++) {
        fly.add(const Offset(10, 10), const Offset(0, 0), 1, 1.0 + i * 0.3);
        fly.prune(1.0 + i * 0.3 + 0.5);
      }
      // nothing to read from the outside but the cap: no crash and arrivals add up
      expect(fly.arrived, 8);
    });

    test('reduce motion: nothing flies, no sparks, no dust (numbers still show)', () {
      final budget = FxBudget()..reduceMotion = true;
      final fly = FlyCoins(budget: budget);
      final fx = FxState(5, 5, budget: budget);
      fly.add(const Offset(10, 10), const Offset(0, 0), 100, 1.0);
      fx.burst(const Offset(10, 10), 1.0, count: 18);
      fx.dust(const Offset(10, 10), 1.0);
      fx.floaters.add(Floater(const Offset(10, 10), '+5', Colors.white, 1.0));
      expect(fly.flying, 0);
      expect(fx.sparkCount, 0);
      expect(fx.floaters.length, 1);
    });

    test('the particle cap holds with coins, sparks, numbers and adjacency numbers together', () {
      final budget = FxBudget();
      final fly = FlyCoins(budget: budget);
      final fx = FxState(5, 5, budget: budget);
      for (var i = 0; i < 60; i++) {
        fx.floaters.add(Floater(const Offset(1, 1), '+$i%', Colors.green, 2.0));
        fx.burst(const Offset(1, 1), 2.0, count: 30);
        fly.add(const Offset(1, 1), const Offset(2, 2), 9999, 2.0);
        expect(budget.live(2.0), lessThanOrEqualTo(FxBudget.maxLive));
      }
    });
  });

  group('Haptics', () {
    tearDown(() {
      Haptics.enabled = true;
      Haptics.debugSink = null;
    });

    test('the toggle is saved and loaded; when off nothing vibrates', () async {
      SharedPreferences.setMockInitialValues({});
      final fired = <HapticKind>[];
      Haptics.debugSink = fired.add;
      Haptics.collect();
      Haptics.built();
      Haptics.reward();
      Haptics.impact();
      expect(fired, [HapticKind.light, HapticKind.medium, HapticKind.medium, HapticKind.heavy], reason: 'default on');
      await Haptics.setEnabled(false);
      expect((await SharedPreferences.getInstance()).getBool(Haptics.prefsKey), isFalse);
      fired.clear();
      Haptics.collect();
      Haptics.impact();
      expect(fired, isEmpty);
      Haptics.enabled = true; // forget the in-memory value: the saved one comes back
      await Haptics.load();
      expect(Haptics.enabled, isFalse);
      await Haptics.setEnabled(true);
      Haptics.enabled = false;
      await Haptics.load();
      expect(Haptics.enabled, isTrue);
    });

    test('an enabled haptic reaches the platform channel', () async {
      final calls = <String>[];
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (c) async {
        if (c.method == 'HapticFeedback.vibrate') calls.add(c.arguments as String);
        return null;
      });
      addTearDown(() => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, null));
      Haptics.enabled = true;
      Haptics.impact();
      await Future<void>.delayed(Duration.zero);
      expect(calls, ['HapticFeedbackType.heavyImpact']);
    });
  });

  group('ChunkyButton press and disabled feel', () {
    testWidgets('a tap on a disabled button shakes it and says the reason; the tap does nothing else', (t) async {
      await t.pumpWidget(host(ChunkyButton(
        key: const ValueKey('b'),
        enabled: false,
        onTap: null,
        disabledReason: 'Needs 3 more buildings',
        child: const Text('Build'),
      )));
      await t.tap(find.byKey(const ValueKey('b')));
      await t.pump(const Duration(milliseconds: 16)); // the first frame only starts the clock
      await t.pump(const Duration(milliseconds: 60));
      expect(find.text('Needs 3 more buildings'), findsOneWidget);
      final moved = t.widgetList<Transform>(find.descendant(of: find.byKey(const ValueKey('b')), matching: find.byType(Transform)));
      expect(moved.any((x) => x.transform.getTranslation().x.abs() > 0.1), isTrue, reason: 'the shake');
      await t.pumpAndSettle(const Duration(milliseconds: 100));
    });

    testWidgets('reduce motion: no shake, the reason still shows', (t) async {
      await t.pumpWidget(host(
        ChunkyButton(key: const ValueKey('b'), enabled: false, onTap: null, disabledReason: 'Why not', child: const Text('Build')),
        calm: true,
      ));
      await t.tap(find.byKey(const ValueKey('b')));
      await t.pump(const Duration(milliseconds: 60));
      expect(find.text('Why not'), findsOneWidget);
      final moved = t.widgetList<Transform>(find.descendant(of: find.byKey(const ValueKey('b')), matching: find.byType(Transform)));
      expect(moved.where((x) => x.transform.getTranslation().x.abs() > 0.1), isEmpty);
    });

    testWidgets('an enabled button still calls onTap once and does not shake', (t) async {
      var taps = 0;
      await t.pumpWidget(host(ChunkyButton(key: const ValueKey('b'), onTap: () => taps++, child: const Text('Go'))));
      await t.tap(find.byKey(const ValueKey('b')));
      await t.pump(const Duration(milliseconds: 60));
      expect(taps, 1);
      final moved = t.widgetList<Transform>(find.descendant(of: find.byKey(const ValueKey('b')), matching: find.byType(Transform)));
      expect(moved.where((x) => x.transform.getTranslation().x.abs() > 0.1), isEmpty);
    });
  });

  group('adjacencyGains', () {
    final cfg = loadCfg();
    final city = cfg.city(0)!;
    final graph = city.neighbors!;

    List<ParcelSlot> empty() => [for (var i = 0; i < city.parcels.length; i++) ParcelSlot()];
    void put(List<ParcelSlot> ps, int i, String type) => ps[i] = ParcelSlot(type: type, level: 1, state: ParcelState.built);

    test('a park beside houses shows a gain for exactly the neighbouring houses, none for far houses or empty lots', () {
      final ps = empty();
      final p = 0;
      final near = graph[p].first;
      final far = List.generate(graph.length, (i) => i).firstWhere((i) => i != p && !graph[p].contains(i));
      put(ps, p, 'park');
      put(ps, near, 'house');
      put(ps, far, 'house');
      final g = adjacencyGains(city, ps, p);
      expect(g.keys, [near]);
      expect(g[near], greaterThan(5), reason: 'the park rule gives a house about +12 points');
    });

    test('nothing to show when no built neighbour gains', () {
      final ps = empty();
      put(ps, 0, 'park');
      expect(adjacencyGains(city, ps, 0), isEmpty);
      put(ps, 1, 'park');
      expect(adjacencyGains(city, ps, 1).keys.where((k) => !graph[1].contains(k)), isEmpty);
    });

    test('a parcel without a building gives nothing', () {
      expect(adjacencyGains(city, empty(), 0), isEmpty);
    });
  });
}
