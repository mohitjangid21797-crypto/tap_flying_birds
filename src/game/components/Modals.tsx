import React, { useState } from 'react';
import {
  DIFFICULTY_CONFIG,
  DIFFICULTY_VALUES,
  GRAPHICS_QUALITY_CONFIG,
  GRAPHICS_QUALITY_VALUES,
  RANK_BADGES,
  RANK_CATEGORY_META,
  RankHelper,
  type DifficultyLevel,
  type GraphicsQuality,
} from '../config';
import { ACHIEVEMENTS, CoinProgression } from '../progression';
import { soundEngine } from '../audio';
import type {
  CoinExchangeResult,
  MilestoneBannerEvent,
  PlayerProgressSnapshot,
} from '../types';
import { ExchangeConfirmModal } from './ExchangeDialog';
import { CoinIcon, DiamondIcon, HeartIcon, RankBadgeIcon } from './Icons';

export const MilestoneBanner: React.FC<{ event: MilestoneBannerEvent | null }> = ({
  event,
}) => {
  if (!event) return null;
  const isRank = event.kind === 'rankUp';
  const isPillarDiamond = event.kind === 'pillarDiamond';
  const rank = event.rankBadge ?? RANK_BADGES[0];
  const level = event.level ?? 1;
  const awardedDiamonds =
    event.diamondsAwarded ?? CoinProgression.milestoneDiamondReward;
  const milestonePillars =
    event.milestonePillars ?? CoinProgression.pillarsPerMilestoneDiamond;

  return (
    <div className="pointer-events-none fixed inset-x-0 top-16 z-30 flex justify-center px-3">
      <div
        className={`flex max-w-[344px] items-center gap-3 rounded-2xl border-2 px-3.5 py-2.5 shadow-xl ${
          isRank
            ? 'border-amber-300 bg-[#0F172A]/95'
            : isPillarDiamond
              ? 'border-sky-300 bg-[#0C4A6E]/95'
              : 'border-yellow-300 bg-[#1E3A8A]/95'
        }`}
      >
        {isRank ? (
          <RankBadgeIcon badge={rank} size={36} />
        ) : isPillarDiamond ? (
          <div className="flex h-9 w-9 shrink-0 items-center justify-center rounded-xl bg-gradient-to-br from-sky-200 to-sky-600 shadow">
            <DiamondIcon size={22} />
          </div>
        ) : (
          <div className="flex h-9 w-9 shrink-0 items-center justify-center rounded-xl bg-gradient-to-br from-yellow-200 to-amber-500 text-[17px] font-black text-slate-900 shadow">
            {level}
          </div>
        )}

        <div className="min-w-0">
          <div className="flex items-center gap-1.5">
            <span
              className={`text-[10.5px] font-black tracking-wider ${
                isPillarDiamond ? 'text-sky-300' : 'text-yellow-300'
              }`}
            >
              {isRank
                ? 'Rank Up!'
                : isPillarDiamond
                  ? 'Diamond Milestone!'
                  : 'Level Up!'}
            </span>
            {isRank && event.prevRankBadge && (
              <span className="rounded bg-white/15 px-1.5 py-0.5 text-[9px] font-extrabold text-white">
                {event.prevRankBadge.shortLabel} → {rank.shortLabel}
              </span>
            )}
            {isPillarDiamond && (
              <span className="rounded bg-white/15 px-1.5 py-0.5 text-[9px] font-extrabold text-white">
                {milestonePillars} Pillars
              </span>
            )}
            {!isRank && !isPillarDiamond && event.prevLevel != null && (
              <span className="rounded bg-white/15 px-1.5 py-0.5 text-[9px] font-extrabold text-white">
                LV {event.prevLevel} → LV {level}
              </span>
            )}
          </div>
          <p className="truncate text-[15px] font-black text-white">
            {isRank
              ? rank.label
              : isPillarDiamond
                ? awardedDiamonds === 1
                  ? '+1 Diamond Earned!'
                  : `+${awardedDiamonds} Diamonds Earned!`
                : `Level ${level} Unlocked`}
          </p>
        </div>
      </div>
    </div>
  );
};

