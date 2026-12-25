// Shared configuration for BARANGAY FIESTA! ("Laro ng Lahi")
// Ported from GameConfig.luau with all 80 Filipino Folklore creatures,
// 21 progressive launchers, 10 biomes, 5 sequential games, 4 Bahay stages,
// 6 Dummy tiers, 7 Pen slot tiers, 5 Gacha Palayok crates, and live Odds Calculator.

export type MinigameId = 'PaloSebo' | 'TumbangPreso' | 'LuksongTinik' | 'HampasPalayok';
export type ProgressionGameId = MinigameId | 'OpenRange';
export type RarityTier = 'Common' | 'Uncommon' | 'Rare' | 'Epic' | 'Legendary' | 'Mythic' | 'Celestial';
export type ShopItemId =
  | 'RainbowTrail'
  | 'GoldenTsinelas'
  | 'FiestaSalakot'
  | 'TurboBoots'
  | 'MythicFiestaAura'
  | 'CelestialBituinCrown';
export type GachaCrateId =
  | 'CommonPalayok'
  | 'GoldenPalayok'
  | 'RoyalPalayok'
  | 'MythicPalayok'
  | 'CelestialPalayok';
export type TrophyVariantId = 'Normal' | 'Silver' | 'Golden' | 'Crystal' | 'Bathala';
export type TrophySetId = 'StreetGames' | 'FiestaIcons' | 'AlamatLegends';
export type MoveStyle = 'hop' | 'stride' | 'fly' | 'float';
export type DiceTier = 'Wood' | 'Bronze' | 'Silver' | 'Gold' | 'Diamond' | 'Mythic' | 'Celestial';
export type SizeTierId = 'Normal' | 'Big' | 'Large' | 'Huge' | 'Massive' | 'Gigantic' | 'Colossal';
export type BiomeTab = 'World' | 'Mystery' | 'Special';
export type BiomeId =
  | 'BarangayYard'
  | 'Palengke'
  | 'FiestaPlaza'
  | 'RiceTerraces'
  | 'MayonRidge'
  | 'ChocolateHills'
  | 'EnchantedForest'
  | 'PearlSea'
  | 'MythicDiwata'
  | 'BathalaSky';

export interface Vec3 {
  x: number;
  y: number;
  z: number;
}

export interface RarityDef {
  id: RarityTier;
  label: string;
  color: string;
  multiplier: number;
  announcement: string;
}

export interface MinigameDef {
  id: MinigameId;
  title: string;
  subtitle: string;
  actionVerb: string;
  tag: string;
  rewardRangeText: string;
  accentColor: string;
  centerPos: Vec3;
  entryPadPos: Vec3;
  baseReward: number;
  maxRewardPerCall: number;
}

export interface ShopItemDef {
  id: ShopItemId;
  name: string;
  description: string;
  price: number;
  rarity: RarityTier;
  accentColor: string;
}

export interface GachaCrateDef {
  id: GachaCrateId;
  name: string;
  price: number;
  accentColor: string;
  oddsSummary: string;
  odds: Record<RarityTier, number>;
}

export interface TrophyVariantDef {
  id: TrophyVariantId;
  label: string;
  multiplier: number;
  scale: number;
  weight: number;
  color: string;
}

export interface SizeTierDef {
  id: SizeTierId;
  label: string;
  mult: number;
  scale: number;
  oddsText: string;
  oddsDenom: number;
  color: string;
}

export interface TrophyDef {
  id: string;
  name: string;
  rarity: RarityTier;
  biomeId: BiomeId;
  setId: TrophySetId;
  basePhpPerSec: number;
  moveStyle: MoveStyle;
  primaryColor: string;
  accentColor: string;
}

export interface BiomeDef {
  id: BiomeId;
  name: string;
  index: number;
  minDist: number;
  maxDist: number;
  requiredRange: number;
  color: string;
  accentColor: string;
  tab: BiomeTab;
  trophyIds: string[];
  trailId: string;
  trailName: string;
  trailBonus: number;
  trailColor: string;
}

export interface DiceMultDef {
  tier: DiceTier;
  minMult: number;
  maxMult: number;
  color: string;
  label: string;
}

export interface GearDef {
  id: string;
  name: string;
  rarity: RarityTier;
  cost: number;
  rangeBonus: number;
  diceSlots: DiceTier[];
  primaryColor: string;
  accentColor: string;
  shapeStyle: 'Slingshot' | 'Blaster' | 'HornCannon' | 'StarCannon' | 'OrnateBow' | 'CelestialRail';
}

export interface DummyStageDef {
  stage: number;
  name: string;
  cost: number;
  gainPerShot: number;
  color: string;
  accentColor: string;
  scale: number;
}

export interface PenSlotTierDef {
  tier: number;
  slots: number;
  cost: number;
  label: string;
}

export interface BahayStageDef {
  stage: number;
  name: string;
  cost: number;
  pedestalSlots: number;
  basePhpPerMin: number;
  incomeMult: number;
  bonusRange: number;
  trainMult: number;
  luckBonus: number;
  perkLabel: string;
  summary: string;
  accentColor: string;
}

export interface GameStatTierDef {
  level: number;
  label: string;
  requiredStat: number;
  mult: number;
  reachMult: number;
  reachLabel: string;
}

export interface GameProgressionDef {
  id: ProgressionGameId;
  order: number;
  title: string;
  subtitle: string;
  accentColor: string;
  unlockCost: number;
  statName: string;
  prevGameId: ProgressionGameId | null;
  prevMilestoneTarget: number | null;
  prevMilestoneLabel: string | null;
  warpPos: Vec3;
  lookAt: Vec3;
  tiers: GameStatTierDef[];
}

export interface MapWaypointDef {
  id: string;
  label: string;
  subtitle: string;
  accentColor: string;
  pos: Vec3;
  lookAt: Vec3;
}

export interface OddsRowDef {
  id: string;
  label: string;
  multText: string;
  color: string;
  avgText: string;
  maxText: string;
  luckyText: string;
}

export interface OddsTableResult {
  gearName: string;
  diceSummary: string;
  avgLuck: number;
  maxLuck: number;
  luckyLuck: number;
  mutations: OddsRowDef[];
  sizes: OddsRowDef[];
}

export const GAME_TITLE = 'BARANGAY FIESTA!';
export const CURRENCY_SYMBOL = 'Php ';
export const STARTER_BARYA = 50;
export const LOT_STORAGE_MAX_MINUTES = 15;

export const COLORS = {
  SunYellow: '#FFD12A',
  FiestaRed: '#EF4444',
  LeafGreen: '#22C55E',
  SkyBlue: '#38BDF8',
  CourtBlue: '#2563EB',
  CourtConcrete: '#DAD4C6',
  DykeConcrete: '#A8A69E',
  RiverBlue: '#2DA8E0',
  Cream: '#FFF8E1',
  WarmWood: '#B47A40',
  Bamboo: '#A3BE4C',
  DarkOutline: '#221C1A',
  White: '#FFFFFF',
};

const NUMBER_SUFFIXES = [
  { threshold: 1e27, suffix: 'Oc' },
  { threshold: 1e24, suffix: 'Sp' },
  { threshold: 1e21, suffix: 'Sx' },
  { threshold: 1e18, suffix: 'Qi' },
  { threshold: 1e15, suffix: 'Qa' },
  { threshold: 1e12, suffix: 'T' },
  { threshold: 1e9, suffix: 'B' },
  { threshold: 1e6, suffix: 'M' },
  { threshold: 1e3, suffix: 'K' },
];

export function formatNumber(n: number): string {
  if (!Number.isFinite(n)) return '0';
  const sign = n < 0 ? '-' : '';
  const absN = Math.abs(n);
  if (absN < 1000) return sign + Math.round(absN).toString();
  for (let i = 0; i < NUMBER_SUFFIXES.length; i++) {
    const entry = NUMBER_SUFFIXES[i];
    if (absN >= entry.threshold) {
      let scaled = absN / entry.threshold;
      if (scaled >= 999.995 && i > 0) {
        const higher = NUMBER_SUFFIXES[i - 1];
        scaled = absN / higher.threshold;
        return sign + scaled.toFixed(2).replace(/\.?0+$/, '') + higher.suffix;
      }
      return sign + scaled.toFixed(2).replace(/\.?0+$/, '') + entry.suffix;
    }
  }
  return sign + Math.round(absN).toString();
}

export function formatPhp(n: number): string {
  return CURRENCY_SYMBOL + formatNumber(n);
}

export function formatPhpPerSec(n: number): string {
  return formatPhp(n) + '/s';
}

export const RARITY_ORDER: RarityTier[] = [
  'Common',
  'Uncommon',
  'Rare',
  'Epic',
  'Legendary',
  'Mythic',
  'Celestial',
];

