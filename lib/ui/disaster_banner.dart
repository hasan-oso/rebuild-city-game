import 'package:flutter/material.dart';

import '../art/emergency_art.dart';
import '../l10n/gen/app_localizations.dart';
import 'focus_target.dart';
import 'texts.dart';

/// One crew icon of the emergency strip: its kind and, while it is out, how much of its job is left (0..1), else null.
class CrewChipInfo {
  const CrewChipInfo(this.kind, this.busy);
  final String kind;
  final double? busy;
}

/// Data representing an active disaster event for breaking news display.
class DisasterInfo {
  const DisasterInfo({
    required this.id,
    required this.kind, // 'flood', 'storm', 'fire', 'incident'
    this.phase = 'warning', // 'warning', 'preparation', 'impact', 'recovery'
    this.warningMessage,
    this.secondsRemaining,
    this.target,
    this.canOfferHelp = false,
    this.onHelpClaimed,
    this.crews = const [],
  });

  final String id;
  final String kind;
  final String phase;
  final String? warningMessage;
  final int? secondsRemaining;
  final FocusTarget? target;
  final bool canOfferHelp;
  final VoidCallback? onHelpClaimed;

  /// At most four crew icons (shown only while there is something to do).
  final List<CrewChipInfo> crews;

  DisasterInfo copyWith({
    String? id,
    String? kind,
    String? phase,
    String? warningMessage,
    int? secondsRemaining,
    FocusTarget? target,
    bool? canOfferHelp,
    VoidCallback? onHelpClaimed,
    List<CrewChipInfo>? crews,
  }) {
    return DisasterInfo(
      id: id ?? this.id,
      kind: kind ?? this.kind,
      phase: phase ?? this.phase,
      warningMessage: warningMessage ?? this.warningMessage,
      secondsRemaining: secondsRemaining ?? this.secondsRemaining,
      target: target ?? this.target,
      canOfferHelp: canOfferHelp ?? this.canOfferHelp,
      onHelpClaimed: onHelpClaimed ?? this.onHelpClaimed,
      crews: crews ?? this.crews,
    );
  }
}

/// Formats countdown in seconds to readable string (e.g. "25s", "1:05").
String formatCountdown(int seconds) {
  if (seconds < 60) return '${seconds}s';
  final m = seconds ~/ 60;
  final s = seconds % 60;
  return '$m:${s.toString().padLeft(2, '0')}';
}

/// The emergency strip: lives in the goal slot (replacing the goal chip while an emergency lasts). One tappable
/// strip (48 dp touch box, 44 dp drawn; the home screen lets it overflow its 44 dp slot by the 4 dp touch margin): phase, message, countdown; a tap moves the camera to the place. The "emergency
/// help" ad is NOT here: it is the one offer button of the main screen.
class DisasterBanner extends StatelessWidget {
  const DisasterBanner({super.key, required this.info, this.onTap});

  final DisasterInfo info;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final warningText = info.warningMessage ?? disasterWarning(l, info.kind);
    final phaseLabel = disasterPhaseName(l, info.phase);
    final (bgColors, borderColor) = switch (info.kind.toLowerCase()) {
      'fire' => (const [Color(0xFFB71C1C), Color(0xFFE65100)], const Color(0xFFFFCC80)),
      'flood' || 'storm' => (const [Color(0xFF0D47A1), Color(0xFF00695C)], const Color(0xFF80DEEA)),
      'incident' => (const [Color(0xFFE65100), Color(0xFFBF360C)], const Color(0xFFFFE082)),
      _ => (const [Color(0xFFC62828), Color(0xFFAD1457)], const Color(0xFFFFD54F)),
    };
    final narrow = MediaQuery.sizeOf(context).width < 340;
    return SizedBox(
      height: 48,
      child: GestureDetector(
        key: const ValueKey('disaster-banner-tap'),
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Center(
          child: Container(
            height: 44,
            padding: const EdgeInsets.symmetric(horizontal: 10),
            decoration: BoxDecoration(
              gradient: LinearGradient(colors: bgColors),
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: borderColor, width: 2),
            ),
            child: Row(children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(color: const Color(0xFFFFD54F), borderRadius: BorderRadius.circular(8)),
                child: Text(phaseLabel,
                    maxLines: 1, style: const TextStyle(color: Color(0xFFB71C1C), fontWeight: FontWeight.w900, fontSize: 12)),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(warningText,
                    maxLines: 2,
                    overflow: TextOverflow.fade,
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 12, height: 1.05)),
              ),
              if (info.crews.isNotEmpty) ...[
                const SizedBox(width: 4),
                for (final c in info.crews.take(4))
                  Padding(
                    padding: const EdgeInsets.only(left: 2),
                    child: SizedBox(
                      key: ValueKey('crew-chip-${c.kind}'),
                      // narrow phones: smaller badges so the message keeps room for a whole word (no "wa/ve")
                      width: narrow ? 20 : 24,
                      height: narrow ? 20 : 24,
                      child: CustomPaint(painter: EmergencyBadgePainter(c.kind, ratio: c.busy ?? 1, dim: c.busy != null, ring: c.busy != null)),
                    ),
                  ),
              ],
              if (info.secondsRemaining != null) ...[
                const SizedBox(width: 8),
                Text(formatCountdown(info.secondsRemaining!),
                    maxLines: 1, style: const TextStyle(color: Color(0xFFFFD54F), fontWeight: FontWeight.w900, fontSize: 13)),
              ],
            ]),
          ),
        ),
      ),
    );
  }
}
