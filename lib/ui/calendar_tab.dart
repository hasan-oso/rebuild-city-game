import 'package:flutter/material.dart';

import '../ads/ad_service.dart';
import '../art/icon_art.dart';
import '../art/palette.dart';
import '../game/engine.dart';
import '../game/mayor_calendar.dart';
import '../l10n/gen/app_localizations.dart';
import 'challenges_tab.dart' show RunAd;
import 'hub_tab_icons.dart';
import 'design.dart';
import 'hub_widgets.dart';
import 'retention_widgets.dart';
import 'widgets.dart';

/// The Mayor's calendar (R8), a tab of the hub: today's gift with one tap, the fixed 7-day strip, the 28-day track with
/// its four chests, and an honest state for a missed day (freeze, streak drop, optional repair ad). It is a fixed,
/// visible schedule: nothing here is random. [clock] gives "now" (tests inject it).
class CalendarTab extends StatefulWidget {
  const CalendarTab({super.key, required this.engine, this.ads, this.runAd, this.clock});
  final GameEngine engine;
  final AdService? ads;
  final RunAd? runAd;
  final DateTime Function()? clock;

  @override
  State<CalendarTab> createState() => _CalendarTabState();
}

class _CalendarTabState extends State<CalendarTab> {
  String? _toast;
  bool _busy = false;

  GameEngine get engine => widget.engine;
  DateTime get _now => widget.clock?.call() ?? DateTime.now();

  Future<void> _claim(AppLocalizations l, {required bool doubled}) async {
    if (_busy) return;
    if (doubled) {
      setState(() => _busy = true);
      final ok = await widget.runAd!(RewardedKind.questDouble);
      if (!mounted) return;
      setState(() => _busy = false);
      if (!ok) return; // no reward earned: today's gift stays claimable the normal way
    }
    final r = engine.claimCalendar(_now, adDoubled: doubled);
    if (r == null || !mounted) return;
    final lines = <String>[
      retPaidText(l, coins: r.paid.coins, gems: r.paid.gems, stars: r.paid.stars),
      if (r.claim.usedFreezes > 0) l.calendarFreezeUsed,
      if (r.claim.droppedSteps > 0) l.calendarDropped,
      if (r.claim.chests.isNotEmpty) l.calendarChestOpened,
    ];
    setState(() => _toast = lines.join('\n'));
  }

