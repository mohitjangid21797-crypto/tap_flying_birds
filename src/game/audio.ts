export type SoundEffect =
  | 'flap'
  | 'score'
  | 'coin'
  | 'diamond'
  | 'hit'
  | 'shield'
  | 'die'
  | 'swoosh'
  | 'milestone'
  | 'levelUp'
  | 'rankUp';

class GameSoundEngine {
  private ctx: AudioContext | null = null;
  private bgmTimer: number | null = null;
  private bgmStep = 0;

  public muted = false;
  public sfxEnabled = true;
  public bgmEnabled = true;
  public skinPitch = 1.0;

  private ensureContext(): AudioContext | null {
    if (typeof window === 'undefined') return null;
    if (!this.ctx) {
      const AudioCtx =
        window.AudioContext ||
        (window as unknown as { webkitAudioContext?: typeof AudioContext })
          .webkitAudioContext;
      if (AudioCtx) {
        this.ctx = new AudioCtx();
      }
    }
    if (this.ctx && this.ctx.state === 'suspended') {
      void this.ctx.resume().catch(() => {});
    }
    return this.ctx;
  }

  private playTone(
    freqStart: number,
    freqEnd: number,
    duration: number,
    type: OscillatorType = 'sine',
    gainPeak = 0.14,
    delay = 0
  ): void {
    const ctx = this.ensureContext();
    if (!ctx) return;

    const now = ctx.currentTime + delay;
    const osc = ctx.createOscillator();
    const gain = ctx.createGain();
    osc.type = type;
    osc.frequency.setValueAtTime(Math.max(40, freqStart), now);
    osc.frequency.exponentialRampToValueAtTime(
      Math.max(40, freqEnd),
      now + duration
    );

    gain.gain.setValueAtTime(0.0001, now);
    gain.gain.linearRampToValueAtTime(gainPeak, now + 0.012);
    gain.gain.exponentialRampToValueAtTime(0.0001, now + duration);

    osc.connect(gain);
    gain.connect(ctx.destination);
    osc.start(now);
    osc.stop(now + duration + 0.02);
  }

  public play(sfx: SoundEffect): void {
    if (this.muted || !this.sfxEnabled) return;
    const pitch = this.skinPitch || 1.0;

    switch (sfx) {
      case 'flap':
        this.playTone(320 * pitch, 540 * pitch, 0.085, 'triangle', 0.12);
        break;
      case 'score':
        this.playTone(660, 880, 0.09, 'sine', 0.11);
        this.playTone(880, 1046, 0.11, 'sine', 0.11, 0.055);
        break;
      case 'coin':
        this.playTone(987, 1318, 0.075, 'triangle', 0.12);
        this.playTone(1318, 1568, 0.12, 'sine', 0.12, 0.055);
        break;
      case 'diamond':
        this.playTone(1046, 1568, 0.09, 'sine', 0.13);
        this.playTone(1568, 2093, 0.16, 'triangle', 0.12, 0.07);
        break;
      case 'shield':
        this.playTone(520, 220, 0.16, 'sawtooth', 0.12);
        this.playTone(340, 180, 0.16, 'triangle', 0.1, 0.04);
        break;
      case 'hit':
        this.playTone(190, 68, 0.18, 'sawtooth', 0.16);
        break;
      case 'die':
        this.playTone(360, 95, 0.34, 'sawtooth', 0.15);
        this.playTone(220, 65, 0.38, 'triangle', 0.12, 0.08);
        break;
      case 'swoosh':
        this.playTone(420, 640, 0.065, 'sine', 0.07);
        break;
      case 'milestone':
        this.playTone(523.25, 659.25, 0.11, 'triangle', 0.13, 0.0);
        this.playTone(659.25, 783.99, 0.11, 'triangle', 0.13, 0.08);
        this.playTone(1046.5, 1318.5, 0.22, 'sine', 0.14, 0.16);
        break;
      case 'levelUp':
        this.playTone(587.33, 739.99, 0.1, 'triangle', 0.12, 0);
        this.playTone(880, 1174.66, 0.2, 'sine', 0.13, 0.09);
        break;
      case 'rankUp':
        this.playTone(523.25, 659.25, 0.12, 'triangle', 0.13, 0);
        this.playTone(783.99, 1046.5, 0.14, 'triangle', 0.13, 0.1);
        this.playTone(1046.5, 1567.98, 0.26, 'sine', 0.14, 0.2);
        break;
    }
  }

  public startBgm(): void {
    if (this.muted || !this.bgmEnabled || this.bgmTimer !== null) return;
    this.ensureContext();
    const notes = [261.63, 329.63, 392.0, 493.88, 392.0, 329.63, 293.66, 392.0];
    this.bgmTimer = window.setInterval(() => {
      if (this.muted || !this.bgmEnabled) return;
      const freq = notes[this.bgmStep % notes.length];
      this.bgmStep++;
      this.playTone(freq, freq * 1.01, 0.28, 'sine', 0.028);
    }, 420);
  }

  public stopBgm(): void {
    if (this.bgmTimer !== null) {
      window.clearInterval(this.bgmTimer);
      this.bgmTimer = null;
    }
  }
}

export const soundEngine = new GameSoundEngine();