export const RARITIES: Record<RarityTier, RarityDef> = {
  Common: { id: 'Common', label: 'COMMON', color: '#A8B0BA', multiplier: 1.0, announcement: 'COMMON WIN!' },
  Uncommon: { id: 'Uncommon', label: 'UNCOMMON', color: '#22C55E', multiplier: 1.12, announcement: 'UNCOMMON BONUS!' },
  Rare: { id: 'Rare', label: 'RARE', color: '#38BDF8', multiplier: 1.25, announcement: 'RARE BONUS!' },
  Epic: { id: 'Epic', label: 'EPIC', color: '#A855F7', multiplier: 1.5, announcement: 'EPIC BONUS!' },
  Legendary: { id: 'Legendary', label: 'LEGENDARY', color: '#FFD12A', multiplier: 2.0, announcement: 'LEGENDARY BONUS!' },
  Mythic: { id: 'Mythic', label: 'MYTHIC', color: '#F43F5E', multiplier: 2.75, announcement: 'MYTHIC BONUS!' },
  Celestial: { id: 'Celestial', label: 'CELESTIAL', color: '#2DF5D8', multiplier: 3.5, announcement: 'CELESTIAL JACKPOT!' },
};

export const MINIGAMES: Record<MinigameId, MinigameDef> = {
  TumbangPreso: {
    id: 'TumbangPreso',
    title: 'TUMBANG PRESO',
    subtitle: 'Aim & throw your Tsinelas to knock down the can!',
    actionVerb: 'THROW!',
    tag: 'THROW',
    rewardRangeText: 'Php 25 - 180+',
    accentColor: '#38BDF8',
    centerPos: { x: 52, y: 0, z: 0 },
    entryPadPos: { x: 42, y: 0, z: 0 },
    baseReward: 30,
    maxRewardPerCall: 450,
  },
  HampasPalayok: {
    id: 'HampasPalayok',
    title: 'HAMPAS PALAYOK',
    subtitle: 'Swing when the clay pot crosses the star!',
    actionVerb: 'SWING!',
    tag: 'SMASH',
    rewardRangeText: 'Php 35 - 240+',
    accentColor: '#FFA826',
    centerPos: { x: 38, y: 0, z: 22 },
    entryPadPos: { x: 29, y: 0, z: 22 },
    baseReward: 40,
    maxRewardPerCall: 450,
  },
  LuksongTinik: {
    id: 'LuksongTinik',
    title: 'LUKSONG TINIK',
    subtitle: 'Time your jump to clear the rising bar!',
    actionVerb: 'JUMP!',
    tag: 'JUMP',
    rewardRangeText: 'Php 30 - 260+',
    accentColor: '#22C55E',
    centerPos: { x: 30, y: 0, z: -34 },
    entryPadPos: { x: 20, y: 0, z: -30 },
    baseReward: 35,
    maxRewardPerCall: 450,
  },
  PaloSebo: {
    id: 'PaloSebo',
    title: 'PALO SEBO',
    subtitle: 'Tap fast to climb the greased bamboo pole!',
    actionVerb: 'CLIMB!',
    tag: 'CLIMB',
    rewardRangeText: 'Php 55 - 320+',
    accentColor: '#EF4444',
    centerPos: { x: -30, y: 0, z: -34 },
    entryPadPos: { x: -22, y: 0, z: -28 },
    baseReward: 65,
    maxRewardPerCall: 450,
  },
};

export const SHOP_ITEMS: ShopItemDef[] = [
  {
    id: 'RainbowTrail',
    name: 'Fiesta Rainbow Trail',
    description: 'Leaves a colorful banderitas rainbow ribbon behind you!',
    price: 75,
    rarity: 'Rare',
    accentColor: '#38BDF8',
  },
  {
    id: 'GoldenTsinelas',
    name: 'Golden Tsinelas',
    description: 'Throws a shiny gold slipper & gives +15% Php!',
    price: 120,
    rarity: 'Epic',
    accentColor: '#A855F7',
  },
  {
    id: 'FiestaSalakot',
    name: 'Fiesta Salakot Hat',
    description: 'Classic woven Salakot hat with golden crown!',
    price: 180,
    rarity: 'Legendary',
    accentColor: '#FFD12A',
  },
  {
    id: 'TurboBoots',
    name: 'Turbo Fiesta Boots',
    description: 'Run super fast (+50% speed) around the Barangay!',
    price: 250,
    rarity: 'Legendary',
    accentColor: '#FFD12A',
  },
  {
    id: 'MythicFiestaAura',
    name: 'Mythic Fiesta Aura',
    description: 'Blazing crimson-gold lobby glow & mythic aura ring!',
    price: 420,
    rarity: 'Mythic',
    accentColor: '#F43F5E',
  },
  {
    id: 'CelestialBituinCrown',
    name: 'Celestial Bituin Halo',
    description: 'Radiant starlight halo floating above your character!',
    price: 750,
    rarity: 'Celestial',
    accentColor: '#2DF5D8',
  },
];

export const GACHA_CRATE_ORDER: GachaCrateId[] = [
  'CommonPalayok',
  'GoldenPalayok',
  'RoyalPalayok',
  'MythicPalayok',
  'CelestialPalayok',
];

export const GACHA_CRATES: Record<GachaCrateId, GachaCrateDef> = {
  CommonPalayok: {
    id: 'CommonPalayok',
    name: 'Common Palayok',
    price: 100,
    accentColor: '#C2602E',
    oddsSummary: 'Common 44% · Uncommon 24% · Rare 22% · Epic+ 10%',
    odds: { Common: 44, Uncommon: 24, Rare: 22, Epic: 8, Legendary: 1.8, Mythic: 0.2, Celestial: 0 },
  },
  GoldenPalayok: {
    id: 'GoldenPalayok',
    name: 'Golden Palayok',
    price: 1500,
    accentColor: '#FFD12A',
    oddsSummary: 'Rare 38% · Epic 25% · Legendary 7.5% · Mythic+ 1.5%',
    odds: { Common: 12, Uncommon: 16, Rare: 38, Epic: 25, Legendary: 7.5, Mythic: 1.3, Celestial: 0.2 },
  },
  RoyalPalayok: {
    id: 'RoyalPalayok',
    name: 'Royal Palayok',
    price: 25000,
    accentColor: '#A855F7',
    oddsSummary: 'Rare 22% · Epic 44% · Legendary 26% · Mythic+ 8%',
    odds: { Common: 0, Uncommon: 0, Rare: 22, Epic: 44, Legendary: 26, Mythic: 7, Celestial: 1 },
  },
  MythicPalayok: {
    id: 'MythicPalayok',
    name: 'Mythic Palayok',
    price: 5000000,
    accentColor: '#F43F5E',
    oddsSummary: 'Epic 18% · Legendary 42% · Mythic 32% · Celestial 8%',
    odds: { Common: 0, Uncommon: 0, Rare: 0, Epic: 18, Legendary: 42, Mythic: 32, Celestial: 8 },
  },
  CelestialPalayok: {
    id: 'CelestialPalayok',
    name: 'Celestial Palayok',
    price: 1000000000,
    accentColor: '#2DF5D8',
    oddsSummary: 'Legendary 15% · Mythic 45% · Celestial 40%',
    odds: { Common: 0, Uncommon: 0, Rare: 0, Epic: 0, Legendary: 15, Mythic: 45, Celestial: 40 },
  },
};

export const TROPHY_VARIANT_ORDER: TrophyVariantId[] = ['Normal', 'Silver', 'Golden', 'Crystal', 'Bathala'];

export const TROPHY_VARIANTS: Record<TrophyVariantId, TrophyVariantDef> = {
  Normal: { id: 'Normal', label: 'NORMAL', multiplier: 1.0, scale: 1.0, weight: 62, color: '#D6DCE4' },
  Silver: { id: 'Silver', label: 'SILVER', multiplier: 1.5, scale: 1.05, weight: 20, color: '#CEDAE8' },
  Golden: { id: 'Golden', label: 'GOLDEN', multiplier: 2.5, scale: 1.12, weight: 11, color: '#FFD12A' },
  Crystal: { id: 'Crystal', label: 'CRYSTAL', multiplier: 5.0, scale: 1.2, weight: 5, color: '#70E0FF' },
  Bathala: { id: 'Bathala', label: 'BATHALA', multiplier: 10.0, scale: 1.3, weight: 2, color: '#2DF5D8' },
};

export const SIZE_TIER_ORDER: SizeTierId[] = [
  'Normal',
  'Big',
  'Large',
  'Huge',
  'Massive',
  'Gigantic',
  'Colossal',
];

export const SIZE_TIERS: Record<SizeTierId, SizeTierDef> = {
  Normal: { id: 'Normal', label: 'NORMAL', mult: 1.0, scale: 1.0, oddsText: '1 in 6', oddsDenom: 6, color: '#D6DCE4' },
  Big: { id: 'Big', label: 'BIG', mult: 2.0, scale: 1.22, oddsText: '1 in 31', oddsDenom: 31, color: '#38BDF8' },
  Large: { id: 'Large', label: 'LARGE', mult: 3.0, scale: 1.45, oddsText: '1 in 80', oddsDenom: 80, color: '#A855F7' },
  Huge: { id: 'Huge', label: 'HUGE', mult: 5.0, scale: 1.72, oddsText: '1 in 280', oddsDenom: 280, color: '#FFD12A' },
  Massive: { id: 'Massive', label: 'MASSIVE', mult: 10.0, scale: 2.0, oddsText: '1 in 1,440', oddsDenom: 1440, color: '#F43F5E' },
  Gigantic: { id: 'Gigantic', label: 'GIGANTIC', mult: 25.0, scale: 2.35, oddsText: '1 in 11,400', oddsDenom: 11400, color: '#FF762A' },
  Colossal: { id: 'Colossal', label: 'COLOSSAL', mult: 50.0, scale: 2.75, oddsText: '1 in 34,800', oddsDenom: 34800, color: '#2DF5D8' },
};

