// Rework R5: loads the new cities 4 and 5 next to the shipped ones, without touching economy.json / the ARB files.
import 'dart:convert';
import 'dart:io';

import 'package:omranha/game/config.dart';

/// R5_CFG = a copy of assets/config used by the tuning runs (test/sim/r5_calibrate_test.dart); default: the real folder.
final r5Dir = Platform.environment['R5_CFG'] ?? 'assets/config';

/// The lane ids of stages 4 and 5 are NEW BuildingId names (ids.dart does not have them yet); until the engine learns
/// them, tests and sims map them to the five ids of stage 3 (the economy does not care about the name).
const r5StandIn = {
  'fishery': 'hotel', 'tradehouse': 'mall', 'shipyard': 'factory', 'ferry': 'stadium', 'harbour': 'tower',
  'greenhouse': 'hotel', 'ecomarket': 'mall', 'solarfarm': 'factory', 'techlab': 'stadium', 'ecotower': 'tower',
};

String r5Read(String name) => File('$r5Dir/$name').readAsStringSync();
Map<String, dynamic> r5Json(String name) => json.decode(r5Read(name)) as Map<String, dynamic>;

String r5StageText(int n) {
  var s = r5Read('stage$n.json');
  if (n >= 4) {
    r5StandIn.forEach((k, v) => s = s.replaceAll('"id": "$k"', '"id": "$v"'));
  }
  return s;
}

/// adjacency.json with the `stage4` / `stage5` blocks of adjacency_r5.json added.
Map<String, dynamic> r5Adjacency() {
  final adj = r5Json('adjacency.json');
  final r5 = r5Json('adjacency_r5.json');
  adj['stage4'] = r5['stage4'];
  adj['stage5'] = r5['stage5'];
  return adj;
}

/// requests.json with the cards of requests_r5.json appended.
Map<String, dynamic> r5Requests() {
  final req = r5Json('requests.json');
  (req['cards'] as List).addAll(r5Json('requests_r5.json')['cards'] as List);
  return req;
}

/// Five stages: 1..3 as shipped, 4 and 5 from the R5 files.
EconomyConfig r5Config() {
  final eco = r5Json('economy.json');
  eco['stageCount'] = 5;
  return EconomyConfig.fromJsonStrings(
    json.encode(eco),
    [for (var i = 1; i <= 5; i++) r5StageText(i)],
    story: r5Read('story.json'),
    achievements: r5Read('achievements.json'),
    cities: [for (var i = 1; i <= 5; i++) r5Read('city$i.json')],
    managers: r5Read('managers.json'),
    council: r5Read('council.json'),
    region: r5Read('region.json'),
    adjacency: json.encode(r5Adjacency()),
    requests: json.encode(r5Requests()),
    challenges: r5Read('challenges.json'),
    landmarks: r5Read('landmarks.json'),
    newTerm: r5Read('new_term.json'),
  );
}

/// (size, district) of every parcel of an art json (assets/stages/stageN/city.json).
List<(String, String)> r5ArtParcels(File f) {
  final j = json.decode(f.readAsStringSync()) as Map<String, dynamic>;
  return [for (final p in j['parcels'] as List) ((p as Map)['size'] as String, p['district'] as String)];
}
