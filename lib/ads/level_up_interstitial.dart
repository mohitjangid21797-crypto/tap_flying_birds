import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import 'ad_config.dart';

/// Manages the dedicated interstitial ad displayed at eligible level
/// transitions (initially every 3 completed levels).
class LevelUpInterstitial extends ChangeNotifier {
  LevelUpInterstitial(
    this._coordinator, {
    int levelFrequency = AdConfig.defaultInterstitialLevelInterval,
  }) : _levelFrequency = levelFrequency < 1 ? 1 : levelFrequency;

  final AdsCoordinator _coordinator;

  int _levelFrequency;
  InterstitialAd? _ad;
  bool _enabled = false;
  bool _loading = false;
  bool _showing = false;
  bool _disposed = false;

  int _completedLevelsSinceLastAd = 0;
  final Set<int> _handledCompletedLevels = <int>{};

  int get levelFrequency => _levelFrequency;
  set levelFrequency(int value) {
    _levelFrequency = value < 1 ? 1 : value;
    notifyListeners();
  }

  bool get isReady => _ad != null && !_showing;
  bool get isLoading => _loading;
  bool get isShowing => _showing;
  int get completedLevelsSinceLastAd => _completedLevelsSinceLastAd;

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

  /// Evaluates whether [completedLevel] is eligible for an interstitial break.
  /// Guarantees each completed level is only counted once.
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
    if (_coordinator.wasRewardedRecentlyShown()) {
      return false;
    }
    return true;
  }

  /// Shows a preloaded interstitial at a natural break after level completion,
  /// only if [completedLevel] meets the frequency & non-duplication rules.
  /// Always resolves cleanly so progression continues even if unavailable.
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
      },
      onAdDismissedFullScreenContent: (InterstitialAd _) => finish(),
      onAdFailedToShowFullScreenContent: (InterstitialAd _, AdError error) {
        debugPrint('LevelUpInterstitial show failed: $error');
        finish();
      },
    );

    try {
      await ad.show();
    } catch (e) {
      debugPrint('LevelUpInterstitial show exception: $e');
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
