import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:flappy_birds_game/ads/ad_config.dart';
import 'package:flappy_birds_game/ads/ads_manager.dart';
import 'package:flappy_birds_game/ads/level_up_interstitial.dart';
import 'package:flappy_birds_game/ads/life_revive_ad.dart';
import 'package:flappy_birds_game/ads/rewarded_ad_button.dart';
import 'package:flappy_birds_game/ads/rewarded_ad_settlement.dart';
import 'package:flappy_birds_game/ads/rewarded_ads.dart';
import 'package:flappy_birds_game/game/game_state.dart';
import 'package:flappy_birds_game/game/progress_storage.dart';
import 'package:flappy_birds_game/game/sfx.dart';
import 'package:flappy_birds_game/game/sfx_stub.dart';

class _FakeCoordinator implements AdsCoordinator {
  bool _showing = false;
  bool rewardedMarked = false;
  @override
  bool canRequestAds = true;

  @override
  bool get isFullScreenAdShowing => _showing;

  @override
  bool tryAcquireFullScreenAd() {
    if (_showing) return false;
    _showing = true;
    return true;
  }

  @override
  void releaseFullScreenAd() {
    _showing = false;
  }

  @override
  void markRewardedAdCompleted() {
    rewardedMarked = true;
  }

  @override
  bool wasRewardedRecentlyShown([Duration? window]) => rewardedMarked;
}

class _FakeRewardedAdHandle implements RewardedAdHandle {
  _FakeRewardedAdHandle();

  void Function()? _onShowed;
  void Function({String? rewardType, num? rewardAmount})? _onUserEarnedReward;
  void Function()? _onDismissed;
  void Function({int? code, String? message})? _onFailedToShow;
  bool disposed = false;

  @override
  Future<void> show({
    required void Function() onShowed,
    required void Function({String? rewardType, num? rewardAmount})
        onUserEarnedReward,
    required void Function() onDismissed,
    required void Function({int? code, String? message}) onFailedToShow,
  }) async {
    _onShowed = onShowed;
    _onUserEarnedReward = onUserEarnedReward;
    _onDismissed = onDismissed;
    _onFailedToShow = onFailedToShow;
    _onShowed?.call();
  }

  void triggerReward({String rewardType = 'life', num rewardAmount = 1}) =>
      _onUserEarnedReward?.call(
        rewardType: rewardType,
        rewardAmount: rewardAmount,
      );
  void triggerDismiss() => _onDismissed?.call();
  void triggerFailedToShow({int code = 1, String message = 'show_failed'}) =>
      _onFailedToShow?.call(code: code, message: message);

  @override
  void dispose() {
    disposed = true;
  }
}

