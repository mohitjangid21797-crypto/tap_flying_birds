import 'dart:math' as math;
import 'dart:ui';

import 'game_config.dart';

enum GamePhase {
  ready,
  playing,
  paused,
  dying,
  gameOver,
}

class PipePair {
  PipePair({
    required this.x,
    required this.baseGapCenterY,
    required this.gapHeight,
    required this.kind,
    required this.hoverAmplitude,
    required this.hoverSpeed,
    required this.phase,
    this.gapPulseAmplitude = 0.0,
    this.gapPulseSpeed = 0.0,
    this.passed = false,
  });

  static const double skyDroneHitRadius = 24.0;

  double x;
  double baseGapCenterY;
  double gapHeight;
  final ObstacleKind kind;
  final double hoverAmplitude;
  final double hoverSpeed;
  final double phase;
  final double gapPulseAmplitude;
  final double gapPulseSpeed;
  bool passed;

  double currentGapCenterY(double elapsedTime) {
    if (hoverAmplitude <= 0.01) return baseGapCenterY;
    return baseGapCenterY +
        math.sin(elapsedTime * hoverSpeed + phase) * hoverAmplitude;
  }

  double currentGapHeight(double elapsedTime) {
    if (gapPulseAmplitude <= 0.01) return gapHeight;
    return gapHeight +
        math.sin(elapsedTime * gapPulseSpeed + phase) * gapPulseAmplitude;
  }

  double topPipeBottomAt(double elapsedTime) =>
      currentGapCenterY(elapsedTime) - currentGapHeight(elapsedTime) / 2;

  double bottomPipeTopAt(double elapsedTime) =>
      currentGapCenterY(elapsedTime) + currentGapHeight(elapsedTime) / 2;
}

class CoinPickup {
  CoinPickup({
    required this.x,
    required this.baseY,
    required this.phase,
    this.bobAmplitude = 6.0,
    this.bobSpeed = 4.0,
    this.collectRadius = 34.0,
    this.value = 1,
    this.collected = false,
  });

  double x;
  double baseY;
  final double phase;
  final double bobAmplitude;
  final double bobSpeed;
  final double collectRadius;
  final int value;
  bool collected;
}

class DiamondPickup {
  DiamondPickup({
    required this.x,
    required this.baseY,
    required this.phase,
    this.bobAmplitude = 8.0,
    this.bobSpeed = 4.8,
    this.collectRadius = 25.0,
    this.value = 1,
    this.collected = false,
  });

  double x;
  double baseY;
  final double phase;
  final double bobAmplitude;
  final double bobSpeed;
  final double collectRadius;
  final int value;
  bool collected;
}

class SkyCloud {
  SkyCloud({
    required this.x,
    required this.y,
    required this.scale,
    required this.speedFactor,
  });

  double x;
  double y;
  final double scale;
  final double speedFactor;
}

class FloatingFeedback {
  FloatingFeedback({
    required this.x,
    required this.y,
    required this.text,
    required this.color,
    required this.life,
    required this.maxLife,
  });

  double x;
  double y;
  final String text;
  final Color color;
  double life;
  final double maxLife;

  double get alpha => (life / maxLife).clamp(0.0, 1.0);
}

enum ParticleKind {
  burst,
  trail,
  feather,
}

class FlapParticle {
  FlapParticle({
    required this.x,
    required this.y,
    required this.vx,
    required this.vy,
    required this.size,
    required this.life,
    required this.maxLife,
    required this.color,
    this.kind = ParticleKind.burst,
    this.gravity = 320.0,
    this.drag = 0.0,
    this.rotation = 0.0,
    this.spin = 0.0,
  });

  double x;
  double y;
  double vx;
  double vy;
  double size;
  double life;
  final double maxLife;
  final Color color;
  final ParticleKind kind;
  final double gravity;
  final double drag;
  double rotation;
  final double spin;

  double get alpha => (life / maxLife).clamp(0.0, 1.0);
}

class DiamondPurchaseResult<T> {
  const DiamondPurchaseResult({
    required this.ok,
    required this.diamonds,
    required this.unlockedIds,
    this.reason,
  });

  final bool ok;
  final int diamonds;
  final List<T> unlockedIds;
  final String? reason;
}

class BirdUpgradeResult {
  const BirdUpgradeResult({
    required this.ok,
    required this.diamonds,
    required this.upgrades,
    required this.newLevel,
    this.reason,
  });

