import React, { useEffect, useMemo, useState } from 'react';
import {
  BookOpen,
  Check,
  Coins,
  Compass,
  Crown,
  Dices,
  Flame,
  Gamepad2,
  Home,
  Lock,
  Package,
  ShoppingBag,
  Sparkles,
  Trash2,
  X,
} from 'lucide-react';
import {
  BAHAY_STAGES,
  BIOME_ORDER,
  BIOMES,
  BiomeId,
  BiomeTab,
  computeOddsTable,
  DICE_MULTS,
  DUMMY_STAGES,
  formatNumber,
  formatPhp,
  formatPhpPerSec,
  GACHA_CRATE_ORDER,
  GACHA_CRATES,
  GachaCrateId,
  GAME_PROGRESSION,
  GAME_PROGRESSION_ORDER,
  GEAR_LIST,
  getGameStatTier,
  MAP_WAYPOINTS,
  MapWaypointDef,
  PEN_SLOT_TIERS,
  ProgressionGameId,
  RARITIES,
  SHOP_ITEMS,
  ShopItemId,
  SIZE_TIERS,
  TROPHIES_BY_ID,
  TROPHY_VARIANTS,
} from '../config/gameConfig';
import { HatchRevealResult, PlayerState } from '../game/gameStore';

export type ModalId = 'Games' | 'Shop' | 'Palayok' | 'Index' | 'Map' | 'Yard' | null;

interface FiestaModalsProps {
  activeModal: ModalId;
  onClose: () => void;
  state: PlayerState;
  derived: {
    maxRange: number;
    lotPhpPerSec: number;
    equippedPenCount: number;
    maxPenSlots: number;
    discoveredCount: number;
    totalFolklore: number;
  };
  hatchReveal: HatchRevealResult | null;
  onDismissHatch: () => void;
  onPlayGame: (gameId: ProgressionGameId) => void;
  onUnlockGame: (gameId: ProgressionGameId) => boolean;
  onBuyOrEquipGear: (gearId: string) => void;
  onBuyOrToggleCosmetic: (itemId: ShopItemId) => void;
  onUpgradeBahay: () => void;
  onUpgradeDummy: () => void;
  onUpgradePenSlots: () => void;
  onOpenCrate: (crateId: GachaCrateId) => void;
  onWarp: (wp: MapWaypointDef) => void;
  onCollectLot: () => void;
  onToggleYardTrophy: (uid: string) => void;
  onSellTrophy: (uid: string) => void;
  onEquipBest: () => void;
  onEquipTrail: (biomeId: BiomeId) => void;
  onCelebrate?: (clayShards?: boolean) => void;
}

const ModalFrame: React.FC<{
  title: string;
  subtitle: string;
  accent: string;
  icon: React.ReactNode;
  onClose: () => void;
  children: React.ReactNode;
}> = ({ title, subtitle, accent, icon, onClose, children }) => (
  <div className="fixed inset-0 z-40 flex items-center justify-center bg-black/58 p-3 sm:p-6">
    <div className="flex max-h-[88vh] w-full max-w-4xl flex-col overflow-hidden rounded-3xl border-[4px] border-[#221C1A] bg-[#FFF8E1] shadow-[0_10px_0_#221C1A]">
      {/* Glossy Header */}
      <div
        className="fiesta-gloss flex items-center justify-between gap-3 border-b-[4px] border-[#221C1A] px-5 py-3.5"
        style={{ backgroundColor: accent }}
      >
        <div className="flex items-center gap-3">
          <div className="fiesta-gloss flex h-10 w-10 items-center justify-center rounded-xl border-[3px] border-[#221C1A] bg-white text-[#221C1A]">
            {icon}
          </div>
          <div>
            <h2 className="font-fiesta text-2xl font-bold leading-none text-white text-stroke-dark">
              {title}
            </h2>
            <p className="mt-0.5 text-xs font-extrabold text-white/95">{subtitle}</p>
          </div>
        </div>
        <button
          type="button"
          onClick={onClose}
          className="fiesta-btn flex h-10 w-10 items-center justify-center rounded-xl border-[3px] border-[#221C1A] bg-[#EF4444] text-white"
          aria-label="Close modal"
        >
          <X className="h-5 w-5" />
        </button>
      </div>
      {/* Scrollable Body */}
      <div className="fiesta-scroll flex-1 overflow-y-auto p-4 sm:p-5">{children}</div>
    </div>
  </div>
);

