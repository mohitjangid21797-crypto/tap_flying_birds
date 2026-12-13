import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'bird_shop.dart';
import 'coin_icon.dart';
import 'diamond_icon.dart';
import 'game_config.dart';
import 'game_state.dart';
import 'pixel_sprites.dart';
import 'sfx.dart';
import 'ui_3d.dart';

enum StoreTab { maps, birds }

enum _BirdsSectionTab { all, shop, garage }

class StoreScreenResult {
  const StoreScreenResult({
    required this.selectedMap,
    required this.selectedBird,
    required this.selectedPremiumSkin,
    required this.diamonds,
    required this.goldenCoins,
    required this.unlockedMaps,
    required this.purchasedBirds,
    required this.birdUpgrades,
  });

  final GameMap selectedMap;
  final BirdSkin selectedBird;
  final PremiumBirdSkin? selectedPremiumSkin;
  final int diamonds;
  final int goldenCoins;
  final List<String> unlockedMaps;
  final List<String> purchasedBirds;
  final Map<String, int> birdUpgrades;
}

class StoreScreen extends StatefulWidget {
  const StoreScreen({
    super.key,
    this.initialTab = StoreTab.maps,
    required this.selectedMap,
    required this.selectedBird,
    this.selectedPremiumSkin,
    required this.diamonds,
    this.goldenCoins = 0,
    required this.totalPillars,
    required this.unlockedMaps,
    this.purchasedBirds = const <String>[],
    this.birdUpgrades = const <String, int>{},
    this.sfx,
    this.graphicsQuality = GraphicsQuality.high,
    this.onExchangeCoinsForDiamond,
  });

  final StoreTab initialTab;
  final GameMap selectedMap;
  final BirdSkin selectedBird;
  final PremiumBirdSkin? selectedPremiumSkin;
  final int diamonds;
  final int goldenCoins;
  final int totalPillars;
  final List<String> unlockedMaps;
  final List<String> purchasedBirds;
  final Map<String, int> birdUpgrades;
  final SoundController? sfx;
  final GraphicsQuality graphicsQuality;
  final Future<CoinExchangeResult> Function()? onExchangeCoinsForDiamond;

  @override
  State<StoreScreen> createState() => _StoreScreenState();
}

