import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

class LevelUpInterstitial {
  static const String _testId =
      'ca-app-pub-3940256099942544/1033173712';

  static const String _liveId =
      String.fromEnvironment('ca-app-pub-9835196661871352/9204158202');

  InterstitialAd? _ad;
  bool _loading = false;
  bool _showing = false;
  bool _disposed = false;
  bool _enabled = false;

  String get _adUnitId => kReleaseMode ? _liveId : _testId;

  Future<void> initialize() async {
    if (kIsWeb ||
        defaultTargetPlatform != TargetPlatform.android ||
        _disposed ||
        _adUnitId.isEmpty) {
      return;
    }

    // Complete your UMP consent flow before calling this.
    if (!await ConsentInformation.instance.canRequestAds()) {
      return;
    }

    await MobileAds.instance.initialize();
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

    InterstitialAd.load(
      adUnitId: _adUnitId,
      request: const AdRequest(),
      adLoadCallback: InterstitialAdLoadCallback(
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
          debugPrint('Interstitial load failed: $error');
        },
      ),
    );
  }

  Future<void> showAtLevelUp() async {
    if (_disposed || _showing) return;

    final ad = _ad;

    if (ad == null) {
      load();
      return;
    }

    _ad = null;
    _showing = true;

    final completed = Completer<void>();

    void finish() {
      if (completed.isCompleted) return;

      ad.dispose();
      _showing = false;
      completed.complete();
      load();
    }

    ad.fullScreenContentCallback =
        FullScreenContentCallback<InterstitialAd>(
      onAdDismissedFullScreenContent: (_) => finish(),
      onAdFailedToShowFullScreenContent: (_, error) {
        debugPrint('Interstitial show failed: $error');
        finish();
      },
    );

    try {
      await ad.show();
    } catch (error) {
      debugPrint('Interstitial error: $error');
      finish();
    }

    await completed.future;
  }

  void dispose() {
    _disposed = true;
    _ad?.dispose();
    _ad = null;
  }
}