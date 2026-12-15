import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:omranha/ads/ad_service.dart';
import 'package:omranha/ads/fake_ad_service.dart';
import 'package:omranha/l10n/gen/app_localizations.dart';
import 'package:omranha/ui/manager_picker_sheet.dart';
import 'package:omranha/ui/upgrade_sheet.dart';

import '../helpers.dart';

Widget _wrap(Widget child, {Locale locale = const Locale('ar')}) {
  return MaterialApp(
    locale: locale,
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    theme: ThemeData(useMaterial3: true, fontFamily: 'Cairo'),
    home: Scaffold(body: child),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadCairo);

  late FakeAdService ads;

  setUp(() {
    ads = FakeAdService();
  });

  group('Phase B3: Manager Assignment & Building Sheet', () {
    testWidgets('UpgradeSheet displays manager slot and opens manager picker', (t) async {
      await setScreen(t, 360, 640, dpr: 2);
      final (assets, _) = await loadStageAssets(t, stages: [1], scale: 0.25);
      final engine = newEngine(seed: 5);

      await t.pumpWidget(_wrap(
        UpgradeSheet(
          engine: engine,
          assets: assets[0]!,
          lane: 0,
          onClose: () {},
          ads: ads,
        ),
      ));
      await t.pumpAndSettle();

      // No manager assigned initially
      expect(find.byKey(const ValueKey('sheet-manager-assign-0')), findsOneWidget);

      // Tap assign button to open picker
      await t.tap(find.byKey(const ValueKey('sheet-manager-assign-0')));
      await t.pumpAndSettle();

      expect(find.byType(ManagerPickerSheet), findsOneWidget);
      expect(find.byKey(const ValueKey('picker-item-baker')), findsOneWidget);

      // Tap assign for baker
      await t.tap(find.byKey(const ValueKey('manager-picker-assign-baker')));
      await t.pumpAndSettle();

      // Picker is closed and manager is assigned to lane 0
      expect(find.byType(ManagerPickerSheet), findsNothing);
      expect(engine.s.assignedManagers[0], 'baker');
      expect(find.byKey(const ValueKey('sheet-manager-assigned-0')), findsOneWidget);

      // Unassign: tap the manager of the sheet, the picker offers "unassign" for the manager that stands here
      await t.tap(find.byKey(const ValueKey('sheet-manager-assigned-0')));
      await t.pumpAndSettle();
      await t.tap(find.byKey(const ValueKey('manager-picker-unassign-baker')));
      await t.pumpAndSettle();

      expect(engine.s.assignedManagers[0], isNull);
      expect(find.byKey(const ValueKey('sheet-manager-assign-0')), findsOneWidget);
    });

    testWidgets('One manager to one building constraint and swapping', (t) async {
      await setScreen(t, 360, 640, dpr: 2);
      final (assets, _) = await loadStageAssets(t, stages: [1], scale: 0.25);
      final engine = newEngine(seed: 5);

      // Assign merchant to building 0
      engine.assignManager('merchant', 0);
      expect(engine.s.assignedManagers[0], 'merchant');

      // Open sheet for building 1 (must be built)
      engine.s.levels[1] = 1;

      await t.pumpWidget(_wrap(
        UpgradeSheet(
          engine: engine,
          assets: assets[0]!,
          lane: 1,
          onClose: () {},
          ads: ads,
        ),
      ));
      await t.pumpAndSettle();

      // Building 1 has no manager
      expect(find.byKey(const ValueKey('sheet-manager-assign-1')), findsOneWidget);
      await t.tap(find.byKey(const ValueKey('sheet-manager-assign-1')));
      await t.pumpAndSettle();

      // Picker shows swap button for merchant
      expect(find.byKey(const ValueKey('manager-picker-swap-merchant')), findsOneWidget);

      // Tap swap
      await t.tap(find.byKey(const ValueKey('manager-picker-swap-merchant')));
      await t.pumpAndSettle();

      // Merchant moved to building 1 and unassigned from building 0
      expect(engine.s.assignedManagers[0], isNull);
      expect(engine.s.assignedManagers[1], 'merchant');
    });

    testWidgets('Auto-collect operates only when eligible, unlocked and manager assigned', (t) async {
      await setScreen(t, 360, 640, dpr: 2);
      final (assets, _) = await loadStageAssets(t, stages: [1, 2], scale: 0.25);
      final engine = newEngine(seed: 5);

      // Start stage 2 (town)
      engine.startStage(1);
      expect(engine.stage, 1);
      engine.s.levels[0] = 1;

      var activated = false;

      await t.pumpWidget(_wrap(
        UpgradeSheet(
          engine: engine,
          assets: assets[1]!,
          lane: 0,
          onClose: () {},
          ads: ads,
          onActivateAutoCollect: (lane) async {
            activated = true;
            engine.unlockAutoCollect(lane);
          },
        ),
      ));
      await t.pumpAndSettle();

      // Not unlocked yet -> activate button is shown
      expect(find.byKey(const ValueKey('sheet-activate-auto-0')), findsOneWidget);

      // But needs manager to activate
      expect(engine.isAutoActive(0), isFalse);

      // Assign manager
      engine.assignManager('foreman', 0);
      await t.pumpAndSettle();

      // Now activate button can be pressed
      await t.tap(find.byKey(const ValueKey('sheet-activate-auto-0')));
      await t.pumpAndSettle();

      expect(activated, isTrue);
      expect(engine.isAutoUnlocked(0), isTrue);
      expect(engine.isAutoActive(0), isTrue);

      // Unassign manager -> auto-collect becomes inactive
      engine.unassignManager(0);
      await t.pumpAndSettle();

      expect(engine.isAutoUnlocked(0), isTrue);
      expect(engine.isAutoActive(0), isFalse);
    });

    testWidgets('UpgradeSheet and ManagerPickerSheet fit on 320x568 and 360x640 without overflows', (t) async {
      for (final size in [const Size(320, 568), const Size(360, 640)]) {
        for (final loc in ['ar', 'en', 'tr']) {
          await setScreen(t, size.width, size.height, dpr: 2);
          final (assets, _) = await loadStageAssets(t, stages: [1], scale: 0.25);
          final engine = newEngine(seed: 5);

          engine.assignManager('baker', 0);

          await t.pumpWidget(_wrap(
            UpgradeSheet(
              engine: engine,
              assets: assets[0]!,
              lane: 0,
              onClose: () {},
              ads: ads,
            ),
            locale: Locale(loc),
          ));
          await t.pumpAndSettle();

          expect(t.takeException(), isNull);

          // Open picker
          await t.tap(find.byKey(const ValueKey('sheet-manager-assigned-0')));
          await t.pumpAndSettle();

          expect(t.takeException(), isNull);
          expect(find.byType(ManagerPickerSheet), findsOneWidget);

          // Close picker via close button
          await t.tap(find.byKey(const ValueKey('manager-picker-close-button')));
          await t.pumpAndSettle();

          expect(find.byType(ManagerPickerSheet), findsNothing);
        }
      }
    });
  });
}
