import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:omranha/ads/ad_service.dart';
import 'package:omranha/ads/fake_ad_service.dart';
import 'package:omranha/game/engine.dart';
import 'package:omranha/l10n/gen/app_localizations.dart';
import 'package:omranha/stage/weather_fx.dart';
import 'package:omranha/ui/disaster_banner.dart';
import 'package:omranha/ui/focus_target.dart';
import 'package:omranha/ui/home_screen.dart';
import 'package:omranha/ui/texts.dart';

import '../helpers.dart';
import 'city_ui_support.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadCairo);
  setUp(resetCameraHintForTest);

  group('Disaster & Shelter L10n Translations', () {
    test('English translations for shelter and disasters', () {
      final l = lookupAppLocalizations(const Locale('en'));
      expect(l.bld_shelter_name, 'Emergency Shelter');
      expect(l.bld_shelter_desc, contains('natural disasters'));
      expect(l.disaster_flood_name, 'Flood');
      expect(l.disaster_storm_name, 'Storm');
      expect(l.disaster_fire_name, 'Fire');
      expect(l.disaster_incident_name, 'Incident');
      expect(l.disaster_warning_flood, contains('Flood Warning'));
      expect(l.disaster_warning_storm, contains('Storm Warning'));
      expect(l.disaster_warning_fire, contains('Fire Warning'));
      expect(l.disaster_warning_incident, contains('Incident Warning'));
      expect(l.disaster_phase_warning, 'Warning');
      expect(l.disaster_phase_preparation, 'Preparation');
      expect(l.disaster_phase_impact, 'Impact');
      expect(l.disaster_phase_recovery, 'Recovery');
      expect(l.disaster_help_ad, 'Emergency Help');

      expect(buildingTypeName(l, 'shelter'), 'Emergency Shelter');
      expect(buildingTypeName(l, 'bld_shelter_name'), 'Emergency Shelter');
      expect(buildingTypeDesc(l, 'shelter'), contains('natural disasters'));

      expect(disasterName(l, 'flood'), 'Flood');
      expect(disasterWarning(l, 'fire'), contains('Fire Warning'));
      expect(disasterPhaseName(l, 'impact'), 'Impact');
    });

    test('Arabic translations for shelter and disasters', () {
      final l = lookupAppLocalizations(const Locale('ar'));
      expect(l.bld_shelter_name, 'ملجأ طوارئ');
      expect(l.bld_shelter_desc, contains('الكوارث'));
      expect(l.disaster_flood_name, 'فيضان');
      expect(l.disaster_storm_name, 'عاصفة');
      expect(l.disaster_fire_name, 'حريق');
      expect(l.disaster_incident_name, 'حادث');
      expect(l.disaster_phase_warning, 'تحذير');
      expect(l.disaster_phase_preparation, 'استعداد');
      expect(l.disaster_phase_impact, 'الذروة');
      expect(l.disaster_phase_recovery, 'تعافي');
      expect(l.disaster_help_ad, 'مساعدة الطوارئ');

      expect(buildingTypeName(l, 'shelter'), 'ملجأ طوارئ');
      expect(disasterName(l, 'storm'), 'عاصفة');
      expect(disasterPhaseName(l, 'preparation'), 'استعداد');
    });

    test('Turkish translations for shelter and disasters', () {
      final l = lookupAppLocalizations(const Locale('tr'));
      expect(l.bld_shelter_name, 'Acil Durum Sığınağı');
      expect(l.bld_shelter_desc, contains('afetler'));
      expect(l.disaster_flood_name, 'Sel');
      expect(l.disaster_storm_name, 'Fırtına');
      expect(l.disaster_fire_name, 'Yangın');
      expect(l.disaster_incident_name, 'Kaza');
      expect(l.disaster_phase_warning, 'Uyarı');
      expect(l.disaster_phase_preparation, 'Hazırlık');
      expect(l.disaster_phase_impact, 'Vuruş');
      expect(l.disaster_phase_recovery, 'Toparlanma');
      expect(l.disaster_help_ad, 'Acil Yardım');

      expect(buildingTypeName(l, 'shelter'), 'Acil Durum Sığınağı');
      expect(disasterName(l, 'fire'), 'Yangın');
      expect(disasterPhaseName(l, 'warning'), 'Uyarı');
    });
  });

  group('Weather FX & Overlays', () {
    test('Rain particles are strictly capped at <= 150 particles (independent of FxBudget)', () {
      final weather = WeatherFxState();
      expect(weather.particleCount, 0);

      // Attempt to spawn 500 particles
      weather.spawnParticles(500);
      expect(weather.particleCount, WeatherFxState.maxRainParticles);
      expect(weather.particleCount, lessThanOrEqualTo(150));

      // Attempt to add more
      weather.spawnParticles(100);
      expect(weather.particleCount, 150);

      // Setting intensity scales up to max 150
      weather.clear();
      expect(weather.particleCount, 0);

      weather.setRain(0.5);
      expect(weather.particleCount, 75);

      weather.setRain(1.0);
      expect(weather.particleCount, 150);

      weather.setRain(1.5); // clamped to 1.0
      expect(weather.particleCount, 150);
      expect(weather.particleCount, lessThanOrEqualTo(150));
    });

    test('Particles advance and wrap within screen bounds on update', () {
      final weather = WeatherFxState(rainIntensity: 0.2);
      expect(weather.particleCount, 30);
      final initialY = weather.particles.first.y;

      weather.update(0.1, size: const Size(800, 600));
      expect(weather.particles.first.y, isNot(initialY));
    });

    test('Storm dimming and fire glow settings configure overlay parameters', () {
      final weather = WeatherFxState();
      weather.setStorm(0.75);
      expect(weather.stormDimming, 0.75);

      weather.setFire(0.9);
      expect(weather.fireGlow, 0.9);

      weather.clear();
      expect(weather.stormDimming, 0.0);
      expect(weather.fireGlow, 0.0);
      expect(weather.rainIntensity, 0.0);
      expect(weather.particleCount, 0);
    });

    testWidgets('WeatherPainter paints storm darkening, fire glow and rain without errors', (tester) async {
      final weather = WeatherFxState(rainIntensity: 0.8, stormDimming: 0.6, fireGlow: 0.5);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: WeatherFxView(state: weather, time: 2.0),
          ),
        ),
      );

      expect(find.byType(WeatherFxView), findsOneWidget);
      expect(find.byType(CustomPaint), findsWidgets);
      expect(tester.takeException(), isNull);
    });
  });

  group('Breaking News Disaster Banner', () {
    testWidgets('Banner height is <= 48 dp (44 drawn) and displays warning, phase, countdown', (tester) async {
      const info = DisasterInfo(
        id: 'storm_01',
        kind: 'storm',
        phase: 'warning',
        warningMessage: 'Storm Warning: Severe gale approaching!',
        secondsRemaining: 45,
      );

      await tester.pumpWidget(
        hostApp(
          opener: (context) => const Padding(
            padding: EdgeInsets.all(8.0),
            child: DisasterBanner(info: info),
          ),
        ),
      );

      expect(find.byType(DisasterBanner), findsOneWidget);
      final size = tester.getSize(find.byType(DisasterBanner));
      expect(size.height, lessThanOrEqualTo(48.0));

      expect(find.text('Warning'), findsOneWidget);
      expect(find.text('Storm Warning: Severe gale approaching!'), findsOneWidget);
      expect(find.text('45s'), findsOneWidget);
      expect(find.byKey(const ValueKey('disaster-emergency-help')), findsNothing);
    });

    testWidgets('Tapping disaster banner fires focus callback', (tester) async {
      var tapped = false;
      const info = DisasterInfo(
        id: 'fire_01',
        kind: 'fire',
        phase: 'impact',
        target: FocusPoint(Offset(100, 200)),
      );

      await tester.pumpWidget(
        hostApp(
          opener: (context) => DisasterBanner(
            info: info,
            onTap: () => tapped = true,
          ),
        ),
      );

      await tester.tap(find.byKey(const ValueKey('disaster-banner-tap')));
      expect(tapped, isTrue);
    });

    testWidgets('the strip has no ad button of its own (the help ad is the one offer button of the main screen)', (tester) async {
      final info = DisasterInfo(id: 'flood_01', kind: 'flood', phase: 'preparation', secondsRemaining: 90, canOfferHelp: true);
      await tester.pumpWidget(hostApp(opener: (context) => DisasterBanner(info: info)));
      expect(find.byKey(const ValueKey('disaster-emergency-help')), findsNothing);
      expect(tester.getSize(find.byKey(const ValueKey('disaster-banner-tap'))).height, lessThanOrEqualTo(48.0));
    });
  });

  group('HomeScreen HUD Integration', () {
    Future<(HomeScreenState, GameEngine, FakeAdService)> pumpTestHome(
      WidgetTester tester, {
      Size size = const Size(360, 800),
    }) async {
      await setScreen(tester, size.width, size.height, dpr: 2);
      final (assets, atlas) = await loadStageAssets(tester, stages: [1], scale: 0.25);
      final points = await loadParcelPoints(tester, stages: [1]);
      final engine = newEngine(seed: 7);
      final ads = FakeAdService();
      final app = newApp(engine: engine, ads: ads);

      await tester.pumpWidget(wrapHome(app, assets: assets, atlas: atlas, points: points));
      await tester.pump();
      return (tester.state<HomeScreenState>(find.byType(HomeScreen)), engine, ads);
    }

    testWidgets('HomeScreen integrates disaster banner and weather overlays cleanly', (tester) async {
      final (home, _, ads) = await pumpTestHome(tester);

      // Initially no disaster banner
      expect(find.byType(DisasterBanner), findsNothing);
      expect(find.byType(WeatherFxView), findsOneWidget);

      var helpGranted = false;
      const target = FocusPoint(Offset(150, 250));
      final disaster = DisasterInfo(
        id: 'dis_storm',
        kind: 'storm',
        phase: 'impact',
        secondsRemaining: 30,
        target: target,
        canOfferHelp: true,
        onHelpClaimed: () => helpGranted = true,
      );

      // Activate disaster banner
      home.disasterBanner.value = disaster;
      home.weather.setStorm(0.7);
      home.weather.setRain(0.6);
      await tester.pump();

      expect(find.byType(DisasterBanner), findsOneWidget);
      final bannerSize = tester.getSize(find.byType(DisasterBanner));
      expect(bannerSize.height, lessThanOrEqualTo(48.0));

      // Tap banner to focus camera
      await tester.tap(find.byKey(const ValueKey('disaster-banner-tap')));
      await tester.pump();

      // The emergency-help ad is the main screen's one offer button
      final helpBtn = find.byKey(const ValueKey('offer-emergencyHelp'));
      expect(helpBtn, findsOneWidget);

      ads.available = true;
      await tester.tap(helpBtn);
      await tester.pump();
      expect(helpGranted, isTrue);

      // Dismiss disaster
      home.disasterBanner.value = null;
      home.weather.clear();
      await tester.pump();

      expect(find.byType(DisasterBanner), findsNothing);
    });
  });
}
