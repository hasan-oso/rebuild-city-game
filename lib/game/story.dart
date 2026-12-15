// Story beats (assets/config/story.json): short illustrated dialogues that appear at fixed moments.
// Texts live only in the ARB files (`titleKey`, `pageKeys`); this file is pure data + parsing.

/// Names of the trigger types of `story.json` (`when.type`).
abstract final class StoryTrigger {
  static const String firstLaunch = 'firstLaunch';
  static const String stageStart = 'stageStart';
  static const String built = 'built';
  static const String level = 'level';
  static const String questsClaimed = 'questsClaimed';
  static const String stageReady = 'stageReady';
  static const String gameComplete = 'gameComplete';
  static const String firstVip = 'firstVip';
  static const String firstGold = 'firstGold';
  static const String firstAutomation = 'firstAutomation';
  static const String combo = 'combo';
  static const String lifetimeCollected = 'lifetimeCollected';

  // City (all stage-bound, they need a "stage"):
  /// A problem of `kind` (any kind when omitted) appeared in the stage.
  static const String problemFirst = 'problemFirst';

  /// `count` house levels stand in the stage (each finished build or upgrade of a house counts).
  static const String housesBuilt = 'housesBuilt';

  /// The stage's population reached `count`.
  static const String populationReached = 'populationReached';

  /// The city rating reached `stars` in the stage.
  static const String cityStars = 'cityStars';

  /// v3: `count` (default 1) finished buildings of type `building` stand (any city building when omitted).
  static const String buildingDone = 'buildingDone';

  /// v3: district `district` was bought (`count` districts, default 1, when omitted).
  static const String districtBought = 'districtBought';

  /// v3: the satisfaction reached `min` in the stage.
  static const String satisfactionReached = 'satisfactionReached';

  /// Every trigger type the engine understands.
  static const Set<String> all = {
    firstLaunch,
    stageStart,
    built,
    level,
    questsClaimed,
    stageReady,
    gameComplete,
    firstVip,
    firstGold,
    firstAutomation,
    combo,
    lifetimeCollected,
    problemFirst,
    housesBuilt,
    populationReached,
    cityStars,
    buildingDone,
    districtBought,
    satisfactionReached,
  };

  /// The city triggers.
  static const Set<String> city = {
    problemFirst,
    housesBuilt,
    populationReached,
    cityStars,
    buildingDone,
    districtBought,
    satisfactionReached,
  };

  /// Triggers that belong to one stage: they can only fire while that stage is the current one.
  static const Set<String> stageBound = {
    stageStart,
    built,
    level,
    questsClaimed,
    stageReady,
    problemFirst,
    housesBuilt,
    populationReached,
    cityStars,
    buildingDone,
    districtBought,
    satisfactionReached,
  };
}

/// When a beat becomes available. `type` is one of [StoryTrigger.all]; the other fields are filled
/// only for the types that need them (0 / '' otherwise). [stage] is 1-based, [lane] 0-based.
class StoryWhen {
  const StoryWhen(this.type, {this.stage = 0, this.lane = 0, this.level = 0, this.count = 0, this.key = '', this.afterPlay = 0});

  factory StoryWhen.fromJson(Map<String, dynamic> j) {
    final type = j['type'] as String;
    if (!StoryTrigger.all.contains(type)) throw FormatException('unknown story trigger "$type"');
    int n(String k) => ((j[k] ?? 0) as num).toInt();
    final w = StoryWhen(
      type,
      stage: n('stage'),
      lane: n('lane'),
      level: n('level'),
      count: j.containsKey('stars')
          ? n('stars')
          : j.containsKey('min')
              ? n('min')
              : n('count'),
      key: (j['kind'] ?? j['building'] ?? j['district'] ?? j['id'] ?? '') as String,
      afterPlay: n('afterPlay'),
    );
    if (StoryTrigger.stageBound.contains(type) && w.stage < 1) {
      throw FormatException('story trigger "$type" needs a 1-based "stage"');
    }
    return w;
  }

  final String type;

  /// Seconds of active play the stage must have before the beat may open (0 = no wait): the first minutes belong to the first taps.
  final int afterPlay;

  /// 1-based stage the trigger belongs to ([StoryTrigger.stageBound] only).
  final int stage;

  /// 0-based lane inside the stage (`built`, `level`).
  final int lane;

  /// Building level (`level`).
  final int level;

  /// Number of claimed quests (`questsClaimed`), combo chain (`combo`), lifetime bubbles (`lifetimeCollected`),
  /// house levels (`housesBuilt`), population (`populationReached`), stars (`cityStars`, JSON key `stars`),
  /// buildings (`buildingDone`), districts (`districtBought`) or satisfaction (`satisfactionReached`, JSON key `min`).
  final int count;

  /// Problem kind (`problemFirst`, JSON key `kind`), building type (`buildingDone`, JSON key `building`) or
  /// district (`districtBought`, JSON key `district`); '' = any.
  final String key;

  bool get isStageBound => StoryTrigger.stageBound.contains(type);
}

/// One story beat: a title and 1..3 pages told by [speaker] (`narrator|elder|teacher|engineer`).
class StoryBeat {
  const StoryBeat(this.id, this.when, this.speaker, this.titleKey, this.pageKeys, {this.quietForReturning = false});

  factory StoryBeat.fromJson(Map<String, dynamic> j) {
    final pages = [for (final p in j['pageKeys'] as List) p as String];
    if (pages.isEmpty) throw FormatException('story beat ${j['id']} has no pages');
    return StoryBeat(
      j['id'] as String,
      StoryWhen.fromJson(j['when'] as Map<String, dynamic>),
      j['speaker'] as String,
      j['titleKey'] as String,
      pages,
      quietForReturning: j['quietForReturning'] == true,
    );
  }

  final String id;
  final StoryWhen when;
  final String speaker;
  final String titleKey;
  final List<String> pageKeys;

  /// A returning player (the intro already seen when the game starts) whose condition already holds never gets this beat.
  final bool quietForReturning;

  static const Set<String> speakers = {'narrator', 'elder', 'teacher', 'engineer'};
}

/// Parses story.json (`{"beats": [...]}`): ids must be unique, speakers known.
List<StoryBeat> parseStory(Map<String, dynamic> j) {
  final beats = [for (final b in j['beats'] as List) StoryBeat.fromJson(b as Map<String, dynamic>)];
  final ids = <String>{};
  for (final b in beats) {
    if (!ids.add(b.id)) throw FormatException('duplicate story beat id ${b.id}');
    if (!StoryBeat.speakers.contains(b.speaker)) {
      throw FormatException('story beat ${b.id}: unknown speaker "${b.speaker}"');
    }
  }
  return beats;
}