export const RankLadderModal: React.FC<{
  open: boolean;
  goldenCoins: number;
  onClose: () => void;
}> = ({ open, goldenCoins, onClose }) => {
  if (!open) return null;
  const current = RankHelper.fromGoldenCoins(goldenCoins);
  const next = RankHelper.nextAfter(current);
  const meta = RANK_CATEGORY_META[current.category];
  const progress = RankHelper.progressInRank(goldenCoins);

  return (
    <div
      className="fixed inset-0 z-40 flex items-center justify-center bg-[#15325B]/50 p-4 backdrop-blur-[2px]"
      onClick={onClose}
    >
      <div
        className="w-full max-w-[420px] rounded-[22px] border border-white bg-white p-4 shadow-2xl"
        onClick={(e) => e.stopPropagation()}
      >
        <div className="flex items-start justify-between gap-2">
          <div className="flex items-center gap-2.5">
            <RankBadgeIcon badge={current} size={42} />
            <div>
              <p className="text-[10.5px] font-black tracking-wide text-amber-700">
                7-Tier Rank Ladder
              </p>
              <h3
                style={{ color: meta.darkColor }}
                className="text-[20px] font-black"
              >
                {current.label}
              </h3>
              <p className="text-[11px] font-bold text-slate-600">
                {next
                  ? `${goldenCoins} / ${next.requiredGoldenCoins} Golden Coins To ${next.label}`
                  : `${goldenCoins} Golden Coins · Peak Grandmaster Tier!`}
              </p>
            </div>
          </div>
          <button
            type="button"
            onClick={onClose}
            className="rounded-lg bg-slate-100 px-2.5 py-1 text-[12px] font-extrabold text-[#15325B]"
          >
            Close
          </button>
        </div>

        <div className="mt-3 h-2 overflow-hidden rounded-full bg-slate-200">
          <div
            style={{
              width: `${Math.round(progress * 100)}%`,
              backgroundColor: meta.primaryColor,
            }}
            className="h-full rounded-full"
          />
        </div>

        <p className="mt-2.5 rounded-xl border border-amber-300/60 bg-amber-50 p-2.5 text-[10.5px] font-bold text-amber-900">
          Collect Spinning 3D Golden Coins Along Flight Paths And Score
          Milestones To Promote Across The 7 Competitive Ranks: Bronze → Silver →
          Gold → Platinum → Diamond → Heroic → Grandmaster.
        </p>

        <div className="custom-scroll mt-3 max-h-[260px] space-y-1.5 overflow-y-auto pr-1">
          {RANK_BADGES.map((b) => {
            const isCur = b.index === current.index;
            const unlocked = goldenCoins >= b.requiredGoldenCoins;
            const bMeta = RANK_CATEGORY_META[b.category];
            return (
              <div
                key={b.id}
                style={{
                  backgroundColor: isCur
                    ? bMeta.badgeBgColor
                    : unlocked
                      ? '#F8FAFC'
                      : '#F1F5F9',
                  borderColor: isCur ? bMeta.primaryColor : '#E2E8F0',
                }}
                className="flex items-center justify-between rounded-xl border px-2.5 py-2"
              >
                <div className="flex items-center gap-2.5">
                  <RankBadgeIcon badge={b} size={30} locked={!unlocked} />
                  <div>
                    <div className="flex items-center gap-1.5">
                      <span
                        style={{
                          color: unlocked ? bMeta.darkColor : '#64748B',
                        }}
                        className="text-[12.5px] font-black"
                      >
                        {b.label}
                      </span>
                      {isCur && (
                        <span
                          style={{ backgroundColor: bMeta.primaryColor }}
                          className="rounded px-1.5 py-0.5 text-[8.5px] font-black text-white"
                        >
                          Current
                        </span>
                      )}
                    </div>
                    <p className="text-[10px] font-bold text-slate-500">
                      {b.difficultySummary}
                    </p>
                  </div>
                </div>
                <div
                  className={`flex items-center gap-1 rounded-lg border px-2 py-0.5 text-[10.5px] font-black ${
                    unlocked
                      ? 'border-amber-400 bg-amber-100 text-amber-900'
                      : 'border-slate-300 bg-white text-slate-500'
                  }`}
                >
                  <CoinIcon size={11} />
                  {b.requiredGoldenCoins}
                </div>
              </div>
            );
          })}
        </div>
      </div>
    </div>
  );
};

