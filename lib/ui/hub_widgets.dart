import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../art/icon_art.dart';
import '../art/palette.dart';
import 'chunky.dart';
import 'design.dart';
import 'feel.dart' show reduceMotionOf;
import 'widgets.dart' show GameIconView;

/// Hub-only building blocks (R9): the one-row section bar, the sub-page switch, the page header band, progress bars and
/// rings, the claim and "watch" buttons. Pure presentation: no game rule lives here.

const Color kHubGoodBg = Color(0xFFE3F6E6);
const Color kHubGoldBg = Color(0xFFFFF3C4);
const Color kHubLockedBg = Color(0xFFF1EFE8);
const Color kHubTrack = Color(0xFFE6E0D0);

// ---------------------------------------------------------------------------------------
// Navigation

/// One entry of the section bar: [icon] over a 12 sp [label], with an optional [badge] (red dot / count) on its corner.
class HubNavItem {
  const HubNavItem({required this.key, required this.label, required this.icon, this.badge});
  final Key key;
  final String label;
  final Widget icon;
  final Widget? badge;
}

/// The single row of navigation at the bottom of the hub: every entry is at least 48 dp wide and 56 dp tall.
class HubNavBar extends StatelessWidget {
  const HubNavBar({super.key, required this.items, required this.selected, required this.onTap});
  final List<HubNavItem> items;
  final int selected;
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(3),
        decoration: BoxDecoration(
          color: Ds.surfaceRaised,
          borderRadius: BorderRadius.circular(Ds.rLg - 4),
          border: Border.all(color: Ds.hairline, width: Ds.strokeThin),
          boxShadow: Ds.shadowCard,
        ),
        child: Row(children: [
          for (var i = 0; i < items.length; i++)
            Expanded(
              child: Semantics(
                button: true,
                selected: i == selected,
                label: items[i].label,
                child: GestureDetector(
                  key: items[i].key,
                  behavior: HitTestBehavior.opaque,
                  onTap: () => onTap(i),
                  child: _NavCell(item: items[i], on: i == selected),
                ),
              ),
            ),
        ]),
      );
}

class _NavCell extends StatelessWidget {
  const _NavCell({required this.item, required this.on});
  final HubNavItem item;
  final bool on;

  @override
  Widget build(BuildContext context) => Stack(clipBehavior: Clip.none, children: [
        AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          width: double.infinity,
          height: 56,
          padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 4),
          decoration: BoxDecoration(
            color: on ? Ds.secondary : Colors.transparent,
            borderRadius: BorderRadius.circular(17),
            boxShadow: on ? const [BoxShadow(color: Colors.black26, blurRadius: 3, offset: Offset(0, 2))] : null,
          ),
          child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            SizedBox(width: 26, height: 26, child: Center(child: item.icon)),
            const SizedBox(height: 1),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                item.label,
                maxLines: 1,
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w900, height: 1.15, color: on ? Colors.white : Ds.textSecondary),
              ),
            ),
          ]),
        ),
        if (item.badge != null) PositionedDirectional(top: -3, end: 4, child: item.badge!),
      ]);
}

/// A sub-page switch of a section (2-3 chips on one row): 48 dp touch targets around 38 dp pills.
class HubSubSwitch extends StatelessWidget {
  const HubSubSwitch({super.key, required this.items, required this.selected, required this.onTap});
  final List<HubNavItem> items;
  final int selected;
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) => Row(children: [
        for (var i = 0; i < items.length; i++) ...[
          if (i > 0) const SizedBox(width: 6),
          Expanded(
            child: Semantics(
              button: true,
              selected: i == selected,
              label: items[i].label,
              child: GestureDetector(
                key: items[i].key,
                behavior: HitTestBehavior.opaque,
                onTap: () => onTap(i),
                child: SizedBox(
                  height: 48,
                  child: Stack(clipBehavior: Clip.none, alignment: Alignment.center, children: [
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 160),
                      height: 38,
                      alignment: Alignment.center,
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      decoration: BoxDecoration(
                        color: i == selected ? Ds.textPrimary : Ds.surfaceRaised,
                        borderRadius: BorderRadius.circular(19),
                        border: Border.all(color: i == selected ? Ds.textPrimary : Ds.hairline, width: Ds.strokeThin),
                      ),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          items[i].label,
                          maxLines: 1,
                          style: TextStyle(fontSize: 13, fontWeight: FontWeight.w900, color: i == selected ? Colors.white : Ds.textPrimary),
                        ),
                      ),
                    ),
                    if (items[i].badge != null) PositionedDirectional(top: 1, end: 2, child: items[i].badge!),
                  ]),
                ),
              ),
            ),
          ),
        ],
      ]);
}

// ---------------------------------------------------------------------------------------
// Page skeleton

