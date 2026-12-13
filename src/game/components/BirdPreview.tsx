import React, { useEffect, useRef, useState } from 'react';
import type { ActiveBirdProfile } from '../config';
import { drawBirdSprite } from '../renderer';

interface BirdPreviewProps {
  profile: ActiveBirdProfile;
  width?: number;
  height?: number;
  interactive?: boolean;
}

export const BirdPreview: React.FC<BirdPreviewProps> = ({
  profile,
  width = 160,
  height = 110,
  interactive = true,
}) => {
  const canvasRef = useRef<HTMLCanvasElement | null>(null);
  const [tilt, setTilt] = useState(0);
  const draggingRef = useRef(false);
  const lastXRef = useRef(0);

  useEffect(() => {
    const canvas = canvasRef.current;
    if (!canvas) return;
    let raf = 0;
    const start = performance.now();

    const frame = (now: number) => {
      const t = (now - start) / 1000;
      const dpr = window.devicePixelRatio || 1;
      canvas.width = width * dpr;
      canvas.height = height * dpr;
      const ctx = canvas.getContext('2d');
      if (ctx) {
        ctx.setTransform(dpr, 0, 0, dpr, 0, 0);
        ctx.clearRect(0, 0, width, height);

        const glow = ctx.createRadialGradient(
          width / 2,
          height / 2,
          6,
          width / 2,
          height / 2,
          Math.min(width, height) * 0.55
        );
        glow.addColorStop(0, `${profile.accentGlow}40`);
        glow.addColorStop(1, `${profile.accentGlow}00`);
        ctx.fillStyle = glow;
        ctx.fillRect(0, 0, width, height);

        const bob = Math.sin(t * 3.2) * 3.5;
        drawBirdSprite(ctx, {
          x: width * 0.5,
          y: height * 0.54 + bob,
          angle: tilt * 0.35 + Math.sin(t * 2.1) * 0.06,
          wingPhase: t * 11,
          flapSquash: Math.max(0, Math.sin(t * 5) * 0.25),
          hatBounce: Math.max(0, Math.sin(t * 3.2) * 0.25),
          profile,
          invulnTimer: 0,
          elapsedTime: t,
          scale: Math.min(width, height) / 86,
        });
      }
      raf = requestAnimationFrame(frame);
    };

    raf = requestAnimationFrame(frame);
    return () => cancelAnimationFrame(raf);
  }, [profile, width, height, tilt]);

  return (
    <canvas
      ref={canvasRef}
      style={{ width, height, touchAction: 'none' }}
      className={interactive ? 'cursor-grab active:cursor-grabbing' : ''}
      onPointerDown={(e) => {
        if (!interactive) return;
        draggingRef.current = true;
        lastXRef.current = e.clientX;
        (e.currentTarget as HTMLCanvasElement).setPointerCapture(e.pointerId);
      }}
      onPointerMove={(e) => {
        if (!interactive || !draggingRef.current) return;
        const dx = e.clientX - lastXRef.current;
        lastXRef.current = e.clientX;
        setTilt((prev) => Math.max(-1, Math.min(1, prev + dx * 0.015)));
      }}
      onPointerUp={() => {
        draggingRef.current = false;
      }}
      onPointerCancel={() => {
        draggingRef.current = false;
      }}
    />
  );
};