  final bool ok;
  final int diamonds;
  final Map<String, int> upgrades;
  final int newLevel;
  final String? reason;
}

class PillarDiamondMilestoneResult {
  const PillarDiamondMilestoneResult({
    required this.milestonesEarned,
    required this.diamondsAwarded,
    required this.newClaimedMilestones,
    this.latestMilestonePillars,
  });

  final int milestonesEarned;
  final int diamondsAwarded;
  final int newClaimedMilestones;
  final int? latestMilestonePillars;
}

class LevelUpRewardResult {
  const LevelUpRewardResult({
    required this.granted,
    required this.completedLevel,
    required this.coinsAwarded,
    required this.diamondsAwarded,
    required this.goldenCoins,
    required this.diamonds,
    required this.claimedLevelRewards,
  });

  final bool granted;
  final int completedLevel;
  final int coinsAwarded;
  final int diamondsAwarded;
  final int goldenCoins;
  final int diamonds;
  final List<int> claimedLevelRewards;
}

class CoinExchangeResult {
  const CoinExchangeResult({
    required this.ok,
    required this.goldenCoins,
    required this.diamonds,
    this.coinsSpent = 0,
    this.diamondsAdded = 0,
    this.deficit = 0,
    this.reason,
  });

  final bool ok;
  final int goldenCoins;
  final int diamonds;
  final int coinsSpent;
  final int diamondsAdded;
  final int deficit;
  final String? reason;
}

class AchievementStats {
  const AchievementStats({
    required this.totalPillars,
    required this.bestScore,
    required this.goldenCoins,
    required this.unlockedBirdsCount,
    required this.unlockedMapsCount,
  });

  final int totalPillars;
  final int bestScore;
  final int goldenCoins;
  final int unlockedBirdsCount;
  final int unlockedMapsCount;
}

class AchievementDef {
  const AchievementDef({
    required this.id,
    required this.title,
    required this.description,
    required this.diamondReward,
    required this.check,
  });

  final String id;
  final String title;
  final String description;
  final int diamondReward;
  final bool Function(AchievementStats stats) check;

  static final List<AchievementDef> all = <AchievementDef>[
    AchievementDef(
      id: 'first_flight',
      title: 'First Flight',
      description: 'Clear 10 Total Pillars',
      diamondReward: 15,
      check: (AchievementStats s) => s.totalPillars >= 10,
    ),
    AchievementDef(
      id: 'level_two_pilot',
      title: 'Sky Climber',
      description: 'Reach Level 2 (50 Pillars Cleared)',
      diamondReward: 25,
      check: (AchievementStats s) => s.totalPillars >= 50,
    ),
    AchievementDef(
      id: 'centurion_pillars',
      title: 'Centurion Flyer',
      description: 'Clear 100 Total Pillars',
      diamondReward: 40,
      check: (AchievementStats s) => s.totalPillars >= 100,
    ),
    AchievementDef(
      id: 'level_four_ace',
      title: 'Horizon Master',
      description: 'Reach Level 4 (225 Pillars Cleared)',
      diamondReward: 65,
      check: (AchievementStats s) => s.totalPillars >= 225,
    ),
    AchievementDef(
      id: 'sharpshooter_25',
      title: 'Sharpshooter',
      description: 'Score 25+ In A Single Run',
      diamondReward: 30,
      check: (AchievementStats s) => s.bestScore >= 25,
    ),
    AchievementDef(
      id: 'ace_pilot_50',
      title: 'Ace Pilot',
      description: 'Score 50+ In A Single Run',
      diamondReward: 60,
      check: (AchievementStats s) => s.bestScore >= 50,
    ),
    AchievementDef(
      id: 'golden_seeker',
      title: 'Coin Collector',
      description: 'Collect 15 Golden Coins',
      diamondReward: 35,
      check: (AchievementStats s) => s.goldenCoins >= 15,
    ),
    AchievementDef(
      id: 'collector_bird',
      title: 'Flock Collector',
      description: 'Unlock 3 Birds With Diamonds',
      diamondReward: 30,
      check: (AchievementStats s) => s.unlockedBirdsCount >= 3,
    ),
    AchievementDef(
      id: 'explorer_maps',
      title: 'World Explorer',
      description: 'Unlock 5 Maps With Diamonds',
      diamondReward: 45,
      check: (AchievementStats s) => s.unlockedMapsCount >= 5,
    ),
  ];
}

