import 'package:flutter/foundation.dart';

/// Shared AdMob configuration and full-screen coordination contract for
/// Tap Flying Bird.
class AdConfig {
  AdConfig._();

  /// Production Ad Unit IDs (can be overridden via --dart-define).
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

  /// Default number of completed levels between automatic non-rewarded
  /// interstitial ads.
  static const int defaultInterstitialLevelInterval = 4;

  /// Grace window after `onAdDismissedFullScreenContent` to accept a late
  /// `onUserEarnedReward` callback on real Android devices. Resolves immediately
  /// if the reward already arrived before dismissal.
  static const Duration rewardSettlementGraceWindow =
      Duration(milliseconds: 3500);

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

  /// Production ad unit IDs are always active in all build modes.
  static bool get isTestModeActive => false;

  /// Masks a live ad unit ID for safe diagnostic logging (never prints full ID).
  static String maskAdUnitId(String unitId) {
    final String trimmed = unitId.trim();
    if (trimmed.isEmpty) return '<empty>';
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

  /// Production Rewarded Ad Unit ID for "Watch Ad For 5 Diamonds" in Store
  /// and optional Level-Up bonus rewarded ad.
  static String get diamondRewardedAdUnitId => _prodDiamondRewardedId.trim();

  /// Production Rewarded Ad Unit ID for "Watch Ad To Revive" on Game Over.
  static String get reviveRewardedAdUnitId => _prodReviveRewardedId.trim();

  /// Production non-rewarded Interstitial Ad Unit ID shown at eligible level
  /// transitions.
  static String get levelInterstitialAdUnitId =>
      _prodLevelInterstitialId.trim();

  /// Production Anchored Adaptive Banner Ad Unit ID for non-gameplay UI
  /// screens.
  static String get bannerAdUnitId => _prodBannerId.trim();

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
