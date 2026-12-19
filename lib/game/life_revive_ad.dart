import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

class LifeReviveAd {
  static const _testId =
      'ca-app-pub-3940256099942544/5224354917';

  static const _liveId =
      String.fromEnvironment('ca-app-pub-9835196661871352/5686072258');

  String get _adUnitId => kReleaseMode ? _liveId : _testId;

  RewardedAd? _ad;

  bool _loading = false;
  bool _showing = false;
  bool _disposed = false;
  bool _enabled = false;

  bool get isReady => _ad != null && !_showing;

  Future<void> initialize() async {
    if (kIsWeb ||
        defaultTargetPlatform != TargetPlatform.android ||
        _disposed ||
        _adUnitId.isEmpty) {
      return;
    }

    // Run after your existing consent flow.
    if (!await ConsentInformation.instance.canRequestAds()) {
      return;
    }

    await MobileAds.instance.initialize();

    if (_disposed) return;

    _enabled = true;
    load();
  }

  void load() {
    if (!_enabled ||
        _disposed ||
        _loading ||
        _showing ||
        _ad != null) {
      return;
    }

    _loading = true;

    RewardedAd.load(
      adUnitId: _adUnitId,
      request: const AdRequest(),
      rewardedAdLoadCallback: RewardedAdLoadCallback(
        onAdLoaded: (ad) {
          _loading = false;

          if (_disposed) {
            ad.dispose();
            return;
          }

          _ad = ad;
        },
        onAdFailedToLoad: (error) {
          _loading = false;
          _ad = null;
          debugPrint('Revive ad failed: $error');
        },
      ),
    );
  }

  Future<bool> show() async {
    if (_disposed || _showing) return false;

    final ad = _ad;

    if (ad == null) {
      load();
      return false;
    }

    _ad = null;
    _showing = true;

    bool earned = false;
    final completed = Completer<bool>();

    void finish() {
      if (completed.isCompleted) return;

      ad.dispose();
      _showing = false;
      completed.complete(earned);
      load();
    }

    ad.fullScreenContentCallback =
        FullScreenContentCallback<RewardedAd>(
      onAdDismissedFullScreenContent: (_) => finish(),
      onAdFailedToShowFullScreenContent: (_, error) {
        debugPrint('Revive ad show failed: $error');
        finish();
      },
    );

    try {
      await ad.show(
        onUserEarnedReward: (_, reward) {
          earned = true;
        },
      );
    } catch (error) {
      debugPrint('Revive ad error: $error');
      finish();
    }

    return completed.future;
  }

  void dispose() {
    _disposed = true;
    _ad?.dispose();
    _ad = null;
  }
}