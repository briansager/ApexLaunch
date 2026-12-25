import { useCallback, useEffect, useMemo, useRef, useState } from 'react';
import {
  BAHAY_STAGES,
  BIOME_ORDER,
  BIOMES,
  BiomeId,
  computeTrophyRatePerSec,
  DiceTier,
  DUMMY_STAGES,
  formatPhp,
  GACHA_CRATES,
  GachaCrateId,
  GAME_PROGRESSION,
  GAME_PROGRESSION_ORDER,
  GEAR_BY_ID,
  GEAR_LIST,
  getBiomeForDist,
  getGameStatTier,
  getMaxRangeStuds,
  LOT_STORAGE_MAX_MINUTES,
  PEN_SLOT_TIERS,
  pickBiomeTrophyWithLuck,
  ProgressionGameId,
  RARITIES,
  RARITY_ORDER,
  RarityTier,
  rollDiceForGear,
  rollSizeTierWithLuck,
  rollVariantWithLuck,
  SHOP_ITEMS,
  ShopItemId,
  SizeTierId,
  STARTER_BARYA,
  TROPHIES_BY_ID,
  TROPHIES_LIST,
  TROPHY_VARIANTS,
  TrophyVariantId,
} from '../config/gameConfig';
import { soundEngine } from './soundEngine';

export interface TrophyInstance {
  uid: string;
  trophyId: string;
  variantId: TrophyVariantId;
  sizeTier: SizeTierId;
  phpPerSec: number;
  equippedSlot: number | null;
}

export interface GameStatEntry {
  level: number;
  statValue: number;
  hits: number;
  bestStreak: number;
  reachMult: number;
  reachLabel: string;
}

export interface HatchRevealResult {
  trophyId: string;
  trophyName: string;
  rarity: RarityTier;
  variantId: TrophyVariantId;
  sizeTier: SizeTierId;
  phpPerSec: number;
  diceResults: Array<{ tier: DiceTier; mult: number }>;
  totalLuck: number;
  biomeName: string;
  source: 'Range' | 'Palayok';
  bonusPhp?: number;
  newlyUnlockedTrail?: string | null;
}

export interface ToastMessage {
  id: number;
  text: string;
  color: string;
}

export interface PlayerState {
  barya: number;
  throwPower: number;
  ownedCosmetics: Record<string, boolean>;
  equippedCosmetics: Record<string, boolean>;
  ownedGear: Record<string, boolean>;
  equippedGearId: string;
  dummyStage: number;
  penSlotTier: number;
  houseStage: number;
  lotStoredPhp: number;
  unlockedTrails: Record<string, boolean>;
  equippedTrailId: string | null;
  trophyInstances: TrophyInstance[];
  discoveredTrophies: Record<string, boolean>;
  unlockedGames: Record<ProgressionGameId, boolean>;
  gameStats: Record<ProgressionGameId, GameStatEntry>;
  uidCounter: number;
}

const STORAGE_KEY = 'barangay_fiesta_save_v1';

function createInitialStats(): Record<ProgressionGameId, GameStatEntry> {
  const make = (id: ProgressionGameId): GameStatEntry => {
    const { current } = getGameStatTier(id, 0);
    return {
      level: current.level,
      statValue: 0,
      hits: 0,
      bestStreak: 0,
      reachMult: current.reachMult,
      reachLabel: current.reachLabel,
    };
  };
  return {
    TumbangPreso: make('TumbangPreso'),
    HampasPalayok: make('HampasPalayok'),
    LuksongTinik: make('LuksongTinik'),
    PaloSebo: make('PaloSebo'),
    OpenRange: make('OpenRange'),
  };
}

function createDefaultState(): PlayerState {
  return {
    barya: STARTER_BARYA,
    throwPower: 0,
    ownedCosmetics: {},
    equippedCosmetics: {},
    ownedGear: { KawayanTirador: true },
    equippedGearId: 'KawayanTirador',
    dummyStage: 1,
    penSlotTier: 1,
    houseStage: 1,
    lotStoredPhp: 0,
    unlockedTrails: {},
    equippedTrailId: null,
    trophyInstances: [],
    discoveredTrophies: {},
    unlockedGames: {
      TumbangPreso: true,
      HampasPalayok: false,
      LuksongTinik: false,
      PaloSebo: false,
      OpenRange: false,
    },
    gameStats: createInitialStats(),
    uidCounter: 1,
  };
}

