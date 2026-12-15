import 'package:flutter/material.dart';

import 'app_controller.dart';
import 'l10n/gen/app_localizations.dart';
import 'ui/connectivity_gate.dart';
import 'ui/design.dart';
import 'ui/home_screen.dart';

/// Device language if we ship it, otherwise English (the generated list is alphabetical,
/// so Flutter's default fallback would be Arabic).
Locale resolveLocale(List<Locale>? device, Iterable<Locale> supported) {
  for (final d in device ?? const <Locale>[]) {
    for (final s in supported) {
      if (s.languageCode == d.languageCode) return s;
    }
  }
  return const Locale('en');
}

class OmranhaApp extends StatelessWidget {
  const OmranhaApp({super.key, required this.app});
  final AppController app;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: app,
      builder: (context, _) => MaterialApp(
        debugShowCheckedModeBanner: false,
        onGenerateTitle: (ctx) => AppLocalizations.of(ctx).appName,
        locale: app.locale,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        localeListResolutionCallback: resolveLocale,
        theme: buildAppTheme(),
        builder: (ctx, child) {
          final m = app.connectivity;
          return m == null ? child! : ConnectivityGate(monitor: m, child: child!);
        },
        home: HomeScreen(app: app),
      ),
    );
  }
}
