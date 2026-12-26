import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:flappy_birds_game/ads/ad_config.dart';
import 'package:flappy_birds_game/ads/ads_manager.dart';
import 'package:flappy_birds_game/ads/life_revive_ad.dart';
import 'package:flappy_birds_game/ads/rewarded_ad_button.dart';
import 'package:flappy_birds_game/ads/rewarded_ad_settlement.dart';

class _FakeCoordinator implements AdsCoordinator {
  bool _showing = false;
  bool rewardedMarked = false;
  int releaseCount = 0;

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
    if (!_showing) return;
    _showing = false;
    releaseCount += 1;
  }

  @override
  void markRewardedAdCompleted() {
    rewardedMarked = true;
  }

  @override
  bool wasRewardedRecentlyShown([Duration? window]) => rewardedMarked;
}

class _FakeRewardedAdHandle implements RewardedAdHandle {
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

  void triggerReward({String rewardType = 'revive', num rewardAmount = 1}) {
    _onUserEarnedReward?.call(
      rewardType: rewardType,
      rewardAmount: rewardAmount,
    );
  }

  void triggerDismiss() => _onDismissed?.call();

  void triggerFailedToShow({int code = 1, String message = 'show_failed'}) {
    _onFailedToShow?.call(code: code, message: message);
  }

  @override
  void dispose() {
    disposed = true;
  }
}

