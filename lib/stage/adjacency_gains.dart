// What a just-built building gives its built neighbours (plan 8 "game feel"): the number shown floating over each
// neighbour that gains, so the player SEES the adjacency rules work. Read-only over the city logic.
import '../game/adjacency.dart';
import '../game/city.dart';

/// Neighbours of [parcel] (built ones) and the percent points they gain from the building standing on [parcel]:
/// the difference between the neighbourhood evaluation with and without it. Only gains of at least [minGain] points
/// are returned. Empty in a city without an adjacency graph.
Map<int, double> adjacencyGains(CityConfig cfg, List<ParcelSlot> parcels, int parcel, {double minGain = 1}) {
  final adj = cfg.adjacency, g = cfg.neighbors;
  if (adj == null || g == null || parcel < 0 || parcel >= parcels.length || parcel >= g.length) return const {};
  final withIt = CityEngine.adjParcels(cfg, parcels);
  if (!withIt[parcel].built) return const {};
  final without = List<AdjParcel>.of(withIt)..[parcel] = AdjParcel(parcelZone: cfg.parcels[parcel].zone);
  final a = evaluateAdjacency(adj, g, withIt);
  final b = evaluateAdjacency(adj, g, without);
  final out = <int, double>{};
  for (final q in g[parcel]) {
    if (q < 0 || q >= parcels.length || !withIt[q].built) continue;
    final d = a.score[q] - b.score[q];
    if (d >= minGain) out[q] = d;
  }
  return out;
}
