import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:flappy_birds_game/ads/ad_config.dart';
import 'package:flappy_birds_game/ads/ads_manager.dart';
import 'package:flappy_birds_game/ads/life_revive_ad.dart';
import 'package:flappy_birds_game/ads/rewarded_ad_button.dart';
import 'package:flappy_birds_game/game/diamond_icon.dart';
import 'package:flappy_birds_game/game/game_config.dart';
import 'package:flappy_birds_game/game/game_state.dart';
import 'package:flappy_birds_game/game/heart_icon.dart';
import 'package:flappy_birds_game/game/progress_storage.dart';
import 'package:flappy_birds_game/game/sfx.dart';
import 'package:flappy_birds_game/game/sfx_stub.dart';
import 'package:flappy_birds_game/game/ui_3d.dart';
import 'package:flappy_birds_game/main.dart';

void main() {
  test('Pillar-based progression advances at 50, 75, 100, 125, 150 pillars and maps span 5 stage bands', () {
    expect(CoinProgression.pillarsRequiredForLevel(1), 50);
    expect(CoinProgression.pillarsRequiredForLevel(2), 75);
    expect(CoinProgression.pillarsRequiredForLevel(3), 100);
    expect(CoinProgression.pillarsRequiredForLevel(4), 125);
    expect(CoinProgression.pillarsRequiredForLevel(5), 150);

    expect(CoinProgression.levelFromTotalPillars(0), 1);
    expect(CoinProgression.levelFromTotalPillars(49), 1);
    expect(CoinProgression.levelFromTotalPillars(50), 2);
    expect(CoinProgression.levelFromTotalPillars(124), 2);
    expect(CoinProgression.levelFromTotalPillars(125), 3);
    expect(CoinProgression.levelFromTotalPillars(225), 4);
    expect(CoinProgression.levelFromTotalPillars(350), 5);
    expect(CoinProgression.levelFromTotalPillars(500), 6);

    expect(
      CoinProgression.coinCollectRadiusForLevel(4),
      lessThan(CoinProgression.coinCollectRadiusForLevel(1)),
    );

    // 100 maps across 5 stage bands without Bronze/Silver/Gold/Diamond/Platinum tier names
    expect(GameMap.values.length, 100);
    expect(GameMap.values[0].mapTier.label, 'Stages 1 – 20');
    expect(GameMap.values[20].mapTier.label, 'Stages 21 – 40');
    expect(GameMap.values[40].mapTier.label, 'Stages 41 – 60');
    expect(GameMap.values[60].mapTier.label, 'Stages 61 – 80');
    expect(GameMap.values[80].mapTier.label, 'Stages 81 – 100');
    expect(GameMap.values[0].diamondPrice, 0);
    expect(GameMap.values.last.stageNumber, 100);
    expect(GameMap.values.last.label, 'Omega Singularity');

    for (int i = 1; i < GameMap.values.length; i++) {
      expect(
        GameMap.values[i].diamondPrice,
        greaterThan(GameMap.values[i - 1].diamondPrice),
      );
    }

    // Starter map is unlocked; higher maps unlock strictly with Diamonds without double deduction
    expect(CoinProgression.isMapUnlocked(GameMap.skyPastel, const <String>[]), isTrue);
    expect(CoinProgression.isMapUnlocked(GameMap.values[1], const <String>[]), isFalse);

    final insufficient = CoinProgression.unlockMapWithDiamonds(
      GameMap.values[1],
      GameMap.values[1].diamondPrice - 1,
      <String>[GameMap.skyPastel.id],
    );
    expect(insufficient.ok, isFalse);
    expect(insufficient.reason, 'insufficient_diamonds');
    expect(insufficient.diamonds, GameMap.values[1].diamondPrice - 1);

    final bought = CoinProgression.unlockMapWithDiamonds(
      GameMap.values[1],
      100,
      <String>[GameMap.skyPastel.id],
    );
    expect(bought.ok, isTrue);
    expect(bought.diamonds, 100 - GameMap.values[1].diamondPrice);
    expect(CoinProgression.isMapUnlocked(GameMap.values[1], bought.unlockedIds), isTrue);

    // Duplicate unlock prevented cleanly
    final duplicate = CoinProgression.unlockMapWithDiamonds(
      GameMap.values[1],
      bought.diamonds,
      bought.unlockedIds,
    );
    expect(duplicate.ok, isFalse);
    expect(duplicate.reason, 'already_unlocked');
    expect(duplicate.diamonds, bought.diamonds);
  });

  test('10 Bird types and 4 Rarity tiers unlock independently with Diamonds', () {
    expect(BirdSkin.values.length, 10);
    expect(BirdSkin.skyCap.rarity, BirdRarity.common);
    expect(BirdSkin.auroraOwl.rarity, BirdRarity.rare);
    expect(BirdSkin.duneSwift.rarity, BirdRarity.epic);
    expect(BirdSkin.cosmicVoid.rarity, BirdRarity.legendary);

    expect(BirdSkin.auroraOwl.coinMagnetScale, greaterThan(1.0));
    expect(BirdSkin.duneSwift.hitRadiusScale, lessThan(1.0));
    expect(BirdSkin.coralDiver.gravityScale, lessThan(1.0));

    expect(
      CoinProgression.isBirdUnlocked(BirdSkin.skyCap, purchasedIds: const <String>[]),
      isTrue,
    );
    expect(
      CoinProgression.isBirdUnlocked(BirdSkin.auroraOwl, purchasedIds: const <String>[]),
      isFalse,
    );

    final lowFunds = CoinProgression.unlockBirdWithDiamonds(
      BirdSkin.auroraOwl.name,
      BirdSkin.auroraOwl.diamondPrice,
      BirdSkin.auroraOwl.diamondPrice - 5,
      <String>[BirdSkin.skyCap.name],
    );
    expect(lowFunds.ok, isFalse);
    expect(lowFunds.reason, 'insufficient_diamonds');

    final unlocked = CoinProgression.unlockBirdWithDiamonds(
      BirdSkin.auroraOwl.name,
      BirdSkin.auroraOwl.diamondPrice,
      300,
      <String>[BirdSkin.skyCap.name],
    );
    expect(unlocked.ok, isTrue);
    expect(unlocked.diamonds, 300 - BirdSkin.auroraOwl.diamondPrice);
    expect(
      CoinProgression.isBirdUnlocked(
        BirdSkin.auroraOwl,
        purchasedIds: unlocked.unlockedIds,
      ),
      isTrue,
    );
  });

  test('Bird Shop and Upgrades use Diamonds only and apply capability modifiers', () {
    int diamonds = 1000;
    List<String> purchased = <String>[BirdSkin.skyCap.name];
    Map<String, int> upgrades = <String, int>{};

    final royal = CoinProgression.unlockBirdWithDiamonds(
      PremiumBirdSkin.royalSovereign.name,
      PremiumBirdSkin.royalSovereign.diamondPrice,
      diamonds,
      purchased,
    );
    expect(royal.ok, isTrue);
    diamonds = royal.diamonds;
    purchased = royal.unlockedIds;

    expect(
      CoinProgression.isPremiumSkinUnlocked(
        PremiumBirdSkin.royalSovereign,
        purchased,
      ),
      isTrue,
    );

    expect(CoinProgression.birdUpgradeCost(0), 25);
    expect(CoinProgression.birdUpgradeCost(4), 210);
    expect(CoinProgression.birdUpgradeCost(5), 0);

    final upg = CoinProgression.upgradeBirdWithDiamonds(
      PremiumBirdSkin.royalSovereign.name,
      diamonds,
      upgrades,
    );
    expect(upg.ok, isTrue);
    expect(upg.newLevel, 1);
    expect(upg.diamonds, diamonds - 25);
    upgrades = upg.upgrades;

    final ActiveBirdProfile sovereignProfile = ActiveBirdProfile.resolve(
      BirdSkin.skyCap,
      PremiumBirdSkin.royalSovereign,
      upgrades[PremiumBirdSkin.royalSovereign.name] ?? 0,
    );
    expect(sovereignProfile.label, 'Royal Sovereign');
    expect(sovereignProfile.coinMagnetScale, greaterThan(1.0));
  });

  test('Obstacles support breathing gaps and Achievements evaluate Golden Coins', () {
    expect(ObstacleKind.values.length, 6);

    final PipePair tesla = PipePair(
      x: 300,
      baseGapCenterY: 260,
      gapHeight: 170,
      kind: ObstacleKind.teslaCoil,
      hoverAmplitude: 0,
      hoverSpeed: 0,
      phase: 0,
      gapPulseAmplitude: 18,
      gapPulseSpeed: 2.6,
    );
    expect(tesla.currentGapHeight(0), closeTo(170, 0.001));
    expect(
      tesla.bottomPipeTopAt(1.0) - tesla.topPipeBottomAt(1.0),
      closeTo(tesla.currentGapHeight(1.0), 0.001),
    );

    final ActiveBirdProfile base = ActiveBirdProfile.resolve(BirdSkin.skyCap);
    final ActiveBirdProfile boosted = ActiveBirdProfile.resolve(
      BirdSkin.skyCap,
      null,
      5,
    );
    expect(boosted.upgradeLevel, 5);
    expect(boosted.coinMagnetScale, greaterThan(base.coinMagnetScale));

    final newly = CoinProgression.evaluateNewAchievements(
      const AchievementStats(
        totalPillars: 55,
        bestScore: 26,
        goldenCoins: 15,
        unlockedBirdsCount: 3,
        unlockedMapsCount: 5,
      ),
      const <String>[],
    );
    expect(newly.any((a) => a.id == 'first_flight'), isTrue);
    expect(newly.any((a) => a.id == 'level_two_pilot'), isTrue);
    expect(newly.any((a) => a.id == 'sharpshooter_25'), isTrue);
    expect(newly.any((a) => a.id == 'golden_seeker'), isTrue);

    expect(GamePhysics.maxLifelineHearts, 3);
    expect(GamePhysics.obstacleHeartDamage(ObstacleKind.emeraldCylinder), 1);
    expect(GamePhysics.obstacleHeartDamage(ObstacleKind.hoverPropellerGate), 1);
    expect(GamePhysics.obstacleHeartDamage(ObstacleKind.beaconTower), 1);
    expect(GamePhysics.obstacleHeartDamage(ObstacleKind.crystalSpire), 1);
    expect(GamePhysics.obstacleHeartDamage(ObstacleKind.teslaCoil), 2);
    expect(GamePhysics.obstacleHeartDamage(ObstacleKind.skyDrone), 2);
  });

  test('Difficulty levels adjust pipe speed and gap size for Classic and Speed Up', () {
    expect(GameMode.values.length, 2);
    expect(GameMode.values.map((GameMode m) => m.label).toList(), <String>[
      'Classic',
      'Speed Up',
    ]);
    const GameMode mode = GameMode.classic;
    expect(
      mode.pipeSpeedFor(DifficultyLevel.easy),
      lessThan(mode.pipeSpeedFor(DifficultyLevel.normal)),
    );
    expect(
      mode.pipeSpeedFor(DifficultyLevel.hard),
      greaterThan(mode.pipeSpeedFor(DifficultyLevel.normal)),
    );
    expect(
      mode.pipeGapFor(DifficultyLevel.easy),
      greaterThan(mode.pipeGapFor(DifficultyLevel.normal)),
    );
    expect(
      mode.pipeGapFor(DifficultyLevel.hard),
      lessThan(mode.pipeGapFor(DifficultyLevel.normal)),
    );
  });

  test('CoinSpacingHelper enforces safe spacing, bounds, obstacle avoidance, and cluster separation', () {
    final PipePair pipe = PipePair(
      x: 420,
      baseGapCenterY: 260,
      gapHeight: 168,
      kind: ObstacleKind.emeraldCylinder,
      hoverAmplitude: 0,
      hoverSpeed: 0,
      phase: 0,
      gapPulseAmplitude: 0,
      gapPulseSpeed: 0,
    );

    final List<CoinPlacementCandidate> single =
        CoinSpacingHelper.generateSpawnCandidates(
      pipe: pipe,
      prevGapY: 240,
      pipeSpacing: 260,
      speed: 230,
      groundTop: 540,
      level: 2,
      spawnIndex: 3,
      allowCluster: false,
      bobAmplitude: 6,
      randValue: 0.5,
    );
    expect(single.length, 1);
    expect(
      CoinSpacingHelper.isInsidePlayableBounds(
        single.first.baseY,
        540,
        bobAmplitude: 6,
      ),
      isTrue,
    );

    final List<CoinPickup> existing = <CoinPickup>[
      CoinPickup(
        x: single.first.x,
        baseY: single.first.baseY,
        phase: 0,
      ),
    ];
    expect(
      CoinSpacingHelper.hasSafeClearance(
        x: single.first.x + 8,
        y: single.first.baseY + 4,
        existingCoins: existing,
        existingDiamonds: const <DiamondPickup>[],
        minHorizontalGap: CoinSpacingHelper.minHorizontalGapForSpeed(230),
      ),
      isFalse,
    );
    expect(
      CoinSpacingHelper.hasSafeClearance(
        x: single.first.x + 140,
        y: single.first.baseY,
        existingCoins: existing,
        existingDiamonds: const <DiamondPickup>[],
        minHorizontalGap: CoinSpacingHelper.minHorizontalGapForSpeed(230),
      ),
      isTrue,
    );

    final List<CoinPlacementCandidate> cluster =
        CoinSpacingHelper.generateSpawnCandidates(
      pipe: pipe,
      prevGapY: 240,
      pipeSpacing: 264,
      speed: 260,
      groundTop: 540,
      level: 4,
      spawnIndex: 6,
      allowCluster: true,
      bobAmplitude: 8,
      randValue: 0.2,
    );
    expect(cluster.length, 3);
    for (int i = 1; i < cluster.length; i++) {
      expect(
        (cluster[i].x - cluster[i - 1].x).abs(),
        greaterThanOrEqualTo(
          CoinSpacingHelper.minClusterStepXForSpeed(260) - 0.1,
        ),
      );
    }

    final MilestoneBannerEvent rankEv = MilestoneBannerEvent(
      kind: MilestoneBannerKind.rankUp,
      duration: 2.6,
      rankBadge: RankBadge.values[1],
    );
    const MilestoneBannerEvent levelEv = MilestoneBannerEvent(
      kind: MilestoneBannerKind.levelUp,
      duration: 2.0,
      level: 2,
      prevLevel: 1,
    );
    expect(rankEv.dedupeKey, 'rank:silver');
    expect(levelEv.dedupeKey, 'level:2');
  });

  test('Rank system has strictly 7 ranks (Bronze..Grandmaster) without Roman numerals', () {
    expect(RankBadge.values.length, 7);
    expect(
      RankBadge.values.map((RankBadge b) => b.label).toList(),
      <String>[
        'Bronze',
        'Silver',
        'Gold',
        'Platinum',
        'Diamond',
        'Heroic',
        'Grandmaster',
      ],
    );

    for (int i = 1; i < RankBadge.values.length; i++) {
      final RankBadge prev = RankBadge.values[i - 1];
      final RankBadge cur = RankBadge.values[i];
      expect(cur.requiredGoldenCoins, greaterThan(prev.requiredGoldenCoins));
      expect(cur.speedScale, greaterThan(prev.speedScale));
      expect(cur.gapDelta, lessThan(prev.gapDelta));
      expect(cur.motionScale, greaterThan(prev.motionScale));
      expect(cur.hazardChance, greaterThanOrEqualTo(prev.hazardChance));
    }

    expect(RankBadge.fromGoldenCoins(0).label, 'Bronze');
    expect(RankBadge.fromGoldenCoins(15).label, 'Silver');
    expect(RankBadge.fromGoldenCoins(45).label, 'Gold');
    expect(RankBadge.fromGoldenCoins(100).label, 'Platinum');
    expect(RankBadge.fromGoldenCoins(185).label, 'Diamond');
    expect(RankBadge.fromGoldenCoins(300).label, 'Heroic');
    expect(RankBadge.fromGoldenCoins(450).label, 'Grandmaster');
    expect(RankBadge.promotedBetween(14, 15)?.label, 'Silver');
    expect(RankBadge.promotedBetween(449, 450)?.label, 'Grandmaster');
    expect(RankBadge.nextAfter(RankBadge.values.last), isNull);

    expect(GamePhysics.goldenCoinSpawnInterval, 2);
    expect(GamePhysics.classicGoldenCoinPillars, 3);
  });

  test('Free Fire rare Diamond logic scales scarcity and difficulty with level', () {
    expect(CoinProgression.pillarsPerDiamondForLevel(1), 12);
    expect(
      CoinProgression.pillarsPerDiamondForLevel(2),
      greaterThan(CoinProgression.pillarsPerDiamondForLevel(1)),
    );
    expect(
      CoinProgression.pillarsPerDiamondForLevel(4),
      greaterThan(CoinProgression.pillarsPerDiamondForLevel(3)),
    );
    expect(
      CoinProgression.diamondDropChanceForLevel(3),
      lessThan(CoinProgression.diamondDropChanceForLevel(1)),
    );
    expect(
      CoinProgression.diamondBobAmplitudeForLevel(4),
      greaterThan(CoinProgression.diamondBobAmplitudeForLevel(1)),
    );
    expect(
      CoinProgression.diamondBobSpeedForLevel(4),
      greaterThan(CoinProgression.diamondBobSpeedForLevel(1)),
    );
    expect(
      CoinProgression.diamondCollectRadiusForLevel(4),
      lessThan(CoinProgression.diamondCollectRadiusForLevel(1)),
    );
    expect(
      CoinProgression.diamondJackpotChanceForLevel(5),
      lessThanOrEqualTo(CoinProgression.diamondJackpotChanceForLevel(1)),
    );
  });

  test('ProgressStorageService permanently restores Level 3, high score, diamonds, Golden Coins, maps, and birds', () {
    final Directory tmpDir =
        Directory.systemTemp.createTempSync('flappy_persist_test_');
    try {
      setNativeStorageDirForTesting(tmpDir.path);
      final SoundController sfx1 = SoundController();
      final ProgressStorageService store1 = ProgressStorageService(sfx1);

      final PlayerProgressSnapshot initial = store1.load('2026-12-04');
      expect(initial.currentLevel, 1);
      expect(initial.bestScore, 0);
      expect(initial.goldenCoins, 0);

      final PlayerProgressSnapshot afterRun = initial.copyWith(
        playerName: '  Sky   AcePilotExceedingLength  ',
        totalPillars: 125,
        currentLevel: 3,
        highestLevel: 3,
        bestScore: 44,
        bestDistance: 310,
        totalDistance: 740,
        diamonds: 90,
        totalDiamondsCollected: 120,
        goldenCoins: 46,
        totalLifelinesUsed: 7,
        lifelinesToReachLevel: 5,
        unlockedMaps: <String>[GameMap.skyPastel.id, GameMap.values[1].id],
        purchasedBirds: <String>[BirdSkin.skyCap.name, BirdSkin.auroraOwl.name],
        selectedMap: GameMap.values[1].id,
        selectedBird: BirdSkin.auroraOwl.name,
        birdUpgrades: <String, int>{BirdSkin.auroraOwl.name: 2},
        unlockedAchievements: <String>['first_flight', 'level_two_pilot'],
        sfxEnabled: false,
        bgmEnabled: false,
        graphicsQuality: 'low',
      );
      expect(afterRun.playerName.length, lessThanOrEqualTo(18));
      final PlayerProgressSnapshot namedRun = afterRun.copyWith(
        playerName: '  Sky Wing  ',
      );
      expect(namedRun.playerName, 'Sky Wing');
      store1.saveSnapshot(namedRun, immediate: true);

      store1.saveSnapshot(
        namedRun.copyWith(diamonds: 65),
        immediate: true,
      );
      setNativeStorageDirForTesting(tmpDir.path);

      final SoundController sfx2 = SoundController();
      final ProgressStorageService store2 = ProgressStorageService(sfx2);
      final PlayerProgressSnapshot restored = store2.load('2026-12-04');

      expect(restored.playerName, 'Sky Wing');
      expect(restored.currentLevel, 3);
      expect(restored.highestLevel, 3);
      expect(restored.bestScore, 44);
      expect(restored.bestDistance, 310);
      expect(restored.totalDistance, 740);
      expect(restored.totalPillars, 125);
      expect(restored.diamonds, 65);
      expect(restored.totalDiamondsCollected, 120);
      expect(restored.goldenCoins, 46);
      expect(restored.totalLifelinesUsed, 7);
      expect(restored.lifelinesToReachLevel, 5);
      expect(restored.selectedMap, GameMap.values[1].id);
      expect(restored.selectedBird, BirdSkin.auroraOwl.name);
      expect(restored.unlockedMaps, contains(GameMap.values[1].id));
      expect(restored.purchasedBirds, contains(BirdSkin.auroraOwl.name));
      expect(restored.birdUpgrades[BirdSkin.auroraOwl.name], 2);
      expect(restored.unlockedAchievements, contains('level_two_pilot'));
      expect(restored.sfxEnabled, isFalse);
      expect(restored.bgmEnabled, isFalse);
      expect(restored.graphicsQuality, 'low');

      expect(GameSfx.values.contains(GameSfx.coin), isTrue);
      expect(GameSfx.values.contains(GameSfx.levelUp), isTrue);
      expect(GameSfx.values.contains(GameSfx.rankUp), isTrue);
      expect(GameSfx.values.contains(GameSfx.mapUnlock), isTrue);
      expect(GameSfx.values.contains(GameSfx.birdUnlock), isTrue);
      expect(GameSfx.values.contains(GameSfx.startup), isTrue);
      sfx2.playStartupOnce();
      sfx2.playStartupOnce();

      // Verify backup file heals corrupted primary save on restart
      final File primary =
          File('${tmpDir.path}${Platform.pathSeparator}flappy_progress_kv.json');
      primary.writeAsStringSync('{corrupted_json!!!');
      setNativeStorageDirForTesting(tmpDir.path);
      final ProgressStorageService store3 =
          ProgressStorageService(SoundController());
      final PlayerProgressSnapshot recovered = store3.load('2026-12-04');
      expect(recovered.playerName, 'Sky Wing');
      expect(recovered.currentLevel, 3);
      expect(recovered.bestScore, 44);
      expect(recovered.totalDistance, 740);
      expect(recovered.diamonds, 65);
      expect(recovered.goldenCoins, 46);
      expect(recovered.totalLifelinesUsed, 7);
      expect(recovered.lifelinesToReachLevel, 5);
      expect(recovered.sfxEnabled, isFalse);
      expect(recovered.bgmEnabled, isFalse);
      expect(recovered.graphicsQuality, 'low');
    } finally {
      setNativeStorageDirForTesting(null);
      if (tmpDir.existsSync()) {
        tmpDir.deleteSync(recursive: true);
      }
    }
  });

  testWidgets(
      'Tap Flying Bird shows Splash, clean Main Screen with Store & Home, unified Store tabs, redesigned Home without leaderboards, and starts game',
      (WidgetTester tester) async {
    Future<void> pumpUiTransition() async {
      for (int i = 0; i < 6; i++) {
        await tester.pump(const Duration(milliseconds: 60));
      }
    }

    await tester.pumpWidget(const FlappyBirdApp());
    await tester.pump();

    // 1. Splash screen (outlined title uses stroke + fill Text layers)
    expect(find.text('Tap Flying Bird'), findsWidgets);
    expect(find.textContaining('%'), findsOneWidget);
    expect(find.text('Play'), findsNothing);

    // 2. Main Screen (SplashScreen clamps ticker dt to 50ms/frame and needs
    //    1.45s minDisplaySeconds + 0.34s exit fade to transition cleanly).
    for (int i = 0; i < 60; i++) {
      await tester.pump(const Duration(milliseconds: 50));
      if (find.text('Play').evaluate().isNotEmpty) {
        break;
      }
    }
    await tester.pump();

    expect(find.text('Tap Flying Bird'), findsWidgets);
    expect(find.text('Rank'), findsOneWidget);
    expect(find.text('Bronze'), findsOneWidget);
    expect(find.text('LV 1'), findsOneWidget);
    expect(find.text('Coins'), findsOneWidget);
    expect(find.text('Diamonds'), findsOneWidget);
    expect(find.text('Classic'), findsOneWidget);
    expect(find.text('Speed Up'), findsOneWidget);
    expect(find.text('Coin Run'), findsNothing);
    expect(find.text('Daily Challenge'), findsNothing);
    expect(find.text('Daily Runs'), findsNothing);
    expect(find.text('Play'), findsOneWidget);
    expect(find.text('Store'), findsOneWidget);
    expect(find.text('Home'), findsOneWidget);
    expect(find.text('Maps'), findsNothing);
    expect(find.text('Leaderboard'), findsNothing);

    // 2b. Verify interactive Free Fire-style Top HUD pills
    await tester.tap(find.text('Bronze'));
    await tester.pump();
    expect(find.text('7-Tier Rank Ladder'), findsOneWidget);
    await tester.tap(find.text('Close'));
    await tester.pump();
    expect(find.text('7-Tier Rank Ladder'), findsNothing);

    await tester.tap(find.text('LV 1'));
    await tester.pump();
    expect(find.text('Level Progression'), findsOneWidget);
    await tester.tap(find.text('Close'));
    await tester.pump();
    expect(find.text('Level Progression'), findsNothing);

    await tester.tap(find.text('Coins'));
    await tester.pump();
    expect(find.text('Golden Coins & Rank Power'), findsOneWidget);
    await tester.tap(find.text('Close'));
    await tester.pump();
    expect(find.text('Golden Coins & Rank Power'), findsNothing);

    await tester.tap(find.text('Diamonds'));
    await pumpUiTransition();
    expect(find.text('Store'), findsOneWidget);
    await tester.tap(find.text('Back'));
    await pumpUiTransition();
    expect(find.text('Store'), findsNothing);

    // 3. Open unified Store screen from below Play
    await tester.tap(find.text('Store'));
    await pumpUiTransition();
    expect(find.text('Store'), findsOneWidget);
    expect(find.textContaining('Maps ('), findsOneWidget);
    expect(find.textContaining('Birds ('), findsOneWidget);
    expect(find.text('Breeze Meadow'), findsOneWidget);
    expect(find.textContaining('Bronze Map'), findsNothing);
    expect(find.byType(DiamondIcon), findsWidgets);

    // Switch to Birds tab inside Store
    await tester.tap(find.textContaining('Birds ('));
    await pumpUiTransition();
    expect(find.text('Elite Bird Shop'), findsOneWidget);
    expect(find.text('Royal Sovereign'), findsOneWidget);
    expect(find.text('Sky Cap'), findsOneWidget);
    expect(find.text('3D'), findsWidgets);

    await tester.tap(find.text('Back'));
    await pumpUiTransition();
    expect(find.text('Store'), findsNothing);

    // 4. Open Home dashboard (no Player Home header, strictly 4 resource cards, no leaderboard)
    await tester.tap(find.text('Home'));
    await pumpUiTransition();
    expect(find.text('Player Home'), findsNothing);
    expect(find.text('Leaderboard & Rank Medals'), findsNothing);
    expect(find.text('Total Distance'), findsOneWidget);
    expect(find.text('Lifelines To LV 1'), findsOneWidget);
    expect(find.text('Used Toward LV 2'), findsOneWidget);
    expect(find.byType(HeartIcon), findsOneWidget);
    expect(find.text('Available Diamonds'), findsOneWidget);
    expect(find.text('Golden Coins'), findsOneWidget);
    expect(find.text('Birds Unlocked'), findsOneWidget);
    expect(find.text('Maps Unlocked'), findsOneWidget);
    expect(find.text('Bronze'), findsWidgets);
    expect(find.text('LV 1'), findsWidgets);
    expect(find.text('Sound Effects'), findsOneWidget);
    expect(find.text('Background Music'), findsOneWidget);
    expect(find.text('Master Audio'), findsOneWidget);
    expect(find.text('Graphics Quality'), findsOneWidget);
    expect(find.text('Low'), findsOneWidget);
    expect(find.text('Medium'), findsOneWidget);
    expect(find.text('High'), findsOneWidget);

    // Open 7-Tier Rank Ladder from Home
    final Finder rankTrigger = find.text('Bronze').last;
    await tester.ensureVisible(rankTrigger);
    await tester.tap(rankTrigger);
    await tester.pump();
    expect(find.text('7-Tier Rank Ladder'), findsOneWidget);
    expect(find.text('Grandmaster'), findsOneWidget);
    await tester.tap(find.text('Close'));
    await tester.pump();
    expect(find.text('7-Tier Rank Ladder'), findsNothing);

    // Open Standalone Achievements modal from Home
    final Finder achBtn = find.text('Achievements →');
    await tester.ensureVisible(achBtn);
    await tester.tap(achBtn);
    await tester.pump();
    expect(find.text('Milestones & Rewards'), findsOneWidget);
    await tester.tap(find.text('Close'));
    await tester.pump();
    expect(find.text('Milestones & Rewards'), findsNothing);

    // Confirm Bird Collection section is removed from Home
    expect(find.text('Bird Collection'), findsNothing);
    expect(find.text('Open Bird Store →'), findsNothing);

    // 4b. Test Editable Player Profile dialog on Home dashboard
    expect(find.text('Player'), findsOneWidget);
    expect(find.text('Edit Profile'), findsOneWidget);
    await tester.tap(find.text('Edit Profile'));
    await pumpUiTransition();
    expect(find.text('Username'), findsOneWidget);
    await tester.enterText(find.byType(TextField), '   ');
    await tester.tap(find.text('Save'));
    await tester.pump();
    expect(find.text('Username Cannot Be Empty.'), findsOneWidget);
    await tester.enterText(find.byType(TextField), '  Ace Pilot  ');
    await tester.tap(find.text('Save'));
    await pumpUiTransition();
    expect(find.text('Ace Pilot'), findsOneWidget);

    // Change difficulty & return to Main Screen
    final Finder easyBtn = find.text('Easy');
    await tester.ensureVisible(easyBtn);
    await tester.tap(easyBtn);
    await tester.pump();
    await tester.tap(find.text('Back'));
    await pumpUiTransition();

    // 5. Select Speed Up mode & start gameplay (username shown in Ready lobby)
    expect(find.textContaining('Ace Pilot'), findsOneWidget);
    expect(find.byType(HeartIcon), findsNothing);
    await tester.tap(find.text('Speed Up'));
    await tester.pump();

    await tester.tapAt(const Offset(120, 200));
    await tester.pump(const Duration(milliseconds: 50));

    expect(find.text('Tap Flying Bird'), findsNothing);
    expect(find.byIcon(Icons.pause_rounded), findsOneWidget);
    expect(find.byType(HeartIcon), findsNWidgets(3));
  });

  test(
      '200-pillar Diamond milestones award once per milestone and Gold Coin exchange converts 100 coins to 1 Diamond',
      () {
    // 199 pillars -> no milestone yet
    final m0 = CoinProgression.claimPillarDiamondMilestones(199, 0);
    expect(m0.milestonesEarned, 0);
    expect(m0.diamondsAwarded, 0);
    expect(m0.newClaimedMilestones, 0);

    // Crossing 200 pillars awards 1 Diamond once
    final m1 = CoinProgression.claimPillarDiamondMilestones(200, 0);
    expect(m1.milestonesEarned, 1);
    expect(m1.diamondsAwarded, 1);
    expect(m1.newClaimedMilestones, 1);
    expect(m1.latestMilestonePillars, 200);

    // Replaying / restarting with same pillar count never double-awards
    final m1Repeat = CoinProgression.claimPillarDiamondMilestones(200, 1);
    expect(m1Repeat.milestonesEarned, 0);
    expect(m1Repeat.diamondsAwarded, 0);

    // Single run crossing multiple 200-pillar milestones (e.g. 200 -> 615) awards 2 Diamonds (400 & 600)
    final mMulti = CoinProgression.claimPillarDiamondMilestones(615, 1);
    expect(mMulti.milestonesEarned, 2);
    expect(mMulti.diamondsAwarded, 2);
    expect(mMulti.newClaimedMilestones, 3);
    expect(mMulti.latestMilestonePillars, 600);

    // Exchange < 100 Gold Coins fails cleanly with exact deficit
    final lowCoins = CoinProgression.exchangeCoinsForDiamond(72, 5);
    expect(lowCoins.ok, isFalse);
    expect(lowCoins.deficit, 28);
    expect(lowCoins.goldenCoins, 72);
    expect(lowCoins.diamonds, 5);
    expect(lowCoins.reason, 'insufficient_coins');

    // Exchange >= 100 Gold Coins deducts 100 Gold Coins and adds 1 Diamond
    final okExchange = CoinProgression.exchangeCoinsForDiamond(145, 5);
    expect(okExchange.ok, isTrue);
    expect(okExchange.coinsSpent, 100);
    expect(okExchange.diamondsAdded, 1);
    expect(okExchange.goldenCoins, 45);
    expect(okExchange.diamonds, 6);
  });

  testWidgets('3D UI components render and interactive controls respond cleanly',
      (WidgetTester tester) async {
    bool switchValue = false;
    bool pressedTapped = false;
    bool buttonTapped = false;
    bool closedTapped = false;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: StatefulBuilder(
            builder: (BuildContext context, StateSetter setLocalState) {
              return StaggeredEntrance3D(
                durationMs: 180,
                child: InteractiveTilt3D(
                  child: DimensionalCard3D(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        FloatingPerspective3D(
                          child: AnimatedRankBadge3D(
                            badge: RankBadge.values[3],
                            size: 46,
                          ),
                        ),
                        const SizedBox(height: 8),
                        TactileSwitch3D(
                          value: switchValue,
                          semanticLabel: 'Audio Toggle',
                          onChanged: (bool next) {
                            setLocalState(() => switchValue = next);
                          },
                        ),
                        const SizedBox(height: 8),
                        TactileButton3D(
                          label: 'Action 3D',
                          color: const Color(0xFF0284C7),
                          shadowColor: const Color(0xFF0369A1),
                          enableSheen: true,
                          onPressed: () => buttonTapped = true,
                        ),
                        const SizedBox(height: 8),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            PressDepth3D(
                              child: TextButton(
                                onPressed: () => pressedTapped = true,
                                child: const Text('Tap 3D'),
                              ),
                            ),
                            const SizedBox(width: 8),
                            ModalCloseButton3D(
                              onPressed: () => closedTapped = true,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );

    await tester.pump(const Duration(milliseconds: 220));
    expect(find.byType(AnimatedRankBadge3D), findsOneWidget);
    expect(find.byType(DimensionalCard3D), findsOneWidget);
    expect(find.byType(FloatingPerspective3D), findsOneWidget);
    expect(find.byType(InteractiveTilt3D), findsOneWidget);
    expect(find.byType(TactileButton3D), findsOneWidget);
    expect(find.byType(ModalCloseButton3D), findsOneWidget);

    await tester.tap(find.byType(TactileSwitch3D));
    await tester.pump(const Duration(milliseconds: 220));
    expect(switchValue, isTrue);

    await tester.tap(find.text('Action 3D'));
    await tester.pump();
    expect(buttonTapped, isTrue);

    await tester.tap(find.text('Tap 3D'));
    await tester.pump();
    expect(pressedTapped, isTrue);

    await tester.tap(find.text('Close'));
    await tester.pump();
    expect(closedTapped, isTrue);
  });

  test(
      'AdMob config, per-run revive limit, 3-level interstitial cadence, and rewarded cooldown enforce rules cleanly',
      () {
    expect(AdConfig.isTestModeActive, isFalse);
    expect(
      AdConfig.diamondRewardedAdUnitId,
      'ca-app-pub-9835196661871352/1200032334',
    );
    expect(
      AdConfig.reviveRewardedAdUnitId,
      'ca-app-pub-9835196661871352/9204158202',
    );
    expect(
      AdConfig.levelInterstitialAdUnitId,
      'ca-app-pub-9835196661871352/5686072258',
    );
    expect(
      AdConfig.bannerAdUnitId,
      'ca-app-pub-9835196661871352/2812566718',
    );
    expect(AdConfig.defaultInterstitialLevelInterval, 4);

    final AdsManager manager = AdsManager(interstitialLevelInterval: 4);

    // Single full-screen ad lock prevents simultaneous ads
    expect(manager.isFullScreenAdShowing, isFalse);
    expect(manager.tryAcquireFullScreenAd(), isTrue);
    expect(manager.tryAcquireFullScreenAd(), isFalse);
    manager.releaseFullScreenAd();
    expect(manager.isFullScreenAdShowing, isFalse);

    // Revive limit is strictly 1 per run and resets on new run
    expect(LifeReviveAd.maxRevivesPerRun, 1);
    expect(manager.lifeReviveAd.canReviveThisRun, isTrue);
    manager.lifeReviveAd.markReviveUsedForTesting();
    expect(manager.lifeReviveAd.hasRevivedThisRun, isTrue);
    expect(manager.lifeReviveAd.canReviveThisRun, isFalse);
    manager.lifeReviveAd.resetRunLimit();
    expect(manager.lifeReviveAd.canReviveThisRun, isTrue);

    // Level completion interstitial fires automatically on every 4th distinct completed level
    expect(
      manager.levelUpInterstitial.registerCompletedLevelAndCheckEligibility(1),
      isFalse,
    );
    // Re-evaluating the same completed level never double-counts
    expect(
      manager.levelUpInterstitial.registerCompletedLevelAndCheckEligibility(1),
      isFalse,
    );
    expect(
      manager.levelUpInterstitial.registerCompletedLevelAndCheckEligibility(2),
      isFalse,
    );
    expect(
      manager.levelUpInterstitial.registerCompletedLevelAndCheckEligibility(3),
      isFalse,
    );
    expect(
      manager.levelUpInterstitial.registerCompletedLevelAndCheckEligibility(4),
      isTrue,
    );

    // Recent rewarded ad suppresses an immediate interstitial transition
    manager.markRewardedAdCompleted();
    expect(manager.wasRewardedRecentlyShown(), isTrue);
    expect(
      manager.levelUpInterstitial.registerCompletedLevelAndCheckEligibility(5),
      isFalse,
    );
    expect(
      manager.levelUpInterstitial.registerCompletedLevelAndCheckEligibility(6),
      isFalse,
    );
    expect(
      manager.levelUpInterstitial.registerCompletedLevelAndCheckEligibility(7),
      isFalse,
    );
    expect(
      manager.levelUpInterstitial.registerCompletedLevelAndCheckEligibility(8),
      isFalse,
    );

    manager.dispose();
  });

  testWidgets(
      'RewardedAdButton renders Title Case unavailable state for Diamond and Revive placements',
      (WidgetTester tester) async {
    final AdsManager manager = AdsManager();

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Column(
            children: [
              RewardedAdButton(
                placement: RewardedAdPlacement.diamond,
                adsManager: manager,
              ),
              RewardedAdButton(
                placement: RewardedAdPlacement.revive,
                adsManager: manager,
              ),
            ],
          ),
        ),
      ),
    );

    await tester.pump();
    expect(find.text('Ad Unavailable'), findsNWidgets(2));
    manager.dispose();
  });
}
