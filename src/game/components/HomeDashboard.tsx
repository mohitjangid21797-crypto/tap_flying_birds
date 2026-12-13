import React, { useState } from 'react';
import {
  BIRD_SKINS,
  DIFFICULTY_CONFIG,
  DIFFICULTY_VALUES,
  GAME_MAPS,
  GRAPHICS_QUALITY_CONFIG,
  GRAPHICS_QUALITY_VALUES,
  RANK_CATEGORY_META,
  RankHelper,
  getBirdSkin,
  getMapById,
  getPremiumBirdSkin,
  resolveActiveBirdProfile,
  type DifficultyLevel,
  type GraphicsQuality,
} from '../config';
import { CoinProgression, ACHIEVEMENTS } from '../progression';
import { soundEngine } from '../audio';
import { sanitizePlayerName } from '../storage';
import type { CoinExchangeResult, PlayerProgressSnapshot } from '../types';
import { BirdPreview } from './BirdPreview';
import { ExchangeConfirmModal } from './ExchangeDialog';
import { CoinIcon, DiamondIcon, HeartIcon, RankBadgeIcon } from './Icons';

interface HomeDashboardProps {
  open: boolean;
  snapshot: PlayerProgressSnapshot;
  onClose: () => void;
  onUpdatePlayerName: (name: string) => void;
  onOpenAchievements: () => void;
  onOpenRankLadder: () => void;
  onToggleSfx: () => void;
  onToggleBgm: () => void;
  onToggleMuted: () => void;
  onSelectDifficulty: (d: DifficultyLevel) => void;
  onSelectGraphicsQuality: (q: GraphicsQuality) => void;
  onExchangeCoinsForDiamond: () => Promise<CoinExchangeResult>;
}

