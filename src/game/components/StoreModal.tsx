import React, { useState } from 'react';
import {
  BIRD_RARITY_META,
  BIRD_SKINS,
  GAME_MAPS,
  MAP_TIER_META,
  MAP_TIER_VALUES,
  PREMIUM_BIRD_SKINS,
  resolveActiveBirdProfile,
  type BirdSkinId,
  type MapTier,
  type PremiumBirdSkinId,
} from '../config';
import { CoinProgression } from '../progression';
import { soundEngine } from '../audio';
import type { CoinExchangeResult } from '../types';
import { BirdPreview } from './BirdPreview';
import { ExchangeConfirmModal } from './ExchangeDialog';
import { CoinIcon, DiamondIcon } from './Icons';

export type StoreTab = 'maps' | 'birds' | 'premium';

interface StoreModalProps {
  open: boolean;
  initialTab?: StoreTab;
  selectedMapId: string;
  selectedBirdId: BirdSkinId;
  selectedPremiumId: PremiumBirdSkinId | null;
  diamonds: number;
  goldenCoins: number;
  unlockedMaps: string[];
  purchasedBirds: string[];
  birdUpgrades: Record<string, number>;
  onClose: () => void;
  onUpdateStoreState: (patch: {
    diamonds?: number;
    unlockedMaps?: string[];
    purchasedBirds?: string[];
    birdUpgrades?: Record<string, number>;
    selectedMapId?: string;
    selectedBirdId?: BirdSkinId;
    selectedPremiumId?: PremiumBirdSkinId | null;
  }) => void;
  onExchangeCoinsForDiamond: () => Promise<CoinExchangeResult>;
}