export const DICE_MULTS: Record<DiceTier, DiceMultDef> = {
  Wood: { tier: 'Wood', minMult: 1, maxMult: 2, color: '#B47A40', label: 'x1-x2' },
  Bronze: { tier: 'Bronze', minMult: 2, maxMult: 3, color: '#CD7F32', label: 'x2-x3' },
  Silver: { tier: 'Silver', minMult: 2, maxMult: 4, color: '#C6D0DA', label: 'x2-x4' },
  Gold: { tier: 'Gold', minMult: 3, maxMult: 5, color: '#FFD12A', label: 'x3-x5' },
  Diamond: { tier: 'Diamond', minMult: 4, maxMult: 6, color: '#38BDF8', label: 'x4-x6' },
  Mythic: { tier: 'Mythic', minMult: 5, maxMult: 7, color: '#F43F5E', label: 'x5-x7' },
  Celestial: { tier: 'Celestial', minMult: 6, maxMult: 8, color: '#2DF5D8', label: 'x6-x8' },
};

export const GEAR_LIST: GearDef[] = [
  { id: 'KawayanTirador', name: 'Kawayan Tirador', rarity: 'Common', cost: 0, rangeBonus: 0, diceSlots: ['Wood'], primaryColor: '#A3BE4C', accentColor: '#EF4444', shapeStyle: 'Slingshot' },
  { id: 'PalengkeSlingshot', name: 'Palengke Slingshot', rarity: 'Common', cost: 2000, rangeBonus: 10, diceSlots: ['Wood', 'Wood'], primaryColor: '#B47A40', accentColor: '#FFD12A', shapeStyle: 'Slingshot' },
  { id: 'BangaSling', name: 'Banga Clay Sling', rarity: 'Common', cost: 25000, rangeBonus: 22, diceSlots: ['Wood', 'Bronze'], primaryColor: '#C2602E', accentColor: '#E0C284', shapeStyle: 'Slingshot' },
  { id: 'TsinelasBlaster', name: 'Tsinelas Blaster', rarity: 'Uncommon', cost: 300000, rangeBonus: 36, diceSlots: ['Bronze', 'Bronze'], primaryColor: '#38BDF8', accentColor: '#FFD12A', shapeStyle: 'Blaster' },
  { id: 'LataPopCannon', name: 'Lata Pop Cannon', rarity: 'Uncommon', cost: 1500000, rangeBonus: 52, diceSlots: ['Bronze', 'Silver'], primaryColor: '#D6DEE8', accentColor: '#EF4444', shapeStyle: 'Blaster' },
  { id: 'BambooBoga', name: 'Bamboo Boga Blaster', rarity: 'Uncommon', cost: 20000000, rangeBonus: 70, diceSlots: ['Bronze', 'Bronze', 'Silver'], primaryColor: '#22C55E', accentColor: '#FFA826', shapeStyle: 'Blaster' },
  { id: 'JeepneyHornLauncher', name: 'Jeepney Horn Launcher', rarity: 'Rare', cost: 300000000, rangeBonus: 90, diceSlots: ['Silver', 'Silver'], primaryColor: '#EF4444', accentColor: '#E8EEF6', shapeStyle: 'HornCannon' },
  { id: 'VintaWindLauncher', name: 'Vinta Wind Launcher', rarity: 'Rare', cost: 3000000000, rangeBonus: 112, diceSlots: ['Silver', 'Gold'], primaryColor: '#38BDF8', accentColor: '#EF4444', shapeStyle: 'HornCannon' },
  { id: 'KulintangSonicCannon', name: 'Kulintang Sonic Cannon', rarity: 'Rare', cost: 40000000000, rangeBonus: 135, diceSlots: ['Silver', 'Silver', 'Gold'], primaryColor: '#EEB830', accentColor: '#A855F7', shapeStyle: 'HornCannon' },
  { id: 'ParolStarCannon', name: 'Parol Star Cannon', rarity: 'Epic', cost: 500000000000, rangeBonus: 160, diceSlots: ['Gold', 'Gold'], primaryColor: '#FFE05A', accentColor: '#A855F7', shapeStyle: 'StarCannon' },
  { id: 'MayonMagmaLauncher', name: 'Mayon Magma Launcher', rarity: 'Epic', cost: 6e12, rangeBonus: 185, diceSlots: ['Gold', 'Diamond'], primaryColor: '#5C5662', accentColor: '#FF6C1C', shapeStyle: 'StarCannon' },
  { id: 'TamarawChargeCannon', name: 'Tamaraw Charge Cannon', rarity: 'Epic', cost: 75e12, rangeBonus: 212, diceSlots: ['Gold', 'Gold', 'Diamond'], primaryColor: '#9456F7', accentColor: '#FFD12A', shapeStyle: 'StarCannon' },
  { id: 'SalakotDiscLauncher', name: 'Salakot Disc Launcher', rarity: 'Legendary', cost: 750e12, rangeBonus: 240, diceSlots: ['Diamond', 'Diamond'], primaryColor: '#FFD12A', accentColor: '#EF4444', shapeStyle: 'OrnateBow' },
  { id: 'CarabaoWarBow', name: 'Carabao Horn Bow', rarity: 'Legendary', cost: 6e15, rangeBonus: 268, diceSlots: ['Diamond', 'Diamond', 'Gold'], primaryColor: '#D0DAE4', accentColor: '#FFD12A', shapeStyle: 'OrnateBow' },
  { id: 'BanaueSunBow', name: 'Banaue Sun Bow', rarity: 'Legendary', cost: 40e15, rangeBonus: 298, diceSlots: ['Diamond', 'Mythic'], primaryColor: '#48C65C', accentColor: '#FFDA44', shapeStyle: 'OrnateBow' },
  { id: 'SarimanokBow', name: 'Sarimanok Flame Bow', rarity: 'Mythic', cost: 300e15, rangeBonus: 330, diceSlots: ['Diamond', 'Mythic', 'Mythic'], primaryColor: '#F43F5E', accentColor: '#FFD12A', shapeStyle: 'OrnateBow' },
  { id: 'AdarnaChordLauncher', name: 'Adarna Chord Cannon', rarity: 'Mythic', cost: 1.5e18, rangeBonus: 362, diceSlots: ['Mythic', 'Mythic', 'Mythic'], primaryColor: '#FF7244', accentColor: '#38BDF8', shapeStyle: 'StarCannon' },
  { id: 'MakilingCrystalRail', name: 'Makiling Crystal Rail', rarity: 'Mythic', cost: 6e18, rangeBonus: 395, diceSlots: ['Mythic', 'Mythic', 'Celestial'], primaryColor: '#34DA94', accentColor: '#FFD64E', shapeStyle: 'CelestialRail' },
  { id: 'BakunawaLunarRail', name: 'Bakunawa Lunar Rail', rarity: 'Celestial', cost: 20e18, rangeBonus: 430, diceSlots: ['Mythic', 'Celestial', 'Celestial'], primaryColor: '#2DF5D8', accentColor: '#EBFFFF', shapeStyle: 'CelestialRail' },
  { id: 'MayariStarlightRail', name: 'Mayari Starlight Rail', rarity: 'Celestial', cost: 300e18, rangeBonus: 465, diceSlots: ['Celestial', 'Celestial', 'Celestial'], primaryColor: '#80E0FF', accentColor: '#A855F7', shapeStyle: 'CelestialRail' },
  { id: 'BathalaCelestialRail', name: 'Bathala Celestial Rail', rarity: 'Celestial', cost: 25e21, rangeBonus: 500, diceSlots: ['Celestial', 'Celestial', 'Celestial', 'Celestial'], primaryColor: '#FFDA48', accentColor: '#2DF5D8', shapeStyle: 'CelestialRail' },
];

export const GEAR_BY_ID: Record<string, GearDef> = Object.fromEntries(GEAR_LIST.map((g) => [g.id, g]));

export const DUMMY_STAGES: DummyStageDef[] = [
  { stage: 1, name: 'Bamboo Dummy', cost: 0, gainPerShot: 5, color: '#A3BE4C', accentColor: '#B47A40', scale: 1.0 },
  { stage: 2, name: 'Clay Palayok Dummy', cost: 250, gainPerShot: 12, color: '#C2602E', accentColor: '#FFD12A', scale: 1.08 },
  { stage: 3, name: 'Coconut Dummy', cost: 2500, gainPerShot: 28, color: '#7A4A26', accentColor: '#34A848', scale: 1.15 },
  { stage: 4, name: 'Adobe Stone Dummy', cost: 25000, gainPerShot: 65, color: '#94928A', accentColor: '#38BDF8', scale: 1.24 },
  { stage: 5, name: 'Golden Carabao Dummy', cost: 350000, gainPerShot: 150, color: '#FFD12A', accentColor: '#EF4444', scale: 1.34 },
  { stage: 6, name: 'Mythic Bakunawa Dummy', cost: 5000000, gainPerShot: 350, color: '#2DF5D8', accentColor: '#F43F5E', scale: 1.45 },
];

