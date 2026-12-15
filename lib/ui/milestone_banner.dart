import 'package:flutter/material.dart';

import '../art/icon_art.dart';
import '../art/palette.dart';
import '../game/ids.dart';
import '../l10n/gen/app_localizations.dart';
import 'atlas_image.dart';
import 'chunky.dart';
import 'feel.dart';
import 'moments.dart';
import 'texts.dart';

/// One banner to announce: an income milestone ("Bakery level 12: income x2!") or, with [MilestoneInfo.message],
/// any ready-made text (City Life: residents milestone, star rating, a new problem when [alert]).
class MilestoneInfo {
  const MilestoneInfo(this.id, BuildingId this.building, this.level, this.mult)
      : message = null,
        icon = 'ui_star',
        alert = false;

  const MilestoneInfo.message(this.id, String this.message, {this.icon = 'ui_star', this.alert = false})
      : building = null,
        level = 0,
        mult = 1;

  final int id;
  final BuildingId? building;
  final int level;
  final double mult;

  /// Ready-made (already localized) text instead of the milestone sentence.
  final String? message;

  /// Atlas key of the banner's picture.
  final String icon;

  /// A bad-news banner (red instead of purple, error cue).
  final bool alert;
}

String fmtMult(double m) => m == m.roundToDouble() ? m.round().toString() : m.toStringAsFixed(1);

/// Banner under the HUD (the MEDIUM celebration of round 9): the icon is stamped on (it lands from 1.7x with a ring),
/// the text holds, then it fades; the home screen shows one at a time, [life] (1.2 s) each, and a tap passes through
/// to the map unless the banner has a camera target. Calm mode (reduce motion): a plain fade.
class MilestoneBanner extends StatefulWidget {
  const MilestoneBanner({super.key, required this.info});
  final MilestoneInfo info;

  static Duration get life => Duration(milliseconds: Moments.cfg.bannerMs);

  @override
  State<MilestoneBanner> createState() => _MilestoneBannerState();
}

class _MilestoneBannerState extends State<MilestoneBanner> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: MilestoneBanner.life)..forward();

  double get _lifeMs => Moments.cfg.bannerMs.toDouble();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final i = widget.info;
    final text = i.message ?? l.milestoneBanner(buildingName(l, i.building!), i.level, fmtMult(i.mult));
    final calm = reduceMotionOf(context);
    return AnimatedBuilder(
      animation: _c,
      builder: (context, child) {
        final t = _c.value;
        final fade = t > 0.85 ? 1 - (t - 0.85) / 0.15 : (calm ? (t / 0.15).clamp(0.0, 1.0) : 1.0);
        if (calm) return Opacity(opacity: fade.clamp(0.0, 1.0), child: child);
        final pop = Curves.easeOutBack.transform((t / 0.2).clamp(0.0, 1.0));
        return Opacity(opacity: fade.clamp(0.0, 1.0), child: Transform.scale(scale: 0.6 + 0.4 * pop, child: child));
      },
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420, maxHeight: 48),
          child: Container(
            padding: const EdgeInsetsDirectional.fromSTEB(8, 3, 14, 3),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(26),
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: i.alert ? const [Color(0xFFE5654A), Color(0xFFA83420)] : const [Color(0xFF7A5BD0), Color(0xFF4F36A3)],
              ),
              border: Border.all(color: Pal.gold, width: 3),
              boxShadow: const [BoxShadow(color: Colors.black45, blurRadius: 8, offset: Offset(0, 3))],
            ),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              AnimatedBuilder(
                animation: _c,
                builder: (context, child) {
                  if (calm) return child!;
                  // the stamp: lands from stampFrom x down to 1 with a ring that opens and fades where it hit
                  final st = (_c.value * _lifeMs / Moments.cfg.stampMs).clamp(0.0, 1.0);
                  final ring = (_c.value * _lifeMs / Moments.cfg.ringMs).clamp(0.0, 1.0);
                  final scale = 1 + (Moments.cfg.stampFrom - 1) * (1 - Curves.easeOutCubic.transform(st));
                  return Stack(alignment: Alignment.center, clipBehavior: Clip.none, children: [
                    if (ring > 0 && ring < 1)
                      IgnorePointer(
                        child: Container(
                          width: 36 + 22 * ring,
                          height: 36 + 22 * ring,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(color: Pal.gold.withValues(alpha: 0.8 * (1 - ring)), width: 3),
                          ),
                        ),
                      ),
                    Transform.scale(scale: scale, child: child),
                  ]);
                },
                child: AtlasImage(i.icon, size: 36, fallback: i.alert ? GameIcon.shield : GameIcon.star),
              ),
              const SizedBox(width: 6),
              Flexible(
                child: OutlinedText(text, size: 14, color: const Color(0xFFFFD54F), maxLines: 2, textAlign: TextAlign.center),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}
