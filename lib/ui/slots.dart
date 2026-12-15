import 'package:flutter/widgets.dart';

/// The named slots of the main screen (REWORK_PLAN 4.1): every floating element lives in exactly one slot and the
/// slots never intersect, so nothing can overlap by construction. `goal` and `emergency` share one place (an
/// emergency replaces the goal chip while it lasts), the rest are disjoint.
enum HudSlot { top, goal, offer, emergency, toast, tray, bottom }

/// Numbers of the layout (dp). Fixed by the plan: top row <= 56, goal chip <= 44, bottom bar <= 64, one offer button.
abstract final class SlotSpec {
  static const double margin = 8;
  static const double gap = 6;
  static const double topHeight = 56;
  static const double goalHeight = 44;
  static const double offerSize = 48;
  static const double bottomHeight = 60;
  static const double toastHeight = 48;

  /// The preparation tray of the finale (4 option buttons and the ready row); it replaces the toast while it lasts.
  static const double trayHeight = 112;

  /// Free space between the offer (ad) button and anything that plays the game (plan 4.4: >= 16 dp).
  static const double offerGap = 16;

  /// Largest part of the screen the always-visible slots (top, goal, offer, bottom) may cover.
  static const double maxCoveredShare = 0.28;
}

/// Where each slot sits on a screen of [size] with the system [insets] (pure geometry, shared by the screen and the tests).
class SlotLayout {
  const SlotLayout(this.size, this.insets);
  final Size size;
  final EdgeInsets insets;

  double get _left => insets.left + SpecM.m;
  double get _right => size.width - insets.right - SpecM.m;

  Rect rect(HudSlot s) {
    final topY = insets.top + 4;
    final goalY = topY + SlotSpec.topHeight + SlotSpec.gap;
    final bottomY = size.height - insets.bottom - 4 - SlotSpec.bottomHeight;
    switch (s) {
      case HudSlot.top:
        return Rect.fromLTRB(_left, topY, _right, topY + SlotSpec.topHeight);
      case HudSlot.goal:
      case HudSlot.emergency:
        return Rect.fromLTRB(_left, goalY, _right - SlotSpec.offerSize - SlotSpec.offerGap, goalY + SlotSpec.goalHeight);
      case HudSlot.offer:
        // sits one chip height lower than the goal row so the top row's buttons are >= 16 dp above it
        final c = goalY + SlotSpec.goalHeight;
        return Rect.fromLTRB(_right - SlotSpec.offerSize, c - SlotSpec.offerSize / 2, _right, c + SlotSpec.offerSize / 2);
      case HudSlot.bottom:
        return Rect.fromLTRB(_left, bottomY, _right, bottomY + SlotSpec.bottomHeight);
      case HudSlot.toast:
        final y = bottomY - SlotSpec.gap - SlotSpec.toastHeight;
        return Rect.fromLTRB(_left, y, _right, y + SlotSpec.toastHeight);
      case HudSlot.tray:
        final y = bottomY - SlotSpec.gap - SlotSpec.trayHeight;
        return Rect.fromLTRB(_left, y, _right, y + SlotSpec.trayHeight);
    }
  }

  /// Slots that may be on screen at the same time must not intersect (goal / emergency are alternatives).
  static bool alternatives(HudSlot a, HudSlot b) =>
      (a == HudSlot.goal && b == HudSlot.emergency) ||
      (a == HudSlot.emergency && b == HudSlot.goal) ||
      (a == HudSlot.toast && b == HudSlot.tray) ||
      (a == HudSlot.tray && b == HudSlot.toast);
}

/// Margin constant kept apart so [SlotLayout] stays const-friendly.
abstract final class SpecM {
  static const double m = SlotSpec.margin;
}

/// Wraps [child] and pins it inside its slot: the child may be smaller (it is aligned to [alignment]) but never
/// bigger, which is what makes the "no element outside a slot" rule testable.
class SlotBox extends StatelessWidget {
  const SlotBox({super.key, required this.slot, required this.layout, required this.child, this.alignment = Alignment.center});
  final HudSlot slot;
  final SlotLayout layout;
  final Widget child;
  final Alignment alignment;

  @override
  Widget build(BuildContext context) {
    final r = layout.rect(slot);
    return Positioned(
      left: r.left,
      top: r.top,
      width: r.width,
      height: r.height,
      child: Align(alignment: alignment, child: child),
    );
  }
}
