import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import 'ad_config.dart';
import 'level_up_interstitial.dart';
import 'life_revive_ad.dart';
import 'rewarded_ads.dart';

/// Central AdMob + Google UMP consent coordinator for Tap Flying Bird.
/// Manages initialization once, consent checks, privacy options,
/// single-fullscreen-ad mutual exclusion, and all three ad placements.
class AdsManager extends ChangeNotifier implements AdsCoordinator {
  AdsManager({
    int interstitialLevelInterval = AdConfig.defaultInterstitialLevelInterval,
  }) {
    diamondRewardedAds = DiamondRewardedAds(this);
    lifeReviveAd = LifeReviveAd(this);
    levelUpInterstitial = LevelUpInterstitial(
      this,
      levelFrequency: interstitialLevelInterval,
    );
  }

  static final AdsManager instance = AdsManager();

  late final DiamondRewardedAds diamondRewardedAds;
  late final LifeReviveAd lifeReviveAd;
  late final LevelUpInterstitial levelUpInterstitial;

  bool _initializeCalled = false;
  bool _sdkInitialized = false;
  bool _canRequestAds = false;
  bool _privacyOptionsRequired = false;
  bool _fullScreenAdShowing = false;
  bool _disposed = false;
  DateTime? _lastRewardedCompletedAt;
  void Function(bool adShowing)? _audioPauseHook;

  bool get isInitialized => _sdkInitialized;
  @override
  bool get canRequestAds => _canRequestAds;
  bool get privacyOptionsRequired => _privacyOptionsRequired;
  @override
  bool get isFullScreenAdShowing => _fullScreenAdShowing;

  void setAudioPauseHook(void Function(bool adShowing)? hook) {
    _audioPauseHook = hook;
  }

  void _safeNotify() {
    if (!_disposed) {
      notifyListeners();
    }
  }

  /// Requests consent info, shows UMP consent form when required, checks
  /// `canRequestAds()`, initializes Google Mobile Ads once, and preloads ads.
  Future<void> initialize() async {
    if (_disposed || _initializeCalled) return;
    _initializeCalled = true;

    if (!AdConfig.isAndroidSupported) {
      _canRequestAds = false;
      diamondRewardedAds.enableAndPreload();
      lifeReviveAd.enableAndPreload();
      levelUpInterstitial.enableAndPreload();
      _safeNotify();
      return;
    }

    try {
      final Completer<void> consentDone = Completer<void>();
      ConsentInformation.instance.requestConsentInfoUpdate(
        ConsentRequestParameters(),
        () {
          try {
            ConsentForm.loadAndShowConsentFormIfRequired((FormError? formError) {
              if (formError != null) {
                debugPrint('UMP consent form: ${formError.message}');
              }
              if (!consentDone.isCompleted) {
                consentDone.complete();
              }
            });
          } catch (e) {
            debugPrint('UMP consent form load failed: $e');
            if (!consentDone.isCompleted) {
              consentDone.complete();
            }
          }
        },
        (FormError error) {
          debugPrint('UMP consent update failed: ${error.message}');
          if (!consentDone.isCompleted) {
            consentDone.complete();
          }
        },
      );
      await consentDone.future.timeout(
        const Duration(seconds: 10),
        onTimeout: () {
          debugPrint('UMP consent request timed out; continuing safely.');
        },
      );
    } catch (e) {
      debugPrint('UMP consent setup skipped/unavailable: $e');
    }

    if (_disposed) return;
    await _refreshConsentAndLoadAds();
  }

  Future<void> _refreshConsentAndLoadAds() async {
    if (_disposed) return;
    try {
      _privacyOptionsRequired =
          await ConsentInformation.instance
                  .getPrivacyOptionsRequirementStatus()
                  .timeout(const Duration(seconds: 5)) ==
              PrivacyOptionsRequirementStatus.required;
      _canRequestAds = await ConsentInformation.instance
          .canRequestAds()
          .timeout(const Duration(seconds: 5));
    } catch (e) {
      debugPrint('Consent status check failed: $e');
      _privacyOptionsRequired = false;
      _canRequestAds = false;
    }

    if (_disposed) return;

    if (!_canRequestAds) {
      diamondRewardedAds.disableAndClear();
      lifeReviveAd.disableAndClear();
      levelUpInterstitial.disableAndClear();
      _safeNotify();
      return;
    }

    try {
      if (!_sdkInitialized) {
        await MobileAds.instance
            .initialize()
            .timeout(const Duration(seconds: 10));
        _sdkInitialized = true;
      }
    } catch (e) {
      debugPrint('MobileAds.instance.initialize failed: $e');
      _canRequestAds = false;
      _safeNotify();
      return;
    }

    if (_disposed) return;
    if (kDebugMode) {
      debugPrint(
        'AdsManager ready (DEBUG TEST MODE) — '
        'Diamond: ${AdConfig.diamondRewardedAdUnitId}, '
        'Revive: ${AdConfig.reviveRewardedAdUnitId}, '
        'LevelUp: ${AdConfig.levelInterstitialAdUnitId}',
      );
    }
    diamondRewardedAds.enableAndPreload();
    lifeReviveAd.enableAndPreload();
    levelUpInterstitial.enableAndPreload();
    _safeNotify();
  }

  /// Opens the UMP privacy options form from Settings when required.
  Future<void> showPrivacyOptions() async {
    if (_disposed || !AdConfig.isAndroidSupported) return;
    try {
      await ConsentForm.showPrivacyOptionsForm((FormError? error) {
        if (error != null) {
          debugPrint('Privacy options error: ${error.message}');
        }
        diamondRewardedAds.disableAndClear();
        lifeReviveAd.disableAndClear();
        levelUpInterstitial.disableAndClear();
        unawaited(_refreshConsentAndLoadAds());
      });
    } catch (e) {
      debugPrint('showPrivacyOptions failed: $e');
    }
  }

  @override
  bool tryAcquireFullScreenAd() {
    if (_fullScreenAdShowing || _disposed) return false;
    _fullScreenAdShowing = true;
    _audioPauseHook?.call(true);
    _safeNotify();
    return true;
  }

  @override
  void releaseFullScreenAd() {
    if (!_fullScreenAdShowing) return;
    _fullScreenAdShowing = false;
    _audioPauseHook?.call(false);
    _safeNotify();
  }

  @override
  void markRewardedAdCompleted() {
    _lastRewardedCompletedAt = DateTime.now();
  }

  @override
  bool wasRewardedRecentlyShown([Duration? window]) {
    final DateTime? at = _lastRewardedCompletedAt;
    if (at == null) return false;
    final Duration limit = window ?? AdConfig.postRewardedInterstitialCooldown;
    return DateTime.now().difference(at) < limit;
  }

  @override
  void dispose() {
    _disposed = true;
    diamondRewardedAds.dispose();
    lifeReviveAd.dispose();
    levelUpInterstitial.dispose();
    super.dispose();
  }
}
