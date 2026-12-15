import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:omranha/config/ads_config.dart';

void main() {
  group('Ad Security & Test Isolation Tests', () {
    test('AdsConfig defaults to strictly non-live test mode without live flags', () {
      expect(AdsConfig.live, isFalse, reason: 'AdsConfig.live MUST be false by default');
      expect(AdsConfig.adsMode, isNot('live'), reason: 'ADS_MODE must not be live by default');
      expect(AdsConfig.allowLive, isNot('YES'), reason: 'ALLOW_LIVE must not be YES by default');
    });

    test('All ad unit IDs strictly resolve to Google official test units by default', () {
      const googleTestPrefix = 'ca-app-pub-3940256099942544/';
      const forbiddenOwnerPrefix = 'ca-app-pub-0000000000000000/';

      final allUnits = <String, String>{
        'rewardedId': AdsConfig.rewardedId,
        'freeCoinsId': AdsConfig.freeCoinsId,
        'rewardedInterstitialId': AdsConfig.rewardedInterstitialId,
        'interstitialId': AdsConfig.interstitialId,
      };

      for (final entry in allUnits.entries) {
        expect(
          entry.value.startsWith(googleTestPrefix),
          isTrue,
          reason: '${entry.key} (${entry.value}) MUST start with Google test prefix $googleTestPrefix',
        );
        expect(
          entry.value.contains(forbiddenOwnerPrefix),
          isFalse,
          reason: '${entry.key} (${entry.value}) MUST NOT contain owner live prefix $forbiddenOwnerPrefix',
        );
      }
    });

    test('lib/ codebase contains no ungated live ad units', () {
      final libDir = Directory('lib');
      expect(libDir.existsSync(), isTrue);

      final livePubSlash = '0000000000000000/';
      final violations = <String>[];

      for (final entity in libDir.listSync(recursive: true)) {
        if (entity is File && entity.path.endsWith('.dart')) {
          final relativePath = entity.path.replaceAll(r'\', '/');
          final content = entity.readAsStringSync();

          if (relativePath != 'lib/config/ads_config.dart') {
            if (content.contains(livePubSlash)) {
              violations.add('$relativePath: contains live ad unit string!');
            }
          } else {
            // In ads_config.dart, verify live strings only appear inside 'live ?' ternary branches
            final lines = content.split('\n');
            for (var i = 0; i < lines.length; i++) {
              final line = lines[i];
              if (line.contains(livePubSlash)) {
                final prevLine = i > 0 ? lines[i - 1] : '';
                final isGated = prevLine.contains('live ?') || line.contains('live ?');
                expect(
                  isGated,
                  isTrue,
                  reason: 'Line ${i + 1} of ads_config.dart contains $livePubSlash without live ? gating: $line',
                );
              }
            }
          }
        }
      }

      expect(violations, isEmpty, reason: 'Found ungated live units in: $violations');
    });

    test('android manifest and build.gradle contain no ad units with slash', () {
      final gradleFile = File('android/app/build.gradle.kts');
      expect(gradleFile.existsSync(), isTrue);
      final gradleContent = gradleFile.readAsStringSync();
      expect(gradleContent.contains('0000000000000000/'), isFalse, reason: 'Gradle must never have ad unit with /');

      final manifestFile = File('android/app/src/main/AndroidManifest.xml');
      if (manifestFile.existsSync()) {
        final manifestContent = manifestFile.readAsStringSync();
        expect(manifestContent.contains('0000000000000000/'), isFalse, reason: 'Manifest must never have ad unit with /');
      }
    });
  });
}