export const LevelProgressModal: React.FC<{
  open: boolean;
  snapshot: PlayerProgressSnapshot;
  onOpenAchievements: () => void;
  onClose: () => void;
}> = ({ open, snapshot, onOpenAchievements, onClose }) => {
  if (!open) return null;
  const lv = snapshot.currentLevel;
  const rankTitle = CoinProgression.rankTitleForLevel(lv);
  const into = CoinProgression.pillarsIntoCurrentLevel(snapshot.totalPillars);
  const span = CoinProgression.pillarsSpanForCurrentLevel(snapshot.totalPillars);
  const remaining = CoinProgression.pillarsRemainingToNextLevel(
    snapshot.totalPillars
  );
  const progress = CoinProgression.progressInCurrentLevel(snapshot.totalPillars);
  const pct = Math.round(progress * 100);
  const shownLifelines =
    lv > 1 ? snapshot.lifelinesToReachLevel : snapshot.totalLifelinesUsed;

  return (
    <div
      className="fixed inset-0 z-40 flex items-center justify-center bg-[#15325B]/50 p-4 backdrop-blur-[2px]"
      onClick={onClose}
    >
      <div
        className="w-full max-w-[390px] rounded-[22px] border border-white bg-white p-4 shadow-2xl"
        onClick={(e) => e.stopPropagation()}
      >
        <div className="flex items-center justify-between gap-2">
          <div className="flex items-center gap-3">
            <div className="flex h-12 w-12 flex-col items-center justify-center rounded-xl border-2 border-amber-400 bg-[#0F172A] text-white">
              <span className="text-[8.5px] font-black text-amber-300">LV</span>
              <span className="text-[17px] font-black leading-none">{lv}</span>
            </div>
            <div>
              <p className="text-[10px] font-black tracking-wide text-sky-700">
                Level Progression
              </p>
              <h3 className="text-[18px] font-black text-[#15325B]">
                {rankTitle}
              </h3>
              <p className="text-[11px] font-bold text-slate-500">
                {remaining} More Pillars To Reach LV {lv + 1}
              </p>
            </div>
          </div>
          <button
            type="button"
            onClick={onClose}
            className="rounded-lg bg-slate-100 px-2.5 py-1 text-[12px] font-extrabold text-[#15325B]"
          >
            Close
          </button>
        </div>

        <div className="mt-3.5 rounded-xl border border-sky-300/60 bg-sky-50 p-3">
          <div className="flex justify-between text-[11px] font-black text-sky-800">
            <span>
              LV {lv} → LV {lv + 1}
            </span>
            <span>
              {into} / {span} Pillars ({pct}%)
            </span>
          </div>
          <div className="mt-2 h-2 overflow-hidden rounded-full bg-white">
            <div
              style={{ width: `${pct}%` }}
              className="h-full rounded-full bg-sky-600"
            />
          </div>
          <p className="mt-2 text-[10.5px] font-bold text-slate-600">
            Clearing Sky Pillars Advances Your Player Level, Boosts Cruise
            Speed, And Increases Rare Diamond Drop Intensity. Every 200 Pillars
            Awards +1 Bonus Diamond!
          </p>
        </div>

        <div className="mt-3 grid grid-cols-2 gap-2">
          <div className="rounded-xl border border-slate-200 bg-slate-50 p-2.5">
            <p className="text-[9.5px] font-extrabold text-slate-500">
              Total Pillars
            </p>
            <p className="text-[16px] font-black text-[#15325B]">
              {snapshot.totalPillars}
            </p>
          </div>
          <div className="rounded-xl border border-rose-200 bg-rose-50 p-2.5">
            <p className="text-[9.5px] font-extrabold text-rose-700">
              Lifelines To LV {lv}
            </p>
            <p className="flex items-center gap-1 text-[16px] font-black text-rose-900">
              <HeartIcon size={13} filled />
              {shownLifelines}
            </p>
          </div>
        </div>

        <button
          type="button"
          onClick={onOpenAchievements}
          className="mt-3 w-full rounded-xl border border-sky-400 bg-sky-50 py-2.5 text-[12.5px] font-black text-sky-800 hover:bg-sky-100"
        >
          View Career Achievements →
        </button>
      </div>
    </div>
  );
};

