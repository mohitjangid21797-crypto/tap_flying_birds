import React from 'react';
import { RANK_CATEGORY_META, type RankBadge } from '../config';

export const CoinIcon: React.FC<{ size?: number; className?: string }> = ({
  size = 18,
  className = '',
}) => (
  <svg
    width={size}
    height={size}
    viewBox="0 0 24 24"
    fill="none"
    className={`inline-block shrink-0 ${className}`}
    aria-hidden="true"
  >
    <defs>
      <radialGradient id="coinGrad" cx="35%" cy="30%" r="70%">
        <stop offset="0%" stopColor="#FEF08A" />
        <stop offset="65%" stopColor="#F59E0B" />
        <stop offset="100%" stopColor="#B45309" />
      </radialGradient>
    </defs>
    <circle
      cx="12"
      cy="12"
      r="10"
      fill="url(#coinGrad)"
      stroke="#78350F"
      strokeWidth="1.8"
    />
    <circle
      cx="12"
      cy="12"
      r="6.3"
      fill="none"
      stroke="#FEF3C7"
      strokeWidth="1.4"
    />
    <rect x="11" y="8" width="2" height="8" rx="1" fill="#FEF3C7" />
  </svg>
);

export const DiamondIcon: React.FC<{ size?: number; className?: string }> = ({
  size = 18,
  className = '',
}) => (
  <svg
    width={size}
    height={size}
    viewBox="0 0 24 24"
    fill="none"
    className={`inline-block shrink-0 ${className}`}
    aria-hidden="true"
  >
    <defs>
      <linearGradient id="diamondGrad" x1="0%" y1="0%" x2="100%" y2="100%">
        <stop offset="0%" stopColor="#E0F2FE" />
        <stop offset="45%" stopColor="#38BDF8" />
        <stop offset="100%" stopColor="#0369A1" />
      </linearGradient>
    </defs>
    <polygon
      points="12,2 22,9 12,22 2,9"
      fill="url(#diamondGrad)"
      stroke="#0C4A6E"
      strokeWidth="1.8"
      strokeLinejoin="round"
    />
    <polyline
      points="2,9 22,9"
      stroke="#FFFFFF"
      strokeOpacity="0.85"
      strokeWidth="1.3"
    />
    <polyline
      points="7.5,9 12,2 16.5,9 12,22 7.5,9"
      fill="none"
      stroke="#FFFFFF"
      strokeOpacity="0.7"
      strokeWidth="1.2"
      strokeLinejoin="round"
    />
  </svg>
);

export const HeartIcon: React.FC<{
  size?: number;
  filled?: boolean;
  className?: string;
}> = ({ size = 16, filled = true, className = '' }) => (
  <svg
    width={size}
    height={size}
    viewBox="0 0 24 24"
    fill="none"
    className={`inline-block shrink-0 ${className}`}
    aria-hidden="true"
  >
    <path
      d="M12 21.35l-1.45-1.32C5.4 15.36 2 12.28 2 8.5 2 5.42 4.42 3 7.5 3c1.74 0 3.41.81 4.5 2.09C13.09 3.81 14.76 3 16.5 3 19.58 3 22 5.42 22 8.5c0 3.78-3.4 6.86-8.55 11.54L12 21.35z"
      fill={filled ? '#F43F5E' : '#E2E8F0'}
      stroke={filled ? '#9F1239' : '#94A3B8'}
      strokeWidth="1.8"
    />
  </svg>
);

export const RankBadgeIcon: React.FC<{
  badge: RankBadge;
  size?: number;
  locked?: boolean;
}> = ({ badge, size = 30, locked = false }) => {
  const meta = RANK_CATEGORY_META[badge.category];
  return (
    <div
      style={{
        width: size,
        height: size,
        background: locked
          ? 'linear-gradient(145deg, #E2E8F0, #CBD5E1)'
          : `radial-gradient(circle at 30% 30%, ${meta.highlightColor}, ${meta.primaryColor} 65%, ${meta.darkColor})`,
        borderColor: locked ? '#94A3B8' : meta.darkColor,
      }}
      className="relative flex shrink-0 items-center justify-center rounded-full border-2 shadow-sm"
    >
      <span
        style={{
          fontSize: Math.max(8, Math.round(size * 0.27)),
          color: locked ? '#475569' : '#FFFFFF',
          textShadow: locked ? 'none' : '0 1px 2px rgba(0,0,0,0.55)',
        }}
        className="font-black tracking-tight"
      >
        {badge.shortLabel}
      </span>
    </div>
  );
};
