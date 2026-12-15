
import 'package:flutter/material.dart';

import '../art/icon_art.dart';
import '../art/palette.dart';
import '../game/format.dart';
import '../l10n/gen/app_localizations.dart';
import 'chunky.dart';
import 'widgets.dart';

/// The game's visual language in one place (round 9). Colour roles, spacing, radii, shadows and text styles are
/// tokens here; the components below are built on the chunky style (thick ink outline, glossy face, bevel).
/// Screens use these instead of inline colours / radii / font sizes.
///
/// Contrast: every text-on-fill pair below is checked in `test/ui/design_test.dart` (WCAG AA, 4.5:1 for text).
class Ds {
  Ds._();

  // ---- colour roles -------------------------------------------------------------------------------------------
  /// Page / sheet background (warm cream, same family as the map's pavement).
  static const surface = Pal.cream;

  /// Cards and rows on a sheet.
  static const surfaceRaised = Colors.white;

  /// Soft tinted fill for inset areas (chips, stat pills).
  static const surfaceSunken = Color(0xFFF3EBD8);

  /// Hairline border of cards and chips.
  static const hairline = Pal.curb;

  /// The thick cartoon outline of buttons, sheets and dialogs.
  static const outline = Pal.ink;

  /// Primary action (build, upgrade, claim): deep leaf green, white label.
  static const primary = Color(0xFF2A8446);

  /// Secondary action (close, share, neutral confirm): teal, white label.
  static const secondary = Color(0xFF1F7A6F);

  /// Rewarded "gift" buttons: warm gold, dark label. Always optional, never an error colour.
  static const gift = Pal.gold;

  /// The small "AD" tag every rewarded button carries.
  static const adTag = Pal.adBadge;

  /// Money as text on a light surface.
  static const money = Color(0xFF237A3B);

  /// Gems as text on a light surface.
  static const gems = Color(0xFF176DAA);

  /// Warning text on a light surface (amber-brown).
  static const warning = Color(0xFF9A5200);

  /// Danger fill (destructive buttons, red badges) with a white label; [dangerText] on light surfaces.
  static const danger = Color(0xFFC0392B);
  static const dangerText = Color(0xFFB3261E);

  /// Disabled button face (white label stays readable).
  static const disabled = Color(0xFF6F7280);

  static const textPrimary = Pal.ink;
  static const textSecondary = Color(0xFF5F6379);

  /// Dark panels (shop header, HUD pills over the map).
  static const night = Color(0xFF3C2290);

  // ---- spacing (dp) -------------------------------------------------------------------------------------------
  static const double s2 = 2, s4 = 4, s6 = 6, s8 = 8, s12 = 12, s16 = 16, s24 = 24;

  /// Smallest touch target.
  static const double touch = 48;

  // ---- radii --------------------------------------------------------------------------------------------------
  static const double rSm = 10, rMd = 16, rLg = 24;

  // ---- strokes ------------------------------------------------------------------------------------------------
  static const double strokeThick = 2.5, strokeThin = 1.5;

  // ---- elevation recipe ---------------------------------------------------------------------------------------
  /// Cards resting on a sheet.
  static const shadowCard = [BoxShadow(color: Color(0x22000000), blurRadius: 6, offset: Offset(0, 2))];

  /// Floating things (dialogs, strips over the map).
  static const shadowFloat = [BoxShadow(color: Color(0x40000000), blurRadius: 10, offset: Offset(0, 3))];

  /// Bottom sheets (cast upwards).
  static const shadowSheet = [BoxShadow(color: Color(0x4D000000), blurRadius: 12, offset: Offset(0, -2))];

  // ---- motion -------------------------------------------------------------------------------------------------
  /// Sheets and dialogs animate in and out within this (spec: <= 250 ms).
  static const sheetIn = Duration(milliseconds: 240);
  static const sheetOut = Duration(milliseconds: 180);
  static final sheetAnimation = AnimationStyle(duration: sheetIn, reverseDuration: sheetOut, curve: Curves.easeOutCubic, reverseCurve: Curves.easeInCubic);
}

/// Text styles. Numbers use tabular figures so columns of prices / counters do not jitter.
class DsText {
  DsText._();

  static const _tab = [FontFeature.tabularFigures()];

