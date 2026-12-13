import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'coin_icon.dart';
import 'diamond_icon.dart';
import 'game_config.dart';
import 'game_state.dart';
import 'heart_icon.dart';
import 'pixel_sprites.dart';
import 'progress_storage.dart';
import 'ui_3d.dart';

class HomeDashboardView extends StatelessWidget {
  const HomeDashboardView({
    super.key,
    this.playerName = PlayerProgressSnapshot.defaultPlayerName,
    this.onUpdatePlayerName,
    required this.playerLevel,
    required this.highestLevel,
    required this.bestScore,
    required this.bestDistance,
    required this.totalDistance,
    required this.totalPillars,
    this.totalLifelinesUsed = 0,
    this.lifelinesToReachLevel = 0,
    this.claimedPillarMilestones = 0,
    required this.diamonds,
    required this.goldenCoins,
    required this.unlockedMaps,
    required this.purchasedBirds,
    required this.unlockedAchievements,
    required this.birdUpgrades,
    required this.selectedMap,
    required this.selectedBird,
    required this.selectedPremiumSkin,
    required this.sfxEnabled,
    required this.bgmEnabled,
    required this.muted,
    required this.difficulty,
    required this.graphicsQuality,
    required this.onBack,
    required this.onOpenAchievements,
    required this.onOpenRankLadder,
    required this.onToggleSfx,
    required this.onToggleBgm,
    required this.onToggleMuted,
    required this.onSelectDifficulty,
    required this.onSelectGraphicsQuality,
    this.onExchangeCoinsForDiamond,
  });

  final String playerName;
  final ValueChanged<String>? onUpdatePlayerName;
  final int playerLevel;
  final int highestLevel;
  final int bestScore;
  final int bestDistance;
  final int totalDistance;
  final int totalPillars;
  final int totalLifelinesUsed;
  final int lifelinesToReachLevel;
  final int claimedPillarMilestones;
  final int diamonds;
  final int goldenCoins;
  final List<String> unlockedMaps;
  final List<String> purchasedBirds;
  final List<String> unlockedAchievements;
  final Map<String, int> birdUpgrades;
  final GameMap selectedMap;
  final BirdSkin selectedBird;
  final PremiumBirdSkin? selectedPremiumSkin;
  final bool sfxEnabled;
  final bool bgmEnabled;
  final bool muted;
  final DifficultyLevel difficulty;
  final GraphicsQuality graphicsQuality;
  final VoidCallback onBack;
  final VoidCallback onOpenAchievements;
  final VoidCallback onOpenRankLadder;
  final VoidCallback onToggleSfx;
  final VoidCallback onToggleBgm;
  final VoidCallback onToggleMuted;
  final ValueChanged<DifficultyLevel> onSelectDifficulty;
  final ValueChanged<GraphicsQuality> onSelectGraphicsQuality;
  final Future<CoinExchangeResult> Function()? onExchangeCoinsForDiamond;