export const PEN_SLOT_TIERS: PenSlotTierDef[] = [
  { tier: 1, slots: 4, cost: 0, label: '4 SLOTS' },
  { tier: 2, slots: 6, cost: 500, label: '6 SLOTS' },
  { tier: 3, slots: 8, cost: 5000, label: '8 SLOTS' },
  { tier: 4, slots: 10, cost: 50000, label: '10 SLOTS' },
  { tier: 5, slots: 12, cost: 750000, label: '12 SLOTS' },
  { tier: 6, slots: 14, cost: 12000000, label: '14 SLOTS' },
  { tier: 7, slots: 16, cost: 250000000, label: '16 SLOTS' },
];

export const BAHAY_STAGES: BahayStageDef[] = [
  {
    stage: 1,
    name: 'Bahay Kubo',
    cost: 0,
    pedestalSlots: 2,
    basePhpPerMin: 4,
    incomeMult: 1.0,
    bonusRange: 0,
    trainMult: 1.0,
    luckBonus: 0,
    perkLabel: 'Starter Home · 1.0x AFK Php/s',
    summary: 'Bamboo walls, nipa roof, wooden steps, and your Folklore yard',
    accentColor: '#A3BE4C',
  },
  {
    stage: 2,
    name: 'Tisa Ancestral Cottage',
    cost: 400,
    pedestalSlots: 4,
    basePhpPerMin: 10,
    incomeMult: 1.15,
    bonusRange: 0,
    trainMult: 1.15,
    luckBonus: 0,
    perkLabel: '+15% AFK Php/s & +15% Train Power',
    summary: 'Stone plinth, cream & teal clapboard walls, capiz windows, terracotta roof',
    accentColor: '#38BDF8',
  },
  {
    stage: 3,
    name: '2-Story Bahay na Bato',
    cost: 1200,
    pedestalSlots: 6,
    basePhpPerMin: 20,
    incomeMult: 1.35,
    bonusRange: 15,
    trainMult: 1.25,
    luckBonus: 0,
    perkLabel: '+35% Php/s · +15m Range · +25% Train',
    summary: 'Stone lower level, timber upper floor, capiz windows, wide balcony',
    accentColor: '#FFD12A',
  },
  {
    stage: 4,
    name: 'Grand Filipino Villa',
    cost: 3000,
    pedestalSlots: 8,
    basePhpPerMin: 35,
    incomeMult: 1.65,
    bonusRange: 30,
    trainMult: 1.4,
    luckBonus: 0.1,
    perkLabel: '+65% Php/s · +30m Range · +10% Luck',
    summary: 'Multi-wing villa, arched colonnade, wrap-around azotea, courtyard fountain',
    accentColor: '#EF4444',
  },
];

export const BIOME_ORDER: BiomeId[] = [
  'BarangayYard',
  'Palengke',
  'FiestaPlaza',
  'RiceTerraces',
  'MayonRidge',
  'ChocolateHills',
  'EnchantedForest',
  'PearlSea',
  'MythicDiwata',
  'BathalaSky',
];

export const BIOMES: Record<BiomeId, BiomeDef> = {
  BarangayYard: {
    id: 'BarangayYard',
    name: 'Barangay Yard',
    index: 1,
    minDist: 0,
    maxDist: 50,
    requiredRange: 0,
    color: '#4CAF50',
    accentColor: '#A3BE4C',
    tab: 'World',
    trophyIds: ['BambooSipa', 'ClayBanga', 'TsinelasTrophy', 'ToyTrumpo', 'LataTinCan', 'KawayanStilts', 'WovenBanig', 'BambooAlkansiya'],
    trailId: 'BanigTrail',
    trailName: 'Banig Trail +2%',
    trailBonus: 0.02,
    trailColor: '#A3BE4C',
  },
  Palengke: {
    id: 'Palengke',
    name: 'Palengke',
    index: 2,
    minDist: 50,
    maxDist: 100,
    requiredRange: 50,
    color: '#F59E0B',
    accentColor: '#FFD12A',
    tab: 'World',
    trophyIds: ['SorbetesCone', 'KwekKwekSkewer', 'SumanWrap', 'TahoCup', 'PandesalBasket', 'WovenBilao', 'HaloHaloGoblet', 'MangoCrate'],
    trailId: 'SampaguitaTrail',
    trailName: 'Sampaguita Trail +4%',
    trailBonus: 0.04,
    trailColor: '#FFF8E1',
  },
  FiestaPlaza: {
    id: 'FiestaPlaza',
    name: 'Fiesta Plaza',
    index: 3,
    minDist: 100,
    maxDist: 150,
    requiredRange: 100,
    color: '#38BDF8',
    accentColor: '#EF4444',
    tab: 'World',
    trophyIds: ['SungkaBoard', 'MiniJeepney', 'TricycleSidecar', 'BarongBust', 'BanderitasArch', 'LechonPlatter', 'GlowingParol', 'GoldenSalakot'],
    trailId: 'PalayokTrail',
    trailName: 'Palayok Trail +6%',
    trailBonus: 0.06,
    trailColor: '#C2602E',
  },
  RiceTerraces: {
    id: 'RiceTerraces',
    name: 'Rice Terraces',
    index: 4,
    minDist: 150,
    maxDist: 200,
    requiredRange: 150,
    color: '#22C55E',
    accentColor: '#FFE05A',
    tab: 'World',
    trophyIds: ['IfugaoBale', 'PalaySheaf', 'BululGuardian', 'CordilleraGong', 'TamarawHorn', 'WovenTapis', 'PineMistLantern', 'BanaueTerraces'],
    trailId: 'ParolGlow',
    trailName: 'Parol Glow +8%',
    trailBonus: 0.08,
    trailColor: '#FFE05A',
  },
  MayonRidge: {
    id: 'MayonRidge',
    name: 'Mayon Ridge',
    index: 5,
    minDist: 200,
    maxDist: 250,
    requiredRange: 200,
    color: '#EF4444',
    accentColor: '#FF802A',
    tab: 'World',
    trophyIds: ['CagsawaBelfry', 'SiliEmberPot', 'AbacaLoom', 'MagmaBanga', 'MayonCrest', 'ObsidianCarabao', 'LavaParol', 'DaragangCrown'],
    trailId: 'VolcanoEmber',
    trailName: 'Volcano Ember +10%',
    trailBonus: 0.1,
    trailColor: '#FF6C1C',
  },
  ChocolateHills: {
    id: 'ChocolateHills',
    name: 'Chocolate Hills',
    index: 6,
    minDist: 250,
    maxDist: 300,
    requiredRange: 250,
    color: '#945E34',
    accentColor: '#86D452',
    tab: 'World',
    trophyIds: ['BoholTarsier', 'LobocGuitar', 'CalamayShell', 'ChocolateHills', 'HigantesMask', 'AtiAtihanHeaddress', 'MorionesHelm', 'SilverCarabao'],
    trailId: 'TarsierBreeze',
    trailName: 'Tarsier Breeze +11%',
    trailBonus: 0.11,
    trailColor: '#86D452',
  },
  EnchantedForest: {
    id: 'EnchantedForest',
    name: 'Enchanted Forest',
    index: 7,
    minDist: 300,
    maxDist: 350,
    requiredRange: 300,
    color: '#A855F7',
    accentColor: '#60E8BA',
    tab: 'Mystery',
    trophyIds: ['BaleteShrine', 'FireflyBanga', 'DiwataMirror', 'RizalMonument', 'KapreLantern', 'TikbalangMane', 'MakilingHarp', 'IbongAdarna'],
    trailId: 'DiwataMist',
    trailName: 'Diwata Mist +12%',
    trailBonus: 0.12,
    trailColor: '#A855F7',
  },
  PearlSea: {
    id: 'PearlSea',
    name: 'Pearl Sea',
    index: 8,
    minDist: 350,
    maxDist: 400,
    requiredRange: 350,
    color: '#0EA5E9',
    accentColor: '#A8F4FF',
    tab: 'Mystery',
    trophyIds: ['VintaSailboat', 'KulintangGongs', 'SouthSeaPearl', 'JeepneyCrown', 'CoralPagoda', 'CapizChandelier', 'SirenaTrident', 'AmanSinayaOrb'],
    trailId: 'PearlWave',
    trailName: 'Pearl Wave +14%',
    trailBonus: 0.14,
    trailColor: '#38DAFF',
  },
  MythicDiwata: {
    id: 'MythicDiwata',
    name: 'Mythic Diwata',
    index: 9,
    minDist: 400,
    maxDist: 450,
    requiredRange: 400,
    color: '#F43F5E',
    accentColor: '#FFD12A',
    tab: 'Special',
    trophyIds: ['SantoNinoStandard', 'BernabeGauntlet', 'SampaguitaScepter', 'KampilanBlade', 'BathalaSunDisc', 'MythicSarimanok', 'HananPhoenix', 'AnitunStormIdol'],
    trailId: 'SarimanokFlame',
    trailName: 'Sarimanok Flame +16%',
    trailBonus: 0.16,
    trailColor: '#F43F5E',
  },
  BathalaSky: {
    id: 'BathalaSky',
    name: 'Bathala Sky',
    index: 10,
    minDist: 450,
    maxDist: 500,
    requiredRange: 450,
    color: '#2DF5D8',
    accentColor: '#FFF2A8',
    tab: 'Special',
    trophyIds: ['StarlightParol', 'CloudCarabao', 'TalaCrown', 'MayariMoonCrest', 'ApolakiChariot', 'CelestialBakunawa', 'BituinOrrery', 'BathalaThrone'],
    trailId: 'BathalaAura',
    trailName: 'Bathala Aura +20%',
    trailBonus: 0.2,
    trailColor: '#2DF5D8',
  },
};