export const HomeDashboard: React.FC<HomeDashboardProps> = ({
  open,
  snapshot,
  onClose,
  onUpdatePlayerName,
  onOpenAchievements,
  onOpenRankLadder,
  onToggleSfx,
  onToggleBgm,
  onToggleMuted,
  onSelectDifficulty,
  onSelectGraphicsQuality,
  onExchangeCoinsForDiamond,
}) => {
  const [editingName, setEditingName] = useState(false);
  const [nameDraft, setNameDraft] = useState(snapshot.playerName);
  const [confirmOpen, setConfirmOpen] = useState(false);
  const [isExchanging, setIsExchanging] = useState(false);
  const [exchangeFeedback, setExchangeFeedback] = useState<string | null>(null);
  const [exchangeError, setExchangeError] = useState(false);

  if (!open) return null;

  const rankBadge = RankHelper.fromGoldenCoins(snapshot.goldenCoins);
  const nextRank = RankHelper.nextAfter(rankBadge);
  const rankMeta = RANK_CATEGORY_META[rankBadge.category];
  const selectedMap = getMapById(snapshot.selectedMap);
  const baseBird = getBirdSkin(snapshot.selectedBird);
  const premBird = getPremiumBirdSkin(snapshot.selectedPremiumBird);
  const activeKey = premBird?.id ?? baseBird.id;
  const upgradeLv = CoinProgression.birdUpgradeLevelFor(
    activeKey,
    snapshot.birdUpgrades
  );
  const birdProfile = resolveActiveBirdProfile(baseBird, premBird, upgradeLv);
  const unlockedMapsCount = GAME_MAPS.filter((m) =>
    CoinProgression.isMapUnlocked(m.id, snapshot.unlockedMaps)
  ).length;
  const unlockedBirdsCount = BIRD_SKINS.filter((b) =>
    CoinProgression.isBirdUnlocked(b.id, snapshot.purchasedBirds)
  ).length;

  const nextPillarTarget = CoinProgression.nextPillarMilestoneTarget(
    snapshot.claimedPillarMilestones
  );
  const pillarsRemainder =
    snapshot.totalPillars % CoinProgression.pillarsPerMilestoneDiamond;
  const pillarsToNext =
    CoinProgression.pillarsPerMilestoneDiamond - pillarsRemainder;
  const milestoneRatio =
    pillarsRemainder / CoinProgression.pillarsPerMilestoneDiamond;

  const canExchange = snapshot.goldenCoins >= CoinProgression.coinExchangeCost;

  const handleExchangeTap = () => {
    if (isExchanging) return;
    if (!canExchange) {
      const missing = CoinProgression.coinExchangeCost - snapshot.goldenCoins;
      soundEngine.play('hit');
      setExchangeError(true);
      setExchangeFeedback(
        `You Need ${missing} More Gold Coins To Exchange For 1 Diamond. 100 Gold Coins = 1 Diamond.`
      );
      return;
    }
    soundEngine.play('swoosh');
    setConfirmOpen(true);
  };

  const handleConfirmExchange = async () => {
    if (isExchanging) {
      return {
        ok: false,
        goldenCoins: snapshot.goldenCoins,
        diamonds: snapshot.diamonds,
        coinsSpent: 0,
        diamondsAdded: 0,
        errorMessage: 'Exchange Already In Progress. Please Wait A Moment.',
      };
    }
    setIsExchanging(true);
    try {
      const res = await onExchangeCoinsForDiamond();
      setConfirmOpen(false);
      if (res.ok) {
        setExchangeError(false);
        setExchangeFeedback('Exchanged 100 Gold Coins For 1 Diamond!');
      } else {
        setExchangeError(true);
        setExchangeFeedback(
          res.errorMessage ?? 'Could Not Complete Coin Exchange.'
        );
      }
      return res;
    } finally {
      setIsExchanging(false);
    }
  };

  const commitName = () => {
    const clean = sanitizePlayerName(nameDraft, snapshot.playerName);
    setNameDraft(clean);
    onUpdatePlayerName(clean);
    setEditingName(false);
  };

  return (
    <div
      className="fixed inset-0 z-40 flex items-center justify-center bg-gradient-to-b from-[#56C8FA]/95 to-[#E0F2FE]/98 p-3 sm:p-5 backdrop-blur-xs"
      onClick={onClose}
    >
      <div
        className="flex max-h-[94vh] w-full max-w-[780px] flex-col overflow-hidden rounded-[26px] border-2 border-white bg-[#F8FAFC] shadow-2xl"
        onClick={(e) => e.stopPropagation()}
      >
        {/* Top Bar */}
        <div className="flex items-center justify-between border-b border-sky-200/80 bg-white px-4 py-3">
          <div className="flex items-center gap-2.5">
            <button
              type="button"
              onClick={onClose}
              className="rounded-xl border border-slate-200 bg-slate-100 px-3 py-1.5 text-[12px] font-black text-[#15325B] hover:bg-slate-200"
            >
              ← Play
            </button>
            <div>
              <p className="text-[10px] font-black tracking-wide text-sky-700">
                Pilot Command Center
              </p>
              <h2 className="font-display text-[19px] font-black text-[#15325B]">
                Home & Profile
              </h2>
            </div>
          </div>

          <button
            type="button"
            onClick={onOpenAchievements}
            className="press-depth-3d rounded-xl border border-sky-300 bg-sky-50 px-3 py-1.5 text-[11.5px] font-black text-sky-800 hover:bg-sky-100"
          >
            Achievements ({snapshot.unlockedAchievements.length}/
            {ACHIEVEMENTS.length})
          </button>
        </div>

        {/* Body */}
        <div className="custom-scroll flex-1 space-y-4 overflow-y-auto p-4">
          {/* Pilot Identity + Current Rank + Active Bird */}
          <div className="grid grid-cols-1 gap-3 md:grid-cols-2">
            <div className="rounded-2xl border border-slate-200 bg-white p-3.5 shadow-xs">
              <div className="flex items-center justify-between gap-2">
                <div className="flex items-center gap-2.5">
                  <div className="flex h-11 w-11 items-center justify-center rounded-xl border-2 border-amber-400 bg-[#0F172A] text-white">
                    <div className="text-center leading-tight">
                      <div className="text-[8px] font-black text-amber-300">
                        LV
                      </div>
                      <div className="text-[15px] font-black">
                        {snapshot.currentLevel}
                      </div>
                    </div>
                  </div>
                  <div>
                    {editingName ? (
                      <div className="flex items-center gap-1.5">
                        <input
                          value={nameDraft}
                          onChange={(e) => setNameDraft(e.target.value)}
                          maxLength={18}
                          onKeyDown={(e) => {
                            if (e.key === 'Enter') commitName();
                          }}
                          className="w-32 rounded-lg border border-sky-400 px-2 py-0.5 text-[13px] font-black text-[#15325B] outline-none"
                          autoFocus
                        />
                        <button
                          type="button"
                          onClick={commitName}
                          className="rounded-lg bg-sky-600 px-2 py-0.5 text-[11px] font-black text-white"
                        >
                          Save
                        </button>
                      </div>
                    ) : (
                      <button
                        type="button"
                        onClick={() => {
                          setNameDraft(snapshot.playerName);
                          setEditingName(true);
                        }}
                        className="flex items-center gap-1 text-left"
                      >
                        <span className="text-[16px] font-black text-[#15325B]">
                          {snapshot.playerName}
                        </span>
                        <span className="text-[11px] font-bold text-sky-600">
                          Edit
                        </span>
                      </button>
                    )}
                    <p className="text-[11px] font-bold text-slate-500">
                      {CoinProgression.rankTitleForLevel(snapshot.currentLevel)}{' '}
                      · #{selectedMap.stageNumber} {selectedMap.label}
                    </p>
                  </div>
                </div>
              </div>

              <button
                type="button"
                onClick={onOpenRankLadder}
                style={{
                  backgroundColor: rankMeta.badgeBgColor,
                  borderColor: rankMeta.primaryColor,
                }}
                className="mt-3 flex w-full items-center justify-between rounded-xl border px-3 py-2 text-left transition hover:brightness-98"
              >
                <div className="flex items-center gap-2.5">
                  <RankBadgeIcon badge={rankBadge} size={34} />
                  <div>
                    <p className="text-[9.5px] font-black text-slate-500">
                      Current Rank
                    </p>
                    <p
                      style={{ color: rankMeta.darkColor }}
                      className="text-[14px] font-black"
                    >
                      {rankBadge.label}
                    </p>
                    <p className="text-[10.5px] font-bold text-slate-600">
                      {nextRank
                        ? `${snapshot.goldenCoins}/${nextRank.requiredGoldenCoins} Coins → ${nextRank.label}`
                        : `${snapshot.goldenCoins} Coins · Max Rank`}
                    </p>
                  </div>
                </div>
                <span className="text-[11px] font-black text-slate-600">
                  Ladder →
                </span>
              </button>
            </div>

            <div className="flex items-center justify-between rounded-2xl border border-slate-200 bg-white p-3.5 shadow-xs">
              <div>
                <p className="text-[10px] font-black text-sky-700">
                  Active Bird · LV {upgradeLv}/5
                </p>
                <h3 className="text-[16px] font-black text-[#15325B]">
                  {birdProfile.label}
                </h3>
                <p className="text-[11px] font-bold text-slate-600">
                  {birdProfile.role}
                </p>
                <p className="mt-1 text-[10.5px] font-semibold text-slate-500">
                  {birdProfile.capabilitySummary}
                </p>
              </div>
              <BirdPreview profile={birdProfile} width={118} height={86} />
            </div>
          </div>

          {/* Career Stats */}
          <div>
            <h3 className="mb-2 text-[13px] font-black text-[#15325B]">
              Flight Records
            </h3>
            <div className="grid grid-cols-2 gap-2.5 sm:grid-cols-4">
              {[
                ['Best Score', `${snapshot.bestScore}`],
                ['Total Pillars', `${snapshot.totalPillars}`],
                ['Best Distance', `${snapshot.bestDistance}m`],
                ['Highest Level', `LV ${snapshot.highestLevel}`],
              ].map(([label, val]) => (
                <div
                  key={label}
                  className="rounded-xl border border-slate-200 bg-white p-2.5 shadow-xs"
                >
                  <p className="text-[10px] font-extrabold text-slate-500">
                    {label}
                  </p>
                  <p className="text-[17px] font-black text-[#15325B]">{val}</p>
                </div>
              ))}
            </div>
          </div>

          {/* Game Resources + Coin Exchange + 200-Pillar Bonus */}
          <div>
            <h3 className="mb-2 text-[13px] font-black text-[#15325B]">
              Game Resources
            </h3>
            <div className="grid grid-cols-1 gap-2.5 sm:grid-cols-2">
              <div className="flex items-center justify-between rounded-2xl border border-amber-300 bg-amber-50/75 p-3">
                <div className="flex items-center gap-2.5">
                  <CoinIcon size={24} />
                  <div>
                    <p className="text-[10.5px] font-extrabold text-amber-800">
                      Gold Coins
                    </p>
                    <p className="text-[18px] font-black text-amber-950">
                      {snapshot.goldenCoins}
                    </p>
                  </div>
                </div>
                <span className="text-[10.5px] font-bold text-amber-800">
                  Used For Ranks & Exchange
                </span>
              </div>

              <div className="flex items-center justify-between rounded-2xl border border-sky-300 bg-sky-50/80 p-3">
                <div className="flex items-center gap-2.5">
                  <DiamondIcon size={24} />
                  <div>
                    <p className="text-[10.5px] font-extrabold text-sky-800">
                      Diamonds
                    </p>
                    <p className="text-[18px] font-black text-sky-950">
                      {snapshot.diamonds}
                    </p>
                  </div>
                </div>
                <span className="text-[10.5px] font-bold text-sky-800">
                  {unlockedMapsCount}/{GAME_MAPS.length} Worlds ·{' '}
                  {unlockedBirdsCount}/{BIRD_SKINS.length} Birds
                </span>
              </div>
            </div>

            {/* Exchange Gold Coins For Diamonds Card */}
            <div className="mt-2.5 rounded-2xl border border-sky-300/80 bg-white p-3.5 shadow-xs">
              <div className="flex flex-wrap items-center justify-between gap-2">
                <div className="flex items-center gap-2.5">
                  <div className="flex items-center gap-1 rounded-xl border border-amber-200 bg-amber-50 px-2.5 py-1.5">
                    <CoinIcon size={16} />
                    <span className="text-[12px] font-black text-amber-900">
                      100
                    </span>
                  </div>
                  <span className="text-[13px] font-black text-slate-400">
                    →
                  </span>
                  <div className="flex items-center gap-1 rounded-xl border border-sky-200 bg-sky-50 px-2.5 py-1.5">
                    <DiamondIcon size={16} />
                    <span className="text-[12px] font-black text-sky-900">
                      1
                    </span>
                  </div>
                  <div>
                    <p className="text-[13px] font-black text-[#15325B]">
                      Coin To Diamond Exchange
                    </p>
                    <p className="text-[11px] font-bold text-sky-700">
                      100 Gold Coins = 1 Diamond
                    </p>
                  </div>
                </div>

                <button
                  type="button"
                  disabled={isExchanging}
                  onClick={handleExchangeTap}
                  className={`press-depth-3d flex items-center gap-1.5 rounded-xl border-b-[3px] px-3.5 py-2 text-[12px] font-black text-white ${
                    canExchange
                      ? 'border-sky-800 bg-sky-600 hover:bg-sky-500'
                      : 'border-slate-500 bg-slate-400 hover:bg-slate-500'
                  }`}
                >
                  <span>Exchange 100 Coins</span>
                  <DiamondIcon size={14} />
                </button>
              </div>

              {exchangeFeedback && (
                <div
                  className={`mt-2.5 rounded-xl border px-3 py-2 text-[11.5px] font-extrabold ${
                    exchangeError
                      ? 'border-rose-300 bg-rose-50 text-rose-800'
                      : 'border-emerald-300 bg-emerald-50 text-emerald-800'
                  }`}
                >
                  {exchangeFeedback}
                </div>
              )}

              {/* 200-Pillar Diamond Milestone Tracker */}
              <div className="mt-3 rounded-xl border border-sky-100 bg-sky-50/75 p-2.5">
                <div className="flex items-center justify-between text-[11px] font-black text-[#15325B]">
                  <span className="flex items-center gap-1.5">
                    <DiamondIcon size={13} />
                    200-Pillar Diamond Bonus
                  </span>
                  <span className="text-sky-800">
                    {pillarsRemainder}/200 ({pillarsToNext} To Next Diamond @{' '}
                    {nextPillarTarget})
                  </span>
                </div>
                <div className="mt-1.5 h-2 overflow-hidden rounded-full bg-white">
                  <div
                    style={{ width: `${Math.round(milestoneRatio * 100)}%` }}
                    className="h-full rounded-full bg-gradient-to-r from-sky-400 to-sky-600 transition-all"
                  />
                </div>
                <p className="mt-1 text-[10px] font-bold text-slate-600">
                  Earn +1 Free Diamond Every 200 Cumulative Pillars Cleared ·
                  Claimed Milestones: {snapshot.claimedPillarMilestones}
                </p>
              </div>
            </div>
          </div>

          {/* Preferences */}
          <div className="grid grid-cols-1 gap-3 md:grid-cols-2">
            <div className="space-y-2 rounded-2xl border border-slate-200 bg-white p-3.5 shadow-xs">
              <h3 className="text-[13px] font-black text-[#15325B]">
                Audio Controls
              </h3>
              <div className="flex items-center justify-between text-[12px] font-bold text-slate-700">
                <span>Sound Effects</span>
                <button
                  type="button"
                  onClick={onToggleSfx}
                  className={`rounded-lg px-3 py-1 text-[11px] font-black text-white ${
                    snapshot.sfxEnabled ? 'bg-sky-600' : 'bg-slate-400'
                  }`}
                >
                  {snapshot.sfxEnabled ? 'On' : 'Off'}
                </button>
              </div>
              <div className="flex items-center justify-between text-[12px] font-bold text-slate-700">
                <span>Background Music</span>
                <button
                  type="button"
                  onClick={onToggleBgm}
                  className={`rounded-lg px-3 py-1 text-[11px] font-black text-white ${
                    snapshot.bgmEnabled ? 'bg-sky-600' : 'bg-slate-400'
                  }`}
                >
                  {snapshot.bgmEnabled ? 'On' : 'Off'}
                </button>
              </div>
              <div className="flex items-center justify-between text-[12px] font-bold text-slate-700">
                <span>Master Audio</span>
                <button
                  type="button"
                  onClick={onToggleMuted}
                  className={`rounded-lg px-3 py-1 text-[11px] font-black text-white ${
                    !snapshot.muted ? 'bg-emerald-600' : 'bg-rose-500'
                  }`}
                >
                  {snapshot.muted ? 'Muted' : 'Active'}
                </button>
              </div>
            </div>

            <div className="space-y-2.5 rounded-2xl border border-slate-200 bg-white p-3.5 shadow-xs">
              <div>
                <p className="mb-1 text-[11.5px] font-black text-[#15325B]">
                  Arcade Difficulty
                </p>
                <div className="grid grid-cols-3 gap-1.5">
                  {DIFFICULTY_VALUES.map((d) => (
                    <button
                      key={d}
                      type="button"
                      onClick={() => onSelectDifficulty(d)}
                      className={`rounded-xl py-1.5 text-[11px] font-black ${
                        snapshot.difficulty === d
                          ? 'bg-sky-600 text-white'
                          : 'bg-slate-100 text-slate-600 hover:bg-slate-200'
                      }`}
                    >
                      {DIFFICULTY_CONFIG[d].label}
                    </button>
                  ))}
                </div>
              </div>

              <div>
                <div className="mb-1 flex items-center justify-between">
                  <p className="text-[11.5px] font-black text-[#15325B]">
                    Graphics Quality
                  </p>
                  <span className="text-[10px] font-bold text-slate-500">
                    {GRAPHICS_QUALITY_CONFIG[snapshot.graphicsQuality].hint}
                  </span>
                </div>
                <div className="grid grid-cols-3 gap-1.5">
                  {GRAPHICS_QUALITY_VALUES.map((q) => (
                    <button
                      key={q}
                      type="button"
                      onClick={() => onSelectGraphicsQuality(q)}
                      className={`rounded-xl py-1.5 text-[11px] font-black ${
                        snapshot.graphicsQuality === q
                          ? 'bg-sky-600 text-white'
                          : 'bg-slate-100 text-slate-600 hover:bg-slate-200'
                      }`}
                    >
                      {GRAPHICS_QUALITY_CONFIG[q].label}
                    </button>
                  ))}
                </div>
              </div>

              <div className="flex items-center justify-between rounded-xl bg-rose-50 px-2.5 py-1.5 text-[11px] font-bold text-rose-800">
                <span className="flex items-center gap-1">
                  <HeartIcon size={12} filled />
                  Lifelines Used
                </span>
                <span>{snapshot.totalLifelinesUsed}</span>
              </div>
            </div>
          </div>
        </div>
      </div>

      <ExchangeConfirmModal
        open={confirmOpen}
        goldenCoins={snapshot.goldenCoins}
        diamonds={snapshot.diamonds}
        isBusy={isExchanging}
        onCancel={() => setConfirmOpen(false)}
        onConfirm={handleConfirmExchange}
      />
    </div>
  );
};