/// The header band every page starts with: an icon tile, the title and one line of meaning.
class HubPageHeader extends StatelessWidget {
  const HubPageHeader({super.key, required this.icon, required this.title, required this.subtitle, this.accent = Pal.teal});
  final Widget icon;
  final String title;
  final String subtitle;
  final Color accent;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(2, 2, 2, 10),
        child: Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
          Container(
            width: 46,
            height: 46,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(15),
              border: Border.all(color: accent.withValues(alpha: 0.5), width: 1.5),
            ),
            child: icon,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
              Text(title, maxLines: 2, style: DsText.title.copyWith(fontSize: 17, height: 1.15)),
              const SizedBox(height: 2),
              Text(subtitle, maxLines: 3, style: DsText.label.copyWith(fontSize: 12, fontWeight: FontWeight.w700, height: 1.25)),
            ]),
          ),
        ]),
      );
}

/// A small caption above a group of cards.
class HubLabel extends StatelessWidget {
  const HubLabel(this.text, {super.key, this.icon});
  final String text;
  final Widget? icon;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(4, 14, 4, 6),
        child: Row(children: [
          if (icon != null) ...[SizedBox(width: 22, height: 22, child: Center(child: icon)), const SizedBox(width: 6)],
          Expanded(child: Text(text, style: DsText.heading.copyWith(fontSize: 14))),
        ]),
      );
}

/// A card of the hub: [tone] picks the colour language (claimable = green, gold = highlight, locked = grey).
enum HubTone { plain, claim, gold, locked, warn }

class HubPanel extends StatelessWidget {
  const HubPanel({
    super.key,
    required this.child,
    this.tone = HubTone.plain,
    this.padding = const EdgeInsets.all(12),
    this.focused = false,
    this.color,
    this.border,
  });
  final Widget child;
  final HubTone tone;
  final EdgeInsetsGeometry padding;

  /// The thing a tap or a pointer led here for: gold highlight.
  final bool focused;

  /// Overrides of the tone's fill and outline (urgent / soon backgrounds of the advice rows).
  final Color? color;
  final Color? border;

  @override
  Widget build(BuildContext context) {
    final (bg, border) = switch (tone) {
      HubTone.plain => (Ds.surfaceRaised, Ds.hairline),
      HubTone.claim => (kHubGoodBg, Pal.cashDark),
      HubTone.gold => (kHubGoldBg, Pal.gold),
      HubTone.locked => (kHubLockedBg, const Color(0xFFD8D3C4)),
      HubTone.warn => (const Color(0xFFFFE3DC), Pal.danger),
    };
    final thin = tone == HubTone.plain || tone == HubTone.locked;
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: focused ? kHubGoldBg : (color ?? bg),
        borderRadius: BorderRadius.circular(Ds.rMd),
        border: Border.all(
          color: focused ? Pal.gold : (this.border ?? border),
          width: focused ? Ds.strokeThick : (this.border != null ? 2 : (thin ? Ds.strokeThin : 2.2)),
        ),
        boxShadow: Ds.shadowCard,
      ),
      child: child,
    );
  }
}

/// A friendly empty state: an icon, one line and a pointer to what to do.
class HubEmpty extends StatelessWidget {
  const HubEmpty({super.key, required this.icon, required this.text});
  final Widget icon;
  final String text;

  @override
  Widget build(BuildContext context) => HubPanel(
        tone: HubTone.locked,
        child: Row(children: [
          SizedBox(width: 40, height: 40, child: Center(child: icon)),
          const SizedBox(width: 10),
          Expanded(child: Text(text, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: Pal.inkSoft, height: 1.25))),
        ]),
      );
}

/// "Locked" note: a lock and what unlocks it.
class HubLockNote extends StatelessWidget {
  const HubLockNote(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) => Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const GameIconView(GameIcon.lock, size: 16, tint: Pal.locked),
        const SizedBox(width: 5),
        Expanded(child: Text(text, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: Pal.inkSoft, height: 1.2))),
      ]);
}

// ---------------------------------------------------------------------------------------
// Progress

/// A rounded progress bar, [value] 0..1.
class HubBar extends StatelessWidget {
  const HubBar({super.key, required this.value, this.color = Pal.teal, this.height = 12});
  final double value;
  final Color color;
  final double height;

  @override
  Widget build(BuildContext context) {
    final v = value.isFinite ? value.clamp(0.0, 1.0) : 0.0;
    return Container(
      height: height,
      decoration: BoxDecoration(color: kHubTrack, borderRadius: BorderRadius.circular(height / 2)),
      child: FractionallySizedBox(
        alignment: AlignmentDirectional.centerStart,
        widthFactor: v == 0 ? 0.0001 : v,
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(height / 2),
            gradient: LinearGradient(colors: [Color.lerp(color, Colors.white, 0.28)!, color]),
          ),
        ),
      ),
    );
  }
}

/// Steps of a long job drawn as segments: [done] of [total] filled.
class HubSteps extends StatelessWidget {
  const HubSteps({super.key, required this.done, required this.total, this.color = Pal.cash});
  final int done;
  final int total;
  final Color color;

