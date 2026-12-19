import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import 'ad_config.dart';

/// Manages the strictly NON-REWARDED interstitial ad displayed at eligible
/// level transitions (every N completed levels + time cooldown).
///
/// Never attach player rewards to this class — Google AdMob policy prohibits
/// incentivized interstitials. Use [DiamondRewardedAds] (`levelUpBonusAd`) for
/// optional rewarded bonus ads after completing a level.
class LevelUpInterstitial extends ChangeNotifier {
  LevelUpInterstitial(
    this._coordinator, {
    int levelFrequency = AdConfig.defaultInterstitialLevelInterval,
    Duration minCooldown = AdConfig.minInterstitialCooldown,
  })  : _levelFrequency = levelFrequency < 1 ? 1 : levelFrequency,
        _minCooldown = minCooldown;

  final AdsCoordinator _coordinator;
  final Duration _minCooldown;

  int _levelFrequency;
  InterstitialAd? _ad;
  bool _enabled = false;
  bool _loading = false;
  bool _showing = false;
  bool _disposed = false;
  DateTime? _lastShownAt;

  int _completedLevelsSinceLastAd = 0;
  final Set<int> _handledCompletedLevels = <int>{};

  int get levelFrequency => _levelFrequency;
  set levelFrequency(int value) {
    _levelFrequency = value < 1 ? 1 : value;
    _safeNotify();
  }

  bool get isReady => _ad != null && !_showing;
  bool get isLoading => _loading;
  bool get isShowing => _showing;
  int get completedLevelsSinceLastAd => _completedLevelsSinceLastAd;

  bool get isOnTimeCooldown {
    final DateTime? last = _lastShownAt;
    if (last == null) return false;
    return DateTime.now().difference(last) < _minCooldown;
  }

  String get _adUnitId => AdConfig.levelInterstitialAdUnitId;

  void _safeNotify() {
    if (!_disposed) {
      notifyListeners();
    }
  }

  void enableAndPreload() {
    if (_disposed) return;
    if (!AdConfig.isAndroidSupported) {
      _enabled = false;
      _safeNotify();
      return;
    }
    if (_adUnitId.isEmpty) {
      _enabled = false;
      debugPrint(
        'LevelUpInterstitial: ADMOB_LEVEL_INTERSTITIAL_ID is missing in release mode.',
      );
      _safeNotify();
      return;
    }
    _enabled = true;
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
      InterstitialAd.load(
        adUnitId: _adUnitId,
        request: const AdRequest(),
        adLoadCallback: InterstitialAdLoadCallback(
          onAdLoaded: (InterstitialAd ad) {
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
            debugPrint('LevelUpInterstitial load failed: $error');
            _safeNotify();
          },
        ),
      );
    } catch (e) {
      _loading = false;
      _ad = null;
      debugPrint('LevelUpInterstitial load exception: $e');
      _safeNotify();
    }
  }

  /// Evaluates whether [completedLevel] is eligible for a non-rewarded
  /// interstitial break. Guarantees each completed level is only counted once.
  bool registerCompletedLevelAndCheckEligibility(int completedLevel) {
    if (completedLevel <= 0) return false;
    if (_handledCompletedLevels.contains(completedLevel)) {
      return false;
    }
    _handledCompletedLevels.add(completedLevel);
    _completedLevelsSinceLastAd += 1;

    if (_completedLevelsSinceLastAd < _levelFrequency) {
      return false;
    }
    if (isOnTimeCooldown) {
      return false;
    }
    if (_coordinator.wasRewardedRecentlyShown()) {
      return false;
    }
    return true;
  }

  /// Shows a preloaded non-rewarded interstitial at a natural break after
  /// level completion, only if [completedLevel] meets frequency, cooldown, and
  /// non-duplication rules. Always resolves cleanly so progression continues.
  Future<bool> maybeShowAfterLevelCompletion(int completedLevel) async {
    if (_disposed || _showing) return false;

    final bool eligible =
        registerCompletedLevelAndCheckEligibility(completedLevel);
    if (!eligible) {
      if (_enabled && _coordinator.canRequestAds && _ad == null) {
        load();
      }
      return false;
    }

    final InterstitialAd? ad = _ad;
    if (ad == null || !_coordinator.canRequestAds) {
      if (_enabled && _coordinator.canRequestAds) {
        load();
      }
      return false;
    }

    if (!_coordinator.tryAcquireFullScreenAd()) {
      return false;
    }

    _ad = null;
    _showing = true;
    _completedLevelsSinceLastAd = 0;
    _safeNotify();

    final Completer<bool> completer = Completer<bool>();
    bool didShow = false;
    bool finished = false;

    void finish() {
      if (finished) return;
      finished = true;

      ad.dispose();
      _showing = false;
      _coordinator.releaseFullScreenAd();
      _safeNotify();

      if (!completer.isCompleted) {
        completer.complete(didShow);
      }

      if (!_disposed) {
        load();
      }
    }

    ad.fullScreenContentCallback = FullScreenContentCallback<InterstitialAd>(
      onAdShowedFullScreenContent: (InterstitialAd _) {
        didShow = true;
        _lastShownAt = DateTime.now();
        debugPrint('[AdInterstitial:LevelUp] onAdShowed');
      },
      onAdDismissedFullScreenContent: (InterstitialAd _) {
        debugPrint('[AdInterstitial:LevelUp] onAdDismissed');
        finish();
      },
      onAdFailedToShowFullScreenContent: (InterstitialAd _, AdError error) {
        debugPrint('[AdInterstitial:LevelUp] onAdFailedToShow ($error)');
        finish();
      },
    );

    try {
      await ad.show();
    } catch (e) {
      debugPrint('[AdInterstitial:LevelUp] show exception: $e');
      finish();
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