// All 80 Filipino Folklore & Mythic Heroes faithfully ported from GameConfig.luau
const RAW_TROPHIES: Array<[string, string, RarityTier, BiomeId, TrophySetId, number, MoveStyle, string, string]> = [
  ['BambooSipa', 'Nuno sa Punso', 'Common', 'BarangayYard', 'StreetGames', 2, 'hop', '#EF4444', '#4E8038'],
  ['ClayBanga', 'Duwende', 'Common', 'BarangayYard', 'StreetGames', 4, 'hop', '#34C05C', '#FFD63E'],
  ['TsinelasTrophy', 'Sigbin', 'Common', 'BarangayYard', 'StreetGames', 6, 'hop', '#483A42', '#FF3A3A'],
  ['ToyTrumpo', 'Santelmo', 'Common', 'BarangayYard', 'StreetGames', 9, 'float', '#FF8E26', '#38BDF8'],
  ['LataTinCan', 'Tiyanak', 'Common', 'BarangayYard', 'StreetGames', 12, 'hop', '#C43E3E', '#FFD12A'],
  ['KawayanStilts', 'Tik-Tik', 'Uncommon', 'BarangayYard', 'StreetGames', 16, 'fly', '#443A56', '#EF4444'],
  ['WovenBanig', 'Alitaptap Spirit', 'Uncommon', 'BarangayYard', 'StreetGames', 22, 'float', '#8EF860', '#FFE876'],
  ['BambooAlkansiya', 'Bungisngis', 'Uncommon', 'BarangayYard', 'StreetGames', 28, 'stride', '#946C44', '#FFC62A'],
  ['SorbetesCone', 'Batibat', 'Common', 'Palengke', 'StreetGames', 45, 'stride', '#704C30', '#FFA826'],
  ['KwekKwekSkewer', 'Mangkukulam', 'Common', 'Palengke', 'StreetGames', 65, 'stride', '#5C2E8A', '#C470FF'],
  ['SumanWrap', 'Mambabarang', 'Uncommon', 'Palengke', 'StreetGames', 90, 'stride', '#8E2A44', '#FF8E30'],
  ['TahoCup', 'Manananggal', 'Uncommon', 'Palengke', 'StreetGames', 120, 'fly', '#302234', '#E02A44'],
  ['PandesalBasket', 'Aswang', 'Uncommon', 'Palengke', 'StreetGames', 160, 'stride', '#362A3A', '#F43F5E'],
  ['WovenBilao', 'Wakwak', 'Rare', 'Palengke', 'FiestaIcons', 210, 'fly', '#383040', '#FFBA30'],
  ['HaloHaloGoblet', 'Ekek', 'Rare', 'Palengke', 'FiestaIcons', 270, 'fly', '#2A8088', '#76F5E0'],
  ['MangoCrate', 'Pugot', 'Rare', 'Palengke', 'FiestaIcons', 340, 'stride', '#443452', '#FF802A'],
  ['SungkaBoard', 'Juan Tamad', 'Uncommon', 'FiestaPlaza', 'StreetGames', 550, 'stride', '#F8F2E0', '#FFD12A'],
  ['MiniJeepney', 'Pilandok', 'Rare', 'FiestaPlaza', 'FiestaIcons', 800, 'hop', '#C48A4C', '#FFD12A'],
  ['TricycleSidecar', 'Maria Labo', 'Rare', 'FiestaPlaza', 'FiestaIcons', 1150, 'stride', '#BA2A3A', '#F4C6CC'],
  ['BarongBust', 'Higante Spirit', 'Rare', 'FiestaPlaza', 'FiestaIcons', 1600, 'stride', '#EF4444', '#FFD12A'],
  ['BanderitasArch', 'Multo ng Plaza', 'Rare', 'FiestaPlaza', 'FiestaIcons', 2100, 'float', '#D6ECFF', '#38BDF8'],
  ['LechonPlatter', 'Babaylan', 'Epic', 'FiestaPlaza', 'FiestaIcons', 2800, 'float', '#FCF4E0', '#EF4444'],
  ['GlowingParol', 'Gabriela Silang', 'Epic', 'FiestaPlaza', 'FiestaIcons', 3600, 'stride', '#388EEE', '#FFD12A'],
  ['GoldenSalakot', 'Lapulapu', 'Epic', 'FiestaPlaza', 'FiestaIcons', 4500, 'stride', '#DA9E2A', '#EF4444'],
  ['IfugaoBale', 'Bulul Spirit', 'Rare', 'RiceTerraces', 'FiestaIcons', 7000, 'stride', '#864E26', '#FFD12A'],
  ['PalaySheaf', 'Aliguyon', 'Rare', 'RiceTerraces', 'FiestaIcons', 10500, 'stride', '#C43034', '#FFD12A'],
  ['BululGuardian', 'Alan', 'Rare', 'RiceTerraces', 'AlamatLegends', 15000, 'fly', '#48BA62', '#FFDA48'],
  ['CordilleraGong', 'Buso', 'Epic', 'RiceTerraces', 'FiestaIcons', 21000, 'stride', '#3A3444', '#F43F5E'],
  ['TamarawHorn', 'Tamaraw Spirit', 'Epic', 'RiceTerraces', 'AlamatLegends', 28000, 'stride', '#443E4A', '#A855F7'],
  ['WovenTapis', 'Kabunian Envoy', 'Epic', 'RiceTerraces', 'FiestaIcons', 37000, 'float', '#D63038', '#FFD644'],
  ['PineMistLantern', 'Amomongo', 'Epic', 'RiceTerraces', 'FiestaIcons', 48000, 'stride', '#8A7A6C', '#76EEC4'],
  ['BanaueTerraces', 'Lam-ang', 'Legendary', 'RiceTerraces', 'AlamatLegends', 60000, 'stride', '#30A856', '#FFD12A'],
  ['CagsawaBelfry', 'Daragang Magayon', 'Epic', 'MayonRidge', 'FiestaIcons', 95000, 'float', '#F45262', '#FFD12A'],
  ['SiliEmberPot', 'Panganoron', 'Epic', 'MayonRidge', 'FiestaIcons', 140000, 'float', '#38B2F8', '#FFBA30'],
  ['AbacaLoom', 'Oryol', 'Epic', 'MayonRidge', 'FiestaIcons', 200000, 'fly', '#E03A30', '#FFC630'],
  ['MagmaBanga', 'Tandayag', 'Epic', 'MayonRidge', 'AlamatLegends', 280000, 'stride', '#4E3430', '#FF6C1C'],
  ['MayonCrest', 'Rabot', 'Epic', 'MayonRidge', 'AlamatLegends', 380000, 'stride', '#5C585E', '#FF7226'],
  ['ObsidianCarabao', 'Baltog', 'Legendary', 'MayonRidge', 'AlamatLegends', 500000, 'stride', '#3E3644', '#FF8026'],
  ['LavaParol', 'Handiong', 'Legendary', 'MayonRidge', 'FiestaIcons', 660000, 'stride', '#EE5626', '#FFD63E'],
  ['DaragangCrown', 'Bantong', 'Legendary', 'MayonRidge', 'AlamatLegends', 850000, 'stride', '#FFBA34', '#34E894'],
  ['BoholTarsier', 'Tarsier Diwata', 'Epic', 'ChocolateHills', 'FiestaIcons', 1400000, 'hop', '#A88056', '#FFD648'],
  ['LobocGuitar', 'Arogo', 'Epic', 'ChocolateHills', 'FiestaIcons', 2100000, 'stride', '#946036', '#76D056'],
  ['CalamayShell', 'Aloya', 'Epic', 'ChocolateHills', 'FiestaIcons', 3000000, 'float', '#76D698', '#FFE070'],
  ['ChocolateHills', 'Berberoka', 'Epic', 'ChocolateHills', 'FiestaIcons', 4200000, 'stride', '#4E7C48', '#A8F860'],
  ['HigantesMask', 'Bungot', 'Legendary', 'ChocolateHills', 'FiestaIcons', 5600000, 'stride', '#A8764E', '#EF4444'],
  ['AtiAtihanHeaddress', 'Tambaloslos', 'Legendary', 'ChocolateHills', 'FiestaIcons', 7400000, 'hop', '#709E40', '#F43F5E'],
  ['MorionesHelm', 'Kataw', 'Legendary', 'ChocolateHills', 'FiestaIcons', 9500000, 'stride', '#2AB2A8', '#FFD12A'],
  ['SilverCarabao', 'Bernardo Carpio', 'Legendary', 'ChocolateHills', 'AlamatLegends', 12000000, 'stride', '#BA8660', '#FFD12A'],
  ['BaleteShrine', 'Dalaketnon', 'Legendary', 'EnchantedForest', 'AlamatLegends', 22000000, 'float', '#763AC4', '#C4A8FF'],
  ['FireflyBanga', 'Engkanto', 'Legendary', 'EnchantedForest', 'AlamatLegends', 34000000, 'float', '#3ED68E', '#FFE05C'],
  ['DiwataMirror', 'Diwata ng Balete', 'Legendary', 'EnchantedForest', 'AlamatLegends', 50000000, 'float', '#A860F8', '#60F5D6'],
  ['RizalMonument', 'Panday', 'Legendary', 'EnchantedForest', 'FiestaIcons', 70000000, 'stride', '#302A2E', '#48F5FF'],
  ['KapreLantern', 'Kapre', 'Mythic', 'EnchantedForest', 'AlamatLegends', 95000000, 'stride', '#3E2C22', '#FF7620'],
  ['TikbalangMane', 'Tikbalang', 'Mythic', 'EnchantedForest', 'AlamatLegends', 125000000, 'stride', '#523E34', '#FFD640'],
  ['MakilingHarp', 'Mariang Makiling', 'Mythic', 'EnchantedForest', 'AlamatLegends', 160000000, 'float', '#34CE86', '#FFD64E'],
  ['IbongAdarna', 'Ibong Adarna', 'Mythic', 'EnchantedForest', 'AlamatLegends', 200000000, 'fly', '#FF7244', '#38BDF8'],
  ['VintaSailboat', 'Siyokoy', 'Legendary', 'PearlSea', 'FiestaIcons', 360000000, 'stride', '#269480', '#38EEDA'],
  ['KulintangGongs', 'Ugkoy', 'Legendary', 'PearlSea', 'FiestaIcons', 540000000, 'stride', '#2E767C', '#70F5E4'],
  ['SouthSeaPearl', 'Magindara', 'Legendary', 'PearlSea', 'FiestaIcons', 800000000, 'float', '#F48EBA', '#76EEFF'],
  ['JeepneyCrown', 'Lalahon', 'Legendary', 'PearlSea', 'FiestaIcons', 1150000000, 'float', '#EF4E34', '#FFD12A'],
  ['CoralPagoda', 'Berbalang', 'Mythic', 'PearlSea', 'AlamatLegends', 1600000000, 'fly', '#6052C6', '#2DF5D8'],
  ['CapizChandelier', 'Mebuyan', 'Mythic', 'PearlSea', 'FiestaIcons', 2150000000, 'float', '#5262C4', '#E0F8FF'],
  ['SirenaTrident', 'Sirena', 'Mythic', 'PearlSea', 'AlamatLegends', 2800000000, 'float', '#20C0E4', '#FFF8E8'],
  ['AmanSinayaOrb', 'Aman Sinaya', 'Celestial', 'PearlSea', 'AlamatLegends', 3500000000, 'float', '#20DAFF', '#2DF5D8'],
  ['SantoNinoStandard', 'Darna', 'Mythic', 'MythicDiwata', 'FiestaIcons', 6500000000, 'fly', '#E82634', '#FFD12A'],
  ['BernabeGauntlet', 'Captain Barbell', 'Mythic', 'MythicDiwata', 'AlamatLegends', 10000000000, 'fly', '#2563EB', '#FFD12A'],
  ['SampaguitaScepter', 'Maria Sinukuan', 'Mythic', 'MythicDiwata', 'AlamatLegends', 15000000000, 'float', '#FFFAEC', '#F43F5E'],
  ['KampilanBlade', 'Indarapatra', 'Mythic', 'MythicDiwata', 'AlamatLegends', 22000000000, 'stride', '#E03044', '#FFD12A'],
  ['BathalaSunDisc', 'Sulayman', 'Mythic', 'MythicDiwata', 'AlamatLegends', 31000000000, 'stride', '#FFC62A', '#F43F5E'],
  ['MythicSarimanok', 'Sarimanok', 'Mythic', 'MythicDiwata', 'AlamatLegends', 42000000000, 'fly', '#F43F5E', '#FFD12A'],
  ['HananPhoenix', 'Hanan', 'Celestial', 'MythicDiwata', 'AlamatLegends', 52000000000, 'fly', '#FFA85C', '#2DF5D8'],
  ['AnitunStormIdol', 'Anitun Tabu', 'Celestial', 'MythicDiwata', 'AlamatLegends', 65000000000, 'float', '#76D6FF', '#A855F7'],
  ['StarlightParol', 'Minokawa', 'Celestial', 'BathalaSky', 'FiestaIcons', 120000000000, 'fly', '#A8E4F8', '#2DF5D8'],
  ['CloudCarabao', 'Lakapati', 'Celestial', 'BathalaSky', 'AlamatLegends', 200000000000, 'float', '#E0F8E8', '#FFDA56'],
  ['TalaCrown', 'Tala', 'Celestial', 'BathalaSky', 'AlamatLegends', 320000000000, 'float', '#6EF5FF', '#FFEE94'],
  ['MayariMoonCrest', 'Mayari', 'Celestial', 'BathalaSky', 'AlamatLegends', 480000000000, 'float', '#A8E0FF', '#2DF5D8'],
  ['ApolakiChariot', 'Apolaki', 'Celestial', 'BathalaSky', 'AlamatLegends', 700000000000, 'float', '#FFD12A', '#FF7620'],
  ['CelestialBakunawa', 'Bakunawa', 'Celestial', 'BathalaSky', 'AlamatLegends', 950000000000, 'fly', '#2DF5D8', '#FFFFFF'],
  ['BituinOrrery', 'Kaptan', 'Celestial', 'BathalaSky', 'AlamatLegends', 1200000000000, 'float', '#80E0FF', '#FFE070'],
  ['BathalaThrone', 'Bathala', 'Celestial', 'BathalaSky', 'AlamatLegends', 1500000000000, 'float', '#FFDA48', '#2DF5D8'],
];

