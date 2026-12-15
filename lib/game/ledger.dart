class DisasterLedgerEvent {
  DisasterLedgerEvent({
    required this.type,
    required this.warnedAt,
    this.impactAt = 0.0,
    this.resolvedAt = 0.0,
    this.damageCoins = 0.0,
    this.hadShelter = false,
    List<String>? preparations,
  }) : preparations = preparations ?? [];

  final String type;
  final double warnedAt;
  double impactAt;
  double resolvedAt;
  double damageCoins;
  bool hadShelter;
  final List<String> preparations;
}

class EconomyLedger {
  EconomyLedger();

  // Coin income by source
  double buildingIncome = 0.0;
  double manualCollect = 0.0;
  double quests = 0.0;
  double trophies = 0.0;
  double adCoins = 0.0;
  double lowMoney = 0.0;
  double wheel = 0.0;
  double dailyGift = 0.0;
  double gemExchange = 0.0;
  double offline = 0.0;
  double retention = 0.0;

  // Counts of each ad watched
  final Map<String, int> adCounts = {};

  // Active play & upgrades count
  double activePlaySeconds = 0.0;
  int upgradesCount = 0;

  // Disaster tracking
  final List<DisasterLedgerEvent> disasters = [];

  void recordCoins(String source, double amount) {
    if (amount <= 0) return;
    switch (source) {
      case 'building':
        buildingIncome += amount;
      case 'manual':
        manualCollect += amount;
      case 'quest':
        quests += amount;
      case 'trophy':
        trophies += amount;
      case 'adCoins':
      case 'eventBreak':
        adCoins += amount;
      case 'lowMoney':
        lowMoney += amount;
      case 'wheel':
        wheel += amount;
      case 'dailyGift':
        dailyGift += amount;
      case 'gemExchange':
        gemExchange += amount;
      case 'offline':
        offline += amount;
      case 'retention':
        retention += amount;
      default:
        buildingIncome += amount;
    }
  }

  void recordAd(String kind) {
    adCounts[kind] = (adCounts[kind] ?? 0) + 1;
  }

  void recordUpgrade() {
    upgradesCount++;
  }

  void tick(double dt) {
    if (dt > 0) activePlaySeconds += dt;
  }

  void logDisasterWarning(String type, double time) {
    disasters.add(DisasterLedgerEvent(type: type, warnedAt: time));
  }

  void logDisasterImpact(String type, double time, double damage, bool shelter) {
    final d = disasters.where((e) => e.type == type && e.impactAt <= 0).lastOrNull;
    if (d != null) {
      d.impactAt = time;
      d.damageCoins = damage;
      d.hadShelter = shelter;
    }
  }

  void logDisasterResolved(String type, double time) {
    final d = disasters.where((e) => e.type == type && e.resolvedAt <= 0).lastOrNull;
    if (d != null) {
      d.resolvedAt = time;
    }
  }

  double get totalCoins =>
      buildingIncome +
      manualCollect +
      quests +
      trophies +
      adCoins +
      lowMoney +
      wheel +
      dailyGift +
      gemExchange +
      offline +
      retention;

  Map<String, double> get breakdown => {
        'Building Income': buildingIncome,
        'Manual Bubbles': manualCollect,
        'Quests': quests,
        'Trophies': trophies,
        'Free Coins Ad': adCoins,
        'Low Money Ad': lowMoney,
        'Lucky Wheel': wheel,
        'Daily Gift': dailyGift,
        'Gem Exchange': gemExchange,
        'Offline Earnings': offline,
        'Calendar, Rank, Visitors': retention,
      };

  void resetForStage() {
    buildingIncome = 0.0;
    manualCollect = 0.0;
    quests = 0.0;
    trophies = 0.0;
    adCoins = 0.0;
    lowMoney = 0.0;
    wheel = 0.0;
    dailyGift = 0.0;
    gemExchange = 0.0;
    offline = 0.0;
    retention = 0.0;
    adCounts.clear();
    activePlaySeconds = 0.0;
    upgradesCount = 0;
    disasters.clear();
  }
}
