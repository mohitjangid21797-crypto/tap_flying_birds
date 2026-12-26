import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import 'ad_config.dart';
import 'rewarded_ad_settlement.dart';

class DiamondAdOutcome {
  const DiamondAdOutcome({
    required this.earned,
    required this.diamondsAwarded,
    required this.message,
  });

  final bool earned;
  final int diamondsAwarded;
  final String message;
}

typedef RewardedAdLoadFn = Future<RewardedAdHandle?> Function(String adUnitId);

/// Manages a rewarded ad placement for earning Diamonds (5 in Store, 2 for
/// optional Level-Up bonus).
///
/// Uses [RewardedAdSettlement] so rewards are never lost if
/// `onAdDismissedFullScreenContent` arrives slightly before `onUserEarnedReward`,
/// or if the triggering button widget unmounts mid-ad.
class DiamondRewardedAds extends ChangeNotifier {
  DiamondRewardedAds(
    this._coordinator, {
    this.placementTag = 'Diamond',
    this.rewardAmount = AdConfig.diamondAdRewardAmount,
    this.graceWindow = AdConfig.rewardSettlementGraceWindow,
    this.onEvent,
    RewardedAdLoadFn? adLoader,
  }) : _adLoader = adLoader;

  final AdsCoordinator _coordinator;
  final String placementTag;
  final int rewardAmount;
  final Duration graceWindow;
  final void Function(RewardedAdEvent event, [String? detail])? onEvent;
  final RewardedAdLoadFn? _adLoader;

  RewardedAdHandle? _ad;
  FutureOr<int> Function(int amount)? _defaultGrantHandler;
  bool _enabled = false;
  bool _loading = false;
  bool _showing = false;
  bool _disposed = false;
  int _showSeq = 0;
  String? _statusMessage;

  bool get isReady => _ad != null && !_showing;
  bool get isLoading => _loading;
  bool get isShowing => _showing;
  bool get isUnavailable =>
      !_loading && _ad == null && !isShowing && (!_enabled || _statusMessage != null);
  String? get statusMessage => _statusMessage;

  String get _adUnitId => AdConfig.diamondRewardedAdUnitId;

  String get _earnedMessage => rewardAmount == 1
      ? '+1 Diamond Earned'
      : '+$rewardAmount Diamonds Earned';

  /// Registers a direct game-level grant handler so rewards execute and persist
  /// even if the Store button widget rebuilds or unmounts while the ad closes.
  void setDefaultGrantHandler(FutureOr<int> Function(int amount)? handler) {
    _defaultGrantHandler = handler;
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

  /// Enables and preloads the rewarded placement once SDK + UMP consent are ready.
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
        'DiamondRewardedAds($placementTag): ADMOB_DIAMOND_REWARDED_ID is missing in release mode.',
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
        (_adLoader == null && _adUnitId.isEmpty)) {
      return;
    }

    _loading = true;
    _statusMessage = null;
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
            if (handle == null) {
              _ad = null;
              _statusMessage = 'Ad Unavailable';
            } else {
              _ad = handle;
              _statusMessage = null;
            }
            _safeNotify();
          },
          onError: (Object error) {
            _loading = false;
            _ad = null;
            _statusMessage = 'Ad Unavailable';
            debugPrint('DiamondRewardedAds($placementTag) loader error: $error');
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
            _statusMessage = null;
            _safeNotify();
          },
          onAdFailedToLoad: (LoadAdError error) {
            _loading = false;
            _ad = null;
            _statusMessage = 'Ad Unavailable';
            debugPrint('DiamondRewardedAds($placementTag) load failed: $error');
            _safeNotify();
          },
        ),
      );
    } catch (e) {
      _loading = false;
      _ad = null;
      _statusMessage = 'Ad Unavailable';
      debugPrint('DiamondRewardedAds($placementTag) load exception: $e');
      _safeNotify();
    }
  }

  /// Voluntarily shows a preloaded rewarded ad and invokes [onGrantDiamonds]
  /// (falling back to the registered game-level default handler) strictly when
  /// `onUserEarnedReward` fires — at most once per ad, never gated on widget
  /// `mounted` state.
  Future<DiamondAdOutcome> showForDiamondReward({
    FutureOr<void> Function(int amount)? onGrantDiamonds,
  }) async {
    if (_disposed) {
      return const DiamondAdOutcome(
        earned: false,
        diamondsAwarded: 0,
        message: 'Ad Unavailable',
      );
    }

    if (_showing) {
      return const DiamondAdOutcome(
        earned: false,
        diamondsAwarded: 0,
        message: 'Loading Ad',
      );
    }

    final RewardedAdHandle? ad = _ad;
    if (ad == null) {
      if (_enabled && _coordinator.canRequestAds) {
        load();
      }
      return const DiamondAdOutcome(
        earned: false,
        diamondsAwarded: 0,
        message: 'Ad Unavailable',
      );
    }

    if (!_coordinator.tryAcquireFullScreenAd()) {
      return const DiamondAdOutcome(
        earned: false,
        diamondsAwarded: 0,
        message: 'Ad Unavailable',
      );
    }

    _ad = null;
    _showing = true;
    _statusMessage = null;
    _safeNotify();

    final FutureOr<void> Function(int amount) effectiveGrant =
        onGrantDiamonds ??
            (int amount) async {
              await _defaultGrantHandler?.call(amount);
            };

    final RewardedAdSettlement settlement = RewardedAdSettlement(
      placementTag: placementTag,
      graceWindow: graceWindow,
      onEvent: onEvent,
      onGrantReward: () => effectiveGrant(rewardAmount),
    );

    final int transactionId = ++_showSeq;
    settlement.markShowCalled(
      'mode=${AdConfig.buildModeLabel} '
      'unit=${AdConfig.maskAdUnitId(_adUnitId)} '
      'tx=$transactionId',
    );

    if (ad is GoogleRewardedAdHandle) {
      ad.setDiagContext(
        transactionId: transactionId,
        runId: 0,
        prefix: '[${placementTag}Diag]',
      );
    }

    try {
      await ad.show(
        onShowed: settlement.handleAdShowed,
        onUserEarnedReward: settlement.handleUserEarnedReward,
        onDismissed: settlement.handleAdDismissed,
        onFailedToShow: settlement.handleAdFailedToShow,
      );
    } catch (e) {
      settlement.handleAdFailedToShow(message: e.toString());
    }

    final RewardSettlementResult result = await settlement.future;
    settlement.dispose();
    ad.dispose();

    _showing = false;
    _coordinator.releaseFullScreenAd();

    late final DiamondAdOutcome outcome;
    if (result.earned) {
      _coordinator.markRewardedAdCompleted();
      _statusMessage = _earnedMessage;
      outcome = DiamondAdOutcome(
        earned: true,
        diamondsAwarded: rewardAmount,
        message: _earnedMessage,
      );
    } else if (result.failedToShow) {
      _statusMessage = 'Ad Unavailable';
      outcome = const DiamondAdOutcome(
        earned: false,
        diamondsAwarded: 0,
        message: 'Ad Unavailable',
      );
    } else {
      final String msg = 'Watch Full Ad To Earn $rewardAmount Diamonds.';
      _statusMessage = msg;
      outcome = DiamondAdOutcome(
        earned: false,
        diamondsAwarded: 0,
        message: msg,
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
