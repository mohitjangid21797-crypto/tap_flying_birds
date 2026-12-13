import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'diamond_icon.dart';
import 'game_config.dart';
import 'game_state.dart';
import 'pixel_sprites.dart';
import 'ui_3d.dart';

class BirdShop extends StatelessWidget {
  const BirdShop({
    super.key,
    required this.diamonds,
    required this.purchasedBirds,
    required this.selectedPremiumSkin,
    required this.shopFeedback,
    required this.onPurchasePremiumSkin,
    required this.onSelectPremiumSkin,
    this.rarityFilter,
    this.birdUpgrades = const <String, int>{},
    this.onUpgradePremiumSkin,
    this.onInspectSkin,
    this.justUnlockedId,
  });

  final int diamonds;
  final List<String> purchasedBirds;
  final PremiumBirdSkin? selectedPremiumSkin;
  final String? shopFeedback;
  final BirdRarity? rarityFilter;
  final ValueChanged<PremiumBirdSkin> onPurchasePremiumSkin;
  final ValueChanged<PremiumBirdSkin> onSelectPremiumSkin;
  final Map<String, int> birdUpgrades;
  final ValueChanged<PremiumBirdSkin>? onUpgradePremiumSkin;
  final ValueChanged<PremiumBirdSkin>? onInspectSkin;
  final String? justUnlockedId;

  @override
  Widget build(BuildContext context) {
    final int ownedCount = PremiumBirdSkin.values
        .where((PremiumBirdSkin s) =>
            CoinProgression.isPremiumSkinUnlocked(s, purchasedBirds))
        .length;
    final List<PremiumBirdSkin> visibleSkins = PremiumBirdSkin.values
        .where(
          (PremiumBirdSkin s) =>
              rarityFilter == null || s.rarity == rarityFilter,
        )
        .toList();

    if (visibleSkins.isEmpty) {
      return const SizedBox.shrink();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DimensionalCard3D(
          padding: const EdgeInsets.all(14),
          borderRadius: 18,
          topColor: Colors.white,
          bottomColor: const Color(0xFFF5FAFF),
          lipColor: const Color(0x1E0F2744),
          elevationOffset: 3,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 8,
                              height: 8,
                              decoration: const BoxDecoration(
                                shape: BoxShape.circle,
                                gradient: LinearGradient(
                                  colors: [
                                    Color(0xFF38BDF8),
                                    Color(0xFF0284C7),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),
                            const Flexible(
                              child: Text(
                                'Elite Bird Shop',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: GameColors.brandNavy,
                                  fontSize: 15,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: 0.5,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '$ownedCount/${PremiumBirdSkin.values.length} Elite Skins · Unlock Permanently With Diamonds',
                          style: const TextStyle(
                            color: Color(0xFF475569),
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Color(0xFFF0F9FF),
                          Color(0xFFE0F2FE),
                          Color(0xFFBAE6FD),
                        ],
                      ),
                      borderRadius: BorderRadius.circular(11),
                      border: Border.all(
                        color: const Color(0xFF0284C7).withValues(alpha: 0.45),
                        width: 1.2,
                      ),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x240284C7),
                          offset: Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const DiamondIcon(size: 14),
                        const SizedBox(width: 4),
                        AnimatedMetricText(
                          value: diamonds,
                          style: const TextStyle(
                            color: Color(0xFF0369A1),
                            fontSize: 13.5,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              if (shopFeedback != null) ...[
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 7,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFECFDF5),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: const Color(0xFF10B981).withValues(alpha: 0.4),
                    ),
                  ),
                  child: Text(
                    shopFeedback!,
                    style: const TextStyle(
                      color: Color(0xFF15803D),
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 12),
        LayoutBuilder(
          builder: (BuildContext context, BoxConstraints constraints) {
            final bool twoCol = constraints.maxWidth >= 680;
            final List<Widget> cards = visibleSkins
                .map((PremiumBirdSkin skin) => _PremiumSkinCard(
                      skin: skin,
                      diamonds: diamonds,
                      upgradeLevel: CoinProgression.birdUpgradeLevelFor(
                        skin.name,
                        birdUpgrades,
                      ),
                      owned: CoinProgression.isPremiumSkinUnlocked(
                        skin,
                        purchasedBirds,
                      ),
                      equipped: selectedPremiumSkin == skin,
                      isJustUnlocked: justUnlockedId == skin.name,
                      onPurchase: () => onPurchasePremiumSkin(skin),
                      onUpgrade: onUpgradePremiumSkin == null
                          ? null
                          : () => onUpgradePremiumSkin!(skin),
                      onEquip: () => onSelectPremiumSkin(skin),
                      onInspect: onInspectSkin == null
                          ? null
                          : () => onInspectSkin!(skin),
                    ))
                .toList();

            if (!twoCol) {
              return Column(
                children: [
                  for (int i = 0; i < cards.length; i++) ...[
                    if (i > 0) const SizedBox(height: 12),
                    cards[i],
                  ],
                ],
              );
            }

            final List<Widget> rows = <Widget>[];
            for (int i = 0; i < cards.length; i += 2) {
              rows.add(
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: cards[i]),
                    const SizedBox(width: 14),
                    Expanded(
                      child: i + 1 < cards.length
                          ? cards[i + 1]
                          : const SizedBox.shrink(),
                    ),
                  ],
                ),
              );
              if (i + 2 < cards.length) {
                rows.add(const SizedBox(height: 14));
              }
            }
            return Column(children: rows);
          },
        ),
      ],
    );
  }
}

