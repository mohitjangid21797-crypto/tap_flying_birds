import {
  GameColors,
  GamePhysics,
  withAlpha,
  type ActiveBirdProfile,
  type GameMap,
  type GraphicsQuality,
} from './config';
import {
  computeCurrentGapHeight,
  computePipeGapCenter,
  getBottomPipeTop,
  getTopPipeBottom,
} from './progression';
import type {
  CoinPickup,
  DiamondPickup,
  FlapParticle,
  FloatingFeedback,
  PipePair,
  SkyCloud,
} from './types';

export interface SceneRenderState {
  width: number;
  height: number;
  elapsedTime: number;
  worldScroll: number;
  birdX: number;
  birdY: number;
  birdAngle: number;
  wingPhase: number;
  flapSquash: number;
  hatBounce: number;
  birdProfile: ActiveBirdProfile;
  pipes: PipePair[];
  coins: CoinPickup[];
  diamonds: DiamondPickup[];
  clouds: SkyCloud[];
  particles: FlapParticle[];
  feedbacks: FloatingFeedback[];
  flashAlpha: number;
  shakeX: number;
  shakeY: number;
  gameMap: GameMap;
  graphicsQuality: GraphicsQuality;
  invulnTimer: number;
}

function drawRoundedRect(
  ctx: CanvasRenderingContext2D,
  x: number,
  y: number,
  w: number,
  h: number,
  r: number
): void {
  const rad = Math.max(0, Math.min(r, w / 2, h / 2));
  ctx.beginPath();
  ctx.moveTo(x + rad, y);
  ctx.lineTo(x + w - rad, y);
  ctx.quadraticCurveTo(x + w, y, x + w, y + rad);
  ctx.lineTo(x + w, y + h - rad);
  ctx.quadraticCurveTo(x + w, y + h, x + w - rad, y + h);
  ctx.lineTo(x + rad, y + h);
  ctx.quadraticCurveTo(x, y + h, x, y + h - rad);
  ctx.lineTo(x, y + rad);
  ctx.quadraticCurveTo(x, y, x + rad, y);
  ctx.closePath();
}