  @override
  Widget build(BuildContext context) => Row(children: [
        for (var i = 0; i < total; i++) ...[
          if (i > 0) const SizedBox(width: 3),
          Expanded(
            child: Container(
              height: 8,
              decoration: BoxDecoration(color: i < done ? color : kHubTrack, borderRadius: BorderRadius.circular(4)),
            ),
          ),
        ],
      ]);
}

/// A ring that fills clockwise (counter-clockwise in RTL), [child] in the middle.
class HubRing extends StatelessWidget {
  const HubRing({super.key, required this.value, required this.size, required this.child, this.color = Pal.gold, this.stroke = 7});
  final double value;
  final double size;
  final Widget child;
  final Color color;
  final double stroke;

  @override
  Widget build(BuildContext context) => SizedBox(
        width: size,
        height: size,
        child: CustomPaint(
          painter: _RingPainter(value.isFinite ? value.clamp(0.0, 1.0) : 0.0, color, stroke, Directionality.of(context) == TextDirection.rtl),
          child: Center(child: child),
        ),
      );
}

class _RingPainter extends CustomPainter {
  _RingPainter(this.v, this.color, this.stroke, this.rtl);
  final double v;
  final Color color;
  final double stroke;
  final bool rtl;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = (Offset.zero & size).deflate(stroke / 2);
    final track = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..color = kHubTrack;
    canvas.drawArc(rect, 0, math.pi * 2, false, track);
    if (v <= 0) return;
    final fill = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round
      ..color = color;
    final sweep = math.pi * 2 * v * (rtl ? -1 : 1);
    canvas.drawArc(rect, -math.pi / 2, sweep, false, fill);
  }

  @override
  bool shouldRepaint(covariant _RingPainter o) => o.v != v || o.color != color || o.rtl != rtl;
}

// ---------------------------------------------------------------------------------------
// Buttons

/// A gentle attention pulse: two soft swells when it first appears, then still. Off with reduced motion. One per page.
class HubPulse extends StatefulWidget {
  const HubPulse({super.key, required this.child, this.active = true});
  final Widget child;
  final bool active;

  @override
  State<HubPulse> createState() => _HubPulseState();
}

class _HubPulseState extends State<HubPulse> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 2200));
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_started && widget.active && !reduceMotionOf(context)) {
      _started = true;
      _c.forward();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: _c,
        child: widget.child,
        builder: (context, child) {
          // two swells over the run
          final s = 1 + 0.022 * math.sin(_c.value * math.pi * 4).abs() * (1 - _c.value * 0.3);
          return Transform.scale(scale: _c.isAnimating ? s : 1, child: child);
        },
      );
}

/// The one primary button of a card: a green claim with a gift on its start side.
class HubClaimButton extends StatelessWidget {
  const HubClaimButton({super.key, required this.label, required this.onTap, this.height = 52, this.enabled = true, this.buttonKey});
  final String label;
  final VoidCallback? onTap;
  final double height;
  final bool enabled;
  final Key? buttonKey;

  @override
  Widget build(BuildContext context) => ChunkyButton(
        key: buttonKey,
        height: height,
        width: double.infinity,
        color: Ds.primary,
        enabled: enabled,
        onTap: onTap,
        child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          const GameIconView(GameIcon.gift, size: 22, tint: Colors.white),
          const SizedBox(width: 8),
          Flexible(
            child: Text(label, maxLines: 2, textAlign: TextAlign.center, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w900, color: Colors.white, height: 1.1)),
          ),
        ]),
      );
}

/// The one look of every optional rewarded-video offer inside the hub: the game-wide gold "gift" button ([giftContent]:
/// gift glyph, the offer with its reward amount, the AD tag). Whether and when it shows is decided by its caller.
class HubWatchButton extends StatelessWidget {
  const HubWatchButton({super.key, required this.label, required this.onTap, this.enabled = true, this.buttonKey, this.height = 48});
  final String label;
  final VoidCallback? onTap;
  final bool enabled;
  final Key? buttonKey;
  final double height;

  @override
  Widget build(BuildContext context) => ChunkyButton(
        key: buttonKey,
        height: height,
        width: double.infinity,
        color: Ds.gift,
        enabled: enabled,
        onTap: onTap,
        padding: const EdgeInsets.symmetric(horizontal: Ds.s8, vertical: 2),
        child: giftContent(label, enabled: enabled, fontSize: 13),
      );
}

/// A small coloured chip with one line of text (state words such as "Here", "Done").
class HubTag extends StatelessWidget {
  const HubTag(this.text, {super.key, required this.color, this.icon});
  final String text;
  final Color color;
  final GameIcon? icon;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.14),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withValues(alpha: 0.7), width: 1.3),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          if (icon != null) ...[GameIconView(icon!, size: 14, tint: color), const SizedBox(width: 4)],
          Flexible(child: Text(text, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w900, color: color, height: 1.15))),
        ]),
      );
}