export const CoinsRewardsModal: React.FC<{
  open: boolean;
  goldenCoins: number;
  diamonds: number;
  onOpenRankLadder: () => void;
  onExchangeCoinsForDiamond: () => Promise<CoinExchangeResult>;
  onClose: () => void;
}> = ({
  open,
  goldenCoins,
  diamonds,
  onOpenRankLadder,
  onExchangeCoinsForDiamond,
  onClose,
}) => {
  const [confirmOpen, setConfirmOpen] = useState(false);
  const [isExchanging, setIsExchanging] = useState(false);
  const [msg, setMsg] = useState<string | null>(null);
  const [isError, setIsError] = useState(false);

  if (!open) return null;

  const current = RankHelper.fromGoldenCoins(goldenCoins);
  const next = RankHelper.nextAfter(current);
  const meta = RANK_CATEGORY_META[current.category];
  const progress = RankHelper.progressInRank(goldenCoins);
  const pct = Math.round(progress * 100);
  const canExchange = goldenCoins >= CoinProgression.coinExchangeCost;

  const handleExchangeTap = () => {
    if (isExchanging) return;
    if (!canExchange) {
      const missing = CoinProgression.coinExchangeCost - goldenCoins;
      soundEngine.play('hit');
      setIsError(true);
      setMsg(
        `You Need ${missing} More Gold Coins To Exchange For 1 Diamond. Collect Coins In Flight To Reach 100!`
      );
      return;
    }
    soundEngine.play('swoosh');
    setConfirmOpen(true);
  };

  const handleConfirm = async () => {
    if (isExchanging) {
      return {
        ok: false,
        goldenCoins,
        diamonds,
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
        setIsError(false);
        setMsg('Exchanged 100 Gold Coins For 1 Diamond!');
      } else {
        setIsError(true);
        setMsg(res.errorMessage ?? 'Could Not Complete Exchange.');
      }
      return res;
    } finally {
      setIsExchanging(false);
    }
  };

  return (
    <>
      <div
        className="fixed inset-0 z-40 flex items-center justify-center bg-[#15325B]/50 p-4 backdrop-blur-[2px]"
        onClick={() => {
          setMsg(null);
          onClose();
        }}
      >
        <div
          className="w-full max-w-[390px] rounded-[22px] border border-white bg-white p-4 shadow-2xl"
          onClick={(e) => e.stopPropagation()}
        >
          <div className="flex items-center justify-between gap-2">
            <div className="flex items-center gap-3">
              <div className="flex h-12 w-12 items-center justify-center rounded-xl border-2 border-amber-400 bg-amber-100">
                <CoinIcon size={28} />
              </div>
              <div>
                <p className="text-[10px] font-black tracking-wide text-amber-700">
                  Golden Coins & Rank Power
                </p>
                <h3 className="text-[18px] font-black text-[#15325B]">
                  {goldenCoins} Golden Coins
                </h3>
                <p className="text-[11px] font-bold text-slate-500">
                  {next
                    ? `${next.requiredGoldenCoins - goldenCoins} More For ${next.label}`
                    : 'Maximum Grandmaster Tier Unlocked!'}
                </p>
              </div>
            </div>
            <button
              type="button"
              onClick={() => {
                setMsg(null);
                onClose();
              }}
              className="rounded-lg bg-slate-100 px-2.5 py-1 text-[12px] font-extrabold text-[#15325B]"
            >
              Close
            </button>
          </div>

          <div
            style={{
              backgroundColor: meta.badgeBgColor,
              borderColor: meta.primaryColor,
            }}
            className="mt-3.5 rounded-xl border p-3"
          >
            <div className="flex items-center justify-between gap-2">
              <div className="flex items-center gap-2">
                <RankBadgeIcon badge={current} size={30} />
                <div>
                  <p
                    style={{ color: meta.darkColor }}
                    className="text-[12.5px] font-black"
                  >
                    Current Rank: {current.label}
                  </p>
                  <p className="text-[10px] font-bold text-slate-600">
                    {current.difficultySummary}
                  </p>
                </div>
              </div>
              <span className="text-[11px] font-black text-amber-900">
                {pct}%
              </span>
            </div>
            <div className="mt-2 h-2 overflow-hidden rounded-full bg-white">
              <div
                style={{
                  width: `${pct}%`,
                  backgroundColor: meta.primaryColor,
                }}
                className="h-full rounded-full"
              />
            </div>
          </div>

          {/* Exchange Coins For Diamonds */}
          <div className="mt-2.5 rounded-xl border border-sky-300/80 bg-sky-50 p-2.5">
            <div className="flex items-center justify-between gap-2">
              <div className="flex items-center gap-2">
                <CoinIcon size={16} />
                <div>
                  <p className="text-[12px] font-black text-[#15325B]">
                    Exchange Coins For Diamonds
                  </p>
                  <p className="text-[10.5px] font-extrabold text-sky-800">
                    100 Gold Coins = 1 Diamond
                  </p>
                </div>
              </div>
              <button
                type="button"
                disabled={isExchanging}
                onClick={handleExchangeTap}
                className={`press-depth-3d flex items-center gap-1 rounded-xl px-3 py-1.5 text-[11px] font-black text-white ${
                  canExchange
                    ? 'bg-sky-600 hover:bg-sky-500'
                    : 'bg-slate-400 hover:bg-slate-500'
                }`}
              >
                <span>Exchange</span>
                <DiamondIcon size={12} />
              </button>
            </div>
            {msg && (
              <div
                className={`mt-2 rounded-lg border px-2.5 py-1.5 text-[10.5px] font-extrabold ${
                  isError
                    ? 'border-rose-300 bg-rose-50 text-rose-800'
                    : 'border-emerald-300 bg-emerald-50 text-emerald-800'
                }`}
              >
                {msg}
              </div>
            )}
          </div>

          <p className="mt-2.5 rounded-xl border border-amber-300/60 bg-amber-50 p-2.5 text-[10.5px] font-bold text-amber-900">
            Golden Coins Spawn Every 2 Pillars In Speed Up And Every 3 Pillars In
            Classic. Collect Them To Advance Automatically Across All 7 Ranks.
          </p>

          <button
            type="button"
            onClick={() => {
              setMsg(null);
              onOpenRankLadder();
            }}
            className="press-depth-3d mt-3 w-full rounded-xl border-b-[3px] border-amber-700 bg-amber-500 py-2.5 text-[13px] font-black text-white hover:bg-amber-400"
          >
            Inspect 7-Tier Rank Progression →
          </button>
        </div>
      </div>

      <ExchangeConfirmModal
        open={confirmOpen}
        goldenCoins={goldenCoins}
        diamonds={diamonds}
        isBusy={isExchanging}
        onCancel={() => setConfirmOpen(false)}
        onConfirm={handleConfirm}
      />
    </>
  );
};