function loadSavedState(): PlayerState {
  try {
    const raw = localStorage.getItem(STORAGE_KEY);
    if (!raw) return createDefaultState();
    const parsed = JSON.parse(raw) as Partial<PlayerState>;
    const base = createDefaultState();
    return {
      ...base,
      ...parsed,
      ownedGear: { KawayanTirador: true, ...(parsed.ownedGear ?? {}) },
      unlockedGames: { ...base.unlockedGames, ...(parsed.unlockedGames ?? {}) },
      gameStats: { ...base.gameStats, ...(parsed.gameStats ?? {}) },
    };
  } catch {
    return createDefaultState();
  }
}

function computeTrailBonus(equippedTrailId: string | null): number {
  if (!equippedTrailId) return 0;
  for (const bid of BIOME_ORDER) {
    const b = BIOMES[bid];
    if (b.trailId === equippedTrailId || b.id === equippedTrailId) return b.trailBonus;
  }
  return 0;
}

export function computeLotPhpPerSec(state: PlayerState): number {
  const stageDef = BAHAY_STAGES[state.houseStage - 1] ?? BAHAY_STAGES[0];
  let trophyRate = 0;
  for (const inst of state.trophyInstances) {
    if (inst.equippedSlot !== null) trophyRate += inst.phpPerSec;
  }
  if (trophyRate <= 0) return 0;
  const trailBonus = computeTrailBonus(state.equippedTrailId);
  return Math.max(1, Math.round(trophyRate * stageDef.incomeMult * (1 + trailBonus)));
}

function findFreePenSlot(instances: TrophyInstance[], maxSlots: number): number | null {
  const used = new Set<number>();
  for (const inst of instances) {
    if (inst.equippedSlot !== null) used.add(inst.equippedSlot);
  }
  for (let s = 1; s <= maxSlots; s++) {
    if (!used.has(s)) return s;
  }
  return null;
}

function checkTrailUnlock(
  discovered: Record<string, boolean>,
  unlockedTrails: Record<string, boolean>,
  biomeId: BiomeId
): string | null {
  const biome = BIOMES[biomeId];
  if (!biome || unlockedTrails[biome.trailId]) return null;
  const allFound = biome.trophyIds.every((tid) => discovered[tid]);
  if (allFound) {
    return biome.trailId;
  }
  return null;
}