export const TROPHIES_LIST: TrophyDef[] = RAW_TROPHIES.map(
  ([id, name, rarity, biomeId, setId, basePhpPerSec, moveStyle, primaryColor, accentColor]) => ({
    id,
    name,
    rarity,
    biomeId,
    setId,
    basePhpPerSec,
    moveStyle,
    primaryColor,
    accentColor,
  })
);

export const TROPHIES_BY_ID: Record<string, TrophyDef> = Object.fromEntries(TROPHIES_LIST.map((t) => [t.id, t]));

export const GAME_PROGRESSION_ORDER: ProgressionGameId[] = [
  'TumbangPreso',
  'HampasPalayok',
  'LuksongTinik',
  'PaloSebo',
  'OpenRange',
];

export const GAME_PROGRESSION: Record<ProgressionGameId, GameProgressionDef> = {
  TumbangPreso: {
    id: 'TumbangPreso',
    order: 1,
    title: 'TUMBANG PRESO',
    subtitle: 'Aim & throw your Tsinelas to knock down the can!',
    accentColor: '#38BDF8',
    unlockCost: 0,
    statName: 'Throw Power',
    prevGameId: null,
    prevMilestoneTarget: null,
    prevMilestoneLabel: null,
    warpPos: { x: 42, y: 0, z: 0 },
    lookAt: { x: 56, y: 1.5, z: 0 },
    tiers: [
      { level: 1, label: 'Rookie Arm', requiredStat: 0, mult: 1.0, reachMult: 1.0, reachLabel: 'Base Throw Envelope' },
      { level: 2, label: 'Street Pitcher', requiredStat: 50, mult: 1.5, reachMult: 1.18, reachLabel: '+18% Hit Envelope' },
      { level: 3, label: 'Barangay Ace', requiredStat: 150, mult: 2.25, reachMult: 1.36, reachLabel: '+36% Hit Envelope' },
      { level: 4, label: 'Tsinelas Sniper', requiredStat: 350, mult: 3.5, reachMult: 1.55, reachLabel: '+55% Hit Envelope' },
      { level: 5, label: 'Fiesta Cannon', requiredStat: 700, mult: 5.0, reachMult: 1.8, reachLabel: '+80% Legend Envelope' },
    ],
  },
  HampasPalayok: {
    id: 'HampasPalayok',
    order: 2,
    title: 'HAMPAS PALAYOK',
    subtitle: 'Smash the swinging clay pot for big Php!',
    accentColor: '#FFA826',
    unlockCost: 150,
    statName: 'Swing Power',
    prevGameId: 'TumbangPreso',
    prevMilestoneTarget: 3,
    prevMilestoneLabel: '3 Tumbang Preso Hits',
    warpPos: { x: 29, y: 0, z: 22 },
    lookAt: { x: 38, y: 3, z: 22 },
    tiers: [
      { level: 1, label: 'Rookie Swinger', requiredStat: 0, mult: 1.0, reachMult: 1.0, reachLabel: 'Base Bat Reach' },
      { level: 2, label: 'Clay Crusher', requiredStat: 50, mult: 1.6, reachMult: 1.15, reachLabel: '+15% Bat Reach' },
      { level: 3, label: 'Fiesta Slugger', requiredStat: 150, mult: 2.5, reachMult: 1.32, reachLabel: '+32% Bat Reach' },
      { level: 4, label: 'Palayok Breaker', requiredStat: 350, mult: 4.0, reachMult: 1.5, reachLabel: '+50% Bat Reach' },
      { level: 5, label: 'Grand Smasher', requiredStat: 700, mult: 6.0, reachMult: 1.72, reachLabel: '+72% Grand Bat Reach' },
    ],
  },
  LuksongTinik: {
    id: 'LuksongTinik',
    order: 3,
    title: 'LUKSONG TINIK',
    subtitle: 'Time your jump to clear the rising fiesta bar!',
    accentColor: '#22C55E',
    unlockCost: 650,
    statName: 'Jump Power',
    prevGameId: 'HampasPalayok',
    prevMilestoneTarget: 3,
    prevMilestoneLabel: '3 Palayok Smashes',
    warpPos: { x: 20, y: 0, z: -30 },
    lookAt: { x: 30, y: 2, z: -34 },
    tiers: [
      { level: 1, label: 'Hopper', requiredStat: 0, mult: 1.0, reachMult: 1.0, reachLabel: 'Base Hurdle Arc' },
      { level: 2, label: 'Spring Step', requiredStat: 50, mult: 1.75, reachMult: 1.14, reachLabel: '+14% Hurdle Clearance' },
      { level: 3, label: 'Sky Vaulter', requiredStat: 150, mult: 2.8, reachMult: 1.28, reachLabel: '+28% Hurdle Clearance' },
      { level: 4, label: 'Cloud Leaper', requiredStat: 350, mult: 4.5, reachMult: 1.44, reachLabel: '+44% Hurdle Clearance' },
      { level: 5, label: 'Mythic Flyer', requiredStat: 700, mult: 7.0, reachMult: 1.65, reachLabel: '+65% Sky Hurdle Arc' },
    ],
  },
  PaloSebo: {
    id: 'PaloSebo',
    order: 4,
    title: 'PALO SEBO',
    subtitle: 'Climb the greased bamboo pole to the summit!',
    accentColor: '#EF4444',
    unlockCost: 2500,
    statName: 'Grip Power',
    prevGameId: 'LuksongTinik',
    prevMilestoneTarget: 3,
    prevMilestoneLabel: '3 Luksong Tinik Clears',
    warpPos: { x: -22, y: 0, z: -28 },
    lookAt: { x: -30, y: 8, z: -34 },
    tiers: [
      { level: 1, label: 'Slippery Grip', requiredStat: 0, mult: 1.0, reachMult: 1.0, reachLabel: '32-Stud Pole Tier' },
      { level: 2, label: 'Bamboo Climber', requiredStat: 50, mult: 2.0, reachMult: 1.15, reachLabel: '36-Stud Pole Tier' },
      { level: 3, label: 'Iron Palms', requiredStat: 150, mult: 3.25, reachMult: 1.32, reachLabel: '40-Stud Pole Tier' },
      { level: 4, label: 'Summit Seeker', requiredStat: 350, mult: 5.5, reachMult: 1.5, reachLabel: '44-Stud Pole Tier' },
      { level: 5, label: 'Fiesta King', requiredStat: 700, mult: 8.5, reachMult: 1.75, reachLabel: '46-Stud Summit Tier' },
    ],
  },
  OpenRange: {
    id: 'OpenRange',
    order: 5,
    title: 'OPEN FIESTA RANGE',
    subtitle: 'Launch across the creek across 10 Biomes for Folklore!',
    accentColor: '#2DF5D8',
    unlockCost: 10000,
    statName: 'Range Mastery',
    prevGameId: 'PaloSebo',
    prevMilestoneTarget: 2,
    prevMilestoneLabel: '2 Palo Sebo Summits',
    warpPos: { x: 0, y: 0, z: -76 },
    lookAt: { x: 0, y: 2, z: -130 },
    tiers: [
      { level: 1, label: 'Meadow Scout', requiredStat: 0, mult: 1.0, reachMult: 1.0, reachLabel: 'Base Range Scope' },
      { level: 2, label: 'Street Launcher', requiredStat: 100, mult: 2.25, reachMult: 1.12, reachLabel: '+12% Range Reach' },
      { level: 3, label: 'Plaza Sniper', requiredStat: 250, mult: 4.0, reachMult: 1.25, reachLabel: '+25% Range Reach' },
      { level: 4, label: 'Mythic Striker', requiredStat: 500, mult: 7.0, reachMult: 1.4, reachLabel: '+40% Range Reach' },
      { level: 5, label: 'Celestial Legend', requiredStat: 1000, mult: 12.0, reachMult: 1.6, reachLabel: '+60% Celestial Reach' },
    ],
  },
};

