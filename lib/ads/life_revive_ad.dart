import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import 'ad_config.dart';

class LifeReviveOutcome {
  const LifeReviveOutcome({
    required this.revived,
    required this.message,
  });

  final bool revived;
  final String message;
}

/// Manages the rewarded ad placement for restoring 1 heart on Game Over.
/// Enforces at most 1 successful revive per game run.
class LifeReviveAd extends ChangeNotifier {
  LifeReviveAd(this._coordinator);

  static const int maxRevivesPerRun = 1;

  final AdsCoordinator _coordinator;

  RewardedAd? _ad;
  bool _enabled = false;
  bool _loading = false;
  bool _showing = false;
  bool _disposed = false;
  int _revivesUsedThisRun = 0;
  String? _statusMessage;

  bool get isReady => _ad != null && !_showing && canReviveThisRun;
  bool get isLoading => _loading;
  bool get isShowing => _showing;
  bool get hasRevivedThisRun => _revivesUsedThisRun >= maxRevivesPerRun;
  bool get canReviveThisRun => _revivesUsedThisRun < maxRevivesPerRun;
  int get revivesUsedThisRun => _revivesUsedThisRun;
  bool get isUnavailable =>
      !_loading && _ad == null && !_showing && (!_enabled || _statusMessage != null);
  String? get statusMessage => _statusMessage;

  String get _adUnitId => AdConfig.reviveRewardedAdUnitId;

  void _safeNotify() {
    if (!_disposed) {
      notifyListeners();
    }
  }

  /// Resets the per-run revive cap when starting a fresh run.
  void resetRunLimit() {
    if (_revivesUsedThisRun == 0 && _statusMessage == null) return;
    _revivesUsedThisRun = 0;
    _statusMessage = null;
    _safeNotify();
    if (_enabled && _coordinator.canRequestAds && _ad == null) {
      load();
    }
  }

  /// Marks a successful revive in unit tests or runtime state.
  @visibleForTesting
  void markReviveUsedForTesting() {
    if (_revivesUsedThisRun < maxRevivesPerRun) {
      _revivesUsedThisRun += 1;
      _safeNotify();
    }
  }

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
        'LifeReviveAd: ADMOB_REVIVE_REWARDED_ID is missing in release mode.',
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
            _safeNotify();
          },
          onAdFailedToLoad: (LoadAdError error) {
            _loading = false;
            _ad = null;
            debugPrint('LifeReviveAd load failed: $error');
            _safeNotify();
          },
        ),
      );
    } catch (e) {
      _loading = false;
      _ad = null;
      debugPrint('LifeReviveAd load exception: $e');
      _safeNotify();
    }
  }

  /// Shows the revive rewarded ad and returns whether the player earned the revive
  /// after the ad closes. Gameplay must remain paused while this future resolves.
  Future<LifeReviveOutcome> showForRevive() async {
    if (_disposed) {
      return const LifeReviveOutcome(
        revived: false,
        message: 'Ad Unavailable',
      );
    }

    if (!canReviveThisRun) {
      _statusMessage = 'Revive Already Used This Run.';
      _safeNotify();
      return LifeReviveOutcome(
        revived: false,
        message: _statusMessage!,
      );
    }

    if (_showing) {
      return const LifeReviveOutcome(
        revived: false,
        message: 'Loading Ad',
      );
    }

    final RewardedAd? ad = _ad;
    if (ad == null) {
      if (_enabled && _coordinator.canRequestAds) {
        load();
      }
      _statusMessage = 'Revive Ad Unavailable Right Now. Try Play Again.';
      _safeNotify();
      return LifeReviveOutcome(
        revived: false,
        message: _statusMessage!,
      );
    }

    if (!_coordinator.tryAcquireFullScreenAd()) {
      return const LifeReviveOutcome(
        revived: false,
        message: 'Ad Unavailable',
      );
    }

    _ad = null;
    _showing = true;
    _statusMessage = null;
    _safeNotify();

    final Completer<LifeReviveOutcome> completer = Completer<LifeReviveOutcome>();
    bool earned = false;
    bool finished = false;

    void finish({required bool failedToShow}) {
      if (finished) return;
      finished = true;

      ad.dispose();
      _showing = false;
      _coordinator.releaseFullScreenAd();

      if (earned && canReviveThisRun) {
        _revivesUsedThisRun += 1;
        _coordinator.markRewardedAdCompleted();
        _statusMessage = null;
      } else if (failedToShow) {
        _statusMessage = 'Ad Unavailable';
      } else {
        _statusMessage = 'Watch Full Ad To Revive.';
      }

      _safeNotify();

      if (!completer.isCompleted) {
        completer.complete(
          LifeReviveOutcome(
            revived: earned && _revivesUsedThisRun <= maxRevivesPerRun,
            message: earned
                ? 'One Heart Restored!'
                : (_statusMessage ?? 'Ad Unavailable'),
          ),
        );
      }

      if (!_disposed) {
        load();
      }
    }

    ad.fullScreenContentCallback = FullScreenContentCallback<RewardedAd>(
      onAdShowedFullScreenContent: (RewardedAd _) {
        debugPrint('LifeReviveAd showed.');
      },
      onAdDismissedFullScreenContent: (RewardedAd _) {
        finish(failedToShow: false);
      },
      onAdFailedToShowFullScreenContent: (RewardedAd _, AdError error) {
        debugPrint('LifeReviveAd show failed: $error');
        finish(failedToShow: true);
      },
    );

    try {
      await ad.show(
        onUserEarnedReward: (AdWithoutView _, RewardItem _) {
          if (!earned) {
            earned = true;
          }
        },
      );
    } catch (e) {
      debugPrint('LifeReviveAd show exception: $e');
      finish(failedToShow: true);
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
