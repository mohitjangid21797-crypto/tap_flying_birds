import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import 'ad_config.dart';

/// Standard lifecycle events emitted during rewarded ad presentation and settlement.
enum RewardedAdEvent {
  showCalled,
  onAdShowed,
  onUserEarnedReward,
  onAdDismissed,
  onRewardGranted,
  onRewardPersisted,
  onAdFailedToShow,
  graceWindowExpired,
  lateRewardAfterSettle,
  showSafetyTimeout,
}

/// Minimal abstraction over [RewardedAd] so unit tests can simulate exact
/// Android callback ordering without platform channels.
abstract interface class RewardedAdHandle {
  Future<void> show({
    required void Function() onShowed,
    required void Function({String? rewardType, num? rewardAmount})
        onUserEarnedReward,
    required void Function() onDismissed,
    required void Function({int? code, String? message}) onFailedToShow,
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
    required void Function({String? rewardType, num? rewardAmount})
        onUserEarnedReward,
    required void Function() onDismissed,
    required void Function({int? code, String? message}) onFailedToShow,
  }) async {
    if (_disposed) {
      onFailedToShow(message: 'ad_disposed');
      return;
    }

    _ad.fullScreenContentCallback = FullScreenContentCallback<RewardedAd>(
      onAdShowedFullScreenContent: (RewardedAd _) => onShowed(),
      onAdDismissedFullScreenContent: (RewardedAd _) => onDismissed(),
      onAdFailedToShowFullScreenContent: (RewardedAd _, AdError error) {
        onFailedToShow(code: error.code, message: error.message);
      },
    );

    await _ad.show(
      onUserEarnedReward: (AdWithoutView _, RewardItem reward) {
        onUserEarnedReward(
          rewardType: reward.type,
          rewardAmount: reward.amount,
        );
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
    this.timedOut = false,
    this.rewardType,
    this.rewardAmount,
    this.errorCode,
    this.errorMessage,
    this.error,
  });

  final bool earned;
  final bool failedToShow;
  final bool timedOut;