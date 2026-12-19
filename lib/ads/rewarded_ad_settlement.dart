import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import 'ad_config.dart';

/// Standard lifecycle events emitted during rewarded ad presentation and settlement.
enum RewardedAdEvent {
  onAdShowed,
  onUserEarnedReward,
  onAdDismissed,
  onRewardGranted,
  onRewardPersisted,
  onAdFailedToShow,
}

/// Minimal abstraction over [RewardedAd] so unit tests can simulate exact
/// Android callback ordering without platform channels.
abstract interface class RewardedAdHandle {
  Future<void> show({
    required void Function() onShowed,
    required void Function() onUserEarnedReward,
    required void Function() onDismissed,
    required void Function(String errorMessage) onFailedToShow,
  });

  void dispose();
}

/// Production [RewardedAdHandle] wrapping Google Mobile Ads' [RewardedAd].
class GoogleRewardedAdHandle implements RewardedAdHandle {
  GoogleRewardedAdHandle(this._ad);

  final RewardedAd _ad;
  bool _disposed = false;

  @override
  Future<void> show({
    required void Function() onShowed,
    required void Function() onUserEarnedReward,
    required void Function() onDismissed,
    required void Function(String errorMessage) onFailedToShow,
  }) async {
    _ad.fullScreenContentCallback = FullScreenContentCallback<RewardedAd>(
      onAdShowedFullScreenContent: (RewardedAd _) => onShowed(),
      onAdDismissedFullScreenContent: (RewardedAd _) => onDismissed(),
      onAdFailedToShowFullScreenContent: (RewardedAd _, AdError error) {
        onFailedToShow(error.toString());
      },
    );

    await _ad.show(
      onUserEarnedReward: (AdWithoutView _, RewardItem _) {
        onUserEarnedReward();
      },
    );
  }

  @override
  void dispose() {
    if (_disposed) return;
    _disposed = true;
    _ad.dispose();
  }
}

class RewardSettlementResult {
  const RewardSettlementResult({
    required this.earned,
    required this.failedToShow,
    this.error,
  });

  final bool earned;
  final bool failedToShow;
  final Object? error;
}

/// Centralized, race-safe reward settlement helper for all RewardedAd placements.
///
/// Guarantees:
/// 1. Rewards are granted AT MOST ONCE per ad instance (idempotent guard).
/// 2. If `onAdDismissedFullScreenContent` arrives before `onUserEarnedReward`
///    (a known Android timing race), waits [graceWindow] (default 500ms) for a
///    late reward callback before settling as unearned.
/// 3. Awaits persistence/grant completion BEFORE resolving [future] so callers
///    only update caps/UI state after the reward is actually applied.
/// 4. Logs every lifecycle event cleanly with placement tags.
class RewardedAdSettlement {
  RewardedAdSettlement({
    required this.placementTag,
    required this.onGrantReward,
    this.graceWindow = AdConfig.rewardSettlementGraceWindow,
    this.onEvent,
    this.onBeforeSettle,
  });

  final String placementTag;
  final FutureOr<void> Function() onGrantReward;
  final Duration graceWindow;
  final void Function(RewardedAdEvent event, [String? detail])? onEvent;
  final void Function(RewardSettlementResult result)? onBeforeSettle;

  final Completer<RewardSettlementResult> _completer =
      Completer<RewardSettlementResult>();

  Timer? _graceTimer;
  Future<void>? _grantFuture;
  bool _rewardEarned = false;
  bool _rewardGranted = false;
  bool _rewardPersisted = false;
  bool _dismissed = false;
  bool _failedToShow = false;
  bool _settling = false;
  bool _settled = false;
  Object? _grantError;

  bool get rewardEarned => _rewardEarned;
  bool get rewardGranted => _rewardGranted;
  bool get rewardPersisted => _rewardPersisted;
  bool get isSettled => _settled;
  Future<RewardSettlementResult> get future => _completer.future;

  void _emit(RewardedAdEvent event, [String? detail]) {
    final String suffix =
        detail == null || detail.isEmpty ? '' : ' ($detail)';
    debugPrint('[AdReward:$placementTag] ${event.name}$suffix');
    onEvent?.call(event, detail);
  }

  void handleAdShowed() {
    _emit(RewardedAdEvent.onAdShowed);
  }

  void handleUserEarnedReward() {
    if (_rewardEarned) {
      debugPrint(
        '[AdReward:$placementTag] duplicate onUserEarnedReward ignored',
      );
      return;
    }
    _rewardEarned = true;
    _graceTimer?.cancel();
    _graceTimer = null;
    _emit(RewardedAdEvent.onUserEarnedReward);

    _startGrantOnce();

    if (_dismissed || _settling) {
      unawaited(_settleNow());
    }
  }

  void handleAdDismissed() {
    if (_dismissed) return;
    _dismissed = true;
    _emit(RewardedAdEvent.onAdDismissed);

    if (_rewardEarned) {
      unawaited(_settleNow());
      return;
    }

    if (graceWindow <= Duration.zero) {
      unawaited(_settleNow());
      return;
    }

    _graceTimer?.cancel();
    _graceTimer = Timer(graceWindow, () {
      _graceTimer = null;
      if (!_settled && !_rewardEarned) {
        unawaited(_settleNow());
      }
    });
  }

  void handleAdFailedToShow([String? detail]) {
    if (_settled || _settling) return;
    _failedToShow = true;
    _graceTimer?.cancel();
    _graceTimer = null;
    _emit(RewardedAdEvent.onAdFailedToShow, detail);
    unawaited(_settleNow());
  }

  void _startGrantOnce() {
    if (_rewardGranted || _grantFuture != null) return;
    _rewardGranted = true;
    _emit(RewardedAdEvent.onRewardGranted);
    _grantFuture = Future<void>.sync(() async {
      try {
        await onGrantReward();
        _rewardPersisted = true;
        _emit(RewardedAdEvent.onRewardPersisted);
      } catch (e, st) {
        _grantError = e;
        _rewardPersisted = false;
        debugPrint('[AdReward:$placementTag] reward grant error: $e\n$st');
      }
    });
  }

  Future<void> _settleNow() async {
    if (_settled || _settling) return;
    _settling = true;
    _graceTimer?.cancel();
    _graceTimer = null;

    if (_grantFuture != null) {
      await _grantFuture;
    }

    if (_settled) return;
    _settled = true;

    final RewardSettlementResult result = RewardSettlementResult(
      earned: _rewardEarned && _rewardPersisted && _grantError == null,
      failedToShow: _failedToShow && !_rewardEarned,
      error: _grantError,
    );

    onBeforeSettle?.call(result);

    if (!_completer.isCompleted) {
      _completer.complete(result);
    }
  }

  void dispose() {
    _graceTimer?.cancel();
    _graceTimer = null;
  }
}
