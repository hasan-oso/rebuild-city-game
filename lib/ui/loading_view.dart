import 'package:flutter/material.dart';

import '../art/palette.dart';
import '../l10n/gen/app_localizations.dart';
import 'chunky.dart';
import 'feel.dart';
import 'moments.dart';

/// The loading screen (stage art is being decoded): the logo pops in once, the name, a soft progress bar and "Loading...".
/// A load that failed says so in the player's language and what to do (never a raw error text). Calm mode: no pop.
class LoadingView extends StatelessWidget {
  const LoadingView({super.key, this.error});
  final Object? error;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final calm = reduceMotionOf(context);
    Widget logo = ClipRRect(
      borderRadius: BorderRadius.circular(34),
      child: Image.asset('assets/ui/logo.webp', width: 168, height: 168, filterQuality: FilterQuality.high),
    );
    if (!calm) {
      logo = TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: 1),
        duration: Duration(milliseconds: Moments.cfg.entryMs + 200),
        curve: Curves.easeOutBack,
        builder: (context, v, child) => Opacity(opacity: v.clamp(0.0, 1.0), child: Transform.scale(scale: 0.8 + 0.2 * v, child: child)),
        child: logo,
      );
    }
    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFF58C4DC), Color(0xFF7ED363)]),
      ),
      child: Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            logo,
            const SizedBox(height: 18),
            OutlinedText(l.appName, size: 42, maxLines: 2, textAlign: TextAlign.center),
            const SizedBox(height: 22),
            if (error != null)
              Text(l.loadingFailed,
                  key: const ValueKey('loading-failed'),
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w800, height: 1.3, shadows: [Shadow(color: Colors.black38, blurRadius: 3)]))
            else ...[
              SizedBox(
                width: 150,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: const LinearProgressIndicator(minHeight: 8, color: Pal.gold, backgroundColor: Color(0x55FFFFFF)),
                ),
              ),
              const SizedBox(height: 10),
              Text(l.loading, style: const TextStyle(fontWeight: FontWeight.w800, color: Colors.white, shadows: [Shadow(color: Colors.black38, blurRadius: 3)])),
            ],
          ]),
        ),
      ),
    );
  }
}