export const StoreModal: React.FC<StoreModalProps> = ({
  open,
  initialTab = 'maps',
  selectedMapId,
  selectedBirdId,
  selectedPremiumId,
  diamonds,
  goldenCoins,
  unlockedMaps,
  purchasedBirds,
  birdUpgrades,
  onClose,
  onUpdateStoreState,
  onExchangeCoinsForDiamond,
}) => {
  const [tab, setTab] = useState<StoreTab>(initialTab);
  const [tierFilter, setTierFilter] = useState<MapTier>('bronze');
  const [statusMsg, setStatusMsg] = useState<string | null>(null);
  const [statusError, setStatusError] = useState(false);
  const [confirmOpen, setConfirmOpen] = useState(false);
  const [isExchanging, setIsExchanging] = useState(false);

  if (!open) return null;

  const activeKey = selectedPremiumId ?? selectedBirdId;
  const upgradeLv = CoinProgression.birdUpgradeLevelFor(activeKey, birdUpgrades);
  const baseBird =
    BIRD_SKINS.find((b) => b.id === selectedBirdId) ?? BIRD_SKINS[0];
  const premBird =
    PREMIUM_BIRD_SKINS.find((p) => p.id === selectedPremiumId) ?? null;
  const activeProfile = resolveActiveBirdProfile(baseBird, premBird, upgradeLv);

  const canExchange = goldenCoins >= CoinProgression.coinExchangeCost;

  const showBanner = (msg: string, isErr = false) => {
    setStatusMsg(msg);
    setStatusError(isErr);
  };

  const handleExchangeButtonTap = () => {
    if (isExchanging) return;
    if (!canExchange) {
      const missing = CoinProgression.coinExchangeCost - goldenCoins;
      soundEngine.play('hit');
      showBanner(
        `You Need ${missing} More Gold Coins To Exchange For 1 Diamond. 100 Gold Coins = 1 Diamond.`,
        true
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
        showBanner('Exchanged 100 Gold Coins For 1 Diamond!', false);
      } else {
        showBanner(
          res.errorMessage ?? 'Need 100 Gold Coins To Exchange.',
          true
        );
      }
      return res;
    } finally {
      setIsExchanging(false);
    }
  };

  const handleBuyOrSelectMap = (mapId: string) => {
    const map = GAME_MAPS.find((m) => m.id === mapId);
    if (!map) return;
    const isUnlocked = CoinProgression.isMapUnlocked(map.id, unlockedMaps);
    if (isUnlocked) {
      soundEngine.play('swoosh');
      onUpdateStoreState({ selectedMapId: map.id });
      return;
    }
    if (diamonds < map.diamondPrice) {
      soundEngine.play('hit');
      showBanner(
        `Need ${map.diamondPrice - diamonds} More Diamonds For ${map.label}.`,
        true
      );
      return;
    }
    soundEngine.play('milestone');
    onUpdateStoreState({
      diamonds: diamonds - map.diamondPrice,
      unlockedMaps: [...unlockedMaps, map.id],
      selectedMapId: map.id,
    });
    showBanner(`Unlocked Stage #${map.stageNumber} ${map.label}!`, false);
  };

  const handleBuyOrSelectBird = (birdId: BirdSkinId) => {
    const bird = BIRD_SKINS.find((b) => b.id === birdId);
    if (!bird) return;
    const isUnlocked = CoinProgression.isBirdUnlocked(bird.id, purchasedBirds);
    if (isUnlocked) {
      soundEngine.play('flap');
      onUpdateStoreState({
        selectedBirdId: bird.id,
        selectedPremiumId: null,
      });
      return;
    }
    if (diamonds < bird.diamondPrice) {
      soundEngine.play('hit');
      showBanner(
        `Need ${bird.diamondPrice - diamonds} More Diamonds For ${bird.label}.`,
        true
      );
      return;
    }
    soundEngine.play('milestone');
    onUpdateStoreState({
      diamonds: diamonds - bird.diamondPrice,
      purchasedBirds: [...purchasedBirds, bird.id],
      selectedBirdId: bird.id,
      selectedPremiumId: null,
    });
    showBanner(`Unlocked ${bird.label}!`, false);
  };

  const handleBuyOrSelectPremium = (skinId: PremiumBirdSkinId) => {
    const skin = PREMIUM_BIRD_SKINS.find((s) => s.id === skinId);
    if (!skin) return;
    const isUnlocked = CoinProgression.isPremiumSkinUnlocked(
      skin.id,
      purchasedBirds
    );
    if (isUnlocked) {
      soundEngine.play('flap');
      onUpdateStoreState({ selectedPremiumId: skin.id });
      return;
    }
    if (diamonds < skin.diamondPrice) {
      soundEngine.play('hit');
      showBanner(
        `Need ${skin.diamondPrice - diamonds} More Diamonds For ${skin.label}.`,
        true
      );
      return;
    }
    soundEngine.play('milestone');
    onUpdateStoreState({
      diamonds: diamonds - skin.diamondPrice,
      purchasedBirds: [...purchasedBirds, skin.id],
      selectedPremiumId: skin.id,
    });
    showBanner(`Unlocked ${skin.label}!`, false);
  };

  const handleUpgradeActiveBird = () => {
    if (upgradeLv >= 5) return;
    const cost = CoinProgression.birdUpgradeCostDiamonds(upgradeLv);
    if (diamonds < cost) {
      soundEngine.play('hit');
      showBanner(`Need ${cost - diamonds} More Diamonds To Upgrade.`, true);
      return;
    }
    soundEngine.play('milestone');
    onUpdateStoreState({
      diamonds: diamonds - cost,
      birdUpgrades: { ...birdUpgrades, [activeKey]: upgradeLv + 1 },
    });
    showBanner(`Upgraded ${activeProfile.label} To LV ${upgradeLv + 1}!`, false);
  };

  const filteredMaps = GAME_MAPS.filter((m) => m.mapTier === tierFilter);
  const upgradeCost =
    upgradeLv < 5 ? CoinProgression.birdUpgradeCostDiamonds(upgradeLv) : 0;

  return (
    <div
      className="fixed inset-0 z-40 flex items-center justify-center bg-[#15325B]/55 p-3 sm:p-5 backdrop-blur-[2px]"
      onClick={onClose}
    >
      <div
        className="flex max-h-[92vh] w-full max-w-[760px] flex-col overflow-hidden rounded-[24px] border-2 border-white/80 bg-gradient-to-b from-[#F0F9FF] to-[#E0F2FE] shadow-2xl"
        onClick={(e) => e.stopPropagation()}
      >
        {/* Header */}
        <div className="flex flex-wrap items-center justify-between gap-2 border-b border-sky-200/80 bg-white/90 px-4 py-3">
          <div className="flex items-center gap-2.5">
            <button
              type="button"
              onClick={onClose}
              className="rounded-xl border border-slate-200 bg-slate-100 px-3 py-1.5 text-[12px] font-black text-[#15325B] transition hover:bg-slate-200"
            >
              ← Back
            </button>
            <h2 className="font-display text-[20px] font-black text-[#15325B]">
              Store
            </h2>
          </div>

          <div className="flex items-center gap-2">
            <div className="flex items-center gap-1.5 rounded-xl border border-amber-400 bg-amber-50 px-2.5 py-1 shadow-xs">
              <CoinIcon size={16} />
              <span className="text-[13px] font-black text-amber-900">
                {goldenCoins}
              </span>
            </div>
            <div className="flex items-center gap-1.5 rounded-xl border border-sky-500 bg-sky-50 px-2.5 py-1 shadow-xs">
              <DiamondIcon size={16} />
              <span className="text-[13px] font-black text-sky-900">
                {diamonds}
              </span>
            </div>
          </div>
        </div>

        {/* Coin To Diamond Exchange Bar */}
        <div className="mx-3 mt-2.5 flex flex-wrap items-center justify-between gap-2 rounded-2xl border border-sky-300/80 bg-white/95 px-3.5 py-2.5 shadow-xs">
          <div className="flex items-center gap-2.5">
            <div className="flex items-center gap-1 rounded-lg bg-amber-50 px-2 py-1 border border-amber-200">
              <CoinIcon size={15} />
              <span className="text-[11px] font-black text-amber-900">100</span>
            </div>
            <span className="text-[12px] font-black text-slate-400">→</span>
            <div className="flex items-center gap-1 rounded-lg bg-sky-50 px-2 py-1 border border-sky-200">
              <DiamondIcon size={15} />
              <span className="text-[11px] font-black text-sky-900">1</span>
            </div>
            <div>
              <p className="text-[12px] font-black text-[#15325B]">
                Exchange Gold Coins For Diamonds
              </p>
              <p className="text-[10.5px] font-bold text-sky-700">
                100 Gold Coins = 1 Diamond
              </p>
            </div>
          </div>

          <button
            type="button"
            disabled={isExchanging}
            onClick={handleExchangeButtonTap}
            className={`press-depth-3d flex items-center gap-1.5 rounded-xl border-b-[3px] px-3 py-1.5 text-[11.5px] font-black text-white shadow-xs transition ${
              canExchange
                ? 'border-sky-800 bg-sky-600 hover:bg-sky-500'
                : 'border-slate-500 bg-slate-400 hover:bg-slate-500'
            }`}
          >
            <CoinIcon size={13} />
            <span>100 → 1</span>
            <DiamondIcon size={13} />
          </button>
        </div>

        {statusMsg && (
          <div
            className={`mx-3 mt-2 rounded-xl border px-3 py-2 text-[11.5px] font-extrabold ${
              statusError
                ? 'border-rose-300 bg-rose-50 text-rose-800'
                : 'border-emerald-300 bg-emerald-50 text-emerald-800'
            }`}
          >
            {statusMsg}
          </div>
        )}

        {/* Tabs */}
        <div className="mx-3 mt-2.5 grid grid-cols-3 gap-2 rounded-2xl bg-sky-100/90 p-1">
          {(
            [
              ['maps', 'Sky Worlds (100)'],
              ['birds', 'Bird Flyers (10)'],
              ['premium', 'Elite Skins (4)'],
            ] as const
          ).map(([id, label]) => (
            <button
              key={id}
              type="button"
              onClick={() => {
                soundEngine.play('swoosh');
                setTab(id);
              }}
              className={`rounded-xl py-2 text-[11.5px] font-black transition ${
                tab === id
                  ? 'bg-white text-[#15325B] shadow-sm'
                  : 'text-sky-800 hover:bg-white/50'
              }`}
            >
              {label}
            </button>
          ))}
        </div>

        {/* Content */}
        <div className="custom-scroll flex-1 overflow-y-auto p-3">
          {tab === 'maps' && (
            <div className="space-y-3">
              <div className="flex flex-wrap gap-1.5">
                {MAP_TIER_VALUES.map((tier) => {
                  const meta = MAP_TIER_META[tier];
                  const active = tierFilter === tier;
                  return (
                    <button
                      key={tier}
                      type="button"
                      onClick={() => setTierFilter(tier)}
                      className={`rounded-xl border px-2.5 py-1 text-[11px] font-black transition ${
                        active
                          ? 'border-sky-600 bg-sky-600 text-white'
                          : 'border-slate-200 bg-white text-slate-600 hover:bg-slate-50'
                      }`}
                    >
                      {meta.label}
                    </button>
                  );
                })}
              </div>

              <div className="grid grid-cols-1 gap-2.5 sm:grid-cols-2">
                {filteredMaps.map((map) => {
                  const unlocked = CoinProgression.isMapUnlocked(
                    map.id,
                    unlockedMaps
                  );
                  const selected = map.id === selectedMapId;
                  return (
                    <div
                      key={map.id}
                      className={`flex flex-col justify-between rounded-2xl border-2 bg-white p-3 shadow-xs transition ${
                        selected
                          ? 'border-sky-500 ring-2 ring-sky-200'
                          : 'border-slate-200/80'
                      }`}
                    >
                      <div>
                        <div className="flex items-start justify-between gap-2">
                          <div className="flex items-center gap-2">
                            <span
                              style={{
                                background: `linear-gradient(135deg, ${map.swatchPrimary}, ${map.swatchSecondary})`,
                              }}
                              className="h-8 w-8 shrink-0 rounded-lg border border-slate-900/15 shadow-inner"
                            />
                            <div>
                              <p className="text-[13px] font-black text-[#15325B]">
                                #{map.stageNumber} {map.label}
                              </p>
                              <p className="text-[10px] font-extrabold text-sky-700">
                                {map.biomeName} · {map.traitLabel}
                              </p>
                            </div>
                          </div>
                          {selected && (
                            <span className="rounded-md bg-sky-100 px-2 py-0.5 text-[10px] font-black text-sky-800">
                              Selected
                            </span>
                          )}
                        </div>
                        <p className="mt-1.5 text-[11px] font-semibold text-slate-600">
                          {map.description}
                        </p>
                      </div>

                      <div className="mt-2.5 flex items-center justify-between">
                        <span className="text-[10px] font-bold text-slate-500">
                          Speed {map.speedScale.toFixed(2)}x · Gravity{' '}
                          {map.gravityScale.toFixed(2)}x
                        </span>
                        <button
                          type="button"
                          onClick={() => handleBuyOrSelectMap(map.id)}
                          className={`press-depth-3d flex items-center gap-1 rounded-xl px-3 py-1.5 text-[11px] font-black text-white ${
                            selected
                              ? 'bg-emerald-600'
                              : unlocked
                                ? 'bg-sky-600 hover:bg-sky-500'
                                : 'bg-amber-600 hover:bg-amber-500'
                          }`}
                        >
                          {selected ? (
                            'Selected'
                          ) : unlocked ? (
                            'Select'
                          ) : (
                            <>
                              <span>{map.diamondPrice}</span>
                              <DiamondIcon size={12} />
                            </>
                          )}
                        </button>
                      </div>
                    </div>
                  );
                })}
              </div>
            </div>
          )}

          {tab !== 'maps' && (
            <div className="space-y-3">
              {/* Interactive 3D Preview & Upgrade Card */}
              <div className="flex flex-col items-center justify-between gap-3 rounded-2xl border border-sky-200 bg-white p-3 sm:flex-row">
                <div className="flex items-center gap-3">
                  <div className="rounded-2xl border border-sky-100 bg-gradient-to-b from-sky-50 to-white p-1">
                    <BirdPreview
                      profile={activeProfile}
                      width={130}
                      height={92}
                    />
                  </div>
                  <div>
                    <p className="text-[10px] font-black text-sky-700">
                      Drag To Rotate 3D · LV {upgradeLv}/5
                    </p>
                    <h3 className="text-[16px] font-black text-[#15325B]">
                      {activeProfile.label}
                    </h3>
                    <p className="text-[11px] font-bold text-slate-600">
                      {activeProfile.capabilitySummary}
                    </p>
                  </div>
                </div>

                <button
                  type="button"
                  disabled={upgradeLv >= 5}
                  onClick={handleUpgradeActiveBird}
                  className={`press-depth-3d flex shrink-0 items-center gap-1.5 rounded-xl border-b-[3px] px-3.5 py-2 text-[11.5px] font-black text-white ${
                    upgradeLv >= 5
                      ? 'border-emerald-800 bg-emerald-600'
                      : 'border-sky-800 bg-sky-600 hover:bg-sky-500'
                  }`}
                >
                  {upgradeLv >= 5 ? (
                    'Max LV 5'
                  ) : (
                    <>
                      <span>Up LV {upgradeLv + 1} · {upgradeCost}</span>
                      <DiamondIcon size={13} />
                    </>
                  )}
                </button>
              </div>

              {tab === 'birds' && (
                <div className="grid grid-cols-1 gap-2.5 sm:grid-cols-2">
                  {BIRD_SKINS.map((bird) => {
                    const unlocked = CoinProgression.isBirdUnlocked(
                      bird.id,
                      purchasedBirds
                    );
                    const selected =
                      bird.id === selectedBirdId && selectedPremiumId === null;
                    const rarityMeta = BIRD_RARITY_META[bird.rarity];
                    return (
                      <div
                        key={bird.id}
                        className={`flex flex-col justify-between rounded-2xl border-2 bg-white p-3 ${
                          selected
                            ? 'border-sky-500 ring-2 ring-sky-200'
                            : 'border-slate-200/80'
                        }`}
                      >
                        <div>
                          <div className="flex items-center justify-between gap-2">
                            <div>
                              <span
                                style={{
                                  color: rarityMeta.color,
                                  backgroundColor: rarityMeta.bgColor,
                                  borderColor: rarityMeta.borderColor,
                                }}
                                className="inline-block rounded-md border px-1.5 py-0.5 text-[9.5px] font-black"
                              >
                                {rarityMeta.label}
                              </span>
                              <p className="mt-1 text-[13.5px] font-black text-[#15325B]">
                                {bird.label}
                              </p>
                              <p className="text-[10.5px] font-bold text-sky-700">
                                {bird.role}
                              </p>
                            </div>
                            <span
                              style={{ backgroundColor: bird.primaryMid }}
                              className="h-8 w-8 rounded-full border-2 border-[#141820]"
                            />
                          </div>
                          <p className="mt-1.5 text-[11px] font-semibold text-slate-600">
                            {bird.capabilitySummary}
                          </p>
                        </div>

                        <div className="mt-2.5 flex items-center justify-between">
                          <span className="text-[10px] font-bold text-slate-500">
                            Home: {bird.homeBiomeName}
                          </span>
                          <button
                            type="button"
                            onClick={() => handleBuyOrSelectBird(bird.id)}
                            className={`press-depth-3d flex items-center gap-1 rounded-xl px-3 py-1.5 text-[11px] font-black text-white ${
                              selected
                                ? 'bg-emerald-600'
                                : unlocked
                                  ? 'bg-sky-600 hover:bg-sky-500'
                                  : 'bg-amber-600 hover:bg-amber-500'
                            }`}
                          >
                            {selected ? (
                              'Selected'
                            ) : unlocked ? (
                              'Select'
                            ) : (
                              <>
                                <span>{bird.diamondPrice}</span>
                                <DiamondIcon size={12} />
                              </>
                            )}
                          </button>
                        </div>
                      </div>
                    );
                  })}
                </div>
              )}

              {tab === 'premium' && (
                <div className="grid grid-cols-1 gap-2.5 sm:grid-cols-2">
                  {PREMIUM_BIRD_SKINS.map((skin) => {
                    const unlocked = CoinProgression.isPremiumSkinUnlocked(
                      skin.id,
                      purchasedBirds
                    );
                    const selected = skin.id === selectedPremiumId;
                    const rarityMeta = BIRD_RARITY_META[skin.rarity];
                    return (
                      <div
                        key={skin.id}
                        className={`flex flex-col justify-between rounded-2xl border-2 bg-white p-3 ${
                          selected
                            ? 'border-sky-500 ring-2 ring-sky-200'
                            : 'border-slate-200/80'
                        }`}
                      >
                        <div>
                          <div className="flex items-center justify-between">
                            <div>
                              <span
                                style={{
                                  color: rarityMeta.color,
                                  backgroundColor: rarityMeta.bgColor,
                                  borderColor: rarityMeta.borderColor,
                                }}
                                className="inline-block rounded-md border px-1.5 py-0.5 text-[9.5px] font-black"
                              >
                                {rarityMeta.label}
                              </span>
                              <p className="mt-1 text-[13.5px] font-black text-[#15325B]">
                                {skin.label}
                              </p>
                              <p className="text-[10.5px] font-bold text-amber-700">
                                {skin.role}
                              </p>
                            </div>
                            <span
                              style={{ backgroundColor: skin.primaryMid }}
                              className="h-8 w-8 rounded-full border-2 border-[#141820]"
                            />
                          </div>
                          <p className="mt-1.5 text-[11px] font-semibold text-slate-600">
                            {skin.capabilitySummary}
                          </p>
                          <div className="mt-1.5 flex flex-wrap gap-1">
                            {skin.modifierBadges.map((b) => (
                              <span
                                key={b}
                                className="rounded-md bg-sky-50 px-1.5 py-0.5 text-[9.5px] font-black text-sky-800"
                              >
                                {b}
                              </span>
                            ))}
                          </div>
                        </div>

                        <div className="mt-3 flex justify-end">
                          <button
                            type="button"
                            onClick={() => handleBuyOrSelectPremium(skin.id)}
                            className={`press-depth-3d flex items-center gap-1 rounded-xl px-3 py-1.5 text-[11px] font-black text-white ${
                              selected
                                ? 'bg-emerald-600'
                                : unlocked
                                  ? 'bg-sky-600 hover:bg-sky-500'
                                  : 'bg-amber-600 hover:bg-amber-500'
                            }`}
                          >
                            {selected ? (
                              'Selected'
                            ) : unlocked ? (
                              'Select'
                            ) : (
                              <>
                                <span>{skin.diamondPrice}</span>
                                <DiamondIcon size={12} />
                              </>
                            )}
                          </button>
                        </div>
                      </div>
                    );
                  })}
                </div>
              )}
            </div>
          )}
        </div>
      </div>

      <ExchangeConfirmModal
        open={confirmOpen}
        goldenCoins={goldenCoins}
        diamonds={diamonds}
        isBusy={isExchanging}
        onCancel={() => setConfirmOpen(false)}
        onConfirm={handleConfirmExchange}
      />
    </div>
  );
};