export function renderFlappyScene(
  ctx: CanvasRenderingContext2D,
  s: SceneRenderState
): void {
  const { width: w, height: h, gameMap: map, elapsedTime } = s;
  const groundTop = h - GamePhysics.groundHeight;

  ctx.save();
  ctx.translate(s.shakeX, s.shakeY);

  // 1. Sky Gradient
  const skyGrad = ctx.createLinearGradient(0, 0, 0, groundTop);
  const skyCols = map.skyBaseColors;
  skyCols.forEach((col, i) => {
    skyGrad.addColorStop(i / Math.max(1, skyCols.length - 1), col);
  });
  ctx.fillStyle = skyGrad;
  ctx.fillRect(-16, -16, w + 32, groundTop + 20);

  // 2. Stars / Aurora / Rainbow / Ringed Planet
  if (map.baseStarIntensity > 0.15) {
    const count = s.graphicsQuality === 'low' ? 18 : 42;
    for (let i = 0; i < count; i++) {
      const sx = (((i * 193 + map.index * 53) % 997) / 997) * w;
      const sy = (((i * 107 + map.index * 29) % 499) / 499) * groundTop * 0.62;
      const twinkle = 0.45 + 0.55 * Math.sin(elapsedTime * 2.1 + i * 1.7);
      const alpha = map.baseStarIntensity * twinkle;
      ctx.fillStyle = withAlpha('#FFFFFF', alpha);
      ctx.beginPath();
      ctx.arc(sx, sy, (i % 3) * 0.7 + 1.0, 0, Math.PI * 2);
      ctx.fill();
    }
  }

  if (map.hasAurora && s.graphicsQuality !== 'low') {
    const aurGrad = ctx.createLinearGradient(0, 20, w, groundTop * 0.45);
    aurGrad.addColorStop(0, withAlpha('#2DD4BF', 0.06));
    aurGrad.addColorStop(0.5, withAlpha('#38BDF8', 0.18));
    aurGrad.addColorStop(1, withAlpha('#A855F7', 0.08));
    ctx.fillStyle = aurGrad;
    ctx.beginPath();
    ctx.moveTo(0, groundTop * 0.28);
    for (let x = 0; x <= w; x += 40) {
      const y =
        groundTop * 0.22 +
        Math.sin(x * 0.008 + elapsedTime * 0.7) * 24 +
        Math.cos(x * 0.015 - elapsedTime * 0.4) * 14;
      ctx.lineTo(x, y);
    }
    ctx.lineTo(w, groundTop * 0.46);
    ctx.lineTo(0, groundTop * 0.46);
    ctx.closePath();
    ctx.fill();
  }

  if (map.hasRainbow && s.graphicsQuality !== 'low') {
    const rx = w * 0.72;
    const ry = groundTop * 0.85;
    const baseR = Math.min(w, groundTop) * 0.55;
    const rainbowCols = [
      '#EF4444',
      '#F97316',
      '#FACC15',
      '#22C55E',
      '#38BDF8',
      '#8B5CF6',
    ];
    rainbowCols.forEach((c, idx) => {
      ctx.strokeStyle = withAlpha(c, 0.16);
      ctx.lineWidth = 7;
      ctx.beginPath();
      ctx.arc(rx, ry, baseR - idx * 7, Math.PI * 1.05, Math.PI * 1.95);
      ctx.stroke();
    });
  }

  // 3. Sun / Moon Celestial Sphere
  const celX = w * map.celestialX;
  const celY = groundTop * map.celestialY;
  const celR = 32 * map.celestialScale;
  const isNightTheme =
    map.celestialTheme === 'auroraNight' ||
    map.celestialTheme === 'cosmicNebula' ||
    map.celestialTheme === 'neonGridMoon';

  const glowGrad = ctx.createRadialGradient(celX, celY, celR * 0.4, celX, celY, celR * 2.5);
  glowGrad.addColorStop(0, withAlpha(isNightTheme ? '#E0E7FF' : '#FEF08A', 0.52));
  glowGrad.addColorStop(1, withAlpha(isNightTheme ? '#818CF8' : '#FDE047', 0));
  ctx.fillStyle = glowGrad;
  ctx.beginPath();
  ctx.arc(celX, celY, celR * 2.5, 0, Math.PI * 2);
  ctx.fill();

  const orbGrad = ctx.createRadialGradient(
    celX - celR * 0.28,
    celY - celR * 0.28,
    celR * 0.1,
    celX,
    celY,
    celR
  );
  if (isNightTheme) {
    orbGrad.addColorStop(0, '#FFFFFF');
    orbGrad.addColorStop(0.75, '#E2E8F0');
    orbGrad.addColorStop(1, '#94A3B8');
  } else {
    orbGrad.addColorStop(0, '#FFFBEB');
    orbGrad.addColorStop(0.7, '#FEF08A');
    orbGrad.addColorStop(1, '#FBBF24');
  }
  ctx.fillStyle = orbGrad;
  ctx.beginPath();
  ctx.arc(celX, celY, celR, 0, Math.PI * 2);
  ctx.fill();

  if (map.hasRingedPlanet) {
    const px = w * 0.82;
    const py = groundTop * 0.22;
    ctx.save();
    ctx.translate(px, py);
    ctx.rotate(-0.28);
    ctx.strokeStyle = withAlpha('#FDE68A', 0.45);
    ctx.lineWidth = 5;
    ctx.beginPath();
    ctx.ellipse(0, 0, 34, 9, 0, 0, Math.PI * 2);
    ctx.stroke();
    ctx.fillStyle = withAlpha('#C084FC', 0.72);
    ctx.beginPath();
    ctx.arc(0, 0, 15, 0, Math.PI * 2);
    ctx.fill();
    ctx.restore();
  }

  // 4. Parallax Rolling Clouds
  for (const cloud of s.clouds) {
    ctx.save();
    ctx.translate(cloud.x, cloud.y);
    ctx.scale(cloud.scale, cloud.scale);
    ctx.fillStyle = withAlpha(map.cloudHalo, 0.7);
    ctx.beginPath();
    ctx.arc(-20, 6, 18, 0, Math.PI * 2);
    ctx.arc(4, -2, 24, 0, Math.PI * 2);
    ctx.arc(28, 6, 17, 0, Math.PI * 2);
    ctx.fill();

    ctx.fillStyle = map.cloudFill;
    ctx.beginPath();
    ctx.arc(-20, 2, 16, 0, Math.PI * 2);
    ctx.arc(4, -5, 22, 0, Math.PI * 2);
    ctx.arc(28, 3, 15, 0, Math.PI * 2);
    ctx.fill();
    ctx.restore();
  }

  // 5. Parallax Hills / Terrain
  const drawHills = (color: string, scrollFactor: number, baseH: number, freq: number) => {
    const offset = (s.worldScroll * scrollFactor) % 240;
    ctx.fillStyle = color;
    ctx.beginPath();
    ctx.moveTo(0, groundTop);
    for (let x = -240; x <= w + 240; x += 24) {
      const worldX = x + offset;
      const hillY =
        groundTop -
        baseH -
        Math.sin(worldX * freq) * (baseH * 0.36) -
        Math.cos(worldX * freq * 0.52) * (baseH * 0.22);
      ctx.lineTo(x, hillY);
    }
    ctx.lineTo(w + 240, groundTop);
    ctx.closePath();
    ctx.fill();
  };
  drawHills(map.hillBack, 0.14, 92, 0.011);
  drawHills(map.hillFront, 0.28, 54, 0.017);

  // 6. Pipes / 3D Sky Pillars
  for (const pipe of s.pipes) {
    const gapY = computePipeGapCenter(
      pipe.baseGapCenterY,
      pipe.hoverAmplitude,
      pipe.hoverSpeed,
      pipe.phase,
      elapsedTime
    );
    const gapH = computeCurrentGapHeight(
      pipe.gapHeight,
      pipe.gapPulseAmplitude,
      pipe.gapPulseSpeed,
      pipe.phase,
      elapsedTime
    );
    const topBottom = getTopPipeBottom(gapY, gapH);
    const bottomTop = getBottomPipeTop(gapY, gapH);
    const pw = GamePhysics.pipeWidth;
    const capOver = GamePhysics.pipeCapOverhang;
    const capH = GamePhysics.pipeCapHeight;

    if (pipe.kind === 'skyDrone') {
      const dx = pipe.x + pw / 2;
      const dy = gapY;
      ctx.save();
      ctx.translate(dx, dy);
      const hullGrad = ctx.createRadialGradient(-8, -8, 4, 0, 0, 28);
      hullGrad.addColorStop(0, GameColors.droneHullLight);
      hullGrad.addColorStop(0.55, GameColors.droneHullMid);
      hullGrad.addColorStop(1, GameColors.droneHullDark);
      ctx.fillStyle = hullGrad;
      ctx.strokeStyle = '#0F172A';
      ctx.lineWidth = 2.6;
      ctx.beginPath();
      ctx.arc(0, 0, 26, 0, Math.PI * 2);
      ctx.fill();
      ctx.stroke();

      // Core glow
      const pulse = 0.65 + 0.35 * Math.sin(elapsedTime * 7 + pipe.phase);
      ctx.fillStyle = withAlpha(GameColors.droneCoreGlow, pulse);
      ctx.beginPath();
      ctx.arc(0, 0, 10, 0, Math.PI * 2);
      ctx.fill();

      // Top/bottom thruster fins
      ctx.fillStyle = '#38BDF8';
      drawRoundedRect(ctx, -22, -32, 44, 7, 3);
      ctx.fill();
      ctx.restore();
      continue;
    }

    const gradStops = map.primaryPillarGradient;
    const pipeFill = ctx.createLinearGradient(pipe.x, 0, pipe.x + pw, 0);
    gradStops.forEach((c, idx) => {
      pipeFill.addColorStop(idx / Math.max(1, gradStops.length - 1), c);
    });

    const drawShaft = (x: number, y: number, rectW: number, rectH: number) => {
      if (rectH <= 0) return;
      ctx.fillStyle = pipeFill;
      ctx.fillRect(x, y, rectW, rectH);
      ctx.fillStyle = map.primaryPillarSideShadow;
      ctx.fillRect(x + rectW - 8, y, 8, rectH);
      ctx.strokeStyle = map.primaryPillarBorder;
      ctx.lineWidth = 2.4;
      ctx.strokeRect(x, y, rectW, rectH);
    };

    const drawCap = (x: number, y: number, rectW: number, rectH: number) => {
      const capGrad = ctx.createLinearGradient(x, 0, x + rectW, 0);
      gradStops.forEach((c, idx) => {
        capGrad.addColorStop(idx / Math.max(1, gradStops.length - 1), c);
      });
      drawRoundedRect(ctx, x, y, rectW, rectH, 5);
      ctx.fillStyle = capGrad;
      ctx.fill();
      ctx.fillStyle = withAlpha(map.primaryPillarRim, 0.45);
      ctx.fillRect(x + 6, y + 3, 10, rectH - 6);
      ctx.strokeStyle = map.primaryPillarBorder;
      ctx.lineWidth = 2.4;
      ctx.stroke();
    };

    if (topBottom > 0) {
      drawShaft(pipe.x, -4, pw, Math.max(0, topBottom - capH + 4));
      drawCap(pipe.x - capOver, topBottom - capH, pw + capOver * 2, capH);
    }
    if (bottomTop < groundTop) {
      drawShaft(
        pipe.x,
        bottomTop + capH,
        pw,
        Math.max(0, groundTop - (bottomTop + capH))
      );
      drawCap(pipe.x - capOver, bottomTop, pw + capOver * 2, capH);
    }

    if (pipe.kind === 'teslaCoil') {
      ctx.strokeStyle = withAlpha(GameColors.teslaArc, 0.75);
      ctx.lineWidth = 2;
      ctx.beginPath();
      ctx.moveTo(pipe.x + pw / 2, topBottom);
      const segs = 5;
      for (let k = 1; k < segs; k++) {
        const ty = topBottom + ((bottomTop - topBottom) * k) / segs;
        const tx =
          pipe.x + pw / 2 + Math.sin(elapsedTime * 18 + k * 2.1 + pipe.phase) * 7;
        ctx.lineTo(tx, ty);
      }
      ctx.lineTo(pipe.x + pw / 2, bottomTop);
      ctx.stroke();
    }
  }

  // 7. Spinning Golden Coins
  for (const coin of s.coins) {
    if (coin.collected) continue;
    const cy = coin.baseY + Math.sin(elapsedTime * coin.bobSpeed + coin.phase) * coin.bobAmplitude;
    const spinX = Math.max(0.32, Math.abs(Math.cos(elapsedTime * 4.2 + coin.phase)));

    ctx.save();
    ctx.translate(coin.x, cy);
    ctx.scale(spinX, 1);

    const glow = ctx.createRadialGradient(0, 0, 4, 0, 0, 22);
    glow.addColorStop(0, withAlpha('#FDE047', 0.45));
    glow.addColorStop(1, withAlpha('#F59E0B', 0));
    ctx.fillStyle = glow;
    ctx.beginPath();
    ctx.arc(0, 0, 22, 0, Math.PI * 2);
    ctx.fill();

    const coinGrad = ctx.createRadialGradient(-4, -5, 2, 0, 0, 14);
    coinGrad.addColorStop(0, '#FEF08A');
    coinGrad.addColorStop(0.65, '#F59E0B');
    coinGrad.addColorStop(1, '#B45309');
    ctx.fillStyle = coinGrad;
    ctx.strokeStyle = '#78350F';
    ctx.lineWidth = 2;
    ctx.beginPath();
    ctx.arc(0, 0, 13.5, 0, Math.PI * 2);
    ctx.fill();
    ctx.stroke();

    ctx.strokeStyle = '#FEF3C7';
    ctx.lineWidth = 1.6;
    ctx.beginPath();
    ctx.arc(0, 0, 8.5, 0, Math.PI * 2);
    ctx.stroke();
    ctx.restore();
  }

  // 8. Rare Sparkle Diamonds
  for (const gem of s.diamonds) {
    if (gem.collected) continue;
    const dy = gem.baseY + Math.sin(elapsedTime * gem.bobSpeed + gem.phase) * gem.bobAmplitude;
    ctx.save();
    ctx.translate(gem.x, dy);

    const halo = ctx.createRadialGradient(0, 0, 3, 0, 0, 24);
    halo.addColorStop(0, withAlpha('#38BDF8', 0.55));
    halo.addColorStop(1, withAlpha('#0284C7', 0));
    ctx.fillStyle = halo;
    ctx.beginPath();
    ctx.arc(0, 0, 24, 0, Math.PI * 2);
    ctx.fill();

    const dGrad = ctx.createLinearGradient(-12, -12, 12, 14);
    dGrad.addColorStop(0, '#E0F2FE');
    dGrad.addColorStop(0.5, '#38BDF8');
    dGrad.addColorStop(1, '#0369A1');
    ctx.fillStyle = dGrad;
    ctx.strokeStyle = '#0C4A6E';
    ctx.lineWidth = 2;
    ctx.beginPath();
    ctx.moveTo(0, -14);
    ctx.lineTo(13, -3);
    ctx.lineTo(0, 14);
    ctx.lineTo(-13, -3);
    ctx.closePath();
    ctx.fill();
    ctx.stroke();

    ctx.strokeStyle = withAlpha('#FFFFFF', 0.78);
    ctx.lineWidth = 1.3;
    ctx.beginPath();
    ctx.moveTo(-11, -3);
    ctx.lineTo(11, -3);
    ctx.moveTo(-5, -3);
    ctx.lineTo(0, -14);
    ctx.lineTo(5, -3);
    ctx.lineTo(0, 14);
    ctx.closePath();
    ctx.stroke();
    ctx.restore();
  }

  // 9. Scrolling Foreground Grass & Soil Ground
  const groundOffset = s.worldScroll % 32;
  ctx.fillStyle = map.soilBottom;
  ctx.fillRect(0, groundTop, w, GamePhysics.groundHeight);
  ctx.fillStyle = map.soilTop;
  ctx.fillRect(0, groundTop + 18, w, 20);
  ctx.fillStyle = map.soilMid;
  ctx.fillRect(0, groundTop + 34, w, 24);

  ctx.fillStyle = map.grassBright;
  ctx.fillRect(0, groundTop, w, 18);
  ctx.fillStyle = map.grassShadow;
  for (let gx = -32; gx <= w + 32; gx += 32) {
    ctx.beginPath();
    ctx.moveTo(gx - groundOffset, groundTop + 18);
    ctx.lineTo(gx + 16 - groundOffset, groundTop);
    ctx.lineTo(gx + 26 - groundOffset, groundTop);
    ctx.lineTo(gx + 10 - groundOffset, groundTop + 18);
    ctx.closePath();
    ctx.fill();
  }
  ctx.fillStyle = GameColors.groundDivider;
  ctx.fillRect(0, groundTop, w, 3);

  // 10. Particles
  for (const p of s.particles) {
    const t = Math.max(0, p.life / Math.max(0.01, p.maxLife));
    ctx.save();
    ctx.globalAlpha = t;
    ctx.fillStyle = p.color;
    ctx.translate(p.x, p.y);
    ctx.rotate(p.rotation);
    if (p.kind === 'feather') {
      ctx.beginPath();
      ctx.ellipse(0, 0, p.size * 1.1, p.size * 0.55, 0, 0, Math.PI * 2);
      ctx.fill();
    } else {
      ctx.beginPath();
      ctx.arc(0, 0, p.size * (0.4 + 0.6 * t), 0, Math.PI * 2);
      ctx.fill();
    }
    ctx.restore();
  }

  // 11. Hero Bird
  drawBirdSprite(ctx, {
    x: s.birdX,
    y: s.birdY,
    angle: s.birdAngle,
    wingPhase: s.wingPhase,
    flapSquash: s.flapSquash,
    hatBounce: s.hatBounce,
    profile: s.birdProfile,
    invulnTimer: s.invulnTimer,
    elapsedTime,
  });

  // 12. Floating Feedbacks
  for (const fb of s.feedbacks) {
    const progress = 1 - fb.life / Math.max(0.01, fb.maxLife);
    const alpha = progress > 0.72 ? (1 - progress) / 0.28 : 1;
    ctx.save();
    ctx.globalAlpha = Math.max(0, alpha);
    ctx.font = '900 15px "Outfit", "Plus Jakarta Sans", sans-serif';
    ctx.textAlign = 'center';
    ctx.lineWidth = 4;
    ctx.strokeStyle = '#FFFFFF';
    ctx.strokeText(fb.text, fb.x, fb.y);
    ctx.fillStyle = fb.color;
    ctx.fillText(fb.text, fb.x, fb.y);
    ctx.restore();
  }

  // 13. Impact / Milestone Flash
  if (s.flashAlpha > 0.01) {
    ctx.fillStyle = withAlpha('#FFFFFF', Math.min(0.65, s.flashAlpha));
    ctx.fillRect(-16, -16, w + 32, h + 32);
  }

  ctx.restore();
}

