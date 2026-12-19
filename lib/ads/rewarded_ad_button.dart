import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../game/diamond_icon.dart';
import '../game/game_config.dart';
import '../game/heart_icon.dart';
import '../game/ui_3d.dart';
import 'ads_manager.dart';
import 'life_revive_ad.dart';
import 'rewarded_ads.dart';

enum RewardedAdPlacement { diamond, revive }

/// Reusable rounded Title Case button matching Tap Flying Bird's blue, gold,
/// and white 3D UI for both Diamond rewards and One-Life Revives.
class RewardedAdButton extends StatefulWidget {
  const RewardedAdButton({
    super.key,
    required this.placement,
    required this.adsManager,
    this.onGrantDiamond,
    this.onDiamondOutcome,
    this.onReviveOutcome,
    this.height = 46.0,
    this.enableSheen = true,
  });

  final RewardedAdPlacement placement;
  final AdsManager adsManager;

  /// Invoked when the Diamond rewarded ad earns a reward (must add & persist 1 Diamond).
  final FutureOr<void> Function()? onGrantDiamond;

  /// Optional callback notified after the Diamond ad closes.
  final ValueChanged<DiamondAdOutcome>? onDiamondOutcome;

  /// Optional callback notified after the Revive ad closes.
  final ValueChanged<LifeReviveOutcome>? onReviveOutcome;

  final double height;
  final bool enableSheen;

  @override
  State<RewardedAdButton> createState() => _RewardedAdButtonState();
}

class _RewardedAdButtonState extends State<RewardedAdButton> {
  bool _tapInProgress = false;

  Future<void> _handlePressed() async {
    if (_tapInProgress || widget.adsManager.isFullScreenAdShowing) return;
    setState(() => _tapInProgress = true);
    try {
      if (widget.placement == RewardedAdPlacement.diamond) {
        final DiamondAdOutcome outcome =
            await widget.adsManager.diamondRewardedAds.showForDiamondReward(
          onGrantDiamond: () async {
            await widget.onGrantDiamond?.call();
          },
        );
        if (!mounted) return;
        widget.onDiamondOutcome?.call(outcome);
      } else {
        final LifeReviveOutcome outcome =
            await widget.adsManager.lifeReviveAd.showForRevive();
        if (!mounted) return;
        widget.onReviveOutcome?.call(outcome);
      }
    } finally {
      if (mounted) {
        setState(() => _tapInProgress = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool isDiamond = widget.placement == RewardedAdPlacement.diamond;
    final Listenable targetListenable = isDiamond
        ? Listenable.merge(<Listenable>[
            widget.adsManager,
            widget.adsManager.diamondRewardedAds,
          ])
        : Listenable.merge(<Listenable>[
            widget.adsManager,
            widget.adsManager.lifeReviveAd,
          ]);

    return ListenableBuilder(
      listenable: targetListenable,
      builder: (BuildContext context, Widget? _) {
        final bool isShowing = widget.adsManager.isFullScreenAdShowing ||
            _tapInProgress ||
            (isDiamond
                ? widget.adsManager.diamondRewardedAds.isShowing
                : widget.adsManager.lifeReviveAd.isShowing);

        final bool isLoading = isDiamond
            ? widget.adsManager.diamondRewardedAds.isLoading
            : widget.adsManager.lifeReviveAd.isLoading;

        final bool isReady = isDiamond
            ? widget.adsManager.diamondRewardedAds.isReady
            : widget.adsManager.lifeReviveAd.isReady;

        final bool enabled = isReady && !isShowing;

        late final String label;
        if (isShowing || isLoading) {
          label = 'Loading Ad';
        } else if (!isReady) {
          label = 'Ad Unavailable';
        } else {
          label = isDiamond ? 'Watch Ad For 1 Diamond' : 'Watch Ad To Revive';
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
        } else if (isDiamond) {
          topColor = const Color(0xFF38BDF8);
          baseColor = const Color(0xFF0284C7);
          shadowColor = const Color(0xFF0369A1);
          textColor = Colors.white;
        } else {
          topColor = const Color(0xFFFDE047);
          baseColor = GameColors.coinGold;
          shadowColor = const Color(0xFFB45309);
          textColor = GameColors.brandNavy;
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
              : (isDiamond
                  ? const DiamondIcon(size: 14)
                  : const HeartIcon(size: 14, filled: true)),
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
