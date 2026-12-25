import React, { useCallback, useEffect, useMemo, useRef, useState } from 'react';
import {
  BookOpen,
  Coins,
  Compass,
  Crosshair,
  Eye,
  EyeOff,
  Gamepad2,
  Home,
  Music,
  Package,
  ShoppingBag,
  Sparkles,
  Volume2,
  VolumeX,
} from 'lucide-react';
import {
  BAHAY_STAGES,
  DUMMY_STAGES,
  formatNumber,
  formatPhp,
  formatPhpPerSec,
  GAME_PROGRESSION,
  GEAR_BY_ID,
  MapWaypointDef,
  PEN_SLOT_TIERS,
  ProgressionGameId,
  SHOP_ITEMS,
} from './config/gameConfig';
import { useGameStore } from './game/gameStore';
import { soundEngine } from './game/soundEngine';
import { BarangayCanvas, BarangayCanvasHandle, NearbyStationInfo } from './world/BarangayCanvas';
import { FiestaModals, ModalId } from './components/FiestaModals';
import { MinigameOverlay } from './components/MinigameOverlay';
import { ConfettiBurst, ConfettiEvent } from './components/ConfettiBurst';

export function App() {
  const store = useGameStore();
  const canvasRef = useRef<BarangayCanvasHandle | null>(null);

  const [activeModal, setActiveModal] = useState<ModalId>(null);
  const [activeGame, setActiveGame] = useState<ProgressionGameId | null>(null);
  const [nearbyStation, setNearbyStation] = useState<NearbyStationInfo | null>(null);
  const [zenHud, setZenHud] = useState(false);
  const [muted, setMuted] = useState(false);
  const [musicOn, setMusicOn] = useState(false);
  const [confettiBursts, setConfettiBursts] = useState<ConfettiEvent[]>([]);
  const confettiIdRef = useRef(1);

  const triggerCelebrate = useCallback((clayShards = false) => {
    const id = confettiIdRef.current++;
    setConfettiBursts((prev) => [...prev.slice(-3), { id, clayShards }]);
    window.setTimeout(() => {
      setConfettiBursts((prev) => prev.filter((b) => b.id !== id));
    }, 1050);
  }, []);

  const yardTrophies = useMemo(
    () => store.state.trophyInstances.filter((t) => t.equippedSlot !== null),
    [store.state.trophyInstances]
  );

  const startGame = useCallback(
    (gameId: ProgressionGameId) => {
      if (!store.state.unlockedGames[gameId]) {
        const ok = store.unlockGame(gameId);
        if (!ok) {
          setActiveModal('Games');
          return;
        }
      }
      const prog = GAME_PROGRESSION[gameId];
      canvasRef.current?.teleportTo(prog.warpPos, prog.lookAt);
      setActiveModal(null);
      setActiveGame(gameId);
      soundEngine.playClick();
    },
    [store]
  );

  const handleWarp = useCallback((wp: MapWaypointDef) => {
    soundEngine.playClick();
    setActiveGame(null);
    canvasRef.current?.teleportTo(wp.pos, wp.lookAt);
  }, []);

  const handleInteractStation = useCallback(
    (station: NearbyStationInfo) => {
      if (
        station.id === 'TumbangPreso' ||
        station.id === 'HampasPalayok' ||
        station.id === 'LuksongTinik' ||
        station.id === 'PaloSebo' ||
        station.id === 'OpenRange'
      ) {
        startGame(station.id);
      } else if (station.id === 'SariSariStore') {
        soundEngine.playClick();
        setActiveModal('Shop');
      } else if (station.id === 'GachaPalayok') {
        soundEngine.playClick();
        setActiveModal('Palayok');
      } else if (station.id === 'MyBahay') {
        soundEngine.playClick();
        setActiveModal('Yard');
      } else if (station.id === 'TrainingDummy') {
        canvasRef.current?.triggerDummyHit();
        store.trainOnDummy(false);
      }
    },
    [startGame, store]
  );

  // Global keyboard shortcuts when roaming
  useEffect(() => {
    const onKeyDown = (e: KeyboardEvent) => {
      if (e.target instanceof HTMLInputElement || e.target instanceof HTMLTextAreaElement) return;
      if (activeGame || activeModal || store.hatchReveal) return;
      if ((e.code === 'KeyF' || e.code === 'Enter') && nearbyStation) {
        e.preventDefault();
        handleInteractStation(nearbyStation);
      } else if (e.code === 'KeyM') {
        e.preventDefault();
        setActiveModal('Map');
      } else if (e.code === 'KeyH') {
        e.preventDefault();
        setZenHud((z) => !z);
      }
    };
    window.addEventListener('keydown', onKeyDown);
    return () => window.removeEventListener('keydown', onKeyDown);
  }, [activeGame, activeModal, store.hatchReveal, nearbyStation, handleInteractStation]);

  const toggleMute = () => {
    const next = !muted;
    setMuted(next);
    soundEngine.setMuted(next);
  };

  const toggleMusic = () => {
    const playing = soundEngine.toggleMusic();
    setMusicOn(playing);
  };

  return (
    <div className="relative h-screen w-screen overflow-hidden bg-[#9ED8FF]">
      {/* FULL-VIEWPORT 3D BARANGAY WORLD */}
      <BarangayCanvas
        ref={canvasRef}
        houseStage={store.state.houseStage}
        dummyStage={store.state.dummyStage}
        equippedGearId={store.state.equippedGearId}
        equippedCosmetics={store.state.equippedCosmetics}
        equippedTrailId={store.state.equippedTrailId}
        yardTrophies={yardTrophies}
        activeGame={activeGame}
        onNearbyStationChange={setNearbyStation}
        onCanvasTap={() => {
          if (!activeGame && !activeModal && nearbyStation?.id === 'TrainingDummy') {
            canvasRef.current?.triggerDummyHit();
            store.trainOnDummy(false);
          }
        }}
      />

      {/* TOAST NOTIFICATIONS (top-center) */}
      <div className="pointer-events-none fixed inset-x-0 top-16 z-40 flex flex-col items-center gap-1.5 px-4">
        {store.toasts.map((t) => (
          <div
            key={t.id}
            className="rounded-xl border-[3px] border-[#221C1A] px-4 py-1 font-fiesta text-sm font-bold text-white shadow-md text-stroke-dark"
            style={{ backgroundColor: t.color }}
          >
            {t.text}
          </div>
        ))}
      </div>

      {/* TOP COMPACT BAR */}
      {!zenHud && (
        <header className="pointer-events-none fixed inset-x-0 top-0 z-20 flex flex-wrap items-start justify-between gap-2 p-3">
          {/* Left: Brand & Glossy Economy Chips */}
          <div className="pointer-events-auto flex flex-wrap items-center gap-2">
            <div className="fiesta-gloss flex items-center gap-2 rounded-2xl border-[3px] border-[#221C1A] bg-[#EF4444] px-3.5 py-1.5 shadow-[0_4px_0_#221C1A]">
              <Sparkles className="h-4 w-4 text-[#FFD12A]" />
              <span className="font-fiesta text-base font-bold tracking-wide text-white text-stroke-dark">
                BARANGAY FIESTA!
              </span>
            </div>

            <div className="fiesta-gloss flex items-center gap-1.5 rounded-2xl border-[3px] border-[#221C1A] bg-[#FFD12A] px-3.5 py-1.5 font-fiesta text-base font-bold text-[#221C1A] shadow-[0_4px_0_#221C1A]">
              <Coins className="h-4 w-4 text-[#B45309]" />
              {formatPhp(store.state.barya)}
            </div>

            <div className="fiesta-gloss flex items-center gap-1.5 rounded-2xl border-[3px] border-[#221C1A] bg-[#FFF8E1] px-3 py-1.5 text-xs font-black text-[#15803D] shadow-[0_4px_0_#221C1A]">
              <span>{formatPhpPerSec(store.derived.lotPhpPerSec)}</span>
              <span className="text-[#A8A29E]">|</span>
              <Crosshair className="h-3.5 w-3.5 text-[#0284C7]" />
              <span className="text-[#0369A1]">{formatNumber(store.derived.maxRange)}m</span>
            </div>
          </div>

          {/* Right: Collect Stored Php + Audio + Zen Toggle */}
          <div className="pointer-events-auto flex items-center gap-2">
            {store.state.lotStoredPhp >= 5 && (
              <button
                type="button"
                onClick={store.collectLotIncome}
                className="fiesta-btn flex items-center gap-1.5 rounded-2xl border-[3px] border-[#221C1A] bg-[#22C55E] px-3 py-1.5 font-fiesta text-xs font-bold text-white shadow-[0_4px_0_#221C1A] text-stroke-dark"
              >
                <Coins className="h-4 w-4 text-[#FFD12A]" />
                COLLECT {formatPhp(Math.floor(store.state.lotStoredPhp))}
              </button>
            )}

            <button
              type="button"
              onClick={toggleMusic}
              className={`fiesta-btn flex h-10 w-10 items-center justify-center rounded-xl border-[3px] border-[#221C1A] shadow-[0_3px_0_#221C1A] ${
                musicOn ? 'bg-[#FFD12A] text-[#221C1A]' : 'bg-[#FFF8E1] text-[#57534E]'
              }`}
              title="Toggle Fiesta Music"
            >
              <Music className="h-4 w-4" />
            </button>

            <button
              type="button"
              onClick={toggleMute}
              className="fiesta-btn flex h-10 w-10 items-center justify-center rounded-xl border-[3px] border-[#221C1A] bg-[#FFF8E1] text-[#221C1A] shadow-[0_3px_0_#221C1A]"
              title={muted ? 'Unmute Audio' : 'Mute Audio'}
            >
              {muted ? <VolumeX className="h-4 w-4 text-[#EF4444]" /> : <Volume2 className="h-4 w-4" />}
            </button>

            <button
              type="button"
              onClick={() => setZenHud(true)}
              className="fiesta-btn flex h-10 w-10 items-center justify-center rounded-xl border-[3px] border-[#221C1A] bg-[#FFF8E1] text-[#221C1A] shadow-[0_3px_0_#221C1A]"
              title="Hide HUD (H)"
            >
              <EyeOff className="h-4 w-4" />
            </button>
          </div>
        </header>
      )}

      {/* Restore HUD button in Zen Mode */}
      {zenHud && (
        <button
          type="button"
          onClick={() => setZenHud(false)}
          className="fiesta-btn fixed right-3 top-3 z-30 flex items-center gap-1.5 rounded-xl border-[3px] border-[#221C1A] bg-[#FFF8E1] px-3 py-2 font-fiesta text-xs font-bold text-[#221C1A] shadow-[0_3px_0_#221C1A]"
        >
          <Eye className="h-4 w-4" />
          SHOW HUD
        </button>
      )}

      {/* PROXIMITY STATION ACTION PROMPT (above bottom dock when roaming) */}
      {!activeGame && !activeModal && nearbyStation && (
        <div className="pointer-events-none fixed inset-x-0 bottom-24 z-20 flex justify-center px-4">
          <button
            type="button"
            onClick={() => handleInteractStation(nearbyStation)}
            className="fiesta-btn pointer-events-auto flex items-center gap-2.5 rounded-2xl border-[3px] border-[#221C1A] px-5 py-2.5 font-fiesta text-base font-bold text-white shadow-[0_5px_0_#221C1A] text-stroke-dark"
            style={{ backgroundColor: nearbyStation.accentColor }}
          >
            <span className="rounded-lg border-2 border-[#221C1A] bg-[#FFF8E1] px-2 py-0.5 text-xs font-black text-[#221C1A]">
              F / ENTER
            </span>
            {nearbyStation.actionText}
          </button>
        </div>
      )}

      {/* ACTIVE MINIGAME INTERACTIVE OVERLAY */}
      {activeGame && (
        <MinigameOverlay
          activeGame={activeGame}
          maxRange={store.derived.maxRange}
          equippedGearId={store.state.equippedGearId}
          goldenTsinelas={Boolean(store.state.equippedCosmetics.GoldenTsinelas)}
          onAwardWin={store.awardMinigameWin}
          onFireRangeShot={store.fireRangeShot}
          onExit={() => {
            soundEngine.playClick();
            setActiveGame(null);
          }}
          canvasRef={canvasRef}
        />
      )}

      {/* BOTTOM NAVIGATION DOCK (hidden during active minigame or zen mode) */}
      {!activeGame && !zenHud && (
        <nav className="pointer-events-none fixed inset-x-0 bottom-3 z-20 flex flex-col items-center gap-1.5 px-3">
          <div className="pointer-events-auto flex flex-wrap items-center justify-center gap-2 rounded-2xl border-[3px] border-[#221C1A] bg-[#FFF8E1] p-2 shadow-[0_5px_0_#221C1A]">
            <button
              type="button"
              onClick={() => {
                soundEngine.playClick();
                setActiveModal('Games');
              }}
              className="fiesta-btn flex items-center gap-1.5 rounded-xl border-2 border-[#221C1A] bg-[#2563EB] px-3.5 py-2 font-fiesta text-xs font-bold text-white text-stroke-dark"
            >
              <Gamepad2 className="h-4 w-4" />
              GAMES
            </button>
            <button
              type="button"
              onClick={() => {
                soundEngine.playClick();
                setActiveModal('Shop');
              }}
              className="fiesta-btn flex items-center gap-1.5 rounded-xl border-2 border-[#221C1A] bg-[#D97706] px-3.5 py-2 font-fiesta text-xs font-bold text-white text-stroke-dark"
            >
              <ShoppingBag className="h-4 w-4" />
              SHOP
            </button>
            <button
              type="button"
              onClick={() => {
                soundEngine.playClick();
                setActiveModal('Palayok');
              }}
              className="fiesta-btn flex items-center gap-1.5 rounded-xl border-2 border-[#221C1A] bg-[#9333EA] px-3.5 py-2 font-fiesta text-xs font-bold text-white text-stroke-dark"
            >
              <Package className="h-4 w-4" />
              PALAYOK
            </button>
            <button
              type="button"
              onClick={() => {
                soundEngine.playClick();
                setActiveModal('Index');
              }}
              className="fiesta-btn flex items-center gap-1.5 rounded-xl border-2 border-[#221C1A] bg-[#0D9488] px-3.5 py-2 font-fiesta text-xs font-bold text-white text-stroke-dark"
            >
              <BookOpen className="h-4 w-4" />
              INDEX ({store.derived.discoveredCount}/80)
            </button>
            <button
              type="button"
              onClick={() => {
                soundEngine.playClick();
                setActiveModal('Yard');
              }}
              className="fiesta-btn flex items-center gap-1.5 rounded-xl border-2 border-[#221C1A] bg-[#65A30D] px-3.5 py-2 font-fiesta text-xs font-bold text-white text-stroke-dark"
            >
              <Home className="h-4 w-4" />
              YARD ({store.derived.equippedPenCount}/{store.derived.maxPenSlots})
            </button>
            <button
              type="button"
              onClick={() => {
                soundEngine.playClick();
                setActiveModal('Map');
              }}
              className="fiesta-btn flex items-center gap-1.5 rounded-xl border-2 border-[#221C1A] bg-[#0284C7] px-3.5 py-2 font-fiesta text-xs font-bold text-white text-stroke-dark"
            >
              <Compass className="h-4 w-4" />
              MAP
            </button>
          </div>
          <div className="rounded-lg bg-[#221C1A]/80 px-3 py-0.5 text-[11px] font-bold text-[#FFF8E1]">
            WASD / Arrows to Run · Drag or Q/E to Orbit · Step on glowing pads to play!
          </div>
        </nav>
      )}

      {/* CELEBRATORY 2D CONFETTI & CLAY-SHARD BURSTS */}
      <ConfettiBurst bursts={confettiBursts} />

      {/* ALL FIESTA MODALS & HATCH REVEAL */}
      <FiestaModals
        activeModal={activeModal}
        onClose={() => setActiveModal(null)}
        state={store.state}
        derived={store.derived}
        hatchReveal={store.hatchReveal}
        onDismissHatch={store.dismissHatchReveal}
        onPlayGame={startGame}
        onUnlockGame={(gid) => {
          const ok = store.unlockGame(gid);
          if (ok) triggerCelebrate(false);
          return ok;
        }}
        onBuyOrEquipGear={(gearId) => {
          const wasOwned = Boolean(store.state.ownedGear[gearId]);
          const cost = GEAR_BY_ID[gearId]?.cost ?? Infinity;
          store.buyOrEquipGear(gearId);
          if (!wasOwned && store.state.barya >= cost) triggerCelebrate(false);
        }}
        onBuyOrToggleCosmetic={(itemId) => {
          const wasOwned = Boolean(store.state.ownedCosmetics[itemId]);
          const price = SHOP_ITEMS.find((i) => i.id === itemId)?.price ?? Infinity;
          store.buyOrToggleCosmetic(itemId);
          if (!wasOwned && store.state.barya >= price) triggerCelebrate(false);
        }}
        onUpgradeBahay={() => {
          const next = BAHAY_STAGES[store.state.houseStage];
          store.upgradeBahay();
          if (next && store.state.barya >= next.cost) triggerCelebrate(false);
        }}
        onUpgradeDummy={() => {
          const next = DUMMY_STAGES[store.state.dummyStage];
          store.upgradeDummy();
          if (next && store.state.barya >= next.cost) triggerCelebrate(false);
        }}
        onUpgradePenSlots={() => {
          const next = PEN_SLOT_TIERS[store.state.penSlotTier];
          store.upgradePenSlots();
          if (next && store.state.barya >= next.cost) triggerCelebrate(false);
        }}
        onOpenCrate={store.openPalayokCrate}
        onWarp={handleWarp}
        onCollectLot={store.collectLotIncome}
        onToggleYardTrophy={store.toggleTrophyInYard}
        onSellTrophy={store.sellTrophy}
        onEquipBest={store.equipBestTrophies}
        onEquipTrail={(bid) => {
          store.equipTrail(bid);
          triggerCelebrate(false);
        }}
        onCelebrate={triggerCelebrate}
      />
    </div>
  );
}

export default App;
