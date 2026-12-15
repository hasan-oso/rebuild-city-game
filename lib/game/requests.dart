// Citizen requests (REWORK_PLAN 3.2): decision cards with two choices. Pure logic; numbers in assets/config/requests.json,
// texts in ARB `req_<id>_text|_a|_b`.
import 'dart:math' as math;

/// One effect of a choice. [k]: c = coins (minutes of income, negative = a cost), g = gems, b = satisfaction bump,
/// m = income multiplier ([pct] for [sec] seconds).
class RequestEffect {
  const RequestEffect(this.k, this.value, [this.sec = 0]);
  final String k;
  final double value;
  final double sec;
  bool get isCost => k == 'c' && value < 0;
}

class RequestChoice {
  const RequestChoice(this.id, this.effects, this.followUp);
  final String id;
  final List<RequestEffect> effects;
  final String? followUp;
}

class RequestCard {
  RequestCard(Map<String, dynamic> j)
      : id = j['id'] as String,
        minSeconds = ((j['cond']?['min'] ?? 0) as num).toDouble(),
        types = [for (final t in (j['cond']?['types'] as List? ?? const [])) t as String],
        lowNeed = j['cond']?['low']?['need'] as String?,
        lowBelow = ((j['cond']?['low']?['below'] ?? 0) as num).toDouble(),
        after = j['cond']?['after'] as String?,
        city = (j['city'] as num?)?.toInt(),
        choices = [
          for (final c in j['choices'] as List)
            RequestChoice(
              (c as Map<String, dynamic>)['id'] as String,
              [
                for (final e in c['effects'] as List)
                  RequestEffect(
                    (e as Map<String, dynamic>)['k'] as String,
                    ((e['min'] ?? e['n'] ?? e['pts'] ?? e['pct'] ?? 0) as num).toDouble(),
                    ((e['sec'] ?? 0) as num).toDouble(),
                  ),
              ],
              c['followUp'] as String?,
            ),
        ];
  final String id;
  final double minSeconds;
  final List<String> types;
  final String? lowNeed;
  final double lowBelow;
  final String? after;

  /// City number (1-based) this card belongs to; null = shared by every city.
  final int? city;
  final List<RequestChoice> choices;
  bool get isChain => after != null;
}

class RequestsConfig {
  RequestsConfig(Map<String, dynamic> j)
      : cards = [for (final c in j['cards'] as List) RequestCard(c as Map<String, dynamic>)],
        minSeconds = ((j['pacing']['minSeconds']) as num).toDouble(),
        maxSeconds = ((j['pacing']['maxSeconds']) as num).toDouble(),
        firstAfterSeconds = ((j['pacing']['firstAfterSeconds']) as num).toDouble(),
        followUpDelaySeconds = ((j['pacing']['followUpDelaySeconds']) as num).toDouble(),
        coinMinute = ((j['values']['coinMinute']) as num).toDouble(),
        gem = ((j['values']['gem']) as num).toDouble(),
        bumpPoint = ((j['values']['bumpPoint']) as num).toDouble(),
        maxGap = ((j['values']['maxGap']) as num).toDouble() {
    final ids = {for (final c in cards) c.id};
    if (ids.length != cards.length) throw const FormatException('requests.json: duplicate card id');
    for (final c in cards) {
      if (c.choices.length != 2) throw FormatException('requests.json: ${c.id} needs two choices');
      for (final ch in c.choices) {
        if (ch.followUp != null && !ids.contains(ch.followUp)) throw FormatException('requests.json: unknown followUp ${ch.followUp}');
      }
    }
  }
  final List<RequestCard> cards;
  final double minSeconds, maxSeconds, firstAfterSeconds, followUpDelaySeconds, coinMinute, gem, bumpPoint, maxGap;

  RequestCard? byId(String id) {
    for (final c in cards) {
      if (c.id == id) return c;
    }
    return null;
  }

  /// Balance model: what a choice is worth in "minutes of income".
  double valueOf(RequestChoice c) {
    var v = 0.0;
    for (final e in c.effects) {
      v += switch (e.k) {
        'c' => e.value * coinMinute,
        'g' => e.value * gem,
        'b' => e.value * bumpPoint,
        'm' => e.value / 100 * e.sec / 60,
        _ => 0,
      };
    }
    return v;
  }
}

/// What the engine tells the picker about the city.
typedef CityProbe = ({double playSeconds, int Function(String type) countOf, double Function(String need) needPercent});

/// Pure picker + pacing. [seen] = ids already answered, oldest first (a LinkedHashSet keeps that order); [due] = chain cards
/// with their due play-second.
class RequestPicker {
  /// Share of the draws that go to the cards of the player's own city when both kinds are eligible.
  static const double cityShare = 2 / 3;

  /// The next card to show, or null. Chain cards first (when due). Otherwise the eligible cards are split into the
  /// city's own cards ([city] > 0, `RequestCard.city == city`) and the shared ones; when both kinds can be drawn, the city
  /// kind gets [cityShare] of the draws. Inside a kind an unseen card comes first; when all were seen a card is only
  /// drawn if fewer than half of the eligible deck was shown since it last appeared (so no card returns early).
  /// Cards of other cities are never eligible; with [city] 0 every card is eligible and counts as one kind.
  static RequestCard? pick(RequestsConfig cfg, CityProbe city, Set<String> seen, Map<String, double> due, math.Random rng, {int cityNo = 0}) {
    for (final e in due.entries) {
      if (city.playSeconds >= e.value) {
        final c = cfg.byId(e.key);
        if (c != null) return c;
      }
    }
    bool eligible(RequestCard c) {
      if (c.isChain || city.playSeconds < c.minSeconds) return false;
      if (cityNo > 0 && c.city != null && c.city != cityNo) return false;
      for (final t in c.types) {
        if (city.countOf(t) == 0) return false;
      }
      if (c.lowNeed != null && city.needPercent(c.lowNeed!) >= c.lowBelow) return false;
      return true;
    }

    final all = [for (final c in cfg.cards) if (eligible(c)) c];
    if (all.isEmpty) return null;
    // the most recent ceil(n / 2) eligible cards of the history are blocked
    final inDeck = {for (final c in all) c.id};
    final recent = [for (final id in seen) if (inDeck.contains(id)) id];
    final blockCount = (all.length + 1) ~/ 2;
    final blocked = recent.length <= blockCount ? recent.toSet() : recent.sublist(recent.length - blockCount).toSet();

    List<RequestCard> candidates(List<RequestCard> kind) {
      final fresh = [for (final c in kind) if (!seen.contains(c.id)) c];
      if (fresh.isNotEmpty) return fresh;
      return [for (final c in kind) if (!blocked.contains(c.id)) c];
    }

    final own = cityNo > 0 ? [for (final c in all) if (c.city == cityNo) c] : const <RequestCard>[];
    final shared = cityNo > 0 ? [for (final c in all) if (c.city != cityNo) c] : all;
    final ownPool = candidates(own), sharedPool = candidates(shared);
    final List<RequestCard> pool;
    if (ownPool.isNotEmpty && sharedPool.isNotEmpty) {
      pool = rng.nextDouble() < cityShare ? ownPool : sharedPool;
    } else if (ownPool.isNotEmpty || sharedPool.isNotEmpty) {
      pool = ownPool.isNotEmpty ? ownPool : sharedPool;
    } else {
      // everything is blocked (a deck of one card): the card seen longest ago
      final oldest = recent.isEmpty ? all.first.id : recent.first;
      return cfg.byId(oldest) ?? all.first;
    }
    return pool[rng.nextInt(pool.length)];
  }
}