export const FiestaModals: React.FC<FiestaModalsProps> = ({
  activeModal,
  onClose,
  state,
  derived,
  hatchReveal,
  onDismissHatch,
  onPlayGame,
  onUnlockGame,
  onBuyOrEquipGear,
  onBuyOrToggleCosmetic,
  onUpgradeBahay,
  onUpgradeDummy,
  onUpgradePenSlots,
  onOpenCrate,
  onWarp,
  onCollectLot,
  onToggleYardTrophy,
  onSellTrophy,
  onEquipBest,
  onEquipTrail,
  onCelebrate,
}) => {
  const [shopTab, setShopTab] = useState<'Launchers' | 'Cosmetics' | 'Upgrades' | 'Odds'>('Launchers');
  const [indexTab, setIndexTab] = useState<BiomeTab>('World');
  const [selectedBiome, setSelectedBiome] = useState<BiomeId>('BarangayYard');
  const [hatchPhase, setHatchPhase] = useState<'drop' | 'revealed'>('revealed');

  // Dramatic 2-phase hatch climax: elastic Palayok drop -> hit-stop shatter + confetti reveal
  useEffect(() => {
    if (!hatchReveal) return;
    setHatchPhase('drop');
    const t = window.setTimeout(() => {
      setHatchPhase('revealed');
      onCelebrate?.(true);
    }, 580);
    return () => window.clearTimeout(t);
  }, [hatchReveal, onCelebrate]);

  const oddsTable = useMemo(() => computeOddsTable(state.equippedGearId), [state.equippedGearId]);

  const biomesInTab = useMemo(
    () => BIOME_ORDER.map((id) => BIOMES[id]).filter((b) => b.tab === indexTab),
    [indexTab]
  );

  // Ensure selectedBiome belongs to current tab
  const currentBiome =
    BIOMES[selectedBiome]?.tab === indexTab ? BIOMES[selectedBiome] : biomesInTab[0] ?? BIOMES.BarangayYard;

  return (
    <>
      {/* 1. GAMES PROGRESSION MODAL */}
      {activeModal === 'Games' && (
        <ModalFrame
          title="LARO NG LAHI — 5 FIESTA GAMES"
          subtitle="Level up each street game or unlock the next arena with Php!"
          accent="#2563EB"
          icon={<Gamepad2 className="h-6 w-6" />}
          onClose={onClose}
        >
          <div className="space-y-3">
            {GAME_PROGRESSION_ORDER.map((gid) => {
              const prog = GAME_PROGRESSION[gid];
              const unlocked = state.unlockedGames[gid];
              const stats = state.gameStats[gid];
              const { current, next } = getGameStatTier(gid, stats.statValue);
              const prevHits = prog.prevGameId ? state.gameStats[prog.prevGameId].hits : 0;
              const prevTarget = prog.prevMilestoneTarget ?? 0;
              const prevUnlocked = !prog.prevGameId || state.unlockedGames[prog.prevGameId];

              return (
                <div
                  key={gid}
                  className="flex flex-col justify-between gap-3 rounded-2xl border-[3px] border-[#221C1A] bg-white p-4 shadow-[0_4px_0_#221C1A] sm:flex-row sm:items-center"
                >
                  <div className="flex-1">
                    <div className="flex flex-wrap items-center gap-2">
                      <span
                        className="rounded-lg border-2 border-[#221C1A] px-2 py-0.5 font-fiesta text-xs font-bold text-white"
                        style={{ backgroundColor: prog.accentColor }}
                      >
                        GAME {prog.order}
                      </span>
                      <h3 className="font-fiesta text-lg font-bold text-[#221C1A]">{prog.title}</h3>
                      {unlocked && (
                        <span className="rounded-lg bg-[#FEF3C7] px-2 py-0.5 text-xs font-black text-[#92400E]">
                          Lv.{current.level} {current.label} ({current.mult}x Php)
                        </span>
                      )}
                    </div>
                    <p className="mt-1 text-xs font-bold text-[#6B5B4F]">{prog.subtitle}</p>
                    {unlocked ? (
                      <div className="mt-2 flex flex-wrap items-center gap-3 text-xs font-extrabold text-[#221C1A]">
                        <span>
                          {prog.statName}: <strong className="text-[#2563EB]">{formatNumber(stats.statValue)}</strong>
                          {next ? ` / ${formatNumber(next.requiredStat)}` : ' (MAX!)'}
                        </span>
                        <span>Clears: {stats.hits}</span>
                        <span className="text-[#16A34A]">{current.reachLabel}</span>
                      </div>
                    ) : (
                      <div className="mt-2 text-xs font-extrabold text-[#B45309]">
                        Unlock via: {prog.prevMilestoneLabel} ({Math.min(prevHits, prevTarget)}/{prevTarget}) OR{' '}
                        {formatPhp(prog.unlockCost)}
                      </div>
                    )}
                  </div>

                  <div className="flex shrink-0 items-center gap-2">
                    {unlocked ? (
                      <button
                        type="button"
                        onClick={() => {
                          onClose();
                          onPlayGame(gid);
                        }}
                        className="fiesta-btn rounded-xl border-[3px] border-[#221C1A] px-5 py-2.5 font-fiesta text-sm font-bold text-white text-stroke-dark"
                        style={{ backgroundColor: prog.accentColor }}
                      >
                        WARP & PLAY!
                      </button>
                    ) : (
                      <button
                        type="button"
                        disabled={!prevUnlocked}
                        onClick={() => onUnlockGame(gid)}
                        className="fiesta-btn flex items-center gap-1.5 rounded-xl border-[3px] border-[#221C1A] bg-[#FFD12A] px-4 py-2.5 font-fiesta text-sm font-bold text-[#221C1A] disabled:opacity-45"
                      >
                        <Lock className="h-4 w-4" />
                        UNLOCK ({formatPhp(prog.unlockCost)})
                      </button>
                    )}
                  </div>
                </div>
              );
            })}
          </div>
        </ModalFrame>
      )}

      {/* 2. SARI-SARI STORE & UPGRADES & ODDS MODAL */}
      {activeModal === 'Shop' && (
        <ModalFrame
          title="SARI-SARI STORE & UPGRADES"
          subtitle={`Balance: ${formatPhp(state.barya)} · Max Range: ${formatNumber(derived.maxRange)} Studs`}
          accent="#D97706"
          icon={<ShoppingBag className="h-6 w-6" />}
          onClose={onClose}
        >
          {/* Tabs */}
          <div className="mb-4 flex flex-wrap gap-2">
            {(['Launchers', 'Cosmetics', 'Upgrades', 'Odds'] as const).map((tab) => (
              <button
                key={tab}
                type="button"
                onClick={() => setShopTab(tab)}
                className={`fiesta-btn rounded-xl border-[3px] border-[#221C1A] px-4 py-1.5 font-fiesta text-sm font-bold ${
                  shopTab === tab ? 'bg-[#FFD12A] text-[#221C1A]' : 'bg-white text-[#57534E]'
                }`}
              >
                {tab === 'Launchers'
                  ? 'Launchers (21)'
                  : tab === 'Cosmetics'
                    ? 'Cosmetics (6)'
                    : tab === 'Upgrades'
                      ? 'Bahay & Yard'
                      : 'Live Luck Odds'}
              </button>
            ))}
          </div>

          {shopTab === 'Launchers' && (
            <div className="grid grid-cols-1 gap-3 sm:grid-cols-2">
              {GEAR_LIST.map((gear) => {
                const owned = Boolean(state.ownedGear[gear.id]);
                const equipped = state.equippedGearId === gear.id;
                const rColor = RARITIES[gear.rarity].color;
                return (
                  <div
                    key={gear.id}
                    className={`flex flex-col justify-between rounded-2xl border-[3px] border-[#221C1A] p-3.5 ${
                      equipped ? 'bg-[#FEF9C3]' : 'bg-white'
                    }`}
                  >
                    <div>
                      <div className="flex items-center justify-between gap-2">
                        <span
                          className="rounded-md border-2 border-[#221C1A] px-2 py-0.5 text-[10px] font-black text-[#221C1A]"
                          style={{ backgroundColor: rColor }}
                        >
                          {gear.rarity.toUpperCase()}
                        </span>
                        <span className="text-xs font-black text-[#16A34A]">+{gear.rangeBonus} Range</span>
                      </div>
                      <h4 className="mt-1.5 font-fiesta text-base font-bold text-[#221C1A]">{gear.name}</h4>
                      <div className="mt-2 flex flex-wrap gap-1">
                        {gear.diceSlots.map((tier, idx) => (
                          <span
                            key={idx}
                            className="rounded border border-[#221C1A] px-1.5 py-0.5 text-[10px] font-black text-[#221C1A]"
                            style={{ backgroundColor: DICE_MULTS[tier].color }}
                          >
                            {tier} ({DICE_MULTS[tier].minMult}-{DICE_MULTS[tier].maxMult}x)
                          </span>
                        ))}
                      </div>
                    </div>

                    <button
                      type="button"
                      onClick={() => onBuyOrEquipGear(gear.id)}
                      className={`fiesta-btn mt-3 w-full rounded-xl border-2 border-[#221C1A] py-2 font-fiesta text-xs font-bold ${
                        equipped
                          ? 'bg-[#22C55E] text-white'
                          : owned
                            ? 'bg-[#38BDF8] text-white'
                            : state.barya >= gear.cost
                              ? 'bg-[#FFD12A] text-[#221C1A]'
                              : 'bg-[#E5E7EB] text-[#6B7280]'
                      }`}
                    >
                      {equipped ? 'EQUIPPED' : owned ? 'EQUIP' : `BUY · ${formatPhp(gear.cost)}`}
                    </button>
                  </div>
                );
              })}
            </div>
          )}

          {shopTab === 'Cosmetics' && (
            <div className="grid grid-cols-1 gap-3 sm:grid-cols-2">
              {SHOP_ITEMS.map((item) => {
                const owned = Boolean(state.ownedCosmetics[item.id]);
                const equipped = Boolean(state.equippedCosmetics[item.id]);
                return (
                  <div
                    key={item.id}
                    className="flex flex-col justify-between rounded-2xl border-[3px] border-[#221C1A] bg-white p-4"
                  >
                    <div>
                      <div className="flex items-center justify-between">
                        <span
                          className="rounded-md border-2 border-[#221C1A] px-2 py-0.5 text-[10px] font-black text-[#221C1A]"
                          style={{ backgroundColor: item.accentColor }}
                        >
                          {item.rarity.toUpperCase()}
                        </span>
                        <Sparkles className="h-4 w-4 text-[#D97706]" />
                      </div>
                      <h4 className="mt-1.5 font-fiesta text-base font-bold text-[#221C1A]">{item.name}</h4>
                      <p className="mt-1 text-xs font-bold text-[#6B5B4F]">{item.description}</p>
                    </div>
                    <button
                      type="button"
                      onClick={() => onBuyOrToggleCosmetic(item.id)}
                      className={`fiesta-btn mt-3 w-full rounded-xl border-2 border-[#221C1A] py-2 font-fiesta text-xs font-bold ${
                        equipped
                          ? 'bg-[#22C55E] text-white'
                          : owned
                            ? 'bg-[#38BDF8] text-white'
                            : 'bg-[#FFD12A] text-[#221C1A]'
                      }`}
                    >
                      {equipped ? 'EQUIPPED (CLICK TO REMOVE)' : owned ? 'EQUIP' : `BUY · ${formatPhp(item.price)}`}
                    </button>
                  </div>
                );
              })}
            </div>
          )}

          {shopTab === 'Upgrades' && (
            <div className="space-y-4">
              {/* Bahay Stage Upgrade */}
              {(() => {
                const curr = BAHAY_STAGES[state.houseStage - 1];
                const next = BAHAY_STAGES[state.houseStage];
                return (
                  <div className="rounded-2xl border-[3px] border-[#221C1A] bg-white p-4">
                    <div className="flex flex-col justify-between gap-3 sm:flex-row sm:items-center">
                      <div>
                        <span className="text-xs font-black text-[#16A34A]">BAHAY STAGE {curr.stage} / 4</span>
                        <h4 className="font-fiesta text-xl font-bold text-[#221C1A]">{curr.name}</h4>
                        <p className="text-xs font-bold text-[#6B5B4F]">
                          Yard Multiplier: {curr.incomeMult}x · Bonus Range: +{curr.bonusRange} · Train Mult: {curr.trainMult}x · Luck: +{Math.round(curr.luckBonus * 100)}%
                        </p>
                      </div>
                      {next ? (
                        <button
                          type="button"
                          onClick={onUpgradeBahay}
                          className="fiesta-btn rounded-xl border-[3px] border-[#221C1A] bg-[#22C55E] px-4 py-2.5 font-fiesta text-sm font-bold text-white text-stroke-dark"
                        >
                          UPGRADE → {next.name} ({formatPhp(next.cost)})
                        </button>
                      ) : (
                        <span className="rounded-xl border-2 border-[#221C1A] bg-[#FFD12A] px-4 py-2 font-fiesta text-sm font-bold text-[#221C1A]">
                          MAX VILLA!
                        </span>
                      )}
                    </div>
                  </div>
                );
              })()}

              {/* Training Dummy Upgrade */}
              {(() => {
                const curr = DUMMY_STAGES[state.dummyStage - 1];
                const next = DUMMY_STAGES[state.dummyStage];
                return (
                  <div className="rounded-2xl border-[3px] border-[#221C1A] bg-white p-4">
                    <div className="flex flex-col justify-between gap-3 sm:flex-row sm:items-center">
                      <div>
                        <span className="text-xs font-black text-[#EA580C]">TRAINING DUMMY TIER {curr.stage} / 6</span>
                        <h4 className="font-fiesta text-xl font-bold text-[#221C1A]">{curr.name}</h4>
                        <p className="text-xs font-bold text-[#6B5B4F]">
                          +{curr.gainPerShot} Throw Power per practice hit on your Bahay lot
                        </p>
                      </div>
                      {next ? (
                        <button
                          type="button"
                          onClick={onUpgradeDummy}
                          className="fiesta-btn rounded-xl border-[3px] border-[#221C1A] bg-[#F97316] px-4 py-2.5 font-fiesta text-sm font-bold text-white text-stroke-dark"
                        >
                          UPGRADE → {next.name} ({formatPhp(next.cost)})
                        </button>
                      ) : (
                        <span className="rounded-xl border-2 border-[#221C1A] bg-[#2DF5D8] px-4 py-2 font-fiesta text-sm font-bold text-[#221C1A]">
                          MAX CELESTIAL DUMMY!
                        </span>
                      )}
                    </div>
                  </div>
                );
              })()}

              {/* Folklore Yard Pen Slots Upgrade */}
              {(() => {
                const curr = PEN_SLOT_TIERS[state.penSlotTier - 1];
                const next = PEN_SLOT_TIERS[state.penSlotTier];
                return (
                  <div className="rounded-2xl border-[3px] border-[#221C1A] bg-white p-4">
                    <div className="flex flex-col justify-between gap-3 sm:flex-row sm:items-center">
                      <div>
                        <span className="text-xs font-black text-[#9333EA]">FOLKLORE YARD CAPACITY</span>
                        <h4 className="font-fiesta text-xl font-bold text-[#221C1A]">
                          {curr.slots} Roaming Slots ({curr.label})
                        </h4>
                        <p className="text-xs font-bold text-[#6B5B4F]">
                          More Folklore roaming your Bahay yard = faster passive Php/sec!
                        </p>
                      </div>
                      {next ? (
                        <button
                          type="button"
                          onClick={onUpgradePenSlots}
                          className="fiesta-btn rounded-xl border-[3px] border-[#221C1A] bg-[#A855F7] px-4 py-2.5 font-fiesta text-sm font-bold text-white text-stroke-dark"
                        >
                          EXPAND TO {next.slots} SLOTS ({formatPhp(next.cost)})
                        </button>
                      ) : (
                        <span className="rounded-xl border-2 border-[#221C1A] bg-[#FFD12A] px-4 py-2 font-fiesta text-sm font-bold text-[#221C1A]">
                          MAX 16 SLOTS!
                        </span>
                      )}
                    </div>
                  </div>
                );
              })()}
            </div>
          )}

          {shopTab === 'Odds' && (
            <div className="space-y-4">
              <div className="rounded-2xl border-[3px] border-[#221C1A] bg-[#1E1916] p-4 text-white">
                <div className="flex flex-wrap items-center justify-between gap-2">
                  <div className="flex items-center gap-2">
                    <Dices className="h-5 w-5 text-[#FFD12A]" />
                    <span className="font-fiesta text-lg font-bold text-[#FFD12A]">{oddsTable.gearName}</span>
                  </div>
                  <span className="text-xs font-bold text-[#CBD5E1]">{oddsTable.diceSummary}</span>
                </div>
                <div className="mt-2 grid grid-cols-3 gap-2 text-center text-xs font-extrabold">
                  <div className="rounded-xl bg-white/10 p-2">
                    <div className="text-[#94A3B8]">AVG ROLL</div>
                    <div className="font-fiesta text-base text-white">x{formatNumber(oddsTable.avgLuck)}</div>
                  </div>
                  <div className="rounded-xl bg-white/10 p-2">
                    <div className="text-[#94A3B8]">MAX ROLL</div>
                    <div className="font-fiesta text-base text-[#FFD12A]">x{formatNumber(oddsTable.maxLuck)}</div>
                  </div>
                  <div className="rounded-xl bg-white/10 p-2">
                    <div className="text-[#94A3B8]">2x LUCKY</div>
                    <div className="font-fiesta text-base text-[#2DF5D8]">x{formatNumber(oddsTable.luckyLuck)}</div>
                  </div>
                </div>
              </div>

              <div className="grid grid-cols-1 gap-4 md:grid-cols-2">
                <div className="rounded-2xl border-[3px] border-[#221C1A] bg-white p-3.5">
                  <h4 className="mb-2 font-fiesta text-base font-bold text-[#221C1A]">VARIANT MUTATIONS</h4>
                  <table className="w-full text-xs font-bold">
                    <thead>
                      <tr className="border-b-2 border-[#E5E7EB] text-left text-[#6B5B4F]">
                        <th className="py-1">Variant</th>
                        <th className="py-1 text-right">Avg</th>
                        <th className="py-1 text-right">Max</th>
                      </tr>
                    </thead>
                    <tbody>
                      {oddsTable.mutations.map((row) => (
                        <tr key={row.id} className="border-b border-[#F3F4F6]">
                          <td className="py-1.5 font-extrabold" style={{ color: row.id === 'Normal' ? '#221C1A' : row.color }}>
                            {row.label}
                          </td>
                          <td className="py-1.5 text-right text-[#374151]">{row.avgText}</td>
                          <td className="py-1.5 text-right font-black text-[#16A34A]">{row.maxText}</td>
                        </tr>
                      ))}
                    </tbody>
                  </table>
                </div>

                <div className="rounded-2xl border-[3px] border-[#221C1A] bg-white p-3.5">
                  <h4 className="mb-2 font-fiesta text-base font-bold text-[#221C1A]">SIZE TIERS</h4>
                  <table className="w-full text-xs font-bold">
                    <thead>
                      <tr className="border-b-2 border-[#E5E7EB] text-left text-[#6B5B4F]">
                        <th className="py-1">Size</th>
                        <th className="py-1 text-right">Avg</th>
                        <th className="py-1 text-right">Max</th>
                      </tr>
                    </thead>
                    <tbody>
                      {oddsTable.sizes.map((row) => (
                        <tr key={row.id} className="border-b border-[#F3F4F6]">
                          <td className="py-1.5 font-extrabold" style={{ color: row.id === 'Normal' ? '#221C1A' : row.color }}>
                            {row.label}
                          </td>
                          <td className="py-1.5 text-right text-[#374151]">{row.avgText}</td>
                          <td className="py-1.5 text-right font-black text-[#16A34A]">{row.maxText}</td>
                        </tr>
                      ))}
                    </tbody>
                  </table>
                </div>
              </div>
            </div>
          )}
        </ModalFrame>
      )}

      {/* 3. GACHA PALAYOK MODAL */}
      {activeModal === 'Palayok' && (
        <ModalFrame
          title="GACHA PALAYOK CRATES"
          subtitle={`Smash terracotta Palayok pots to hatch rare Filipino Folklore! Balance: ${formatPhp(state.barya)}`}
          accent="#9333EA"
          icon={<Package className="h-6 w-6" />}
          onClose={onClose}
        >
          <div className="grid grid-cols-1 gap-3.5 sm:grid-cols-2 lg:grid-cols-3">
            {GACHA_CRATE_ORDER.map((cid) => {
              const crate = GACHA_CRATES[cid];
              const canAfford = state.barya >= crate.price;
              return (
                <div
                  key={cid}
                  className="flex flex-col justify-between rounded-2xl border-[3px] border-[#221C1A] bg-white p-4 shadow-[0_4px_0_#221C1A]"
                >
                  <div>
                    <div
                      className="mb-2.5 flex h-14 items-center justify-center rounded-xl border-2 border-[#221C1A]"
                      style={{ backgroundColor: crate.accentColor }}
                    >
                      <Sparkles className="h-7 w-7 text-white" />
                    </div>
                    <h4 className="font-fiesta text-lg font-bold text-[#221C1A]">{crate.name}</h4>
                    <p className="mt-1 text-xs font-bold text-[#6B5B4F]">{crate.oddsSummary}</p>
                  </div>
                  <button
                    type="button"
                    onClick={() => onOpenCrate(cid)}
                    className={`fiesta-btn mt-4 w-full rounded-xl border-[3px] border-[#221C1A] py-2.5 font-fiesta text-sm font-bold ${
                      canAfford ? 'bg-[#FFD12A] text-[#221C1A]' : 'bg-[#E5E7EB] text-[#6B7280]'
                    }`}
                  >
                    SMASH · {formatPhp(crate.price)}
                  </button>
                </div>
              );
            })}
          </div>
        </ModalFrame>
      )}

      {/* 4. 80-FOLKLORE INDEX MODAL */}
      {activeModal === 'Index' && (
        <ModalFrame
          title="FILIPINO FOLKLORE INDEX"
          subtitle={`Discovered ${derived.discoveredCount} / ${derived.totalFolklore} Creatures across 10 Biomes — Complete a biome to unlock its Trail!`}
          accent="#0D9488"
          icon={<BookOpen className="h-6 w-6" />}
          onClose={onClose}
        >
          {/* Category Tabs */}
          <div className="mb-3 flex gap-2">
            {(['World', 'Mystery', 'Special'] as BiomeTab[]).map((tab) => (
              <button
                key={tab}
                type="button"
                onClick={() => {
                  setIndexTab(tab);
                  const first = BIOME_ORDER.map((id) => BIOMES[id]).find((b) => b.tab === tab);
                  if (first) setSelectedBiome(first.id);
                }}
                className={`fiesta-btn rounded-xl border-[3px] border-[#221C1A] px-4 py-1.5 font-fiesta text-sm font-bold ${
                  indexTab === tab ? 'bg-[#FFD12A] text-[#221C1A]' : 'bg-white text-[#57534E]'
                }`}
              >
                {tab.toUpperCase()} BIOMES
              </button>
            ))}
          </div>

          {/* Biome Selector Chips */}
          <div className="mb-4 flex flex-wrap gap-2">
            {biomesInTab.map((b) => {
              const foundCount = b.trophyIds.filter((tid) => state.discoveredTrophies[tid]).length;
              const active = currentBiome.id === b.id;
              return (
                <button
                  key={b.id}
                  type="button"
                  onClick={() => setSelectedBiome(b.id)}
                  className={`rounded-xl border-2 border-[#221C1A] px-3 py-1.5 text-xs font-black transition-transform ${
                    active ? 'scale-105 text-white text-stroke-dark' : 'bg-white text-[#221C1A]'
                  }`}
                  style={active ? { backgroundColor: b.color } : undefined}
                >
                  {b.name} ({foundCount}/8)
                </button>
              );
            })}
          </div>

          {/* Biome Trail Banner */}
          <div
            className="mb-4 flex flex-wrap items-center justify-between gap-2 rounded-2xl border-[3px] border-[#221C1A] p-3 text-white"
            style={{ backgroundColor: currentBiome.color }}
          >
            <div>
              <div className="font-fiesta text-lg font-bold text-stroke-dark">
                {currentBiome.name} ({currentBiome.minDist}–{currentBiome.maxDist} Studs)
              </div>
              <div className="text-xs font-extrabold text-white/95">
                Completion Reward: {currentBiome.trailName} (+{Math.round(currentBiome.trailBonus * 100)}% Yard Php/s)
              </div>
            </div>
            {state.unlockedTrails[currentBiome.trailId] ? (
              <button
                type="button"
                onClick={() => onEquipTrail(currentBiome.id)}
                className="fiesta-btn rounded-xl border-2 border-[#221C1A] bg-[#FFD12A] px-3.5 py-1.5 font-fiesta text-xs font-bold text-[#221C1A]"
              >
                {state.equippedTrailId === currentBiome.trailId ? 'TRAIL EQUIPPED' : 'EQUIP TRAIL'}
              </button>
            ) : (
              <span className="rounded-xl border-2 border-[#221C1A] bg-black/35 px-3 py-1 text-xs font-black">
                FIND ALL 8 TO UNLOCK
              </span>
            )}
          </div>

          {/* 8 Folklore Cards Grid */}
          <div className="grid grid-cols-2 gap-3 sm:grid-cols-4">
            {currentBiome.trophyIds.map((tid) => {
              const def = TROPHIES_BY_ID[tid];
              const found = Boolean(state.discoveredTrophies[tid]);
              const rDef = RARITIES[def.rarity];
              return (
                <div
                  key={tid}
                  className={`rounded-2xl border-[3px] border-[#221C1A] p-3 text-center ${
                    found ? 'bg-white' : 'bg-[#E7E5E4]'
                  }`}
                >
                  <div
                    className="mx-auto mb-2 flex h-14 w-14 items-center justify-center rounded-2xl border-2 border-[#221C1A]"
                    style={{ backgroundColor: found ? def.primaryColor : '#374151' }}
                  >
                    {found ? (
                      <Crown className="h-7 w-7 text-white" />
                    ) : (
                      <span className="font-fiesta text-xl font-bold text-white/50">?</span>
                    )}
                  </div>
                  <div
                    className="mx-auto mb-1 inline-block rounded px-1.5 py-0.5 text-[10px] font-black text-[#221C1A]"
                    style={{ backgroundColor: rDef.color }}
                  >
                    {def.rarity.toUpperCase()}
                  </div>
                  <div className="font-fiesta text-sm font-bold leading-tight text-[#221C1A]">
                    {found ? def.name : '???'}
                  </div>
                  <div className="mt-1 text-[11px] font-extrabold text-[#16A34A]">
                    {found ? formatPhpPerSec(def.basePhpPerSec) : 'Undiscovered'}
                  </div>
                </div>
              );
            })}
          </div>
        </ModalFrame>
      )}

      {/* 5. QUICK-TRAVEL MAP MODAL */}
      {activeModal === 'Map' && (
        <ModalFrame
          title="BARANGAY QUICK-TRAVEL MAP"
          subtitle="Warp instantly to any plaza booth, store, home lot, or Open Range!"
          accent="#0284C7"
          icon={<Compass className="h-6 w-6" />}
          onClose={onClose}
        >
          <div className="grid grid-cols-1 gap-3 sm:grid-cols-3">
            {MAP_WAYPOINTS.map((wp) => (
              <button
                key={wp.id}
                type="button"
                onClick={() => {
                  onWarp(wp);
                  onClose();
                }}
                className="fiesta-btn flex flex-col items-start rounded-2xl border-[3px] border-[#221C1A] bg-white p-4 text-left shadow-[0_4px_0_#221C1A] hover:bg-[#FEFCE8]"
              >
                <span
                  className="mb-2 inline-block rounded-lg border-2 border-[#221C1A] px-2.5 py-0.5 font-fiesta text-xs font-bold text-white text-stroke-dark"
                  style={{ backgroundColor: wp.accentColor }}
                >
                  WARP
                </span>
                <div className="font-fiesta text-base font-bold text-[#221C1A]">{wp.label}</div>
                <div className="mt-0.5 text-xs font-bold text-[#6B5B4F]">{wp.subtitle}</div>
              </button>
            ))}
          </div>
        </ModalFrame>
      )}

      {/* 6. MY FOLKLORE YARD DRAWER / MODAL */}
      {activeModal === 'Yard' && (
        <ModalFrame
          title="MY BAHAY FOLKLORE YARD"
          subtitle={`Roaming: ${derived.equippedPenCount}/${derived.maxPenSlots} · Earning ${formatPhpPerSec(derived.lotPhpPerSec)}`}
          accent="#65A30D"
          icon={<Home className="h-6 w-6" />}
          onClose={onClose}
        >
          {/* Yard Income Banner */}
          <div className="mb-4 flex flex-wrap items-center justify-between gap-3 rounded-2xl border-[3px] border-[#221C1A] bg-[#1E1916] p-4 text-white">
            <div>
              <div className="text-xs font-bold text-[#A3E635]">STORED BAHAY YARD INCOME</div>
              <div className="font-fiesta text-2xl font-bold text-[#FFD12A]">
                {formatPhp(Math.floor(state.lotStoredPhp))}
              </div>
              <div className="text-xs font-bold text-[#CBD5E1]">
                Generating {formatPhpPerSec(derived.lotPhpPerSec)} passively
              </div>
            </div>
            <div className="flex flex-wrap gap-2">
              <button
                type="button"
                onClick={onCollectLot}
                className="fiesta-btn flex items-center gap-1.5 rounded-xl border-2 border-[#221C1A] bg-[#22C55E] px-4 py-2 font-fiesta text-sm font-bold text-white text-stroke-dark"
              >
                <Coins className="h-4 w-4" />
                COLLECT PHP
              </button>
              <button
                type="button"
                onClick={onEquipBest}
                className="fiesta-btn flex items-center gap-1.5 rounded-xl border-2 border-[#221C1A] bg-[#FFD12A] px-4 py-2 font-fiesta text-sm font-bold text-[#221C1A]"
              >
                <Flame className="h-4 w-4 text-[#EF4444]" />
                EQUIP BEST
              </button>
            </div>
          </div>

          {state.trophyInstances.length === 0 ? (
            <div className="rounded-2xl border-[3px] border-dashed border-[#A8A29E] bg-white p-8 text-center">
              <p className="font-fiesta text-lg font-bold text-[#221C1A]">No Folklore Creatures Yet!</p>
              <p className="mt-1 text-xs font-bold text-[#6B5B4F]">
                Smash a Gacha Palayok Crate or shoot into the Open Fiesta Range to collect Filipino Folklore that roam your Bahay yard and generate passive Php/sec!
              </p>
            </div>
          ) : (
            <div className="grid grid-cols-1 gap-3 sm:grid-cols-2">
              {[...state.trophyInstances]
                .sort((a, b) => b.phpPerSec - a.phpPerSec)
                .map((inst) => {
                  const def = TROPHIES_BY_ID[inst.trophyId];
                  const size = SIZE_TIERS[inst.sizeTier];
                  const variant = TROPHY_VARIANTS[inst.variantId];
                  const roaming = inst.equippedSlot !== null;
                  return (
                    <div
                      key={inst.uid}
                      className={`flex items-center justify-between gap-3 rounded-2xl border-[3px] border-[#221C1A] p-3 ${
                        roaming ? 'bg-[#ECFCCB]' : 'bg-white'
                      }`}
                    >
                      <div className="flex items-center gap-3">
                        <div
                          className="flex h-12 w-12 shrink-0 items-center justify-center rounded-xl border-2 border-[#221C1A]"
                          style={{ backgroundColor: def?.primaryColor ?? '#FFD12A' }}
                        >
                          <Crown className="h-6 w-6 text-white" />
                        </div>
                        <div>
                          <div className="flex flex-wrap items-center gap-1">
                            {inst.variantId !== 'Normal' && (
                              <span
                                className="rounded px-1.5 py-0.5 text-[10px] font-black text-[#221C1A]"
                                style={{ backgroundColor: variant.color }}
                              >
                                {variant.label}
                              </span>
                            )}
                            {inst.sizeTier !== 'Normal' && (
                              <span
                                className="rounded px-1.5 py-0.5 text-[10px] font-black text-[#221C1A]"
                                style={{ backgroundColor: size.color }}
                              >
                                {size.label}
                              </span>
                            )}
                          </div>
                          <div className="font-fiesta text-sm font-bold text-[#221C1A]">
                            {def?.name ?? inst.trophyId}
                          </div>
                          <div className="text-xs font-black text-[#16A34A]">
                            {formatPhpPerSec(inst.phpPerSec)}
                          </div>
                        </div>
                      </div>

                      <div className="flex items-center gap-1.5">
                        <button
                          type="button"
                          onClick={() => onToggleYardTrophy(inst.uid)}
                          className={`fiesta-btn rounded-xl border-2 border-[#221C1A] px-3 py-1.5 font-fiesta text-xs font-bold ${
                            roaming ? 'bg-[#65A30D] text-white' : 'bg-[#38BDF8] text-white'
                          }`}
                        >
                          {roaming ? 'IN YARD' : 'ROAM'}
                        </button>
                        <button
                          type="button"
                          onClick={() => onSellTrophy(inst.uid)}
                          className="fiesta-btn flex h-8 w-8 items-center justify-center rounded-xl border-2 border-[#221C1A] bg-[#EF4444] text-white"
                          title={`Sell for ${formatPhp(Math.max(25, inst.phpPerSec * 15))}`}
                        >
                          <Trash2 className="h-4 w-4" />
                        </button>
                      </div>
                    </div>
                  );
                })}
            </div>
          )}
        </ModalFrame>
      )}

      {/* 7. DRAMATIC PALAYOK / RANGE HATCH CLIMAX OVERLAY */}
      {hatchReveal && (
        <div className="fixed inset-0 z-50 flex items-center justify-center bg-black/76 p-4">
          {hatchPhase === 'drop' ? (
            <div className="relative flex flex-col items-center justify-center">
              {/* Orbiting neon sunburst light rays */}
              <div
                className="animate-spin-rays pointer-events-none absolute h-80 w-80 rounded-full opacity-55"
                style={{
                  background: `repeating-conic-gradient(from 0deg, ${RARITIES[hatchReveal.rarity].color} 0deg 18deg, transparent 18deg 36deg)`,
                }}
              />
              {/* Elastic bouncing terracotta / golden Palayok */}
              <div className="animate-elastic-drop relative z-10 flex h-36 w-36 flex-col items-center justify-center rounded-full border-[5px] border-[#221C1A] bg-gradient-to-b from-[#EA580C] via-[#C2592B] to-[#7C2D12] shadow-[0_12px_0_#221C1A]">
                <div className="h-4 w-32 rounded-full border-2 border-[#221C1A] bg-[#FFD12A]" />
                <Sparkles className="mt-2 h-10 w-10 text-[#FFF8E1]" />
              </div>
              <div className="relative z-10 mt-6 rounded-2xl border-[3px] border-[#221C1A] bg-[#FFD12A] px-5 py-1.5 font-fiesta text-xl font-bold text-[#221C1A] shadow-[0_4px_0_#221C1A]">
                SMASHING PALAYOK...
              </div>
            </div>
          ) : (
            <div className="animate-reveal-pop relative w-full max-w-md overflow-hidden rounded-3xl border-[4px] border-[#221C1A] bg-[#FFF8E1] p-6 text-center shadow-[0_10px_0_#221C1A]">
              {/* Spinning sunburst glow behind creature emblem */}
              <div
                className="animate-spin-rays pointer-events-none absolute -top-24 left-1/2 h-80 w-80 -translate-x-1/2 rounded-full opacity-25"
                style={{
                  background: `repeating-conic-gradient(from 0deg, ${RARITIES[hatchReveal.rarity].color} 0deg 15deg, transparent 15deg 30deg)`,
                }}
              />

              <div className="relative z-10">
                <div className="mb-2 flex flex-wrap items-center justify-center gap-1.5">
                  {hatchReveal.diceResults.map((d, i) => (
                    <span
                      key={i}
                      className="fiesta-gloss rounded-lg border-2 border-[#221C1A] px-2 py-0.5 text-xs font-black text-[#221C1A]"
                      style={{ backgroundColor: DICE_MULTS[d.tier].color }}
                    >
                      {d.tier} x{d.mult}
                    </span>
                  ))}
                </div>
                <div className="mb-3 font-fiesta text-sm font-bold text-[#9333EA]">
                  TOTAL LUCK ROLL: x{formatNumber(hatchReveal.totalLuck)}!
                </div>

                {/* Escalating scale emblem based on size tier */}
                <div
                  className="fiesta-gloss mx-auto mb-3 flex items-center justify-center rounded-3xl border-[4px] border-[#221C1A] shadow-[0_6px_0_#221C1A]"
                  style={{
                    width: hatchReveal.sizeTier === 'Colossal' || hatchReveal.sizeTier === 'Gigantic' ? '7.5rem' : hatchReveal.sizeTier === 'Normal' ? '5.75rem' : '6.6rem',
                    height: hatchReveal.sizeTier === 'Colossal' || hatchReveal.sizeTier === 'Gigantic' ? '7.5rem' : hatchReveal.sizeTier === 'Normal' ? '5.75rem' : '6.6rem',
                    backgroundColor: TROPHIES_BY_ID[hatchReveal.trophyId]?.primaryColor ?? '#FFD12A',
                  }}
                >
                  <Crown className="h-12 w-12 text-white drop-shadow" />
                </div>

                <div className="mb-2 flex flex-wrap items-center justify-center gap-1.5">
                  <span
                    className="fiesta-gloss rounded-lg border-2 border-[#221C1A] px-2.5 py-0.5 text-xs font-black text-[#221C1A]"
                    style={{ backgroundColor: RARITIES[hatchReveal.rarity].color }}
                  >
                    {hatchReveal.rarity.toUpperCase()}
                  </span>
                  {hatchReveal.variantId !== 'Normal' && (
                    <span
                      className="fiesta-gloss rounded-lg border-2 border-[#221C1A] px-2.5 py-0.5 text-xs font-black text-[#221C1A]"
                      style={{ backgroundColor: TROPHY_VARIANTS[hatchReveal.variantId].color }}
                    >
                      {TROPHY_VARIANTS[hatchReveal.variantId].label.toUpperCase()}
                    </span>
                  )}
                  {hatchReveal.sizeTier !== 'Normal' && (
                    <span
                      className={`rounded-lg border-2 border-[#221C1A] px-2.5 py-0.5 text-xs font-black ${
                        hatchReveal.sizeTier === 'Colossal'
                          ? 'colossal-rainbow text-stroke-dark'
                          : 'fiesta-gloss text-[#221C1A]'
                      }`}
                      style={
                        hatchReveal.sizeTier === 'Colossal'
                          ? undefined
                          : { backgroundColor: SIZE_TIERS[hatchReveal.sizeTier].color }
                      }
                    >
                      {SIZE_TIERS[hatchReveal.sizeTier].label.toUpperCase()}
                    </span>
                  )}
                </div>

                <h2 className="font-fiesta text-3xl font-bold text-[#221C1A]">{hatchReveal.trophyName}</h2>
                <p className="mt-1 text-xs font-extrabold text-[#6B5B4F]">
                  From {hatchReveal.biomeName} ({hatchReveal.source})
                </p>
                <div className="fiesta-gloss mt-3 rounded-2xl border-[3px] border-[#221C1A] bg-[#ECFCCB] py-2 font-fiesta text-xl font-bold text-[#15803D]">
                  +{formatPhpPerSec(hatchReveal.phpPerSec)}
                </div>
                {hatchReveal.bonusPhp && (
                  <div className="mt-1.5 text-xs font-black text-[#D97706]">
                    +{formatPhp(hatchReveal.bonusPhp)} Range Bonus!
                  </div>
                )}
                {hatchReveal.newlyUnlockedTrail && (
                  <div className="fiesta-gloss mt-2 rounded-xl border-2 border-[#221C1A] bg-[#FFD12A] px-3 py-1.5 text-xs font-black text-[#221C1A]">
                    BIOME COMPLETE! NEW TRAIL UNLOCKED!
                  </div>
                )}

                <button
                  type="button"
                  onClick={onDismissHatch}
                  className="fiesta-btn mt-5 flex w-full items-center justify-center gap-2 rounded-2xl border-[3px] border-[#221C1A] bg-[#22C55E] py-3 font-fiesta text-lg font-bold text-white text-stroke-dark"
                >
                  <Check className="h-5 w-5" />
                  AWESOME!
                </button>
              </div>
            </div>
          )}
        </div>
      )}
    </>
  );
};