export const MAP_WAYPOINTS: MapWaypointDef[] = [
  {
    id: 'MyBahay',
    label: 'MY BAHAY',
    subtitle: 'Your personal lot, Training Dummy & Folklore yard',
    accentColor: '#A3BE4C',
    pos: { x: -24, y: 0, z: 46 },
    lookAt: { x: -34, y: 3, z: 54 },
  },
  {
    id: 'CoveredCourt',
    label: 'COVERED COURT',
    subtitle: 'Central Barangay Fiesta plaza',
    accentColor: '#2563EB',
    pos: { x: 0, y: 0, z: 24 },
    lookAt: { x: 0, y: 3, z: 0 },
  },
  {
    id: 'TumbangPreso',
    label: 'TUMBANG PRESO',
    subtitle: 'Game 1 · Throw & knock the tin can',
    accentColor: '#38BDF8',
    pos: { x: 42, y: 0, z: 0 },
    lookAt: { x: 56, y: 1.5, z: 0 },
  },
  {
    id: 'HampasPalayok',
    label: 'HAMPAS PALAYOK',
    subtitle: 'Game 2 · Smash the swinging clay pot',
    accentColor: '#FFA826',
    pos: { x: 29, y: 0, z: 22 },
    lookAt: { x: 38, y: 3, z: 22 },
  },
  {
    id: 'LuksongTinik',
    label: 'LUKSONG TINIK',
    subtitle: 'Game 3 · Clear the rising hurdle bar',
    accentColor: '#22C55E',
    pos: { x: 20, y: 0, z: -30 },
    lookAt: { x: 30, y: 2, z: -34 },
  },
  {
    id: 'PaloSebo',
    label: 'PALO SEBO',
    subtitle: 'Game 4 · Climb the greased bamboo pole',
    accentColor: '#EF4444',
    pos: { x: -22, y: 0, z: -28 },
    lookAt: { x: -30, y: 8, z: -34 },
  },
  {
    id: 'OpenRange',
    label: 'OPEN RANGE',
    subtitle: 'Game 5 · Long-distance 10-Biome range',
    accentColor: '#2DF5D8',
    pos: { x: 0, y: 0, z: -76 },
    lookAt: { x: 0, y: 2, z: -130 },
  },
  {
    id: 'GachaPalayok',
    label: 'GACHA PALAYOK',
    subtitle: 'Smash Palayok Crates for Folklore',
    accentColor: '#A855F7',
    pos: { x: -30, y: 0, z: -12 },
    lookAt: { x: -38, y: 2, z: -14 },
  },
  {
    id: 'SariSariStore',
    label: 'SARI-SARI STORE',
    subtitle: 'Fiesta gear, launchers & cosmetics',
    accentColor: '#FFD12A',
    pos: { x: 30, y: 0, z: -14 },
    lookAt: { x: 38, y: 2, z: -16 },
  },
];

// ============================================================================
// CALCULATION HELPERS
// ============================================================================

export function getMaxRangeStuds(throwPower: number, bonusRange = 0): number {
  const baseRange = Math.min(320, Math.max(35, 35 + throwPower * 0.65));
  return Math.min(520, Math.max(35, Math.round(baseRange + bonusRange)));
}

export function getBiomeForDist(dist: number): BiomeDef {
  const clamped = Math.max(0, dist);
  for (const bid of BIOME_ORDER) {
    const b = BIOMES[bid];
    if (clamped >= b.minDist && clamped < b.maxDist) return b;
  }
  return BIOMES[BIOME_ORDER[BIOME_ORDER.length - 1]];
}

export function getNextBiome(maxRange: number): BiomeDef | null {
  for (const bid of BIOME_ORDER) {
    const b = BIOMES[bid];
    if (maxRange < b.requiredRange) return b;
  }
  return null;
}

