import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../game/diamond_icon.dart';
import '../game/game_config.dart';
import '../game/heart_icon.dart';
import '../game/ui_3d.dart';
import 'ad_config.dart';
import 'ads_manager.dart';
import 'life_revive_ad.dart';
import 'rewarded_ads.dart';

enum RewardedAdPlacement { diamond, revive, levelBonus }

/// Reusable rounded Title Case button matching Tap Flying Bird's blue, gold,
/// and white 3D UI for Store 5-Diamond rewards, One-Life Revives, and optional
/// Level-Up Bonus Rewarded Ads.
///
/// Important: Reward execution (granting diamonds or reviving the bird) happens
/// directly inside [DiamondRewardedAds] / [LifeReviveAd] and is NEVER gated
/// behind this widget's `mounted` check. `mounted` only guards optional UI
/// feedback after settlement completes.
class RewardedAdButton extends StatefulWidget {
  const RewardedAdButton({
    super.key,
    required this.placement,
    required this.adsManager,
    this.onGrantDiamonds,
    this.onReviveEarned,
    this.onDiamondOutcome,
    this.onReviveOutcome,
    this.height = 46.0,
    this.enableSheen = true,
  });

  final RewardedAdPlacement placement;
  final AdsManager adsManager;

  /// Invoked directly inside settlement when the rewarded ad earns Diamonds
  /// (5 in Store, 2 for optional Level-Up bonus). Falls back to the game-level
  /// handler registered on [AdsManager] when omitted.
  final FutureOr<void> Function(int amount)? onGrantDiamonds;

  /// Invoked directly inside settlement when the revive ad earns a revive.
  /// Falls back to the game-level handler registered on [AdsManager].
  final FutureOr<void> Function()? onReviveEarned;

  /// Optional UI callback notified after the Diamond / Bonus ad settles.
  final ValueChanged<DiamondAdOutcome>? onDiamondOutcome;

  /// Optional UI callback notified after the Revive ad settles.
  final ValueChanged<LifeReviveOutcome>? onReviveOutcome;

  final double height;
  final bool enableSheen;

  @override
  State<RewardedAdButton> createState() => _RewardedAdButtonState();
}

class _RewardedAdButtonState extends State<RewardedAdButton> {
  bool _tapInProgress = false;

  DiamondRewardedAds get _diamondController =>
      widget.placement == RewardedAdPlacement.levelBonus
          ? widget.adsManager.levelUpBonusAd
          : widget.adsManager.diamondRewardedAds;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (widget.placement == RewardedAdPlacement.revive) {
        widget.adsManager.lifeReviveAd.load();
      } else {
        _diamondController.load();
      }
    });
  }

  Future<void> _handlePressed() async {
    final bool isRevive = widget.placement == RewardedAdPlacement.revive;
    if (isRevive) {
      final LifeReviveAd reviveAd = widget.adsManager.lifeReviveAd;
      debugPrint(
        '[ReviveDiag] revive_button_tapped runId=${reviveAd.currentRunId} '
        'state=${reviveAd.transactionState.name} isReady=${reviveAd.isReady} '
        'tapInProgress=$_tapInProgress '
        'fullScreenShowing=${widget.adsManager.isFullScreenAdShowing}',
      );
    }
    if (_tapInProgress || widget.adsManager.isFullScreenAdShowing) return;
    setState(() => _tapInProgress = true);
    try {
      if (isRevive) {
        // Settlement invokes widget.onReviveEarned (or AdsManager's game-level
        // handler) directly, completely independent of this widget's `mounted`.
        final LifeReviveOutcome outcome =
            await widget.adsManager.lifeReviveAd.showForRevive(
          onReviveEarned: widget.onReviveEarned,
        );
        if (!mounted) return;
        widget.onReviveOutcome?.call(outcome);
      } else {
        // Settlement invokes widget.onGrantDiamonds (or AdsManager's game-level
        // handler) directly, completely independent of this widget's `mounted`.
        final DiamondAdOutcome outcome =
            await _diamondController.showForDiamondReward(
          onGrantDiamonds: widget.onGrantDiamonds,
        );
        if (!mounted) return;
        widget.onDiamondOutcome?.call(outcome);
      }
    } finally {
      if (mounted) {
        setState(() => _tapInProgress = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool isRevive = widget.placement == RewardedAdPlacement.revive;
    final bool isLevelBonus =
        widget.placement == RewardedAdPlacement.levelBonus;
    final Listenable targetListenable = isRevive
        ? Listenable.merge(<Listenable>[
            widget.adsManager,
            widget.adsManager.lifeReviveAd,
          ])
        : Listenable.merge(<Listenable>[
            widget.adsManager,
            _diamondController,
          ]);

    return ListenableBuilder(
      listenable: targetListenable,
      builder: (BuildContext context, Widget? _) {
        final bool isShowing = widget.adsManager.isFullScreenAdShowing ||
            _tapInProgress ||
            (isRevive
                ? widget.adsManager.lifeReviveAd.isShowing
                : _diamondController.isShowing);

        final bool isLoading = isRevive
            ? widget.adsManager.lifeReviveAd.isLoading
            : _diamondController.isLoading;

        final bool isReady = isRevive
            ? widget.adsManager.lifeReviveAd.isReady
            : _diamondController.isReady;

        final bool enabled = isReady && !isShowing;

        late final String label;
        if (isShowing || isLoading) {
          label = 'Loading Ad';
        } else if (!isReady) {
          label = 'Ad Unavailable';
        } else if (isRevive) {
          label = 'Watch Ad To Revive';
        } else if (isLevelBonus) {
          label = 'Watch Ad For Bonus Reward';
        } else {
          label =
              'Watch Ad For ${AdConfig.diamondAdRewardAmount} Diamonds';
        }

        final Color topColor;
        final Color baseColor;
        final Color shadowColor;
        final Color textColor;

        if (!enabled) {
          topColor = const Color(0xFFF8FAFC);
          baseColor = const Color(0xFFE2E8F0);
          shadowColor = const Color(0xFFCBD5E1);
          textColor = const Color(0xFF64748B);
        } else if (isRevive) {
          topColor = const Color(0xFFFDE047);
          baseColor = GameColors.coinGold;
          shadowColor = const Color(0xFFB45309);
          textColor = GameColors.brandNavy;
        } else if (isLevelBonus) {
          topColor = const Color(0xFF4ADE80);
          baseColor = const Color(0xFF16A34A);
          shadowColor = const Color(0xFF15803D);
          textColor = Colors.white;
        } else {
          topColor = const Color(0xFF38BDF8);
          baseColor = const Color(0xFF0284C7);
          shadowColor = const Color(0xFF0369A1);
          textColor = Colors.white;
        }

        return TactileButton3D(
          label: label,
          topColor: topColor,
          color: baseColor,
          shadowColor: shadowColor,
          textColor: textColor,
          icon: !enabled
              ? (isLoading ? Icons.hourglass_top_rounded : Icons.wifi_off_rounded)
              : Icons.play_circle_fill_rounded,
          trailing: !enabled
              ? null
              : (isRevive
                  ? const HeartIcon(size: 14, filled: true)
                  : const DiamondIcon(size: 14)),
          height: widget.height,
          borderRadius: 14,
          fontSize: 13,
          depth: 3.5,
          enableSheen: enabled && widget.enableSheen,
          enabled: enabled,
          onPressed: enabled ? _handlePressed : null,
        );
      },
    );
  }
}
