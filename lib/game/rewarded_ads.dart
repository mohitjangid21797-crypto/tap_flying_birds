import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

class RewardedAds extends ChangeNotifier {
  static const _testUnitId =
      'ca-app-pub-9835196661871352/1200032334';

  static const _productionUnitId =
      String.fromEnvironment('ca-app-pub-9835196661871352/1200032334');

  RewardedAd? _ad;
  bool _started = false;
  bool _sdkReady = false;
  bool _loading = false;
  bool _showing = false;
  bool _disposed = false;
  bool _privacyOptionsRequired = false;
  String? _error;

  bool get ready => _ad != null && !_showing;
  bool get loading => _loading;
  bool get showing => _showing;
  bool get privacyOptionsRequired => _privacyOptionsRequired;
  String? get error => _error;

  String get _unitId =>
      kReleaseMode ? _productionUnitId : _testUnitId;

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  void initialize() {
    if (_started || _disposed) return;
    _started = true;

    if (kIsWeb ||
        defaultTargetPlatform != TargetPlatform.android) {
      _error = 'Rewarded ads are configured for Android only.';
      _notify();
      return;
    }

    if (_unitId.isEmpty) {
      _error = 'Set ADMOB_REWARDED_ID for the release build.';
      _notify();
      return;
    }

    ConsentInformation.instance.requestConsentInfoUpdate(
      ConsentRequestParameters(),
      () {
        ConsentForm.loadAndShowConsentFormIfRequired(
          (formError) {
            if (formError != null) {
              debugPrint('Consent form: ${formError.message}');
            }
            unawaited(_afterConsent());
          },
        );
      },
      (error) {
        debugPrint('Consent update: ${error.message}');
        unawaited(_afterConsent());
      },
    );
  }

  Future<void> _afterConsent() async {
    if (_disposed) return;

    try {
      _privacyOptionsRequired =
          await ConsentInformation.instance
                  .getPrivacyOptionsRequirementStatus() ==
              PrivacyOptionsRequirementStatus.required;

      if (!await ConsentInformation.instance.canRequestAds()) {
        _error = 'Ads are unavailable until consent requirements are met.';
        _notify();
        return;
      }

      await MobileAds.instance.initialize();

      if (_disposed) return;

      _sdkReady = true;
      _load();
    } catch (e) {
      _error = 'Could not initialize ads.';
      debugPrint('Ads initialization: $e');
      _notify();
    }
  }

  void retry() {
    if (_disposed) return;

    if (_sdkReady) {
      _load();
    } else if (_error != null) {
      _started = false;
      _error = null;
      initialize();
    }
  }

  void _load() {
    if (_disposed ||
        !_sdkReady ||
        _loading ||
        _showing ||
        _ad != null) {
      return;
    }

    _loading = true;
    _error = null;
    _notify();

    RewardedAd.load(
      adUnitId: _unitId,
      request: const AdRequest(),
      rewardedAdLoadCallback: RewardedAdLoadCallback(
        onAdLoaded: (ad) {
          _loading = false;

          if (_disposed) {
            ad.dispose();
            return;
          }

          _ad = ad;
          _notify();
        },
        onAdFailedToLoad: (error) {
          _loading = false;
          _error = 'Ad unavailable. Try again.';
          debugPrint('Rewarded ad load: $error');
          _notify();
        },
      ),
    );
  }

  Future<void> show({
    required FutureOr<void> Function(RewardItem) onReward,
  }) async {
    final ad = _ad;

    if (_disposed || ad == null || _showing) return;

    _ad = null;
    _showing = true;
    _notify();

    bool finished = false;
    bool rewarded = false;

    void finish() {
      if (finished) return;

      finished = true;
      ad.dispose();
      _showing = false;
      _notify();
      _load();
    }

    ad.fullScreenContentCallback =
        FullScreenContentCallback<RewardedAd>(
      onAdDismissedFullScreenContent: (_) => finish(),
      onAdFailedToShowFullScreenContent: (_, error) {
        _error = 'Ad could not be shown. Try again.';
        debugPrint('Rewarded ad show: $error');
        finish();
      },
    );

    try {
      await ad.show(
        onUserEarnedReward: (_, reward) {
          if (rewarded) return;

          rewarded = true;
          unawaited(_deliverReward(onReward, reward));
        },
      );
    } catch (e) {
      _error = 'Ad could not be shown. Try again.';
      debugPrint('Rewarded ad show: $e');
      finish();
    }
  }

  Future<void> _deliverReward(
    FutureOr<void> Function(RewardItem) callback,
    RewardItem reward,
  ) async {
    try {
      await callback(reward);
    } catch (e) {
      debugPrint('Saving the earned reward failed: $e');
    }
  }

  Future<void> showPrivacyOptions() async {
    await ConsentForm.showPrivacyOptionsForm((error) {
      if (error != null) {
        debugPrint('Privacy options: ${error.message}');
      }

      _ad?.dispose();
      _ad = null;
      _sdkReady = false;

      unawaited(_afterConsent());
    });
  }

  @override
  void dispose() {
    _disposed = true;
    _ad?.dispose();
    _ad = null;
    super.dispose();
  }
}