class CoinProgression {
  static const List<String> _rankTitles = <String>[
    'Rookie Pilot',
    'Sky Hopper',
    'Cloud Drifter',
    'Ridge Glider',
    'Canyon Flyer',
    'Gale Striker',
    'Storm Chaser',
    'Solar Ace',
    'Aurora Legend',
    'Sky Monarch',
  ];

  static String rankTitleForLevel(int level) {
    final int idx = (level - 1).clamp(0, _rankTitles.length - 1);
    return _rankTitles[idx];
  }

  /// Pillar-based progression:
  /// Lv1: 50, Lv2: 75, Lv3: 100, Lv4: 125, Lv5: 150, Lv6+: +25 per level.
  static int pillarsRequiredForLevel(int level) {
    final int safeLevel = math.max(1, level);
    return 50 + (safeLevel - 1) * 25;
  }

  static int cumulativePillarsForLevel(int level) {
    final int safeLevel = math.max(1, level);
    if (safeLevel <= 1) return 0;
    int total = 0;
    for (int l = 1; l < safeLevel; l++) {
      total += pillarsRequiredForLevel(l);
    }
    return total;
  }

  static int levelFromTotalPillars(int totalPillars) {
    final int pillars = math.max(0, totalPillars);
    int level = 1;
    int threshold = 0;
    while (true) {
      final int span = pillarsRequiredForLevel(level);
      if (pillars < threshold + span) {
        return level;
      }
      threshold += span;
      level += 1;
    }
  }

  static int pillarsIntoCurrentLevel(int totalPillars) {
    final int lvl = levelFromTotalPillars(totalPillars);
    return math.max(
        0, math.max(0, totalPillars) - cumulativePillarsForLevel(lvl));
  }

  static int pillarsSpanForCurrentLevel(int totalPillars) {
    final int lvl = levelFromTotalPillars(totalPillars);
    return pillarsRequiredForLevel(lvl);
  }

  static double progressInCurrentLevel(int totalPillars) {
    final int into = pillarsIntoCurrentLevel(totalPillars);
    final int span = pillarsSpanForCurrentLevel(totalPillars);
    return (into / span).clamp(0.0, 1.0);
  }

  static int pillarsRemainingToNextLevel(int totalPillars) {
    final int lvl = levelFromTotalPillars(totalPillars);
    return math.max(
        0, cumulativePillarsForLevel(lvl + 1) - math.max(0, totalPillars));
  }

  static double coinBobAmplitudeForLevel(int level) {
    return 6.0 + math.min(22.0, math.max(0, level - 1) * 3.5);
  }

  static double coinBobSpeedForLevel(int level) {
    return 4.0 + math.min(3.2, math.max(0, level - 1) * 0.5);
  }

  static double coinCollectRadiusForLevel(int level) {
    return math.max(24.0, 34.0 - math.max(0, level - 1) * 1.2);
  }

  static double coinVerticalOffsetForLevel(int level, int spawnIndex) {
    if (level <= 1) return 0.0;
    final double dir = spawnIndex.isEven ? 1.0 : -1.0;
    return dir * math.min(30.0, (level - 1) * 5.5);
  }

  static int distanceMetersFromScroll(double worldScroll) {
    if (!worldScroll.isFinite || worldScroll <= 0) return 0;
    return (worldScroll / 36.0).floor();
  }

  // Free Fire-style rare Diamond logic: rare drop intervals & level-scaling difficulty.
  static int pillarsPerDiamondForLevel(int level) {
    final int lv = math.max(1, level);
    if (lv <= 1) return 12;
    return 12 + (lv - 1) * 5 + (((lv - 1) * (lv - 2) * 3) ~/ 2);
  }

  static double diamondDropChanceForLevel(int level) {
    final int lv = math.max(1, level);
    return math.max(0.15, 0.68 - (lv - 1) * 0.09);
  }

  static double diamondBobAmplitudeForLevel(int level) {
    final int lv = math.max(1, level);
    return 8.0 + math.min(30.0, (lv - 1) * 5.0);
  }

  static double diamondBobSpeedForLevel(int level) {
    final int lv = math.max(1, level);
    return 4.8 + math.min(4.2, (lv - 1) * 0.7);
  }

