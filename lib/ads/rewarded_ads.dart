import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import 'ad_config.dart';

class DiamondAdOutcome {
  const DiamondAdOutcome({
    required this.earned,
    required this.message,
  });

  final bool earned;
  final String message;
}

/// Manages the rewarded ad placement for earning 1 Diamond in the Store.
class DiamondRewardedAds extends ChangeNotifier {
  DiamondRewardedAds(this._coordinator);

  final AdsCoordinator _coordinator;

  RewardedAd? _ad;
  bool _enabled = false;
  bool _loading = false;
  bool _showing = false;
  bool _processingReward = false;
  bool _disposed = false;
  String? _statusMessage;

  bool get isReady => _ad != null && !_showing && !_processingReward;
  bool get isLoading => _loading;
  bool get isShowing => _showing || _processingReward;
  bool get isUnavailable =>
      !_loading && _ad == null && !isShowing && (!_enabled || _statusMessage != null);
  String? get statusMessage => _statusMessage;

  String get _adUnitId => AdConfig.diamondRewardedAdUnitId;

  void _safeNotify() {
    if (!_disposed) {
      notifyListeners();
    }
  }

  /// Enables and preloads the diamond rewarded placement once SDK + UMP consent are ready.
  void enableAndPreload() {
    if (_disposed) return;
    if (!AdConfig.isAndroidSupported) {
      _enabled = false;
      _statusMessage = 'Ad Unavailable';
      _safeNotify();
      return;
    }
    if (_adUnitId.isEmpty) {
      _enabled = false;
      _statusMessage = 'Ad Unavailable';
      debugPrint(
        'DiamondRewardedAds: ADMOB_DIAMOND_REWARDED_ID is missing in release mode.',
      );
      _safeNotify();
      return;
    }
    _enabled = true;
    _statusMessage = null;
    load();
  }

  void disableAndClear() {
    _enabled = false;
    _loading = false;
    _ad?.dispose();
    _ad = null;
    _safeNotify();
  }

  /// Preloads a rewarded ad if eligible and not already loading/loaded.
  void load() {
    if (_disposed ||
        !_enabled ||
        !_coordinator.canRequestAds ||
        _loading ||
        _showing ||
        _ad != null ||
        _adUnitId.isEmpty) {
      return;
    }

    _loading = true;
    _statusMessage = null;
    _safeNotify();

    try {
      RewardedAd.load(
        adUnitId: _adUnitId,
        request: const AdRequest(),
        rewardedAdLoadCallback: RewardedAdLoadCallback(
          onAdLoaded: (RewardedAd ad) {
            _loading = false;
            if (_disposed) {
              ad.dispose();
              return;
            }
            _ad = ad;
            _statusMessage = null;
            _safeNotify();
          },
          onAdFailedToLoad: (LoadAdError error) {
            _loading = false;
            _ad = null;
            _statusMessage = 'Ad Unavailable';
            debugPrint('DiamondRewardedAds load failed: $error');
            _safeNotify();
          },
        ),
      );
    } catch (e) {
      _loading = false;
      _ad = null;
      _statusMessage = 'Ad Unavailable';
      debugPrint('DiamondRewardedAds load exception: $e');
      _safeNotify();
    }
  }

  /// Voluntarily shows a preloaded rewarded ad and invokes [onGrantDiamond]
  /// strictly when `onUserEarnedReward` fires (at most once per ad).
  Future<DiamondAdOutcome> showForDiamondReward({
    required FutureOr<void> Function() onGrantDiamond,
  }) async {
    if (_disposed) {
      return const DiamondAdOutcome(
        earned: false,
        message: 'Ad Unavailable',
      );
    }

    if (_showing || _processingReward) {
      return const DiamondAdOutcome(
        earned: false,
        message: 'Loading Ad',
      );
    }

    final RewardedAd? ad = _ad;
    if (ad == null) {
      if (_enabled && _coordinator.canRequestAds) {
        load();
      }
      return const DiamondAdOutcome(
        earned: false,
        message: 'Ad Unavailable',
      );
    }

    if (!_coordinator.tryAcquireFullScreenAd()) {
      return const DiamondAdOutcome(
        earned: false,
        message: 'Ad Unavailable',
      );
    }

    _ad = null;
    _showing = true;
    _statusMessage = null;
    _safeNotify();

    final Completer<DiamondAdOutcome> completer = Completer<DiamondAdOutcome>();
    bool rewardGranted = false;
    bool callbackFinished = false;
    Future<void>? grantFuture;

    Future<void> finish({required bool failedToShow}) async {
      if (callbackFinished) return;
      callbackFinished = true;

      ad.dispose();
      _showing = false;
      _coordinator.releaseFullScreenAd();

      if (grantFuture != null) {
        try {
          await grantFuture;
        } catch (e) {
          debugPrint('DiamondRewardedAds reward persistence failed: $e');
          rewardGranted = false;
        }
      }

      if (rewardGranted) {
        _coordinator.markRewardedAdCompleted();
        _statusMessage = 'Diamond Earned';
      } else if (failedToShow) {
        _statusMessage = 'Ad Unavailable';
      } else {
        _statusMessage = 'Watch Full Ad To Earn 1 Diamond.';
      }

      _safeNotify();

      if (!completer.isCompleted) {
        completer.complete(
          DiamondAdOutcome(
            earned: rewardGranted,
            message: _statusMessage ?? 'Ad Unavailable',
          ),
        );
      }

      if (!_disposed) {
        load();
      }
    }

    ad.fullScreenContentCallback = FullScreenContentCallback<RewardedAd>(
      onAdShowedFullScreenContent: (RewardedAd _) {
        debugPrint('DiamondRewardedAds showed.');
      },
      onAdDismissedFullScreenContent: (RewardedAd _) {
        unawaited(finish(failedToShow: false));
      },
      onAdFailedToShowFullScreenContent: (RewardedAd _, AdError error) {
        debugPrint('DiamondRewardedAds show failed: $error');
        unawaited(finish(failedToShow: true));
      },
    );

    try {
      await ad.show(
        onUserEarnedReward: (AdWithoutView _, RewardItem _) {
          if (rewardGranted) return;
          rewardGranted = true;
          _processingReward = true;
          _safeNotify();
          grantFuture = Future<void>.sync(() async {
            try {
              await onGrantDiamond();
            } finally {
              _processingReward = false;
              _safeNotify();
            }
          });
        },
      );
    } catch (e) {
      debugPrint('DiamondRewardedAds show exception: $e');
      await finish(failedToShow: true);
    }

    return completer.future;
  }

  @override
  void dispose() {
    _disposed = true;
    _ad?.dispose();
    _ad = null;
    super.dispose();
  }
}