  /// Sheet / dialog title.
  static const title = TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: Ds.textPrimary, height: 1.4);

  /// Section heading inside a sheet.
  static const heading = TextStyle(fontSize: 15, fontWeight: FontWeight.w900, color: Ds.textPrimary, height: 1.35);

  /// Running text.
  static const body = TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: Ds.textPrimary, height: 1.35);

  /// Small label / caption (secondary colour).
  static const label = TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: Ds.textSecondary, height: 1.3);

  /// Amounts, prices, counters (tabular figures).
  static const number = TextStyle(fontSize: 15, fontWeight: FontWeight.w900, color: Ds.textPrimary, height: 1.2, fontFeatures: _tab);

  /// White label on a button face.
  static const button = TextStyle(fontSize: 15, fontWeight: FontWeight.w900, color: Colors.white, height: 1.15, fontFeatures: _tab);
}

enum DsButtonKind { primary, secondary, danger }

/// Primary / secondary / danger action button (chunky). One primary per sheet, in the thumb zone (bottom).
/// [label] is the text; [icon] an optional leading glyph; [trailing] e.g. a [PriceTag]. Always tappable when [onTap]
/// is set ([enabled] only changes the look, the caller plays the "not enough" cue).
class DsButton extends StatelessWidget {
  const DsButton({
    super.key,
    required this.label,
    required this.onTap,
    this.kind = DsButtonKind.primary,
    this.enabled = true,
    this.icon,
    this.trailing,
    this.height = Ds.touch,
    this.width,
    this.disabledReason,
  });

  final String label;
  final VoidCallback? onTap;
  final DsButtonKind kind;
  final bool enabled;
  final GameIcon? icon;
  final Widget? trailing;
  final double height;
  final double? width;
  final String? disabledReason;

  @override
  Widget build(BuildContext context) {
    final color = switch (kind) {
      DsButtonKind.primary => Ds.primary,
      DsButtonKind.secondary => Ds.secondary,
      DsButtonKind.danger => Ds.danger,
    };
    return SizedBox(
      width: width,
      height: height,
      child: ChunkyButton(
        onTap: onTap,
        enabled: enabled,
        color: color,
        disabledReason: disabledReason,
        padding: const EdgeInsets.symmetric(horizontal: Ds.s12, vertical: 2),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            if (icon != null) ...[GameIconView(icon!, size: 22, tint: Colors.white), const SizedBox(width: Ds.s6)],
            Text(label, maxLines: 1, style: DsText.button),
            if (trailing != null) ...[const SizedBox(width: Ds.s8), trailing!],
          ]),
        ),
      ),
    );
  }
}

/// The one rewarded-ad "gift" button: gold face, gift glyph, what you get on it, a small "AD" tag. Optional by
/// design: it reads as a present, never as a warning. [label] is the offer ("Double it", "Watch an ad to get 717K");
/// [reward] an optional second line / amount (kept short). [loading] shows the loading text and dims the face.
class GiftButton extends StatelessWidget {
  const GiftButton({
    super.key,
    required this.label,
    required this.onTap,
    this.reward,
    this.enabled = true,
    this.height = Ds.touch,
    this.width,
    this.maxLines = 2,
  });

  final String label;
  final String? reward;
  final VoidCallback? onTap;
  final bool enabled;
  final double height;
  final double? width;
  final int maxLines;

  @override
  Widget build(BuildContext context) => SizedBox(
        width: width,
        height: height,
        child: ChunkyButton(
          onTap: onTap,
          enabled: enabled,
          color: Ds.gift,
          padding: const EdgeInsets.symmetric(horizontal: Ds.s8, vertical: 2),
          child: DefaultTextStyle.merge(
            style: const TextStyle(color: Ds.textPrimary, fontSize: 13.5, fontWeight: FontWeight.w900, height: 1.1),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              GameIconView(GameIcon.gift, size: 20, tint: enabled ? Ds.textPrimary : Colors.white),
              const SizedBox(width: Ds.s4),
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    Text(label, maxLines: maxLines, textAlign: TextAlign.center),
                    if (reward != null) Text(reward!, maxLines: 1, style: DsText.number.copyWith(fontSize: 14, color: enabled ? Ds.textPrimary : Colors.white)),
                  ]),
                ),
              ),
              const SizedBox(width: Ds.s4),
              const AdBadge(),
            ]),
          ),
        ),
      );
}