  Future<void> _repair(AppLocalizations l) async {
    if (_busy) return;
    setState(() => _busy = true);
    final ok = await widget.runAd!(RewardedKind.questDouble);
    if (!mounted) return;
    setState(() => _busy = false);
    if (!ok) return;
    if (engine.repairCalendar(_now)) setState(() => _toast = l.calendarRepairDone);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final cfg = engine.cfg.calendarCfg;
    if (cfg == null) return const SizedBox.shrink();
    final now = _now;
    final cal = engine.calendar;
    final claimable = engine.calendarClaimable(now);
    final tampered = engine.retClockTampered(now);
    final missed = engine.calendarMissed(now);
    final uncovered = engine.calendarUncovered(now);
    final adsOk = retAdReady(widget.ads, widget.runAd) && !_busy;

    final nextCell = engine.calendarNextCell(now);
    final doneCells = claimable ? nextCell - 1 : (cal.streak > 0 ? (cal.streak - 1) % 7 + 1 : 0);
    final todayDef = cfg.week[nextCell - 1];
    final today = engine.calendarTodayReward(now);
    final canRepair = claimable && engine.calendarCanRepair(now);
    final repairWait = claimable && uncovered > 0 && !canRepair ? engine.calendarRepairWaitDays(now) : 0;

    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      HubPageHeader(
        icon: const HubTabIcon(HubTabGlyph.calendar, size: 30),
        title: l.calendarTitle,
        subtitle: l.hubSubCalendar,
        accent: Pal.gold,
      ),
      HubPanel(
        key: const ValueKey('calendar-card'),
        tone: claimable ? HubTone.gold : HubTone.plain,
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [
            HubRing(
              value: doneCells / 7,
              size: 62,
              color: Ds.primary,
              child: Text('${cal.streak}', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: Pal.ink, height: 1.1)),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(
                  l.calendarStreak(cal.streak),
                  key: const ValueKey('calendar-streak'),
                  style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w900, color: Pal.ink, height: 1.2),
                ),
                const SizedBox(height: 2),
                Text(
                  l.calendarStreakBest(cal.bestStreak),
                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: Pal.inkSoft),
                ),
                if (cal.freezes > 0) ...[
                  const SizedBox(height: 4),
                  HubTag(l.calendarFreeze(cal.freezes), color: const Color(0xFF0284C7)),
                ],
              ]),
            ),
          ]),
          const SizedBox(height: 10),
          _WeekStrip(cfg: cfg, engine: engine, doneCells: doneCells, todayCell: claimable ? nextCell : -1),
          const SizedBox(height: 10),
          if (tampered)
            Text(
              l.calendarClockBack,
              key: const ValueKey('calendar-clock'),
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: Pal.danger, height: 1.25),
            )
          else if (claimable) ...[
            Row(children: [
              Text(l.calendarToday, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w900, color: Pal.ink)),
              const SizedBox(width: 8),
              Expanded(
                child: RetRewardChips(reward: today, coins: engine.retCoinsFor(today, minCoins: cfg.minCoins)),
              ),
            ]),
            if (missed > 0) ...[
              const SizedBox(height: 8),
              _MissedBox(
                missed: missed,
                covered: uncovered == 0,
                streakAfter: cal.streakAfterMisses(cfg, engine.retDay(now)),
                canRepair: canRepair,
                repairWait: repairWait,
              ),
            ],
            const SizedBox(height: 10),
            HubPulse(
              child: HubClaimButton(
                buttonKey: const ValueKey('calendar-claim'),
                label: l.calendarClaim,
                onTap: _busy ? null : () => _claim(l, doubled: false),
              ),
            ),
            if (canRepair && adsOk) ...[
              const SizedBox(height: 6),
              KeyedSubtree(
                key: const ValueKey('calendar-repair'),
                child: RetAdButton(label: l.calendarRepairAd, onTap: () => _repair(l)),
              ),
            ],
            if (todayDef.adDouble && adsOk) ...[
              const SizedBox(height: 6),
              KeyedSubtree(
                key: const ValueKey('calendar-double'),
                child: RetAdButton(label: l.calendarDouble, onTap: () => _claim(l, doubled: true)),
              ),
            ],
          ] else ...[
            Container(
              key: const ValueKey('calendar-claimed'),
              height: 44,
              alignment: Alignment.center,
              decoration: BoxDecoration(color: const Color(0xFFE2E8F0), borderRadius: BorderRadius.circular(14)),
              child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                const GameIconView(GameIcon.check, size: 20, tint: Pal.cashDark),
                const SizedBox(width: 6),
                Flexible(child: Text(l.calendarClaimed, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w900, color: Color(0xFF64748B)))),
              ]),
            ),
            const SizedBox(height: 6),
            Text(
              l.calendarTomorrow(cal.streak % 7 + 1),
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Pal.inkSoft),
            ),
          ],
          if (_toast != null) ...[
            const SizedBox(height: 8),
            Text(
              _toast!,
              key: const ValueKey('calendar-toast'),
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w900, color: Pal.cashDark, height: 1.25),
            ),
          ],
        ]),
      ),
      HubLabel(l.calendarTrackTitle, icon: const GameIconView(GameIcon.trophy, size: 20, tint: Pal.gold)),
      KeyedSubtree(
        key: const ValueKey('calendar-track'),
        child: HubPanel(
          padding: const EdgeInsets.all(10),
          child: _Track(engine: engine, cfg: cfg),
        ),
      ),
      Padding(
        padding: const EdgeInsets.fromLTRB(6, 8, 6, 0),
        child: Text(
          l.calendarFixedNote,
          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Pal.inkSoft, height: 1.25),
        ),
      ),
    ]);
  }
}