class _PremiumSkinCard extends StatelessWidget {
  const _PremiumSkinCard({
    required this.skin,
    required this.diamonds,
    required this.upgradeLevel,
    required this.owned,
    required this.equipped,
    required this.onPurchase,
    required this.onEquip,
    this.onUpgrade,
    this.onInspect,
    this.isJustUnlocked = false,
  });

  final PremiumBirdSkin skin;
  final int diamonds;
  final int upgradeLevel;
  final bool owned;
  final bool equipped;
  final VoidCallback onPurchase;
  final VoidCallback onEquip;
  final VoidCallback? onUpgrade;
  final VoidCallback? onInspect;
  final bool isJustUnlocked;

  @override
  Widget build(BuildContext context) {
    final BirdRarity rarity = skin.rarity;
    final ActiveBirdProfile resolved = ActiveBirdProfile.resolve(
      BirdSkin.skyCap,
      skin,
      upgradeLevel,
    );
    final bool canAfford = diamonds >= skin.diamondPrice;
    final int deficit = (skin.diamondPrice - diamonds).clamp(0, 999999);
    final double progress = (diamonds / skin.diamondPrice).clamp(0.0, 1.0);
    final int upgradeCost = CoinProgression.birdUpgradeCost(upgradeLevel);
    final bool isMaxUpgrade =
        upgradeLevel >= CoinProgression.maxBirdUpgradeLevel;
    final bool canUpgrade =
        owned && !isMaxUpgrade && diamonds >= upgradeCost;

    final double glideScore =
        ((1.15 - resolved.gravityScale) / 0.45).clamp(0.25, 1.0);
    final double speedScore =
        ((resolved.speedScale - 0.85) / 0.40).clamp(0.25, 1.0);
    final double agilityScore =
        ((1.05 - resolved.hitRadiusScale) / 0.32).clamp(0.25, 1.0);
    final double magnetScore =
        ((resolved.coinMagnetScale - 0.85) / 1.30).clamp(0.25, 1.0);

    return AnimatedScale(
      scale: isJustUnlocked ? 1.03 : 1.0,
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeOutBack,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: equipped
                ? <Color>[Colors.white, const Color(0xFFF0F9FF)]
                : <Color>[Colors.white, const Color(0xFFF8FBFF)],
          ),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: isJustUnlocked
                ? const Color(0xFF0284C7)
                : (equipped
                    ? GameColors.accentSky
                    : (owned
                        ? const Color(0xFF10B981).withValues(alpha: 0.6)
                        : GameColors.panelBorder.withValues(alpha: 0.16))),
            width: isJustUnlocked || equipped ? 2.2 : 1.2,
          ),
          boxShadow: [
            BoxShadow(
              color: isJustUnlocked
                  ? const Color(0xFF0284C7).withValues(alpha: 0.35)
                  : (equipped
                      ? GameColors.accentSky.withValues(alpha: 0.25)
                      : const Color(0x1C0F2744)),
              offset: const Offset(0, 3),
            ),
            BoxShadow(
              color: isJustUnlocked
                  ? const Color(0x380284C7)
                  : const Color(0x140F2744),
              blurRadius: isJustUnlocked ? 20 : 16,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                PressDepth3D(
                  child: Tooltip(
                    message: 'Inspect ${skin.label} In 3D',
                    child: Material(
                      color: Colors.transparent,
                      borderRadius: BorderRadius.circular(13),
                      child: InkWell(
                        onTap: onInspect,
                        borderRadius: BorderRadius.circular(13),
                        child: Container(
                          width: 72,
                          height: 58,
                          decoration: BoxDecoration(
                            gradient: RadialGradient(
                              colors: [
                                skin.accentGlow.withValues(alpha: 0.28),
                                skin.accentGlow.withValues(alpha: 0.08),
                              ],
                            ),
                            borderRadius: BorderRadius.circular(13),
                            border: Border.all(
                              color: skin.primaryMid.withValues(alpha: 0.42),
                              width: 1.3,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: skin.primaryMid.withValues(alpha: 0.18),
                                offset: const Offset(0, 2),
                              ),
                            ],
                          ),
                          child: Stack(
                            fit: StackFit.expand,
                            children: [
                              Positioned(
                                bottom: 6,
                                left: 14,
                                right: 14,
                                child: Container(
                                  height: 6,
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(6),
                                    color: GameColors.brandNavy
                                        .withValues(alpha: 0.14),
                                  ),
                                ),
                              ),
                              AnimatedBirdPreview(
                                skin: BirdSkin.skyCap,
                                premiumSkin: skin,
                                phaseOffset: skin.index * 0.9,
                              ),
                              if (onInspect != null)
                                Positioned(
                                  right: 3,
                                  bottom: 3,
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 4,
                                      vertical: 1,
                                    ),
                                    decoration: BoxDecoration(
                                      color:
                                          Colors.white.withValues(alpha: 0.94),
                                      borderRadius: BorderRadius.circular(4),
                                      border: Border.all(
                                        color: GameColors.panelBorder
                                            .withValues(alpha: 0.20),
                                      ),
                                      boxShadow: const [
                                        BoxShadow(
                                          color: Color(0x1A0F2744),
                                          offset: Offset(0, 1),
                                        ),
                                      ],
                                    ),
                                    child: const Text(
                                      '3D',
                                      style: TextStyle(
                                        color: GameColors.brandNavy,
                                        fontSize: 8,
                                        fontWeight: FontWeight.w900,
                                      ),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              skin.label,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: GameColors.brandNavy,
                                fontSize: 15,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: rarity.bgColor,
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(color: rarity.borderColor),
                            ),
                            child: Text(
                              rarity.label,
                              style: TextStyle(
                                color: rarity.color,
                                fontSize: 9.5,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              skin.role,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Color(0xFF475569),
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          if (owned)
                            Text(
                              upgradeLevel > 0
                                  ? 'Owned · LV $upgradeLevel'
                                  : 'Owned',
                              style: const TextStyle(
                                color: Color(0xFF10B981),
                                fontSize: 12,
                                fontWeight: FontWeight.w900,
                              ),
                            )
                          else
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  '${skin.diamondPrice}',
                                  style: TextStyle(
                                    color: canAfford
                                        ? const Color(0xFF0284C7)
                                        : const Color(0xFF64748B),
                                    fontSize: 12,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                                const SizedBox(width: 3),
                                const DiamondIcon(size: 12),
                              ],
                            ),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        skin.modifierBadges.join(' · '),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Color(0xFF0369A1),
                          fontSize: 10.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              skin.capabilitySummary,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Color(0xFF334155),
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: _ShopStatBar(
                    label: 'Glide',
                    value: glideScore,
                    color: const Color(0xFF0EA5E9),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _ShopStatBar(
                    label: 'Speed',
                    value: speedScore,
                    color: const Color(0xFFF59E0B),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 5),
            Row(
              children: [
                Expanded(
                  child: _ShopStatBar(
                    label: 'Agility',
                    value: agilityScore,
                    color: const Color(0xFF10B981),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _ShopStatBar(
                    label: 'Magnet',
                    value: magnetScore,
                    color: GameColors.coinDeep,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              '${resolved.coinMagnetScale.toStringAsFixed(2)}x Coin Magnet · ${resolved.gravityScale.toStringAsFixed(2)}x Glide · ${resolved.speedScale.toStringAsFixed(2)}x Speed${upgradeLevel > 0 ? ' · Up LV $upgradeLevel/5' : ''}',
              style: const TextStyle(
                color: Color(0xFF64748B),
                fontSize: 10.5,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 10),
            if (!owned) ...[
              ClipRRect(
                borderRadius: BorderRadius.circular(5),
                child: LinearProgressIndicator(
                  value: progress,
                  minHeight: 5,
                  backgroundColor: const Color(0xFFE2E8F0),
                  valueColor: const AlwaysStoppedAnimation<Color>(
                    Color(0xFF0284C7),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              PressDepth3D(
                child: Material(
                  color: Colors.transparent,
                  borderRadius: BorderRadius.circular(12),
                  child: InkWell(
                    onTap: onPurchase,
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      constraints: const BoxConstraints(minHeight: 44),
                      alignment: Alignment.center,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        gradient: canAfford
                            ? const LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [
                                  Color(0xFF38BDF8),
                                  Color(0xFF0284C7),
                                ],
                              )
                            : const LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [
                                  Color(0xFFF8FAFC),
                                  Color(0xFFF1F5F9),
                                ],
                              ),
                        borderRadius: BorderRadius.circular(12),
                        border: canAfford
                            ? Border.all(
                                color: const Color(0xFF7DD3FC)
                                    .withValues(alpha: 0.7),
                              )
                            : Border.all(
                                color: GameColors.panelBorder
                                    .withValues(alpha: 0.16),
                              ),
                        boxShadow: [
                          BoxShadow(
                            color: canAfford
                                ? const Color(0xFF0369A1)
                                : const Color(0xFFCBD5E1),
                            offset: const Offset(0, 3),
                          ),
                        ],
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Flexible(
                            child: Text(
                              canAfford
                                  ? 'Unlock · ${skin.diamondPrice}'
                                  : 'Need $deficit More ($diamonds/${skin.diamondPrice})',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: canAfford
                                    ? Colors.white
                                    : const Color(0xFF64748B),
                                fontSize: 12,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ),
                          const SizedBox(width: 4),
                          const DiamondIcon(size: 12),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ] else
              Row(
                children: [
                  Expanded(
                    child: PressDepth3D(
                      child: Material(
                        color: Colors.transparent,
                        borderRadius: BorderRadius.circular(12),
                        child: InkWell(
                          onTap: onEquip,
                          borderRadius: BorderRadius.circular(12),
                          child: Container(
                            constraints: const BoxConstraints(minHeight: 44),
                            alignment: Alignment.center,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 10,
                            ),
                            decoration: BoxDecoration(
                              gradient: equipped
                                  ? const LinearGradient(
                                      begin: Alignment.topCenter,
                                      end: Alignment.bottomCenter,
                                      colors: [
                                        Color(0xFF1E3A8A),
                                        GameColors.brandNavy,
                                      ],
                                    )
                                  : const LinearGradient(
                                      begin: Alignment.topCenter,
                                      end: Alignment.bottomCenter,
                                      colors: [
                                        Color(0xFF38BDF8),
                                        GameColors.accentSky,
                                      ],
                                    ),
                              borderRadius: BorderRadius.circular(12),
                              boxShadow: [
                                BoxShadow(
                                  color: equipped
                                      ? const Color(0xFF0A1628)
                                      : GameColors.accentSkyDark,
                                  offset: const Offset(0, 3),
                                ),
                              ],
                            ),
                            child: Text(
                              equipped ? 'Equipped · Fly' : 'Equip Bird',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 12,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  if (onUpgrade != null) ...[
                    const SizedBox(width: 8),
                    PressDepth3D(
                      enabled: !isMaxUpgrade,
                      child: Material(
                        color: Colors.transparent,
                        borderRadius: BorderRadius.circular(12),
                        child: InkWell(
                          onTap: isMaxUpgrade ? null : onUpgrade,
                          borderRadius: BorderRadius.circular(12),
                          child: Container(
                            constraints: const BoxConstraints(minHeight: 44),
                            alignment: Alignment.center,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 10,
                            ),
                            decoration: BoxDecoration(
                              gradient: isMaxUpgrade
                                  ? const LinearGradient(
                                      colors: [
                                        Color(0xFFECFDF5),
                                        Color(0xFFD1FAE5),
                                      ],
                                    )
                                  : (canUpgrade
                                      ? const LinearGradient(
                                          begin: Alignment.topCenter,
                                          end: Alignment.bottomCenter,
                                          colors: [
                                            Color(0xFF38BDF8),
                                            Color(0xFF0284C7),
                                          ],
                                        )
                                      : const LinearGradient(
                                          colors: [
                                            Color(0xFFF8FAFC),
                                            Color(0xFFF1F5F9),
                                          ],
                                        )),
                              borderRadius: BorderRadius.circular(12),
                              border: isMaxUpgrade
                                  ? Border.all(color: const Color(0xFF10B981))
                                  : (canUpgrade
                                      ? null
                                      : Border.all(
                                          color: GameColors.panelBorder
                                              .withValues(alpha: 0.14),
                                        )),
                              boxShadow: isMaxUpgrade
                                  ? null
                                  : [
                                      BoxShadow(
                                        color: canUpgrade
                                            ? const Color(0xFF0369A1)
                                            : const Color(0xFFCBD5E1),
                                        offset: const Offset(0, 3),
                                      ),
                                    ],
                            ),
                            child: isMaxUpgrade
                                ? const Text(
                                    'Max LV 5',
                                    style: TextStyle(
                                      color: Color(0xFF15803D),
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w900,
                                    ),
                                  )
                                : Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        'Up +1 · $upgradeCost',
                                        style: TextStyle(
                                          color: canUpgrade
                                              ? Colors.white
                                              : const Color(0xFF64748B),
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.w900,
                                        ),
                                      ),
                                      const SizedBox(width: 3),
                                      const DiamondIcon(size: 11),
                                    ],
                                  ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
          ],
        ),
      ),
    );
  }
}

class _ShopStatBar extends StatelessWidget {
  const _ShopStatBar({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final double value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        SizedBox(
          width: 40,
          child: Text(
            label,
            style: const TextStyle(
              color: Color(0xFF475569),
              fontSize: 10,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        Expanded(
          child: Container(
            height: 7,
            decoration: BoxDecoration(
              color: const Color(0xFFE2E8F0),
              borderRadius: BorderRadius.circular(5),
              border: Border.all(
                color: GameColors.panelBorder.withValues(alpha: 0.08),
              ),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: FractionallySizedBox(
                alignment: Alignment.centerLeft,
                widthFactor: value.clamp(0.05, 1.0),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        Color.lerp(color, Colors.white, 0.32)!,
                        color,
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class AnimatedBirdPreview extends StatefulWidget {
  const AnimatedBirdPreview({
    super.key,
    required this.skin,
    this.premiumSkin,
    this.phaseOffset = 0.0,
    this.scale = 0.68,
  });

  final BirdSkin skin;
  final PremiumBirdSkin? premiumSkin;
  final double phaseOffset;
  final double scale;

  @override
  State<AnimatedBirdPreview> createState() => _AnimatedBirdPreviewState();
}

class _AnimatedBirdPreviewState extends State<AnimatedBirdPreview>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 6),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final bool disableAnim = MediaQuery.disableAnimationsOf(context);
    if (disableAnim) {
      _controller.stop();
    } else if (!_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bool disableAnim = MediaQuery.disableAnimationsOf(context);
    if (disableAnim) {
      return CustomPaint(
        painter: BirdPreviewPainter(
          skin: widget.skin,
          premiumSkin: widget.premiumSkin,
          scale: widget.scale,
        ),
      );
    }
    return AnimatedBuilder(
      animation: _controller,
      builder: (BuildContext context, _) {
        final double t = _controller.value * math.pi * 2.0 + widget.phaseOffset;
        final double floatY = math.sin(t * 2.0) * 1.8;
        return Transform.translate(
          offset: Offset(0, floatY),
          child: CustomPaint(
            painter: BirdPreviewPainter(
              skin: widget.skin,
              premiumSkin: widget.premiumSkin,
              scale: widget.scale,
              wingPhase: t * 3.0 + 0.6,
              elapsedTime: _controller.value * 6.0 + widget.phaseOffset,
              yaw3d: math.sin(t) * 0.22,
              pitch3d: math.cos(t) * 0.07,
            ),
          ),
        );
      },
    );
  }
}

