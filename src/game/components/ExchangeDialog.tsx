import React, { useState } from 'react';
import { CoinProgression } from '../progression';
import type { CoinExchangeResult } from '../types';
import { CoinIcon, DiamondIcon } from './Icons';

interface ExchangeConfirmModalProps {
  open: boolean;
  goldenCoins: number;
  diamonds: number;
  isBusy: boolean;
  onCancel: () => void;
  onConfirm: () => Promise<CoinExchangeResult>;
}

export const ExchangeConfirmModal: React.FC<ExchangeConfirmModalProps> = ({
  open,
  goldenCoins,
  diamonds,
  isBusy,
  onCancel,
  onConfirm,
}) => {
  const [submitting, setSubmitting] = useState(false);

  if (!open) return null;

  const busy = isBusy || submitting;
  const afterCoins = Math.max(
    0,
    goldenCoins - CoinProgression.coinExchangeCost
  );
  const afterDiamonds = diamonds + CoinProgression.coinExchangeRewardDiamonds;

  const handleConfirmClick = async () => {
    if (busy) return;
    setSubmitting(true);
    try {
      await onConfirm();
    } finally {
      setSubmitting(false);
    }
  };

  return (
    <div
      className="fixed inset-0 z-50 flex items-center justify-center bg-[#15325B]/55 p-4 backdrop-blur-[2px]"
      onClick={() => {
        if (!busy) onCancel();
      }}
    >
      <div
        className="w-full max-w-[360px] rounded-[22px] border-[1.6px] border-[#0284C7]/45 bg-white p-5 shadow-2xl"
        onClick={(e) => e.stopPropagation()}
      >
        <div className="flex items-center gap-2">
          <CoinIcon size={22} />
          <h3 className="font-display text-[18px] font-black text-[#15325B]">
            Confirm Coin Exchange
          </h3>
        </div>
        <p className="mt-1.5 text-[12px] font-bold text-slate-600">
          Exchange Rate: 100 Gold Coins = 1 Diamond
        </p>

        <div className="mt-3.5 space-y-2">
          <div className="flex items-center justify-between rounded-xl border border-amber-400/50 bg-amber-50 px-3 py-2.5">
            <span className="text-[12.5px] font-extrabold text-amber-950">
              Cost
            </span>
            <span className="flex items-center gap-1.5 text-[13px] font-black text-amber-800">
              <CoinIcon size={15} />
              100 Gold Coins
            </span>
          </div>
          <div className="flex items-center justify-between rounded-xl border border-sky-400/50 bg-sky-50 px-3 py-2.5">
            <span className="text-[12.5px] font-extrabold text-sky-800">
              Reward
            </span>
            <span className="flex items-center gap-1.5 text-[13px] font-black text-sky-950">
              <DiamondIcon size={15} />1 Diamond
            </span>
          </div>
        </div>

        <p className="mt-3 text-[11px] font-bold text-slate-500">
          After Exchange: {afterCoins} Gold Coins · {afterDiamonds} Diamonds
        </p>

        <div className="mt-4 flex items-center justify-end gap-2">
          <button
            type="button"
            disabled={busy}
            onClick={onCancel}
            className="rounded-xl border border-slate-200 bg-slate-100 px-3.5 py-2 text-[12px] font-extrabold text-slate-600 transition hover:bg-slate-200 disabled:opacity-50"
          >
            Cancel
          </button>
          <button
            type="button"
            disabled={busy}
            onClick={handleConfirmClick}
            className="press-depth-3d rounded-xl border-b-[3px] border-sky-800 bg-sky-600 px-4 py-2 text-[12.5px] font-black text-white shadow-sm transition hover:bg-sky-500 disabled:opacity-50"
          >
            {busy ? 'Exchanging...' : 'Confirm Exchange'}
          </button>
        </div>
      </div>
    </div>
  );
};