export function useGameStore() {
  const [state, setState] = useState<PlayerState>(loadSavedState);
  const [toasts, setToasts] = useState<ToastMessage[]>([]);
  const [hatchReveal, setHatchReveal] = useState<HatchRevealResult | null>(null);
  const toastIdRef = useRef(1);

  const pushToast = useCallback((text: string, color = '#FFD12A') => {
    const id = toastIdRef.current++;
    setToasts((prev) => [...prev.slice(-3), { id, text, color }]);
    window.setTimeout(() => {
      setToasts((prev) => prev.filter((t) => t.id !== id));
    }, 3200);
  }, []);

  // Persist save to localStorage
  useEffect(() => {
    try {
      localStorage.setItem(STORAGE_KEY, JSON.stringify(state));
    } catch {
      // ignore quota errors
    }
  }, [state]);

  // Passive Bahay yard Php/s accumulator
  useEffect(() => {
    const timer = window.setInterval(() => {
      setState((prev) => {
        const rate = computeLotPhpPerSec(prev);
        if (rate <= 0) return prev;
        const maxStored = rate * 60 * LOT_STORAGE_MAX_MINUTES;
        if (prev.lotStoredPhp >= maxStored) return prev;
        return {
          ...prev,
          lotStoredPhp: Math.min(maxStored, prev.lotStoredPhp + rate),
        };
      });
    }, 1000);
    return () => clearInterval(timer);
  }, []);

  const derived = useMemo(() => {
    const stageDef = BAHAY_STAGES[state.houseStage - 1] ?? BAHAY_STAGES[0];
    const gearDef = GEAR_BY_ID[state.equippedGearId] ?? GEAR_LIST[0];
    const dummyDef = DUMMY_STAGES[state.dummyStage - 1] ?? DUMMY_STAGES[0];
    const penDef = PEN_SLOT_TIERS[state.penSlotTier - 1] ?? PEN_SLOT_TIERS[0];
    const maxRange = getMaxRangeStuds(state.throwPower, stageDef.bonusRange + gearDef.rangeBonus);
    const lotPhpPerSec = computeLotPhpPerSec(state);
    const equippedPenCount = state.trophyInstances.filter((t) => t.equippedSlot !== null).length;
    const discoveredCount = Object.keys(state.discoveredTrophies).filter((k) => state.discoveredTrophies[k]).length;

    return {
      stageDef,
      gearDef,
      dummyDef,
      penDef,
      maxRange,
      lotPhpPerSec,
      equippedPenCount,
      maxPenSlots: penDef.slots,
      discoveredCount,
      totalFolklore: TROPHIES_LIST.length,
    };
  }, [state]);

  const awardMinigameWin = useCallback(
    (gameId: ProgressionGameId, basePhp: number, streak = 1) => {
      soundEngine.playCoin();
      let unlockedMsg: string | null = null;
      let earned = basePhp;

      setState((prev) => {
        const stats = { ...prev.gameStats };
        const entry = { ...stats[gameId] };
        entry.hits += 1;
        entry.bestStreak = Math.max(entry.bestStreak, streak);
        const statGain = gameId === 'PaloSebo' ? 18 : 12;
        entry.statValue += statGain;
        const { current } = getGameStatTier(gameId, entry.statValue);
        entry.level = current.level;
        entry.reachMult = current.reachMult;
        entry.reachLabel = current.reachLabel;
        stats[gameId] = entry;

        const goldMult = prev.equippedCosmetics.GoldenTsinelas ? 1.15 : 1.0;
        const streakMult = 1 + Math.min(streak - 1, 8) * 0.15;
        earned = Math.max(10, Math.round(basePhp * current.mult * goldMult * streakMult));

        const unlockedGames = { ...prev.unlockedGames };
        for (const gid of GAME_PROGRESSION_ORDER) {
          if (!unlockedGames[gid]) {
            const prog = GAME_PROGRESSION[gid];
            if (
              prog.prevGameId &&
              unlockedGames[prog.prevGameId] &&
              prog.prevMilestoneTarget !== null &&
              stats[prog.prevGameId].hits >= prog.prevMilestoneTarget
            ) {
              unlockedGames[gid] = true;
              unlockedMsg = `UNLOCKED ${prog.title}!`;
            }
          }
        }

        return {
          ...prev,
          barya: prev.barya + earned,
          throwPower: gameId === 'TumbangPreso' ? prev.throwPower + 6 : prev.throwPower + 3,
          gameStats: stats,
          unlockedGames,
        };
      });

      pushToast(`+${formatPhp(earned)} (${GAME_PROGRESSION[gameId].title})`, GAME_PROGRESSION[gameId].accentColor);
      if (unlockedMsg) {
        soundEngine.playFanfare();
        pushToast(unlockedMsg, '#2DF5D8');
      }
      return earned;
    },
    [pushToast]
  );

  const trainOnDummy = useCallback(
    (isBonusTap = false) => {
      soundEngine.playThrow();
      let gainOut = 5;
      setState((prev) => {
        const dummy = DUMMY_STAGES[prev.dummyStage - 1] ?? DUMMY_STAGES[0];
        const stage = BAHAY_STAGES[prev.houseStage - 1] ?? BAHAY_STAGES[0];
        const gain = Math.max(1, Math.round(dummy.gainPerShot * (isBonusTap ? 2 : 1) * stage.trainMult));
        gainOut = gain;
        const newPower = Math.min(999999, prev.throwPower + gain);
        const stats = { ...prev.gameStats };
        const tp = { ...stats.TumbangPreso };
        if (newPower > tp.statValue) {
          tp.statValue = newPower;
          const { current } = getGameStatTier('TumbangPreso', tp.statValue);
          tp.level = current.level;
          tp.reachMult = current.reachMult;
          tp.reachLabel = current.reachLabel;
          stats.TumbangPreso = tp;
        }
        const or = { ...stats.OpenRange };
        if (newPower > or.statValue) {
          or.statValue = newPower;
          const { current } = getGameStatTier('OpenRange', or.statValue);
          or.level = current.level;
          or.reachMult = current.reachMult;
          or.reachLabel = current.reachLabel;
          stats.OpenRange = or;
        }
        return { ...prev, throwPower: newPower, gameStats: stats };
      });
      pushToast(`+${gainOut} Throw Power!`, isBonusTap ? '#FFD12A' : '#A3BE4C');
    },
    [pushToast]
  );

  const fireRangeShot = useCallback(
    (distStuds: number) => {
      const stageDef = BAHAY_STAGES[state.houseStage - 1] ?? BAHAY_STAGES[0];
      const gearDef = GEAR_BY_ID[state.equippedGearId] ?? GEAR_LIST[0];
      const maxRange = getMaxRangeStuds(state.throwPower, stageDef.bonusRange + gearDef.rangeBonus);
      const effectiveDist = Math.min(distStuds, maxRange);
      const biome = getBiomeForDist(effectiveDist);

      const { diceResults, totalLuck } = rollDiceForGear(state.equippedGearId);
      const sizeTier = rollSizeTierWithLuck(totalLuck, stageDef.luckBonus);
      const variant = rollVariantWithLuck(totalLuck, stageDef.luckBonus);
      const trophy = pickBiomeTrophyWithLuck(biome, totalLuck);
      const phpPerSec = computeTrophyRatePerSec(trophy.id, sizeTier.id, variant.id, 1);
      const rangeBonusPhp = Math.max(15, Math.round(biome.index * biome.index * 25 * (1 + effectiveDist / 100)));

      let newlyUnlockedTrail: string | null = null;
      setState((prev) => {
        const maxSlots = (PEN_SLOT_TIERS[prev.penSlotTier - 1] ?? PEN_SLOT_TIERS[0]).slots;
        const freeSlot = findFreePenSlot(prev.trophyInstances, maxSlots);
        const uid = `tr_${prev.uidCounter}`;
        const inst: TrophyInstance = {
          uid,
          trophyId: trophy.id,
          variantId: variant.id,
          sizeTier: sizeTier.id,
          phpPerSec,
          equippedSlot: freeSlot,
        };
        const discovered = { ...prev.discoveredTrophies, [trophy.id]: true };
        const unlockedTrails = { ...prev.unlockedTrails };
        newlyUnlockedTrail = checkTrailUnlock(discovered, unlockedTrails, biome.id);
        if (newlyUnlockedTrail) unlockedTrails[newlyUnlockedTrail] = true;

        const stats = { ...prev.gameStats };
        const or = { ...stats.OpenRange };
        or.hits += 1;
        or.statValue = Math.max(or.statValue + Math.max(5, Math.floor(effectiveDist / 10)), prev.throwPower);
        const { current } = getGameStatTier('OpenRange', or.statValue);
        or.level = current.level;
        or.reachMult = current.reachMult;
        or.reachLabel = current.reachLabel;
        stats.OpenRange = or;

        return {
          ...prev,
          barya: prev.barya + rangeBonusPhp,
          trophyInstances: [...prev.trophyInstances, inst],
          discoveredTrophies: discovered,
          unlockedTrails,
          gameStats: stats,
          uidCounter: prev.uidCounter + 1,
        };
      });

      soundEngine.playFanfare();
      setHatchReveal({
        trophyId: trophy.id,
        trophyName: trophy.name,
        rarity: trophy.rarity,
        variantId: variant.id,
        sizeTier: sizeTier.id,
        phpPerSec,
        diceResults,
        totalLuck,
        biomeName: biome.name,
        source: 'Range',
        bonusPhp: rangeBonusPhp,
        newlyUnlockedTrail,
      });
    },
    [state.houseStage, state.equippedGearId, state.throwPower]
  );

  const openPalayokCrate = useCallback(
    (crateId: GachaCrateId) => {
      const crate = GACHA_CRATES[crateId];
      if (!crate) return;
      if (state.barya < crate.price) {
        soundEngine.playMiss();
        pushToast(`Need ${formatPhp(crate.price - state.barya)} more!`, '#EF4444');
        return;
      }

      // Roll rarity from crate odds
      const totalOdds = Object.values(crate.odds).reduce((a, b) => a + b, 0);
      let roll = Math.random() * totalOdds;
      let chosenRarity: RarityTier = 'Common';
      for (const r of RARITY_ORDER) {
        roll -= crate.odds[r] || 0;
        if (roll <= 0) {
          chosenRarity = r;
          break;
        }
      }

      const pool = TROPHIES_LIST.filter((t) => t.rarity === chosenRarity);
      const trophy = pool[Math.floor(Math.random() * pool.length)] ?? TROPHIES_LIST[0];
      const stageDef = BAHAY_STAGES[state.houseStage - 1] ?? BAHAY_STAGES[0];
      const { diceResults, totalLuck } = rollDiceForGear(state.equippedGearId);
      const sizeTier = rollSizeTierWithLuck(totalLuck, stageDef.luckBonus);
      const variant = rollVariantWithLuck(totalLuck, stageDef.luckBonus);
      const phpPerSec = computeTrophyRatePerSec(trophy.id, sizeTier.id, variant.id, 1);

      let newlyUnlockedTrail: string | null = null;
      setState((prev) => {
        if (prev.barya < crate.price) return prev;
        const maxSlots = (PEN_SLOT_TIERS[prev.penSlotTier - 1] ?? PEN_SLOT_TIERS[0]).slots;
        const freeSlot = findFreePenSlot(prev.trophyInstances, maxSlots);
        const uid = `tr_${prev.uidCounter}`;
        const inst: TrophyInstance = {
          uid,
          trophyId: trophy.id,
          variantId: variant.id,
          sizeTier: sizeTier.id,
          phpPerSec,
          equippedSlot: freeSlot,
        };
        const discovered = { ...prev.discoveredTrophies, [trophy.id]: true };
        const unlockedTrails = { ...prev.unlockedTrails };
        newlyUnlockedTrail = checkTrailUnlock(discovered, unlockedTrails, trophy.biomeId);
        if (newlyUnlockedTrail) unlockedTrails[newlyUnlockedTrail] = true;

        return {
          ...prev,
          barya: prev.barya - crate.price,
          trophyInstances: [...prev.trophyInstances, inst],
          discoveredTrophies: discovered,
          unlockedTrails,
          uidCounter: prev.uidCounter + 1,
        };
      });

      soundEngine.playSmash();
      setHatchReveal({
        trophyId: trophy.id,
        trophyName: trophy.name,
        rarity: trophy.rarity,
        variantId: variant.id,
        sizeTier: sizeTier.id,
        phpPerSec,
        diceResults,
        totalLuck,
        biomeName: BIOMES[trophy.biomeId].name,
        source: 'Palayok',
        newlyUnlockedTrail,
      });
    },
    [state.barya, state.houseStage, state.equippedGearId, pushToast]
  );

  const buyOrToggleCosmetic = useCallback(
    (itemId: ShopItemId) => {
      const def = SHOP_ITEMS.find((i) => i.id === itemId);
      if (!def) return;
      if (state.ownedCosmetics[itemId]) {
        soundEngine.playClick();
        setState((prev) => ({
          ...prev,
          equippedCosmetics: {
            ...prev.equippedCosmetics,
            [itemId]: !prev.equippedCosmetics[itemId],
          },
        }));
        pushToast(
          state.equippedCosmetics[itemId] ? `Unequipped ${def.name}` : `Equipped ${def.name}!`,
          def.accentColor
        );
        return;
      }
      if (state.barya < def.price) {
        soundEngine.playMiss();
        pushToast(`Need ${formatPhp(def.price - state.barya)} more!`, '#EF4444');
        return;
      }
      soundEngine.playFanfare();
      setState((prev) => ({
        ...prev,
        barya: prev.barya - def.price,
        ownedCosmetics: { ...prev.ownedCosmetics, [itemId]: true },
        equippedCosmetics: { ...prev.equippedCosmetics, [itemId]: true },
      }));
      pushToast(`Bought & equipped ${def.name}!`, def.accentColor);
    },
    [state.ownedCosmetics, state.equippedCosmetics, state.barya, pushToast]
  );

  const buyOrEquipGear = useCallback(
    (gearId: string) => {
      const gear = GEAR_BY_ID[gearId];
      if (!gear) return;
      if (state.ownedGear[gearId]) {
        soundEngine.playClick();
        setState((prev) => ({ ...prev, equippedGearId: gearId }));
        pushToast(`Equipped ${gear.name}!`, gear.primaryColor);
        return;
      }
      if (state.barya < gear.cost) {
        soundEngine.playMiss();
        pushToast(`Need ${formatPhp(gear.cost - state.barya)} more!`, '#EF4444');
        return;
      }
      soundEngine.playFanfare();
      setState((prev) => ({
        ...prev,
        barya: prev.barya - gear.cost,
        ownedGear: { ...prev.ownedGear, [gearId]: true },
        equippedGearId: gearId,
      }));
      pushToast(`Unlocked ${gear.name}!`, RARITIES[gear.rarity].color);
    },
    [state.ownedGear, state.barya, pushToast]
  );

  const upgradeBahay = useCallback(() => {
    const nextStage = BAHAY_STAGES[state.houseStage];
    if (!nextStage) {
      pushToast('Your Grand Filipino Villa is MAX level!', '#FFD12A');
      return;
    }
    if (state.barya < nextStage.cost) {
      soundEngine.playMiss();
      pushToast(`Need ${formatPhp(nextStage.cost - state.barya)} more!`, '#EF4444');
      return;
    }
    soundEngine.playFanfare();
    setState((prev) => ({
      ...prev,
      barya: prev.barya - nextStage.cost,
      houseStage: nextStage.stage,
    }));
    pushToast(`Upgraded to ${nextStage.name}!`, nextStage.accentColor);
  }, [state.houseStage, state.barya, pushToast]);

  const upgradeDummy = useCallback(() => {
    const nextDummy = DUMMY_STAGES[state.dummyStage];
    if (!nextDummy) {
      pushToast('Training Dummy is MAX stage!', '#2DF5D8');
      return;
    }
    if (state.barya < nextDummy.cost) {
      soundEngine.playMiss();
      pushToast(`Need ${formatPhp(nextDummy.cost - state.barya)} more!`, '#EF4444');
      return;
    }
    soundEngine.playFanfare();
    setState((prev) => ({
      ...prev,
      barya: prev.barya - nextDummy.cost,
      dummyStage: nextDummy.stage,
    }));
    pushToast(`Upgraded to ${nextDummy.name}! (+${nextDummy.gainPerShot} Power/tap)`, nextDummy.color);
  }, [state.dummyStage, state.barya, pushToast]);

  const upgradePenSlots = useCallback(() => {
    const nextTier = PEN_SLOT_TIERS[state.penSlotTier];
    if (!nextTier) {
      pushToast('Yard Pen is at MAX 16 slots!', '#FFD12A');
      return;
    }
    if (state.barya < nextTier.cost) {
      soundEngine.playMiss();
      pushToast(`Need ${formatPhp(nextTier.cost - state.barya)} more!`, '#EF4444');
      return;
    }
    soundEngine.playFanfare();
    setState((prev) => ({
      ...prev,
      barya: prev.barya - nextTier.cost,
      penSlotTier: nextTier.tier,
    }));
    pushToast(`Expanded Folklore Yard to ${nextTier.slots} slots!`, '#22C55E');
  }, [state.penSlotTier, state.barya, pushToast]);

  const unlockGame = useCallback(
    (gameId: ProgressionGameId) => {
      if (state.unlockedGames[gameId]) return true;
      const prog = GAME_PROGRESSION[gameId];
      if (prog.prevGameId && !state.unlockedGames[prog.prevGameId]) {
        soundEngine.playMiss();
        pushToast(`Unlock ${GAME_PROGRESSION[prog.prevGameId].title} first!`, '#EF4444');
        return false;
      }
      const milestoneMet =
        !prog.prevGameId ||
        (prog.prevMilestoneTarget !== null && state.gameStats[prog.prevGameId].hits >= prog.prevMilestoneTarget);
      if (milestoneMet) {
        soundEngine.playFanfare();
        setState((prev) => ({
          ...prev,
          unlockedGames: { ...prev.unlockedGames, [gameId]: true },
        }));
        pushToast(`Unlocked ${prog.title}!`, prog.accentColor);
        return true;
      }
      if (state.barya < prog.unlockCost) {
        soundEngine.playMiss();
        pushToast(
          `Need ${formatPhp(prog.unlockCost - state.barya)} more (or ${prog.prevMilestoneLabel})!`,
          '#EF4444'
        );
        return false;
      }
      soundEngine.playFanfare();
      setState((prev) => ({
        ...prev,
        barya: prev.barya - prog.unlockCost,
        unlockedGames: { ...prev.unlockedGames, [gameId]: true },
      }));
      pushToast(`Unlocked ${prog.title}!`, prog.accentColor);
      return true;
    },
    [state.unlockedGames, state.gameStats, state.barya, pushToast]
  );

  const collectLotIncome = useCallback(() => {
    if (state.lotStoredPhp < 1) {
      pushToast('No yard Php ready to collect yet — place Folklore in your yard!', '#A8B0BA');
      return;
    }
    const collected = Math.floor(state.lotStoredPhp);
    soundEngine.playCoin();
    setState((prev) => ({
      ...prev,
      barya: prev.barya + Math.floor(prev.lotStoredPhp),
      lotStoredPhp: 0,
    }));
    pushToast(`Collected +${formatPhp(collected)} from your Bahay Yard!`, '#22C55E');
  }, [state.lotStoredPhp, pushToast]);

  const toggleTrophyInYard = useCallback(
    (uid: string) => {
      soundEngine.playClick();
      setState((prev) => {
        const maxSlots = (PEN_SLOT_TIERS[prev.penSlotTier - 1] ?? PEN_SLOT_TIERS[0]).slots;
        const target = prev.trophyInstances.find((t) => t.uid === uid);
        if (!target) return prev;
        if (target.equippedSlot !== null) {
          return {
            ...prev,
            trophyInstances: prev.trophyInstances.map((t) =>
              t.uid === uid ? { ...t, equippedSlot: null } : t
            ),
          };
        }
        const freeSlot = findFreePenSlot(prev.trophyInstances, maxSlots);
        if (freeSlot === null) {
          pushToast(`Yard is full (${maxSlots}/${maxSlots})! Upgrade Pen Size or pick one up.`, '#EF4444');
          return prev;
        }
        return {
          ...prev,
          trophyInstances: prev.trophyInstances.map((t) =>
            t.uid === uid ? { ...t, equippedSlot: freeSlot } : t
          ),
        };
      });
    },
    [pushToast]
  );

  const sellTrophy = useCallback(
    (uid: string) => {
      const target = state.trophyInstances.find((t) => t.uid === uid);
      if (!target) return;
      const sellValue = Math.max(25, target.phpPerSec * 15);
      soundEngine.playCoin();
      setState((prev) => ({
        ...prev,
        barya: prev.barya + sellValue,
        trophyInstances: prev.trophyInstances.filter((t) => t.uid !== uid),
      }));
      const def = TROPHIES_BY_ID[target.trophyId];
      pushToast(`Sold ${def?.name ?? 'Folklore'} for +${formatPhp(sellValue)}!`, '#FFD12A');
    },
    [state.trophyInstances, pushToast]
  );

  const equipBestTrophies = useCallback(() => {
    soundEngine.playFanfare();
    setState((prev) => {
      const maxSlots = (PEN_SLOT_TIERS[prev.penSlotTier - 1] ?? PEN_SLOT_TIERS[0]).slots;
      const sorted = [...prev.trophyInstances].sort((a, b) => b.phpPerSec - a.phpPerSec);
      const topIds = new Map<string, number>();
      sorted.slice(0, maxSlots).forEach((inst, idx) => topIds.set(inst.uid, idx + 1));
      return {
        ...prev,
        trophyInstances: prev.trophyInstances.map((t) => ({
          ...t,
          equippedSlot: topIds.get(t.uid) ?? null,
        })),
      };
    });
    pushToast('Equipped your highest-earning Folklore in the yard!', '#22C55E');
  }, [pushToast]);

  const equipTrail = useCallback(
    (biomeId: BiomeId) => {
      const biome = BIOMES[biomeId];
      if (!biome || !state.unlockedTrails[biome.trailId]) return;
      soundEngine.playClick();
      setState((prev) => ({
        ...prev,
        equippedTrailId: prev.equippedTrailId === biome.trailId ? null : biome.trailId,
      }));
      pushToast(`Toggled ${biome.trailName}!`, biome.trailColor);
    },
    [state.unlockedTrails, pushToast]
  );

  const addQaBonus = useCallback(() => {
    soundEngine.playFanfare();
    setState((prev) => ({
      ...prev,
      barya: Math.min(1e24, prev.barya + Math.max(50000, prev.barya * 5)),
    }));
    pushToast('Fiesta Bonus Php added!', '#C026D3');
  }, [pushToast]);

  const dismissHatchReveal = useCallback(() => setHatchReveal(null), []);

  return {
    state,
    derived,
    toasts,
    hatchReveal,
    dismissHatchReveal,
    pushToast,
    awardMinigameWin,
    trainOnDummy,
    fireRangeShot,
    openPalayokCrate,
    buyOrToggleCosmetic,
    buyOrEquipGear,
    upgradeBahay,
    upgradeDummy,
    upgradePenSlots,
    unlockGame,
    collectLotIncome,
    toggleTrophyInYard,
    sellTrophy,
    equipBestTrophies,
    equipTrail,
    addQaBonus,
  };
}
