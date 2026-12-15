import 'package:flutter/material.dart';

import '../art/icon_art.dart';
import '../art/palette.dart';
import '../l10n/gen/app_localizations.dart';
import 'design.dart';

/// A [GameIcon] drawn by the art layer at a fixed square size.
class GameIconView extends StatelessWidget {
  const GameIconView(this.icon, {super.key, this.size = 24, this.tint});
  final GameIcon icon;
  final double size;
  final Color? tint;

  @override
  Widget build(BuildContext context) => SizedBox(
        width: size,
        height: size,
        child: CustomPaint(painter: _IconPainter(icon, tint)),
      );
}

class _IconPainter extends CustomPainter {
  _IconPainter(this.icon, this.tint);
  final GameIcon icon;
  final Color? tint;
  @override
  void paint(Canvas canvas, Size size) => paintGameIcon(canvas, size, icon, tint: tint);
  @override
  bool shouldRepaint(covariant _IconPainter old) => old.icon != icon || old.tint != tint;
}

/// "AD" marker required on every rewarded button.
class AdBadge extends StatelessWidget {
  const AdBadge({super.key});
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
        decoration: BoxDecoration(color: Pal.adBadge, borderRadius: BorderRadius.circular(5)),
        child: Text(
          AppLocalizations.of(context).adBadge,
          maxLines: 1,
          softWrap: false,
          style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w800, height: 1.1),
        ),
      );
}

/// Chunky rounded button used across the game UI. Tappable even when "disabled" so the
/// caller can play a "not enough coins" cue; [enabled] only changes the look.
class PillButton extends StatelessWidget {
  const PillButton({
    super.key,
    required this.child,
    required this.onTap,
    this.enabled = true,
    this.color = Pal.teal,
    this.minHeight = 48,
    this.padding = const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
    this.tooltip,
  });

  final Widget child;
  final VoidCallback? onTap;
  final bool enabled;
  final Color color;
  final double minHeight;
  final EdgeInsets padding;
  final String? tooltip;

  @override
  Widget build(BuildContext context) {
    final bg = enabled ? color : Ds.disabled;
    final btn = Material(
      color: bg,
      borderRadius: BorderRadius.circular(14),
      elevation: enabled ? 2 : 0,
      shadowColor: Colors.black38,
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: minHeight, minWidth: 48),
          child: Padding(
            padding: padding,
            child: Center(
              child: DefaultTextStyle.merge(
                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 14),
                child: child,
              ),
            ),
          ),
        ),
      ),
    );
    return tooltip == null ? btn : Tooltip(message: tooltip!, child: btn);
  }
}

/// Rounded card background shared by dialogs and panels.
BoxDecoration cardDecoration({Color color = Pal.panel, double radius = 18}) => BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(radius),
      boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 8, offset: Offset(0, 2))],
    );
