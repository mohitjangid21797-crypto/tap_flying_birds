import 'package:flutter/foundation.dart';

/// Shared AdMob configuration and full-screen coordination contract for
/// Tap Flying Bird.
class AdConfig {
  AdConfig._();

  /// Official Google Android test App ID (put in admob_ids.xml while testing).
  static const String testAppId = 'ca-app-pub-3940256099942544~3347511713';

  /// Official Google Android test Ad Unit IDs (debug & profile builds only).
  static const String testRewardedAdUnitId =
      'ca-app-pub-3940256099942544/5224354917';
  static const String testInterstitialAdUnitId =
      'ca-app-pub-3940256099942544/1033173712';

  static const String testDiamondRewardedAdUnitId = testRewardedAdUnitId;
  static const String testReviveRewardedAdUnitId = testRewardedAdUnitId;
  static const String testLevelInterstitialAdUnitId = testInterstitialAdUnitId;

  /// Production release Ad Unit IDs (can be overridden via --dart-define).
  static const String _prodDiamondRewardedId = String.fromEnvironment(
    'ADMOB_DIAMOND_REWARDED_ID',
    defaultValue: 'ca-app-pub-9835196661871352/1200032334',
  );
  static const String _prodReviveRewardedId = String.fromEnvironment(
    'ADMOB_REVIVE_REWARDED_ID',
    defaultValue: 'ca-app-pub-9835196661871352/9204158202',
  );
  static const String _prodLevelInterstitialId = String.fromEnvironment(
    'ADMOB_LEVEL_INTERSTITIAL_ID',
    defaultValue: 'ca-app-pub-9835196661871352/5686072258',
  );

  /// Default number of completed levels between interstitial ads.
  static const int defaultInterstitialLevelInterval = 3;

  /// Minimum cooldown between closing a rewarded ad and showing an interstitial.
  static const Duration postRewardedInterstitialCooldown = Duration(
    seconds: 20,
  );

  /// Whether Google Mobile Ads should run on the current platform.
  static bool get isAndroidSupported =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  /// Rewarded Ad Unit ID for "Watch Ad For 1 Diamond" in Store.
  /// Uses Google's official test ID in debug/profile builds.
  /// Never falls back to test IDs in release builds.
  static String get diamondRewardedAdUnitId {
    if (kReleaseMode) return _prodDiamondRewardedId.trim();
    return testDiamondRewardedAdUnitId;
  }

  /// Rewarded Ad Unit ID for "Watch Ad To Revive" on Game Over.
  /// Uses Google's official test ID in debug/profile builds.
  /// Never falls back to test IDs in release builds.
  static String get reviveRewardedAdUnitId {
    if (kReleaseMode) return _prodReviveRewardedId.trim();
    return testReviveRewardedAdUnitId;
  }

  /// Interstitial Ad Unit ID shown at eligible level transitions.
  /// Uses Google's official test ID in debug/profile builds.
  /// Never falls back to test IDs in release builds.
  static String get levelInterstitialAdUnitId {
    if (kReleaseMode) return _prodLevelInterstitialId.trim();
    return testLevelInterstitialAdUnitId;
  }

  static bool get hasDiamondRewardedId => diamondRewardedAdUnitId.isNotEmpty;
  static bool get hasReviveRewardedId => reviveRewardedAdUnitId.isNotEmpty;
  static bool get hasLevelInterstitialId =>
      levelInterstitialAdUnitId.isNotEmpty;
}

/// Coordination contract shared with all three ad placement controllers.
abstract interface class AdsCoordinator {
  bool get canRequestAds;
  bool get isFullScreenAdShowing;

  bool tryAcquireFullScreenAd();
  void releaseFullScreenAd();

  void markRewardedAdCompleted();
  bool wasRewardedRecentlyShown([Duration? window]);
}
