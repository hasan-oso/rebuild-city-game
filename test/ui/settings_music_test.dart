import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:omranha/audio/music.dart';
import 'package:omranha/l10n/gen/app_localizations.dart';
import 'package:omranha/ui/dialogs.dart';

import '../helpers.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadCairo);

  for (final code in ['en', 'ar', 'tr']) {
    testWidgets('settings show a music switch next to sound at 320x568 ($code), no overflow, it saves', (t) async {
      await setScreen(t, 320, 568);
      final app = newApp();
      await t.pumpWidget(MaterialApp(
        locale: Locale(code),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        theme: ThemeData(useMaterial3: true, fontFamily: 'Cairo'),
        home: Scaffold(body: SingleChildScrollView(child: SettingsDialog(app: app))),
      ));
      await t.pump();
      final l = lookupAppLocalizations(Locale(code));
      expect(find.text(l.music), findsOneWidget);
      expect(find.text(l.sound), findsOneWidget);
      expect(t.getTopLeft(find.text(l.music)).dy, greaterThan(t.getTopLeft(find.text(l.sound)).dy));
      expect(t.takeException(), isNull);

      expect(app.engine.s.musicOn, isTrue);
      await t.tap(find.byKey(const ValueKey('settings-music')));
      await t.pump();
      expect(app.engine.s.musicOn, isFalse);
      expect(app.engine.s.soundOn, isTrue, reason: 'sound is a separate switch');
      expect(MusicPlayer.instance.enabled, isFalse);
      MusicPlayer.instance.enabled = true;
      expect(t.takeException(), isNull);
    });
  }
}