void main() {
  test(
      '1. onUserEarnedReward before onAdDismissedFullScreenContent grants reward once',
      () async {
    final _FakeCoordinator coordinator = _FakeCoordinator();
    final List<RewardedAdEvent> events = <RewardedAdEvent>[];
    int reviveCalls = 0;

    final LifeReviveAd reviveAd = LifeReviveAd(
      coordinator,
      graceWindow: const Duration(milliseconds: 500),
      onEvent: (RewardedAdEvent e, [String? _]) => events.add(e),
      adLoader: (_) async => null,
    );
    final _FakeRewardedAdHandle fake = _FakeRewardedAdHandle();
    reviveAd.setPreloadedAdForTesting(fake);

    final Future<LifeReviveOutcome> future = reviveAd.showForRevive(
      onReviveEarned: () {
        reviveCalls += 1;
        // Must still be revivable until callback finishes and outcome settles.
        expect(reviveAd.canReviveThisRun, isTrue);
      },
    );

    await Future<void>.delayed(Duration.zero);
    fake.triggerReward();
    // Duplicate reward callback from SDK must be ignored cleanly.
    fake.triggerReward();
    fake.triggerDismiss();

    final LifeReviveOutcome outcome = await future;
    expect(outcome.revived, isTrue);
    expect(reviveCalls, 1);
    expect(reviveAd.revivesUsedThisRun, 1);
    expect(reviveAd.canReviveThisRun, isFalse);
    expect(fake.disposed, isTrue);
    expect(
      events,
      containsAllInOrder(<RewardedAdEvent>[
        RewardedAdEvent.onAdShowed,
        RewardedAdEvent.onUserEarnedReward,
        RewardedAdEvent.onAdDismissed,
        RewardedAdEvent.onRewardGranted,
        RewardedAdEvent.onRewardPersisted,
      ]),
    );
    reviveAd.dispose();
  });

  test(
      '2. onUserEarnedReward 200ms after onAdDismissedFullScreenContent still grants reward once',
      () async {
    final _FakeCoordinator coordinator = _FakeCoordinator();
    int totalDiamonds = 10;
    int grantCalls = 0;

    final DiamondRewardedAds diamondAd = DiamondRewardedAds(
      coordinator,
      placementTag: 'StoreDiamond',
      rewardAmount: AdConfig.diamondAdRewardAmount,
      graceWindow: const Duration(milliseconds: 500),
      adLoader: (_) async => null,
    );
    final _FakeRewardedAdHandle fake = _FakeRewardedAdHandle();
    diamondAd.setPreloadedAdForTesting(fake);

    final Future<DiamondAdOutcome> future = diamondAd.showForDiamondReward(
      onGrantDiamonds: (int amount) {
        grantCalls += 1;
        totalDiamonds += amount;
      },
    );

    await Future<void>.delayed(Duration.zero);
    // Simulate Android race: dismiss fires first, reward arrives 200ms later.
    fake.triggerDismiss();
    await Future<void>.delayed(const Duration(milliseconds: 200));
    fake.triggerReward();

    final DiamondAdOutcome outcome = await future;
    expect(outcome.earned, isTrue);
    expect(outcome.diamondsAwarded, 5);
    expect(outcome.message, '+5 Diamonds Earned');
    expect(grantCalls, 1);
    expect(totalDiamonds, 15);
    diamondAd.dispose();
  });

  test(
      '3. Ad dismissed early without onUserEarnedReward grants nothing and keeps revive available',
      () async {
    final _FakeCoordinator coordinator = _FakeCoordinator();
    int reviveCalls = 0;

    final LifeReviveAd reviveAd = LifeReviveAd(
      coordinator,
      graceWindow: const Duration(milliseconds: 120),
      adLoader: (_) async => null,
    );
    final _FakeRewardedAdHandle fake = _FakeRewardedAdHandle();
    reviveAd.setPreloadedAdForTesting(fake);

    final Future<LifeReviveOutcome> future = reviveAd.showForRevive(
      onReviveEarned: () => reviveCalls += 1,
    );

    await Future<void>.delayed(Duration.zero);
    fake.triggerDismiss();

    final LifeReviveOutcome outcome = await future;
    expect(outcome.revived, isFalse);
    expect(reviveCalls, 0);
    expect(reviveAd.revivesUsedThisRun, 0);
    expect(reviveAd.canReviveThisRun, isTrue);
    expect(coordinator.rewardedMarked, isFalse);
    reviveAd.dispose();
  });

  testWidgets(
      '4. Unmounting RewardedAdButton mid-ad still executes revive callback and updates cap',
      (WidgetTester tester) async {
    final AdsManager manager = AdsManager(
      rewardGraceWindow: const Duration(milliseconds: 300),
    );
    int reviveCalls = 0;
    bool showButton = true;
    late StateSetter setHostState;
    manager.setReviveHandler(() {
      reviveCalls += 1;
    });

    final _FakeRewardedAdHandle fake = _FakeRewardedAdHandle();
    manager.lifeReviveAd.setPreloadedAdForTesting(fake);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: StatefulBuilder(
            builder: (BuildContext context, StateSetter setState) {
              setHostState = setState;
              if (!showButton) return const Text('Overlay Gone');
              return RewardedAdButton(
                placement: RewardedAdPlacement.revive,
                adsManager: manager,
              );
            },
          ),
        ),
      ),
    );

    await tester.pump();
    expect(find.text('Watch Ad To Revive'), findsOneWidget);

    await tester.tap(find.text('Watch Ad To Revive'));
    await tester.pump();

    // Unmount the button BEFORE the ad finishes and reward arrives!
    setHostState(() => showButton = false);
    await tester.pump();
    expect(find.text('Overlay Gone'), findsOneWidget);

    await tester.runAsync(() async {
      fake.triggerDismiss();
      await Future<void>.delayed(const Duration(milliseconds: 80));
      fake.triggerReward();
      await Future<void>.delayed(const Duration(milliseconds: 80));
    });
    await tester.pump();

    expect(reviveCalls, 1);
    expect(manager.lifeReviveAd.revivesUsedThisRun, 1);
    expect(manager.lifeReviveAd.canReviveThisRun, isFalse);
    manager.dispose();
  });

  test(
      '5. Diamond ad awards exactly 5 Diamonds and persists via ProgressStorageService',
      () async {
    final Directory tmpDir =
        Directory.systemTemp.createTempSync('flappy_diamond_ad_test_');
    try {
      setNativeStorageDirForTesting(tmpDir.path);
      final SoundController sfx1 = SoundController();
      final ProgressStorageService store1 = ProgressStorageService(sfx1);
      PlayerProgressSnapshot snap = store1.load('2026-12-19');
      expect(snap.diamonds, 0);
      expect(AdConfig.diamondAdRewardAmount, 5);

      final _FakeCoordinator coordinator = _FakeCoordinator();
      final DiamondRewardedAds diamondAd = DiamondRewardedAds(
        coordinator,
        placementTag: 'StoreDiamond',
        rewardAmount: AdConfig.diamondAdRewardAmount,
        adLoader: (_) async => null,
      );
      final _FakeRewardedAdHandle fake = _FakeRewardedAdHandle();
      diamondAd.setPreloadedAdForTesting(fake);

      final Future<DiamondAdOutcome> future = diamondAd.showForDiamondReward(
        onGrantDiamonds: (int amount) {
          snap = store1.saveSnapshot(
            snap.copyWith(
              diamonds: snap.diamonds + amount,
              totalDiamondsCollected: snap.totalDiamondsCollected + amount,
            ),
            immediate: true,
          );
          store1.flush();
        },
      );

      await Future<void>.delayed(Duration.zero);
      fake.triggerReward();
      fake.triggerDismiss();

      final DiamondAdOutcome outcome = await future;
      expect(outcome.earned, isTrue);
      expect(outcome.diamondsAwarded, 5);

      // Re-load from disk to verify persistence survived restart.
      setNativeStorageDirForTesting(tmpDir.path);
      final ProgressStorageService store2 =
          ProgressStorageService(SoundController());
      final PlayerProgressSnapshot reloaded = store2.load('2026-12-19');
      expect(reloaded.diamonds, 5);
      expect(reloaded.totalDiamondsCollected, 5);
      diamondAd.dispose();
    } finally {
      setNativeStorageDirForTesting(null);
      if (tmpDir.existsSync()) {
        tmpDir.deleteSync(recursive: true);
      }
    }
  });

  test(
      '6. Level-up reward is granted exactly once per completed level and persists',
      () {
    final Directory tmpDir =
        Directory.systemTemp.createTempSync('flappy_level_reward_test_');
    try {
      setNativeStorageDirForTesting(tmpDir.path);
      final ProgressStorageService store =
          ProgressStorageService(SoundController());
      PlayerProgressSnapshot snap = store.load('2026-12-19');

      final LevelUpRewardResult first = CoinProgression.grantLevelUpRewardOnce(
        completedLevel: 1,
        goldenCoins: snap.goldenCoins,
        diamonds: snap.diamonds,
        claimedLevelRewards: snap.claimedLevelRewards,
        coinsReward: AdConfig.guaranteedLevelUpCoins,
        diamondsReward: AdConfig.guaranteedLevelUpDiamonds,
      );
      expect(first.granted, isTrue);
      expect(first.coinsAwarded, AdConfig.guaranteedLevelUpCoins);
      expect(first.diamondsAwarded, AdConfig.guaranteedLevelUpDiamonds);
      expect(first.claimedLevelRewards, <int>[1]);

      snap = store.saveSnapshot(
        snap.copyWith(
          goldenCoins: first.goldenCoins,
          diamonds: first.diamonds,
          totalDiamondsCollected: first.diamonds,
          claimedLevelRewards: first.claimedLevelRewards,
        ),
        immediate: true,
      );
      store.flush();

      // Re-triggering the same completed level (e.g. repeated continue taps)
      // must NOT duplicate the reward.
      final LevelUpRewardResult duplicate =
          CoinProgression.grantLevelUpRewardOnce(
        completedLevel: 1,
        goldenCoins: snap.goldenCoins,
        diamonds: snap.diamonds,
        claimedLevelRewards: snap.claimedLevelRewards,
        coinsReward: AdConfig.guaranteedLevelUpCoins,
        diamondsReward: AdConfig.guaranteedLevelUpDiamonds,
      );
      expect(duplicate.granted, isFalse);
      expect(duplicate.coinsAwarded, 0);
      expect(duplicate.diamondsAwarded, 0);
      expect(duplicate.goldenCoins, AdConfig.guaranteedLevelUpCoins);
      expect(duplicate.diamonds, AdConfig.guaranteedLevelUpDiamonds);

      // Persisted claimedLevelRewards survives reload.
      setNativeStorageDirForTesting(tmpDir.path);
      final ProgressStorageService reloadedStore =
          ProgressStorageService(SoundController());
      final PlayerProgressSnapshot reloaded = reloadedStore.load('2026-12-19');
      expect(reloaded.claimedLevelRewards, <int>[1]);
      expect(reloaded.goldenCoins, AdConfig.guaranteedLevelUpCoins);
      expect(reloaded.diamonds, AdConfig.guaranteedLevelUpDiamonds);
    } finally {
      setNativeStorageDirForTesting(null);
      if (tmpDir.existsSync()) {
        tmpDir.deleteSync(recursive: true);
      }
    }
  });

  test('7. Revive cap resets cleanly when starting a new run', () async {
    final _FakeCoordinator coordinator = _FakeCoordinator();
    final LifeReviveAd reviveAd = LifeReviveAd(
      coordinator,
      adLoader: (_) async => null,
    );

    final _FakeRewardedAdHandle fake1 = _FakeRewardedAdHandle();
    reviveAd.setPreloadedAdForTesting(fake1);
    final Future<LifeReviveOutcome> first =
        reviveAd.showForRevive(onReviveEarned: () {});
    await Future<void>.delayed(Duration.zero);
    fake1.triggerReward();
    fake1.triggerDismiss();
    expect((await first).revived, isTrue);
    expect(reviveAd.canReviveThisRun, isFalse);
    expect(reviveAd.revivesUsedThisRun, 1);

    // Start a fresh run -> cap must reset to 0 and allow 1 revive again.
    reviveAd.resetRunLimit();
    expect(reviveAd.canReviveThisRun, isTrue);
    expect(reviveAd.revivesUsedThisRun, 0);

    final _FakeRewardedAdHandle fake2 = _FakeRewardedAdHandle();
    reviveAd.setPreloadedAdForTesting(fake2);
    final Future<LifeReviveOutcome> second =
        reviveAd.showForRevive(onReviveEarned: () {});
    await Future<void>.delayed(Duration.zero);
    fake2.triggerReward();
    fake2.triggerDismiss();
    expect((await second).revived, isTrue);
    expect(reviveAd.revivesUsedThisRun, 1);
    expect(reviveAd.canReviveThisRun, isFalse);
    reviveAd.dispose();
  });

  test(
      '8. Non-rewarded LevelUpInterstitial respects level cadence and rewarded suppression',
      () {
    final _FakeCoordinator coordinator = _FakeCoordinator();
    final LevelUpInterstitial interstitial = LevelUpInterstitial(
      coordinator,
      levelFrequency: 3,
      minCooldown: const Duration(seconds: 45),
    );
    expect(interstitial.registerCompletedLevelAndCheckEligibility(1), isFalse);
    expect(interstitial.registerCompletedLevelAndCheckEligibility(1), isFalse);
    expect(interstitial.registerCompletedLevelAndCheckEligibility(2), isFalse);
    expect(interstitial.registerCompletedLevelAndCheckEligibility(3), isTrue);

    coordinator.markRewardedAdCompleted();
    expect(interstitial.registerCompletedLevelAndCheckEligibility(4), isFalse);
    expect(interstitial.registerCompletedLevelAndCheckEligibility(5), isFalse);
    expect(interstitial.registerCompletedLevelAndCheckEligibility(6), isFalse);
    interstitial.dispose();
  });
}
