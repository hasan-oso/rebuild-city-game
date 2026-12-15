/// Every building of the game. Stages use disjoint subsets, listed in stage{N}.json (`buildings`).
/// A scene "lane" is the index of the building inside its stage (plot order), NOT [BuildingId.index];
/// use `engine.bld(lane).id` to get the id of the building standing on a lane.
enum BuildingId {
  // stage 1 (village)
  bakery,
  market,
  well,
  // stage 2 (town)
  school,
  hospital,
  library,
  bank,
  // stage 3 (city)
  hotel,
  mall,
  factory,
  stadium,
  tower,
}

/// Customer look variants drawn by the art layer (0..3 are regular townsfolk).
const int kCustomerVariants = 4;

/// Form thresholds: level 0 = rubble (form 0); then one form per threshold reached.
/// (The authoritative list is `levelForms` in each stage{N}.json; this helper is a fallback for art tests.)
int formForLevel(int level, [List<int> thresholds = const [1, 12, 30]]) {
  var form = 0;
  for (var i = 0; i < thresholds.length; i++) {
    if (level >= thresholds[i]) form = i + 1;
  }
  return form;
}