/// The inside of a gift-styled [ChunkyButton] (`color: Ds.gift`): gift glyph, the offer text and the "AD" tag, all in
/// the dark label colour. Use it where the button needs its own key / handlers; [GiftButton] wraps it for the rest.
Widget giftContent(String text, {int maxLines = 2, bool enabled = true, double fontSize = 14}) {
  final fg = enabled ? Ds.textPrimary : Colors.white;
  // the text wraps at 190 dp, then the whole content scales down to the slot it gets (never overflows)
  return FittedBox(
    fit: BoxFit.scaleDown,
    child: Row(mainAxisSize: MainAxisSize.min, children: [
      GameIconView(GameIcon.gift, size: 20, tint: fg),
      const SizedBox(width: Ds.s6),
      ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 190),
        child: Text(text, maxLines: maxLines, textAlign: TextAlign.center, style: TextStyle(color: fg, fontSize: fontSize, fontWeight: FontWeight.w900, height: 1.1)),
      ),
      const SizedBox(width: Ds.s6),
      const AdBadge(),
    ]),
  );
}

/// White rounded card with a hairline border (rows, tiles). [focused] = gold highlight.
class DsCard extends StatelessWidget {
  const DsCard({super.key, required this.child, this.padding = const EdgeInsets.all(Ds.s12), this.focused = false, this.color = Ds.surfaceRaised, this.borderColor});
  final Widget child;
  final EdgeInsetsGeometry padding;
  final bool focused;
  final Color color;
  final Color? borderColor;

  @override
  Widget build(BuildContext context) => Container(
        padding: padding,
        decoration: BoxDecoration(
          color: focused ? const Color(0xFFFFF3C4) : color,
          borderRadius: BorderRadius.circular(Ds.rMd),
          border: Border.all(color: focused ? Pal.gold : (borderColor ?? Ds.hairline), width: focused ? Ds.strokeThick : Ds.strokeThin),
          boxShadow: Ds.shadowCard,
        ),
        child: child,
      );
}

/// The frame of a bottom sheet: grab handle, a header row (title, optional [trailing] chip, 48 dp close button) and
/// the body. Same radius, outline, shadow and header on every sheet.
class SheetFrame extends StatelessWidget {
  const SheetFrame({super.key, required this.title, required this.child, this.onClose, this.trailing, this.closeKey = const ValueKey('sheet-close')});
  final String title;
  final Widget child;
  final VoidCallback? onClose;
  final Widget? trailing;
  final Key closeKey;

  @override
  Widget build(BuildContext context) => Column(children: [
        SheetHeader(title: title, trailing: trailing, onClose: onClose, closeKey: closeKey),
        Expanded(child: child),
      ]);
}

/// Title + optional trailing chip + close button (48 x 48 touch target, 24 dp glyph). Used by every sheet header.
class SheetHeader extends StatelessWidget {
  const SheetHeader({super.key, required this.title, this.trailing, this.onClose, this.closeKey = const ValueKey('sheet-close')});
  final String title;
  final Widget? trailing;
  final VoidCallback? onClose;
  final Key closeKey;

  @override
  Widget build(BuildContext context) => SizedBox(
        height: Ds.touch,
        child: Row(children: [
          Expanded(child: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: DsText.title)),
          if (trailing != null) ...[trailing!, const SizedBox(width: Ds.s4)],
          DsCloseButton(key: closeKey, onTap: onClose ?? () => Navigator.maybePop(context)),
        ]),
      );
}

/// The one close button: ink "x" in a 48 dp tap area.
class DsCloseButton extends StatelessWidget {
  const DsCloseButton({super.key, required this.onTap, this.light = false});
  final VoidCallback onTap;

  /// White glyph for dark headers.
  final bool light;

  @override
  Widget build(BuildContext context) => Tooltip(
        message: AppLocalizations.of(context).close,
        child: InkResponse(
          onTap: onTap,
          radius: 26,
          child: SizedBox(width: Ds.touch, height: Ds.touch, child: Center(child: GameIconView(GameIcon.close, size: 24, tint: light ? Colors.white : Ds.textSecondary))),
        ),
      );
}