void main() {
  test(
      '1. onUserEarnedReward before onAdDismissed defers revive until after dismiss and releaseFullScreenAd',
      () async {
    final _FakeCoordinator coordinator = _FakeCoordinator();
    int reviveCalls = 0;
    bool? lockStateDuringRevive;

    final LifeReviveAd reviveAd = LifeReviveAd(
      coordinator,
      graceWindow: const Duration(milliseconds: 1500),
      adLoader: (_) async => null,
    );
    reviveAd.setDefaultReviveHandler(() {
      reviveCalls += 1;
      lockStateDuringRevive = coordinator.isFullScreenAdShowing;
    });

    final _FakeRewardedAdHandle fake = _FakeRewardedAdHandle();
    reviveAd.setPreloadedAdForTesting(fake);

    final Future<LifeReviveOutcome> future = reviveAd.showForRevive();
    await Future<void>.delayed(Duration.zero);

    // Reward fires while ad is still open -> revive MUST NOT run yet.
    fake.triggerReward();
    await Future<void>.delayed(const Duration(milliseconds: 20));
    expect(reviveCalls, 0);
    expect(coordinator.isFullScreenAdShowing, isTrue);

    // Now ad dismisses -> lock releases FIRST, then revive runs once.
    fake.triggerDismiss();
    final LifeReviveOutcome outcome = await future;
    expect(outcome.revived, isTrue);
    expect(reviveCalls, 1);
    expect(lockStateDuringRevive, isFalse);
    expect(coordinator.releaseCount, 1);
    expect(fake.disposed, isTrue);
    expect(reviveAd.revivesUsedThisRun, 1);
    reviveAd.dispose();
  });

  test(
      '2. onUserEarnedReward 800ms after onAdDismissed still revives cleanly inside 3500ms grace window',
      () async {
    final _FakeCoordinator coordinator = _FakeCoordinator();
    int reviveCalls = 0;

    final LifeReviveAd reviveAd = LifeReviveAd(
      coordinator,
      graceWindow: AdConfig.rewardSettlementGraceWindow,
      adLoader: (_) async => null,
    );
    reviveAd.setDefaultReviveHandler(() => reviveCalls += 1);

    final _FakeRewardedAdHandle fake = _FakeRewardedAdHandle();
    reviveAd.setPreloadedAdForTesting(fake);

    final Future<LifeReviveOutcome> future = reviveAd.showForRevive();
    await Future<void>.delayed(Duration.zero);

    fake.triggerDismiss();
    await Future<void>.delayed(const Duration(milliseconds: 800));
    fake.triggerReward();

    final LifeReviveOutcome outcome = await future;
    expect(outcome.revived, isTrue);
    expect(reviveCalls, 1);
    expect(reviveAd.revivesUsedThisRun, 1);
    reviveAd.dispose();
  });

  test(
      '3. onUserEarnedReward 2500ms after onAdDismissed (post-settle) on same runId still revives via onLateRewardEarned',
      () async {
    final _FakeCoordinator coordinator = _FakeCoordinator();
    int reviveCalls = 0;
    final List<RewardedAdEvent> events = <RewardedAdEvent>[];

    final LifeReviveAd reviveAd = LifeReviveAd(
      coordinator,
      graceWindow: AdConfig.rewardSettlementGraceWindow,
      onEvent: (RewardedAdEvent e, [String? _]) => events.add(e),
      adLoader: (_) async => null,
    );
    reviveAd.setDefaultReviveHandler(() => reviveCalls += 1);

    final _FakeRewardedAdHandle fake = _FakeRewardedAdHandle();
    reviveAd.setPreloadedAdForTesting(fake);

    final Future<LifeReviveOutcome> future = reviveAd.showForRevive();
    await Future<void>.delayed(Duration.zero);

    fake.triggerDismiss();
    // Initial outcome settles as unearned once 3500ms grace expires.
    final LifeReviveOutcome settledOutcome = await future;
    expect(settledOutcome.revived, isFalse);
    expect(reviveCalls, 0);
    expect(fake.disposed, isFalse);
    expect(events, contains(RewardedAdEvent.graceWindowExpired));

    // Late reward arrives 1000ms after grace (4500ms total after dismiss) on SAME runId.
    await Future<void>.delayed(const Duration(milliseconds: 1000));
    fake.triggerReward();
    await Future<void>.delayed(const Duration(milliseconds: 30));

    expect(reviveCalls, 1);
    expect(reviveAd.revivesUsedThisRun, 1);
    expect(reviveAd.canReviveThisRun, isFalse);
    expect(fake.disposed, isTrue);
    expect(events, contains(RewardedAdEvent.lateRewardAfterSettle));
    reviveAd.dispose();
  });

  test(
      '4. Late onUserEarnedReward after a new run started (runId changed) is ignored',
      () async {
    final _FakeCoordinator coordinator = _FakeCoordinator();
    int reviveCalls = 0;

    final LifeReviveAd reviveAd = LifeReviveAd(
      coordinator,
      graceWindow: const Duration(milliseconds: 80),
      adLoader: (_) async => null,
    );
    reviveAd.setDefaultReviveHandler(() => reviveCalls += 1);

    final _FakeRewardedAdHandle fake = _FakeRewardedAdHandle();
    reviveAd.setPreloadedAdForTesting(fake);

    final Future<LifeReviveOutcome> future = reviveAd.showForRevive();
    await Future<void>.delayed(Duration.zero);

    fake.triggerDismiss();
    final LifeReviveOutcome settledOutcome = await future;
    expect(settledOutcome.revived, isFalse);
    expect(reviveCalls, 0);

    // Player starts a brand-new run -> runId advances.
    reviveAd.resetRunLimit();
    expect(reviveAd.currentRunId, greaterThan(0));

    // Stale callback arrives from the previous run -> MUST be ignored.
    fake.triggerReward();
    await Future<void>.delayed(const Duration(milliseconds: 30));

    expect(reviveCalls, 0);
    expect(reviveAd.revivesUsedThisRun, 0);
    expect(reviveAd.canReviveThisRun, isTrue);
    reviveAd.dispose();
  });

  test(
      '5. Ad dismissed early without reward does not revive and keeps button available',
      () async {
    final _FakeCoordinator coordinator = _FakeCoordinator();
    int reviveCalls = 0;

    final LifeReviveAd reviveAd = LifeReviveAd(
      coordinator,
      graceWindow: const Duration(milliseconds: 100),
      adLoader: (_) async => null,
    );
    reviveAd.setDefaultReviveHandler(() => reviveCalls += 1);

    final _FakeRewardedAdHandle fake = _FakeRewardedAdHandle();
    reviveAd.setPreloadedAdForTesting(fake);

    final Future<LifeReviveOutcome> future = reviveAd.showForRevive();
    await Future<void>.delayed(Duration.zero);
    fake.triggerDismiss();

    final LifeReviveOutcome outcome = await future;
    expect(outcome.revived, isFalse);
    expect(reviveCalls, 0);
    expect(reviveAd.revivesUsedThisRun, 0);
    expect(reviveAd.canReviveThisRun, isTrue);
    expect(reviveAd.lastDebugReason, isNotNull);
    reviveAd.dispose();
  });

  testWidgets(
      '6. RewardedAdButton unmounting mid-ad still invokes game-level revive handler once',
      (WidgetTester tester) async {
    final AdsManager manager = AdsManager(
      rewardGraceWindow: const Duration(milliseconds: 250),
      lifeReviveAdLoader: (_) async => null,
    );
    int reviveCalls = 0;
    bool showButton = true;
    late StateSetter setHostState;
    manager.setReviveHandler(() => reviveCalls += 1);

    final _FakeRewardedAdHandle fake = _FakeRewardedAdHandle();
    manager.lifeReviveAd.setPreloadedAdForTesting(fake);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: StatefulBuilder(
            builder: (BuildContext context, StateSetter setState) {
              setHostState = setState;
              if (!showButton) return const Text('Unmounted');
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
    await tester.tap(find.text('Watch Ad To Revive'));
    await tester.pump();

    setHostState(() => showButton = false);
    await tester.pump();
    expect(find.text('Unmounted'), findsOneWidget);

    await tester.runAsync(() async {
      fake.triggerReward();
      fake.triggerDismiss();
      await Future<void>.delayed(const Duration(milliseconds: 50));
    });
    await tester.pump();

    expect(reviveCalls, 1);
    expect(manager.lifeReviveAd.revivesUsedThisRun, 1);
    manager.dispose();
  });

  test(
      '7. Exponential backoff retry triggers on load failure and cancels cleanly on dispose',
      () async {
    final _FakeCoordinator coordinator = _FakeCoordinator();
    int loadAttempts = 0;

    final LifeReviveAd reviveAd = LifeReviveAd(
      coordinator,
      retryBackoffSchedule: const <Duration>[
        Duration(milliseconds: 40),
        Duration(milliseconds: 80),
        Duration(milliseconds: 160),
      ],
      adLoader: (_) async {
        loadAttempts += 1;
        return null;
      },
    );

    reviveAd.enableAndPreload();
    await Future<void>.delayed(const Duration(milliseconds: 20));
    expect(loadAttempts, 1);
    expect(reviveAd.retryAttempt, 1);
    expect(reviveAd.hasPendingRetry, isTrue);

    // Wait for first retry (40ms).
    await Future<void>.delayed(const Duration(milliseconds: 60));
    expect(loadAttempts, 2);
    expect(reviveAd.retryAttempt, 2);
    expect(reviveAd.hasPendingRetry, isTrue);

    // Dispose cancels pending retry timer cleanly.
    reviveAd.dispose();
    final int attemptsAtDispose = loadAttempts;
    await Future<void>.delayed(const Duration(milliseconds: 150));
    expect(loadAttempts, attemptsAtDispose);
  });

  test('8. Expired ad (>55 minutes old) is discarded and reloaded', () async {
    final _FakeCoordinator coordinator = _FakeCoordinator();
    DateTime fakeNow = DateTime(2026, 12, 19, 10, 0);
    int loadAttempts = 0;
    final _FakeRewardedAdHandle freshHandle = _FakeRewardedAdHandle();

    final LifeReviveAd reviveAd = LifeReviveAd(
      coordinator,
      adExpiryDuration: const Duration(minutes: 55),
      now: () => fakeNow,
      adLoader: (_) async {
        loadAttempts += 1;
        return freshHandle;
      },
    );

    final _FakeRewardedAdHandle oldHandle = _FakeRewardedAdHandle();
    reviveAd.setPreloadedAdForTesting(oldHandle, loadedAt: fakeNow);
    expect(reviveAd.isReady, isTrue);

    // Advance clock 56 minutes -> cached ad must be treated as expired.
    fakeNow = fakeNow.add(const Duration(minutes: 56));
    expect(reviveAd.isReady, isFalse);

    final LifeReviveOutcome outcome = await reviveAd.showForRevive();
    expect(outcome.revived, isFalse);
    expect(oldHandle.disposed, isTrue);

    await Future<void>.delayed(const Duration(milliseconds: 20));
    expect(loadAttempts, 1);
    expect(reviveAd.isReady, isTrue);
    reviveAd.dispose();
  });

  test(
      '9. canApply returning false skips revive without consuming per-run cap',
      () async {
    final _FakeCoordinator coordinator = _FakeCoordinator();
    int reviveCalls = 0;
    bool eligible = false;

    final LifeReviveAd reviveAd = LifeReviveAd(
      coordinator,
      adLoader: (_) async => null,
    );
    reviveAd.setDefaultReviveHandler(
      () => reviveCalls += 1,
      canApply: () => eligible,
    );

    final _FakeRewardedAdHandle fake = _FakeRewardedAdHandle();
    reviveAd.setPreloadedAdForTesting(fake);

    final Future<LifeReviveOutcome> future = reviveAd.showForRevive();
    await Future<void>.delayed(Duration.zero);
    fake.triggerReward();
    fake.triggerDismiss();

    final LifeReviveOutcome outcome = await future;
    expect(outcome.revived, isFalse);
    expect(reviveCalls, 0);
    expect(reviveAd.revivesUsedThisRun, 0);
    expect(reviveAd.canReviveThisRun, isTrue);
    expect(reviveAd.lastDebugReason, contains('game_not_revivable'));

    // Once game is eligible again, a fresh revive ad still works in the same run.
    eligible = true;
    final _FakeRewardedAdHandle fake2 = _FakeRewardedAdHandle();
    reviveAd.setPreloadedAdForTesting(fake2);
    final Future<LifeReviveOutcome> second = reviveAd.showForRevive();
    await Future<void>.delayed(Duration.zero);
    fake2.triggerReward();
    fake2.triggerDismiss();

    final LifeReviveOutcome secondOutcome = await second;
    expect(secondOutcome.revived, isTrue);
    expect(reviveCalls, 1);
    expect(reviveAd.revivesUsedThisRun, 1);
    expect(reviveAd.canReviveThisRun, isFalse);
    reviveAd.dispose();
  });

  test(
      '10. Show safety timeout defers disposal so late reward still revives on same runId',
      () async {
    final _FakeCoordinator coordinator = _FakeCoordinator();
    int reviveCalls = 0;
    bool? lockStateDuringRevive;

    final LifeReviveAd reviveAd = LifeReviveAd(
      coordinator,
      showSafetyTimeout: const Duration(milliseconds: 60),
      graceWindow: const Duration(milliseconds: 50),
      adLoader: (_) async => null,
    );
    reviveAd.setDefaultReviveHandler(() {
      reviveCalls += 1;
      lockStateDuringRevive = coordinator.isFullScreenAdShowing;
    });

    final _FakeRewardedAdHandle fake = _FakeRewardedAdHandle();
    reviveAd.setPreloadedAdForTesting(fake);

    final Future<LifeReviveOutcome> future = reviveAd.showForRevive();
    final LifeReviveOutcome timeoutOutcome = await future;
    expect(timeoutOutcome.revived, isFalse);
    expect(fake.disposed, isFalse);
    expect(reviveCalls, 0);

    // Delayed reward after timeout on the same runId still revives cleanly.
    fake.triggerReward();
    await Future<void>.delayed(const Duration(milliseconds: 30));
    expect(reviveCalls, 1);
    expect(lockStateDuringRevive, isFalse);
    expect(reviveAd.revivesUsedThisRun, 1);
    expect(fake.disposed, isTrue);
    reviveAd.dispose();
  });

  test(
      '11. onUserEarnedReward arriving during RewardedAdSettlement finalization routes to late recovery',
      () async {
    int lateCalls = 0;
    final RewardedAdSettlement settlement = RewardedAdSettlement(
      placementTag: 'ReviveTest',
      deferGrantUntilDismissed: true,
      graceWindow: const Duration(milliseconds: 40),
      onGrantReward: () {},
      onLateRewardEarned: (String? _, num? _) {
        lateCalls += 1;
      },
    );

    settlement.handleAdShowed();
    settlement.handleAdDismissed();
    final RewardSettlementResult result = await settlement.future;
    expect(result.earned, isFalse);

    settlement.handleUserEarnedReward(rewardType: 'revive', rewardAmount: 1);
    await Future<void>.delayed(Duration.zero);
    expect(lateCalls, 1);
    settlement.dispose();
  });

  test(
      '12. verifyApplied returning false keeps revive cap unused and transitions to failed',
      () async {
    final _FakeCoordinator coordinator = _FakeCoordinator();
    int reviveCalls = 0;
    bool stateRestored = false;

    final LifeReviveAd reviveAd = LifeReviveAd(
      coordinator,
      adLoader: (_) async => null,
    );
    reviveAd.setDefaultReviveHandler(
      () {
        reviveCalls += 1;
      },
      verifyApplied: () => stateRestored,
    );

    final _FakeRewardedAdHandle fake1 = _FakeRewardedAdHandle();
    reviveAd.setPreloadedAdForTesting(fake1);
    final Future<LifeReviveOutcome> first = reviveAd.showForRevive();
    await Future<void>.delayed(Duration.zero);
    fake1.triggerReward();
    fake1.triggerDismiss();

    final LifeReviveOutcome firstOutcome = await first;
    expect(firstOutcome.revived, isFalse);
    expect(reviveCalls, 1);
    expect(reviveAd.revivesUsedThisRun, 0);
    expect(reviveAd.canReviveThisRun, isTrue);
    expect(reviveAd.transactionState, ReviveTransactionState.failed);
    expect(reviveAd.lastDebugReason, 'bird_state_verification_failed');

    stateRestored = true;
    final _FakeRewardedAdHandle fake2 = _FakeRewardedAdHandle();
    reviveAd.setPreloadedAdForTesting(fake2);
    final Future<LifeReviveOutcome> second = reviveAd.showForRevive();
    await Future<void>.delayed(Duration.zero);
    fake2.triggerReward();
    fake2.triggerDismiss();

    final LifeReviveOutcome secondOutcome = await second;
    expect(secondOutcome.revived, isTrue);
    expect(reviveAd.revivesUsedThisRun, 1);
    expect(reviveAd.canReviveThisRun, isFalse);
    expect(reviveAd.transactionState, ReviveTransactionState.revived);
    reviveAd.dispose();
  });

  test(
      '13. Restarting run (resetRunLimit) while async revive handler is in flight does not consume new run cap',
      () async {
    final _FakeCoordinator coordinator = _FakeCoordinator();
    final LifeReviveAd reviveAd = LifeReviveAd(
      coordinator,
      adLoader: (_) async => null,
    );

    bool handlerStarted = false;
    reviveAd.setDefaultReviveHandler(() async {
      handlerStarted = true;
      await Future<void>.delayed(const Duration(milliseconds: 40));
    });

    final _FakeRewardedAdHandle fake = _FakeRewardedAdHandle();
    reviveAd.setPreloadedAdForTesting(fake);
    final Future<LifeReviveOutcome> future = reviveAd.showForRevive();
    await Future<void>.delayed(Duration.zero);
    fake.triggerReward();
    fake.triggerDismiss();

    await Future<void>.delayed(const Duration(milliseconds: 10));
    expect(handlerStarted, isTrue);
    expect(reviveAd.isApplyingRevive, isTrue);

    reviveAd.resetRunLimit();
    final LifeReviveOutcome outcome = await future;
    expect(outcome.revived, isFalse);
    expect(reviveAd.revivesUsedThisRun, 0);
    expect(reviveAd.canReviveThisRun, isTrue);
    expect(reviveAd.lastDebugReason, 'stale_run');
    reviveAd.dispose();
  });

  test(
      '14. showSafetyTimeout fires even if onAdShowed never fires and unlocks full-screen state',
      () async {
    int lateCalls = 0;
    final RewardedAdSettlement settlement = RewardedAdSettlement(
      placementTag: 'ReviveNoShow',
      deferGrantUntilDismissed: true,
      showSafetyTimeout: const Duration(milliseconds: 50),
      graceWindow: const Duration(milliseconds: 40),
      onGrantReward: () {},
      onLateRewardEarned: (String? _, num? _) {
        lateCalls += 1;
      },
    );

    settlement.markShowCalled('test_no_onAdShowed');
    final RewardSettlementResult result = await settlement.future;
    expect(result.earned, isFalse);
    expect(result.timedOut, isTrue);
    expect(result.adShowed, isFalse);

    settlement.handleUserEarnedReward(rewardType: 'revive', rewardAmount: 1);
    await Future<void>.delayed(Duration.zero);
    expect(lateCalls, 1);
    settlement.dispose();
  });

  test(
      '15. AdsManager forwards verifyApplied and populates clear retry/failure statusMessage',
      () async {
    final AdsManager manager = AdsManager(
      rewardGraceWindow: const Duration(milliseconds: 50),
      lifeReviveAdLoader: (_) async => null,
    );
    bool gamePlaying = false;
    manager.setReviveHandler(
      () {},
      canApply: () => true,
      verifyApplied: () => gamePlaying,
    );

    final _FakeRewardedAdHandle fake1 = _FakeRewardedAdHandle();
    manager.lifeReviveAd.setPreloadedAdForTesting(fake1);
    final Future<LifeReviveOutcome> failedVerify =
        manager.lifeReviveAd.showForRevive();
    await Future<void>.delayed(Duration.zero);
    fake1.triggerReward();
    fake1.triggerDismiss();
    expect((await failedVerify).revived, isFalse);
    expect(manager.lifeReviveAd.revivesUsedThisRun, 0);
    expect(manager.lifeReviveAd.statusMessage, isNotNull);

    gamePlaying = true;
    final _FakeRewardedAdHandle fake2 = _FakeRewardedAdHandle();
    manager.lifeReviveAd.setPreloadedAdForTesting(fake2);
    final Future<LifeReviveOutcome> okVerify =
        manager.lifeReviveAd.showForRevive();
    await Future<void>.delayed(Duration.zero);
    fake2.triggerReward();
    fake2.triggerDismiss();
    expect((await okVerify).revived, isTrue);
    expect(manager.lifeReviveAd.revivesUsedThisRun, 1);
    expect(manager.lifeReviveAd.statusMessage, isNull);
    manager.dispose();
  });
}
