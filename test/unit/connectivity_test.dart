import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:omranha/game/connectivity.dart';
import 'package:omranha/l10n/gen/app_localizations.dart';
import 'package:omranha/ui/connectivity_gate.dart';

ConnectivityMonitor monitorWith(FakeConnectivityChecker f, Clock c, {Future<void> Function()? before}) =>
    ConnectivityMonitor(checker: f, cfg: const ConnectivityConfig(graceSeconds: 8, pollSeconds: 12, retrySeconds: 4), onBeforePause: before, clock: c.now);

class Clock {
  DateTime t = DateTime(2026, 12, 11, 10);
  DateTime now() => t;
  void advance(int s) => t = t.add(Duration(seconds: s));
}

void main() {
  test('config file parses and has the plan numbers', () {
    final c = ConnectivityConfig.fromString(File('assets/config/connectivity.json').readAsStringSync());
    expect(c.graceSeconds, greaterThan(0));
    expect(c.retrySeconds, lessThanOrEqualTo(c.pollSeconds));
    expect(c.hosts, isNotEmpty);
  });

  test('always-online fake: launch is never blocked', () async {
    final m = monitorWith(FakeConnectivityChecker(), Clock());
    await m.check();
    expect(m.blocked, isFalse);
    expect(m.hasBeenOnline, isTrue);
  });

  test('offline at launch: blocked at once, no grace, game not allowed; recovers on retry', () async {
    final f = FakeConnectivityChecker(online: false);
    final m = monitorWith(f, Clock());
    await m.check();
    expect(m.blocked, isTrue);
    expect(m.hasBeenOnline, isFalse);
    f.online = true;
    await m.check();
    expect(m.blocked, isFalse);
    expect(m.hasBeenOnline, isTrue);
  });

  test('drop during play: saves, then pauses only after the grace time; recovery unblocks', () async {
    final f = FakeConnectivityChecker();
    final c = Clock();
    var saved = 0;
    final m = monitorWith(f, c, before: () async => saved++);
    await m.check();
    f.online = false;
    c.advance(12);
    await m.poll();
    expect(m.blocked, isFalse, reason: 'inside the grace time');
    expect(m.dropPending, isTrue);
    expect(saved, 0);
    c.advance(5);
    await m.poll();
    expect(m.blocked, isFalse);
    c.advance(4);
    await m.poll(); // 9 s after the first failed probe
    expect(m.blocked, isTrue);
    expect(saved, 1, reason: 'saved exactly once before pausing');
    c.advance(4);
    await m.poll();
    expect(saved, 1);
    f.online = true;
    c.advance(4);
    await m.poll();
    expect(m.blocked, isFalse);
    expect(m.dropPending, isFalse);
  });

  test('a short blip inside the grace time never pauses the game', () async {
    final f = FakeConnectivityChecker();
    final c = Clock();
    final m = monitorWith(f, c);
    await m.check();
    f.online = false;
    c.advance(12);
    await m.poll();
    f.online = true;
    c.advance(4);
    await m.poll();
    expect(m.blocked, isFalse);
    expect(m.dropPending, isFalse);
  });

  test('a throwing checker counts as offline', () async {
    final m = ConnectivityMonitor(checker: _Throwing(), clock: Clock().now);
    await m.check();
    expect(m.blocked, isTrue);
  });

  Widget host(ConnectivityMonitor m, {Locale locale = const Locale('en')}) => MaterialApp(
        locale: locale,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: ConnectivityGate(monitor: m, child: const Scaffold(body: Center(child: _Ticking()))),
      );

  testWidgets('gate: offline launch shows the screen, never builds the game; Retry opens it', (tester) async {
    final f = FakeConnectivityChecker(online: false);
    final m = monitorWith(f, Clock());
    await m.check();
    await tester.pumpWidget(host(m));
    expect(find.byKey(const ValueKey('offlineGate')), findsOneWidget);
    expect(find.byType(_Ticking), findsNothing);
    final retry = tester.getRect(find.byKey(const ValueKey('offlineRetry')));
    expect(retry.height, greaterThanOrEqualTo(48));
    expect(retry.width, greaterThanOrEqualTo(48));
    f.online = true;
    await tester.tap(find.byKey(const ValueKey('offlineRetry')));
    await tester.pump();
    await tester.pump();
    expect(find.byKey(const ValueKey('offlineGate')), findsNothing);
    expect(find.byType(_Ticking), findsOneWidget);
    m.dispose();
  });

  testWidgets('gate: drop during play mutes the game tickers behind the screen, recovery resumes them', (tester) async {
    final f = FakeConnectivityChecker();
    final c = Clock();
    final m = monitorWith(f, c);
    await m.check();
    await tester.pumpWidget(host(m));
    final st = tester.state<_TickingState>(find.byType(_Ticking));
    await tester.pump(const Duration(seconds: 1));
    final before = st.ticks;
    expect(before, greaterThan(0));
    f.online = false;
    c.advance(12);
    await m.poll();
    c.advance(9);
    await m.poll();
    await tester.pump();
    expect(find.byKey(const ValueKey('offlineGate')), findsOneWidget);
    final frozen = st.ticks;
    await tester.pump(const Duration(seconds: 2));
    await tester.pump(const Duration(seconds: 2));
    expect(st.ticks, frozen, reason: 'paused');
    f.online = true;
    c.advance(5);
    await m.poll();
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.byKey(const ValueKey('offlineGate')), findsNothing);
    expect(st.ticks, greaterThan(frozen));
    m.dispose();
  });

  testWidgets('gate in Arabic is RTL-safe and fits 320x568', (tester) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    final m = monitorWith(FakeConnectivityChecker(online: false), Clock());
    await m.check();
    await tester.pumpWidget(host(m, locale: const Locale('ar')));
    expect(tester.takeException(), isNull);
    expect(find.text('إعادة المحاولة'), findsOneWidget);
    m.dispose();
  });
}

class _Throwing implements ConnectivityChecker {
  @override
  Future<bool> isOnline() async => throw const SocketException('x');
}

class _Ticking extends StatefulWidget {
  const _Ticking();
  @override
  State<_Ticking> createState() => _TickingState();
}

class _TickingState extends State<_Ticking> with SingleTickerProviderStateMixin {
  int ticks = 0;
  late final Ticker _t;
  @override
  void initState() {
    super.initState();
    _t = createTicker((_) => ticks++)..start();
  }

  @override
  void dispose() {
    _t.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => const Text('game');
}