/// Small rounded chip: optional icon + text.
class DsChip extends StatelessWidget {
  const DsChip(this.text, {super.key, this.icon, this.color = Ds.textPrimary, this.background = Ds.surfaceSunken});
  final String text;
  final GameIcon? icon;
  final Color color;
  final Color background;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: Ds.s8, vertical: 3),
        decoration: BoxDecoration(color: background, borderRadius: BorderRadius.circular(Ds.rMd), border: Border.all(color: Ds.hairline, width: Ds.strokeThin)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          if (icon != null) ...[GameIconView(icon!, size: 14, tint: color), const SizedBox(width: Ds.s4)],
          Flexible(child: Text(text, maxLines: 1, overflow: TextOverflow.ellipsis, style: DsText.label.copyWith(color: color, fontSize: 12))),
        ]),
      );
}

/// Progress bar: dark track, coloured fill, optional label inside. [value] 0..1.
class DsProgressBar extends StatelessWidget {
  const DsProgressBar({super.key, required this.value, this.label, this.height = 18, this.color = Ds.primary});
  final double value;
  final String? label;
  final double height;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final v = value.isFinite ? value.clamp(0.0, 1.0) : 0.0;
    return Container(
      height: height,
      decoration: BoxDecoration(color: Pal.ink.withValues(alpha: 0.82), borderRadius: BorderRadius.circular(height / 2), border: Border.all(color: Pal.ink, width: 1.5)),
      child: Stack(alignment: Alignment.center, children: [
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: FractionallySizedBox(
            widthFactor: v == 0 ? 0.0001 : v,
            child: Container(decoration: BoxDecoration(borderRadius: BorderRadius.circular(height / 2), gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [shade(color, 1.25), color]))),
          ),
        ),
        if (label != null && label!.isNotEmpty) FittedBox(fit: BoxFit.scaleDown, child: OutlinedText(label!, size: height * 0.62)),
      ]),
    );
  }
}

/// A price: coin glyph + amount (tabular). Green text when affordable, danger red when not. [onDark] for use on a
/// coloured button face (white text).
class PriceTag extends StatelessWidget {
  const PriceTag({super.key, required this.cost, this.affordable = true, this.onDark = false, this.size = 15});
  final double cost;
  final bool affordable;
  final bool onDark;
  final double size;

  @override
  Widget build(BuildContext context) {
    final c = onDark ? Colors.white : (affordable ? Ds.money : Ds.dangerText);
    return Row(mainAxisSize: MainAxisSize.min, children: [
      GameIconView(GameIcon.coin, size: size + 3),
      const SizedBox(width: Ds.s4),
      Flexible(child: Text(fmtNum(cost), maxLines: 1, overflow: TextOverflow.ellipsis, style: DsText.number.copyWith(fontSize: size, color: c))),
    ]);
  }
}

/// Small filled badge (status words, counts): [color] fill, white text.
class DsBadge extends StatelessWidget {
  const DsBadge(this.text, {super.key, this.color = Ds.danger});
  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
        constraints: const BoxConstraints(minWidth: 20, minHeight: 20),
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
        alignment: Alignment.center,
        decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(10), border: Border.all(color: Colors.white, width: 2)),
        child: Text(text, maxLines: 1, style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w900, height: 1.15, fontFeatures: [FontFeature.tabularFigures()])),
      );
}

/// A choice chip (language, filters): 48 dp tall, white when off, secondary fill with a check when on.
class DsChoiceChip extends StatelessWidget {
  const DsChoiceChip({super.key, required this.label, required this.selected, required this.onTap});
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        selected: selected,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: Ds.touch, minWidth: Ds.touch),
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: selected ? Ds.secondary : Ds.surfaceRaised,
                borderRadius: BorderRadius.circular(Ds.rMd),
                border: Border.all(color: selected ? Ds.outline : Ds.hairline, width: selected ? Ds.strokeThick : Ds.strokeThin),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: Ds.s12, vertical: Ds.s4),
                child: Center(
                  widthFactor: 1,
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    if (selected) ...[const GameIconView(GameIcon.check, size: 16, tint: Colors.white), const SizedBox(width: Ds.s4)],
                    Flexible(child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: DsText.body.copyWith(fontWeight: FontWeight.w900, color: selected ? Colors.white : Ds.textPrimary))),
                  ]),
                ),
              ),
            ),
          ),
        ),
      );
}