  static double diamondCollectRadiusForLevel(int level) {
    final int lv = math.max(1, level);
    return math.max(17.0, 25.0 - (lv - 1) * 1.6);
  }

  static double diamondVerticalOffsetForLevel(int level, int spawnIndex) {
    final int lv = math.max(1, level);
    final double dir = spawnIndex.isEven ? 1.0 : -1.0;
    return dir * math.min(38.0, 12.0 + (lv - 1) * 6.0);
  }

  static double diamondJackpotChanceForLevel(int level) {
    final int lv = math.max(1, level);
    return math.max(0.05, 0.22 - (lv - 1) * 0.03);
  }

  static bool isMapUnlocked(GameMap map, List<String> unlockedMapIds) =>
      map.diamondPrice == 0 || unlockedMapIds.contains(map.id);

  static bool isBirdUnlocked(
    BirdSkin bird, {
    List<String> purchasedIds = const <String>[],
  }) =>
      bird.diamondPrice == 0 || purchasedIds.contains(bird.name);

  static bool isPremiumSkinUnlocked(
    PremiumBirdSkin skin,
    List<String> purchasedIds,
  ) =>
      purchasedIds.contains(skin.name);

  static bool isHomeTurfMatch(BirdSkin bird, GameMap map) =>
      map.recommendedBird == bird;

  static GameMap? nextLockedMap(List<String> unlockedMapIds) {
    for (final GameMap map in GameMap.values) {
      if (!isMapUnlocked(map, unlockedMapIds)) return map;
    }
    return null;
  }

  static DiamondPurchaseResult<String> unlockMapWithDiamonds(
    GameMap map,
    int diamonds,
    List<String> unlockedMapIds,
  ) {
    if (isMapUnlocked(map, unlockedMapIds)) {
      return DiamondPurchaseResult<String>(
        ok: false,
        diamonds: diamonds,
        unlockedIds: List<String>.from(unlockedMapIds),
        reason: 'already_unlocked',
      );
    }
    final int safeDiamonds = math.max(0, diamonds);
    if (safeDiamonds < map.diamondPrice) {
      return DiamondPurchaseResult<String>(
        ok: false,
        diamonds: safeDiamonds,
        unlockedIds: List<String>.from(unlockedMapIds),
        reason: 'insufficient_diamonds',
      );
    }
    final Set<String> next = Set<String>.from(unlockedMapIds)..add(map.id);
    return DiamondPurchaseResult<String>(
      ok: true,
      diamonds: safeDiamonds - map.diamondPrice,
      unlockedIds: next.toList(),
    );
  }

  static DiamondPurchaseResult<String> unlockBirdWithDiamonds(
    String birdId,
    int price,
    int diamonds,
    List<String> purchasedBirdIds,
  ) {
    if (price <= 0 || purchasedBirdIds.contains(birdId)) {
      return DiamondPurchaseResult<String>(
        ok: false,
        diamonds: diamonds,
        unlockedIds: List<String>.from(purchasedBirdIds),
        reason: 'already_unlocked',
      );
    }
    final int safeDiamonds = math.max(0, diamonds);
    if (safeDiamonds < price) {
      return DiamondPurchaseResult<String>(
        ok: false,
        diamonds: safeDiamonds,
        unlockedIds: List<String>.from(purchasedBirdIds),
        reason: 'insufficient_diamonds',
      );
    }
    final Set<String> next = Set<String>.from(purchasedBirdIds)..add(birdId);
    return DiamondPurchaseResult<String>(
      ok: true,
      diamonds: safeDiamonds - price,
      unlockedIds: next.toList(),
    );
  }

  static const int maxBirdUpgradeLevel = 5;

  static const List<int> birdUpgradeCosts = <int>[25, 50, 90, 140, 210];

  static int birdUpgradeCost(int currentLevel) {
    if (currentLevel < 0 || currentLevel >= maxBirdUpgradeLevel) return 0;
    return birdUpgradeCosts[currentLevel];
  }

  static int birdUpgradeLevelFor(
    String birdId,
    Map<String, int> upgrades,
  ) =>
      (upgrades[birdId] ?? 0).clamp(0, maxBirdUpgradeLevel);

