import React, { useCallback, useEffect, useRef, useState } from 'react';
import { Crosshair, Flame, LogOut, Sparkles, Trophy, Zap } from 'lucide-react';
import {
  DICE_MULTS,
  formatNumber,
  formatPhp,
  GAME_PROGRESSION,
  GEAR_BY_ID,
  getBiomeForDist,
  MINIGAMES,
  ProgressionGameId,
} from '../config/gameConfig';
import { soundEngine } from '../game/soundEngine';
import { BarangayCanvasHandle } from '../world/BarangayCanvas';

interface MinigameOverlayProps {
  activeGame: ProgressionGameId;
  maxRange: number;
  equippedGearId: string;
  goldenTsinelas: boolean;
  onAwardWin: (gameId: ProgressionGameId, basePhp: number, streak: number) => number;
  onFireRangeShot: (distStuds: number) => void;
  onExit: () => void;
  canvasRef: React.RefObject<BarangayCanvasHandle | null>;
}

export const MinigameOverlay: React.FC<MinigameOverlayProps> = ({
  activeGame,
  maxRange,
  equippedGearId,
  goldenTsinelas,
  onAwardWin,
  onFireRangeShot,
  onExit,
  canvasRef,
}) => {
  const [meterPos, setMeterPos] = useState(0.5);
  const [streak, setStreak] = useState(0);
  const [feedback, setFeedback] = useState<{ text: string; color: string } | null>(null);
  const [climbProgress, setClimbProgress] = useState(0);
  const [rangeDist, setRangeDist] = useState(Math.min(maxRange, Math.max(35, Math.round(maxRange * 0.8))));
  const [shotCooldown, setShotCooldown] = useState(false);

  const meterRef = useRef(0.5);
  const dirRef = useRef(1);
  const climbRef = useRef(0);
  const streakRef = useRef(0);
  streakRef.current = streak;

  // Clamp range slider when maxRange changes
  useEffect(() => {
    setRangeDist((prev) => Math.min(maxRange, Math.max(20, prev)));
  }, [maxRange]);

  // Sync Open Range aiming ring in 3D scene
  useEffect(() => {
    if (activeGame === 'OpenRange') {
      canvasRef.current?.setRangeAimDist(rangeDist);
    }
  }, [activeGame, rangeDist, canvasRef]);

  // Oscillating timing meter for Tumbang Preso, Hampas Palayok, Luksong Tinik
  // and grease slip gravity loop for Palo Sebo
  useEffect(() => {
    setStreak(0);
    setFeedback(null);
    climbRef.current = 0;
    setClimbProgress(0);
    canvasRef.current?.setPaloSeboProgress(0);

    if (activeGame === 'OpenRange') return;

    let last = performance.now();
    let raf = 0;

    const loop = (now: number) => {
      const dt = Math.min(0.05, (now - last) / 1000);
      last = now;

      if (activeGame === 'PaloSebo') {
        if (climbRef.current > 0) {
          const slipRate = 0.2 + climbRef.current * 0.14;
          climbRef.current = Math.max(0, climbRef.current - slipRate * dt);
          setClimbProgress(climbRef.current);
          canvasRef.current?.setPaloSeboProgress(climbRef.current);
        }
      } else {
        const baseSpeed =
          activeGame === 'TumbangPreso' ? 1.45 : activeGame === 'HampasPalayok' ? 1.65 : 1.8;
        const speed = baseSpeed + Math.min(streakRef.current, 6) * 0.18;
        meterRef.current += dirRef.current * speed * dt;
        if (meterRef.current >= 1) {
          meterRef.current = 1;
          dirRef.current = -1;
        } else if (meterRef.current <= 0) {
          meterRef.current = 0;
          dirRef.current = 1;
        }
        setMeterPos(meterRef.current);
      }
      raf = requestAnimationFrame(loop);
    };

    raf = requestAnimationFrame(loop);
    return () => cancelAnimationFrame(raf);
  }, [activeGame, canvasRef]);

  const showFlash = useCallback((text: string, color: string) => {
    setFeedback({ text, color });
    window.setTimeout(() => {
      setFeedback((curr) => (curr?.text === text ? null : curr));
    }, 1100);
  }, []);

  const handleAction = useCallback(() => {
    if (activeGame === 'OpenRange') {
      if (shotCooldown) return;
      setShotCooldown(true);
      soundEngine.playThrow();
      const targetBiome = getBiomeForDist(rangeDist);
      canvasRef.current?.triggerRangeShot(rangeDist, targetBiome.color);
      window.setTimeout(() => {
        onFireRangeShot(rangeDist);
        setShotCooldown(false);
      }, 520);
      return;
    }

    if (activeGame === 'PaloSebo') {
      const gain = 0.115;
      const next = Math.min(1, climbRef.current + gain);
      soundEngine.playClimb(next);
      climbRef.current = next;
      setClimbProgress(next);
      if (next >= 1) {
        const nextStreak = streakRef.current + 1;
        setStreak(nextStreak);
        canvasRef.current?.setPaloSeboProgress(1, true);
        const earned = onAwardWin('PaloSebo', MINIGAMES.PaloSebo.baseReward, nextStreak);
        showFlash(`SUMMIT! +${formatPhp(earned)}`, '#FFD12A');
        window.setTimeout(() => {
          climbRef.current = 0;
          setClimbProgress(0);
          canvasRef.current?.setPaloSeboProgress(0);
        }, 550);
      } else {
        canvasRef.current?.setPaloSeboProgress(next);
      }
      return;
    }

    // Timing-meter games (sweet spot centered at 0.5)
    const distFromCenter = Math.abs(meterRef.current - 0.5);
    const perfect = distFromCenter <= 0.085;
    const good = distFromCenter <= 0.21;

    if (activeGame === 'TumbangPreso') {
      soundEngine.playThrow();
      canvasRef.current?.triggerTumbangThrow(good, goldenTsinelas);
      if (good) {
        window.setTimeout(() => soundEngine.playCanHit(), 320);
        const nextStreak = streakRef.current + 1;
        setStreak(nextStreak);
        const base = perfect ? MINIGAMES.TumbangPreso.baseReward * 1.65 : MINIGAMES.TumbangPreso.baseReward;
        const earned = onAwardWin('TumbangPreso', Math.round(base), nextStreak);
        showFlash(perfect ? `BULLSEYE! +${formatPhp(earned)}` : `CAN KNOCKED! +${formatPhp(earned)}`, perfect ? '#FFD12A' : '#38BDF8');
      } else {
        soundEngine.playMiss();
        setStreak(0);
        showFlash('MISSED THE CAN!', '#EF4444');
      }
    } else if (activeGame === 'HampasPalayok') {
      canvasRef.current?.triggerPalayokSmash(good);
      if (good) {
        soundEngine.playSmash();
        const nextStreak = streakRef.current + 1;
        setStreak(nextStreak);
        const base = perfect ? MINIGAMES.HampasPalayok.baseReward * 1.7 : MINIGAMES.HampasPalayok.baseReward;
        const earned = onAwardWin('HampasPalayok', Math.round(base), nextStreak);
        showFlash(perfect ? `MEGA SMASH! +${formatPhp(earned)}` : `PALAYOK SMASHED! +${formatPhp(earned)}`, perfect ? '#FFD12A' : '#FFA826');
      } else {
        soundEngine.playMiss();
        setStreak(0);
        showFlash('WHOOSH! SWUNG WIDE!', '#EF4444');
      }
    } else if (activeGame === 'LuksongTinik') {
      const nextBarHeight = 2.0 + Math.min(streakRef.current, 6) * 0.42;
      canvasRef.current?.triggerLuksongJump(good, nextBarHeight);
      if (good) {
        soundEngine.playJump();
        const nextStreak = streakRef.current + 1;
        setStreak(nextStreak);
        const base = perfect ? MINIGAMES.LuksongTinik.baseReward * 1.7 : MINIGAMES.LuksongTinik.baseReward;
        const earned = onAwardWin('LuksongTinik', Math.round(base), nextStreak);
        showFlash(perfect ? `SKY VAULT! +${formatPhp(earned)}` : `CLEARED! +${formatPhp(earned)}`, perfect ? '#FFD12A' : '#22C55E');
      } else {
        soundEngine.playMiss();
        setStreak(0);
        showFlash('CLIPPED THE BAR!', '#EF4444');
      }
    }
  }, [activeGame, shotCooldown, rangeDist, goldenTsinelas, onAwardWin, onFireRangeShot, showFlash, canvasRef]);

  // Keyboard support: Space/Enter for Action, Escape to exit
  useEffect(() => {
    const onKey = (e: KeyboardEvent) => {
      if (e.code === 'Space' || e.code === 'Enter') {
        e.preventDefault();
        handleAction();
      } else if (e.code === 'Escape') {
        e.preventDefault();
        onExit();
      } else if (activeGame === 'OpenRange') {
        if (e.code === 'KeyW' || e.code === 'ArrowUp') {
          setRangeDist((d) => Math.min(maxRange, d + 10));
        } else if (e.code === 'KeyS' || e.code === 'ArrowDown') {
          setRangeDist((d) => Math.max(20, d - 10));
        }
      }
    };
    window.addEventListener('keydown', onKey);
    return () => window.removeEventListener('keydown', onKey);
  }, [handleAction, onExit, activeGame, maxRange]);

  const prog = GAME_PROGRESSION[activeGame];
  const activeBiome = getBiomeForDist(rangeDist);
  const gear = GEAR_BY_ID[equippedGearId];

  return (
    <div className="pointer-events-none fixed inset-x-0 bottom-4 z-30 flex flex-col items-center px-4">
      {/* Feedback banner */}
      {feedback && (
        <div
          className="mb-3 rounded-2xl border-[3px] border-[#221C1A] px-5 py-1.5 font-fiesta text-xl font-bold tracking-wide text-white shadow-lg text-stroke-dark"
          style={{ backgroundColor: feedback.color }}
        >
          {feedback.text}
        </div>
      )}

      {/* Main Minigame Control Console */}
      <div className="pointer-events-auto w-full max-w-xl rounded-2xl border-[3px] border-[#221C1A] bg-[#FFF8E1] p-4 shadow-[0_6px_0_#221C1A]">
        <div className="mb-3 flex items-center justify-between gap-2">
          <div className="flex items-center gap-2.5">
            <span
              className="inline-flex h-9 w-9 items-center justify-center rounded-xl border-2 border-[#221C1A] text-white"
              style={{ backgroundColor: prog.accentColor }}
            >
              {activeGame === 'OpenRange' ? <Crosshair className="h-5 w-5" /> : <Trophy className="h-5 w-5" />}
            </span>
            <div>
              <h3 className="font-fiesta text-lg font-bold leading-tight text-[#221C1A]">
                {prog.title}
              </h3>
              <p className="text-xs font-bold text-[#6B5B4F]">{prog.subtitle}</p>
            </div>
          </div>

          <div className="flex items-center gap-2">
            {streak > 0 && activeGame !== 'OpenRange' && (
              <div className="flex items-center gap-1 rounded-xl border-2 border-[#221C1A] bg-[#FFD12A] px-2.5 py-1 text-xs font-black text-[#221C1A]">
                <Flame className="h-3.5 w-3.5 text-[#EF4444]" />
                {streak}x
              </div>
            )}
            <button
              type="button"
              onClick={onExit}
              className="fiesta-btn flex items-center gap-1 rounded-xl border-2 border-[#221C1A] bg-[#EF4444] px-3 py-1.5 text-xs font-black text-white hover:bg-[#DC2626]"
            >
              <LogOut className="h-3.5 w-3.5" />
              EXIT
            </button>
          </div>
        </div>

        {/* Game-specific Interactive Gauge */}
        {activeGame === 'OpenRange' ? (
          <div className="mb-3 space-y-2.5 rounded-xl border-2 border-[#221C1A] bg-[#1E1916] p-3 text-white">
            <div className="flex items-center justify-between text-xs font-extrabold">
              <span className="text-[#CBD5E1]">TARGET BIOME</span>
              <span
                className="rounded-lg px-2.5 py-0.5 text-xs font-black text-[#221C1A]"
                style={{ backgroundColor: activeBiome.color }}
              >
                {activeBiome.name} ({activeBiome.minDist}–{activeBiome.maxDist} Studs)
              </span>
            </div>

            <div className="flex items-center gap-3">
              <span className="w-16 font-fiesta text-sm font-bold text-[#FFD12A]">
                {formatNumber(rangeDist)}m
              </span>
              <input
                type="range"
                min={20}
                max={maxRange}
                value={rangeDist}
                onChange={(e) => setRangeDist(Number(e.target.value))}
                className="h-3 flex-1 cursor-pointer accent-[#FFD12A]"
              />
              <span className="text-xs font-bold text-[#94A3B8]">MAX {formatNumber(maxRange)}</span>
            </div>

            {gear && (
              <div className="flex flex-wrap items-center justify-between gap-2 text-[11px] font-bold text-[#CBD5E1]">
                <span>
                  Launcher: <strong className="text-[#FFD12A]">{gear.name}</strong>
                </span>
                <div className="flex items-center gap-1">
                  {gear.diceSlots.map((tier, idx) => (
                    <span
                      key={idx}
                      className="rounded border border-black/40 px-1.5 py-0.5 text-[10px] font-black text-[#1E1916]"
                      style={{ backgroundColor: DICE_MULTS[tier].color }}
                    >
                      {tier}
                    </span>
                  ))}
                </div>
              </div>
            )}
          </div>
        ) : activeGame === 'PaloSebo' ? (
          <div className="mb-3">
            <div className="mb-1 flex justify-between text-xs font-extrabold text-[#221C1A]">
              <span>POLE HEIGHT (TAP FAST!)</span>
              <span>{Math.round(climbProgress * 100)}%</span>
            </div>
            <div className="relative h-7 w-full overflow-hidden rounded-xl border-[3px] border-[#221C1A] bg-[#3A2F2A]">
              <div
                className="h-full bg-gradient-to-r from-[#22C55E] via-[#FFD12A] to-[#EF4444] transition-all duration-75"
                style={{ width: `${Math.round(climbProgress * 100)}%` }}
              />
              <div className="absolute inset-0 flex items-center justify-center text-xs font-black text-white text-stroke-dark">
                {climbProgress >= 0.85 ? 'ALMOST AT THE PRIZE FLAG!' : 'KEEP CLIMBING!'}
              </div>
            </div>
          </div>
        ) : (
          <div className="mb-3">
            <div className="mb-1 flex justify-between text-xs font-extrabold text-[#221C1A]">
              <span>HIT THE GREEN / GOLD SWEET SPOT!</span>
              <span>SPACE OR CLICK</span>
            </div>
            <div className="relative h-8 w-full overflow-hidden rounded-xl border-[3px] border-[#221C1A] bg-[#3A2F2A]">
              {/* Good zone (29%..71%) */}
              <div className="absolute inset-y-0 left-[29%] w-[42%] bg-[#22C55E]/80" />
              {/* Perfect center zone (41.5%..58.5%) */}
              <div className="absolute inset-y-0 left-[41.5%] w-[17%] bg-[#FFD12A]" />
              {/* Moving marker */}
              <div
                className="absolute inset-y-0 w-2.5 -translate-x-1/2 border-x-2 border-[#221C1A] bg-white shadow"
                style={{ left: `${meterPos * 100}%` }}
              />
            </div>
          </div>
        )}

        <button
          type="button"
          onClick={handleAction}
          disabled={shotCooldown}
          className="fiesta-btn flex w-full items-center justify-center gap-2 rounded-xl border-[3px] border-[#221C1A] py-3 font-fiesta text-xl font-bold tracking-wider text-white shadow-[0_4px_0_#221C1A] text-stroke-dark disabled:opacity-60"
          style={{ backgroundColor: prog.accentColor }}
        >
          {activeGame === 'OpenRange' ? (
            <>
              <Sparkles className="h-5 w-5" />
              {shotCooldown ? 'LAUNCHING...' : 'LAUNCH FOR FOLKLORE! (SPACE)'}
            </>
          ) : (
            <>
              <Zap className="h-5 w-5" />
              {activeGame === 'TumbangPreso'
                ? 'THROW TSINELAS! (SPACE)'
                : activeGame === 'HampasPalayok'
                  ? 'SWING AT PALAYOK! (SPACE)'
                  : activeGame === 'LuksongTinik'
                    ? 'LEAP THE BAR! (SPACE)'
                    : 'CLIMB! TAP RAPIDLY (SPACE)'}
            </>
          )}
        </button>
      </div>
    </div>
  );
};