/// A settings row: label on one side, a switch on the other; the whole 48 dp row toggles.
class DsSwitchRow extends StatelessWidget {
  const DsSwitchRow({super.key, required this.label, required this.value, required this.onChanged, this.icon});
  final String label;
  final bool value;
  final ValueChanged<bool> onChanged;
  final GameIcon? icon;

  @override
  Widget build(BuildContext context) => Semantics(
        toggled: value,
        label: label,
        child: InkWell(
          borderRadius: BorderRadius.circular(Ds.rSm),
          onTap: () => onChanged(!value),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: Ds.touch),
            child: Row(children: [
              if (icon != null) ...[GameIconView(icon!, size: 22, tint: Ds.textSecondary), const SizedBox(width: Ds.s8)],
              Expanded(child: Text(label, style: DsText.body.copyWith(fontWeight: FontWeight.w800))),
              IgnorePointer(
                child: Switch(
                  value: value,
                  onChanged: (_) {},
                  activeThumbColor: Colors.white,
                  activeTrackColor: Ds.secondary,
                  inactiveThumbColor: Colors.white,
                  inactiveTrackColor: const Color(0xFFB9B3A3),
                  trackOutlineColor: WidgetStatePropertyAll(Ds.outline.withValues(alpha: 0.7)),
                ),
              ),
            ]),
          ),
        ),
      );
}

/// The cream, ink-outlined panel every bottom sheet sits in: rounded on top, upward shadow, grab handle.
class SheetSurface extends StatelessWidget {
  const SheetSurface({super.key, required this.child, this.height, this.padding = const EdgeInsets.fromLTRB(Ds.s12, Ds.s6, Ds.s12, Ds.s12)});
  final Widget child;
  final double? height;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) => Container(
        height: height,
        padding: padding,
        decoration: BoxDecoration(
          color: Ds.surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(Ds.rLg + 2)),
          border: Border.all(color: Ds.outline, width: Ds.strokeThick),
          boxShadow: Ds.shadowSheet,
        ),
        child: child,
      );
}

/// Grab handle at the top of a sheet.
class SheetHandle extends StatelessWidget {
  const SheetHandle({super.key});
  @override
  Widget build(BuildContext context) =>
      Container(width: 44, height: 5, margin: const EdgeInsets.only(bottom: Ds.s4), decoration: BoxDecoration(color: Ds.hairline, borderRadius: BorderRadius.circular(3)));
}

/// WCAG contrast ratio of two colours (used by the tests and available for runtime checks).
double contrastRatio(Color a, Color b) {
  final la = a.computeLuminance(), lb = b.computeLuminance();
  final hi = la > lb ? la : lb, lo = la > lb ? lb : la;
  return (hi + 0.05) / (lo + 0.05);
}

/// The app theme: Cairo, cream surfaces, the design-system colours for the Material parts the game still uses
/// (snack bars, tooltips, text selection, ink ripples).
ThemeData buildAppTheme() {
  final scheme = ColorScheme.fromSeed(seedColor: Ds.secondary, surface: Ds.surface).copyWith(
    primary: Ds.secondary,
    onPrimary: Colors.white,
    error: Ds.danger,
    onSurface: Ds.textPrimary,
  );
  return ThemeData(
    useMaterial3: true,
    fontFamily: 'Cairo',
    colorScheme: scheme,
    scaffoldBackgroundColor: Ds.surface,
    splashFactory: InkRipple.splashFactory,
    snackBarTheme: SnackBarThemeData(
      backgroundColor: Ds.textPrimary,
      contentTextStyle: DsText.body.copyWith(color: Colors.white),
    ),
    tooltipTheme: TooltipThemeData(
      decoration: BoxDecoration(color: Ds.textPrimary, borderRadius: BorderRadius.circular(Ds.rSm)),
      textStyle: DsText.label.copyWith(color: Colors.white),
      waitDuration: const Duration(milliseconds: 400),
    ),
    progressIndicatorTheme: const ProgressIndicatorThemeData(color: Ds.primary, linearTrackColor: Color(0x22000000)),
  );
}