  static BirdUpgradeResult upgradeBirdWithDiamonds(
    String birdId,
    int diamonds,
    Map<String, int> upgrades,
  ) {
    final int curLv = birdUpgradeLevelFor(birdId, upgrades);
    if (curLv >= maxBirdUpgradeLevel) {
      return BirdUpgradeResult(
        ok: false,
        diamonds: diamonds,
        upgrades: Map<String, int>.from(upgrades),
        newLevel: curLv,
        reason: 'max_level',
      );
    }
    final int cost = birdUpgradeCost(curLv);
    final int safeDiamonds = math.max(0, diamonds);
    if (safeDiamonds < cost) {
      return BirdUpgradeResult(
        ok: false,
        diamonds: safeDiamonds,
        upgrades: Map<String, int>.from(upgrades),
        newLevel: curLv,
        reason: 'insufficient_diamonds',
      );
    }
    final Map<String, int> next = Map<String, int>.from(upgrades)
      ..[birdId] = curLv + 1;
    return BirdUpgradeResult(
      ok: true,
      diamonds: safeDiamonds - cost,
      upgrades: next,
      newLevel: curLv + 1,
    );
  }

  static const int pillarsPerMilestoneDiamond = 200;
  static const int milestoneDiamondReward = 1;
  static const int coinExchangeCost = 100;
  static const int coinExchangeRewardDiamonds = 1;

  static int nextPillarMilestoneTarget(int claimedMilestones) {
    final int safeClaimed = math.max(0, claimedMilestones);
    return (safeClaimed + 1) * pillarsPerMilestoneDiamond;
  }

  static PillarDiamondMilestoneResult claimPillarDiamondMilestones(
    int totalPillars,
    int claimedMilestones,
  ) {
    final int safePillars = math.max(0, totalPillars);
    final int safeClaimed = math.max(0, claimedMilestones);
    final int reachedMilestones = safePillars ~/ pillarsPerMilestoneDiamond;
    final int earned = math.max(0, reachedMilestones - safeClaimed);
    if (earned <= 0) {
      return PillarDiamondMilestoneResult(
        milestonesEarned: 0,
        diamondsAwarded: 0,
        newClaimedMilestones: safeClaimed,
      );
    }
    return PillarDiamondMilestoneResult(
      milestonesEarned: earned,
      diamondsAwarded: earned * milestoneDiamondReward,
      newClaimedMilestones: reachedMilestones,
      latestMilestonePillars: reachedMilestones * pillarsPerMilestoneDiamond,
    );
  }

  static CoinExchangeResult exchangeCoinsForDiamond(
    int goldenCoins,
    int diamonds,
  ) {
    final int safeCoins = math.max(0, goldenCoins);
    final int safeDiamonds = math.max(0, diamonds);
    if (safeCoins < coinExchangeCost) {
      return CoinExchangeResult(
        ok: false,
        goldenCoins: safeCoins,
        diamonds: safeDiamonds,
        deficit: coinExchangeCost - safeCoins,
        reason: 'insufficient_coins',
      );
    }
    return CoinExchangeResult(
      ok: true,
      goldenCoins: safeCoins - coinExchangeCost,
      diamonds: safeDiamonds + coinExchangeRewardDiamonds,
      coinsSpent: coinExchangeCost,
      diamondsAdded: coinExchangeRewardDiamonds,
    );
  }

  static LevelUpRewardResult grantLevelUpRewardOnce({
    required int completedLevel,
    required int goldenCoins,
    required int diamonds,
    required List<int> claimedLevelRewards,
    required int coinsReward,
    required int diamondsReward,
  }) {
    final int safeCoins = math.max(0, goldenCoins);
    final int safeDiamonds = math.max(0, diamonds);
    final Set<int> claimedSet = claimedLevelRewards
        .where((int lv) => lv > 0)
        .toSet();
    if (completedLevel <= 0 || claimedSet.contains(completedLevel)) {
      final List<int> sorted = claimedSet.toList()..sort();
      return LevelUpRewardResult(
        granted: false,
        completedLevel: completedLevel,
        coinsAwarded: 0,
        diamondsAwarded: 0,
        goldenCoins: safeCoins,
        diamonds: safeDiamonds,
        claimedLevelRewards: sorted,
      );
    }
    final int safeCoinsReward = math.max(0, coinsReward);
    final int safeDiamondsReward = math.max(0, diamondsReward);
    claimedSet.add(completedLevel);
    final List<int> sorted = claimedSet.toList()..sort();
    return LevelUpRewardResult(
      granted: true,
      completedLevel: completedLevel,
      coinsAwarded: safeCoinsReward,
      diamondsAwarded: safeDiamondsReward,
      goldenCoins: safeCoins + safeCoinsReward,
      diamonds: safeDiamonds + safeDiamondsReward,
      claimedLevelRewards: sorted,
    );
  }