export const AchievementsModal: React.FC<{
  open: boolean;
  unlockedIds: string[];
  onClose: () => void;
}> = ({ open, unlockedIds, onClose }) => {
  if (!open) return null;
  return (
    <div
      className="fixed inset-0 z-40 flex items-center justify-center bg-[#15325B]/50 p-4 backdrop-blur-[2px]"
      onClick={onClose}
    >
      <div
        className="w-full max-w-[420px] rounded-[22px] border border-white bg-white p-4 shadow-2xl"
        onClick={(e) => e.stopPropagation()}
      >
        <div className="flex items-center justify-between">
          <div>
            <p className="text-[10.5px] font-black tracking-wide text-sky-600">
              Milestones & Rewards
            </p>
            <h3 className="text-[18px] font-black text-[#15325B]">
              Achievements ({unlockedIds.length}/{ACHIEVEMENTS.length})
            </h3>
          </div>
          <button
            type="button"
            onClick={onClose}
            className="rounded-lg bg-slate-100 px-2.5 py-1 text-[12px] font-extrabold text-[#15325B]"
          >
            Close
          </button>
        </div>

        <div className="custom-scroll mt-3 max-h-[340px] space-y-1.5 overflow-y-auto pr-1">
          {ACHIEVEMENTS.map((ach) => {
            const earned = unlockedIds.includes(ach.id);
            return (
              <div
                key={ach.id}
                className={`flex items-center justify-between rounded-xl border px-2.5 py-2 ${
                  earned
                    ? 'border-emerald-500 bg-emerald-50'
                    : 'border-slate-200 bg-slate-50'
                }`}
              >
                <div className="min-w-0 pr-2">
                  <p className="text-[12.5px] font-black text-[#15325B]">
                    {earned ? '✓ ' : ''}
                    {ach.title}
                  </p>
                  <p className="text-[10.5px] font-bold text-slate-500">
                    {ach.description}
                  </p>
                </div>
                <div className="flex shrink-0 items-center gap-1 rounded-lg bg-sky-100 px-2 py-1 text-[10.5px] font-black text-sky-800">
                  +{ach.diamondReward}
                  <DiamondIcon size={11} />
                </div>
              </div>
            );
          })}
        </div>
      </div>
    </div>
  );
};

