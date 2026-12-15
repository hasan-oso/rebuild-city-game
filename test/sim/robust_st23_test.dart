// ignore_for_file: avoid_print
import 'package:flutter_test/flutter_test.dart';
import 'package:omranha/game/config.dart';

import 'r3_common.dart';
import 'sim_support.dart';

/// R8 robustness of cities 2 and 3: similar play gives similar times. The ideal player (no ads) and the ad watcher play
/// ten seeds of every city; every run finishes and the slowest run is within a few percent of the median, so a small
/// perturbation of the play (an ad at another second, another card, another lot) can never double a finish time.
/// Before the fix city 3 had one seed in ten whose layout (an industrial lot beside the homes, adjacency -12) held the
/// satisfaction near 90 for the whole city: ideal 322 min against a median of 234 (x1.38), ad watcher 242 against 183 (x1.32).
const _seeds10 = [1, 2, 3, 4, 5, 6, 7, 8, 9, 10];

void main() {
  final cfg = EconomyConfig.loadFile();
  for (final st in [1, 2]) {
    for (final ads in [false, true]) {
      test('city ${st + 1} ${ads ? 'ad watcher' : 'ideal'}: seeds 1-10 all finish, slowest / median <= ${ads ? '1.12' : '1.15'}', () {
        final runs = [for (final s in _seeds10) runStage(cfg, r3Ideal(ads: ads), s, st).stages.first];
        final mins = [for (final r in runs) r.duration / 60]..sort();
        final median = (mins[4] + mins[5]) / 2;
        print('robust city ${st + 1} ${ads ? 'ads' : 'ideal'}: ${[for (final r in runs) (r.duration / 60).toStringAsFixed(1)]} '
            'median ${median.toStringAsFixed(1)} slowest ${mins.last.toStringAsFixed(1)} x${(mins.last / median).toStringAsFixed(3)}');
        for (var i = 0; i < runs.length; i++) {
          expect(runs[i].finished, isTrue, reason: 'seed ${_seeds10[i]} must finish: ${runs[i].stall}');
        }
        expect(mins.last / median, lessThanOrEqualTo(ads ? 1.12 : 1.15), reason: 'slowest / median');
      }, timeout: const Timeout(Duration(minutes: 20)));
    }
  }
}