/// The 7 cells of the week; the cell of today glows, the cells already claimed show a check.
class _WeekStrip extends StatelessWidget {
  const _WeekStrip({required this.cfg, required this.engine, required this.doneCells, required this.todayCell});
  final CalendarConfig cfg;
  final GameEngine engine;
  final int doneCells;
  final int todayCell;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Row(children: [
      for (var i = 0; i < 7; i++) ...[
        if (i > 0) const SizedBox(width: 3),
        Expanded(child: _cell(l, i + 1)),
      ],
    ]);
  }

  Widget _cell(AppLocalizations l, int day) {
    final def = cfg.week[day - 1];
    final done = day <= doneCells;
    final today = day == todayCell;
    final r = def.reward;
    final icon = r.stars > 0 ? GameIcon.star : (r.gems > 0 ? GameIcon.gem : GameIcon.coin);
    final tint = r.stars > 0 ? null : (r.gems > 0 ? const Color(0xFF0284C7) : null);
    return Container(
      key: ValueKey('calendar-day-$day'),
      constraints: const BoxConstraints(minHeight: 60),
      padding: const EdgeInsets.symmetric(vertical: 4),
      decoration: BoxDecoration(
        color: today ? Pal.goldLight : (done ? const Color(0xFFE2E8F0) : Pal.sand),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: today ? Pal.gold : (done ? const Color(0xFF94A3B8) : Pal.purpleLight), width: today ? 2.5 : 1.5),
      ),
      child: Column(mainAxisSize: MainAxisSize.min, mainAxisAlignment: MainAxisAlignment.center, children: [
        Text(
          l.calendarDayLabel(day),
          maxLines: 1,
          style: TextStyle(fontSize: 12, fontWeight: FontWeight.w900, color: done ? const Color(0xFF64748B) : Pal.ink),
        ),
        const SizedBox(height: 2),
        if (done)
          const GameIconView(GameIcon.check, size: 18, tint: Pal.green)
        else
          GameIconView(icon, size: 18, tint: tint),
        if (!done && (r.gems > 0 || r.stars > 0))
          Text('+${r.stars > 0 ? r.stars : r.gems}', maxLines: 1, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: Pal.ink, height: 1.1)),
      ]),
    );
  }
}

/// What a missed day means right now, in plain words.
class _MissedBox extends StatelessWidget {
  const _MissedBox({required this.missed, required this.covered, required this.streakAfter, required this.canRepair, required this.repairWait});
  final int missed;
  final bool covered;
  final int streakAfter;
  final bool canRepair;
  final int repairWait;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    const style = TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: Pal.ink, height: 1.25);
    return KeyedSubtree(
      key: const ValueKey('calendar-missed'),
      child: HubPanel(
        color: covered ? const Color(0xFFE3F1FB) : _warnBg,
        border: covered ? const Color(0xFF0284C7) : Pal.danger,
        padding: const EdgeInsets.all(8),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(l.calendarMissedDays(missed), style: style.copyWith(fontWeight: FontWeight.w900)),
          if (covered)
            Text(l.calendarMissedCovered, style: style)
          else ...[
            Text(l.calendarStreakAfter(streakAfter), style: style),
            if (canRepair)
              Text(l.calendarRepairHint, style: style.copyWith(fontWeight: FontWeight.w700, color: Pal.inkSoft))
            else if (repairWait > 0)
              Text(l.calendarRepairWait(repairWait), style: style.copyWith(fontWeight: FontWeight.w700, color: Pal.inkSoft)),
          ],
        ]),
      ),
    );
  }

  static const Color _warnBg = Color(0xFFFFE3DC);
}

/// The 28-day track: 4 rows of 7 days, the days claimed in this cycle filled, a chest on days 7, 14, 21 and 28.
class _Track extends StatelessWidget {
  const _Track({required this.engine, required this.cfg});
  final GameEngine engine;
  final CalendarConfig cfg;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final length = cfg.trackLength;
    final done = engine.calendar.trackDays;
    final chestDays = <int, CalendarChestDef>{for (final c in cfg.chests) c.day: c};
    final rows = (length / 7).ceil();
    return Column(children: [
      for (var r = 0; r < rows; r++) ...[
        if (r > 0) const SizedBox(height: 3),
        Row(children: [
          for (var c = 0; c < 7; c++) ...[
            if (c > 0) const SizedBox(width: 3),
            Expanded(child: _day(l, r * 7 + c + 1, length, done, chestDays)),
          ],
        ]),
      ],
    ]);
  }

  Widget _day(AppLocalizations l, int day, int length, int done, Map<int, CalendarChestDef> chests) {
    if (day > length) return const SizedBox(height: 32);
    final reached = day <= done;
    final chest = chests[day];
    final next = day == done + 1;
    return Container(
      key: ValueKey('track-day-$day'),
      height: 32,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: reached ? Pal.cash : (chest != null ? Pal.goldLight : Pal.sand),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: next ? Pal.ink : (chest != null ? Pal.gold : Pal.curb), width: next ? 2.5 : 1.5),
      ),
      child: Semantics(
        label: chest != null ? l.calendarChest(day) : l.calendarDay(day),
        child: chest != null
            ? GameIconView(reached ? GameIcon.check : GameIcon.gift, size: 18, tint: reached ? Colors.white : null)
            : Text(
                '$day',
                maxLines: 1,
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w900, color: reached ? Colors.white : Pal.inkSoft, height: 1.1),
              ),
      ),
    );
  }
}