export const SettingsModal: React.FC<{
  open: boolean;
  snapshot: PlayerProgressSnapshot;
  onToggleSfx: () => void;
  onToggleBgm: () => void;
  onToggleMuted: () => void;
  onSelectDifficulty: (d: DifficultyLevel) => void;
  onSelectGraphicsQuality: (q: GraphicsQuality) => void;
  onClose: () => void;
}> = ({
  open,
  snapshot,
  onToggleSfx,
  onToggleBgm,
  onToggleMuted,
  onSelectDifficulty,
  onSelectGraphicsQuality,
  onClose,
}) => {
  if (!open) return null;
  return (
    <div
      className="fixed inset-0 z-40 flex items-center justify-center bg-[#15325B]/50 p-4 backdrop-blur-[2px]"
      onClick={onClose}
    >
      <div
        className="w-full max-w-[370px] rounded-[22px] border border-white bg-white p-4 shadow-2xl"
        onClick={(e) => e.stopPropagation()}
      >
        <div className="flex items-center justify-between">
          <div>
            <p className="text-[10.5px] font-black tracking-wide text-sky-600">
              Preferences
            </p>
            <h3 className="text-[20px] font-black text-[#15325B]">
              Game Settings
            </h3>
          </div>
          <button
            type="button"
            onClick={onClose}
            className="rounded-lg bg-slate-100 px-2.5 py-1 text-[12px] font-extrabold text-[#15325B]"
          >
            Close
          </button>
        </div>

        <div className="mt-3.5 space-y-2.5">
          {(
            [
              [
                'Sound Effects',
                'Flaps, Scores, Purchases & Milestones',
                snapshot.sfxEnabled,
                onToggleSfx,
              ],
              [
                'Background Music',
                'Dynamic Skyline Soundtrack During Flight',
                snapshot.bgmEnabled,
                onToggleBgm,
              ],
              [
                'Master Audio',
                snapshot.muted
                  ? 'Global Volume Output (Muted)'
                  : 'Global Volume Output (Active)',
                !snapshot.muted,
                onToggleMuted,
              ],
            ] as Array<[string, string, boolean, () => void]>
          ).map(([title, sub, active, handler]) => (
            <div
              key={title}
              className="flex items-center justify-between rounded-xl border border-slate-200 bg-slate-50 px-3 py-2"
            >
              <div>
                <p className="text-[13px] font-black text-[#15325B]">{title}</p>
                <p className="text-[10.5px] font-semibold text-slate-500">
                  {sub}
                </p>
              </div>
              <button
                type="button"
                onClick={handler}
                className={`rounded-lg px-3 py-1 text-[11px] font-black text-white ${
                  active ? 'bg-sky-600' : 'bg-slate-400'
                }`}
              >
                {active ? 'On' : 'Off'}
              </button>
            </div>
          ))}

          <div className="rounded-xl border border-slate-200 bg-slate-50 p-2.5">
            <p className="mb-1.5 text-[12px] font-black text-[#15325B]">
              Arcade Difficulty
            </p>
            <div className="grid grid-cols-3 gap-1.5">
              {DIFFICULTY_VALUES.map((d) => (
                <button
                  key={d}
                  type="button"
                  onClick={() => onSelectDifficulty(d)}
                  className={`rounded-lg py-1.5 text-[11px] font-black ${
                    snapshot.difficulty === d
                      ? 'bg-sky-600 text-white'
                      : 'bg-white text-slate-600'
                  }`}
                >
                  {DIFFICULTY_CONFIG[d].label}
                </button>
              ))}
            </div>
          </div>

          <div className="rounded-xl border border-slate-200 bg-slate-50 p-2.5">
            <div className="mb-1.5 flex items-center justify-between">
              <p className="text-[12px] font-black text-[#15325B]">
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
                  className={`rounded-lg py-1.5 text-[11px] font-black ${
                    snapshot.graphicsQuality === q
                      ? 'bg-sky-600 text-white'
                      : 'bg-white text-slate-600'
                  }`}
                >
                  {GRAPHICS_QUALITY_CONFIG[q].label}
                </button>
              ))}
            </div>
          </div>
        </div>

        <button
          type="button"
          onClick={onClose}
          className="press-depth-3d mt-4 w-full rounded-xl border-b-[3px] border-[#09172B] bg-[#15325B] py-2.5 text-[13px] font-black text-white"
        >
          Done
        </button>
      </div>
    </div>
  );
};
