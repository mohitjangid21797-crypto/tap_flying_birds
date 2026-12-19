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
  /// Official Google Android test Anchored Adaptive Banner Ad Unit ID.
  static const String testBannerAdUnitId =
      'ca-app-pub-3940256099942544/9214589741';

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
  static const String _prodBannerId = String.fromEnvironment(
    'ADMOB_BANNER_ID',
    defaultValue: 'ca-app-pub-9835196661871352/2812566718',
  );

  /// Single source-of-truth reward amount for the Store rewarded ad.
  static const int diamondAdRewardAmount = 5;

  /// Guaranteed (ad-free) reward granted once per completed level.
  static const int guaranteedLevelUpCoins = 20;
  static const int guaranteedLevelUpDiamonds = 1;

  /// Optional extra reward granted when the player finishes a RewardedAd
  /// on the Level Complete screen.
  static const int levelUpBonusAdDiamonds = 2;

  /// Default number of completed levels between non-rewarded interstitial ads.
  static const int defaultInterstitialLevelInterval = 3;

  /// Grace window after `onAdDismissedFullScreenContent` to accept a late
  /// `onUserEarnedReward` callback on real Android devices. Resolves immediately
  /// if the reward already arrived before dismissal.
  static const Duration rewardSettlementGraceWindow =
      Duration(milliseconds: 1500);

  /// Google Mobile Ads cached rewarded ads expire ~60 min after load.
  /// Discard and reload any cached ad older than 55 minutes.
  static const Duration adExpiryDuration = Duration(minutes: 55);

  /// Safety timeout if `onAdShowed` fires without ever receiving
  /// `onAdDismissed` or `onAdFailedToShow`, preventing permanent lock.
  static const Duration showSafetyTimeout = Duration(seconds: 90);

  /// Maximum backoff delay for reloading after `onAdFailedToLoad`.
  static const Duration maxLoadRetryDelay = Duration(seconds: 60);

  /// Minimum cooldown between closing a rewarded ad and showing an interstitial.
  static const Duration postRewardedInterstitialCooldown = Duration(
    seconds: 20,
  );

  /// Minimum time cooldown between two non-rewarded level-up interstitials.
  static const Duration minInterstitialCooldown = Duration(seconds: 45);

  /// Minimum cooldown between consecutive banner ad loads on the same slot
  /// to avoid excessive requests during rapid game-over restarts.
  static const Duration minBannerReloadCooldown = Duration(seconds: 30);

  /// Human-readable build mode for structured diagnostics.
  static String get buildModeLabel {
    if (kReleaseMode) return 'release';
    if (kProfileMode) return 'profile';
    return 'debug';
  }

  /// Whether Google test ad unit IDs are active in the current build mode.
  static bool get isTestModeActive => !kReleaseMode;

  /// Masks a live ad unit ID for safe diagnostic logging (never prints full ID).
  static String maskAdUnitId(String unitId) {
    final String trimmed = unitId.trim();
    if (trimmed.isEmpty) return '<empty>';
    if (trimmed == testRewardedAdUnitId) return 'TEST_REWARDED(...54917)';
    if (trimmed == testInterstitialAdUnitId) {
      return 'TEST_INTERSTITIAL(...3712)';
    }
    if (trimmed == testBannerAdUnitId) {
      return 'TEST_BANNER(...89741)';
    }
    final int slashIdx = trimmed.lastIndexOf('/');
    if (slashIdx >= 0 && slashIdx + 1 < trimmed.length) {
      final String suffix = trimmed.substring(slashIdx + 1);
      final String tail =
          suffix.length > 4 ? suffix.substring(suffix.length - 4) : suffix;
      return 'PROD(.../$tail)';
    }
    return 'PROD(***)';
  }

  /// Whether Google Mobile Ads should run on the current platform.
  static bool get isAndroidSupported =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  /// Rewarded Ad Unit ID for "Watch Ad For 5 Diamonds" in Store and optional
  /// Level-Up bonus rewarded ad.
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

  /// Non-rewarded Interstitial Ad Unit ID shown at eligible level transitions.
  /// Uses Google's official test ID in debug/profile builds.
  /// Never falls back to test IDs in release builds.
  static String get levelInterstitialAdUnitId {
    if (kReleaseMode) return _prodLevelInterstitialId.trim();
    return testLevelInterstitialAdUnitId;
  }

  /// Anchored Adaptive Banner Ad Unit ID for non-gameplay UI screens
  /// (Home Dashboard, Ready screen, Game Over screen, and Store).
  /// Uses Google's official test ID in debug/profile builds.
  /// Never falls back to test IDs in release builds.
  static String get bannerAdUnitId {
    if (kReleaseMode) return _prodBannerId.trim();
    return testBannerAdUnitId;
  }

  static bool get hasDiamondRewardedId => diamondRewardedAdUnitId.isNotEmpty;
  static bool get hasReviveRewardedId => reviveRewardedAdUnitId.isNotEmpty;
  static bool get hasLevelInterstitialId =>
      levelInterstitialAdUnitId.isNotEmpty;
  static bool get hasBannerId => bannerAdUnitId.isNotEmpty;
}

/// Coordination contract shared with all ad placement controllers.
abstract interface class AdsCoordinator {
  bool get canRequestAds;
  bool get isFullScreenAdShowing;

  bool tryAcquireFullScreenAd();
  void releaseFullScreenAd();

  void markRewardedAdCompleted();
  bool wasRewardedRecentlyShown([Duration? window]);
}
