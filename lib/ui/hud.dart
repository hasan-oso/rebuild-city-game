export 'bottom_bar.dart';

/// Sizes of the pinned HUD. Short phones (< 700 dp tall) get a compact set so the 5-plot stage still fits.
class HudMetrics {
  const HudMetrics._(this.topRow, this.stageRow, this.cards, this.gapA, this.gapB, this.pad, this.bottomBar, this.compact);
  final double topRow, stageRow, cards, gapA, gapB, pad, bottomBar;
  final bool compact;

  static const normal = HudMetrics._(56, 0, 44, 6, 6, 8, 60, false);
  static const compactSet = HudMetrics._(56, 0, 44, 6, 6, 8, 60, true);

  static HudMetrics forHeight(double h) => h < 700 ? compactSet : normal;

  /// Everything pinned at the top, below the status bar.
  double get topHeight => 4 + topRow + gapA + cards + 4;
}
