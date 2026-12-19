import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import 'ad_config.dart';
import 'rewarded_ad_settlement.dart';
import 'rewarded_ads.dart';

class LifeReviveOutcome {
  const LifeReviveOutcome({
    required this.revived,
    required this.message,
  });

  final bool revived;
  final String message;
}

/// Manages the rewarded ad placement for restoring 1 heart on Game Over.
///
/// Key guarantees:
/// 1. Executes [onReviveEarned] (or the game-level default handler) directly
///    inside [RewardedAdSettlement], NEVER gated on a button widget's `mounted`.
/// 2. Increments [_revivesUsedThisRun] and calls `notifyListeners()` ONLY AFTER
///    the revive callback succeeds and the result is ready to resolve.
/// 3. Accepts late `onUserEarnedReward` callbacks arriving within the 500ms
///    grace window after `onAdDismissedFullScreenContent`.
/// 4. Enforces at most 1 successful revive per game run (reset on new run).
class LifeReviveAd extends ChangeNotifier {
  LifeReviveAd(
    this._coordinator, {
    this.graceWindow = AdConfig.rewardSettlementGraceWindow,
    this.onEvent,
    RewardedAdLoadFn? adLoader,
  }) : _adLoader = adLoader;

  static const int maxRevivesPerRun = 1;

  final AdsCoordinator _coordinator;
  final Duration graceWindow;
  final void Function(RewardedAdEvent event, [String? detail])? onEvent;
  final RewardedAdLoadFn? _adLoader;

  RewardedAdHandle? _ad;
  FutureOr<void> Function()? _defaultReviveHandler;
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

  /// Registers a direct game-level revive callback from FlappyGameScreen so
  /// rebuilding/unmounting [RewardedAdButton] mid-ad never drops a valid revive.
  void setDefaultReviveHandler(FutureOr<void> Function()? handler) {
    _defaultReviveHandler = handler;
  }

  /// Injects a fake ad handle in unit tests and enables the placement.
  @visibleForTesting
  void setPreloadedAdForTesting(RewardedAdHandle handle) {
    _ad?.dispose();
    _ad = handle;
    _enabled = true;
    _loading = false;
    _statusMessage = null;
    _safeNotify();
  }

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

  /// Marks a successful revive in unit tests.
  @visibleForTesting
  void markReviveUsedForTesting() {
    if (_revivesUsedThisRun < maxRevivesPerRun) {
      _revivesUsedThisRun += 1;
      _safeNotify();
    }
  }

  void enableAndPreload() {
    if (_disposed) return;
    if (_adLoader == null && !AdConfig.isAndroidSupported) {
      _enabled = false;
      _statusMessage = 'Ad Unavailable';
      _safeNotify();
      return;
    }
    if (_adLoader == null && _adUnitId.isEmpty) {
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
        (_adLoader == null && _adUnitId.isEmpty)) {
      return;
    }

    _loading = true;
    _safeNotify();

    final RewardedAdLoadFn? customLoader = _adLoader;
    if (customLoader != null) {
      unawaited(
        customLoader(_adUnitId).then(
          (RewardedAdHandle? handle) {
            _loading = false;
            if (_disposed) {
              handle?.dispose();
              return;
            }
            _ad = handle;
            _safeNotify();
          },
          onError: (Object error) {
            _loading = false;
            _ad = null;
            debugPrint('LifeReviveAd loader error: $error');
            _safeNotify();
          },
        ),
      );
      return;
    }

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
            _ad = GoogleRewardedAdHandle(ad);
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

  /// Shows the revive rewarded ad, awaits settlement (including the late-callback
  /// grace window), executes the revive handler FIRST, and only increments
  /// [_revivesUsedThisRun] + notifies listeners AFTER the revive succeeds.
  Future<LifeReviveOutcome> showForRevive({
    FutureOr<void> Function()? onReviveEarned,
  }) async {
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

    final RewardedAdHandle? ad = _ad;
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

    final FutureOr<void> Function() effectiveRevive =
        onReviveEarned ??
            () async {
              await _defaultReviveHandler?.call();
            };

    final RewardedAdSettlement settlement = RewardedAdSettlement(
      placementTag: 'Revive',
      graceWindow: graceWindow,
      onEvent: onEvent,
      onGrantReward: () async {
        if (!canReviveThisRun) return;
        await effectiveRevive();
      },
    );

    try {
      await ad.show(
        onShowed: settlement.handleAdShowed,
        onUserEarnedReward: settlement.handleUserEarnedReward,
        onDismissed: settlement.handleAdDismissed,
        onFailedToShow: settlement.handleAdFailedToShow,
      );
    } catch (e) {
      settlement.handleAdFailedToShow(e.toString());
    }

    // Wait for full settlement (including late reward grace window AND execution
    // of effectiveRevive) BEFORE touching _revivesUsedThisRun or notifying UI.
    final RewardSettlementResult result = await settlement.future;
    settlement.dispose();
    ad.dispose();

    _showing = false;
    _coordinator.releaseFullScreenAd();

    late final LifeReviveOutcome outcome;
    if (result.earned && canReviveThisRun) {
      _revivesUsedThisRun += 1;
      _coordinator.markRewardedAdCompleted();
      _statusMessage = null;
      outcome = const LifeReviveOutcome(
        revived: true,
        message: 'One Heart Restored!',
      );
    } else if (result.failedToShow) {
      _statusMessage = 'Ad Unavailable';
      outcome = const LifeReviveOutcome(
        revived: false,
        message: 'Ad Unavailable',
      );
    } else {
      _statusMessage = 'Watch Full Ad To Revive.';
      outcome = const LifeReviveOutcome(
        revived: false,
        message: 'Watch Full Ad To Revive.',
      );
    }

    _safeNotify();

    if (!_disposed) {
      load();
    }

    return outcome;
  }

  @override
  void dispose() {
    _disposed = true;
    _ad?.dispose();
    _ad = null;
    super.dispose();
  }
}