  static List<AchievementDef> evaluateNewAchievements(
    AchievementStats stats,
    List<String> unlockedAchievementIds,
  ) {
    final List<AchievementDef> newly = <AchievementDef>[];
    for (final AchievementDef ach in AchievementDef.all) {
      if (!unlockedAchievementIds.contains(ach.id) && ach.check(stats)) {
        newly.add(ach);
      }
    }
    return newly;
  }
}

enum MilestoneBannerKind {
  rankUp,
  levelUp,
  pillarDiamond,
}

class MilestoneBannerEvent {
  const MilestoneBannerEvent({
    required this.kind,
    required this.duration,
    this.level,
    this.prevLevel,
    this.rankBadge,
    this.prevRankBadge,
    this.diamondsAwarded,
    this.milestonePillars,
  });

  final MilestoneBannerKind kind;
  final double duration;
  final int? level;
  final int? prevLevel;
  final RankBadge? rankBadge;
  final RankBadge? prevRankBadge;
  final int? diamondsAwarded;
  final int? milestonePillars;

  String get dedupeKey => switch (kind) {
        MilestoneBannerKind.rankUp => 'rank:${rankBadge?.id ?? 'unknown'}',
        MilestoneBannerKind.levelUp => 'level:${level ?? 0}',
        MilestoneBannerKind.pillarDiamond => 'pillar:${milestonePillars ?? 0}',
      };
}

class CoinPlacementCandidate {
  const CoinPlacementCandidate({
    required this.x,
    required this.baseY,
  });

  final double x;
  final double baseY;
}

class CoinSpacingHelper {
  static double minHorizontalGapForSpeed(double speed) {
    return math.max(92.0, math.min(156.0, speed * 0.42));
  }

  static double minClusterStepXForSpeed(double speed) {
    return math.max(66.0, math.min(96.0, speed * 0.28));
  }

  static bool isInsidePlayableBounds(
    double y,
    double groundTop, {
    double margin = 58.0,
    double bobAmplitude = 0.0,
  }) {
    final double safeMargin = margin + bobAmplitude * 0.5;
    return y >= safeMargin && y <= groundTop - safeMargin;
  }

  static bool hasSafeClearance({
    required double x,
    required double y,
    required List<CoinPickup> existingCoins,
    required List<DiamondPickup> existingDiamonds,
    double minHorizontalGap = 92.0,
    double minVerticalGap = 44.0,
    double minEuclidean = 72.0,
  }) {
    for (final CoinPickup c in existingCoins) {
      if (c.collected) continue;
      final double dx = (x - c.x).abs();
      final double dy = (y - c.baseY).abs();
      if (dx < minHorizontalGap && dy < minVerticalGap) {
        return false;
      }
      if (dx * dx + dy * dy < minEuclidean * minEuclidean) {
        return false;
      }
    }
    for (final DiamondPickup d in existingDiamonds) {
      if (d.collected) continue;
      final double dx = (x - d.x).abs();
      final double dy = (y - d.baseY).abs();
      if (dx < 84.0 && dy < 48.0) {
        return false;
      }
      if (dx * dx + dy * dy < 68.0 * 68.0) {
        return false;
      }
    }
    return true;
  }