class _StoreScreenState extends State<StoreScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _previewController = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 5),
  );
  late StoreTab _storeTab;
  late GameMap _currentMap;
  late BirdSkin _currentBird;
  PremiumBirdSkin? _currentPremiumSkin;
  late int _diamonds;
  late int _goldenCoins;
  late List<String> _unlockedMaps;
  late List<String> _purchasedBirds;
  late Map<String, int> _birdUpgrades;

  String? _mapFilterMode;
  _BirdsSectionTab _birdsSectionTab = _BirdsSectionTab.all;
  BirdRarity? _rarityFilter;

  String? _feedbackText;
  bool _feedbackIsError = false;
  bool _isUnlocking = false;
  bool _isExchangingCoins = false;
  String? _justUnlockedId;

  @override
  void initState() {
    super.initState();
    _storeTab = widget.initialTab;
    _currentMap = widget.selectedMap;
    _currentBird = widget.selectedBird;
    _currentPremiumSkin = widget.selectedPremiumSkin;
    _diamonds = widget.diamonds;
    _goldenCoins = widget.goldenCoins;
    _unlockedMaps = List<String>.from(widget.unlockedMaps);
    _purchasedBirds = List<String>.from(widget.purchasedBirds);
    _birdUpgrades = Map<String, int>.from(widget.birdUpgrades);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _previewController.stop();
    } else if (!_previewController.isAnimating) {
      _previewController.repeat();
    }
  }

  @override
  void dispose() {
    _previewController.dispose();
    super.dispose();
  }

  StoreScreenResult _buildResult() => StoreScreenResult(
        selectedMap: _currentMap,
        selectedBird: _currentBird,
        selectedPremiumSkin: _currentPremiumSkin,
        diamonds: _diamonds,
        goldenCoins: _goldenCoins,
        unlockedMaps: List<String>.from(_unlockedMaps),
        purchasedBirds: List<String>.from(_purchasedBirds),
        birdUpgrades: Map<String, int>.from(_birdUpgrades),
      );

  void _triggerUnlockHighlight(String id) {
    setState(() {
      _justUnlockedId = id;
    });
    Future<void>.delayed(const Duration(milliseconds: 950), () {
      if (mounted && _justUnlockedId == id) {
        setState(() {
          _justUnlockedId = null;
        });
      }
    });
  }

  List<GameMap> get _filteredMaps {
    if (_mapFilterMode == null) return GameMap.values;
    if (_mapFilterMode == 'unlocked') {
      return GameMap.values
          .where(
            (GameMap m) => CoinProgression.isMapUnlocked(m, _unlockedMaps),
          )
          .toList();
    }
    return GameMap.values
        .where((GameMap m) => m.mapTier.name == _mapFilterMode)
        .toList();
  }

  Future<bool> _confirmDiamondPurchase({
    required String category,
    required String title,
    required String subtitle,
    required int cost,
    required String confirmLabel,
  }) async {
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) {
        final int afterBalance = math.max(0, _diamonds - cost);
        return Dialog(
          backgroundColor: Colors.transparent,
          elevation: 0,
          child: StaggeredEntrance3D(
            durationMs: 210,
            beginScale: 0.92,
            child: DimensionalCard3D(
              maxWidth: 360,
              borderRadius: 22,
              padding: const EdgeInsets.all(20),
              graphicsQuality: widget.graphicsQuality,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    category,
                    style: const TextStyle(
                      color: Color(0xFF0284C7),
                      fontSize: 10.5,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 1.0,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    title,
                    style: const TextStyle(
                      color: GameColors.brandNavy,
                      fontSize: 19,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      color: Color(0xFF64748B),
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [Color(0xFFF0F9FF), Color(0xFFE0F2FE)],
                      ),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: const Color(0xFF38BDF8).withValues(alpha: 0.55),
                      ),
                    ),
                    child: Column(
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              'Diamond Cost',
                              style: TextStyle(
                                color: Color(0xFF0369A1),
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  '$cost',
                                  style: const TextStyle(
                                    color: Color(0xFF0369A1),
                                    fontSize: 14.5,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                                const SizedBox(width: 4),
                                const DiamondIcon(size: 14),
                              ],
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              'Remaining Balance',
                              style: TextStyle(
                                color: Color(0xFF475569),
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            Text(
                              '$_diamonds → $afterBalance',
                              style: const TextStyle(
                                color: GameColors.brandNavy,
                                fontSize: 12,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: PressDepth3D(
                          child: Material(
                            color: Colors.transparent,
                            borderRadius: BorderRadius.circular(12),
                            child: InkWell(
                              onTap: () =>
                                  Navigator.of(dialogContext).pop(false),
                              borderRadius: BorderRadius.circular(12),
                              child: Container(
                                height: 44,
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  color: const Color(0xFFF1F5F9),
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: GameColors.panelBorder
                                        .withValues(alpha: 0.14),
                                  ),
                                  boxShadow: const [
                                    BoxShadow(
                                      color: Color(0xFFCBD5E1),
                                      offset: Offset(0, 3),
                                    ),
                                  ],
                                ),
                                child: const Text(
                                  'Cancel',
                                  style: TextStyle(
                                    color: GameColors.brandNavy,
                                    fontSize: 13,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: PressDepth3D(
                          child: Material(
                            color: Colors.transparent,
                            borderRadius: BorderRadius.circular(12),
                            child: InkWell(
                              onTap: () =>
                                  Navigator.of(dialogContext).pop(true),
                              borderRadius: BorderRadius.circular(12),
                              child: Container(
                                height: 44,
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  gradient: const LinearGradient(
                                    begin: Alignment.topCenter,
                                    end: Alignment.bottomCenter,
                                    colors: [
                                      Color(0xFF38BDF8),
                                      Color(0xFF0284C7),
                                    ],
                                  ),
                                  borderRadius: BorderRadius.circular(12),
                                  boxShadow: const [
                                    BoxShadow(
                                      color: Color(0xFF0369A1),
                                      offset: Offset(0, 3),
                                    ),
                                  ],
                                ),
                                child: Text(
                                  confirmLabel,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 13,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
    return confirmed == true;
  }

  Future<bool> _handleMapAction(GameMap map) async {
    final bool unlocked = CoinProgression.isMapUnlocked(map, _unlockedMaps);
    if (unlocked) {
      setState(() {
        _currentMap = map;
        _feedbackText = null;
      });
      Navigator.of(context).pop(_buildResult());
      return true;
    }

    if (_diamonds < map.diamondPrice) {
      final int deficit = math.max(0, map.diamondPrice - _diamonds);
      setState(() {
        _feedbackText =
            'Need $deficit More Diamonds ($_diamonds/${map.diamondPrice}) To Unlock #${map.stageNumber} ${map.label}.';
        _feedbackIsError = true;
      });
      return false;
    }

    if (_isUnlocking) return false;
    final bool confirmed = await _confirmDiamondPurchase(
      category: 'Unlock Map',
      title: '#${map.stageNumber} ${map.label}',
      subtitle: '${map.biomeName} · ${map.traitLabel}',
      cost: map.diamondPrice,
      confirmLabel: 'Confirm Unlock',
    );
    if (!confirmed || !mounted || _isUnlocking) return false;
    _isUnlocking = true;

    final DiamondPurchaseResult<String> res =
        CoinProgression.unlockMapWithDiamonds(map, _diamonds, _unlockedMaps);
    if (!res.ok) {
      _isUnlocking = false;
      final int deficit = math.max(0, map.diamondPrice - _diamonds);
      setState(() {
        _feedbackText =
            'Need $deficit More Diamonds ($_diamonds/${map.diamondPrice}) To Unlock #${map.stageNumber} ${map.label}.';
        _feedbackIsError = true;
      });
      return false;
    }

    widget.sfx?.play(GameSfx.mapUnlock);

    setState(() {
      _diamonds = res.diamonds;
      _unlockedMaps = res.unlockedIds;
      _currentMap = map;
      _feedbackText =
          'Map Unlocked! #${map.stageNumber} ${map.label} For ${map.diamondPrice} Diamonds.';
      _feedbackIsError = false;
    });
    _isUnlocking = false;
    _triggerUnlockHighlight(map.id);
    return true;
  }

  Future<bool> _handlePurchasePremium(PremiumBirdSkin skin) async {
    if (CoinProgression.isPremiumSkinUnlocked(skin, _purchasedBirds)) {
      setState(() {
        _currentPremiumSkin = skin;
        _feedbackText = null;
      });
      Navigator.of(context).pop(_buildResult());
      return true;
    }
    if (_diamonds < skin.diamondPrice) {
      final int deficit = math.max(0, skin.diamondPrice - _diamonds);
      setState(() {
        _feedbackText =
            'Need $deficit More Diamonds ($_diamonds/${skin.diamondPrice}) To Unlock ${skin.label}.';
        _feedbackIsError = true;
      });
      return false;
    }
    if (_isUnlocking) return false;
    final bool confirmed = await _confirmDiamondPurchase(
      category: 'Unlock Elite Bird',
      title: skin.label,
      subtitle: '${skin.rarity.label} · ${skin.role}',
      cost: skin.diamondPrice,
      confirmLabel: 'Confirm Unlock',
    );
    if (!confirmed || !mounted || _isUnlocking) return false;
    _isUnlocking = true;

    final DiamondPurchaseResult<String> res =
        CoinProgression.unlockBirdWithDiamonds(
      skin.name,
      skin.diamondPrice,
      _diamonds,
      _purchasedBirds,
    );
    if (!res.ok) {
      _isUnlocking = false;
      final int deficit = math.max(0, skin.diamondPrice - _diamonds);
      setState(() {
        _feedbackText =
            'Need $deficit More Diamonds ($_diamonds/${skin.diamondPrice}) To Unlock ${skin.label}.';
        _feedbackIsError = true;
      });
      return false;
    }

    widget.sfx?.play(GameSfx.birdUnlock);
    setState(() {
      _diamonds = res.diamonds;
      _purchasedBirds = res.unlockedIds;
      _currentPremiumSkin = skin;
      _feedbackText =
          'Bird Unlocked! ${skin.label} (${skin.rarity.label}) Equipped For ${skin.diamondPrice} Diamonds.';
      _feedbackIsError = false;
    });
    _isUnlocking = false;
    _triggerUnlockHighlight(skin.name);
    return true;
  }

  Future<bool> _handlePurchaseGarageBird(BirdSkin bird) async {
    if (CoinProgression.isBirdUnlocked(bird, purchasedIds: _purchasedBirds)) {
      setState(() {
        _currentBird = bird;
        _currentPremiumSkin = null;
        _feedbackText = null;
      });
      Navigator.of(context).pop(_buildResult());
      return true;
    }
    if (_diamonds < bird.diamondPrice) {
      final int deficit = math.max(0, bird.diamondPrice - _diamonds);
      setState(() {
        _feedbackText =
            'Need $deficit More Diamonds ($_diamonds/${bird.diamondPrice}) To Unlock ${bird.label}.';
        _feedbackIsError = true;
      });
      return false;
    }
    if (_isUnlocking) return false;
    final bool confirmed = await _confirmDiamondPurchase(
      category: 'Unlock Fleet Bird',
      title: bird.label,
      subtitle: '${bird.rarity.label} · ${bird.role}',
      cost: bird.diamondPrice,
      confirmLabel: 'Confirm Unlock',
    );
    if (!confirmed || !mounted || _isUnlocking) return false;
    _isUnlocking = true;

    final DiamondPurchaseResult<String> res =
        CoinProgression.unlockBirdWithDiamonds(
      bird.name,
      bird.diamondPrice,
      _diamonds,
      _purchasedBirds,
    );
    if (!res.ok) {
      _isUnlocking = false;
      final int deficit = math.max(0, bird.diamondPrice - _diamonds);
      setState(() {
        _feedbackText =
            'Need $deficit More Diamonds ($_diamonds/${bird.diamondPrice}) To Unlock ${bird.label}.';
        _feedbackIsError = true;
      });
      return false;
    }

    widget.sfx?.play(GameSfx.birdUnlock);
    setState(() {
      _diamonds = res.diamonds;
      _purchasedBirds = res.unlockedIds;
      _currentBird = bird;
      _currentPremiumSkin = null;
      _feedbackText =
          'Bird Unlocked! ${bird.label} (${bird.rarity.label}) Equipped For ${bird.diamondPrice} Diamonds.';
      _feedbackIsError = false;
    });
    _isUnlocking = false;
    _triggerUnlockHighlight(bird.name);
    return true;
  }

  Future<bool> _handleUpgradeBird(String birdId, String label) async {
    final int currentLv = CoinProgression.birdUpgradeLevelFor(
      birdId,
      _birdUpgrades,
    );
    if (currentLv >= CoinProgression.maxBirdUpgradeLevel) return false;
    final int cost = CoinProgression.birdUpgradeCost(currentLv);
    if (_diamonds < cost) {
      final int deficit = math.max(0, cost - _diamonds);
      setState(() {
        _feedbackText =
            'Need $deficit More Diamonds To Upgrade $label To LV ${currentLv + 1} ($_diamonds/$cost).';
        _feedbackIsError = true;
      });
      return false;
    }

    final bool confirmed = await _confirmDiamondPurchase(
      category: 'Upgrade Bird',
      title: '$label → LV ${currentLv + 1}',
      subtitle: 'Boosts Glide, Speed, Agility & Coin Magnet',
      cost: cost,
      confirmLabel: 'Confirm Upgrade',
    );
    if (!confirmed || !mounted) return false;

    final BirdUpgradeResult res = CoinProgression.upgradeBirdWithDiamonds(
      birdId,
      _diamonds,
      _birdUpgrades,
    );
    if (!res.ok) {
      final int deficit = math.max(0, cost - _diamonds);
      setState(() {
        _feedbackText =
            'Need $deficit More Diamonds To Upgrade $label To LV ${currentLv + 1} ($_diamonds/$cost).';
        _feedbackIsError = true;
      });
      return false;
    }
    widget.sfx?.play(GameSfx.milestone);
    setState(() {
      _diamonds = res.diamonds;
      _birdUpgrades = res.upgrades;
      _feedbackText =
          'Upgraded $label To LV ${res.newLevel} For $cost Diamonds!';
      _feedbackIsError = false;
    });
    _triggerUnlockHighlight(birdId);
    return true;
  }

  Future<void> _handleExchangeCoinsTap() async {
    if (_isExchangingCoins) return;
    if (_goldenCoins < CoinProgression.coinExchangeCost) {
      final int deficit = CoinProgression.coinExchangeCost - _goldenCoins;
      setState(() {
        _feedbackText =
            'Need $deficit More Gold Coins To Exchange For 1 Diamond ($_goldenCoins/${CoinProgression.coinExchangeCost}).';
        _feedbackIsError = true;
      });
      return;
    }

    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) {
        final int afterCoins =
            math.max(0, _goldenCoins - CoinProgression.coinExchangeCost);
        final int afterDiamonds =
            _diamonds + CoinProgression.coinExchangeRewardDiamonds;
        return Dialog(
          backgroundColor: Colors.transparent,
          elevation: 0,
          child: StaggeredEntrance3D(
            durationMs: 210,
            beginScale: 0.92,
            child: DimensionalCard3D(
              maxWidth: 360,
              borderRadius: 22,
              padding: const EdgeInsets.all(20),
              graphicsQuality: widget.graphicsQuality,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    'Currency Exchange',
                    style: TextStyle(
                      color: Color(0xFF0284C7),
                      fontSize: 10.5,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 1.0,
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Exchange Gold Coins',
                    style: TextStyle(
                      color: GameColors.brandNavy,
                      fontSize: 19,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 3),
                  const Text(
                    '100 Gold Coins = 1 Diamond',
                    style: TextStyle(
                      color: Color(0xFF64748B),
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [Color(0xFFFFFBEB), Color(0xFFF0F9FF)],
                      ),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: const Color(0xFFF59E0B).withValues(alpha: 0.5),
                      ),
                    ),
                    child: Column(
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              'Cost',
                              style: TextStyle(
                                color: Color(0xFF92400E),
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: const [
                                Text(
                                  '100 Gold Coins',
                                  style: TextStyle(
                                    color: Color(0xFFB45309),
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                                SizedBox(width: 4),
                                CoinIcon(size: 14),
                              ],
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              'Reward',
                              style: TextStyle(
                                color: Color(0xFF0369A1),
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: const [
                                Text(
                                  '+1 Diamond',
                                  style: TextStyle(
                                    color: Color(0xFF0284C7),
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                                SizedBox(width: 4),
                                DiamondIcon(size: 14),
                              ],
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              'After Exchange',
                              style: TextStyle(
                                color: Color(0xFF475569),
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            Text(
                              '$afterCoins Coins · $afterDiamonds Diamonds',
                              style: const TextStyle(
                                color: GameColors.brandNavy,
                                fontSize: 11.5,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: PressDepth3D(
                          child: Material(
                            color: Colors.transparent,
                            borderRadius: BorderRadius.circular(12),
                            child: InkWell(
                              onTap: () =>
                                  Navigator.of(dialogContext).pop(false),
                              borderRadius: BorderRadius.circular(12),
                              child: Container(
                                height: 44,
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  color: const Color(0xFFF1F5F9),
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: GameColors.panelBorder
                                        .withValues(alpha: 0.14),
                                  ),
                                  boxShadow: const [
                                    BoxShadow(
                                      color: Color(0xFFCBD5E1),
                                      offset: Offset(0, 3),
                                    ),
                                  ],
                                ),
                                child: const Text(
                                  'Cancel',
                                  style: TextStyle(
                                    color: GameColors.brandNavy,
                                    fontSize: 13,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: PressDepth3D(
                          child: Material(
                            color: Colors.transparent,
                            borderRadius: BorderRadius.circular(12),
                            child: InkWell(
                              onTap: () =>
                                  Navigator.of(dialogContext).pop(true),
                              borderRadius: BorderRadius.circular(12),
                              child: Container(
                                height: 44,
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  gradient: const LinearGradient(
                                    begin: Alignment.topCenter,
                                    end: Alignment.bottomCenter,
                                    colors: [
                                      Color(0xFF38BDF8),
                                      Color(0xFF0284C7),
                                    ],
                                  ),
                                  borderRadius: BorderRadius.circular(12),
                                  boxShadow: const [
                                    BoxShadow(
                                      color: Color(0xFF0369A1),
                                      offset: Offset(0, 3),
                                    ),
                                  ],
                                ),
                                child: const Text(
                                  'Confirm Exchange',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 13,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );

    if (confirmed != true || !mounted || _isExchangingCoins) return;
    _isExchangingCoins = true;
    try {
      final CoinExchangeResult res = widget.onExchangeCoinsForDiamond != null
          ? await widget.onExchangeCoinsForDiamond!()
          : CoinProgression.exchangeCoinsForDiamond(_goldenCoins, _diamonds);
      if (!mounted) return;
      if (!res.ok) {
        setState(() {
          _goldenCoins = res.goldenCoins;
          _diamonds = res.diamonds;
          _feedbackText =
              'Need ${res.deficit} More Gold Coins To Exchange For 1 Diamond (${res.goldenCoins}/${CoinProgression.coinExchangeCost}).';
          _feedbackIsError = true;
        });
        return;
      }
      widget.sfx?.play(GameSfx.milestone);
      setState(() {
        _goldenCoins = res.goldenCoins;
        _diamonds = res.diamonds;
        _feedbackText =
            'Exchanged 100 Gold Coins For 1 Diamond! New Balance: ${res.diamonds} Diamonds.';
        _feedbackIsError = false;
      });
    } finally {
      _isExchangingCoins = false;
    }
  }

  void _openBirdInspectDialog({
    BirdSkin? bird,
    PremiumBirdSkin? premiumSkin,
  }) {
    widget.sfx?.play(GameSfx.swoosh);
    showDialog<void>(
      context: context,
      builder: (BuildContext dialogContext) {
        return _BirdInspect3DDialog(
          bird: bird ?? BirdSkin.skyCap,
          premiumSkin: premiumSkin,
          diamonds: _diamonds,
          purchasedBirds: _purchasedBirds,
          birdUpgrades: _birdUpgrades,
          isEquipped: premiumSkin != null
              ? _currentPremiumSkin == premiumSkin
              : (_currentPremiumSkin == null && _currentBird == bird),
          onUnlock: () async {
            final bool ok = premiumSkin != null
                ? await _handlePurchasePremium(premiumSkin)
                : await _handlePurchaseGarageBird(bird!);
            if (ok && dialogContext.mounted) {
              Navigator.of(dialogContext).pop();
            }
          },
          onUpgrade: () async {
            final String id = premiumSkin?.name ?? bird!.name;
            final String lbl = premiumSkin?.label ?? bird!.label;
            final bool ok = await _handleUpgradeBird(id, lbl);
            if (ok && dialogContext.mounted) {
              Navigator.of(dialogContext).pop();
            }
          },
          onEquip: () {
            Navigator.of(dialogContext).pop();
            if (premiumSkin != null) {
              setState(() {
                _currentPremiumSkin = premiumSkin;
                _feedbackText = null;
              });
            } else if (bird != null) {
              setState(() {
                _currentBird = bird;
                _currentPremiumSkin = null;
                _feedbackText = null;
              });
            }
            Navigator.of(context).pop(_buildResult());
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final int totalPillars = widget.totalPillars;
    final int level = CoinProgression.levelFromTotalPillars(totalPillars);
    final String rankTitle = CoinProgression.rankTitleForLevel(level);
    final int intoLevel =
        CoinProgression.pillarsIntoCurrentLevel(totalPillars);
    final int span = CoinProgression.pillarsSpanForCurrentLevel(totalPillars);
    final int remainingPillars =
        CoinProgression.pillarsRemainingToNextLevel(totalPillars);
    final double levelProgress =
        CoinProgression.progressInCurrentLevel(totalPillars);

    final int unlockedMapsCount = GameMap.values
        .where((GameMap m) => CoinProgression.isMapUnlocked(m, _unlockedMaps))
        .length;
    final int unlockedGarageCount = BirdSkin.values
        .where((BirdSkin s) => CoinProgression.isBirdUnlocked(
              s,
              purchasedIds: _purchasedBirds,
            ))
        .length;
    final int unlockedShopCount = PremiumBirdSkin.values
        .where((PremiumBirdSkin s) =>
            CoinProgression.isPremiumSkinUnlocked(s, _purchasedBirds))
        .length;
    final int totalBirdsCount =
        BirdSkin.values.length + PremiumBirdSkin.values.length;

    final List<GameMap> visibleMaps = _filteredMaps;
    final List<BirdSkin> visibleGarageBirds = BirdSkin.values
        .where((BirdSkin s) => _rarityFilter == null || s.rarity == _rarityFilter)
        .toList();
    final BirdSkin recommended = _currentMap.recommendedBird;

    return Scaffold(
      backgroundColor: const Color(0xFFEEF7FF),
      body: Stack(
        fit: StackFit.expand,
        children: [
          DecoratedBox(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0xFFE6F3FF), Color(0xFFF6FBFF)],
              ),
            ),
            child: Ambient3DBackdrop(
              graphicsQuality: widget.graphicsQuality,
            ),
          ),
          SafeArea(
            child: Column(
              children: [
                // 3D Satin Header
                Container(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Colors.white, Color(0xFFF8FBFF)],
                    ),
                    border: Border(
                      bottom: BorderSide(
                        color: GameColors.panelBorder.withValues(alpha: 0.14),
                        width: 1.5,
                      ),
                    ),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x180F2744),
                        offset: Offset(0, 5),
                        blurRadius: 14,
                      ),
                    ],
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        children: [
                          PressDepth3D(
                            child: Material(
                              color: Colors.transparent,
                              borderRadius: BorderRadius.circular(12),
                              child: InkWell(
                                onTap: () =>
                                    Navigator.of(context).pop(_buildResult()),
                                borderRadius: BorderRadius.circular(12),
                                child: Container(
                                  constraints:
                                      const BoxConstraints(minHeight: 44),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 10,
                                  ),
                                  decoration: BoxDecoration(
                                    gradient: const LinearGradient(
                                      begin: Alignment.topCenter,
                                      end: Alignment.bottomCenter,
                                      colors: [Colors.white, Color(0xFFF1F5F9)],
                                    ),
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                      color: GameColors.panelBorder
                                          .withValues(alpha: 0.16),
                                    ),
                                    boxShadow: const [
                                      BoxShadow(
                                        color: Color(0xFFCBD5E1),
                                        offset: Offset(0, 2),
                                      ),
                                    ],
                                  ),
                                  child: const Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        Icons.arrow_back_rounded,
                                        size: 18,
                                        color: GameColors.brandNavy,
                                      ),
                                      SizedBox(width: 4),
                                      Text(
                                        'Back',
                                        style: TextStyle(
                                          color: GameColors.brandNavy,
                                          fontSize: 13,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                    ],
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
                                const Text(
                                  'Store',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: GameColors.brandNavy,
                                    fontSize: 17,
                                    fontWeight: FontWeight.w900,
                                    letterSpacing: 0.7,
                                  ),
                                ),
                                Text(
                                  '$unlockedMapsCount/${GameMap.values.length} Maps · ${unlockedGarageCount + unlockedShopCount}/$totalBirdsCount Birds',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: Color(0xFF475569),
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 9,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [
                                  Color(0xFFFFFBEB),
                                  Color(0xFFFEF3C7),
                                ],
                              ),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: const Color(0xFFF59E0B)
                                    .withValues(alpha: 0.5),
                                width: 1.2,
                              ),
                              boxShadow: const [
                                BoxShadow(
                                  color: Color(0x28D97706),
                                  offset: Offset(0, 2),
                                ),
                              ],
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const CoinIcon(size: 14),
                                const SizedBox(width: 4),
                                AnimatedMetricText(
                                  value: _goldenCoins,
                                  style: const TextStyle(
                                    color: Color(0xFF92400E),
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 6,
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
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: const Color(0xFF0284C7)
                                    .withValues(alpha: 0.45),
                                width: 1.2,
                              ),
                              boxShadow: const [
                                BoxShadow(
                                  color: Color(0x280284C7),
                                  offset: Offset(0, 2),
                                ),
                              ],
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const DiamondIcon(size: 15),
                                const SizedBox(width: 4),
                                AnimatedMetricText(
                                  value: _diamonds,
                                  style: const TextStyle(
                                    color: Color(0xFF0369A1),
                                    fontSize: 14,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      // Compact Gold Coin -> Diamond Exchange Strip
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 11,
                          vertical: 7,
                        ),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            begin: Alignment.centerLeft,
                            end: Alignment.centerRight,
                            colors: [Color(0xFFFFFBEB), Color(0xFFF0F9FF)],
                          ),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: const Color(0xFFF59E0B)
                                .withValues(alpha: 0.4),
                          ),
                        ),
                        child: Row(
                          children: [
                            const CoinIcon(size: 14),
                            const SizedBox(width: 4),
                            const Expanded(
                              child: Text(
                                '100 Gold Coins = 1 Diamond',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: GameColors.brandNavy,
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            PressDepth3D(
                              enabled: !_isExchangingCoins,
                              child: Material(
                                color: Colors.transparent,
                                borderRadius: BorderRadius.circular(9),
                                child: InkWell(
                                  onTap: _isExchangingCoins
                                      ? null
                                      : _handleExchangeCoinsTap,
                                  borderRadius: BorderRadius.circular(9),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 5,
                                    ),
                                    decoration: BoxDecoration(
                                      gradient: _goldenCoins >=
                                              CoinProgression.coinExchangeCost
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
                                                Color(0xFFE2E8F0),
                                              ],
                                            ),
                                      borderRadius: BorderRadius.circular(9),
                                      boxShadow: [
                                        BoxShadow(
                                          color: _goldenCoins >=
                                                  CoinProgression
                                                      .coinExchangeCost
                                              ? const Color(0xFF0369A1)
                                              : const Color(0xFFCBD5E1),
                                          offset: const Offset(0, 2),
                                        ),
                                      ],
                                    ),
                                    child: Text(
                                      _isExchangingCoins
                                          ? 'Exchanging...'
                                          : 'Exchange',
                                      style: TextStyle(
                                        color: _goldenCoins >=
                                                CoinProgression.coinExchangeCost
                                            ? Colors.white
                                            : const Color(0xFF475569),
                                        fontSize: 11,
                                        fontWeight: FontWeight.w900,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 10),
                      // Main Segmented 3D Store Tabs: Maps | Birds
                      Container(
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          color: const Color(0xFFE9F0F8),
                          borderRadius: BorderRadius.circular(13),
                          border: Border.all(
                            color: GameColors.panelBorder.withValues(alpha: 0.14),
                          ),
                        ),
                        child: Row(
                          children: [
                            _buildStoreTabButton(
                              StoreTab.maps,
                              'Maps ($unlockedMapsCount/${GameMap.values.length})',
                            ),
                            const SizedBox(width: 4),
                            _buildStoreTabButton(
                              StoreTab.birds,
                              'Birds (${unlockedGarageCount + unlockedShopCount}/$totalBirdsCount)',
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 10),
                      if (_storeTab == StoreTab.maps) ...[
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [Color(0xFFF8FBFF), Color(0xFFF1F5F9)],
                            ),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color:
                                  GameColors.panelBorder.withValues(alpha: 0.14),
                            ),
                          ),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 7,
                                          vertical: 2,
                                        ),
                                        decoration: BoxDecoration(
                                          gradient: const LinearGradient(
                                            colors: [
                                              Color(0xFF1E3A8A),
                                              GameColors.brandNavy,
                                            ],
                                          ),
                                          borderRadius:
                                              BorderRadius.circular(6),
                                        ),
                                        child: Text(
                                          'LV $level',
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 11,
                                            fontWeight: FontWeight.w900,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 7),
                                      Text(
                                        rankTitle,
                                        style: const TextStyle(
                                          color: GameColors.brandNavy,
                                          fontSize: 12,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                    ],
                                  ),
                                  Text(
                                    '$intoLevel/$span Pillars ($remainingPillars To LV ${level + 1})',
                                    style: const TextStyle(
                                      color: Color(0xFF475569),
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 5),
                              Container(
                                height: 7,
                                decoration: BoxDecoration(
                                  color: const Color(0xFFE2E8F0),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(6),
                                  child: FractionallySizedBox(
                                    alignment: Alignment.centerLeft,
                                    widthFactor:
                                        levelProgress.clamp(0.03, 1.0),
                                    child: const DecoratedBox(
                                      decoration: BoxDecoration(
                                        gradient: LinearGradient(
                                          colors: [
                                            Color(0xFF38BDF8),
                                            Color(0xFF0284C7),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 8),
                        SizedBox(
                          height: 36,
                          child: ListView(
                            scrollDirection: Axis.horizontal,
                            children: [
                              _FilterChipButton(
                                label: 'All (100)',
                                active: _mapFilterMode == null,
                                onTap: () =>
                                    setState(() => _mapFilterMode = null),
                              ),
                              const SizedBox(width: 6),
                              _FilterChipButton(
                                label: 'Unlocked ($unlockedMapsCount)',
                                active: _mapFilterMode == 'unlocked',
                                onTap: () => setState(
                                    () => _mapFilterMode = 'unlocked'),
                              ),
                              for (final MapTier tier in MapTier.values) ...[
                                const SizedBox(width: 6),
                                _FilterChipButton(
                                  label: tier.label,
                                  active: _mapFilterMode == tier.name,
                                  onTap: () => setState(
                                    () => _mapFilterMode = tier.name,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ] else ...[
                        Align(
                          alignment: Alignment.centerLeft,
                          child: Text(
                            'Map #${_currentMap.stageNumber} ${_currentMap.label} · Best Match: ${recommended.label}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Color(0xFF166534),
                              fontSize: 11.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Container(
                          padding: const EdgeInsets.all(4),
                          decoration: BoxDecoration(
                            color: const Color(0xFFE9F0F8),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color:
                                  GameColors.panelBorder.withValues(alpha: 0.12),
                            ),
                          ),
                          child: Row(
                            children: [
                              _buildBirdSectionButton(
                                _BirdsSectionTab.all,
                                'All Birds',
                              ),
                              const SizedBox(width: 4),
                              _buildBirdSectionButton(
                                _BirdsSectionTab.shop,
                                'Elite Shop',
                              ),
                              const SizedBox(width: 4),
                              _buildBirdSectionButton(
                                _BirdsSectionTab.garage,
                                'Fleet',
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 8),
                        SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Row(
                            children: [
                              _buildRarityChip(
                                label: 'All Rarities',
                                selected: _rarityFilter == null,
                                color: GameColors.brandNavy,
                                bgColor: const Color(0xFFF1F5F9),
                                borderColor: GameColors.panelBorder
                                    .withValues(alpha: 0.14),
                                onTap: () =>
                                    setState(() => _rarityFilter = null),
                              ),
                              for (final BirdRarity r in BirdRarity.values) ...[
                                const SizedBox(width: 6),
                                _buildRarityChip(
                                  label: r.label,
                                  selected: _rarityFilter == r,
                                  color: r.color,
                                  bgColor: r.bgColor,
                                  borderColor: r.borderColor,
                                  onTap: () => setState(() => _rarityFilter = r),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),

                if (_feedbackText != null)
                  Container(
                    width: double.infinity,
                    margin: const EdgeInsets.fromLTRB(16, 10, 16, 0),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 9,
                    ),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: _feedbackIsError
                            ? const [Color(0xFF1E3A8A), GameColors.brandNavy]
                            : const [Color(0xFF38BDF8), Color(0xFF0284C7)],
                      ),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.45),
                      ),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x280F2744),
                          blurRadius: 12,
                          offset: Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          _feedbackIsError
                              ? Icons.info_outline_rounded
                              : Icons.auto_awesome_rounded,
                          color: Colors.white,
                          size: 16,
                        ),
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            _feedbackText!,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                Expanded(
                  child: _storeTab == StoreTab.maps
                      ? _buildMapsGrid(visibleMaps)
                      : _buildBirdsCatalog(visibleGarageBirds),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStoreTabButton(StoreTab tab, String label) {
    final bool active = _storeTab == tab;
    return Expanded(
      child: PressDepth3D(
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(9),
          child: InkWell(
            onTap: () => setState(() {
              _storeTab = tab;
              _feedbackText = null;
            }),
            borderRadius: BorderRadius.circular(9),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              constraints: const BoxConstraints(minHeight: 40),
              alignment: Alignment.center,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                gradient: active
                    ? const LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [Color(0xFF1E3A8A), GameColors.brandNavy],
                      )
                    : null,
                borderRadius: BorderRadius.circular(9),
                boxShadow: active
                    ? const [
                        BoxShadow(
                          color: Color(0x300F2744),
                          blurRadius: 6,
                          offset: Offset(0, 2),
                        ),
                      ]
                    : null,
              ),
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: active ? Colors.white : GameColors.brandNavy,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBirdSectionButton(_BirdsSectionTab tab, String label) {
    final bool active = _birdsSectionTab == tab;
    return Expanded(
      child: PressDepth3D(
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(8),
          child: InkWell(
            onTap: () => setState(() => _birdsSectionTab = tab),
            borderRadius: BorderRadius.circular(8),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              constraints: const BoxConstraints(minHeight: 34),
              alignment: Alignment.center,
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
              decoration: BoxDecoration(
                gradient: active
                    ? const LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [Color(0xFF1E3A8A), GameColors.brandNavy],
                      )
                    : null,
                borderRadius: BorderRadius.circular(8),
                boxShadow: active
                    ? const [
                        BoxShadow(
                          color: Color(0x280F2744),
                          blurRadius: 4,
                          offset: Offset(0, 2),
                        ),
                      ]
                    : null,
              ),
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: active ? Colors.white : GameColors.brandNavy,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildRarityChip({
    required String label,
    required bool selected,
    required Color color,
    required Color bgColor,
    required Color borderColor,
    required VoidCallback onTap,
  }) {
    return PressDepth3D(
      child: Material(
        color: selected ? color : bgColor,
        borderRadius: BorderRadius.circular(9),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(9),
          child: Container(
            constraints: const BoxConstraints(minHeight: 32),
            alignment: Alignment.center,
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(9),
              border: Border.all(color: selected ? color : borderColor),
              boxShadow: selected
                  ? [
                      BoxShadow(
                        color: color.withValues(alpha: 0.3),
                        offset: const Offset(0, 2),
                      ),
                    ]
                  : null,
            ),
            child: Text(
              label,
              style: TextStyle(
                color: selected ? Colors.white : color,
                fontSize: 11,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildMapsGrid(List<GameMap> visibleMaps) {
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final int crossAxisCount = constraints.maxWidth >= 760
            ? 3
            : (constraints.maxWidth >= 460 ? 2 : 1);
        final double aspectRatio = crossAxisCount == 1 ? 1.32 : 0.82;
        return GridView.builder(
          padding: const EdgeInsets.all(14),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: crossAxisCount,
            crossAxisSpacing: 14,
            mainAxisSpacing: 14,
            childAspectRatio: aspectRatio,
          ),
          itemCount: visibleMaps.length,
          itemBuilder: (BuildContext context, int index) {
            final GameMap map = visibleMaps[index];
            final bool unlocked =
                CoinProgression.isMapUnlocked(map, _unlockedMaps);
            final bool selected = unlocked && map.id == _currentMap.id;
            final bool isJustUnlocked = _justUnlockedId == map.id;
            final bool birdMatches = map.recommendedBird == _currentBird;
            final int price = map.diamondPrice;
            const int minPrice = 0;
            final bool canAfford = _diamonds >= price;
            final int deficit = math.max(minPrice, price - _diamonds);
            final double unlockProgress =
                price <= 0 ? 1.0 : (_diamonds / price).clamp(0.0, 1.0);

            return AnimatedScale(
              scale: isJustUnlocked ? 1.03 : 1.0,
              duration: const Duration(milliseconds: 280),
              curve: Curves.easeOutBack,
              child: Material(
                color: Colors.transparent,
                borderRadius: BorderRadius.circular(18),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 250),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: selected
                          ? <Color>[Colors.white, const Color(0xFFF0F9FF)]
                          : <Color>[Colors.white, const Color(0xFFF8FBFF)],
                    ),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: isJustUnlocked
                          ? const Color(0xFF0284C7)
                          : (selected
                              ? GameColors.accentSky
                              : GameColors.panelBorder.withValues(alpha: 0.16)),
                      width: isJustUnlocked || selected ? 2.2 : 1.2,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: isJustUnlocked
                            ? const Color(0xFF0284C7).withValues(alpha: 0.35)
                            : (selected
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
                      Expanded(
                        flex: 5,
                        child: ClipRRect(
                          borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(16),
                          ),
                          child: Stack(
                            fit: StackFit.expand,
                            children: [
                              CustomPaint(
                                painter: _StoreMapPreviewPainter(
                                  map: map,
                                  anim: _previewController,
                                  highQuality: widget.graphicsQuality !=
                                      GraphicsQuality.low,
                                ),
                              ),
                              Positioned(
                                top: 8,
                                left: 8,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 3,
                                  ),
                                  decoration: BoxDecoration(
                                    color: GameColors.brandNavy
                                        .withValues(alpha: 0.85),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    'Stage #${map.stageNumber}',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w900,
                                    ),
                                  ),
                                ),
                              ),
                              Positioned(
                                bottom: 8,
                                left: 8,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 7,
                                    vertical: 2.5,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.black.withValues(alpha: 0.56),
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Text(
                                    map.traitLabel,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 9.5,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                              ),
                              if (!unlocked)
                                Container(
                                  color: GameColors.brandNavy
                                      .withValues(alpha: 0.45),
                                  alignment: Alignment.center,
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 6,
                                    ),
                                    decoration: BoxDecoration(
                                      color: GameColors.brandNavy
                                          .withValues(alpha: 0.92),
                                      borderRadius: BorderRadius.circular(12),
                                      border: Border.all(
                                        color: Colors.white
                                            .withValues(alpha: 0.4),
                                      ),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        const Icon(
                                          Icons.lock_rounded,
                                          color: Colors.white,
                                          size: 16,
                                        ),
                                        const SizedBox(width: 5),
                                        Text(
                                          '$price',
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 12,
                                            fontWeight: FontWeight.w900,
                                          ),
                                        ),
                                        const SizedBox(width: 3),
                                        const DiamondIcon(size: 12),
                                      ],
                                    ),
                                  ),
                                ),
                              if (selected)
                                Positioned(
                                  top: 8,
                                  right: 8,
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 3,
                                    ),
                                    decoration: BoxDecoration(
                                      color: GameColors.accentSky,
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: const Text(
                                      'Selected',
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontSize: 10,
                                        fontWeight: FontWeight.w900,
                                      ),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Expanded(
                                  child: Text(
                                    map.label,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: GameColors.brandNavy,
                                      fontSize: 14.5,
                                      fontWeight: FontWeight.w900,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 6),
                                if (price == 0 || unlocked)
                                  Text(
                                    price == 0 ? 'Starter' : 'Unlocked',
                                    style: TextStyle(
                                      color: unlocked
                                          ? const Color(0xFF10B981)
                                          : const Color(0xFF64748B),
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w900,
                                    ),
                                  )
                                else
                                  Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        '$price',
                                        style: TextStyle(
                                          color: canAfford
                                              ? const Color(0xFF0284C7)
                                              : const Color(0xFF64748B),
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.w900,
                                        ),
                                      ),
                                      const SizedBox(width: 3),
                                      const DiamondIcon(size: 11.5),
                                    ],
                                  ),
                              ],
                            ),
                            const SizedBox(height: 3),
                            Text(
                              '${map.biomeName} · ${map.description}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Color(0xFF64748B),
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 5),
                            Text(
                              birdMatches
                                  ? '★ Best Match: ${map.recommendedBird.label}'
                                  : 'Best Bird: ${map.recommendedBird.label}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: birdMatches
                                    ? const Color(0xFF15803D)
                                    : const Color(0xFF334155),
                                fontSize: 10.5,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 7),
                            if (!unlocked) ...[
                              ClipRRect(
                                borderRadius: BorderRadius.circular(5),
                                child: LinearProgressIndicator(
                                  value: unlockProgress,
                                  minHeight: 5,
                                  backgroundColor: const Color(0xFFE2E8F0),
                                  valueColor:
                                      const AlwaysStoppedAnimation<Color>(
                                    Color(0xFF0284C7),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 6),
                              PressDepth3D(
                                child: Material(
                                  color: Colors.transparent,
                                  borderRadius: BorderRadius.circular(10),
                                  child: InkWell(
                                    onTap: () => _handleMapAction(map),
                                    borderRadius: BorderRadius.circular(10),
                                    child: Container(
                                      constraints:
                                          const BoxConstraints(minHeight: 44),
                                      width: double.infinity,
                                      padding: const EdgeInsets.symmetric(
                                          vertical: 8),
                                      alignment: Alignment.center,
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
                                        borderRadius: BorderRadius.circular(10),
                                        border: canAfford
                                            ? Border.all(
                                                color: const Color(0xFF7DD3FC)
                                                    .withValues(alpha: 0.7),
                                              )
                                            : Border.all(
                                                color: GameColors.panelBorder
                                                    .withValues(alpha: 0.14),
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
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        children: [
                                          Flexible(
                                            child: Text(
                                              canAfford
                                                  ? 'Unlock · $price'
                                                  : 'Need $deficit More',
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: TextStyle(
                                                color: canAfford
                                                    ? Colors.white
                                                    : const Color(0xFF64748B),
                                                fontSize: 11.5,
                                                fontWeight: FontWeight.w900,
                                              ),
                                            ),
                                          ),
                                          const SizedBox(width: 4),
                                          const DiamondIcon(size: 11.5),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ] else
                              PressDepth3D(
                                child: Material(
                                  color: Colors.transparent,
                                  borderRadius: BorderRadius.circular(10),
                                  child: InkWell(
                                    onTap: () => _handleMapAction(map),
                                    borderRadius: BorderRadius.circular(10),
                                    child: Container(
                                      constraints:
                                          const BoxConstraints(minHeight: 44),
                                      width: double.infinity,
                                      padding: const EdgeInsets.symmetric(
                                          vertical: 8),
                                      alignment: Alignment.center,
                                      decoration: BoxDecoration(
                                        gradient: selected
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
                                        borderRadius: BorderRadius.circular(10),
                                        boxShadow: [
                                          BoxShadow(
                                            color: selected
                                                ? const Color(0xFF0A1628)
                                                : GameColors.accentSkyDark,
                                            offset: const Offset(0, 3),
                                          ),
                                        ],
                                      ),
                                      child: Text(
                                        selected
                                            ? 'Selected · Play'
                                            : 'Select Map',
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
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildBirdsCatalog(List<BirdSkin> visibleGarageBirds) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (_birdsSectionTab == _BirdsSectionTab.all ||
              _birdsSectionTab == _BirdsSectionTab.shop) ...[
            BirdShop(
              diamonds: _diamonds,
              purchasedBirds: _purchasedBirds,
              selectedPremiumSkin: _currentPremiumSkin,
              shopFeedback:
                  (!_feedbackIsError && _feedbackText != null) ? _feedbackText : null,
              rarityFilter: _rarityFilter,
              birdUpgrades: _birdUpgrades,
              justUnlockedId: _justUnlockedId,
              onPurchasePremiumSkin: _handlePurchasePremium,
              onUpgradePremiumSkin: (PremiumBirdSkin skin) =>
                  _handleUpgradeBird(skin.name, skin.label),
              onInspectSkin: (PremiumBirdSkin skin) =>
                  _openBirdInspectDialog(premiumSkin: skin),
              onSelectPremiumSkin: (PremiumBirdSkin skin) {
                setState(() {
                  _currentPremiumSkin = skin;
                  _feedbackText = null;
                });
                Navigator.of(context).pop(_buildResult());
              },
            ),
            if (_birdsSectionTab == _BirdsSectionTab.all)
              const SizedBox(height: 20),
          ],
          if ((_birdsSectionTab == _BirdsSectionTab.all ||
                  _birdsSectionTab == _BirdsSectionTab.garage) &&
              visibleGarageBirds.isNotEmpty) ...[
            const Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Biome Fleet',
                  style: TextStyle(
                    color: GameColors.brandNavy,
                    fontSize: 15,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 0.4,
                  ),
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Unlock Permanently With ',
                      style: TextStyle(
                        color: Color(0xFF64748B),
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    DiamondIcon(size: 11),
                    SizedBox(width: 3),
                    Text(
                      'Diamonds',
                      style: TextStyle(
                        color: Color(0xFF64748B),
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 10),
            LayoutBuilder(
              builder: (BuildContext context, BoxConstraints constraints) {
                final bool twoCol = constraints.maxWidth >= 680;
                final List<Widget> cards = visibleGarageBirds
                    .map((BirdSkin skin) => _buildGarageCard(skin: skin))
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
        ],
      ),
    );
  }

  Widget _buildGarageCard({required BirdSkin skin}) {
    final bool unlocked = CoinProgression.isBirdUnlocked(
      skin,
      purchasedIds: _purchasedBirds,
    );
    final int upgradeLevel =
        CoinProgression.birdUpgradeLevelFor(skin.name, _birdUpgrades);
    final ActiveBirdProfile resolved = ActiveBirdProfile.resolve(
      skin,
      null,
      upgradeLevel,
    );
    final int upgradeCost = CoinProgression.birdUpgradeCost(upgradeLevel);
    final bool isMaxUpgrade =
        upgradeLevel >= CoinProgression.maxBirdUpgradeLevel;
    final bool canUpgrade =
        unlocked && !isMaxUpgrade && _diamonds >= upgradeCost;

    final bool selected =
        unlocked && _currentPremiumSkin == null && skin == _currentBird;
    final bool isMapBest = skin == _currentMap.recommendedBird;
    final int price = skin.diamondPrice;
    final bool canAfford = _diamonds >= price;
    final int deficit = math.max(0, price - _diamonds);
    final double progress =
        price <= 0 ? 1.0 : (_diamonds / price).clamp(0.0, 1.0);

    final double glideScore =
        ((1.15 - resolved.gravityScale) / 0.45).clamp(0.25, 1.0);
    final double speedScore =
        ((resolved.speedScale - 0.85) / 0.40).clamp(0.25, 1.0);
    final double agilityScore =
        ((1.05 - resolved.hitRadiusScale) / 0.32).clamp(0.25, 1.0);
    final double magnetScore =
        ((resolved.coinMagnetScale - 0.85) / 1.30).clamp(0.25, 1.0);

    final bool isJustUnlocked = _justUnlockedId == skin.name;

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
            colors: selected
                ? <Color>[Colors.white, const Color(0xFFF0F9FF)]
                : <Color>[Colors.white, const Color(0xFFF8FBFF)],
          ),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: isJustUnlocked
                ? const Color(0xFF0284C7)
                : (selected
                    ? GameColors.accentSky
                    : (isMapBest
                        ? const Color(0xFF22C55E)
                        : GameColors.panelBorder.withValues(alpha: 0.16))),
            width: isJustUnlocked || selected || isMapBest ? 2.2 : 1.2,
          ),
          boxShadow: [
            BoxShadow(
              color: isJustUnlocked
                  ? const Color(0xFF0284C7).withValues(alpha: 0.35)
                  : (selected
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
                        onTap: () => _openBirdInspectDialog(bird: skin),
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
                                skin: skin,
                                phaseOffset: skin.index * 0.8,
                              ),
                              Positioned(
                                right: 3,
                                bottom: 3,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 4,
                                    vertical: 1,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.white.withValues(alpha: 0.94),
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
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: skin.rarity.bgColor,
                              borderRadius: BorderRadius.circular(6),
                              border:
                                  Border.all(color: skin.rarity.borderColor),
                            ),
                            child: Text(
                              skin.rarity.label,
                              style: TextStyle(
                                color: skin.rarity.color,
                                fontSize: 10,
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
                              '${skin.role} · ${skin.homeBiomeName}',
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
                          if (price == 0 || unlocked)
                            Text(
                              price == 0
                                  ? (upgradeLevel > 0
                                      ? 'Starter · LV $upgradeLevel'
                                      : 'Starter')
                                  : (upgradeLevel > 0
                                      ? 'Unlocked · LV $upgradeLevel'
                                      : 'Unlocked'),
                              style: const TextStyle(
                                color: GameColors.pipeMid,
                                fontSize: 12,
                                fontWeight: FontWeight.w900,
                              ),
                            )
                          else
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  '$price',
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
                      if (isMapBest) ...[
                        const SizedBox(height: 2),
                        Text(
                          '★ Best Match For ${_currentMap.label}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Color(0xFF15803D),
                            fontSize: 10.5,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 7),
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
                  child: _StoreStatBar(
                    label: 'Glide',
                    value: glideScore,
                    color: const Color(0xFF0EA5E9),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _StoreStatBar(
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
                  child: _StoreStatBar(
                    label: 'Agility',
                    value: agilityScore,
                    color: const Color(0xFF10B981),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _StoreStatBar(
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
            const SizedBox(height: 8),
            if (!unlocked) ...[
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
                    onTap: () => _handlePurchaseGarageBird(skin),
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
                                    .withValues(alpha: 0.14),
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
                                  ? 'Unlock · $price'
                                  : 'Need $deficit More ($_diamonds/$price)',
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
                          onTap: () {
                            setState(() {
                              _currentBird = skin;
                              _currentPremiumSkin = null;
                              _feedbackText = null;
                            });
                            Navigator.of(context).pop(_buildResult());
                          },
                          borderRadius: BorderRadius.circular(12),
                          child: Container(
                            constraints: const BoxConstraints(minHeight: 44),
                            alignment: Alignment.center,
                            padding: const EdgeInsets.symmetric(vertical: 10),
                            decoration: BoxDecoration(
                              gradient: selected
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
                                  color: selected
                                      ? const Color(0xFF0A1628)
                                      : GameColors.accentSkyDark,
                                  offset: const Offset(0, 3),
                                ),
                              ],
                            ),
                            child: Text(
                              selected ? 'Equipped · Fly' : 'Select Bird',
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
                  const SizedBox(width: 8),
                  PressDepth3D(
                    enabled: !isMaxUpgrade,
                    child: Material(
                      color: Colors.transparent,
                      borderRadius: BorderRadius.circular(12),
                      child: InkWell(
                        onTap: isMaxUpgrade
                            ? null
                            : () => _handleUpgradeBird(skin.name, skin.label),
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
              ),
          ],
        ),
      ),
    );
  }
}

class _FilterChipButton extends StatelessWidget {
  const _FilterChipButton({
    required this.label,
    required this.active,
    required this.onTap,
  });

  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return PressDepth3D(
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(10),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(10),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              gradient: active
                  ? const LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Color(0xFF1E3A8A), GameColors.brandNavy],
                    )
                  : const LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Colors.white, Color(0xFFF1F5F9)],
                    ),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: active
                    ? GameColors.brandNavy
                    : GameColors.panelBorder.withValues(alpha: 0.16),
              ),
              boxShadow: [
                BoxShadow(
                  color: active
                      ? const Color(0xFF0A1628)
                      : const Color(0x220F2744),
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Text(
              label,
              style: TextStyle(
                color: active ? Colors.white : GameColors.brandNavy,
                fontSize: 11,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _StoreStatBar extends StatelessWidget {
  const _StoreStatBar({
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

class _StoreMapPreviewPainter extends CustomPainter {
  const _StoreMapPreviewPainter({
    required this.map,
    required this.anim,
    this.highQuality = true,
  }) : super(repaint: anim);

  final GameMap map;
  final Animation<double> anim;
  final bool highQuality;

  @override
  void paint(Canvas canvas, Size size) {
    final double pulse = 1.0 + 0.12 * math.sin(anim.value * math.pi * 2.0);
    final Rect fullRect = Offset.zero & size;
    canvas.drawRect(
      fullRect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: map.skyBaseColors,
        ).createShader(fullRect),
    );

    if (map.hasAurora) {
      final Path aurora = Path()
        ..moveTo(0, size.height * 0.26)
        ..quadraticBezierTo(
          size.width * 0.28,
          size.height * 0.12,
          size.width * 0.54,
          size.height * 0.28,
        )
        ..quadraticBezierTo(
          size.width * 0.80,
          size.height * 0.42,
          size.width,
          size.height * 0.18,
        )
        ..lineTo(size.width, size.height * 0.36)
        ..quadraticBezierTo(
          size.width * 0.78,
          size.height * 0.56,
          size.width * 0.52,
          size.height * 0.40,
        )
        ..quadraticBezierTo(
          size.width * 0.25,
          size.height * 0.26,
          0,
          size.height * 0.40,
        )
        ..close();
      canvas.drawPath(
        aurora,
        Paint()..color = map.swatchSecondary.withValues(alpha: 0.28),
      );
    }

    if (map.hasRainbow) {
      canvas.drawArc(
        Rect.fromCircle(
          center: Offset(size.width * 0.52, size.height * 0.84),
          radius: size.width * 0.40,
        ),
        math.pi * 1.08,
        math.pi * 0.84,
        false,
        Paint()
          ..color = const Color(0x44FDE047)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 6.0,
      );
    }

    final double cx = size.width * map.celestialX;
    final double cy = size.height * (0.14 + 0.54 * map.celestialY);
    final double cr = 13.0 * map.celestialScale;
    final Offset cPos = Offset(cx, cy);
    if (map.celestialTheme == CelestialTheme.volcanicEclipse) {
      canvas.drawCircle(
        cPos,
        cr * 1.15,
        Paint()..color = const Color(0x72FB923C),
      );
      canvas.drawCircle(
        cPos,
        cr * 0.85,
        Paint()..color = const Color(0xFF1C0A12),
      );
      canvas.drawCircle(
        cPos,
        cr * 0.85,
        Paint()
          ..color = const Color(0xFFFDBA74)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.0,
      );
    } else if (map.celestialTheme == CelestialTheme.auroraNight) {
      final Path full = Path()..addOval(Rect.fromCircle(center: cPos, radius: cr));
      final Path cut = Path()
        ..addOval(
          Rect.fromCircle(
            center: cPos + Offset(cr * 0.42, -cr * 0.2),
            radius: cr * 0.82,
          ),
        );
      canvas.drawPath(
        Path.combine(PathOperation.difference, full, cut),
        Paint()..color = const Color(0xFFEEF2FF),
      );
    } else {
      canvas.drawCircle(
        cPos,
        cr * 1.45 * pulse,
        Paint()..color = map.swatchSecondary.withValues(alpha: 0.28),
      );
      canvas.drawCircle(cPos, cr, Paint()..color = map.cloudFill);
    }

    if (map.hasRingedPlanet) {
      final Offset pPos = Offset(size.width - cx * 0.65, size.height * 0.22);
      canvas.drawCircle(
        pPos,
        9.0,
        Paint()..color = map.swatchSecondary.withValues(alpha: 0.85),
      );
      canvas.drawOval(
        Rect.fromCenter(center: pPos, width: 32, height: 8),
        Paint()
          ..color = const Color(0xB2FFFFFF)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5,
      );
    }

    if (highQuality) {
      final Paint cloudPaint = Paint()
        ..color = map.cloudFill.withValues(alpha: 0.55);
      final double driftA = ((anim.value + 0.15) % 1.0) * (size.width + 60) - 30;
      final double driftB = ((anim.value + 0.65) % 1.0) * (size.width + 60) - 30;
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: Offset(driftA, size.height * 0.28),
            width: 42,
            height: 12,
          ),
          const Radius.circular(6),
        ),
        cloudPaint,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: Offset(driftB, size.height * 0.44),
            width: 32,
            height: 9,
          ),
          const Radius.circular(5),
        ),
        cloudPaint,
      );
    }

    final Path backHill = _buildBackTerrainPath(size);
    canvas.drawPath(backHill, Paint()..color = map.hillBack);

    if (map.terrainStyle == TerrainStyle.floatingIslands) {
      final Paint islandPaint = Paint()..color = map.hillBack;
      canvas.drawPath(
        Path()
          ..moveTo(size.width * 0.09, size.height * 0.36)
          ..lineTo(size.width * 0.32, size.height * 0.36)
          ..lineTo(size.width * 0.27, size.height * 0.48)
          ..lineTo(size.width * 0.14, size.height * 0.46)
          ..close(),
        islandPaint,
      );
      canvas.drawPath(
        Path()
          ..moveTo(size.width * 0.52, size.height * 0.28)
          ..lineTo(size.width * 0.77, size.height * 0.28)
          ..lineTo(size.width * 0.71, size.height * 0.42)
          ..lineTo(size.width * 0.58, size.height * 0.40)
          ..close(),
        islandPaint,
      );
    }

    final Path frontHill = _buildFrontTerrainPath(size);
    canvas.drawPath(frontHill, Paint()..color = map.hillFront);

    if (map.atmosphereKind == AtmosphereKind.rainShowers ||
        map.atmosphereKind == AtmosphereKind.neonDataRain) {
      final Paint streakPaint = Paint()
        ..color = const Color(0x8CFFFFFF)
        ..strokeWidth = 1.4;
      for (final double rx in <double>[0.18, 0.39, 0.64, 0.88]) {
        final double x = size.width * rx;
        canvas.drawLine(
          Offset(x, size.height * 0.16),
          Offset(x - 6, size.height * 0.30),
          streakPaint,
        );
      }
    } else if (map.atmosphereKind == AtmosphereKind.snowfall ||
        map.atmosphereKind == AtmosphereKind.abyssBubbles ||
        map.atmosphereKind == AtmosphereKind.volcanicEmbers ||
        map.atmosphereKind == AtmosphereKind.fireflies) {
      final Color dotColor =
          map.atmosphereKind == AtmosphereKind.volcanicEmbers
              ? const Color(0xCCFB923C)
              : (map.atmosphereKind == AtmosphereKind.fireflies
                  ? const Color(0xCCFDE047)
                  : const Color(0xCCFFFFFF));
      final Paint dotPaint = Paint()..color = dotColor;
      canvas.drawCircle(Offset(size.width * 0.15, size.height * 0.28), 2.2, dotPaint);
      canvas.drawCircle(Offset(size.width * 0.37, size.height * 0.42), 1.8, dotPaint);
      canvas.drawCircle(Offset(size.width * 0.55, size.height * 0.22), 2.5, dotPaint);
      canvas.drawCircle(Offset(size.width * 0.84, size.height * 0.38), 2.0, dotPaint);
    }

    final double px = size.width * 0.68;
    const double pw = 24;
    final ObstacleKind leadObstacle =
        map.obstacleMix.isNotEmpty ? map.obstacleMix.first : ObstacleKind.emeraldCylinder;
    if (leadObstacle == ObstacleKind.crystalSpire) {
      final Paint crystalPaint = Paint()..color = map.primaryPillarGradient[1];
      canvas.drawPath(
        Path()
          ..moveTo(px, 0)
          ..lineTo(px + pw, 0)
          ..lineTo(px + pw, size.height * 0.26)
          ..lineTo(px + pw * 0.5, size.height * 0.40)
          ..lineTo(px, size.height * 0.26)
          ..close(),
        crystalPaint,
      );
      canvas.drawPath(
        Path()
          ..moveTo(px, size.height * 0.82)
          ..lineTo(px + pw, size.height * 0.82)
          ..lineTo(px + pw, size.height * 0.66)
          ..lineTo(px + pw * 0.5, size.height * 0.54)
          ..lineTo(px, size.height * 0.66)
          ..close(),
        crystalPaint,
      );
    } else if (leadObstacle == ObstacleKind.skyDrone) {
      final Offset dCenter = Offset(px + pw * 0.5, size.height * 0.45);
      canvas.drawCircle(dCenter, 13.0, Paint()..color = const Color(0xFF4338CA));
      canvas.drawCircle(dCenter, 5.0, Paint()..color = const Color(0xFFFB7185));
    } else {
      final Rect topPipe = Rect.fromLTWH(px, 0, pw, size.height * 0.34);
      final Rect botPipe = Rect.fromLTWH(
        px,
        size.height * 0.62,
        pw,
        size.height * 0.22,
      );
      final Paint pipePaint = Paint()
        ..shader = LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: map.primaryPillarGradient,
        ).createShader(topPipe);
      canvas.drawRect(topPipe, pipePaint);
      canvas.drawRect(botPipe, pipePaint);
    }

    final double groundTop = size.height * 0.82;
    canvas.drawRect(
      Rect.fromLTWH(0, groundTop, size.width, 6),
      Paint()..color = map.grassBright,
    );
    canvas.drawRect(
      Rect.fromLTWH(0, groundTop + 6, size.width, size.height - groundTop - 6),
      Paint()..color = map.soilMid,
    );
  }

  Path _buildBackTerrainPath(Size size) {
    final double w = size.width;
    final double h = size.height;
    switch (map.terrainStyle) {
      case TerrainStyle.alpinePeaks:
        return Path()
          ..moveTo(0, h * 0.82)
          ..lineTo(w * 0.14, h * 0.36)
          ..lineTo(w * 0.28, h * 0.68)
          ..lineTo(w * 0.44, h * 0.26)
          ..lineTo(w * 0.60, h * 0.66)
          ..lineTo(w * 0.76, h * 0.32)
          ..lineTo(w * 0.90, h * 0.66)
          ..lineTo(w, h * 0.42)
          ..lineTo(w, h)
          ..lineTo(0, h)
          ..close();
      case TerrainStyle.canyonMesas:
        return Path()
          ..moveTo(0, h * 0.82)
          ..lineTo(w * 0.08, h * 0.82)
          ..lineTo(w * 0.12, h * 0.44)
          ..lineTo(w * 0.30, h * 0.44)
          ..lineTo(w * 0.34, h * 0.74)
          ..lineTo(w * 0.48, h * 0.74)
          ..lineTo(w * 0.52, h * 0.38)
          ..lineTo(w * 0.74, h * 0.38)
          ..lineTo(w * 0.78, h * 0.72)
          ..lineTo(w * 0.90, h * 0.48)
          ..lineTo(w, h * 0.48)
          ..lineTo(w, h)
          ..lineTo(0, h)
          ..close();
      case TerrainStyle.cyberSkyline:
        return Path()
          ..moveTo(0, h * 0.82)
          ..lineTo(0, h * 0.48)
          ..lineTo(w * 0.12, h * 0.48)
          ..lineTo(w * 0.12, h * 0.64)
          ..lineTo(w * 0.18, h * 0.64)
          ..lineTo(w * 0.18, h * 0.32)
          ..lineTo(w * 0.32, h * 0.32)
          ..lineTo(w * 0.32, h * 0.58)
          ..lineTo(w * 0.44, h * 0.58)
          ..lineTo(w * 0.44, h * 0.40)
          ..lineTo(w * 0.58, h * 0.40)
          ..lineTo(w * 0.58, h * 0.66)
          ..lineTo(w * 0.66, h * 0.66)
          ..lineTo(w * 0.66, h * 0.30)
          ..lineTo(w * 0.82, h * 0.30)
          ..lineTo(w * 0.82, h * 0.62)
          ..lineTo(w, h * 0.62)
          ..lineTo(w, h)
          ..lineTo(0, h)
          ..close();
      case TerrainStyle.pyramidMonoliths:
        return Path()
          ..moveTo(0, h * 0.82)
          ..lineTo(w * 0.08, h * 0.82)
          ..lineTo(w * 0.24, h * 0.38)
          ..lineTo(w * 0.40, h * 0.82)
          ..lineTo(w * 0.48, h * 0.82)
          ..lineTo(w * 0.64, h * 0.32)
          ..lineTo(w * 0.82, h * 0.82)
          ..lineTo(w, h * 0.58)
          ..lineTo(w, h)
          ..lineTo(0, h)
          ..close();
      default:
        return Path()
          ..moveTo(0, h * 0.72)
          ..quadraticBezierTo(w * 0.28, h * 0.50, w * 0.58, h * 0.68)
          ..quadraticBezierTo(w * 0.82, h * 0.52, w, h * 0.66)
          ..lineTo(w, h)
          ..lineTo(0, h)
          ..close();
    }
  }

  Path _buildFrontTerrainPath(Size size) {
    final double w = size.width;
    final double h = size.height;
    switch (map.terrainStyle) {
      case TerrainStyle.alpinePeaks:
        return Path()
          ..moveTo(0, h * 0.84)
          ..lineTo(w * 0.18, h * 0.58)
          ..lineTo(w * 0.36, h * 0.80)
          ..lineTo(w * 0.54, h * 0.54)
          ..lineTo(w * 0.72, h * 0.80)
          ..lineTo(w * 0.88, h * 0.56)
          ..lineTo(w, h * 0.74)
          ..lineTo(w, h)
          ..lineTo(0, h)
          ..close();
      case TerrainStyle.cyberSkyline:
        return Path()
          ..moveTo(0, h * 0.84)
          ..lineTo(w * 0.08, h * 0.84)
          ..lineTo(w * 0.08, h * 0.60)
          ..lineTo(w * 0.22, h * 0.60)
          ..lineTo(w * 0.22, h * 0.76)
          ..lineTo(w * 0.34, h * 0.76)
          ..lineTo(w * 0.34, h * 0.54)
          ..lineTo(w * 0.50, h * 0.54)
          ..lineTo(w * 0.50, h * 0.76)
          ..lineTo(w * 0.68, h * 0.76)
          ..lineTo(w * 0.68, h * 0.58)
          ..lineTo(w * 0.84, h * 0.58)
          ..lineTo(w * 0.84, h * 0.78)
          ..lineTo(w, h * 0.78)
          ..lineTo(w, h)
          ..lineTo(0, h)
          ..close();
      default:
        return Path()
          ..moveTo(0, h * 0.80)
          ..quadraticBezierTo(w * 0.35, h * 0.65, w * 0.70, h * 0.78)
          ..quadraticBezierTo(w * 0.88, h * 0.70, w, h * 0.78)
          ..lineTo(w, h)
          ..lineTo(0, h)
          ..close();
    }
  }

  @override
  bool shouldRepaint(covariant _StoreMapPreviewPainter oldDelegate) =>
      oldDelegate.map.id != map.id || oldDelegate.highQuality != highQuality;
}

class _BirdInspect3DDialog extends StatefulWidget {
  const _BirdInspect3DDialog({
    required this.bird,
    required this.premiumSkin,
    required this.diamonds,
    required this.purchasedBirds,
    required this.birdUpgrades,
    required this.isEquipped,
    required this.onUnlock,
    required this.onUpgrade,
    required this.onEquip,
  });

  final BirdSkin bird;
  final PremiumBirdSkin? premiumSkin;
  final int diamonds;
  final List<String> purchasedBirds;
  final Map<String, int> birdUpgrades;
  final bool isEquipped;
  final VoidCallback onUnlock;
  final VoidCallback onUpgrade;
  final VoidCallback onEquip;

  @override
  State<_BirdInspect3DDialog> createState() => _BirdInspect3DDialogState();
}

class _BirdInspect3DDialogState extends State<_BirdInspect3DDialog>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 6),
  );
  double _yaw3d = 0.0;
  double _pitch3d = 0.0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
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
    final PremiumBirdSkin? prem = widget.premiumSkin;
    final BirdSkin bird = widget.bird;
    final String id = prem?.name ?? bird.name;
    final String label = prem?.label ?? bird.label;
    final String role = prem?.role ?? bird.role;
    final BirdRarity rarity = prem?.rarity ?? bird.rarity;
    final String summary = prem?.capabilitySummary ?? bird.capabilitySummary;
    final int price = prem?.diamondPrice ?? bird.diamondPrice;
    final Color glowColor = prem?.accentGlow ?? bird.accentGlow;
    final Color midColor = prem?.primaryMid ?? bird.primaryMid;

    final bool unlocked = prem != null
        ? CoinProgression.isPremiumSkinUnlocked(prem, widget.purchasedBirds)
        : CoinProgression.isBirdUnlocked(
            bird,
            purchasedIds: widget.purchasedBirds,
          );
    final int upgradeLv =
        CoinProgression.birdUpgradeLevelFor(id, widget.birdUpgrades);
    final ActiveBirdProfile resolved =
        ActiveBirdProfile.resolve(bird, prem, upgradeLv);
    final int upgradeCost = CoinProgression.birdUpgradeCost(upgradeLv);
    final bool isMaxUpgrade =
        upgradeLv >= CoinProgression.maxBirdUpgradeLevel;
    final bool canAfford = widget.diamonds >= price;
    final int deficit = math.max(0, price - widget.diamonds);
    final bool canUpgrade =
        unlocked && !isMaxUpgrade && widget.diamonds >= upgradeCost;

    final double glideScore =
        ((1.15 - resolved.gravityScale) / 0.45).clamp(0.25, 1.0);
    final double speedScore =
        ((resolved.speedScale - 0.85) / 0.40).clamp(0.25, 1.0);
    final double agilityScore =
        ((1.05 - resolved.hitRadiusScale) / 0.32).clamp(0.25, 1.0);
    final double magnetScore =
        ((resolved.coinMagnetScale - 0.85) / 1.30).clamp(0.25, 1.0);

    return Dialog(
      backgroundColor: Colors.transparent,
      elevation: 0,
      child: StaggeredEntrance3D(
        durationMs: 220,
        beginScale: 0.93,
        child: DimensionalCard3D(
          maxWidth: 420,
          borderRadius: 24,
          padding: EdgeInsets.zero,
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 7,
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
                                    fontSize: 10,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                              ),
                              if (upgradeLv > 0) ...[
                                const SizedBox(width: 6),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 7,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFECFDF5),
                                    borderRadius: BorderRadius.circular(6),
                                    border: Border.all(
                                      color: const Color(0xFF10B981),
                                    ),
                                  ),
                                  child: Text(
                                    'Up LV $upgradeLv/5',
                                    style: const TextStyle(
                                      color: Color(0xFF15803D),
                                      fontSize: 10,
                                      fontWeight: FontWeight.w900,
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(
                            label,
                            style: const TextStyle(
                              color: GameColors.brandNavy,
                              fontSize: 21,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                          Text(
                            role,
                            style: const TextStyle(
                              color: Color(0xFF64748B),
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(
                        Icons.close_rounded,
                        color: GameColors.brandNavy,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                GestureDetector(
                  onPanUpdate: (DragUpdateDetails details) {
                    setState(() {
                      _yaw3d = (_yaw3d + details.delta.dx * 0.015)
                          .clamp(-math.pi, math.pi);
                      _pitch3d = (_pitch3d - details.delta.dy * 0.01)
                          .clamp(-0.65, 0.65);
                    });
                  },
                  child: Container(
                    height: 184,
                    decoration: BoxDecoration(
                      gradient: RadialGradient(
                        center: const Alignment(0, -0.15),
                        radius: 0.9,
                        colors: <Color>[
                          glowColor.withValues(alpha: 0.34),
                          const Color(0xFFE0F2FE),
                        ],
                      ),
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: midColor.withValues(alpha: 0.42),
                        width: 1.5,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: midColor.withValues(alpha: 0.16),
                          blurRadius: 14,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        Positioned(
                          left: 48,
                          right: 48,
                          bottom: 22,
                          child: Container(
                            height: 22,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(40),
                              gradient: RadialGradient(
                                colors: [
                                  midColor.withValues(alpha: 0.28),
                                  midColor.withValues(alpha: 0.04),
                                ],
                              ),
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.65),
                                width: 1.2,
                              ),
                            ),
                          ),
                        ),
                        AnimatedBuilder(
                          animation: _controller,
                          builder: (BuildContext context, _) {
                            final double t = _controller.value * math.pi * 2.0;
                            final bool animOff =
                                MediaQuery.disableAnimationsOf(context);
                            final double floatY =
                                animOff ? 0.0 : math.sin(t * 2.0) * 4.5;
                            return Transform.translate(
                              offset: Offset(0, floatY),
                              child: CustomPaint(
                                painter: BirdPreviewPainter(
                                  skin: bird,
                                  premiumSkin: prem,
                                  scale: 1.52,
                                  wingPhase: animOff ? 0.6 : t * 3.0 + 0.6,
                                  elapsedTime:
                                      animOff ? 1.0 : _controller.value * 6.0,
                                  yaw3d: _yaw3d,
                                  pitch3d: _pitch3d,
                                ),
                              ),
                            );
                          },
                        ),
                        Positioned(
                          left: 10,
                          bottom: 8,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.92),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Text(
                              'Drag To Rotate 3D',
                              style: TextStyle(
                                color: GameColors.brandNavy,
                                fontSize: 10,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ),
                        Positioned(
                          right: 10,
                          bottom: 8,
                          child: TextButton(
                            onPressed: () {
                              setState(() {
                                _yaw3d = 0.0;
                                _pitch3d = 0.0;
                              });
                            },
                            style: TextButton.styleFrom(
                              backgroundColor:
                                  Colors.white.withValues(alpha: 0.94),
                              foregroundColor: GameColors.brandNavy,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 9,
                                vertical: 4,
                              ),
                              minimumSize: Size.zero,
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            ),
                            child: const Text(
                              'Reset View',
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  summary,
                  style: const TextStyle(
                    color: Color(0xFF334155),
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: _StoreStatBar(
                        label: 'Glide',
                        value: glideScore,
                        color: const Color(0xFF0EA5E9),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _StoreStatBar(
                        label: 'Speed',
                        value: speedScore,
                        color: const Color(0xFFF59E0B),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Expanded(
                      child: _StoreStatBar(
                        label: 'Agility',
                        value: agilityScore,
                        color: const Color(0xFF10B981),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _StoreStatBar(
                        label: 'Magnet',
                        value: magnetScore,
                        color: GameColors.coinDeep,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  '${resolved.coinMagnetScale.toStringAsFixed(2)}x Coin Magnet · ${resolved.gravityScale.toStringAsFixed(2)}x Glide · ${resolved.speedScale.toStringAsFixed(2)}x Speed',
                  style: const TextStyle(
                    color: Color(0xFF64748B),
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 14),
                if (!unlocked)
                  PressDepth3D(
                    child: Material(
                      color: Colors.transparent,
                      borderRadius: BorderRadius.circular(14),
                      child: InkWell(
                        onTap: widget.onUnlock,
                        borderRadius: BorderRadius.circular(14),
                        child: Container(
                          height: 46,
                          alignment: Alignment.center,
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
                                    colors: [
                                      Color(0xFFF8FAFC),
                                      Color(0xFFF1F5F9),
                                    ],
                                  ),
                            borderRadius: BorderRadius.circular(14),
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
                            children: [
                              Text(
                                canAfford
                                    ? 'Unlock · $price'
                                    : 'Need $deficit More (${widget.diamonds}/$price)',
                                style: TextStyle(
                                  color: canAfford
                                      ? Colors.white
                                      : const Color(0xFF64748B),
                                  fontSize: 13,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                              const SizedBox(width: 5),
                              const DiamondIcon(size: 13),
                            ],
                          ),
                        ),
                      ),
                    ),
                  )
                else
                  Row(
                    children: [
                      Expanded(
                        child: PressDepth3D(
                          child: Material(
                            color: Colors.transparent,
                            borderRadius: BorderRadius.circular(14),
                            child: InkWell(
                              onTap: widget.onEquip,
                              borderRadius: BorderRadius.circular(14),
                              child: Container(
                                height: 46,
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  gradient: widget.isEquipped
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
                                  borderRadius: BorderRadius.circular(14),
                                  boxShadow: [
                                    BoxShadow(
                                      color: widget.isEquipped
                                          ? const Color(0xFF0A1628)
                                          : GameColors.accentSkyDark,
                                      offset: const Offset(0, 3),
                                    ),
                                  ],
                                ),
                                child: Text(
                                  widget.isEquipped
                                      ? 'Equipped · Fly'
                                      : 'Equip Bird',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 13,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      PressDepth3D(
                        enabled: !isMaxUpgrade,
                        child: Material(
                          color: Colors.transparent,
                          borderRadius: BorderRadius.circular(14),
                          child: InkWell(
                            onTap: isMaxUpgrade ? null : widget.onUpgrade,
                            borderRadius: BorderRadius.circular(14),
                            child: Container(
                              height: 46,
                              alignment: Alignment.center,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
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
                                borderRadius: BorderRadius.circular(14),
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
                                        fontSize: 12,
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
                                            fontSize: 12,
                                            fontWeight: FontWeight.w900,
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
                    ],
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