  @override
  Widget build(BuildContext context) {
    final String activeBirdKey =
        selectedPremiumSkin?.name ?? selectedBird.name;
    final int upgradeLv =
        CoinProgression.birdUpgradeLevelFor(activeBirdKey, birdUpgrades);
    final ActiveBirdProfile activeBird = ActiveBirdProfile.resolve(
      selectedBird,
      selectedPremiumSkin,
      upgradeLv,
    );
    final bool isHomeMatch =
        CoinProgression.isHomeTurfMatch(selectedBird, selectedMap);

    final String rankTitle = CoinProgression.rankTitleForLevel(playerLevel);
    final int intoLevel = CoinProgression.pillarsIntoCurrentLevel(totalPillars);
    final int spanLevel = CoinProgression.pillarsSpanForCurrentLevel(totalPillars);
    final int remainingPillars =
        CoinProgression.pillarsRemainingToNextLevel(totalPillars);
    final double levelProgress =
        CoinProgression.progressInCurrentLevel(totalPillars);

    final RankBadge competitiveRank = RankBadge.fromGoldenCoins(goldenCoins);
    final RankBadge? nextCompetitiveRank = RankBadge.nextAfter(competitiveRank);
    final double rankProgress = RankBadge.progressInRank(goldenCoins);

    final int unlockedGarageCount = BirdSkin.values
        .where(
          (BirdSkin b) =>
              CoinProgression.isBirdUnlocked(b, purchasedIds: purchasedBirds),
        )
        .length;
    final int unlockedEliteCount = PremiumBirdSkin.values
        .where(
          (PremiumBirdSkin p) =>
              CoinProgression.isPremiumSkinUnlocked(p, purchasedBirds),
        )
        .length;
    final int totalUnlockedBirds = unlockedGarageCount + unlockedEliteCount;
    final int totalBirdsCount =
        BirdSkin.values.length + PremiumBirdSkin.values.length;

    final int unlockedMapsCount = GameMap.values
        .where((GameMap m) => CoinProgression.isMapUnlocked(m, unlockedMaps))
        .length;
    final int totalMapsCount = GameMap.values.length;

    final int unlockedAchievementsCount = AchievementDef.all
        .where((AchievementDef a) => unlockedAchievements.contains(a.id))
        .length;
    final int shownLifelines =
        playerLevel > 1 ? lifelinesToReachLevel : totalLifelinesUsed;
    final String lifelineCaption = playerLevel > 1
        ? '$totalLifelinesUsed Total Used'
        : 'Used Toward LV 2';
    final Widget lifelineStatCell = _StatCell(
      label: 'Lifelines To LV $playerLevel',
      value: '$shownLifelines',
      leading: const HeartIcon(size: 14, filled: true),
      subtitle: lifelineCaption,
    );

    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: <Color>[
            Color(0xFFE6F3FF),
            Color(0xFFEEF7FF),
            Color(0xFFF6FBFF),
          ],
        ),
      ),
      child: Stack(
        children: [
          Positioned.fill(
            child: Ambient3DBackdrop(
              accentColor: const Color(0xFF38BDF8),
              secondaryColor: competitiveRank.category.primaryColor,
              graphicsQuality: graphicsQuality,
            ),
          ),
          SafeArea(
            child: Column(
              children: [
                // Compact Top Navigation Utility Row (no redundant PLAYER HOME header)
                Padding(
                  padding: const EdgeInsets.fromLTRB(14, 10, 14, 4),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 880),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.start,
                        children: [
                          PressDepth3D(
                            child: Material(
                              color: Colors.transparent,
                              borderRadius: BorderRadius.circular(13),
                              child: InkWell(
                                onTap: onBack,
                                borderRadius: BorderRadius.circular(13),
                                child: Container(
                                  constraints:
                                      const BoxConstraints(minHeight: 42),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 9,
                                  ),
                                  decoration: BoxDecoration(
                                    gradient: const LinearGradient(
                                      begin: Alignment.topCenter,
                                      end: Alignment.bottomCenter,
                                      colors: <Color>[
                                        Colors.white,
                                        Color(0xFFF1F5F9),
                                      ],
                                    ),
                                    borderRadius: BorderRadius.circular(13),
                                    border: Border.all(
                                      color: GameColors.panelBorder
                                          .withValues(alpha: 0.16),
                                      width: 1.2,
                                    ),
                                    boxShadow: const <BoxShadow>[
                                      BoxShadow(
                                        color: Color(0x1E0F2744),
                                        offset: Offset(0, 3),
                                      ),
                                      BoxShadow(
                                        color: Color(0x140F2744),
                                        blurRadius: 10,
                                        offset: Offset(0, 5),
                                      ),
                                    ],
                                  ),
                                  child: const Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        Icons.arrow_back_rounded,
                                        size: 16,
                                        color: GameColors.brandNavy,
                                      ),
                                      SizedBox(width: 5),
                                      Text(
                                        'Back',
                                        style: TextStyle(
                                          color: GameColors.brandNavy,
                                          fontSize: 12.5,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),

                // Scrollable Dashboard Content
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(14, 10, 14, 24),
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 880),
                        child: LayoutBuilder(
                          builder: (BuildContext context, BoxConstraints box) {
                            final bool wide = box.maxWidth >= 680;
                            final double tileWidth = wide
                                ? (box.maxWidth - 24 - 24) / 4
                                : (box.maxWidth - 28 - 8) / 2;
                            return Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                // A. Player Profile Section
                                StaggeredEntrance3D(
                                  durationMs: 200,
                                  child: _DashboardSectionCard(
                                    graphicsQuality: graphicsQuality,
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.stretch,
                                      children: [
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      const Text(
                                        'Player Profile',
                                        style: TextStyle(
                                          color: Color(0xFF0284C7),
                                          fontSize: 11,
                                          fontWeight: FontWeight.w900,
                                          letterSpacing: 1.0,
                                        ),
                                      ),
                                      Flexible(
                                        child: Text(
                                          'Stage #${selectedMap.stageNumber} ${selectedMap.label}',
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            color: Color(0xFF64748B),
                                            fontSize: 11,
                                            fontWeight: FontWeight.w800,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 12),
                                  if (wide)
                                    Row(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.center,
                                      children: [
                                        Expanded(
                                          child: _buildProfileIdentity(
                                            context: context,
                                            activeBird: activeBird,
                                            upgradeLv: upgradeLv,
                                            isHomeMatch: isHomeMatch,
                                            rankTitle: rankTitle,
                                            intoLevel: intoLevel,
                                            spanLevel: spanLevel,
                                            remainingPillars: remainingPillars,
                                            levelProgress: levelProgress,
                                          ),
                                        ),
                                        const SizedBox(width: 12),
                                        _buildRankBadgeCard(
                                          competitiveRank,
                                          nextCompetitiveRank,
                                        ),
                                      ],
                                    )
                                  else ...[
                                    _buildProfileIdentity(
                                      context: context,
                                      activeBird: activeBird,
                                      upgradeLv: upgradeLv,
                                      isHomeMatch: isHomeMatch,
                                      rankTitle: rankTitle,
                                      intoLevel: intoLevel,
                                      spanLevel: spanLevel,
                                      remainingPillars: remainingPillars,
                                      levelProgress: levelProgress,
                                    ),
                                    const SizedBox(height: 10),
                                    _buildRankBadgeCard(
                                      competitiveRank,
                                      nextCompetitiveRank,
                                    ),
                                  ],
                                  const SizedBox(height: 14),
                                  if (wide)
                                    Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.stretch,
                                      children: [
                                        Row(
                                          children: [
                                            Expanded(
                                              child: _StatCell(
                                                label: 'Highest Level',
                                                value: 'LV $highestLevel',
                                              ),
                                            ),
                                            const SizedBox(width: 8),
                                            Expanded(
                                              child: _StatCell(
                                                label: 'High Score',
                                                value: '$bestScore',
                                              ),
                                            ),
                                            const SizedBox(width: 8),
                                            Expanded(
                                              child: _StatCell(
                                                label: 'Best Distance',
                                                value: '$bestDistance m',
                                              ),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 8),
                                        IntrinsicHeight(
                                          child: Row(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.stretch,
                                            children: [
                                              Expanded(
                                                child: _StatCell(
                                                  label: 'Total Distance',
                                                  value: '$totalDistance m',
                                                ),
                                              ),
                                              const SizedBox(width: 8),
                                              Expanded(
                                                child: _StatCell(
                                                  label: 'Total Pillars',
                                                  value: '$totalPillars',
                                                ),
                                              ),
                                              const SizedBox(width: 8),
                                              Expanded(child: lifelineStatCell),
                                            ],
                                          ),
                                        ),
                                      ],
                                    )
                                  else
                                    Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.stretch,
                                      children: [
                                        Row(
                                          children: [
                                            Expanded(
                                              child: _StatCell(
                                                label: 'Highest Level',
                                                value: 'LV $highestLevel',
                                              ),
                                            ),
                                            const SizedBox(width: 8),
                                            Expanded(
                                              child: _StatCell(
                                                label: 'High Score',
                                                value: '$bestScore',
                                              ),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 8),
                                        Row(
                                          children: [
                                            Expanded(
                                              child: _StatCell(
                                                label: 'Best Distance',
                                                value: '$bestDistance m',
                                              ),
                                            ),
                                            const SizedBox(width: 8),
                                            Expanded(
                                              child: _StatCell(
                                                label: 'Total Distance',
                                                value: '$totalDistance m',
                                              ),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 8),
                                        IntrinsicHeight(
                                          child: Row(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.stretch,
                                            children: [
                                              Expanded(
                                                child: _StatCell(
                                                  label: 'Total Pillars',
                                                  value: '$totalPillars',
                                                ),
                                              ),
                                              const SizedBox(width: 8),
                                              Expanded(child: lifelineStatCell),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ),
                                      ],
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 12),

                                // B. Game Resources Section (Strictly 4 unique cards)
                                StaggeredEntrance3D(
                                  delayMs: 35,
                                  durationMs: 200,
                                  child: _DashboardSectionCard(
                                    graphicsQuality: graphicsQuality,
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.stretch,
                                      children: [
                                        Wrap(
                                          alignment:
                                              WrapAlignment.spaceBetween,
                                          crossAxisAlignment:
                                              WrapCrossAlignment.center,
                                          spacing: 8,
                                          runSpacing: 2,
                                          children: const [
                                            Text(
                                              'Game Resources',
                                              style: TextStyle(
                                                color: Color(0xFF0284C7),
                                                fontSize: 11,
                                                fontWeight: FontWeight.w900,
                                                letterSpacing: 1.0,
                                              ),
                                            ),
                                            Text(
                                              'Diamonds Unlock Maps & Birds · Golden Coins Advance Your Rank',
                                              style: TextStyle(
                                                color: Color(0xFF64748B),
                                                fontSize: 10.5,
                                                fontWeight: FontWeight.w700,
                                              ),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 10),
                                        Wrap(
                                          spacing: 8,
                                          runSpacing: 8,
                                          children: [
                                            _ResourceTile(
                                              width: tileWidth,
                                              bgColor: const Color(0xFFF0F9FF),
                                              borderColor:
                                                  const Color(0xFF38BDF8)
                                                      .withValues(alpha: 0.45),
                                              label: 'Available Diamonds',
                                              labelColor:
                                                  const Color(0xFF0369A1),
                                              child: Row(
                                                mainAxisSize: MainAxisSize.min,
                                                children: [
                                                  const DiamondIcon(size: 14),
                                                  const SizedBox(width: 5),
                                                  AnimatedMetricText(
                                                    value: diamonds,
                                                    style: const TextStyle(
                                                      color: Color(0xFF0284C7),
                                                      fontSize: 15.5,
                                                      fontWeight:
                                                          FontWeight.w900,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                            _ResourceTile(
                                              width: tileWidth,
                                              bgColor: const Color(0xFFFFFBEB),
                                              borderColor:
                                                  const Color(0xFFF59E0B)
                                                      .withValues(alpha: 0.45),
                                              label: 'Golden Coins',
                                              labelColor:
                                                  const Color(0xFF92400E),
                                              child: Row(
                                                mainAxisSize: MainAxisSize.min,
                                                children: [
                                                  const CoinIcon(size: 14),
                                                  const SizedBox(width: 5),
                                                  AnimatedMetricText(
                                                    value: goldenCoins,
                                                    style: const TextStyle(
                                                      color: Color(0xFFB45309),
                                                      fontSize: 15.5,
                                                      fontWeight:
                                                          FontWeight.w900,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                            _ResourceTile(
                                              width: tileWidth,
                                              label: 'Birds Unlocked',
                                              child: Text(
                                                '$totalUnlockedBirds/$totalBirdsCount',
                                                style: const TextStyle(
                                                  color: GameColors.brandNavy,
                                                  fontSize: 15.5,
                                                  fontWeight: FontWeight.w900,
                                                ),
                                              ),
                                            ),
                                            _ResourceTile(
                                              width: tileWidth,
                                              label: 'Maps Unlocked',
                                              child: Text(
                                                '$unlockedMapsCount/$totalMapsCount',
                                                style: const TextStyle(
                                                  color: GameColors.brandNavy,
                                                  fontSize: 15.5,
                                                  fontWeight: FontWeight.w900,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 10),
                                        _CoinExchangeAndMilestoneCard(
                                          goldenCoins: goldenCoins,
                                          diamonds: diamonds,
                                          totalPillars: totalPillars,
                                          claimedPillarMilestones:
                                              claimedPillarMilestones,
                                          graphicsQuality: graphicsQuality,
                                          onExchangeCoinsForDiamond:
                                              onExchangeCoinsForDiamond,
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 12),

                                // C. Achievements & Rank Progression + D. Settings
                                if (wide)
                                  Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Expanded(
                                        child: StaggeredEntrance3D(
                                          delayMs: 65,
                                          durationMs: 200,
                                          child: _buildAchievementsRankCard(
                                            competitiveRank,
                                            nextCompetitiveRank,
                                            rankProgress,
                                            unlockedAchievementsCount,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: StaggeredEntrance3D(
                                          delayMs: 90,
                                          durationMs: 200,
                                          child: _buildSettingsCard(),
                                        ),
                                      ),
                                    ],
                                  )
                                else ...[
                                  StaggeredEntrance3D(
                                    delayMs: 65,
                                    durationMs: 200,
                                    child: _buildAchievementsRankCard(
                                      competitiveRank,
                                      nextCompetitiveRank,
                                      rankProgress,
                                      unlockedAchievementsCount,
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                  StaggeredEntrance3D(
                                    delayMs: 90,
                                    durationMs: 200,
                                    child: _buildSettingsCard(),
                                  ),
                                ],
                              ],
                            );
                          },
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
    );
  }

  Future<void> _showEditProfileDialog(
    BuildContext context,
    String currentName,
  ) async {
    final TextEditingController controller =
        TextEditingController(text: currentName);
    String? errorMessage;

    await showDialog<void>(
      context: context,
      barrierColor: GameColors.brandNavy.withValues(alpha: 0.45),
      builder: (BuildContext dialogContext) {
        return StatefulBuilder(
          builder: (BuildContext ctx, StateSetter setLocalState) {
            void trySave() {
              final String trimmed =
                  controller.text.trim().replaceAll(RegExp(r'\s+'), ' ');
              if (trimmed.isEmpty) {
                setLocalState(() {
                  errorMessage = 'Username Cannot Be Empty.';
                });
                return;
              }
              final String validName = PlayerProgressSnapshot.sanitizePlayerName(
                trimmed,
                fallback: currentName,
              );
              onUpdatePlayerName?.call(validName);
              Navigator.of(dialogContext).pop();
            }

            return Dialog(
              backgroundColor: Colors.transparent,
              insetPadding: const EdgeInsets.symmetric(
                horizontal: 20,
                vertical: 24,
              ),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 360),
                child: DimensionalCard3D(
                  padding: const EdgeInsets.all(18),
                  borderRadius: 22,
                  elevationOffset: 6,
                  graphicsQuality: graphicsQuality,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 36,
                            height: 36,
                            decoration: BoxDecoration(
                              color: const Color(0xFFE0F2FE),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: const Color(0xFF38BDF8)
                                    .withValues(alpha: 0.45),
                              ),
                            ),
                            child: const Icon(
                              Icons.edit_rounded,
                              color: Color(0xFF0284C7),
                              size: 18,
                            ),
                          ),
                          const SizedBox(width: 10),
                          const Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Player Profile',
                                  style: TextStyle(
                                    color: Color(0xFF0284C7),
                                    fontSize: 10,
                                    fontWeight: FontWeight.w900,
                                    letterSpacing: 1.0,
                                  ),
                                ),
                                Text(
                                  'Edit Profile',
                                  style: TextStyle(
                                    color: GameColors.brandNavy,
                                    fontSize: 18,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      const Text(
                        'Username',
                        style: TextStyle(
                          color: GameColors.brandNavy,
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 6),
                      TextField(
                        controller: controller,
                        autofocus: true,
                        maxLength: PlayerProgressSnapshot.maxPlayerNameLength,
                        textInputAction: TextInputAction.done,
                        onSubmitted: (_) => trySave(),
                        onChanged: (_) {
                          if (errorMessage != null) {
                            setLocalState(() => errorMessage = null);
                          }
                        },
                        style: const TextStyle(
                          color: GameColors.brandNavy,
                          fontSize: 14.5,
                          fontWeight: FontWeight.w800,
                        ),
                        decoration: InputDecoration(
                          hintText: 'Enter Player Name',
                          errorText: errorMessage,
                          filled: true,
                          fillColor: const Color(0xFFF8FAFC),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 11,
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide(
                              color: GameColors.panelBorder
                                  .withValues(alpha: 0.18),
                            ),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide(
                              color: GameColors.panelBorder
                                  .withValues(alpha: 0.18),
                            ),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: const BorderSide(
                              color: Color(0xFF0284C7),
                              width: 1.8,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          Expanded(
                            child: TextButton(
                              onPressed: () =>
                                  Navigator.of(dialogContext).pop(),
                              style: TextButton.styleFrom(
                                padding:
                                    const EdgeInsets.symmetric(vertical: 12),
                                backgroundColor: const Color(0xFFF1F5F9),
                                foregroundColor: GameColors.brandNavy,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              child: const Text(
                                'Cancel',
                                style: TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: ElevatedButton(
                              onPressed: trySave,
                              style: ElevatedButton.styleFrom(
                                padding:
                                    const EdgeInsets.symmetric(vertical: 12),
                                backgroundColor: const Color(0xFF0284C7),
                                foregroundColor: Colors.white,
                                elevation: 0,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              child: const Text(
                                'Save',
                                style: TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w900,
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
      },
    );

    controller.dispose();
  }

  Widget _buildProfileIdentity({
    required BuildContext context,
    required ActiveBirdProfile activeBird,
    required int upgradeLv,
    required bool isHomeMatch,
    required String rankTitle,
    required int intoLevel,
    required int spanLevel,
    required int remainingPillars,
    required double levelProgress,
  }) {
    final String resolvedName = PlayerProgressSnapshot.sanitizePlayerName(
      playerName,
    );
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Container(
          width: 68,
          height: 68,
          decoration: BoxDecoration(
            gradient: RadialGradient(
              center: const Alignment(0, -0.15),
              radius: 0.95,
              colors: isHomeMatch
                  ? const <Color>[Color(0xFFDCFCE7), Color(0xFFF0FDF4)]
                  : const <Color>[Color(0xFFE0F2FE), Color(0xFFF0F9FF)],
            ),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: isHomeMatch
                  ? const Color(0xFF22C55E).withValues(alpha: 0.65)
                  : const Color(0xFF38BDF8).withValues(alpha: 0.55),
              width: 1.5,
            ),
            boxShadow: <BoxShadow>[
              BoxShadow(
                color: isHomeMatch
                    ? const Color(0x2E16A34A)
                    : const Color(0x280284C7),
                offset: const Offset(0, 3),
              ),
              BoxShadow(
                color: isHomeMatch
                    ? const Color(0x2016A34A)
                    : const Color(0x1E0284C7),
                blurRadius: 12,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          padding: const EdgeInsets.all(6),
          child: Stack(
            alignment: Alignment.center,
            children: [
              Positioned(
                bottom: 2,
                child: Container(
                  width: 34,
                  height: 7,
                  decoration: BoxDecoration(
                    color: const Color(0x240F2744),
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
              _AnimatedHeroBirdPreview(
                skin: selectedBird,
                premiumSkin: selectedPremiumSkin,
              ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 6,
                runSpacing: 4,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    resolvedName,
                    style: const TextStyle(
                      color: GameColors.brandNavy,
                      fontSize: 18,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  if (onUpdatePlayerName != null)
                    PressDepth3D(
                      pressedScale: 0.95,
                      pressedOffsetY: 1.5,
                      child: Material(
                        color: Colors.transparent,
                        borderRadius: BorderRadius.circular(8),
                        child: InkWell(
                          onTap: () =>
                              _showEditProfileDialog(context, resolvedName),
                          borderRadius: BorderRadius.circular(8),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3.5,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFE0F2FE),
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                color: const Color(0xFF38BDF8)
                                    .withValues(alpha: 0.55),
                              ),
                            ),
                            child: const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.edit_rounded,
                                  size: 12.5,
                                  color: Color(0xFF0284C7),
                                ),
                                SizedBox(width: 4),
                                Text(
                                  'Edit Profile',
                                  style: TextStyle(
                                    color: Color(0xFF0369A1),
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: GameColors.brandNavy,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      'LV $playerLevel',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 10.5,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                  Text(
                    rankTitle,
                    style: const TextStyle(
                      color: Color(0xFF0284C7),
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 2),
              Text(
                'Equipped: ${activeBird.label}${upgradeLv > 0 ? ' +$upgradeLv' : ''}${isHomeMatch ? ' · ★ Home Match' : ''}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Color(0xFF64748B),
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 7),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Level Progress',
                    style: TextStyle(
                      color: Color(0xFF64748B),
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    '$intoLevel/${spanLevel}p (${remainingPillars}p Left)',
                    style: const TextStyle(
                      color: Color(0xFF475569),
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Container(
                height: 8,
                decoration: BoxDecoration(
                  color: const Color(0xFFE2E8F0),
                  borderRadius: BorderRadius.circular(6),
                  boxShadow: const <BoxShadow>[
                    BoxShadow(
                      color: Color(0x140F2744),
                      blurRadius: 3,
                      offset: Offset(0, 1),
                    ),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: FractionallySizedBox(
                      widthFactor: levelProgress.clamp(0.0, 1.0),
                      child: Container(
                        decoration: const BoxDecoration(
                          gradient: LinearGradient(
                            colors: <Color>[
                              Color(0xFF38BDF8),
                              Color(0xFF0284C7),
                            ],
                          ),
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
    );
  }

  Widget _buildRankBadgeCard(
    RankBadge competitiveRank,
    RankBadge? nextCompetitiveRank,
  ) {
    return PressDepth3D(
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(15),
        child: InkWell(
          onTap: onOpenRankLadder,
          borderRadius: BorderRadius.circular(15),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: <Color>[
                  Colors.white,
                  competitiveRank.category.badgeBgColor,
                ],
              ),
              borderRadius: BorderRadius.circular(15),
              border: Border.all(
                color: competitiveRank.category.primaryColor
                    .withValues(alpha: 0.55),
                width: 1.3,
              ),
              boxShadow: <BoxShadow>[
                BoxShadow(
                  color: competitiveRank.category.primaryColor
                      .withValues(alpha: 0.24),
                  offset: const Offset(0, 3),
                ),
                BoxShadow(
                  color: competitiveRank.category.primaryColor
                      .withValues(alpha: 0.16),
                  blurRadius: 12,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                AnimatedRankBadge3D(
                  badge: competitiveRank,
                  size: 42,
                ),
                const SizedBox(width: 10),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text(
                      'Current Rank',
                      style: TextStyle(
                        color: Color(0xFF64748B),
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.5,
                      ),
                    ),
                    Text(
                      competitiveRank.label,
                      style: TextStyle(
                        color: competitiveRank.category.darkColor,
                        fontSize: 14.5,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const CoinIcon(size: 12),
                        const SizedBox(width: 4),
                        Text(
                          nextCompetitiveRank != null
                              ? '$goldenCoins/${nextCompetitiveRank.requiredGoldenCoins} Coins → ${nextCompetitiveRank.label}'
                              : '$goldenCoins Coins · Max Rank',
                          style: const TextStyle(
                            color: Color(0xFF475569),
                            fontSize: 10.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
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

  Widget _buildAchievementsRankCard(
    RankBadge competitiveRank,
    RankBadge? nextCompetitiveRank,
    double rankProgress,
    int unlockedAchievementsCount,
  ) {
    return _DashboardSectionCard(
      graphicsQuality: graphicsQuality,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Flexible(
                child: Text(
                  'Achievements & Rank Progression',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: Color(0xFF0284C7),
                    fontSize: 11,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 0.9,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: <Color>[Color(0xFFE0F2FE), Color(0xFFBAE6FD)],
                  ),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: const Color(0xFF38BDF8).withValues(alpha: 0.35),
                  ),
                ),
                child: Text(
                  '$unlockedAchievementsCount/${AchievementDef.all.length} Unlocked',
                  style: const TextStyle(
                    color: Color(0xFF0369A1),
                    fontSize: 10,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: <Color>[
                  Colors.white,
                  competitiveRank.category.badgeBgColor,
                ],
              ),
              borderRadius: BorderRadius.circular(15),
              border: Border.all(
                color:
                    competitiveRank.category.primaryColor.withValues(alpha: 0.45),
              ),
              boxShadow: <BoxShadow>[
                BoxShadow(
                  color: competitiveRank.category.primaryColor
                      .withValues(alpha: 0.14),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    AnimatedRankBadge3D(
                      badge: competitiveRank,
                      size: 46,
                      phaseOffset: 0.28,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${competitiveRank.label} Rank',
                            style: TextStyle(
                              color: competitiveRank.category.darkColor,
                              fontSize: 14,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                          Text(
                            nextCompetitiveRank != null
                                ? '${nextCompetitiveRank.requiredGoldenCoins - goldenCoins} Golden Coins to ${nextCompetitiveRank.label}'
                                : 'Grandmaster — Highest Rank Reached!',
                            style: const TextStyle(
                              color: Color(0xFF475569),
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 2),
                          const Text(
                            'Bronze · Silver · Gold · Platinum · Diamond · Heroic · Grandmaster',
                            style: TextStyle(
                              color: Color(0xFF64748B),
                              fontSize: 9.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Container(
                  height: 7,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: FractionallySizedBox(
                        widthFactor: rankProgress.clamp(0.0, 1.0),
                        child: Container(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: <Color>[
                                competitiveRank.category.primaryColor
                                    .withValues(alpha: 0.8),
                                competitiveRank.category.primaryColor,
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: PressDepth3D(
                  child: Material(
                    color: Colors.transparent,
                    borderRadius: BorderRadius.circular(13),
                    child: InkWell(
                      onTap: onOpenAchievements,
                      borderRadius: BorderRadius.circular(13),
                      child: Container(
                        constraints: const BoxConstraints(minHeight: 46),
                        alignment: Alignment.center,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: <Color>[
                              Color(0xFF1E3A5F),
                              GameColors.brandNavy,
                            ],
                          ),
                          borderRadius: BorderRadius.circular(13),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.2),
                          ),
                          boxShadow: const <BoxShadow>[
                            BoxShadow(
                              color: Color(0xFF09172B),
                              offset: Offset(0, 3),
                            ),
                            BoxShadow(
                              color: Color(0x240F2744),
                              blurRadius: 10,
                              offset: Offset(0, 6),
                            ),
                          ],
                        ),
                        child: const Text(
                          'Achievements →',
                          style: TextStyle(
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
              Expanded(
                child: PressDepth3D(
                  child: Material(
                    color: Colors.transparent,
                    borderRadius: BorderRadius.circular(13),
                    child: InkWell(
                      onTap: onOpenRankLadder,
                      borderRadius: BorderRadius.circular(13),
                      child: Container(
                        constraints: const BoxConstraints(minHeight: 46),
                        alignment: Alignment.center,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: <Color>[
                              Color(0xFFFEF9C3),
                              Color(0xFFFDE68A),
                            ],
                          ),
                          borderRadius: BorderRadius.circular(13),
                          border: Border.all(
                            color: const Color(0xFFF59E0B)
                                .withValues(alpha: 0.65),
                            width: 1.2,
                          ),
                          boxShadow: const <BoxShadow>[
                            BoxShadow(
                              color: Color(0xFFD97706),
                              offset: Offset(0, 3),
                            ),
                            BoxShadow(
                              color: Color(0x22D97706),
                              blurRadius: 10,
                              offset: Offset(0, 6),
                            ),
                          ],
                        ),
                        child: const Text(
                          '7-Rank Ladder ▸',
                          style: TextStyle(
                            color: Color(0xFF92400E),
                            fontSize: 12,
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
    );
  }

  Widget _buildSettingsCard() {
    return _DashboardSectionCard(
      graphicsQuality: graphicsQuality,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Settings',
            style: TextStyle(
              color: Color(0xFF0284C7),
              fontSize: 11,
              fontWeight: FontWeight.w900,
              letterSpacing: 1.0,
            ),
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: <Color>[Colors.white, Color(0xFFF8FAFC)],
              ),
              borderRadius: BorderRadius.circular(13),
              border: Border.all(
                color: GameColors.panelBorder.withValues(alpha: 0.12),
              ),
              boxShadow: const <BoxShadow>[
                BoxShadow(
                  color: Color(0x0D0F2744),
                  blurRadius: 8,
                  offset: Offset(0, 3),
                ),
              ],
            ),
            child: Row(
              children: [
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Sound Effects',
                        style: TextStyle(
                          color: GameColors.brandNavy,
                          fontSize: 13,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      Text(
                        'Flaps, Scores, Purchases & Milestones',
                        style: TextStyle(
                          color: Color(0xFF64748B),
                          fontSize: 10.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
                TactileSwitch3D(
                  value: sfxEnabled,
                  semanticLabel: 'Sound Effects',
                  onChanged: (_) => onToggleSfx(),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: <Color>[Colors.white, Color(0xFFF8FAFC)],
              ),
              borderRadius: BorderRadius.circular(13),
              border: Border.all(
                color: GameColors.panelBorder.withValues(alpha: 0.12),
              ),
              boxShadow: const <BoxShadow>[
                BoxShadow(
                  color: Color(0x0D0F2744),
                  blurRadius: 8,
                  offset: Offset(0, 3),
                ),
              ],
            ),
            child: Row(
              children: [
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Background Music',
                        style: TextStyle(
                          color: GameColors.brandNavy,
                          fontSize: 13,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      Text(
                        'Ambient Synth Melody During Flights',
                        style: TextStyle(
                          color: Color(0xFF64748B),
                          fontSize: 10.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
                TactileSwitch3D(
                  value: bgmEnabled,
                  semanticLabel: 'Background Music',
                  onChanged: (_) => onToggleBgm(),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: <Color>[Colors.white, Color(0xFFF8FAFC)],
              ),
              borderRadius: BorderRadius.circular(13),
              border: Border.all(
                color: GameColors.panelBorder.withValues(alpha: 0.12),
              ),
              boxShadow: const <BoxShadow>[
                BoxShadow(
                  color: Color(0x0D0F2744),
                  blurRadius: 8,
                  offset: Offset(0, 3),
                ),
              ],
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Master Audio',
                        style: TextStyle(
                          color: GameColors.brandNavy,
                          fontSize: 13,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      Text(
                        muted
                            ? 'Global Volume Output (Muted)'
                            : 'Global Volume Output (Active)',
                        style: const TextStyle(
                          color: Color(0xFF64748B),
                          fontSize: 10.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
                TactileSwitch3D(
                  value: !muted,
                  activeColor: const Color(0xFF059669),
                  activeGlowColor: const Color(0xFF34D399),
                  semanticLabel: 'Master Audio',
                  onChanged: (_) => onToggleMuted(),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: <Color>[Colors.white, Color(0xFFF8FAFC)],
              ),
              borderRadius: BorderRadius.circular(13),
              border: Border.all(
                color: GameColors.panelBorder.withValues(alpha: 0.12),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Arcade Difficulty',
                  style: TextStyle(
                    color: GameColors.brandNavy,
                    fontSize: 12,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: const Color(0xFFE2E8F0).withValues(alpha: 0.8),
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: Row(
                    children: [
                      for (int i = 0; i < DifficultyLevel.values.length; i++) ...[
                        if (i > 0) const SizedBox(width: 4),
                        Expanded(
                          child: Builder(
                            builder: (BuildContext context) {
                              final DifficultyLevel diff =
                                  DifficultyLevel.values[i];
                              final bool active = diff == difficulty;
                              return PressDepth3D(
                                pressedScale: 0.96,
                                pressedOffsetY: 1.5,
                                child: Material(
                                  color: Colors.transparent,
                                  borderRadius: BorderRadius.circular(9),
                                  child: InkWell(
                                    onTap: () => onSelectDifficulty(diff),
                                    borderRadius: BorderRadius.circular(9),
                                    child: Container(
                                      constraints:
                                          const BoxConstraints(minHeight: 38),
                                      alignment: Alignment.center,
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 6,
                                      ),
                                      decoration: BoxDecoration(
                                        gradient: active
                                            ? LinearGradient(
                                                begin: Alignment.topCenter,
                                                end: Alignment.bottomCenter,
                                                colors: <Color>[
                                                  diff.accentColor
                                                      .withValues(alpha: 0.85),
                                                  diff.accentColor,
                                                ],
                                              )
                                            : null,
                                        borderRadius: BorderRadius.circular(9),
                                        boxShadow: active
                                            ? <BoxShadow>[
                                                BoxShadow(
                                                  color: diff.accentColor
                                                      .withValues(alpha: 0.36),
                                                  offset: const Offset(0, 2),
                                                ),
                                              ]
                                            : null,
                                      ),
                                      child: Text(
                                        diff.label,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          color: active
                                              ? Colors.white
                                              : GameColors.brandNavy,
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: <Color>[Colors.white, Color(0xFFF8FAFC)],
              ),
              borderRadius: BorderRadius.circular(13),
              border: Border.all(
                color: GameColors.panelBorder.withValues(alpha: 0.12),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Graphics Quality',
                      style: TextStyle(
                        color: GameColors.brandNavy,
                        fontSize: 12,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    Text(
                      graphicsQuality.hint,
                      style: const TextStyle(
                        color: Color(0xFF64748B),
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: const Color(0xFFE2E8F0).withValues(alpha: 0.8),
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: Row(
                    children: [
                      for (int i = 0; i < GraphicsQuality.values.length; i++) ...[
                        if (i > 0) const SizedBox(width: 4),
                        Expanded(
                          child: Builder(
                            builder: (BuildContext context) {
                              final GraphicsQuality q =
                                  GraphicsQuality.values[i];
                              final bool active = q == graphicsQuality;
                              return PressDepth3D(
                                pressedScale: 0.96,
                                pressedOffsetY: 1.5,
                                child: Material(
                                  color: Colors.transparent,
                                  borderRadius: BorderRadius.circular(9),
                                  child: InkWell(
                                    onTap: () => onSelectGraphicsQuality(q),
                                    borderRadius: BorderRadius.circular(9),
                                    child: Container(
                                      constraints:
                                          const BoxConstraints(minHeight: 38),
                                      alignment: Alignment.center,
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 6,
                                      ),
                                      decoration: BoxDecoration(
                                        gradient: active
                                            ? const LinearGradient(
                                                begin: Alignment.topCenter,
                                                end: Alignment.bottomCenter,
                                                colors: <Color>[
                                                  Color(0xFF38BDF8),
                                                  Color(0xFF0284C7),
                                                ],
                                              )
                                            : null,
                                        borderRadius: BorderRadius.circular(9),
                                        boxShadow: active
                                            ? const <BoxShadow>[
                                                BoxShadow(
                                                  color: Color(0xFF0369A1),
                                                  offset: Offset(0, 2),
                                                ),
                                              ]
                                            : null,
                                      ),
                                      child: Text(
                                        q.label,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          color: active
                                              ? Colors.white
                                              : GameColors.brandNavy,
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DashboardSectionCard extends StatelessWidget {
  const _DashboardSectionCard({
    required this.child,
    this.graphicsQuality = GraphicsQuality.high,
  });

  final Widget child;
  final GraphicsQuality graphicsQuality;

  @override
  Widget build(BuildContext context) {
    return DimensionalCard3D(
      padding: const EdgeInsets.all(14),
      borderRadius: 18,
      elevationOffset: 3,
      graphicsQuality: graphicsQuality,
      child: child,
    );
  }
}

class _StatCell extends StatelessWidget {
  const _StatCell({
    required this.label,
    required this.value,
    this.leading,
    this.subtitle,
  });

  final String label;
  final String value;
  final Widget? leading;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: <Color>[
            Colors.white,
            Color(0xFFF4F8FC),
          ],
        ),
        borderRadius: BorderRadius.circular(13),
        border: Border.all(
          color: GameColors.panelBorder.withValues(alpha: 0.12),
        ),
        boxShadow: const <BoxShadow>[
          BoxShadow(
            color: Color(0x100F2744),
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Color(0xFF64748B),
              fontSize: 10.5,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 2),
          if (leading == null)
            Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: GameColors.brandNavy,
                fontSize: 15.5,
                fontWeight: FontWeight.w900,
              ),
            )
          else
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                leading!,
                const SizedBox(width: 5),
                Flexible(
                  child: Text(
                    value,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: GameColors.brandNavy,
                      fontSize: 15.5,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
              ],
            ),
          if (subtitle != null) ...[
            const SizedBox(height: 2),
            Text(
              subtitle!,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Color(0xFF64748B),
                fontSize: 10,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _ResourceTile extends StatelessWidget {
  const _ResourceTile({
    required this.width,
    required this.label,
    required this.child,
    this.bgColor = const Color(0xFFF8FAFC),
    this.borderColor,
    this.labelColor = const Color(0xFF64748B),
  });

  final double width;
  final String label;
  final Widget child;
  final Color bgColor;
  final Color? borderColor;
  final Color labelColor;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: math.max(120, width),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: <Color>[Colors.white, bgColor],
          ),
          borderRadius: BorderRadius.circular(13),
          border: Border.all(
            color: borderColor ?? GameColors.panelBorder.withValues(alpha: 0.12),
          ),
          boxShadow: <BoxShadow>[
            BoxShadow(
              color: (borderColor ?? const Color(0xFF0F2744))
                  .withValues(alpha: 0.12),
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: labelColor,
                fontSize: 10.5,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 3),
            child,
          ],
        ),
      ),
    );
  }
}

class _AnimatedHeroBirdPreview extends StatefulWidget {
  const _AnimatedHeroBirdPreview({
    required this.skin,
    this.premiumSkin,
  });

  final BirdSkin skin;
  final PremiumBirdSkin? premiumSkin;

  @override
  State<_AnimatedHeroBirdPreview> createState() =>
      _AnimatedHeroBirdPreviewState();
}

class _AnimatedHeroBirdPreviewState extends State<_AnimatedHeroBirdPreview>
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
        ),
      );
    }

    return AnimatedBuilder(
      animation: _controller,
      builder: (BuildContext context, _) {
        final double t = _controller.value * math.pi * 2.0;
        final double floatY = math.sin(t * 2.0) * 2.2;
        return Transform.translate(
          offset: Offset(0, floatY),
          child: CustomPaint(
            painter: BirdPreviewPainter(
              skin: widget.skin,
              premiumSkin: widget.premiumSkin,
              wingPhase: t * 3.0 + 0.6,
              elapsedTime: _controller.value * 6.0,
              yaw3d: math.sin(t) * 0.24,
              pitch3d: math.cos(t) * 0.08,
            ),
          ),
        );
      },
    );
  }
}

class _CoinExchangeAndMilestoneCard extends StatefulWidget {
  const _CoinExchangeAndMilestoneCard({
    required this.goldenCoins,
    required this.diamonds,
    required this.totalPillars,
    required this.claimedPillarMilestones,
    required this.graphicsQuality,
    this.onExchangeCoinsForDiamond,
  });

  final int goldenCoins;
  final int diamonds;
  final int totalPillars;
  final int claimedPillarMilestones;
  final GraphicsQuality graphicsQuality;
  final Future<CoinExchangeResult> Function()? onExchangeCoinsForDiamond;

  @override
  State<_CoinExchangeAndMilestoneCard> createState() =>
      _CoinExchangeAndMilestoneCardState();
}

class _CoinExchangeAndMilestoneCardState
    extends State<_CoinExchangeAndMilestoneCard> {
  bool _isExchanging = false;
  String? _statusMessage;
  bool _statusIsError = false;

  Future<void> _handleExchangeTap() async {
    if (_isExchanging) return;

    if (widget.goldenCoins < CoinProgression.coinExchangeCost) {
      final int deficit = CoinProgression.coinExchangeCost - widget.goldenCoins;
      setState(() {
        _statusMessage =
            'Need $deficit More Gold Coins To Exchange For 1 Diamond (${widget.goldenCoins}/${CoinProgression.coinExchangeCost}).';
        _statusIsError = true;
      });
      return;
    }

    final bool? confirmed = await showDialog<bool>(
      context: context,
      barrierColor: GameColors.brandNavy.withValues(alpha: 0.45),
      builder: (BuildContext dialogContext) {
        final int afterCoins =
            math.max(0, widget.goldenCoins - CoinProgression.coinExchangeCost);
        final int afterDiamonds =
            widget.diamonds + CoinProgression.coinExchangeRewardDiamonds;
        return Dialog(
          backgroundColor: Colors.transparent,
          elevation: 0,
          child: StaggeredEntrance3D(
            durationMs: 200,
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
                        colors: <Color>[Color(0xFFFFFBEB), Color(0xFFF0F9FF)],
                      ),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: const Color(0xFFF59E0B).withValues(alpha: 0.45),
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
                        const SizedBox(height: 8),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              'New Balances',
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
                                  boxShadow: const <BoxShadow>[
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
                                    colors: <Color>[
                                      Color(0xFF38BDF8),
                                      Color(0xFF0284C7),
                                    ],
                                  ),
                                  borderRadius: BorderRadius.circular(12),
                                  boxShadow: const <BoxShadow>[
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

    if (confirmed != true || !mounted || _isExchanging) return;
    if (widget.onExchangeCoinsForDiamond == null) return;

    setState(() => _isExchanging = true);
    try {
      final CoinExchangeResult res = await widget.onExchangeCoinsForDiamond!();
      if (!mounted) return;
      if (res.ok) {
        setState(() {
          _statusMessage =
              'Exchanged 100 Gold Coins For 1 Diamond! Balance: ${res.diamonds} Diamonds.';
          _statusIsError = false;
        });
      } else {
        setState(() {
          _statusMessage =
              'Need ${res.deficit} More Gold Coins To Exchange For 1 Diamond (${res.goldenCoins}/${CoinProgression.coinExchangeCost}).';
          _statusIsError = true;
        });
      }
    } finally {
      if (mounted) {
        setState(() => _isExchanging = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool canExchange =
        widget.goldenCoins >= CoinProgression.coinExchangeCost && !_isExchanging;
    final int nextMilestoneTarget = CoinProgression.nextPillarMilestoneTarget(
      widget.claimedPillarMilestones,
    );
    final int prevMilestoneBase = math.max(
      0,
      nextMilestoneTarget - CoinProgression.pillarsPerMilestoneDiamond,
    );
    final int intoMilestone =
        (widget.totalPillars - prevMilestoneBase).clamp(
      0,
      CoinProgression.pillarsPerMilestoneDiamond,
    );
    final int pillarsRemaining =
        math.max(0, nextMilestoneTarget - widget.totalPillars);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(11),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: <Color>[Color(0xFFFFFBEB), Color(0xFFF0F9FF)],
            ),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: const Color(0xFF38BDF8).withValues(alpha: 0.45),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  const CoinIcon(size: 16),
                  const SizedBox(width: 5),
                  const Icon(
                    Icons.arrow_forward_rounded,
                    size: 14,
                    color: GameColors.brandNavy,
                  ),
                  const SizedBox(width: 5),
                  const DiamondIcon(size: 16),
                  const SizedBox(width: 8),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Exchange Coins For Diamonds',
                          style: TextStyle(
                            color: GameColors.brandNavy,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        Text(
                          '100 Gold Coins = 1 Diamond',
                          style: TextStyle(
                            color: Color(0xFF0369A1),
                            fontSize: 10.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  PressDepth3D(
                    enabled: !_isExchanging,
                    child: Material(
                      color: Colors.transparent,
                      borderRadius: BorderRadius.circular(10),
                      child: InkWell(
                        onTap: _isExchanging ? null : _handleExchangeTap,
                        borderRadius: BorderRadius.circular(10),
                        child: Container(
                          constraints: const BoxConstraints(minHeight: 38),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            gradient: canExchange
                                ? const LinearGradient(
                                    begin: Alignment.topCenter,
                                    end: Alignment.bottomCenter,
                                    colors: <Color>[
                                      Color(0xFF38BDF8),
                                      Color(0xFF0284C7),
                                    ],
                                  )
                                : const LinearGradient(
                                    colors: <Color>[
                                      Color(0xFFF8FAFC),
                                      Color(0xFFE2E8F0),
                                    ],
                                  ),
                            borderRadius: BorderRadius.circular(10),
                            boxShadow: <BoxShadow>[
                              BoxShadow(
                                color: canExchange
                                    ? const Color(0xFF0369A1)
                                    : const Color(0xFFCBD5E1),
                                offset: const Offset(0, 2),
                              ),
                            ],
                          ),
                          child: Text(
                            _isExchanging ? 'Exchanging...' : 'Exchange',
                            style: TextStyle(
                              color: canExchange
                                  ? Colors.white
                                  : const Color(0xFF475569),
                              fontSize: 11.5,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.85),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: GameColors.panelBorder.withValues(alpha: 0.1),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Next 200-Pillar Diamond Bonus',
                          style: TextStyle(
                            color: GameColors.brandNavy,
                            fontSize: 10.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          '$intoMilestone/200 ($pillarsRemaining Left)',
                          style: const TextStyle(
                            color: Color(0xFF0369A1),
                            fontSize: 10.5,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(5),
                      child: LinearProgressIndicator(
                        value: (intoMilestone /
                                CoinProgression.pillarsPerMilestoneDiamond)
                            .clamp(0.0, 1.0),
                        minHeight: 5,
                        backgroundColor: const Color(0xFFE2E8F0),
                        valueColor: const AlwaysStoppedAnimation<Color>(
                          Color(0xFF0284C7),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              if (_statusMessage != null) ...[
                const SizedBox(height: 7),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 7,
                  ),
                  decoration: BoxDecoration(
                    color: _statusIsError
                        ? const Color(0xFFFEF3C7)
                        : const Color(0xFFDCFCE7),
                    borderRadius: BorderRadius.circular(9),
                    border: Border.all(
                      color: _statusIsError
                          ? const Color(0xFFF59E0B)
                          : const Color(0xFF22C55E),
                    ),
                  ),
                  child: Text(
                    _statusMessage!,
                    style: TextStyle(
                      color: _statusIsError
                          ? const Color(0xFF92400E)
                          : const Color(0xFF166534),
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