  static double clampSafeYForPipe(
    double candidateY, {
    required PipePair pipe,
    required double groundTop,
    required double bobAmplitude,
  }) {
    final double safeMinPlay = 58.0 + bobAmplitude;
    final double safeMaxPlay = math.max(safeMinPlay, groundTop - 58.0 - bobAmplitude);

    if (pipe.kind == ObstacleKind.skyDrone) {
      final double droneRange = pipe.hoverAmplitude + PipePair.skyDroneHitRadius + 30.0 + bobAmplitude;
      final double center = pipe.baseGapCenterY;
      if ((candidateY - center).abs() < droneRange) {
        final double above = center - droneRange;
        final double below = center + droneRange;
        if (above >= safeMinPlay &&
            (below > safeMaxPlay || (candidateY - above).abs() <= (below - candidateY).abs())) {
          return above.clamp(safeMinPlay, safeMaxPlay);
        }
        return below.clamp(safeMinPlay, safeMaxPlay);
      }
      return candidateY.clamp(safeMinPlay, safeMaxPlay);
    }

    final double halfGap = math.max(36.0, (pipe.gapHeight - pipe.gapPulseAmplitude) / 2);
    final double padding = 28.0 + bobAmplitude * 0.6;
    final double gapLo =
        (pipe.baseGapCenterY - halfGap + pipe.hoverAmplitude + padding)
            .clamp(safeMinPlay, safeMaxPlay);
    final double gapHi =
        (pipe.baseGapCenterY + halfGap - pipe.hoverAmplitude - padding)
            .clamp(safeMinPlay, safeMaxPlay);
    if (gapLo <= gapHi) {
      return candidateY.clamp(gapLo, gapHi);
    }
    return pipe.baseGapCenterY.clamp(safeMinPlay, safeMaxPlay);
  }

  static List<CoinPlacementCandidate> generateSpawnCandidates({
    required PipePair pipe,
    required double? prevGapY,
    required double pipeSpacing,
    required double speed,
    required double groundTop,
    required int level,
    required int spawnIndex,
    required bool allowCluster,
    required double bobAmplitude,
    required double randValue,
  }) {
    final double pipeCenterX = pipe.x + GamePhysics.pipeWidth / 2;
    final double safeMinPlay = 58.0 + bobAmplitude;
    final double safeMaxPlay = math.max(safeMinPlay, groundTop - 58.0 - bobAmplitude);
    final double baseOffset = CoinProgression.coinVerticalOffsetForLevel(level, spawnIndex);
    final double anchorY = clampSafeYForPipe(
      pipe.kind == ObstacleKind.skyDrone
          ? (pipe.baseGapCenterY > groundTop * 0.5
              ? pipe.baseGapCenterY - 82.0
              : pipe.baseGapCenterY + 82.0)
          : pipe.baseGapCenterY + baseOffset,
      pipe: pipe,
      groundTop: groundTop,
      bobAmplitude: bobAmplitude,
    );

    if (allowCluster) {
      final int count = randValue < 0.42 ? 3 : 2;
      final double stepX = minClusterStepXForSpeed(speed);
      final double corridorCenter = prevGapY != null
          ? (prevGapY + pipe.baseGapCenterY) * 0.5
          : anchorY;
      final double leadStartX = pipeCenterX - pipeSpacing * 0.52;
      final List<CoinPlacementCandidate> cluster = <CoinPlacementCandidate>[];
      for (int i = 0; i < count; i++) {
        final double t = count == 1 ? 0.5 : i / (count - 1);
        final double cx = leadStartX + i * stepX;
        final double arcOffset = math.sin(t * math.pi) * (spawnIndex.isEven ? -22.0 : 22.0);
        final double lerpedY = corridorCenter + (anchorY - corridorCenter) * t + arcOffset;
        final bool nearPipe =
            cx >= pipe.x - 26.0 && cx <= pipe.x + GamePhysics.pipeWidth + 26.0;
        final double cy = nearPipe
            ? clampSafeYForPipe(
                lerpedY,
                pipe: pipe,
                groundTop: groundTop,
                bobAmplitude: bobAmplitude,
              )
            : lerpedY.clamp(safeMinPlay, safeMaxPlay);
        cluster.add(CoinPlacementCandidate(x: cx, baseY: cy));
      }
      return cluster;
    }

    // Alternate between centered pillar gates and safe mid-corridor flight paths
    final bool placeInApproach = prevGapY != null && spawnIndex % 3 == 0;
    if (placeInApproach) {
      final double midX = pipeCenterX - pipeSpacing * 0.48;
      final double rawMidY =
          (prevGapY + anchorY) * 0.5 + baseOffset * 0.5;
      return <CoinPlacementCandidate>[
        CoinPlacementCandidate(
          x: midX,
          baseY: rawMidY.clamp(safeMinPlay, safeMaxPlay),
        ),
      ];
    }

    return <CoinPlacementCandidate>[
      CoinPlacementCandidate(
        x: pipeCenterX,
        baseY: anchorY,
      ),
    ];
  }
}