export function getGameStatTier(gameId: ProgressionGameId, statValue: number): { current: GameStatTierDef; next: GameStatTierDef | null } {
  const prog = GAME_PROGRESSION[gameId];
  let current = prog.tiers[0];
  let next: GameStatTierDef | null = null;
  for (let i = 0; i < prog.tiers.length; i++) {
    const tier = prog.tiers[i];
    if (statValue >= tier.requiredStat) {
      current = tier;
      next = prog.tiers[i + 1] ?? null;
    } else {
      next = tier;
      break;
    }
  }
  return { current, next };
}

export function computeTrophyRatePerSec(
  trophyId: string,
  sizeTierId: SizeTierId = 'Normal',
  variantId: TrophyVariantId = 'Normal',
  level = 1
): number {
  const trophy = TROPHIES_BY_ID[trophyId];
  if (!trophy) return 0;
  const sizeTier = SIZE_TIERS[sizeTierId] ?? SIZE_TIERS.Normal;
  const variant = TROPHY_VARIANTS[variantId] ?? TROPHY_VARIANTS.Normal;
  const levelMult = 1 + Math.max(level - 1, 0) * 0.15;
  return Math.max(1, Math.round(trophy.basePhpPerSec * sizeTier.mult * variant.multiplier * levelMult));
}

export function rollDiceForGear(gearId: string): { diceResults: Array<{ tier: DiceTier; mult: number }>; totalLuck: number } {
  const gear = GEAR_BY_ID[gearId] ?? GEAR_LIST[0];
  const diceResults: Array<{ tier: DiceTier; mult: number }> = [];
  let totalLuck = 1;
  for (const tier of gear.diceSlots) {
    const def = DICE_MULTS[tier];
    const mult = def.minMult + Math.floor(Math.random() * (def.maxMult - def.minMult + 1));
    diceResults.push({ tier, mult });
    totalLuck *= mult;
  }
  return { diceResults, totalLuck };
}

export function rollSizeTierWithLuck(totalLuck: number, stageLuckBonus = 0): SizeTierDef {
  const luckMult = Math.max(1, totalLuck) * (1 + Math.max(0, stageLuckBonus));
  const checkOrder: SizeTierId[] = ['Colossal', 'Gigantic', 'Massive', 'Huge', 'Large', 'Big'];
  for (const tierId of checkOrder) {
    const tierDef = SIZE_TIERS[tierId];
    const cap = tierId === 'Big' || tierId === 'Large' ? 0.58 : 0.45;
    const chance = Math.min(cap, luckMult / tierDef.oddsDenom);
    if (Math.random() < chance) return tierDef;
  }
  return SIZE_TIERS.Normal;
}

export function rollVariantWithLuck(totalLuck: number, stageLuckBonus = 0): TrophyVariantDef {
  const luckBoost = Math.sqrt(Math.max(1, totalLuck)) * (1 + Math.max(0, stageLuckBonus));
  const checks: Array<{ id: TrophyVariantId; baseDenom: number; cap: number }> = [
    { id: 'Bathala', baseDenom: 1200, cap: 0.25 },
    { id: 'Crystal', baseDenom: 260, cap: 0.35 },
    { id: 'Golden', baseDenom: 48, cap: 0.45 },
    { id: 'Silver', baseDenom: 14, cap: 0.55 },
  ];
  for (const entry of checks) {
    const chance = Math.min(entry.cap, luckBoost / entry.baseDenom);
    if (Math.random() < chance) return TROPHY_VARIANTS[entry.id];
  }
  return TROPHY_VARIANTS.Normal;
}

const RARITY_BASE_WEIGHTS: Record<RarityTier, number> = {
  Common: 100,
  Uncommon: 70,
  Rare: 45,
  Epic: 24,
  Legendary: 12,
  Mythic: 5,
  Celestial: 2,
};

export function pickBiomeTrophyWithLuck(biome: BiomeDef, totalLuck: number): TrophyDef {
  const ids = biome.trophyIds;
  const luckLog = Math.log10(Math.max(1, totalLuck) + 1);
  let totalW = 0;
  const weights: number[] = [];
  for (const tid of ids) {
    const tDef = TROPHIES_BY_ID[tid];
    const rarity = tDef ? tDef.rarity : 'Common';
    let w = RARITY_BASE_WEIGHTS[rarity];
    if (rarity === 'Rare') w *= 1 + luckLog * 0.4;
    else if (rarity === 'Epic') w *= 1 + luckLog * 0.9;
    else if (rarity === 'Legendary') w *= 1 + luckLog * 1.6;
    else if (rarity === 'Mythic') w *= 1 + luckLog * 2.5;
    else if (rarity === 'Celestial') w *= 1 + luckLog * 3.5;
    weights.push(w);
    totalW += w;
  }
  let roll = Math.random() * totalW;
  for (let i = 0; i < ids.length; i++) {
    roll -= weights[i];
    if (roll <= 0) return TROPHIES_BY_ID[ids[i]];
  }
  return TROPHIES_BY_ID[ids[ids.length - 1]];
}

function formatOddsProbability(prob: number): string {
  const clamped = Math.max(0, Math.min(1, prob));
  if (clamped <= 0) return '0%';
  if (clamped >= 0.01) return (clamped * 100).toFixed(1) + '%';
  const denom = Math.max(2, Math.round(1 / clamped));
  return '1 in ' + denom.toLocaleString();
}

function computeMutationProbs(totalLuck: number): Record<TrophyVariantId, number> {
  const luckBoost = Math.sqrt(Math.max(1, totalLuck));
  const checks: Array<{ id: TrophyVariantId; baseDenom: number; cap: number }> = [
    { id: 'Bathala', baseDenom: 1200, cap: 0.25 },
    { id: 'Crystal', baseDenom: 260, cap: 0.35 },
    { id: 'Golden', baseDenom: 48, cap: 0.45 },
    { id: 'Silver', baseDenom: 14, cap: 0.55 },
  ];
  const probs = { Normal: 0, Silver: 0, Golden: 0, Crystal: 0, Bathala: 0 };
  let remaining = 1;
  for (const entry of checks) {
    const raw = Math.min(entry.cap, luckBoost / entry.baseDenom);
    probs[entry.id] = remaining * raw;
    remaining *= 1 - raw;
  }
  probs.Normal = remaining;
  return probs;
}

function computeSizeProbs(totalLuck: number): Record<SizeTierId, number> {
  const luckMult = Math.max(1, totalLuck);
  const checkOrder: SizeTierId[] = ['Colossal', 'Gigantic', 'Massive', 'Huge', 'Large', 'Big'];
  const probs = { Normal: 0, Big: 0, Large: 0, Huge: 0, Massive: 0, Gigantic: 0, Colossal: 0 };
  let remaining = 1;
  for (const tierId of checkOrder) {
    const tierDef = SIZE_TIERS[tierId];
    const cap = tierId === 'Big' || tierId === 'Large' ? 0.58 : 0.45;
    const raw = Math.min(cap, luckMult / tierDef.oddsDenom);
    probs[tierId] = remaining * raw;
    remaining *= 1 - raw;
  }
  probs.Normal = remaining;
  return probs;
}

export function computeOddsTable(gearId: string): OddsTableResult {
  const activeGear = GEAR_BY_ID[gearId] ?? GEAR_LIST[0];
  let avgLuck = 1;
  let maxLuck = 1;
  for (const tier of activeGear.diceSlots) {
    const def = DICE_MULTS[tier];
    avgLuck *= (def.minMult + def.maxMult) / 2;
    maxLuck *= def.maxMult;
  }
  const luckyLuck = maxLuck * 2;
  const diceCount = activeGear.diceSlots.length;
  const diceSummary =
    diceCount === 1
      ? `1 Die (${activeGear.diceSlots[0]})`
      : `${diceCount} Dice (${activeGear.diceSlots.join(', ')})`;

  const mutAvg = computeMutationProbs(avgLuck);
  const mutMax = computeMutationProbs(maxLuck);
  const mutLucky = computeMutationProbs(luckyLuck);

  const mutations: OddsRowDef[] = TROPHY_VARIANT_ORDER.map((vid) => {
    const vDef = TROPHY_VARIANTS[vid];
    const multText = `x${vDef.multiplier} Php/s`;
    return {
      id: vid,
      label: vid === 'Normal' ? 'Normal' : `${vid} (${multText})`,
      multText,
      color: vDef.color,
      avgText: formatOddsProbability(mutAvg[vid]),
      maxText: formatOddsProbability(mutMax[vid]),
      luckyText: formatOddsProbability(mutLucky[vid]),
    };
  });

  const sizeAvg = computeSizeProbs(avgLuck);
  const sizeMax = computeSizeProbs(maxLuck);
  const sizeLucky = computeSizeProbs(luckyLuck);

  const sizes: OddsRowDef[] = SIZE_TIER_ORDER.map((sid) => {
    const sDef = SIZE_TIERS[sid];
    const multText = `x${sDef.mult}`;
    return {
      id: sid,
      label: `${sDef.label} (${multText})`,
      multText,
      color: sDef.color,
      avgText: formatOddsProbability(sizeAvg[sid]),
      maxText: formatOddsProbability(sizeMax[sid]),
      luckyText: formatOddsProbability(sizeLucky[sid]),
    };
  });

  return { gearName: activeGear.name, diceSummary, avgLuck, maxLuck, luckyLuck, mutations, sizes };
}