export function drawBirdSprite(
  ctx: CanvasRenderingContext2D,
  opts: {
    x: number;
    y: number;
    angle: number;
    wingPhase: number;
    flapSquash: number;
    hatBounce: number;
    profile: ActiveBirdProfile;
    invulnTimer: number;
    elapsedTime: number;
    scale?: number;
  }
): void {
  const {
    x,
    y,
    angle,
    wingPhase,
    flapSquash,
    hatBounce,
    profile,
    invulnTimer,
    elapsedTime,
    scale = 1,
  } = opts;

  ctx.save();
  ctx.translate(x, y);
  ctx.scale(scale, scale);

  if (invulnTimer > 0) {
    const shieldAlpha = 0.25 + 0.16 * Math.sin(elapsedTime * 16);
    ctx.fillStyle = withAlpha('#38BDF8', shieldAlpha);
    ctx.strokeStyle = withAlpha('#7DD3FC', 0.85);
    ctx.lineWidth = 2.4;
    ctx.beginPath();
    ctx.arc(0, 0, 30, 0, Math.PI * 2);
    ctx.fill();
    ctx.stroke();
  }

  ctx.rotate(angle);
  const sx = 1 + flapSquash * 0.14;
  const sy = 1 - flapSquash * 0.12;
  ctx.scale(sx, sy);

  // Tail feathers
  ctx.fillStyle = profile.primaryDark;
  ctx.strokeStyle = GameColors.birdOutline;
  ctx.lineWidth = 2.4;
  ctx.beginPath();
  ctx.moveTo(-18, -3);
  ctx.lineTo(-30, -9);
  ctx.lineTo(-27, 0);
  ctx.lineTo(-31, 7);
  ctx.lineTo(-17, 5);
  ctx.closePath();
  ctx.fill();
  ctx.stroke();

  // Body sphere gradient
  const bodyGrad = ctx.createRadialGradient(-6, -8, 4, 0, 0, 24);
  bodyGrad.addColorStop(0, profile.primaryLight);
  bodyGrad.addColorStop(0.55, profile.primaryMid);
  bodyGrad.addColorStop(1, profile.primaryDark);
  ctx.fillStyle = bodyGrad;
  ctx.beginPath();
  ctx.ellipse(0, 0, 22, 18, 0, 0, Math.PI * 2);
  ctx.fill();
  ctx.stroke();

  // Belly highlight
  ctx.fillStyle = withAlpha('#FFFFFF', 0.48);
  ctx.beginPath();
  ctx.ellipse(3, 8, 12, 7, -0.1, 0, Math.PI * 2);
  ctx.fill();

  // Wing flap
  const wingOffset = Math.sin(wingPhase) * 6;
  ctx.save();
  ctx.translate(-5, 2 + wingOffset * 0.4);
  ctx.rotate(Math.sin(wingPhase) * 0.42);
  ctx.fillStyle = profile.primaryLight;
  ctx.beginPath();
  ctx.ellipse(0, 0, 12, 8, -0.25, 0, Math.PI * 2);
  ctx.fill();
  ctx.stroke();
  ctx.restore();

  // Eye
  ctx.fillStyle = '#FFFFFF';
  ctx.beginPath();
  ctx.arc(9, -5, 6.2, 0, Math.PI * 2);
  ctx.fill();
  ctx.stroke();
  ctx.fillStyle = '#0F172A';
  ctx.beginPath();
  ctx.arc(10.8, -5, 2.8, 0, Math.PI * 2);
  ctx.fill();
  ctx.fillStyle = '#FFFFFF';
  ctx.beginPath();
  ctx.arc(11.6, -6.2, 1.0, 0, Math.PI * 2);
  ctx.fill();

  // Beak
  ctx.fillStyle = GameColors.birdBeakTop;
  ctx.beginPath();
  ctx.moveTo(17, -2);
  ctx.lineTo(30, 2);
  ctx.lineTo(17, 5);
  ctx.closePath();
  ctx.fill();
  ctx.stroke();

  ctx.fillStyle = GameColors.birdBeakBottom;
  ctx.beginPath();
  ctx.moveTo(17, 5);
  ctx.lineTo(27, 6);
  ctx.lineTo(17, 10);
  ctx.closePath();
  ctx.fill();
  ctx.stroke();

  // Headgear
  ctx.save();
  ctx.translate(0, -hatBounce * 4);
  switch (profile.headgear) {
    case 'royalCrown':
    case 'prismTiara':
      ctx.fillStyle = profile.hatCrown;
      ctx.beginPath();
      ctx.moveTo(-10, -15);
      ctx.lineTo(-12, -27);
      ctx.lineTo(-4, -20);
      ctx.lineTo(2, -29);
      ctx.lineTo(8, -20);
      ctx.lineTo(14, -26);
      ctx.lineTo(11, -15);
      ctx.closePath();
      ctx.fill();
      ctx.stroke();
      break;
    case 'cosmicHalo':
    case 'seraphHalo':
      ctx.strokeStyle = profile.hatCrown;
      ctx.lineWidth = 3.2;
      ctx.beginPath();
      ctx.ellipse(0, -24, 13, 4.5, 0, 0, Math.PI * 2);
      ctx.stroke();
      break;
    case 'goggles':
    case 'cyberVisor':
      ctx.fillStyle = profile.hatCrown;
      drawRoundedRect(ctx, 2, -11, 16, 10, 4);
      ctx.fill();
      ctx.stroke();
      break;
    case 'flameCrest':
      ctx.fillStyle = profile.hatCrown;
      ctx.beginPath();
      ctx.moveTo(-10, -15);
      ctx.lineTo(-4, -30);
      ctx.lineTo(3, -21);
      ctx.lineTo(9, -28);
      ctx.lineTo(10, -15);
      ctx.closePath();
      ctx.fill();
      ctx.stroke();
      break;
    case 'beanie':
      ctx.fillStyle = profile.hatCrown;
      ctx.beginPath();
      ctx.arc(0, -14, 12, Math.PI, 0);
      ctx.fill();
      ctx.stroke();
      ctx.fillStyle = '#FFFFFF';
      ctx.beginPath();
      ctx.arc(0, -27, 4, 0, Math.PI * 2);
      ctx.fill();
      ctx.stroke();
      break;
    case 'phantomCowl':
      ctx.fillStyle = profile.hatShade;
      ctx.beginPath();
      ctx.moveTo(-16, -10);
      ctx.lineTo(-22, -24);
      ctx.lineTo(-4, -18);
      ctx.lineTo(10, -16);
      ctx.closePath();
      ctx.fill();
      ctx.stroke();
      break;
    default:
      // Classic Fedora
      ctx.fillStyle = profile.hatShade;
      drawRoundedRect(ctx, -16, -18, 30, 5, 2.5);
      ctx.fill();
      ctx.stroke();
      ctx.fillStyle = profile.hatCrown;
      drawRoundedRect(ctx, -10, -29, 18, 12, 3);
      ctx.fill();
      ctx.stroke();
      ctx.fillStyle = GameColors.hatBand;
      ctx.fillRect(-10, -20, 18, 3);
      break;
  }
  ctx.restore();
  ctx.restore();
}
