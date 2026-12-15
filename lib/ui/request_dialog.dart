import 'package:flutter/material.dart';

import '../game/engine.dart';
import '../game/format.dart';
import '../game/requests.dart';
import '../l10n/gen/app_localizations.dart';
import 'chunky.dart';
import 'design.dart';
import 'request_texts.dart';

/// The effect of one choice as short lines ("Costs 4.2K coins", "Mood +3"), shown under the button BEFORE choosing.
List<String> requestEffectLines(AppLocalizations l, GameEngine engine, RequestChoice c) {
  final out = <String>[];
  for (final e in c.effects) {
    switch (e.k) {
      case 'c':
        final v = fmtNum(engine.requestCoins(e));
        out.add(e.value < 0 ? l.reqCostCoins(v) : l.reqEffectCoins(v));
      case 'g':
        out.add(l.reqEffectGems(e.value.round().toString()));
      case 'b':
        out.add(l.reqEffectMood(e.value.toStringAsFixed(e.value == e.value.roundToDouble() ? 0 : 1)));
      case 'm':
        final p = '${e.value > 0 ? '+' : ''}${e.value.round()}%';
        out.add(l.reqEffectBoost(p, (e.sec / 60).toStringAsFixed(0)));
    }
  }
  return out;
}

/// Decision card: a short situation and two choices with their effects visible. Pops the chosen index (0 / 1) or null.
class RequestDialog extends StatelessWidget {
  const RequestDialog({super.key, required this.engine, required this.card});
  final GameEngine engine;
  final RequestCard card;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final t = requestTexts(l, card.id);
    final labels = [t.a, t.b];
    return Dialog(
      backgroundColor: Colors.transparent,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 330),
        child: ChunkyPanel(
          color: Ds.surface,
          radius: Ds.rLg + 2,
          padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(l.reqTitle, textAlign: TextAlign.center, style: DsText.label.copyWith(fontSize: 14)),
              const SizedBox(height: 6),
              Text(t.text, textAlign: TextAlign.center, style: DsText.title.copyWith(fontSize: 19)),
              const SizedBox(height: 12),
              for (var i = 0; i < 2; i++) ...[
                if (i > 0) const SizedBox(height: 10),
                ChunkyButton(
                    key: ValueKey('request-choice-$i'),
                    onTap: engine.canAnswerRequest(i) ? () => Navigator.pop(context, i) : null,
                    enabled: engine.canAnswerRequest(i),
                    color: i == 0 ? Ds.primary : Ds.secondary,
                    height: 62,
                    width: double.infinity,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(labels[i], maxLines: 1, style: DsText.button.copyWith(fontSize: 16)),
                        Text(requestEffectLines(l, engine, card.choices[i]).join('  ·  '),
                            maxLines: 2, textAlign: TextAlign.center, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Colors.white)),
                      ],
                    ),
                  ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
