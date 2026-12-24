--!strict
--[=[
	GameConfig.luau
	Shared configuration for the Barangay Fiesta Hub ("Laro ng Lahi").
	Defines Php currency, Rarity Tiers, scaled Living Barangay landmarks,
	Sari-Sari Store items, and the 4 traditional Filipino minigame zones.
]=]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

export type MinigameId = "PaloSebo" | "TumbangPreso" | "LuksongTinik" | "HampasPalayok"

export type RarityTier = "Common" | "Uncommon" | "Rare" | "Epic" | "Legendary" | "Mythic" | "Celestial"

export type RarityDef = {
	id: RarityTier,
	label: string,
	color: Color3,
	multiplier: number,
	announcement: string,
}

export type MinigameDef = {
	id: MinigameId,
	title: string,
	subtitle: string,
	actionVerb: string,
	tag: string,
	rewardRangeText: string,
	accentColor: Color3,
	centerPos: Vector3,
	entryPadPos: Vector3,
	baseReward: number,
	maxRewardPerCall: number,
	cooldownSeconds: number,
}

export type ShopItemId =
	"RainbowTrail"
	| "GoldenTsinelas"
	| "FiestaSalakot"
	| "TurboBoots"
	| "MythicFiestaAura"
	| "CelestialBituinCrown"

export type ShopItemDef = {
	id: ShopItemId,
	name: string,
	description: string,
	price: number,
	rarity: RarityTier,
	accentColor: Color3,
}

export type ThrowLineDef = {
	id: number,
	name: string,
	requiredPower: number,
	multiplier: number,
	throwLineX: number,
	color: Color3,
}

export type GachaCrateId =
	"CommonPalayok"
	| "GoldenPalayok"
	| "RoyalPalayok"
	| "MythicPalayok"
	| "CelestialPalayok"
export type TrophyVariantId = "Normal" | "Silver" | "Golden" | "Crystal" | "Bathala"
export type TrophySetId = "StreetGames" | "FiestaIcons" | "AlamatLegends"
export type TrophyId = string
export type MoveStyle = "hop" | "stride" | "fly" | "float"

export type DiceTier = "Wood" | "Bronze" | "Silver" | "Gold" | "Diamond" | "Mythic" | "Celestial"

export type DiceMultDef = {
	tier: DiceTier,
	minMult: number,
	maxMult: number,
	color: Color3,
	label: string,
}

export type GearDef = {
	id: string,
	name: string,
	rarity: RarityTier,
	cost: number,
	rangeBonus: number,
	diceSlots: { DiceTier },
	primaryColor: Color3,
	accentColor: Color3,
	shapeStyle: string,
}

export type SizeTierId = "Normal" | "Big" | "Large" | "Huge" | "Massive" | "Gigantic" | "Colossal"

export type SizeTierDef = {
	id: SizeTierId,
	label: string,
	mult: number,
	scale: number,
	oddsText: string,
	oddsDenom: number,
	color: Color3,
}

export type BiomeTab = "World" | "Mystery" | "Special"

export type BiomeId =
	"BarangayYard"
	| "Palengke"
	| "FiestaPlaza"
	| "RiceTerraces"
	| "MayonRidge"
	| "ChocolateHills"
	| "EnchantedForest"
	| "PearlSea"
	| "MythicDiwata"
	| "BathalaSky"

export type BiomeDef = {
	id: BiomeId,
	name: string,
	index: number,
	minDist: number,
	maxDist: number,
	requiredRange: number,
	color: Color3,
	accentColor: Color3,
	tab: BiomeTab,
	trophyIds: { TrophyId },
	trailId: string,
	trailName: string,
	trailBonus: number,
	trailColor: Color3,
}

export type DummyStageDef = {
	stage: number,
	name: string,
	cost: number,
	gainPerShot: number,
	color: Color3,
	accentColor: Color3,
	material: Enum.Material,
	scale: number,
}

export type PenSlotTierDef = {
	tier: number,
	slots: number,
	cost: number,
	label: string,
}

export type ProgressionGameId =
	"TumbangPreso"
	| "HampasPalayok"
	| "LuksongTinik"
	| "PaloSebo"
	| "OpenRange"

export type GameStatTierDef = {
	level: number,
	label: string,
	requiredStat: number,
	mult: number,
	reachMult: number,
	reachLabel: string,
}

export type GameProgressionDef = {
	id: ProgressionGameId,
	order: number,
	title: string,
	subtitle: string,
	accentColor: Color3,
	unlockCost: number,
	statName: string,
	prevGameId: ProgressionGameId?,
	prevMilestoneTarget: number?,
	prevMilestoneLabel: string?,
	warpCFrame: CFrame,
	tiers: { GameStatTierDef },
}

export type MapWaypointDef = {
	id: string,
	label: string,
	subtitle: string,
	accentColor: Color3,
	cframe: CFrame?,
}

export type GachaCrateDef = {
	id: GachaCrateId,
	name: string,
	price: number,
	accentColor: Color3,
	oddsSummary: string,
	odds: { [RarityTier]: number },
}

export type TrophyVariantDef = {
	id: TrophyVariantId,
	label: string,
	multiplier: number,
	scale: number,
	weight: number,
	color: Color3,
}

export type TrophyPartSpec = {
	name: string,
	shape: "Block" | "Ball" | "Cylinder" | "Wedge",
	size: Vector3,
	offset: CFrame,
	color: Color3,
	material: Enum.Material,
	transparency: number?,
	neon: boolean?,
}

export type TrophyDef = {
	id: TrophyId,
	name: string,
	rarity: RarityTier,
	biomeId: BiomeId,
	setId: TrophySetId,
	basePhpPerSec: number,
	basePhpPerMin: number,
	silhouette: string,
	moveStyle: MoveStyle,
	primaryColor: Color3,
	accentColor: Color3,
	modelParts: { TrophyPartSpec },
}

export type TrophySetDef = {
	id: TrophySetId,
	name: string,
	bonusMultiplier: number, -- e.g. 0.05 = +5%
	trophyIds: { TrophyId },
}

export type ResidentialLotDef = {
	id: number,
	label: string,
	originPos: Vector3,
	lookAtPos: Vector3,
	lotSize: Vector3,
	spawnCFrame: CFrame,
	homeReturnCFrame: CFrame,
	trainerPos: Vector3,
	teleporterPos: Vector3,
	arenaWarpCFrame: CFrame,
}

export type OpenRangeZoneDef = {
	id: number,
	name: string,
	minDist: number,
	maxDist: number,
	phpReward: number,
	color: Color3,
	rarity: RarityTier,
}

export type AudioTrackDef = {
	title: string,
	id: string,
}

export type BahayStageDef = {
	stage: number,
	name: string,
	cost: number,
	pedestalSlots: number,
	basePhpPerMin: number,
	incomeMult: number,
	bonusRange: number,
	trainMult: number,
	luckBonus: number,
	perkLabel: string,
	summary: string,
	accentColor: Color3,
}

export type OddsRowDef = {
	id: string,
	label: string,
	multText: string,
	color: Color3,
	avgText: string,
	maxText: string,
	luckyText: string,
}

export type OddsTableResult = {
	gearName: string,
	diceSummary: string,
	avgLuck: number,
	maxLuck: number,
	luckyLuck: number,
	mutations: { OddsRowDef },
	sizes: { OddsRowDef },
}

local GameConfig = {}

GameConfig.GameTitle = "BARANGAY FIESTA!"
GameConfig.CurrencyName = "Php"
GameConfig.CurrencySymbol = "Php "
GameConfig.StarterBarya = 50

-- Simulator Big-Number Formatter (K, M, B, T, Qa, Qi, Sx, Sp, Oc)
local NUMBER_SUFFIXES: { { threshold: number, suffix: string } } = {
	{ threshold = 1e27, suffix = "Oc" },
	{ threshold = 1e24, suffix = "Sp" },
	{ threshold = 1e21, suffix = "Sx" },
	{ threshold = 1e18, suffix = "Qi" },
	{ threshold = 1e15, suffix = "Qa" },
	{ threshold = 1e12, suffix = "T" },
	{ threshold = 1e9, suffix = "B" },
	{ threshold = 1e6, suffix = "M" },
	{ threshold = 1e3, suffix = "K" },
}

function GameConfig.formatNumber(n: number): string
	if n ~= n then
		return "0"
	end
	if n == math.huge then
		return "INF"
	end
	if n == -math.huge then
		return "-INF"
	end

	local sign = if n < 0 then "-" else ""
	local absN = math.abs(n)
	if absN < 1000 then
		return sign .. tostring(math.floor(absN + 0.5))
	end

	for i, entry in ipairs(NUMBER_SUFFIXES) do
		if absN >= entry.threshold then
			local scaled = absN / entry.threshold
			-- Avoid formatting 999.999K as "1000K"; bump to next higher suffix when available
			if scaled >= 999.995 and i > 1 then
				local higher = NUMBER_SUFFIXES[i - 1]
				scaled = absN / higher.threshold
				local formattedHigher = string.format("%.2f", scaled):gsub("%.?0+$", "")
				return sign .. formattedHigher .. higher.suffix
			end
			local formatted = string.format("%.2f", scaled):gsub("%.?0+$", "")
			return sign .. formatted .. entry.suffix
		end
	end

	return sign .. tostring(math.floor(absN + 0.5))
end

function GameConfig.formatPhp(n: number): string
	return GameConfig.CurrencySymbol .. GameConfig.formatNumber(n)
end

function GameConfig.formatPhpPerSec(n: number): string
	return GameConfig.formatPhp(n) .. "/s"
end

-- Classic playful fiesta color palette
GameConfig.Colors = {
	SunYellow = Color3.fromRGB(255, 209, 42),
	FiestaRed = Color3.fromRGB(239, 68, 68),
	LeafGreen = Color3.fromRGB(34, 197, 94),
	SkyBlue = Color3.fromRGB(56, 189, 248),
	CourtBlue = Color3.fromRGB(37, 99, 235),
	CourtConcrete = Color3.fromRGB(218, 212, 198),
	DykeConcrete = Color3.fromRGB(168, 166, 158),
	RiverBlue = Color3.fromRGB(45, 168, 224),
	Cream = Color3.fromRGB(255, 248, 225),
	WarmWood = Color3.fromRGB(180, 122, 64),
	Bamboo = Color3.fromRGB(163, 190, 76),
	DarkOutline = Color3.fromRGB(34, 28, 26),
	White = Color3.fromRGB(255, 255, 255),
}

-- Rarity Tier System (Common -> Celestial)
GameConfig.Rarities = {
	Common = {
		id = "Common",
		label = "COMMON",
		color = Color3.fromRGB(168, 176, 186),
		multiplier = 1.0,
		announcement = "COMMON WIN!",
	},
	Uncommon = {
		id = "Uncommon",
		label = "UNCOMMON",
		color = Color3.fromRGB(34, 197, 94),
		multiplier = 1.12,
		announcement = "UNCOMMON BONUS!",
	},
	Rare = {
		id = "Rare",
		label = "RARE",
		color = Color3.fromRGB(56, 189, 248),
		multiplier = 1.25,
		announcement = "RARE BONUS!",
	},
	Epic = {
		id = "Epic",
		label = "EPIC",
		color = Color3.fromRGB(168, 85, 247),
		multiplier = 1.5,
		announcement = "EPIC BONUS!",
	},
	Legendary = {
		id = "Legendary",
		label = "LEGENDARY",
		color = Color3.fromRGB(255, 209, 42),
		multiplier = 2.0,
		announcement = "LEGENDARY BONUS!",
	},
	Mythic = {
		id = "Mythic",
		label = "MYTHIC",
		color = Color3.fromRGB(244, 63, 94),
		multiplier = 2.75,
		announcement = "MYTHIC BONUS!",
	},
	Celestial = {
		id = "Celestial",
		label = "CELESTIAL",
		color = Color3.fromRGB(45, 245, 216),
		multiplier = 3.5,
		announcement = "CELESTIAL JACKPOT!",
	},
} :: { [RarityTier]: RarityDef }

GameConfig.RarityOrder = {
	"Common",
	"Uncommon",
	"Rare",
	"Epic",
	"Legendary",
	"Mythic",
	"Celestial",
} :: { RarityTier }

local shopBoothPos = Vector3.new(74, 2, -30)
local shopOriginCFrame = CFrame.lookAt(shopBoothPos, Vector3.new(0, shopBoothPos.Y, 0))
local shopPadCFrame = shopOriginCFrame * CFrame.new(0, 0.3, -9.2)

GameConfig.Plaza = {
	FloorTopY = 2,
	SpawnPos = Vector3.new(29, 5, 12), -- Offset laterally so East hoop pole never bisects Tumbang Preso sign
	ShopBoothPos = shopBoothPos,
	ShopOriginCFrame = shopOriginCFrame,
	ShopPadCFrame = shopPadCFrame,
	ShopPadPos = shopPadCFrame.Position,
	ShowcasePos = Vector3.new(-74, 2, 28),
	GachaWarpCFrame = CFrame.lookAt(Vector3.new(-62, 5.2, -30), Vector3.new(-74, 5.2, -30)),
}

-- Scaled Living Barangay environment landmarks (shared across builder & controllers)
GameConfig.Environment = {
	WorldSize = Vector3.new(1000, 4, 1000),
	TownFootprintSize = Vector3.new(620, 0.5, 620),
	CourtCenter = Vector3.new(0, 2, 0),
	CourtOuterSize = Vector3.new(92, 0.5, 92),
	CourtPlaySize = Vector3.new(68, 0.55, 48),
	BoulevardStartZ = 390,
	BoulevardEndZ = 48,
	BoulevardWidth = 40,
	CourtEntrancePos = Vector3.new(0, 5, 50),
	CourtEntranceLookAt = Vector3.new(0, 5, 0),
	StagePos = Vector3.new(-114, 2, -76),
	DykeZ = -102,
	RiverCenterZ = -124,
	RiverWidth = 34,
	BridgeCenterX = 0,
	LookoutPos = Vector3.new(0, 2, -156),
	ArenaWarpCFrame = CFrame.lookAt(Vector3.new(0, 5.2, 54), Vector3.new(0, 5.2, 0)),
}

-- Copyright-free classical & cozy lobby background music playlist
GameConfig.Audio = {
	DefaultVolume = 0.18,
	DefaultMusicId = "rbxassetid://1848354536",
	Tracks = {
		{ title = "Clair de Lune", id = "rbxassetid://1848354536" },
		{ title = "Morning Mood", id = "rbxassetid://1837879082" },
		{ title = "Vivaldi Spring", id = "rbxassetid://1836798379" },
		{ title = "Gymnopedie No. 1", id = "rbxassetid://9045766377" },
		{ title = "Rondo Alla Turca", id = "rbxassetid://1845554017" },
	} :: { AudioTrackDef },
}

-- Canonical geometry constants shared by BarangayBuilder & FiestaController
GameConfig.ZoneGeometry = {
	PaloSebo = {
		PoleBasePos = Vector3.new(-58, 2, -76),
		PoleHeight = 46,
		PoleRadius = 0.85,
		MatRadius = 12,
	},
	TumbangPreso = {
		ThrowLineX = 114,
		CanBasePos = Vector3.new(138, 2, 0),
		CanHeight = 3.2,
		CanRadius = 1.25,
		LaneZ = 0,
	},
	LuksongTinik = {
		LaneStartX = 44,
		BarX = 64,
		LaneEndX = 80,
		LaneZ = -76,
		BaseBarHeight = 2.2,
		BarRisePerRound = 1.05,
	},
	HampasPalayok = {
		ArchCenterPos = Vector3.new(76, 2, 32),
		ArchHeight = 18,
		RopeLength = 8.5,
		PotRadius = 2.3,
		PlayerPos = Vector3.new(69, 5, 32),
	},
	TrainingCorner = {
		PadPos = Vector3.new(-116, 2.3, 0),
		StandPos = Vector3.new(-120, 5, 0),
		TargetPos = Vector3.new(-136, 2, 0),
		AutoGainPerThrow = 5,
		BonusTapGain = 15,
		AutoIntervalSeconds = 1.2,
	},
	GachaStation = {
		StationPos = Vector3.new(-74, 2, -30),
		PadPos = Vector3.new(-62, 2.3, -30),
		PedestalCount = 6,
	},
}

-- Multi-Tier Open Fiesta Range across the North Creek Bridge (10 Biomes x 50 studs = 500 studs)
GameConfig.OpenRange = {
	FiringLineZ = -170,
	EndZ = -670,
	Width = 260,
	BaseY = 2,
	Zones = {
		{
			id = 1,
			name = "Barangay Yard",
			minDist = 0,
			maxDist = 50,
			phpReward = 15,
			color = Color3.fromRGB(76, 175, 80),
			rarity = "Common",
		},
		{
			id = 2,
			name = "Palengke",
			minDist = 50,
			maxDist = 100,
			phpReward = 45,
			color = Color3.fromRGB(245, 158, 11),
			rarity = "Uncommon",
		},
		{
			id = 3,
			name = "Fiesta Plaza",
			minDist = 100,
			maxDist = 150,
			phpReward = 120,
			color = Color3.fromRGB(56, 189, 248),
			rarity = "Rare",
		},
		{
			id = 4,
			name = "Rice Terraces",
			minDist = 150,
			maxDist = 200,
			phpReward = 350,
			color = Color3.fromRGB(34, 197, 94),
			rarity = "Rare",
		},
		{
			id = 5,
			name = "Mayon Ridge",
			minDist = 200,
			maxDist = 250,
			phpReward = 1200,
			color = Color3.fromRGB(239, 68, 68),
			rarity = "Epic",
		},
		{
			id = 6,
			name = "Chocolate Hills",
			minDist = 250,
			maxDist = 300,
			phpReward = 4500,
			color = Color3.fromRGB(148, 94, 52),
			rarity = "Epic",
		},
		{
			id = 7,
			name = "Enchanted Forest",
			minDist = 300,
			maxDist = 350,
			phpReward = 18000,
			color = Color3.fromRGB(168, 85, 247),
			rarity = "Legendary",
		},
		{
			id = 8,
			name = "Pearl Sea",
			minDist = 350,
			maxDist = 400,
			phpReward = 75000,
			color = Color3.fromRGB(14, 165, 233),
			rarity = "Legendary",
		},
		{
			id = 9,
			name = "Mythic Diwata",
			minDist = 400,
			maxDist = 450,
			phpReward = 350000,
			color = Color3.fromRGB(244, 63, 94),
			rarity = "Mythic",
		},
		{
			id = 10,
			name = "Bathala Sky",
			minDist = 450,
			maxDist = 500,
			phpReward = 1500000,
			color = Color3.fromRGB(45, 245, 216),
			rarity = "Celestial",
		},
	} :: { OpenRangeZoneDef },
}

-- Unlockable Tumbang Preso Throwing Lines (driven by Throw Power from Training Corner)
GameConfig.ThrowLines = {
	{
		id = 1,
		name = "Rookie Line",
		requiredPower = 0,
		multiplier = 1.0,
		throwLineX = 114,
		color = Color3.fromRGB(255, 255, 255),
	},
	{
		id = 2,
		name = "Barangay Champion Line",
		requiredPower = 100,
		multiplier = 1.5,
		throwLineX = 108,
		color = Color3.fromRGB(255, 209, 42),
	},
	{
		id = 3,
		name = "Fiesta Legend Line",
		requiredPower = 250,
		multiplier = 2.0,
		throwLineX = 102,
		color = Color3.fromRGB(56, 189, 248),
	},
} :: { ThrowLineDef }

GameConfig.Minigames = {
	PaloSebo = {
		id = "PaloSebo",
		title = "PALO SEBO",
		subtitle = "Tap fast to climb the greased bamboo pole!",
		actionVerb = "CLIMB!",
		tag = "CLIMB",
		rewardRangeText = "Php 55 - 220",
		accentColor = Color3.fromRGB(239, 68, 68),
		centerPos = Vector3.new(-58, 2, -76),
		entryPadPos = Vector3.new(-46, 2.3, -64),
		baseReward = 55,
		maxRewardPerCall = 450,
		cooldownSeconds = 0.7,
	},
	TumbangPreso = {
		id = "TumbangPreso",
		title = "TUMBANG PRESO",
		subtitle = "Aim & throw your Tsinelas to knock down the can!",
		actionVerb = "THROW!",
		tag = "THROW",
		rewardRangeText = "Php 25 - 180",
		accentColor = Color3.fromRGB(56, 189, 248),
		centerPos = Vector3.new(124, 2, 0),
		entryPadPos = Vector3.new(108, 2.3, 0),
		baseReward = 25,
		maxRewardPerCall = 450,
		cooldownSeconds = 0.7,
	},
	LuksongTinik = {
		id = "LuksongTinik",
		title = "LUKSONG TINIK",
		subtitle = "Time your jump to clear the rising bar!",
		actionVerb = "JUMP!",
		tag = "JUMP",
		rewardRangeText = "Php 25 - 260",
		accentColor = Color3.fromRGB(34, 197, 94),
		centerPos = Vector3.new(64, 2, -76),
		entryPadPos = Vector3.new(44, 2.3, -68),
		baseReward = 25,
		maxRewardPerCall = 450,
		cooldownSeconds = 0.6,
	},
	HampasPalayok = {
		id = "HampasPalayok",
		title = "HAMPAS PALAYOK",
		subtitle = "Swing when the clay pot crosses the star!",
		actionVerb = "SWING!",
		tag = "SMASH",
		rewardRangeText = "Php 35 - 240",
		accentColor = Color3.fromRGB(255, 168, 38),
		centerPos = Vector3.new(76, 2, 32),
		entryPadPos = Vector3.new(60, 2.3, 32),
		baseReward = 35,
		maxRewardPerCall = 450,
		cooldownSeconds = 0.6,
	},
} :: { [MinigameId]: MinigameDef }

GameConfig.MinigameOrder = {
	"PaloSebo",
	"TumbangPreso",
	"LuksongTinik",
	"HampasPalayok",
} :: { MinigameId }

GameConfig.ShopItems = {
	{
		id = "RainbowTrail",
		name = "Fiesta Rainbow Trail",
		description = "Leaves a colorful banderitas rainbow behind you!",
		price = 75,
		rarity = "Rare",
		accentColor = Color3.fromRGB(56, 189, 248),
	},
	{
		id = "GoldenTsinelas",
		name = "Golden Tsinelas",
		description = "Throws a shiny gold slipper & gives +15% Php!",
		price = 120,
		rarity = "Epic",
		accentColor = Color3.fromRGB(168, 85, 247),
	},
	{
		id = "FiestaSalakot",
		name = "Fiesta Salakot Hat",
		description = "Classic woven Salakot hat with golden sparkles!",
		price = 180,
		rarity = "Legendary",
		accentColor = Color3.fromRGB(255, 209, 42),
	},
	{
		id = "TurboBoots",
		name = "Turbo Fiesta Boots",
		description = "Run super fast (+8 speed) around the Barangay!",
		price = 250,
		rarity = "Legendary",
		accentColor = Color3.fromRGB(255, 209, 42),
	},
	{
		id = "MythicFiestaAura",
		name = "Mythic Fiesta Aura",
		description = "Blazing crimson-gold lobby glow & mythic fiesta trail!",
		price = 420,
		rarity = "Mythic",
		accentColor = Color3.fromRGB(244, 63, 94),
	},
	{
		id = "CelestialBituinCrown",
		name = "Celestial Bituin Halo",
		description = "Radiant starlight halo & celestial ribbon trail!",
		price = 750,
		rarity = "Celestial",
		accentColor = Color3.fromRGB(45, 245, 216),
	},
} :: { ShopItemDef }

-- ============================================================================
-- MILESTONE 5: GACHA PALAYOK CATALOG, VARIANTS, FOLKLORE & COLLECTION SETS
-- ============================================================================
GameConfig.GachaCrates = {
	CommonPalayok = {
		id = "CommonPalayok",
		name = "Common Palayok",
		price = 100,
		accentColor = Color3.fromRGB(194, 96, 46),
		oddsSummary = "Common 62% · Rare 28% · Epic 8% · Leg 2%",
		odds = {
			Common = 44,
			Uncommon = 24,
			Rare = 22,
			Epic = 8,
			Legendary = 1.8,
			Mythic = 0.2,
			Celestial = 0,
		},
	},
	GoldenPalayok = {
		id = "GoldenPalayok",
		name = "Golden Palayok",
		price = 1500,
		accentColor = Color3.fromRGB(255, 209, 42),
		oddsSummary = "Common 18% · Rare 48% · Epic 25% · Leg+ 9%",
		odds = {
			Common = 12,
			Uncommon = 16,
			Rare = 38,
			Epic = 25,
			Legendary = 7.5,
			Mythic = 1.3,
			Celestial = 0.2,
		},
	},
	RoyalPalayok = {
		id = "RoyalPalayok",
		name = "Royal Palayok",
		price = 25000,
		accentColor = Color3.fromRGB(168, 85, 247),
		oddsSummary = "Rare 22% · Epic 44% · Leg 26% · Mythic+ 8%",
		odds = {
			Common = 0,
			Uncommon = 0,
			Rare = 22,
			Epic = 44,
			Legendary = 26,
			Mythic = 7,
			Celestial = 1,
		},
	},
	MythicPalayok = {
		id = "MythicPalayok",
		name = "Mythic Palayok",
		price = 5000000,
		accentColor = Color3.fromRGB(244, 63, 94),
		oddsSummary = "Epic 18% · Leg 42% · Mythic 32% · Celestial 8%",
		odds = {
			Common = 0,
			Uncommon = 0,
			Rare = 0,
			Epic = 18,
			Legendary = 42,
			Mythic = 32,
			Celestial = 8,
		},
	},
	CelestialPalayok = {
		id = "CelestialPalayok",
		name = "Celestial Palayok",
		price = 1000000000,
		accentColor = Color3.fromRGB(45, 245, 216),
		oddsSummary = "Legendary 15% · Mythic 45% · Celestial 40%",
		odds = {
			Common = 0,
			Uncommon = 0,
			Rare = 0,
			Epic = 0,
			Legendary = 15,
			Mythic = 45,
			Celestial = 40,
		},
	},
} :: { [GachaCrateId]: GachaCrateDef }

GameConfig.GachaCrateOrder = {
	"CommonPalayok",
	"GoldenPalayok",
	"RoyalPalayok",
	"MythicPalayok",
	"CelestialPalayok",
} :: { GachaCrateId }

GameConfig.TrophyVariants = {
	Normal = {
		id = "Normal",
		label = "NORMAL",
		multiplier = 1.0,
		scale = 1.0,
		weight = 62,
		color = Color3.fromRGB(214, 220, 228),
	},
	Silver = {
		id = "Silver",
		label = "SILVER",
		multiplier = 1.5,
		scale = 1.05,
		weight = 20,
		color = Color3.fromRGB(206, 218, 232),
	},
	Golden = {
		id = "Golden",
		label = "GOLDEN",
		multiplier = 2.5,
		scale = 1.12,
		weight = 11,
		color = Color3.fromRGB(255, 209, 42),
	},
	Crystal = {
		id = "Crystal",
		label = "CRYSTAL",
		multiplier = 5.0,
		scale = 1.2,
		weight = 5,
		color = Color3.fromRGB(112, 224, 255),
	},
	Bathala = {
		id = "Bathala",
		label = "BATHALA",
		multiplier = 10.0,
		scale = 1.3,
		weight = 2,
		color = Color3.fromRGB(45, 245, 216),
	},
} :: { [TrophyVariantId]: TrophyVariantDef }

GameConfig.TrophyVariantOrder = {
	"Normal",
	"Silver",
	"Golden",
	"Crystal",
	"Bathala",
} :: { TrophyVariantId }

local function partSpec(
	name: string,
	shape: "Block" | "Ball" | "Cylinder" | "Wedge",
	size: Vector3,
	offset: CFrame,
	color: Color3,
	material: Enum.Material,
	transparency: number?,
	neon: boolean?
): TrophyPartSpec
	return {
		name = name,
		shape = shape,
		size = size,
		offset = offset,
		color = color,
		material = material,
		transparency = transparency,
		neon = neon,
	}
end

local CYL_UP = CFrame.Angles(0, 0, math.rad(90))

-- Living 3D Filipino Folklore & Mythic Hero builders (zero plinths - roaming silhouettes)
local function makeImpParts(
	bodyCol: Color3,
	hatCol: Color3,
	accentCol: Color3,
	glow: boolean?
): { TrophyPartSpec }
	local accentMat = if glow then Enum.Material.Neon else Enum.Material.Metal
	return {
		partSpec("FootL", "Ball", Vector3.new(0.42, 0.32, 0.56), CFrame.new(-0.34, 0.16, -0.05), Color3.fromRGB(96, 62, 38), Enum.Material.SmoothPlastic),
		partSpec("FootR", "Ball", Vector3.new(0.42, 0.32, 0.56), CFrame.new(0.34, 0.16, -0.05), Color3.fromRGB(96, 62, 38), Enum.Material.SmoothPlastic),
		partSpec("Torso", "Ball", Vector3.new(1.08, 1.05, 0.96), CFrame.new(0, 0.86, 0), bodyCol, Enum.Material.SmoothPlastic),
		partSpec("Belt", "Cylinder", Vector3.new(0.22, 1.12, 1.02), CFrame.new(0, 0.66, 0) * CYL_UP, accentCol, accentMat, nil, glow),
		partSpec("LeftArm", "Cylinder", Vector3.new(0.68, 0.24, 0.24), CFrame.new(-0.68, 0.94, -0.1) * CFrame.Angles(0, 0, math.rad(28)), bodyCol, Enum.Material.SmoothPlastic),
		partSpec("RightArm", "Cylinder", Vector3.new(0.68, 0.24, 0.24), CFrame.new(0.68, 0.94, -0.1) * CFrame.Angles(0, 0, math.rad(-28)), bodyCol, Enum.Material.SmoothPlastic),
		partSpec("Head", "Ball", Vector3.new(0.92, 0.88, 0.9), CFrame.new(0, 1.72, -0.04), Color3.fromRGB(224, 178, 138), Enum.Material.SmoothPlastic),
		partSpec("Eyes", "Block", Vector3.new(0.64, 0.18, 0.16), CFrame.new(0, 1.78, -0.44), accentCol, Enum.Material.Neon, nil, true),
		partSpec("HatBrim", "Cylinder", Vector3.new(0.18, 1.48, 1.48), CFrame.new(0, 2.12, 0) * CYL_UP, hatCol, Enum.Material.Fabric),
		partSpec("HeadCrown", "Wedge", Vector3.new(0.76, 1.02, 0.76), CFrame.new(0, 2.68, 0), hatCol, Enum.Material.Fabric),
	}
end

local function makeGiantParts(
	skinCol: Color3,
	clothCol: Color3,
	accentCol: Color3,
	mat: Enum.Material,
	glow: boolean?
): { TrophyPartSpec }
	local accentMat = if glow then Enum.Material.Neon else Enum.Material.Metal
	return {
		partSpec("LegL", "Block", Vector3.new(0.56, 1.08, 0.56), CFrame.new(-0.48, 0.54, 0), skinCol, mat),
		partSpec("LegR", "Block", Vector3.new(0.56, 1.08, 0.56), CFrame.new(0.48, 0.54, 0), skinCol, mat),
		partSpec("Belt", "Block", Vector3.new(1.62, 0.44, 1.06), CFrame.new(0, 1.24, 0), clothCol, Enum.Material.Fabric),
		partSpec("Torso", "Block", Vector3.new(1.78, 1.32, 1.12), CFrame.new(0, 2.02, 0), skinCol, mat),
		partSpec("ShoulderL", "Ball", Vector3.new(0.72, 0.72, 0.72), CFrame.new(-1.08, 2.48, 0), clothCol, Enum.Material.SmoothPlastic),
		partSpec("ShoulderR", "Ball", Vector3.new(0.72, 0.72, 0.72), CFrame.new(1.08, 2.48, 0), clothCol, Enum.Material.SmoothPlastic),
		partSpec("LeftArm", "Block", Vector3.new(0.48, 1.38, 0.48), CFrame.new(-1.18, 1.88, -0.1) * CFrame.Angles(math.rad(-14), 0, math.rad(12)), skinCol, mat),
		partSpec("RightArm", "Block", Vector3.new(0.48, 1.38, 0.48), CFrame.new(1.18, 1.88, -0.1) * CFrame.Angles(math.rad(-14), 0, math.rad(-12)), skinCol, mat),
		partSpec("Head", "Ball", Vector3.new(0.96, 0.94, 0.94), CFrame.new(0, 3.04, -0.06), skinCol, mat),
		partSpec("Eyes", "Block", Vector3.new(0.68, 0.2, 0.18), CFrame.new(0, 3.12, -0.48), accentCol, Enum.Material.Neon, nil, true),
		partSpec("HeadCrown", "Wedge", Vector3.new(0.34, 0.58, 0.52), CFrame.new(0, 3.58, 0.04), accentCol, accentMat, nil, glow),
	}
end

local function makeHeroParts(
	armorCol: Color3,
	capeCol: Color3,
	accentCol: Color3,
	weaponCol: Color3,
	glow: boolean?
): { TrophyPartSpec }
	local weapMat = if glow then Enum.Material.Neon else Enum.Material.Metal
	return {
		partSpec("LegL", "Block", Vector3.new(0.38, 0.98, 0.38), CFrame.new(-0.28, 0.49, 0), Color3.fromRGB(54, 46, 56), Enum.Material.SmoothPlastic),
		partSpec("LegR", "Block", Vector3.new(0.38, 0.98, 0.38), CFrame.new(0.28, 0.49, 0), Color3.fromRGB(54, 46, 56), Enum.Material.SmoothPlastic),
		partSpec("Torso", "Block", Vector3.new(1.12, 1.18, 0.62), CFrame.new(0, 1.56, 0), armorCol, Enum.Material.SmoothPlastic),
		partSpec("AuraCore", "Ball", Vector3.new(0.44, 0.44, 0.2), CFrame.new(0, 1.66, -0.34), accentCol, Enum.Material.Neon, nil, true),
		partSpec("Cape", "Block", Vector3.new(1.18, 1.48, 0.14), CFrame.new(0, 1.44, 0.42) * CFrame.Angles(math.rad(14), 0, 0), capeCol, Enum.Material.Fabric),
		partSpec("LeftArm", "Block", Vector3.new(0.32, 0.96, 0.32), CFrame.new(-0.76, 1.56, -0.08) * CFrame.Angles(math.rad(-16), 0, math.rad(10)), armorCol, Enum.Material.SmoothPlastic),
		partSpec("RightArm", "Block", Vector3.new(0.32, 0.96, 0.32), CFrame.new(0.76, 1.72, -0.26) * CFrame.Angles(math.rad(-52), 0, math.rad(-14)), armorCol, Enum.Material.SmoothPlastic),
		partSpec("Weapon", "Block", Vector3.new(0.16, 1.68, 0.12), CFrame.new(0.88, 2.38, -0.68) * CFrame.Angles(math.rad(-18), 0, 0), weaponCol, weapMat, nil, glow),
		partSpec("Head", "Ball", Vector3.new(0.76, 0.78, 0.76), CFrame.new(0, 2.52, 0), Color3.fromRGB(224, 174, 132), Enum.Material.SmoothPlastic),
		partSpec("Eyes", "Block", Vector3.new(0.52, 0.14, 0.14), CFrame.new(0, 2.56, -0.36), accentCol, Enum.Material.Neon, nil, true),
		partSpec("HeadCrown", "Cylinder", Vector3.new(0.24, 0.86, 0.86), CFrame.new(0, 2.78, 0) * CYL_UP, accentCol, Enum.Material.Metal),
	}
end

local function makeWitchParts(
	robeCol: Color3,
	trimCol: Color3,
	glowCol: Color3
): { TrophyPartSpec }
	return {
		partSpec("RobeBase", "Cylinder", Vector3.new(1.15, 1.24, 1.24), CFrame.new(0, 0.58, 0) * CYL_UP, robeCol, Enum.Material.Fabric),
		partSpec("Torso", "Block", Vector3.new(0.98, 1.05, 0.68), CFrame.new(0, 1.58, 0), robeCol, Enum.Material.SmoothPlastic),
		partSpec("Shawl", "Block", Vector3.new(1.32, 0.34, 0.82), CFrame.new(0, 2.02, 0), trimCol, Enum.Material.Fabric),
		partSpec("Cape", "Block", Vector3.new(1.14, 1.46, 0.14), CFrame.new(0, 1.38, 0.44) * CFrame.Angles(math.rad(14), 0, 0), trimCol, Enum.Material.Fabric),
		partSpec("LeftArm", "Block", Vector3.new(0.26, 0.88, 0.26), CFrame.new(-0.68, 1.54, -0.1) * CFrame.Angles(math.rad(-18), 0, math.rad(14)), robeCol, Enum.Material.SmoothPlastic),
		partSpec("RightArm", "Block", Vector3.new(0.26, 0.88, 0.26), CFrame.new(0.68, 1.58, -0.18) * CFrame.Angles(math.rad(-32), 0, math.rad(-12)), robeCol, Enum.Material.SmoothPlastic),
		partSpec("Head", "Ball", Vector3.new(0.74, 0.76, 0.74), CFrame.new(0, 2.48, -0.04), Color3.fromRGB(196, 184, 172), Enum.Material.SmoothPlastic),
		partSpec("HeadCrown", "Wedge", Vector3.new(0.94, 0.92, 0.96), CFrame.new(0, 2.66, 0.08), robeCol, Enum.Material.Fabric),
		partSpec("Eyes", "Block", Vector3.new(0.52, 0.14, 0.14), CFrame.new(0, 2.52, -0.38), glowCol, Enum.Material.Neon, nil, true),
		partSpec("Staff", "Cylinder", Vector3.new(2.25, 0.14, 0.14), CFrame.new(0.84, 1.32, -0.22) * CYL_UP, Color3.fromRGB(96, 62, 38), Enum.Material.Wood),
		partSpec("AuraCore", "Ball", Vector3.new(0.48, 0.48, 0.48), CFrame.new(0.84, 2.54, -0.22), glowCol, Enum.Material.Neon, nil, true),
	}
end

local function makeWingedParts(
	bodyCol: Color3,
	wingCol: Color3,
	accentCol: Color3,
	mat: Enum.Material,
	glow: boolean?
): { TrophyPartSpec }
	local accentMat = if glow then Enum.Material.Neon else Enum.Material.Metal
	return {
		partSpec("Body", "Ball", Vector3.new(1.06, 0.96, 1.56), CFrame.new(0, 1.52, 0), bodyCol, mat),
		partSpec("Head", "Ball", Vector3.new(0.66, 0.64, 0.74), CFrame.new(0, 2.06, -0.78), bodyCol, mat),
		partSpec("Eyes", "Block", Vector3.new(0.54, 0.14, 0.16), CFrame.new(0, 2.12, -1.1), accentCol, Enum.Material.Neon, nil, true),
		partSpec("Beak", "Wedge", Vector3.new(0.24, 0.48, 0.28), CFrame.new(0, 2.04, -1.26) * CFrame.Angles(math.rad(-90), 0, 0), accentCol, accentMat, nil, glow),
		partSpec("HeadCrown", "Wedge", Vector3.new(0.2, 0.58, 0.66), CFrame.new(0, 2.56, -0.66), accentCol, accentMat, nil, glow),
		partSpec("LeftWing", "Wedge", Vector3.new(0.2, 1.68, 1.42), CFrame.new(-1.14, 1.94, 0.04) * CFrame.Angles(0, 0, math.rad(48)), wingCol, accentMat, nil, glow),
		partSpec("RightWing", "Wedge", Vector3.new(0.2, 1.68, 1.42), CFrame.new(1.14, 1.94, 0.04) * CFrame.Angles(0, 0, math.rad(-48)), wingCol, accentMat, nil, glow),
		partSpec("TailSegment1", "Block", Vector3.new(0.76, 0.2, 0.68), CFrame.new(0, 1.54, 0.96) * CFrame.Angles(math.rad(16), 0, 0), accentCol, accentMat, nil, glow),
		partSpec("TailSegment2", "Block", Vector3.new(0.96, 0.18, 0.68), CFrame.new(0, 1.66, 1.54) * CFrame.Angles(math.rad(22), 0, 0), wingCol, accentMat, nil, glow),
		partSpec("TailSegment3", "Wedge", Vector3.new(1.12, 0.16, 0.72), CFrame.new(0, 1.82, 2.12) * CFrame.Angles(math.rad(28), 0, 0), accentCol, Enum.Material.Neon, nil, true),
	}
end

local function makeDiwataParts(
	gownCol: Color3,
	auraCol: Color3,
	crownCol: Color3,
	glow: boolean?
): { TrophyPartSpec }
	local auraMat = if glow then Enum.Material.Neon else Enum.Material.Glass
	return {
		partSpec("GownSkirt", "Cylinder", Vector3.new(1.38, 1.22, 1.22), CFrame.new(0, 1.05, 0) * CYL_UP, gownCol, Enum.Material.Fabric),
		partSpec("Torso", "Block", Vector3.new(0.86, 0.94, 0.52), CFrame.new(0, 2.02, 0), gownCol, Enum.Material.SmoothPlastic),
		partSpec("Cape", "Block", Vector3.new(1.08, 1.52, 0.12), CFrame.new(0, 1.56, 0.42) * CFrame.Angles(math.rad(18), 0, 0), auraCol, auraMat, 0.18, glow),
		partSpec("LeftArm", "Block", Vector3.new(0.24, 0.86, 0.24), CFrame.new(-0.62, 1.96, -0.1) * CFrame.Angles(math.rad(-18), 0, math.rad(22)), Color3.fromRGB(238, 198, 168), Enum.Material.SmoothPlastic),
		partSpec("RightArm", "Block", Vector3.new(0.24, 0.86, 0.24), CFrame.new(0.62, 1.96, -0.1) * CFrame.Angles(math.rad(-18), 0, math.rad(-22)), Color3.fromRGB(238, 198, 168), Enum.Material.SmoothPlastic),
		partSpec("Head", "Ball", Vector3.new(0.72, 0.74, 0.72), CFrame.new(0, 2.86, 0), Color3.fromRGB(238, 198, 168), Enum.Material.SmoothPlastic),
		partSpec("Eyes", "Block", Vector3.new(0.48, 0.13, 0.14), CFrame.new(0, 2.9, -0.34), auraCol, Enum.Material.Neon, nil, true),
		partSpec("HeadCrown", "Cylinder", Vector3.new(0.24, 0.84, 0.84), CFrame.new(0, 3.16, 0) * CYL_UP, crownCol, auraMat, nil, glow),
		partSpec("AuraCore", "Ball", Vector3.new(0.46, 0.46, 0.46), CFrame.new(0, 2.12, -0.44), auraCol, Enum.Material.Neon, nil, true),
		partSpec("HaloRing", "Cylinder", Vector3.new(0.12, 1.78, 1.78), CFrame.new(0, 2.74, 0.36) * CFrame.Angles(0, math.rad(90), 0), auraCol, auraMat, 0.15, glow),
		partSpec("FloatRing", "Cylinder", Vector3.new(0.14, 1.92, 1.92), CFrame.new(0, 0.52, 0) * CYL_UP, auraCol, auraMat, 0.2, glow),
	}
end

local function makeBeastParts(
	hideCol: Color3,
	hornCol: Color3,
	accentCol: Color3,
	mat: Enum.Material,
	glow: boolean?
): { TrophyPartSpec }
	local hornMat = if glow then Enum.Material.Neon else Enum.Material.Marble
	return {
		partSpec("LegFL", "Block", Vector3.new(0.32, 0.86, 0.32), CFrame.new(-0.46, 0.43, -0.72), hideCol, mat),
		partSpec("LegFR", "Block", Vector3.new(0.32, 0.86, 0.32), CFrame.new(0.46, 0.43, -0.72), hideCol, mat),
		partSpec("LegRL", "Block", Vector3.new(0.32, 0.86, 0.32), CFrame.new(-0.46, 0.43, 0.72), hideCol, mat),
		partSpec("LegRR", "Block", Vector3.new(0.32, 0.86, 0.32), CFrame.new(0.46, 0.43, 0.72), hideCol, mat),
		partSpec("Body", "Block", Vector3.new(1.26, 1.02, 2.02), CFrame.new(0, 1.24, 0), hideCol, mat),
		partSpec("Head", "Block", Vector3.new(0.84, 0.76, 0.92), CFrame.new(0, 1.56, -1.24) * CFrame.Angles(math.rad(-10), 0, 0), hideCol, mat),
		partSpec("HeadCrown", "Wedge", Vector3.new(0.36, 0.48, 0.72), CFrame.new(0, 2.04, -0.96), accentCol, hornMat, nil, glow),
		partSpec("HornL", "Wedge", Vector3.new(0.24, 0.92, 0.3), CFrame.new(-0.68, 2.02, -1.16) * CFrame.Angles(math.rad(15), math.rad(30), math.rad(38)), hornCol, hornMat, nil, glow),
		partSpec("HornR", "Wedge", Vector3.new(0.24, 0.92, 0.3), CFrame.new(0.68, 2.02, -1.16) * CFrame.Angles(math.rad(15), math.rad(-30), math.rad(-38)), hornCol, hornMat, nil, glow),
		partSpec("Eyes", "Block", Vector3.new(0.74, 0.18, 0.18), CFrame.new(0, 1.66, -1.68), accentCol, Enum.Material.Neon, nil, true),
		partSpec("TailSegment1", "Block", Vector3.new(0.34, 0.32, 0.62), CFrame.new(0, 1.38, 1.24) * CFrame.Angles(math.rad(18), 0, 0), hideCol, mat),
		partSpec("TailSegment2", "Block", Vector3.new(0.26, 0.26, 0.58), CFrame.new(0, 1.54, 1.76) * CFrame.Angles(math.rad(24), 0, 0), hideCol, mat),
		partSpec("TailSegment3", "Ball", Vector3.new(0.34, 0.34, 0.42), CFrame.new(0, 1.72, 2.22), accentCol, hornMat, nil, glow),
	}
end

GameConfig.Trophies = {
	-- ========================================================================
	-- 1. BARANGAY YARD (8): Backyard Spirits & Folk Creatures
	-- ========================================================================
	BambooSipa = {
		id = "BambooSipa",
		name = "Nuno sa Punso",
		rarity = "Common",
		biomeId = "BarangayYard",
		setId = "StreetGames",
		basePhpPerSec = 2,
		basePhpPerMin = 120,
		silhouette = "NunoSaPunso",
		moveStyle = "hop",
		primaryColor = Color3.fromRGB(239, 68, 68),
		accentColor = Color3.fromRGB(78, 128, 56),
		modelParts = {
			partSpec("FootL", "Ball", Vector3.new(0.42, 0.3, 0.56), CFrame.new(-0.34, 0.15, -0.05), Color3.fromRGB(96, 62, 34), Enum.Material.Wood),
			partSpec("FootR", "Ball", Vector3.new(0.42, 0.3, 0.56), CFrame.new(0.34, 0.15, -0.05), Color3.fromRGB(96, 62, 34), Enum.Material.Wood),
			partSpec("Tunic", "Ball", Vector3.new(1.18, 1.05, 1.08), CFrame.new(0, 0.84, 0), Color3.fromRGB(78, 128, 56), Enum.Material.SmoothPlastic),
			partSpec("LeftArm", "Cylinder", Vector3.new(0.62, 0.24, 0.24), CFrame.new(-0.72, 0.96, -0.08) * CFrame.Angles(0, 0, math.rad(28)), Color3.fromRGB(78, 128, 56), Enum.Material.SmoothPlastic),
			partSpec("RightArm", "Cylinder", Vector3.new(0.62, 0.24, 0.24), CFrame.new(0.72, 0.96, -0.08) * CFrame.Angles(0, 0, math.rad(-28)), Color3.fromRGB(78, 128, 56), Enum.Material.SmoothPlastic),
			partSpec("Head", "Ball", Vector3.new(0.88, 0.84, 0.88), CFrame.new(0, 1.64, -0.04), Color3.fromRGB(224, 178, 138), Enum.Material.SmoothPlastic),
			partSpec("Eyes", "Block", Vector3.new(0.54, 0.15, 0.14), CFrame.new(0, 1.72, -0.44), Color3.fromRGB(255, 214, 72), Enum.Material.Neon, nil, true),
			partSpec("WhiteBeard", "Wedge", Vector3.new(0.68, 0.95, 0.42), CFrame.new(0, 1.12, -0.52) * CFrame.Angles(math.rad(180), 0, 0), Color3.fromRGB(246, 248, 252), Enum.Material.Fabric),
			partSpec("HatBrim", "Cylinder", Vector3.new(0.2, 1.72, 1.72), CFrame.new(0, 2.02, 0) * CYL_UP, Color3.fromRGB(218, 48, 48), Enum.Material.Fabric),
			partSpec("HeadCrown", "Wedge", Vector3.new(0.82, 1.25, 0.82), CFrame.new(0, 2.72, 0), Color3.fromRGB(239, 68, 68), Enum.Material.Fabric),
		},
	},
	ClayBanga = {
		id = "ClayBanga",
		name = "Duwende",
		rarity = "Common",
		biomeId = "BarangayYard",
		setId = "StreetGames",
		basePhpPerSec = 4,
		basePhpPerMin = 240,
		silhouette = "Duwende",
		moveStyle = "hop",
		primaryColor = Color3.fromRGB(52, 192, 92),
		accentColor = Color3.fromRGB(255, 214, 62),
		modelParts = makeImpParts(Color3.fromRGB(52, 192, 92), Color3.fromRGB(34, 152, 72), Color3.fromRGB(255, 214, 62), true),
	},
	TsinelasTrophy = {
		id = "TsinelasTrophy",
		name = "Sigbin",
		rarity = "Common",
		biomeId = "BarangayYard",
		setId = "StreetGames",
		basePhpPerSec = 6,
		basePhpPerMin = 360,
		silhouette = "Sigbin",
		moveStyle = "hop",
		primaryColor = Color3.fromRGB(72, 58, 66),
		accentColor = Color3.fromRGB(255, 58, 58),
		modelParts = {
			partSpec("HindLegL", "Block", Vector3.new(0.36, 0.92, 0.58), CFrame.new(-0.48, 0.46, 0.34) * CFrame.Angles(math.rad(-22), 0, 0), Color3.fromRGB(58, 48, 54), Enum.Material.SmoothPlastic),
			partSpec("HindLegR", "Block", Vector3.new(0.36, 0.92, 0.58), CFrame.new(0.48, 0.46, 0.34) * CFrame.Angles(math.rad(-22), 0, 0), Color3.fromRGB(58, 48, 54), Enum.Material.SmoothPlastic),
			partSpec("LeftArm", "Block", Vector3.new(0.26, 0.62, 0.28), CFrame.new(-0.56, 0.96, -0.44) * CFrame.Angles(math.rad(-24), 0, 0), Color3.fromRGB(58, 48, 54), Enum.Material.SmoothPlastic),
			partSpec("RightArm", "Block", Vector3.new(0.26, 0.62, 0.28), CFrame.new(0.56, 0.96, -0.44) * CFrame.Angles(math.rad(-24), 0, 0), Color3.fromRGB(58, 48, 54), Enum.Material.SmoothPlastic),
			partSpec("Torso", "Ball", Vector3.new(1.08, 0.96, 1.48), CFrame.new(0, 1.08, 0), Color3.fromRGB(72, 58, 66), Enum.Material.SmoothPlastic),
			partSpec("Head", "Block", Vector3.new(0.76, 0.68, 0.96), CFrame.new(0, 1.54, -0.84) * CFrame.Angles(math.rad(18), 0, 0), Color3.fromRGB(68, 54, 62), Enum.Material.SmoothPlastic),
			partSpec("HeadCrown", "Wedge", Vector3.new(0.26, 0.42, 0.52), CFrame.new(0, 1.98, -0.68), Color3.fromRGB(255, 58, 58), Enum.Material.Neon, nil, true),
			partSpec("FlapEarL", "Block", Vector3.new(0.18, 0.92, 0.46), CFrame.new(-0.56, 1.74, -0.68) * CFrame.Angles(0, 0, math.rad(34)), Color3.fromRGB(88, 68, 76), Enum.Material.Fabric),
			partSpec("FlapEarR", "Block", Vector3.new(0.18, 0.92, 0.46), CFrame.new(0.56, 1.74, -0.68) * CFrame.Angles(0, 0, math.rad(-34)), Color3.fromRGB(88, 68, 76), Enum.Material.Fabric),
			partSpec("RedEyes", "Block", Vector3.new(0.62, 0.16, 0.16), CFrame.new(0, 1.66, -1.28), Color3.fromRGB(255, 58, 58), Enum.Material.Neon, nil, true),
			partSpec("TailSegment1", "Block", Vector3.new(0.24, 0.24, 0.56), CFrame.new(0, 1.12, 0.88) * CFrame.Angles(math.rad(22), 0, 0), Color3.fromRGB(58, 48, 54), Enum.Material.SmoothPlastic),
			partSpec("TailSegment2", "Block", Vector3.new(0.2, 0.2, 0.54), CFrame.new(0, 1.32, 1.34) * CFrame.Angles(math.rad(28), 0, 0), Color3.fromRGB(72, 58, 66), Enum.Material.SmoothPlastic),
			partSpec("TailSegment3", "Wedge", Vector3.new(0.18, 0.2, 0.52), CFrame.new(0, 1.56, 1.76) * CFrame.Angles(math.rad(32), 0, 0), Color3.fromRGB(255, 58, 58), Enum.Material.Neon, nil, true),
		},
	},
	ToyTrumpo = {
		id = "ToyTrumpo",
		name = "Santelmo",
		rarity = "Common",
		biomeId = "BarangayYard",
		setId = "StreetGames",
		basePhpPerSec = 9,
		basePhpPerMin = 540,
		silhouette = "Santelmo",
		moveStyle = "float",
		primaryColor = Color3.fromRGB(255, 142, 38),
		accentColor = Color3.fromRGB(56, 189, 248),
		modelParts = {
			partSpec("AuraCore", "Ball", Vector3.new(1.26, 1.32, 1.26), CFrame.new(0, 1.42, 0), Color3.fromRGB(255, 142, 38), Enum.Material.Neon, nil, true),
			partSpec("InnerHeart", "Ball", Vector3.new(0.78, 0.78, 0.78), CFrame.new(0, 1.42, 0), Color3.fromRGB(118, 224, 255), Enum.Material.Neon, nil, true),
			partSpec("HeadCrown", "Wedge", Vector3.new(0.76, 1.12, 0.76), CFrame.new(0, 2.38, 0), Color3.fromRGB(255, 209, 42), Enum.Material.Neon, nil, true),
			partSpec("LeftWing", "Wedge", Vector3.new(0.42, 0.92, 0.46), CFrame.new(-0.74, 1.98, 0) * CFrame.Angles(0, 0, math.rad(28)), Color3.fromRGB(255, 96, 38), Enum.Material.Neon, nil, true),
			partSpec("RightWing", "Wedge", Vector3.new(0.42, 0.92, 0.46), CFrame.new(0.74, 1.98, 0) * CFrame.Angles(0, 0, math.rad(-28)), Color3.fromRGB(255, 96, 38), Enum.Material.Neon, nil, true),
			partSpec("EmberRing", "Cylinder", Vector3.new(0.12, 2.15, 2.15), CFrame.new(0, 1.42, 0) * CFrame.Angles(math.rad(68), 0, math.rad(24)), Color3.fromRGB(56, 189, 248), Enum.Material.Neon, 0.15, true),
			partSpec("TailSegment1", "Ball", Vector3.new(0.54, 0.54, 0.54), CFrame.new(0, 1.18, 0.78), Color3.fromRGB(255, 142, 38), Enum.Material.Neon, 0.1, true),
			partSpec("TailSegment2", "Ball", Vector3.new(0.38, 0.38, 0.38), CFrame.new(0, 1.02, 1.24), Color3.fromRGB(255, 209, 42), Enum.Material.Neon, 0.2, true),
			partSpec("TailSegment3", "Ball", Vector3.new(0.24, 0.24, 0.24), CFrame.new(0, 0.92, 1.62), Color3.fromRGB(56, 189, 248), Enum.Material.Neon, 0.25, true),
		},
	},
	LataTinCan = {
		id = "LataTinCan",
		name = "Tiyanak",
		rarity = "Common",
		biomeId = "BarangayYard",
		setId = "StreetGames",
		basePhpPerSec = 12,
		basePhpPerMin = 720,
		silhouette = "Tiyanak",
		moveStyle = "hop",
		primaryColor = Color3.fromRGB(196, 62, 62),
		accentColor = Color3.fromRGB(255, 209, 42),
		modelParts = makeImpParts(Color3.fromRGB(196, 62, 62), Color3.fromRGB(118, 42, 42), Color3.fromRGB(255, 209, 42), true),
	},
	KawayanStilts = {
		id = "KawayanStilts",
		name = "Tik-Tik",
		rarity = "Uncommon",
		biomeId = "BarangayYard",
		setId = "StreetGames",
		basePhpPerSec = 16,
		basePhpPerMin = 960,
		silhouette = "TikTik",
		moveStyle = "fly",
		primaryColor = Color3.fromRGB(68, 58, 86),
		accentColor = Color3.fromRGB(239, 68, 68),
		modelParts = makeWingedParts(Color3.fromRGB(68, 58, 86), Color3.fromRGB(48, 38, 64), Color3.fromRGB(239, 68, 68), Enum.Material.SmoothPlastic, false),
	},
	WovenBanig = {
		id = "WovenBanig",
		name = "Alitaptap Spirit",
		rarity = "Uncommon",
		biomeId = "BarangayYard",
		setId = "StreetGames",
		basePhpPerSec = 22,
		basePhpPerMin = 1320,
		silhouette = "Alitaptap",
		moveStyle = "float",
		primaryColor = Color3.fromRGB(142, 248, 96),
		accentColor = Color3.fromRGB(255, 232, 118),
		modelParts = makeDiwataParts(Color3.fromRGB(118, 228, 86), Color3.fromRGB(255, 232, 118), Color3.fromRGB(142, 255, 118), true),
	},
	BambooAlkansiya = {
		id = "BambooAlkansiya",
		name = "Bungisngis",
		rarity = "Uncommon",
		biomeId = "BarangayYard",
		setId = "StreetGames",
		basePhpPerSec = 28,
		basePhpPerMin = 1680,
		silhouette = "Bungisngis",
		moveStyle = "stride",
		primaryColor = Color3.fromRGB(148, 108, 68),
		accentColor = Color3.fromRGB(255, 198, 42),
		modelParts = makeGiantParts(Color3.fromRGB(148, 108, 68), Color3.fromRGB(78, 132, 58), Color3.fromRGB(255, 198, 42), Enum.Material.SmoothPlastic, true),
	},
	-- ========================================================================
	-- 2. PALENGKE (8): Night Market Curses & Town Folklore
	-- ========================================================================
	SorbetesCone = {
		id = "SorbetesCone",
		name = "Batibat",
		rarity = "Common",
		biomeId = "Palengke",
		setId = "StreetGames",
		basePhpPerSec = 45,
		basePhpPerMin = 2700,
		silhouette = "Batibat",
		moveStyle = "stride",
		primaryColor = Color3.fromRGB(112, 76, 48),
		accentColor = Color3.fromRGB(255, 168, 38),
		modelParts = makeGiantParts(Color3.fromRGB(112, 76, 48), Color3.fromRGB(68, 46, 32), Color3.fromRGB(255, 168, 38), Enum.Material.Wood, true),
	},
	KwekKwekSkewer = {
		id = "KwekKwekSkewer",
		name = "Mangkukulam",
		rarity = "Common",
		biomeId = "Palengke",
		setId = "StreetGames",
		basePhpPerSec = 65,
		basePhpPerMin = 3900,
		silhouette = "Mangkukulam",
		moveStyle = "stride",
		primaryColor = Color3.fromRGB(92, 46, 138),
		accentColor = Color3.fromRGB(196, 112, 255),
		modelParts = makeWitchParts(Color3.fromRGB(78, 38, 118), Color3.fromRGB(142, 62, 196), Color3.fromRGB(196, 112, 255)),
	},
	SumanWrap = {
		id = "SumanWrap",
		name = "Mambabarang",
		rarity = "Uncommon",
		biomeId = "Palengke",
		setId = "StreetGames",
		basePhpPerSec = 90,
		basePhpPerMin = 5400,
		silhouette = "Mambabarang",
		moveStyle = "stride",
		primaryColor = Color3.fromRGB(142, 42, 68),
		accentColor = Color3.fromRGB(255, 142, 48),
		modelParts = makeWitchParts(Color3.fromRGB(118, 34, 58), Color3.fromRGB(64, 32, 48), Color3.fromRGB(255, 142, 48)),
	},
	TahoCup = {
		id = "TahoCup",
		name = "Manananggal",
		rarity = "Uncommon",
		biomeId = "Palengke",
		setId = "StreetGames",
		basePhpPerSec = 120,
		basePhpPerMin = 7200,
		silhouette = "Manananggal",
		moveStyle = "fly",
		primaryColor = Color3.fromRGB(48, 34, 52),
		accentColor = Color3.fromRGB(224, 42, 68),
		modelParts = {
			partSpec("HoverTorso", "Block", Vector3.new(0.92, 1.12, 0.56), CFrame.new(0, 1.58, 0), Color3.fromRGB(48, 34, 52), Enum.Material.SmoothPlastic),
			partSpec("CrimsonSash", "Block", Vector3.new(0.98, 0.46, 0.62), CFrame.new(0, 0.96, 0), Color3.fromRGB(224, 42, 68), Enum.Material.Fabric),
			partSpec("LeftArm", "Block", Vector3.new(0.24, 0.88, 0.24), CFrame.new(-0.62, 1.62, -0.14) * CFrame.Angles(math.rad(-24), 0, math.rad(16)), Color3.fromRGB(232, 224, 234), Enum.Material.SmoothPlastic),
			partSpec("RightArm", "Block", Vector3.new(0.24, 0.88, 0.24), CFrame.new(0.62, 1.62, -0.14) * CFrame.Angles(math.rad(-24), 0, math.rad(-16)), Color3.fromRGB(232, 224, 234), Enum.Material.SmoothPlastic),
			partSpec("Head", "Ball", Vector3.new(0.74, 0.76, 0.74), CFrame.new(0, 2.52, -0.06), Color3.fromRGB(232, 224, 234), Enum.Material.SmoothPlastic),
			partSpec("HeadCrown", "Wedge", Vector3.new(0.32, 0.42, 0.28), CFrame.new(0, 2.96, -0.06), Color3.fromRGB(224, 42, 68), Enum.Material.Neon, nil, true),
			partSpec("Cape", "Block", Vector3.new(0.84, 1.24, 0.28), CFrame.new(0, 2.12, 0.38) * CFrame.Angles(math.rad(18), 0, 0), Color3.fromRGB(24, 20, 28), Enum.Material.SmoothPlastic),
			partSpec("NightEyes", "Block", Vector3.new(0.52, 0.14, 0.14), CFrame.new(0, 2.58, -0.4), Color3.fromRGB(255, 52, 78), Enum.Material.Neon, nil, true),
			partSpec("LeftWing", "Wedge", Vector3.new(0.18, 1.78, 1.68), CFrame.new(-1.26, 2.08, 0.24) * CFrame.Angles(0, 0, math.rad(54)), Color3.fromRGB(42, 26, 48), Enum.Material.SmoothPlastic),
			partSpec("RightWing", "Wedge", Vector3.new(0.18, 1.78, 1.68), CFrame.new(1.26, 2.08, 0.24) * CFrame.Angles(0, 0, math.rad(-54)), Color3.fromRGB(42, 26, 48), Enum.Material.SmoothPlastic),
		},
	},
	PandesalBasket = {
		id = "PandesalBasket",
		name = "Aswang",
		rarity = "Uncommon",
		biomeId = "Palengke",
		setId = "StreetGames",
		basePhpPerSec = 160,
		basePhpPerMin = 9600,
		silhouette = "Aswang",
		moveStyle = "stride",
		primaryColor = Color3.fromRGB(54, 42, 58),
		accentColor = Color3.fromRGB(244, 63, 94),
		modelParts = makeWitchParts(Color3.fromRGB(48, 38, 52), Color3.fromRGB(132, 34, 48), Color3.fromRGB(244, 63, 94)),
	},
	WovenBilao = {
		id = "WovenBilao",
		name = "Wakwak",
		rarity = "Rare",
		biomeId = "Palengke",
		setId = "FiestaIcons",
		basePhpPerSec = 210,
		basePhpPerMin = 12600,
		silhouette = "Wakwak",
		moveStyle = "fly",
		primaryColor = Color3.fromRGB(56, 48, 64),
		accentColor = Color3.fromRGB(255, 186, 48),
		modelParts = makeWingedParts(Color3.fromRGB(56, 48, 64), Color3.fromRGB(38, 32, 46), Color3.fromRGB(255, 186, 48), Enum.Material.SmoothPlastic, true),
	},
	HaloHaloGoblet = {
		id = "HaloHaloGoblet",
		name = "Ekek",
		rarity = "Rare",
		biomeId = "Palengke",
		setId = "FiestaIcons",
		basePhpPerSec = 270,
		basePhpPerMin = 16200,
		silhouette = "Ekek",
		moveStyle = "fly",
		primaryColor = Color3.fromRGB(42, 128, 136),
		accentColor = Color3.fromRGB(118, 245, 224),
		modelParts = makeWingedParts(Color3.fromRGB(42, 128, 136), Color3.fromRGB(28, 92, 104), Color3.fromRGB(118, 245, 224), Enum.Material.SmoothPlastic, true),
	},
	MangoCrate = {
		id = "MangoCrate",
		name = "Pugot",
		rarity = "Rare",
		biomeId = "Palengke",
		setId = "FiestaIcons",
		basePhpPerSec = 340,
		basePhpPerMin = 20400,
		silhouette = "Pugot",
		moveStyle = "stride",
		primaryColor = Color3.fromRGB(68, 52, 82),
		accentColor = Color3.fromRGB(255, 128, 42),
		modelParts = makeWitchParts(Color3.fromRGB(58, 44, 72), Color3.fromRGB(168, 72, 42), Color3.fromRGB(255, 128, 42)),
	},
	-- ========================================================================
	-- 3. FIESTA PLAZA (8): Town Legends & Cultural Champions
	-- ========================================================================
	SungkaBoard = {
		id = "SungkaBoard",
		name = "Juan Tamad",
		rarity = "Uncommon",
		biomeId = "FiestaPlaza",
		setId = "StreetGames",
		basePhpPerSec = 550,
		basePhpPerMin = 33000,
		silhouette = "JuanTamad",
		moveStyle = "stride",
		primaryColor = Color3.fromRGB(248, 242, 224),
		accentColor = Color3.fromRGB(255, 209, 42),
		modelParts = makeHeroParts(Color3.fromRGB(248, 242, 224), Color3.fromRGB(180, 122, 64), Color3.fromRGB(255, 209, 42), Color3.fromRGB(134, 198, 68), false),
	},
	MiniJeepney = {
		id = "MiniJeepney",
		name = "Pilandok",
		rarity = "Rare",
		biomeId = "FiestaPlaza",
		setId = "FiestaIcons",
		basePhpPerSec = 800,
		basePhpPerMin = 48000,
		silhouette = "Pilandok",
		moveStyle = "hop",
		primaryColor = Color3.fromRGB(196, 138, 76),
		accentColor = Color3.fromRGB(255, 209, 42),
		modelParts = makeImpParts(Color3.fromRGB(196, 138, 76), Color3.fromRGB(255, 209, 42), Color3.fromRGB(56, 189, 248), false),
	},
	TricycleSidecar = {
		id = "TricycleSidecar",
		name = "Maria Labo",
		rarity = "Rare",
		biomeId = "FiestaPlaza",
		setId = "FiestaIcons",
		basePhpPerSec = 1150,
		basePhpPerMin = 69000,
		silhouette = "MariaLabo",
		moveStyle = "stride",
		primaryColor = Color3.fromRGB(186, 42, 58),
		accentColor = Color3.fromRGB(244, 198, 204),
		modelParts = makeWitchParts(Color3.fromRGB(54, 42, 48), Color3.fromRGB(218, 42, 58), Color3.fromRGB(255, 96, 118)),
	},
	BarongBust = {
		id = "BarongBust",
		name = "Higante Spirit",
		rarity = "Rare",
		biomeId = "FiestaPlaza",
		setId = "FiestaIcons",
		basePhpPerSec = 1600,
		basePhpPerMin = 96000,
		silhouette = "Higante",
		moveStyle = "stride",
		primaryColor = Color3.fromRGB(239, 68, 68),
		accentColor = Color3.fromRGB(255, 209, 42),
		modelParts = makeGiantParts(Color3.fromRGB(238, 192, 148), Color3.fromRGB(239, 68, 68), Color3.fromRGB(255, 209, 42), Enum.Material.SmoothPlastic, false),
	},
	BanderitasArch = {
		id = "BanderitasArch",
		name = "Multo ng Plaza",
		rarity = "Rare",
		biomeId = "FiestaPlaza",
		setId = "FiestaIcons",
		basePhpPerSec = 2100,
		basePhpPerMin = 126000,
		silhouette = "Multo",
		moveStyle = "float",
		primaryColor = Color3.fromRGB(214, 236, 255),
		accentColor = Color3.fromRGB(56, 189, 248),
		modelParts = makeDiwataParts(Color3.fromRGB(214, 236, 255), Color3.fromRGB(56, 189, 248), Color3.fromRGB(255, 248, 225), true),
	},
	LechonPlatter = {
		id = "LechonPlatter",
		name = "Babaylan",
		rarity = "Epic",
		biomeId = "FiestaPlaza",
		setId = "FiestaIcons",
		basePhpPerSec = 2800,
		basePhpPerMin = 168000,
		silhouette = "Babaylan",
		moveStyle = "float",
		primaryColor = Color3.fromRGB(252, 244, 224),
		accentColor = Color3.fromRGB(239, 68, 68),
		modelParts = makeDiwataParts(Color3.fromRGB(252, 244, 224), Color3.fromRGB(239, 68, 68), Color3.fromRGB(255, 209, 42), true),
	},
	GlowingParol = {
		id = "GlowingParol",
		name = "Gabriela Silang",
		rarity = "Epic",
		biomeId = "FiestaPlaza",
		setId = "FiestaIcons",
		basePhpPerSec = 3600,
		basePhpPerMin = 216000,
		silhouette = "GabrielaSilang",
		moveStyle = "stride",
		primaryColor = Color3.fromRGB(56, 142, 238),
		accentColor = Color3.fromRGB(255, 209, 42),
		modelParts = makeHeroParts(Color3.fromRGB(56, 142, 238), Color3.fromRGB(239, 68, 68), Color3.fromRGB(255, 209, 42), Color3.fromRGB(238, 244, 252), true),
	},
	GoldenSalakot = {
		id = "GoldenSalakot",
		name = "Lapulapu",
		rarity = "Epic",
		biomeId = "FiestaPlaza",
		setId = "FiestaIcons",
		basePhpPerSec = 4500,
		basePhpPerMin = 270000,
		silhouette = "Lapulapu",
		moveStyle = "stride",
		primaryColor = Color3.fromRGB(218, 158, 42),
		accentColor = Color3.fromRGB(239, 68, 68),
		modelParts = makeHeroParts(Color3.fromRGB(218, 158, 42), Color3.fromRGB(224, 48, 52), Color3.fromRGB(255, 218, 68), Color3.fromRGB(255, 232, 118), true),
	},
	-- ========================================================================
	-- 4. RICE TERRACES (8): Cordillera Spirits & Northern Heroes
	-- ========================================================================
	IfugaoBale = {
		id = "IfugaoBale",
		name = "Bulul Spirit",
		rarity = "Rare",
		biomeId = "RiceTerraces",
		setId = "FiestaIcons",
		basePhpPerSec = 7000,
		basePhpPerMin = 420000,
		silhouette = "BululSpirit",
		moveStyle = "stride",
		primaryColor = Color3.fromRGB(134, 78, 38),
		accentColor = Color3.fromRGB(255, 209, 42),
		modelParts = makeGiantParts(Color3.fromRGB(134, 78, 38), Color3.fromRGB(186, 48, 48), Color3.fromRGB(255, 209, 42), Enum.Material.Wood, true),
	},
	PalaySheaf = {
		id = "PalaySheaf",
		name = "Aliguyon",
		rarity = "Rare",
		biomeId = "RiceTerraces",
		setId = "FiestaIcons",
		basePhpPerSec = 10500,
		basePhpPerMin = 630000,
		silhouette = "Aliguyon",
		moveStyle = "stride",
		primaryColor = Color3.fromRGB(196, 48, 52),
		accentColor = Color3.fromRGB(255, 209, 42),
		modelParts = makeHeroParts(Color3.fromRGB(196, 48, 52), Color3.fromRGB(242, 198, 62), Color3.fromRGB(255, 209, 42), Color3.fromRGB(224, 232, 240), false),
	},
	BululGuardian = {
		id = "BululGuardian",
		name = "Alan",
		rarity = "Rare",
		biomeId = "RiceTerraces",
		setId = "AlamatLegends",
		basePhpPerSec = 15000,
		basePhpPerMin = 900000,
		silhouette = "Alan",
		moveStyle = "fly",
		primaryColor = Color3.fromRGB(72, 186, 98),
		accentColor = Color3.fromRGB(255, 218, 72),
		modelParts = makeWingedParts(Color3.fromRGB(72, 186, 98), Color3.fromRGB(255, 218, 72), Color3.fromRGB(52, 224, 148), Enum.Material.SmoothPlastic, true),
	},
	CordilleraGong = {
		id = "CordilleraGong",
		name = "Buso",
		rarity = "Epic",
		biomeId = "RiceTerraces",
		setId = "FiestaIcons",
		basePhpPerSec = 21000,
		basePhpPerMin = 1260000,
		silhouette = "Buso",
		moveStyle = "stride",
		primaryColor = Color3.fromRGB(58, 52, 68),
		accentColor = Color3.fromRGB(244, 63, 94),
		modelParts = makeGiantParts(Color3.fromRGB(58, 52, 68), Color3.fromRGB(142, 34, 48), Color3.fromRGB(244, 63, 94), Enum.Material.Slate, true),
	},
	TamarawHorn = {
		id = "TamarawHorn",
		name = "Tamaraw Spirit",
		rarity = "Epic",
		biomeId = "RiceTerraces",
		setId = "AlamatLegends",
		basePhpPerSec = 28000,
		basePhpPerMin = 1680000,
		silhouette = "TamarawSpirit",
		moveStyle = "stride",
		primaryColor = Color3.fromRGB(68, 62, 74),
		accentColor = Color3.fromRGB(168, 85, 247),
		modelParts = makeBeastParts(Color3.fromRGB(68, 62, 74), Color3.fromRGB(238, 224, 198), Color3.fromRGB(168, 85, 247), Enum.Material.Slate, true),
	},
	WovenTapis = {
		id = "WovenTapis",
		name = "Kabunian Envoy",
		rarity = "Epic",
		biomeId = "RiceTerraces",
		setId = "FiestaIcons",
		basePhpPerSec = 37000,
		basePhpPerMin = 2220000,
		silhouette = "KabunianEnvoy",
		moveStyle = "float",
		primaryColor = Color3.fromRGB(214, 48, 56),
		accentColor = Color3.fromRGB(255, 214, 68),
		modelParts = makeDiwataParts(Color3.fromRGB(214, 48, 56), Color3.fromRGB(255, 214, 68), Color3.fromRGB(255, 232, 118), true),
	},
	PineMistLantern = {
		id = "PineMistLantern",
		name = "Amomongo",
		rarity = "Epic",
		biomeId = "RiceTerraces",
		setId = "FiestaIcons",
		basePhpPerSec = 48000,
		basePhpPerMin = 2880000,
		silhouette = "Amomongo",
		moveStyle = "stride",
		primaryColor = Color3.fromRGB(138, 122, 108),
		accentColor = Color3.fromRGB(118, 238, 196),
		modelParts = makeGiantParts(Color3.fromRGB(138, 122, 108), Color3.fromRGB(82, 112, 92), Color3.fromRGB(118, 238, 196), Enum.Material.SmoothPlastic, true),
	},
	BanaueTerraces = {
		id = "BanaueTerraces",
		name = "Lam-ang",
		rarity = "Legendary",
		biomeId = "RiceTerraces",
		setId = "AlamatLegends",
		basePhpPerSec = 60000,
		basePhpPerMin = 3600000,
		silhouette = "LamAng",
		moveStyle = "stride",
		primaryColor = Color3.fromRGB(48, 168, 86),
		accentColor = Color3.fromRGB(255, 209, 42),
		modelParts = makeHeroParts(Color3.fromRGB(48, 168, 86), Color3.fromRGB(239, 68, 68), Color3.fromRGB(255, 209, 42), Color3.fromRGB(255, 224, 92), true),
	},
	-- ========================================================================
	-- 5. MAYON RIDGE (8): Volcanic Legends & Bicolano Heroes
	-- ========================================================================
	CagsawaBelfry = {
		id = "CagsawaBelfry",
		name = "Daragang Magayon",
		rarity = "Epic",
		biomeId = "MayonRidge",
		setId = "FiestaIcons",
		basePhpPerSec = 95000,
		basePhpPerMin = 5700000,
		silhouette = "DaragangMagayon",
		moveStyle = "float",
		primaryColor = Color3.fromRGB(244, 82, 98),
		accentColor = Color3.fromRGB(255, 209, 42),
		modelParts = makeDiwataParts(Color3.fromRGB(244, 82, 98), Color3.fromRGB(255, 168, 52), Color3.fromRGB(255, 224, 92), true),
	},
	SiliEmberPot = {
		id = "SiliEmberPot",
		name = "Panganoron",
		rarity = "Epic",
		biomeId = "MayonRidge",
		setId = "FiestaIcons",
		basePhpPerSec = 140000,
		basePhpPerMin = 8400000,
		silhouette = "Panganoron",
		moveStyle = "float",
		primaryColor = Color3.fromRGB(56, 178, 248),
		accentColor = Color3.fromRGB(255, 186, 48),
		modelParts = makeDiwataParts(Color3.fromRGB(56, 178, 248), Color3.fromRGB(255, 186, 48), Color3.fromRGB(235, 248, 255), true),
	},
	AbacaLoom = {
		id = "AbacaLoom",
		name = "Oryol",
		rarity = "Epic",
		biomeId = "MayonRidge",
		setId = "FiestaIcons",
		basePhpPerSec = 200000,
		basePhpPerMin = 12000000,
		silhouette = "Oryol",
		moveStyle = "fly",
		primaryColor = Color3.fromRGB(224, 58, 48),
		accentColor = Color3.fromRGB(255, 198, 48),
		modelParts = makeWingedParts(Color3.fromRGB(224, 58, 48), Color3.fromRGB(255, 148, 42), Color3.fromRGB(255, 218, 72), Enum.Material.Metal, true),
	},
	MagmaBanga = {
		id = "MagmaBanga",
		name = "Tandayag",
		rarity = "Epic",
		biomeId = "MayonRidge",
		setId = "AlamatLegends",
		basePhpPerSec = 280000,
		basePhpPerMin = 16800000,
		silhouette = "Tandayag",
		moveStyle = "stride",
		primaryColor = Color3.fromRGB(78, 52, 48),
		accentColor = Color3.fromRGB(255, 108, 28),
		modelParts = makeBeastParts(Color3.fromRGB(78, 52, 48), Color3.fromRGB(255, 138, 38), Color3.fromRGB(255, 92, 24), Enum.Material.Granite, true),
	},
	MayonCrest = {
		id = "MayonCrest",
		name = "Rabot",
		rarity = "Epic",
		biomeId = "MayonRidge",
		setId = "AlamatLegends",
		basePhpPerSec = 380000,
		basePhpPerMin = 22800000,
		silhouette = "Rabot",
		moveStyle = "stride",
		primaryColor = Color3.fromRGB(92, 88, 94),
		accentColor = Color3.fromRGB(255, 114, 38),
		modelParts = makeGiantParts(Color3.fromRGB(92, 88, 94), Color3.fromRGB(64, 54, 52), Color3.fromRGB(255, 114, 38), Enum.Material.Granite, true),
	},
	ObsidianCarabao = {
		id = "ObsidianCarabao",
		name = "Baltog",
		rarity = "Legendary",
		biomeId = "MayonRidge",
		setId = "AlamatLegends",
		basePhpPerSec = 500000,
		basePhpPerMin = 30000000,
		silhouette = "Baltog",
		moveStyle = "stride",
		primaryColor = Color3.fromRGB(62, 54, 68),
		accentColor = Color3.fromRGB(255, 128, 38),
		modelParts = makeHeroParts(Color3.fromRGB(62, 54, 68), Color3.fromRGB(239, 68, 48), Color3.fromRGB(255, 148, 42), Color3.fromRGB(255, 118, 32), true),
	},
	LavaParol = {
		id = "LavaParol",
		name = "Handiong",
		rarity = "Legendary",
		biomeId = "MayonRidge",
		setId = "FiestaIcons",
		basePhpPerSec = 660000,
		basePhpPerMin = 39600000,
		silhouette = "Handiong",
		moveStyle = "stride",
		primaryColor = Color3.fromRGB(238, 86, 38),
		accentColor = Color3.fromRGB(255, 214, 62),
		modelParts = makeHeroParts(Color3.fromRGB(238, 86, 38), Color3.fromRGB(168, 38, 34), Color3.fromRGB(255, 214, 62), Color3.fromRGB(255, 168, 42), true),
	},
	DaragangCrown = {
		id = "DaragangCrown",
		name = "Bantong",
		rarity = "Legendary",
		biomeId = "MayonRidge",
		setId = "AlamatLegends",
		basePhpPerSec = 850000,
		basePhpPerMin = 51000000,
		silhouette = "Bantong",
		moveStyle = "stride",
		primaryColor = Color3.fromRGB(255, 186, 52),
		accentColor = Color3.fromRGB(52, 232, 148),
		modelParts = makeHeroParts(Color3.fromRGB(255, 186, 52), Color3.fromRGB(224, 48, 62), Color3.fromRGB(52, 232, 148), Color3.fromRGB(72, 248, 178), true),
	},
	-- ========================================================================
	-- 6. CHOCOLATE HILLS (8): Visayan Folklore & Mythic Giants
	-- ========================================================================
	BoholTarsier = {
		id = "BoholTarsier",
		name = "Tarsier Diwata",
		rarity = "Epic",
		biomeId = "ChocolateHills",
		setId = "FiestaIcons",
		basePhpPerSec = 1400000,
		basePhpPerMin = 84000000,
		silhouette = "TarsierDiwata",
		moveStyle = "hop",
		primaryColor = Color3.fromRGB(168, 128, 86),
		accentColor = Color3.fromRGB(255, 214, 72),
		modelParts = makeImpParts(Color3.fromRGB(168, 128, 86), Color3.fromRGB(72, 178, 76), Color3.fromRGB(255, 214, 72), true),
	},
	LobocGuitar = {
		id = "LobocGuitar",
		name = "Arogo",
		rarity = "Epic",
		biomeId = "ChocolateHills",
		setId = "FiestaIcons",
		basePhpPerSec = 2100000,
		basePhpPerMin = 126000000,
		silhouette = "Arogo",
		moveStyle = "stride",
		primaryColor = Color3.fromRGB(148, 96, 54),
		accentColor = Color3.fromRGB(118, 208, 86),
		modelParts = makeGiantParts(Color3.fromRGB(148, 96, 54), Color3.fromRGB(96, 62, 36), Color3.fromRGB(118, 208, 86), Enum.Material.Sandstone, false),
	},
	CalamayShell = {
		id = "CalamayShell",
		name = "Aloya",
		rarity = "Epic",
		biomeId = "ChocolateHills",
		setId = "FiestaIcons",
		basePhpPerSec = 3000000,
		basePhpPerMin = 180000000,
		silhouette = "Aloya",
		moveStyle = "float",
		primaryColor = Color3.fromRGB(118, 214, 152),
		accentColor = Color3.fromRGB(255, 224, 112),
		modelParts = makeDiwataParts(Color3.fromRGB(118, 214, 152), Color3.fromRGB(255, 224, 112), Color3.fromRGB(255, 238, 148), true),
	},
	ChocolateHills = {
		id = "ChocolateHills",
		name = "Berberoka",
		rarity = "Epic",
		biomeId = "ChocolateHills",
		setId = "FiestaIcons",
		basePhpPerSec = 4200000,
		basePhpPerMin = 252000000,
		silhouette = "Berberoka",
		moveStyle = "stride",
		primaryColor = Color3.fromRGB(78, 124, 72),
		accentColor = Color3.fromRGB(168, 248, 96),
		modelParts = makeGiantParts(Color3.fromRGB(78, 124, 72), Color3.fromRGB(54, 88, 52), Color3.fromRGB(168, 248, 96), Enum.Material.Grass, true),
	},
	HigantesMask = {
		id = "HigantesMask",
		name = "Bungot",
		rarity = "Legendary",
		biomeId = "ChocolateHills",
		setId = "FiestaIcons",
		basePhpPerSec = 5600000,
		basePhpPerMin = 336000000,
		silhouette = "Bungot",
		moveStyle = "stride",
		primaryColor = Color3.fromRGB(168, 118, 78),
		accentColor = Color3.fromRGB(239, 68, 68),
		modelParts = makeGiantParts(Color3.fromRGB(168, 118, 78), Color3.fromRGB(196, 54, 54), Color3.fromRGB(255, 209, 42), Enum.Material.Wood, false),
	},
	AtiAtihanHeaddress = {
		id = "AtiAtihanHeaddress",
		name = "Tambaloslos",
		rarity = "Legendary",
		biomeId = "ChocolateHills",
		setId = "FiestaIcons",
		basePhpPerSec = 7400000,
		basePhpPerMin = 444000000,
		silhouette = "Tambaloslos",
		moveStyle = "hop",
		primaryColor = Color3.fromRGB(112, 158, 64),
		accentColor = Color3.fromRGB(244, 63, 94),
		modelParts = makeImpParts(Color3.fromRGB(112, 158, 64), Color3.fromRGB(239, 68, 68), Color3.fromRGB(255, 209, 42), true),
	},
	MorionesHelm = {
		id = "MorionesHelm",
		name = "Kataw",
		rarity = "Legendary",
		biomeId = "ChocolateHills",
		setId = "FiestaIcons",
		basePhpPerSec = 9500000,
		basePhpPerMin = 570000000,
		silhouette = "Kataw",
		moveStyle = "stride",
		primaryColor = Color3.fromRGB(42, 178, 168),
		accentColor = Color3.fromRGB(255, 209, 42),
		modelParts = makeHeroParts(Color3.fromRGB(42, 178, 168), Color3.fromRGB(24, 122, 148), Color3.fromRGB(255, 209, 42), Color3.fromRGB(56, 224, 255), true),
	},
	SilverCarabao = {
		id = "SilverCarabao",
		name = "Bernardo Carpio",
		rarity = "Legendary",
		biomeId = "ChocolateHills",
		setId = "AlamatLegends",
		basePhpPerSec = 12000000,
		basePhpPerMin = 720000000,
		silhouette = "BernardoCarpio",
		moveStyle = "stride",
		primaryColor = Color3.fromRGB(186, 134, 96),
		accentColor = Color3.fromRGB(255, 209, 42),
		modelParts = {
			partSpec("LegL", "Block", Vector3.new(0.58, 1.16, 0.58), CFrame.new(-0.52, 0.58, 0), Color3.fromRGB(118, 124, 136), Enum.Material.Granite),
			partSpec("LegR", "Block", Vector3.new(0.58, 1.16, 0.58), CFrame.new(0.52, 0.58, 0), Color3.fromRGB(118, 124, 136), Enum.Material.Granite),
			partSpec("Torso", "Block", Vector3.new(1.88, 1.42, 1.12), CFrame.new(0, 1.88, 0), Color3.fromRGB(186, 134, 96), Enum.Material.SmoothPlastic),
			partSpec("AuraCore", "Ball", Vector3.new(0.54, 0.54, 0.24), CFrame.new(0, 1.98, -0.58), Color3.fromRGB(255, 209, 42), Enum.Material.Neon, nil, true),
			partSpec("Cape", "Block", Vector3.new(1.52, 1.46, 0.16), CFrame.new(0, 1.62, 0.64) * CFrame.Angles(math.rad(14), 0, 0), Color3.fromRGB(196, 48, 48), Enum.Material.Fabric),
			partSpec("RockShoulderL", "Ball", Vector3.new(0.86, 0.86, 0.86), CFrame.new(-1.18, 2.38, 0), Color3.fromRGB(128, 134, 146), Enum.Material.Granite),
			partSpec("RockShoulderR", "Ball", Vector3.new(0.86, 0.86, 0.86), CFrame.new(1.18, 2.38, 0), Color3.fromRGB(128, 134, 146), Enum.Material.Granite),
			partSpec("LeftArm", "Block", Vector3.new(0.52, 1.32, 0.52), CFrame.new(-1.32, 1.68, -0.22) * CFrame.Angles(math.rad(-26), 0, math.rad(16)), Color3.fromRGB(186, 134, 96), Enum.Material.SmoothPlastic),
			partSpec("RightArm", "Block", Vector3.new(0.52, 1.32, 0.52), CFrame.new(1.32, 1.68, -0.22) * CFrame.Angles(math.rad(-26), 0, math.rad(-16)), Color3.fromRGB(186, 134, 96), Enum.Material.SmoothPlastic),
			partSpec("ChainCuffL", "Cylinder", Vector3.new(0.28, 0.68, 0.68), CFrame.new(-1.38, 1.16, -0.46) * CYL_UP, Color3.fromRGB(255, 209, 42), Enum.Material.Neon, nil, true),
			partSpec("ChainCuffR", "Cylinder", Vector3.new(0.28, 0.68, 0.68), CFrame.new(1.38, 1.16, -0.46) * CYL_UP, Color3.fromRGB(255, 209, 42), Enum.Material.Neon, nil, true),
			partSpec("Head", "Ball", Vector3.new(0.92, 0.92, 0.92), CFrame.new(0, 3.04, 0), Color3.fromRGB(198, 146, 108), Enum.Material.SmoothPlastic),
			partSpec("Eyes", "Block", Vector3.new(0.58, 0.16, 0.16), CFrame.new(0, 3.08, -0.46), Color3.fromRGB(255, 224, 96), Enum.Material.Neon, nil, true),
			partSpec("HeadCrown", "Cylinder", Vector3.new(0.22, 0.98, 0.98), CFrame.new(0, 3.24, 0) * CYL_UP, Color3.fromRGB(239, 68, 68), Enum.Material.Neon, nil, true),
		},
	},
	-- ========================================================================
	-- 7. ENCHANTED FOREST (8): Balete Icons & Supernatural Guardians
	-- ========================================================================
	BaleteShrine = {
		id = "BaleteShrine",
		name = "Dalaketnon",
		rarity = "Legendary",
		biomeId = "EnchantedForest",
		setId = "AlamatLegends",
		basePhpPerSec = 22000000,
		basePhpPerMin = 1320000000,
		silhouette = "Dalaketnon",
		moveStyle = "float",
		primaryColor = Color3.fromRGB(118, 58, 196),
		accentColor = Color3.fromRGB(196, 168, 255),
		modelParts = makeDiwataParts(Color3.fromRGB(96, 48, 168), Color3.fromRGB(196, 152, 255), Color3.fromRGB(232, 238, 248), true),
	},
	FireflyBanga = {
		id = "FireflyBanga",
		name = "Engkanto",
		rarity = "Legendary",
		biomeId = "EnchantedForest",
		setId = "AlamatLegends",
		basePhpPerSec = 34000000,
		basePhpPerMin = 2040000000,
		silhouette = "Engkanto",
		moveStyle = "float",
		primaryColor = Color3.fromRGB(62, 214, 142),
		accentColor = Color3.fromRGB(255, 224, 92),
		modelParts = makeDiwataParts(Color3.fromRGB(62, 214, 142), Color3.fromRGB(255, 224, 92), Color3.fromRGB(142, 255, 196), true),
	},
	DiwataMirror = {
		id = "DiwataMirror",
		name = "Diwata ng Balete",
		rarity = "Legendary",
		biomeId = "EnchantedForest",
		setId = "AlamatLegends",
		basePhpPerSec = 50000000,
		basePhpPerMin = 3000000000,
		silhouette = "DiwataBalete",
		moveStyle = "float",
		primaryColor = Color3.fromRGB(168, 96, 248),
		accentColor = Color3.fromRGB(96, 245, 214),
		modelParts = makeDiwataParts(Color3.fromRGB(148, 86, 232), Color3.fromRGB(96, 245, 214), Color3.fromRGB(235, 255, 248), true),
	},
	RizalMonument = {
		id = "RizalMonument",
		name = "Panday",
		rarity = "Legendary",
		biomeId = "EnchantedForest",
		setId = "FiestaIcons",
		basePhpPerSec = 70000000,
		basePhpPerMin = 4200000000,
		silhouette = "Panday",
		moveStyle = "stride",
		primaryColor = Color3.fromRGB(48, 42, 46),
		accentColor = Color3.fromRGB(72, 245, 255),
		modelParts = {
			partSpec("LegL", "Block", Vector3.new(0.38, 1.0, 0.38), CFrame.new(-0.28, 0.5, 0), Color3.fromRGB(36, 36, 44), Enum.Material.SmoothPlastic),
			partSpec("LegR", "Block", Vector3.new(0.38, 1.0, 0.38), CFrame.new(0.28, 0.5, 0), Color3.fromRGB(36, 36, 44), Enum.Material.SmoothPlastic),
			partSpec("Vest", "Block", Vector3.new(1.16, 1.22, 0.64), CFrame.new(0, 1.6, 0), Color3.fromRGB(48, 42, 46), Enum.Material.SmoothPlastic),
			partSpec("RedScarf", "Block", Vector3.new(1.24, 0.3, 0.72), CFrame.new(0, 2.12, 0), Color3.fromRGB(224, 42, 54), Enum.Material.Fabric),
			partSpec("Cape", "Block", Vector3.new(1.12, 1.44, 0.14), CFrame.new(0, 1.48, 0.42) * CFrame.Angles(math.rad(16), 0, 0), Color3.fromRGB(224, 42, 54), Enum.Material.Fabric),
			partSpec("Head", "Ball", Vector3.new(0.76, 0.78, 0.76), CFrame.new(0, 2.58, 0), Color3.fromRGB(218, 168, 128), Enum.Material.SmoothPlastic),
			partSpec("Eyes", "Block", Vector3.new(0.5, 0.14, 0.14), CFrame.new(0, 2.62, -0.36), Color3.fromRGB(72, 245, 255), Enum.Material.Neon, nil, true),
			partSpec("HeadCrown", "Cylinder", Vector3.new(0.2, 0.82, 0.82), CFrame.new(0, 2.82, 0) * CYL_UP, Color3.fromRGB(224, 42, 54), Enum.Material.Fabric),
			partSpec("LeftArm", "Block", Vector3.new(0.32, 0.96, 0.32), CFrame.new(-0.78, 1.62, -0.1) * CFrame.Angles(math.rad(-16), 0, math.rad(12)), Color3.fromRGB(218, 168, 128), Enum.Material.SmoothPlastic),
			partSpec("RightArm", "Block", Vector3.new(0.32, 0.96, 0.32), CFrame.new(0.78, 1.82, -0.26) * CFrame.Angles(math.rad(-54), 0, math.rad(-12)), Color3.fromRGB(218, 168, 128), Enum.Material.SmoothPlastic),
			partSpec("AuraCore", "Ball", Vector3.new(0.38, 0.38, 0.38), CFrame.new(0.88, 2.24, -0.62), Color3.fromRGB(72, 245, 255), Enum.Material.Neon, nil, true),
			partSpec("BalarawHilt", "Block", Vector3.new(0.68, 0.18, 0.2), CFrame.new(0.88, 2.24, -0.62), Color3.fromRGB(255, 209, 42), Enum.Material.Metal),
			partSpec("BalarawBlade", "Block", Vector3.new(0.22, 1.95, 0.1), CFrame.new(0.88, 3.24, -0.68), Color3.fromRGB(72, 245, 255), Enum.Material.Neon, nil, true),
		},
	},
	KapreLantern = {
		id = "KapreLantern",
		name = "Kapre",
		rarity = "Mythic",
		biomeId = "EnchantedForest",
		setId = "AlamatLegends",
		basePhpPerSec = 95000000,
		basePhpPerMin = 5700000000,
		silhouette = "Kapre",
		moveStyle = "stride",
		primaryColor = Color3.fromRGB(62, 44, 34),
		accentColor = Color3.fromRGB(255, 118, 32),
		modelParts = {
			partSpec("LegL", "Block", Vector3.new(0.62, 1.28, 0.62), CFrame.new(-0.54, 0.64, 0), Color3.fromRGB(62, 44, 34), Enum.Material.Wood),
			partSpec("LegR", "Block", Vector3.new(0.62, 1.28, 0.62), CFrame.new(0.54, 0.64, 0), Color3.fromRGB(62, 44, 34), Enum.Material.Wood),
			partSpec("Torso", "Block", Vector3.new(1.92, 1.56, 1.18), CFrame.new(0, 2.04, 0), Color3.fromRGB(54, 38, 30), Enum.Material.Wood),
			partSpec("LeftArm", "Block", Vector3.new(0.52, 1.48, 0.52), CFrame.new(-1.26, 1.92, -0.08), Color3.fromRGB(62, 44, 34), Enum.Material.Wood),
			partSpec("RightArm", "Block", Vector3.new(0.52, 1.48, 0.52), CFrame.new(1.26, 2.02, -0.28) * CFrame.Angles(math.rad(-32), 0, 0), Color3.fromRGB(62, 44, 34), Enum.Material.Wood),
			partSpec("Head", "Ball", Vector3.new(1.04, 1.02, 1.02), CFrame.new(0, 3.26, -0.06), Color3.fromRGB(58, 42, 34), Enum.Material.Wood),
			partSpec("HeadCrown", "Wedge", Vector3.new(0.74, 0.54, 0.84), CFrame.new(0, 3.84, 0.04), Color3.fromRGB(48, 128, 56), Enum.Material.SmoothPlastic),
			partSpec("AmberEyes", "Block", Vector3.new(0.68, 0.2, 0.18), CFrame.new(0, 3.38, -0.52), Color3.fromRGB(255, 178, 38), Enum.Material.Neon, nil, true),
			partSpec("CigarStick", "Cylinder", Vector3.new(1.48, 0.24, 0.24), CFrame.new(0.76, 3.04, -0.82) * CFrame.Angles(0, math.rad(48), 0), Color3.fromRGB(128, 78, 42), Enum.Material.Wood),
			partSpec("AuraCore", "Ball", Vector3.new(0.44, 0.44, 0.44), CFrame.new(1.28, 3.04, -1.32), Color3.fromRGB(255, 92, 24), Enum.Material.Neon, nil, true),
		},
	},
	TikbalangMane = {
		id = "TikbalangMane",
		name = "Tikbalang",
		rarity = "Mythic",
		biomeId = "EnchantedForest",
		setId = "AlamatLegends",
		basePhpPerSec = 125000000,
		basePhpPerMin = 7500000000,
		silhouette = "Tikbalang",
		moveStyle = "stride",
		primaryColor = Color3.fromRGB(82, 62, 52),
		accentColor = Color3.fromRGB(255, 214, 64),
		modelParts = {
			partSpec("LegL", "Block", Vector3.new(0.42, 1.42, 0.46), CFrame.new(-0.42, 0.71, 0), Color3.fromRGB(72, 54, 44), Enum.Material.Slate),
			partSpec("LegR", "Block", Vector3.new(0.42, 1.42, 0.46), CFrame.new(0.42, 0.71, 0), Color3.fromRGB(72, 54, 44), Enum.Material.Slate),
			partSpec("Torso", "Block", Vector3.new(1.36, 1.38, 0.88), CFrame.new(0, 2.08, 0), Color3.fromRGB(82, 62, 52), Enum.Material.SmoothPlastic),
			partSpec("LeftArm", "Block", Vector3.new(0.36, 1.36, 0.36), CFrame.new(-0.92, 1.98, -0.1) * CFrame.Angles(math.rad(-14), 0, math.rad(12)), Color3.fromRGB(72, 54, 44), Enum.Material.SmoothPlastic),
			partSpec("RightArm", "Block", Vector3.new(0.36, 1.36, 0.36), CFrame.new(0.92, 1.98, -0.1) * CFrame.Angles(math.rad(-14), 0, math.rad(-12)), Color3.fromRGB(72, 54, 44), Enum.Material.SmoothPlastic),
			partSpec("HorseSnout", "Block", Vector3.new(0.72, 0.76, 1.42), CFrame.new(0, 3.16, -0.34) * CFrame.Angles(math.rad(16), 0, 0), Color3.fromRGB(88, 68, 56), Enum.Material.SmoothPlastic),
			partSpec("HeadCrown", "Wedge", Vector3.new(0.34, 1.28, 0.78), CFrame.new(0, 3.48, 0.28), Color3.fromRGB(255, 214, 64), Enum.Material.Neon, nil, true),
			partSpec("EyeGlow", "Block", Vector3.new(0.76, 0.18, 0.2), CFrame.new(0, 3.28, -0.68), Color3.fromRGB(244, 63, 94), Enum.Material.Neon, nil, true),
			partSpec("TailSegment1", "Block", Vector3.new(0.28, 0.28, 0.56), CFrame.new(0, 1.54, 0.68) * CFrame.Angles(math.rad(-18), 0, 0), Color3.fromRGB(255, 214, 64), Enum.Material.Neon, nil, true),
			partSpec("TailSegment2", "Block", Vector3.new(0.24, 0.24, 0.54), CFrame.new(0, 1.38, 1.16) * CFrame.Angles(math.rad(-26), 0, 0), Color3.fromRGB(255, 186, 48), Enum.Material.Neon, nil, true),
			partSpec("TailSegment3", "Wedge", Vector3.new(0.22, 0.24, 0.52), CFrame.new(0, 1.18, 1.62) * CFrame.Angles(math.rad(-32), 0, 0), Color3.fromRGB(244, 63, 94), Enum.Material.Neon, nil, true),
		},
	},
	MakilingHarp = {
		id = "MakilingHarp",
		name = "Mariang Makiling",
		rarity = "Mythic",
		biomeId = "EnchantedForest",
		setId = "AlamatLegends",
		basePhpPerSec = 160000000,
		basePhpPerMin = 9600000000,
		silhouette = "MariangMakiling",
		moveStyle = "float",
		primaryColor = Color3.fromRGB(52, 206, 134),
		accentColor = Color3.fromRGB(255, 214, 78),
		modelParts = {
			partSpec("EmeraldGown", "Cylinder", Vector3.new(1.52, 1.28, 1.28), CFrame.new(0, 1.12, 0) * CYL_UP, Color3.fromRGB(46, 186, 118), Enum.Material.Fabric),
			partSpec("GoldSash", "Cylinder", Vector3.new(0.24, 1.12, 1.12), CFrame.new(0, 1.62, 0) * CYL_UP, Color3.fromRGB(255, 214, 72), Enum.Material.Metal),
			partSpec("Torso", "Block", Vector3.new(0.84, 0.92, 0.52), CFrame.new(0, 2.12, 0), Color3.fromRGB(58, 206, 134), Enum.Material.SmoothPlastic),
			partSpec("Cape", "Block", Vector3.new(1.16, 1.62, 0.12), CFrame.new(0, 1.68, 0.44) * CFrame.Angles(math.rad(18), 0, 0), Color3.fromRGB(72, 248, 188), Enum.Material.Neon, 0.18, true),
			partSpec("LeftArm", "Block", Vector3.new(0.24, 0.86, 0.24), CFrame.new(-0.62, 2.06, -0.1) * CFrame.Angles(math.rad(-18), 0, math.rad(20)), Color3.fromRGB(238, 198, 168), Enum.Material.SmoothPlastic),
			partSpec("RightArm", "Block", Vector3.new(0.24, 0.86, 0.24), CFrame.new(0.62, 2.06, -0.1) * CFrame.Angles(math.rad(-18), 0, math.rad(-20)), Color3.fromRGB(238, 198, 168), Enum.Material.SmoothPlastic),
			partSpec("Head", "Ball", Vector3.new(0.74, 0.76, 0.74), CFrame.new(0, 2.94, 0), Color3.fromRGB(238, 198, 168), Enum.Material.SmoothPlastic),
			partSpec("Eyes", "Block", Vector3.new(0.48, 0.13, 0.14), CFrame.new(0, 2.98, -0.35), Color3.fromRGB(72, 248, 188), Enum.Material.Neon, nil, true),
			partSpec("HeadCrown", "Cylinder", Vector3.new(0.24, 0.86, 0.86), CFrame.new(0, 3.24, 0) * CYL_UP, Color3.fromRGB(255, 218, 86), Enum.Material.Neon, nil, true),
			partSpec("AuraCore", "Ball", Vector3.new(0.48, 0.48, 0.48), CFrame.new(0, 2.22, -0.46), Color3.fromRGB(255, 218, 86), Enum.Material.Neon, nil, true),
			partSpec("ForestHalo", "Cylinder", Vector3.new(0.14, 1.95, 1.95), CFrame.new(0, 2.74, 0.38) * CFrame.Angles(0, math.rad(90), 0), Color3.fromRGB(72, 248, 188), Enum.Material.Neon, 0.15, true),
			partSpec("MistRing", "Cylinder", Vector3.new(0.16, 1.92, 1.92), CFrame.new(0, 0.52, 0) * CYL_UP, Color3.fromRGB(45, 245, 216), Enum.Material.Neon, 0.2, true),
		},
	},
	IbongAdarna = {
		id = "IbongAdarna",
		name = "Ibong Adarna",
		rarity = "Mythic",
		biomeId = "EnchantedForest",
		setId = "AlamatLegends",
		basePhpPerSec = 200000000,
		basePhpPerMin = 12000000000,
		silhouette = "IbongAdarna",
		moveStyle = "fly",
		primaryColor = Color3.fromRGB(255, 114, 68),
		accentColor = Color3.fromRGB(56, 189, 248),
		modelParts = {
			partSpec("Body", "Ball", Vector3.new(1.12, 1.06, 1.56), CFrame.new(0, 1.52, 0), Color3.fromRGB(255, 96, 62), Enum.Material.SmoothPlastic),
			partSpec("AuraCore", "Ball", Vector3.new(0.56, 0.56, 0.56), CFrame.new(0, 1.56, -0.66), Color3.fromRGB(45, 245, 216), Enum.Material.Neon, nil, true),
			partSpec("LeftWing", "Wedge", Vector3.new(0.22, 1.78, 1.52), CFrame.new(-1.18, 2.02, 0) * CFrame.Angles(0, 0, math.rad(46)), Color3.fromRGB(255, 209, 42), Enum.Material.Neon, nil, true),
			partSpec("RightWing", "Wedge", Vector3.new(0.22, 1.78, 1.52), CFrame.new(1.18, 2.02, 0) * CFrame.Angles(0, 0, math.rad(-46)), Color3.fromRGB(56, 189, 248), Enum.Material.Neon, nil, true),
			partSpec("Head", "Ball", Vector3.new(0.64, 0.64, 0.72), CFrame.new(0, 2.28, -0.62), Color3.fromRGB(255, 224, 96), Enum.Material.SmoothPlastic),
			partSpec("Eyes", "Block", Vector3.new(0.52, 0.14, 0.16), CFrame.new(0, 2.34, -0.94), Color3.fromRGB(45, 245, 216), Enum.Material.Neon, nil, true),
			partSpec("HeadCrown", "Wedge", Vector3.new(0.24, 0.66, 0.68), CFrame.new(0, 2.76, -0.56), Color3.fromRGB(255, 209, 42), Enum.Material.Neon, nil, true),
			partSpec("TailSegment1", "Block", Vector3.new(0.64, 0.2, 0.76), CFrame.new(0, 1.54, 0.96) * CFrame.Angles(math.rad(-14), 0, 0), Color3.fromRGB(168, 85, 247), Enum.Material.Neon, nil, true),
			partSpec("TailSegment2", "Block", Vector3.new(0.84, 0.18, 0.78), CFrame.new(0, 1.42, 1.62) * CFrame.Angles(math.rad(-22), 0, 0), Color3.fromRGB(56, 189, 248), Enum.Material.Neon, nil, true),
			partSpec("TailSegment3", "Wedge", Vector3.new(1.06, 0.16, 0.84), CFrame.new(0, 1.24, 2.28) * CFrame.Angles(math.rad(-28), 0, 0), Color3.fromRGB(45, 245, 216), Enum.Material.Neon, nil, true),
		},
	},
	-- ========================================================================
	-- 8. PEARL SEA (8): Ocean Spirits & Sea Legends
	-- ========================================================================
	VintaSailboat = {
		id = "VintaSailboat",
		name = "Siyokoy",
		rarity = "Legendary",
		biomeId = "PearlSea",
		setId = "FiestaIcons",
		basePhpPerSec = 360000000,
		basePhpPerMin = 21600000000,
		silhouette = "Siyokoy",
		moveStyle = "stride",
		primaryColor = Color3.fromRGB(38, 148, 128),
		accentColor = Color3.fromRGB(56, 238, 218),
		modelParts = makeGiantParts(Color3.fromRGB(38, 148, 128), Color3.fromRGB(24, 96, 98), Color3.fromRGB(56, 238, 218), Enum.Material.SmoothPlastic, true),
	},
	KulintangGongs = {
		id = "KulintangGongs",
		name = "Ugkoy",
		rarity = "Legendary",
		biomeId = "PearlSea",
		setId = "FiestaIcons",
		basePhpPerSec = 540000000,
		basePhpPerMin = 32400000000,
		silhouette = "Ugkoy",
		moveStyle = "stride",
		primaryColor = Color3.fromRGB(46, 118, 124),
		accentColor = Color3.fromRGB(112, 245, 228),
		modelParts = makeWitchParts(Color3.fromRGB(34, 92, 102), Color3.fromRGB(52, 148, 132), Color3.fromRGB(112, 245, 228)),
	},
	SouthSeaPearl = {
		id = "SouthSeaPearl",
		name = "Magindara",
		rarity = "Legendary",
		biomeId = "PearlSea",
		setId = "FiestaIcons",
		basePhpPerSec = 800000000,
		basePhpPerMin = 48000000000,
		silhouette = "Magindara",
		moveStyle = "float",
		primaryColor = Color3.fromRGB(244, 142, 186),
		accentColor = Color3.fromRGB(118, 238, 255),
		modelParts = makeDiwataParts(Color3.fromRGB(244, 142, 186), Color3.fromRGB(118, 238, 255), Color3.fromRGB(255, 248, 232), true),
	},
	JeepneyCrown = {
		id = "JeepneyCrown",
		name = "Lalahon",
		rarity = "Legendary",
		biomeId = "PearlSea",
		setId = "FiestaIcons",
		basePhpPerSec = 1150000000,
		basePhpPerMin = 69000000000,
		silhouette = "Lalahon",
		moveStyle = "float",
		primaryColor = Color3.fromRGB(239, 78, 52),
		accentColor = Color3.fromRGB(255, 209, 42),
		modelParts = makeDiwataParts(Color3.fromRGB(239, 78, 52), Color3.fromRGB(255, 209, 42), Color3.fromRGB(255, 168, 48), true),
	},
	CoralPagoda = {
		id = "CoralPagoda",
		name = "Berbalang",
		rarity = "Mythic",
		biomeId = "PearlSea",
		setId = "AlamatLegends",
		basePhpPerSec = 1600000000,
		basePhpPerMin = 96000000000,
		silhouette = "Berbalang",
		moveStyle = "fly",
		primaryColor = Color3.fromRGB(96, 82, 198),
		accentColor = Color3.fromRGB(45, 245, 216),
		modelParts = makeWingedParts(Color3.fromRGB(96, 82, 198), Color3.fromRGB(45, 245, 216), Color3.fromRGB(244, 114, 148), Enum.Material.Metal, true),
	},
	CapizChandelier = {
		id = "CapizChandelier",
		name = "Mebuyan",
		rarity = "Mythic",
		biomeId = "PearlSea",
		setId = "FiestaIcons",
		basePhpPerSec = 2150000000,
		basePhpPerMin = 129000000000,
		silhouette = "Mebuyan",
		moveStyle = "float",
		primaryColor = Color3.fromRGB(82, 98, 196),
		accentColor = Color3.fromRGB(224, 248, 255),
		modelParts = makeDiwataParts(Color3.fromRGB(82, 98, 196), Color3.fromRGB(224, 248, 255), Color3.fromRGB(255, 224, 118), true),
	},
	SirenaTrident = {
		id = "SirenaTrident",
		name = "Sirena",
		rarity = "Mythic",
		biomeId = "PearlSea",
		setId = "AlamatLegends",
		basePhpPerSec = 2800000000,
		basePhpPerMin = 168000000000,
		silhouette = "Sirena",
		moveStyle = "float",
		primaryColor = Color3.fromRGB(32, 192, 228),
		accentColor = Color3.fromRGB(255, 248, 232),
		modelParts = {
			partSpec("TailSegment1", "Cylinder", Vector3.new(0.76, 0.84, 0.84), CFrame.new(0, 1.48, 0.14) * CFrame.Angles(math.rad(16), 0, math.rad(90)), Color3.fromRGB(32, 192, 228), Enum.Material.SmoothPlastic),
			partSpec("TailSegment2", "Cylinder", Vector3.new(0.68, 0.64, 0.64), CFrame.new(0, 0.96, 0.44) * CFrame.Angles(math.rad(34), 0, math.rad(90)), Color3.fromRGB(38, 214, 240), Enum.Material.SmoothPlastic),
			partSpec("TailSegment3", "Wedge", Vector3.new(1.06, 0.78, 0.44), CFrame.new(0, 0.56, 0.88) * CFrame.Angles(math.rad(46), 0, 0), Color3.fromRGB(45, 224, 248), Enum.Material.Neon, nil, true),
			partSpec("Torso", "Block", Vector3.new(0.84, 0.92, 0.52), CFrame.new(0, 2.18, 0), Color3.fromRGB(238, 198, 174), Enum.Material.SmoothPlastic),
			partSpec("LeftArm", "Block", Vector3.new(0.24, 0.84, 0.24), CFrame.new(-0.6, 2.14, -0.1) * CFrame.Angles(math.rad(-18), 0, math.rad(20)), Color3.fromRGB(238, 198, 174), Enum.Material.SmoothPlastic),
			partSpec("RightArm", "Block", Vector3.new(0.24, 0.84, 0.24), CFrame.new(0.6, 2.18, -0.16) * CFrame.Angles(math.rad(-32), 0, math.rad(-16)), Color3.fromRGB(238, 198, 174), Enum.Material.SmoothPlastic),
			partSpec("AuraCore", "Ball", Vector3.new(0.42, 0.42, 0.42), CFrame.new(0, 2.26, -0.38), Color3.fromRGB(255, 248, 232), Enum.Material.Neon, nil, true),
			partSpec("Head", "Ball", Vector3.new(0.74, 0.76, 0.74), CFrame.new(0, 2.98, 0), Color3.fromRGB(238, 198, 174), Enum.Material.SmoothPlastic),
			partSpec("Eyes", "Block", Vector3.new(0.48, 0.13, 0.14), CFrame.new(0, 3.02, -0.35), Color3.fromRGB(56, 224, 255), Enum.Material.Neon, nil, true),
			partSpec("HeadCrown", "Cylinder", Vector3.new(0.24, 0.84, 0.84), CFrame.new(0, 3.28, 0) * CYL_UP, Color3.fromRGB(255, 248, 232), Enum.Material.Neon, nil, true),
			partSpec("TridentShaft", "Cylinder", Vector3.new(2.25, 0.14, 0.14), CFrame.new(0.84, 2.08, -0.24) * CYL_UP, Color3.fromRGB(255, 214, 72), Enum.Material.Metal),
			partSpec("TridentProngs", "Block", Vector3.new(0.88, 0.56, 0.16), CFrame.new(0.84, 3.32, -0.24), Color3.fromRGB(56, 224, 255), Enum.Material.Neon, nil, true),
		},
	},
	AmanSinayaOrb = {
		id = "AmanSinayaOrb",
		name = "Aman Sinaya",
		rarity = "Celestial",
		biomeId = "PearlSea",
		setId = "AlamatLegends",
		basePhpPerSec = 3500000000,
		basePhpPerMin = 210000000000,
		silhouette = "AmanSinaya",
		moveStyle = "float",
		primaryColor = Color3.fromRGB(32, 218, 255),
		accentColor = Color3.fromRGB(45, 245, 216),
		modelParts = makeDiwataParts(Color3.fromRGB(32, 198, 248), Color3.fromRGB(45, 245, 216), Color3.fromRGB(235, 255, 255), true),
	},
	-- ========================================================================
	-- 9. MYTHIC DIWATA (8): Komiks Heroes & Mythic Guardians
	-- ========================================================================
	SantoNinoStandard = {
		id = "SantoNinoStandard",
		name = "Darna",
		rarity = "Mythic",
		biomeId = "MythicDiwata",
		setId = "FiestaIcons",
		basePhpPerSec = 6500000000,
		basePhpPerMin = 390000000000,
		silhouette = "Darna",
		moveStyle = "fly",
		primaryColor = Color3.fromRGB(232, 38, 52),
		accentColor = Color3.fromRGB(255, 209, 42),
		modelParts = {
			partSpec("BootL", "Block", Vector3.new(0.36, 0.96, 0.36), CFrame.new(-0.28, 0.86, 0.24) * CFrame.Angles(math.rad(22), 0, 0), Color3.fromRGB(228, 36, 48), Enum.Material.SmoothPlastic),
			partSpec("BootR", "Block", Vector3.new(0.36, 0.96, 0.36), CFrame.new(0.28, 0.86, 0.24) * CFrame.Angles(math.rad(22), 0, 0), Color3.fromRGB(228, 36, 48), Enum.Material.SmoothPlastic),
			partSpec("HeroTorso", "Block", Vector3.new(1.06, 1.18, 0.62), CFrame.new(0, 1.88, 0), Color3.fromRGB(232, 38, 52), Enum.Material.SmoothPlastic),
			partSpec("GoldBelt", "Block", Vector3.new(1.12, 0.26, 0.68), CFrame.new(0, 1.38, 0), Color3.fromRGB(255, 209, 42), Enum.Material.Metal),
			partSpec("AuraCore", "Ball", Vector3.new(0.46, 0.46, 0.22), CFrame.new(0, 1.96, -0.34), Color3.fromRGB(255, 228, 86), Enum.Material.Neon, nil, true),
			partSpec("Cape", "Block", Vector3.new(1.22, 1.56, 0.14), CFrame.new(0, 1.66, 0.54) * CFrame.Angles(math.rad(24), 0, 0), Color3.fromRGB(224, 34, 46), Enum.Material.Fabric),
			partSpec("LeftArm", "Block", Vector3.new(0.3, 0.96, 0.3), CFrame.new(-0.74, 2.28, -0.26) * CFrame.Angles(math.rad(-68), 0, math.rad(16)), Color3.fromRGB(238, 194, 158), Enum.Material.SmoothPlastic),
			partSpec("RightArm", "Block", Vector3.new(0.3, 0.96, 0.3), CFrame.new(0.74, 2.28, -0.26) * CFrame.Angles(math.rad(-68), 0, math.rad(-16)), Color3.fromRGB(238, 194, 158), Enum.Material.SmoothPlastic),
			partSpec("Head", "Ball", Vector3.new(0.76, 0.78, 0.76), CFrame.new(0, 2.84, -0.06), Color3.fromRGB(238, 194, 158), Enum.Material.SmoothPlastic),
			partSpec("Eyes", "Block", Vector3.new(0.48, 0.13, 0.14), CFrame.new(0, 2.88, -0.41), Color3.fromRGB(255, 228, 86), Enum.Material.Neon, nil, true),
			partSpec("HeadCrown", "Cylinder", Vector3.new(0.22, 0.84, 0.84), CFrame.new(0, 3.16, -0.06) * CYL_UP, Color3.fromRGB(255, 214, 52), Enum.Material.Neon, nil, true),
			partSpec("WingedHelm", "Wedge", Vector3.new(0.2, 0.76, 0.68), CFrame.new(-0.56, 3.12, -0.04) * CFrame.Angles(0, 0, math.rad(38)), Color3.fromRGB(255, 214, 52), Enum.Material.Neon, nil, true),
			partSpec("WingedHelmR", "Wedge", Vector3.new(0.2, 0.76, 0.68), CFrame.new(0.56, 3.12, -0.04) * CFrame.Angles(0, 0, math.rad(-38)), Color3.fromRGB(255, 214, 52), Enum.Material.Neon, nil, true),
		},
	},
	BernabeGauntlet = {
		id = "BernabeGauntlet",
		name = "Captain Barbell",
		rarity = "Mythic",
		biomeId = "MythicDiwata",
		setId = "AlamatLegends",
		basePhpPerSec = 10000000000,
		basePhpPerMin = 600000000000,
		silhouette = "CaptainBarbell",
		moveStyle = "fly",
		primaryColor = Color3.fromRGB(37, 99, 235),
		accentColor = Color3.fromRGB(255, 209, 42),
		modelParts = {
			partSpec("BootL", "Block", Vector3.new(0.42, 0.98, 0.42), CFrame.new(-0.32, 0.88, 0.24) * CFrame.Angles(math.rad(22), 0, 0), Color3.fromRGB(228, 38, 52), Enum.Material.SmoothPlastic),
			partSpec("BootR", "Block", Vector3.new(0.42, 0.98, 0.42), CFrame.new(0.32, 0.88, 0.24) * CFrame.Angles(math.rad(22), 0, 0), Color3.fromRGB(228, 38, 52), Enum.Material.SmoothPlastic),
			partSpec("SuitTorso", "Block", Vector3.new(1.36, 1.32, 0.76), CFrame.new(0, 1.96, 0), Color3.fromRGB(37, 99, 235), Enum.Material.SmoothPlastic),
			partSpec("AuraCore", "Cylinder", Vector3.new(0.84, 0.2, 0.2), CFrame.new(0, 2.08, -0.42), Color3.fromRGB(255, 224, 72), Enum.Material.Neon, nil, true),
			partSpec("Cape", "Block", Vector3.new(1.34, 1.62, 0.14), CFrame.new(0, 1.72, 0.58) * CFrame.Angles(math.rad(24), 0, 0), Color3.fromRGB(232, 38, 48), Enum.Material.Fabric),
			partSpec("LeftArm", "Block", Vector3.new(0.38, 1.04, 0.38), CFrame.new(-0.92, 2.34, -0.3) * CFrame.Angles(math.rad(-72), 0, math.rad(12)), Color3.fromRGB(37, 99, 235), Enum.Material.SmoothPlastic),
			partSpec("RightArm", "Block", Vector3.new(0.38, 1.04, 0.38), CFrame.new(0.92, 2.34, -0.3) * CFrame.Angles(math.rad(-72), 0, math.rad(-12)), Color3.fromRGB(37, 99, 235), Enum.Material.SmoothPlastic),
			partSpec("Head", "Ball", Vector3.new(0.78, 0.8, 0.78), CFrame.new(0, 2.98, -0.06), Color3.fromRGB(228, 178, 138), Enum.Material.SmoothPlastic),
			partSpec("Eyes", "Block", Vector3.new(0.5, 0.14, 0.14), CFrame.new(0, 3.02, -0.42), Color3.fromRGB(56, 189, 248), Enum.Material.Neon, nil, true),
			partSpec("HeadCrown", "Block", Vector3.new(0.42, 0.3, 0.24), CFrame.new(0, 3.36, -0.26), Color3.fromRGB(255, 209, 42), Enum.Material.Neon, nil, true),
		},
	},
	SampaguitaScepter = {
		id = "SampaguitaScepter",
		name = "Maria Sinukuan",
		rarity = "Mythic",
		biomeId = "MythicDiwata",
		setId = "AlamatLegends",
		basePhpPerSec = 15000000000,
		basePhpPerMin = 900000000000,
		silhouette = "MariaSinukuan",
		moveStyle = "float",
		primaryColor = Color3.fromRGB(255, 250, 236),
		accentColor = Color3.fromRGB(244, 63, 94),
		modelParts = makeDiwataParts(Color3.fromRGB(255, 250, 236), Color3.fromRGB(244, 63, 94), Color3.fromRGB(255, 218, 86), true),
	},
	KampilanBlade = {
		id = "KampilanBlade",
		name = "Indarapatra",
		rarity = "Mythic",
		biomeId = "MythicDiwata",
		setId = "AlamatLegends",
		basePhpPerSec = 22000000000,
		basePhpPerMin = 1320000000000,
		silhouette = "Indarapatra",
		moveStyle = "stride",
		primaryColor = Color3.fromRGB(224, 48, 68),
		accentColor = Color3.fromRGB(255, 209, 42),
		modelParts = makeHeroParts(Color3.fromRGB(224, 48, 68), Color3.fromRGB(255, 209, 42), Color3.fromRGB(255, 224, 96), Color3.fromRGB(235, 246, 255), true),
	},
	BathalaSunDisc = {
		id = "BathalaSunDisc",
		name = "Sulayman",
		rarity = "Mythic",
		biomeId = "MythicDiwata",
		setId = "AlamatLegends",
		basePhpPerSec = 31000000000,
		basePhpPerMin = 1860000000000,
		silhouette = "Sulayman",
		moveStyle = "stride",
		primaryColor = Color3.fromRGB(255, 198, 42),
		accentColor = Color3.fromRGB(244, 63, 94),
		modelParts = makeHeroParts(Color3.fromRGB(255, 198, 42), Color3.fromRGB(244, 63, 94), Color3.fromRGB(255, 232, 112), Color3.fromRGB(255, 168, 42), true),
	},
	MythicSarimanok = {
		id = "MythicSarimanok",
		name = "Sarimanok",
		rarity = "Mythic",
		biomeId = "MythicDiwata",
		setId = "AlamatLegends",
		basePhpPerSec = 42000000000,
		basePhpPerMin = 2520000000000,
		silhouette = "Sarimanok",
		moveStyle = "fly",
		primaryColor = Color3.fromRGB(244, 63, 94),
		accentColor = Color3.fromRGB(255, 209, 42),
		modelParts = {
			partSpec("Body", "Ball", Vector3.new(1.18, 1.08, 1.72), CFrame.new(0, 1.48, 0), Color3.fromRGB(244, 63, 94), Enum.Material.SmoothPlastic),
			partSpec("AuraCore", "Ball", Vector3.new(0.52, 0.52, 0.52), CFrame.new(0, 1.56, -0.78), Color3.fromRGB(255, 224, 80), Enum.Material.Neon, nil, true),
			partSpec("NeckHead", "Block", Vector3.new(0.52, 0.96, 0.58), CFrame.new(0, 2.2, -0.72) * CFrame.Angles(math.rad(14), 0, 0), Color3.fromRGB(244, 63, 94), Enum.Material.SmoothPlastic),
			partSpec("Eyes", "Block", Vector3.new(0.54, 0.14, 0.16), CFrame.new(0, 2.48, -0.96), Color3.fromRGB(56, 189, 248), Enum.Material.Neon, nil, true),
			partSpec("Beak", "Wedge", Vector3.new(0.24, 0.46, 0.28), CFrame.new(0, 2.48, -1.18) * CFrame.Angles(math.rad(-90), 0, 0), Color3.fromRGB(255, 209, 42), Enum.Material.Metal),
			partSpec("HeadCrown", "Wedge", Vector3.new(0.24, 0.66, 0.78), CFrame.new(0, 2.86, -0.62), Color3.fromRGB(255, 224, 80), Enum.Material.Neon, nil, true),
			partSpec("LeftWing", "Wedge", Vector3.new(0.24, 1.56, 1.48), CFrame.new(-1.12, 1.88, 0.08) * CFrame.Angles(0, 0, math.rad(42)), Color3.fromRGB(56, 189, 248), Enum.Material.Neon, nil, true),
			partSpec("RightWing", "Wedge", Vector3.new(0.24, 1.56, 1.48), CFrame.new(1.12, 1.88, 0.08) * CFrame.Angles(0, 0, math.rad(-42)), Color3.fromRGB(56, 189, 248), Enum.Material.Neon, nil, true),
			partSpec("TailSegment1", "Block", Vector3.new(0.86, 0.22, 0.84), CFrame.new(0, 1.72, 1.02) * CFrame.Angles(math.rad(24), 0, 0), Color3.fromRGB(255, 209, 42), Enum.Material.Neon, nil, true),
			partSpec("TailSegment2", "Block", Vector3.new(1.14, 0.2, 0.86), CFrame.new(0, 2.02, 1.66) * CFrame.Angles(math.rad(32), 0, 0), Color3.fromRGB(244, 63, 94), Enum.Material.Neon, nil, true),
			partSpec("TailSegment3", "Wedge", Vector3.new(1.38, 0.18, 0.92), CFrame.new(0, 2.38, 2.32) * CFrame.Angles(math.rad(38), 0, 0), Color3.fromRGB(56, 189, 248), Enum.Material.Neon, nil, true),
		},
	},
	HananPhoenix = {
		id = "HananPhoenix",
		name = "Hanan",
		rarity = "Celestial",
		biomeId = "MythicDiwata",
		setId = "AlamatLegends",
		basePhpPerSec = 52000000000,
		basePhpPerMin = 3120000000000,
		silhouette = "Hanan",
		moveStyle = "fly",
		primaryColor = Color3.fromRGB(255, 168, 92),
		accentColor = Color3.fromRGB(45, 245, 216),
		modelParts = makeWingedParts(Color3.fromRGB(255, 148, 86), Color3.fromRGB(255, 218, 96), Color3.fromRGB(45, 245, 216), Enum.Material.Neon, true),
	},
	AnitunStormIdol = {
		id = "AnitunStormIdol",
		name = "Anitun Tabu",
		rarity = "Celestial",
		biomeId = "MythicDiwata",
		setId = "AlamatLegends",
		basePhpPerSec = 65000000000,
		basePhpPerMin = 3900000000000,
		silhouette = "AnitunTabu",
		moveStyle = "float",
		primaryColor = Color3.fromRGB(118, 214, 255),
		accentColor = Color3.fromRGB(168, 85, 247),
		modelParts = makeDiwataParts(Color3.fromRGB(118, 214, 255), Color3.fromRGB(168, 85, 247), Color3.fromRGB(45, 245, 216), true),
	},
	-- ========================================================================
	-- 10. BATHALA SKY (8): Celestial Deities & Cosmic Dragons
	-- ========================================================================
	StarlightParol = {
		id = "StarlightParol",
		name = "Minokawa",
		rarity = "Celestial",
		biomeId = "BathalaSky",
		setId = "FiestaIcons",
		basePhpPerSec = 120000000000,
		basePhpPerMin = 7200000000000,
		silhouette = "Minokawa",
		moveStyle = "fly",
		primaryColor = Color3.fromRGB(168, 228, 248),
		accentColor = Color3.fromRGB(45, 245, 216),
		modelParts = {
			partSpec("DragonBody", "Ball", Vector3.new(1.24, 1.08, 1.92), CFrame.new(0, 1.56, 0), Color3.fromRGB(168, 228, 248), Enum.Material.SmoothPlastic),
			partSpec("AuraCore", "Ball", Vector3.new(0.62, 0.62, 0.62), CFrame.new(0, 1.62, -0.82), Color3.fromRGB(45, 245, 216), Enum.Material.Neon, nil, true),
			partSpec("DragonHead", "Block", Vector3.new(0.76, 0.68, 1.12), CFrame.new(0, 2.18, -1.04) * CFrame.Angles(math.rad(12), 0, 0), Color3.fromRGB(214, 244, 255), Enum.Material.Metal),
			partSpec("HeadCrown", "Wedge", Vector3.new(0.26, 0.66, 0.84), CFrame.new(0, 2.68, -0.84), Color3.fromRGB(255, 242, 168), Enum.Material.Neon, nil, true),
			partSpec("MoonEyes", "Block", Vector3.new(0.78, 0.2, 0.22), CFrame.new(0, 2.28, -1.42), Color3.fromRGB(45, 245, 216), Enum.Material.Neon, nil, true),
			partSpec("LeftWing", "Wedge", Vector3.new(0.22, 2.08, 1.82), CFrame.new(-1.38, 2.08, 0.06) * CFrame.Angles(0, 0, math.rad(52)), Color3.fromRGB(45, 245, 216), Enum.Material.Neon, nil, true),
			partSpec("RightWing", "Wedge", Vector3.new(0.22, 2.08, 1.82), CFrame.new(1.38, 2.08, 0.06) * CFrame.Angles(0, 0, math.rad(-52)), Color3.fromRGB(45, 245, 216), Enum.Material.Neon, nil, true),
			partSpec("TailSegment1", "Block", Vector3.new(0.56, 0.36, 0.84), CFrame.new(0, 1.64, 1.18) * CFrame.Angles(math.rad(14), 0, 0), Color3.fromRGB(168, 228, 248), Enum.Material.Metal),
			partSpec("TailSegment2", "Block", Vector3.new(0.42, 0.3, 0.82), CFrame.new(0, 1.8, 1.88) * CFrame.Angles(math.rad(20), 0, 0), Color3.fromRGB(45, 245, 216), Enum.Material.Neon, nil, true),
			partSpec("TailSegment3", "Wedge", Vector3.new(0.36, 0.88, 0.96), CFrame.new(0, 2.06, 2.58) * CFrame.Angles(math.rad(-26), 0, 0), Color3.fromRGB(255, 242, 168), Enum.Material.Neon, nil, true),
		},
	},
	CloudCarabao = {
		id = "CloudCarabao",
		name = "Lakapati",
		rarity = "Celestial",
		biomeId = "BathalaSky",
		setId = "AlamatLegends",
		basePhpPerSec = 200000000000,
		basePhpPerMin = 12000000000000,
		silhouette = "Lakapati",
		moveStyle = "float",
		primaryColor = Color3.fromRGB(224, 248, 232),
		accentColor = Color3.fromRGB(255, 218, 86),
		modelParts = makeDiwataParts(Color3.fromRGB(224, 248, 232), Color3.fromRGB(255, 218, 86), Color3.fromRGB(45, 245, 216), true),
	},
	TalaCrown = {
		id = "TalaCrown",
		name = "Tala",
		rarity = "Celestial",
		biomeId = "BathalaSky",
		setId = "AlamatLegends",
		basePhpPerSec = 320000000000,
		basePhpPerMin = 19200000000000,
		silhouette = "Tala",
		moveStyle = "float",
		primaryColor = Color3.fromRGB(110, 245, 255),
		accentColor = Color3.fromRGB(255, 238, 148),
		modelParts = {
			partSpec("StarGown", "Cylinder", Vector3.new(1.52, 1.24, 1.24), CFrame.new(0, 1.12, 0) * CYL_UP, Color3.fromRGB(72, 198, 255), Enum.Material.Fabric),
			partSpec("Torso", "Block", Vector3.new(0.84, 0.94, 0.52), CFrame.new(0, 2.12, 0), Color3.fromRGB(118, 234, 255), Enum.Material.SmoothPlastic),
			partSpec("Cape", "Block", Vector3.new(1.18, 1.64, 0.12), CFrame.new(0, 1.66, 0.44) * CFrame.Angles(math.rad(18), 0, 0), Color3.fromRGB(45, 245, 216), Enum.Material.Neon, 0.18, true),
			partSpec("LeftArm", "Block", Vector3.new(0.24, 0.86, 0.24), CFrame.new(-0.62, 2.06, -0.1) * CFrame.Angles(math.rad(-18), 0, math.rad(20)), Color3.fromRGB(242, 246, 255), Enum.Material.SmoothPlastic),
			partSpec("RightArm", "Block", Vector3.new(0.24, 0.86, 0.24), CFrame.new(0.62, 2.06, -0.1) * CFrame.Angles(math.rad(-18), 0, math.rad(-20)), Color3.fromRGB(242, 246, 255), Enum.Material.SmoothPlastic),
			partSpec("Head", "Ball", Vector3.new(0.74, 0.76, 0.74), CFrame.new(0, 2.94, 0), Color3.fromRGB(242, 246, 255), Enum.Material.SmoothPlastic),
			partSpec("Eyes", "Block", Vector3.new(0.48, 0.13, 0.14), CFrame.new(0, 2.98, -0.35), Color3.fromRGB(255, 246, 168), Enum.Material.Neon, nil, true),
			partSpec("HeadCrown", "Wedge", Vector3.new(0.28, 0.92, 0.28), CFrame.new(0, 3.58, 0), Color3.fromRGB(255, 246, 168), Enum.Material.Neon, nil, true),
			partSpec("StarRing", "Cylinder", Vector3.new(0.14, 2.24, 2.24), CFrame.new(0, 2.18, 0) * CFrame.Angles(math.rad(68), 0, math.rad(22)), Color3.fromRGB(45, 245, 216), Enum.Material.Neon, nil, true),
			partSpec("AuraCore", "Ball", Vector3.new(0.52, 0.52, 0.52), CFrame.new(-0.96, 2.52, -0.28), Color3.fromRGB(255, 246, 168), Enum.Material.Neon, nil, true),
		},
	},
	MayariMoonCrest = {
		id = "MayariMoonCrest",
		name = "Mayari",
		rarity = "Celestial",
		biomeId = "BathalaSky",
		setId = "AlamatLegends",
		basePhpPerSec = 480000000000,
		basePhpPerMin = 28800000000000,
		silhouette = "Mayari",
		moveStyle = "float",
		primaryColor = Color3.fromRGB(168, 224, 255),
		accentColor = Color3.fromRGB(45, 245, 216),
		modelParts = {
			partSpec("LunarGown", "Cylinder", Vector3.new(1.52, 1.24, 1.24), CFrame.new(0, 1.12, 0) * CYL_UP, Color3.fromRGB(168, 224, 255), Enum.Material.Fabric),
			partSpec("Torso", "Block", Vector3.new(0.86, 0.94, 0.52), CFrame.new(0, 2.12, 0), Color3.fromRGB(198, 238, 255), Enum.Material.SmoothPlastic),
			partSpec("Cape", "Block", Vector3.new(1.18, 1.62, 0.12), CFrame.new(0, 1.66, 0.44) * CFrame.Angles(math.rad(18), 0, 0), Color3.fromRGB(186, 238, 255), Enum.Material.Neon, 0.2, true),
			partSpec("LeftArm", "Block", Vector3.new(0.24, 0.86, 0.24), CFrame.new(-0.62, 2.06, -0.1) * CFrame.Angles(math.rad(-18), 0, math.rad(20)), Color3.fromRGB(238, 242, 255), Enum.Material.SmoothPlastic),
			partSpec("RightArm", "Block", Vector3.new(0.24, 0.86, 0.24), CFrame.new(0.62, 2.06, -0.1) * CFrame.Angles(math.rad(-18), 0, math.rad(-20)), Color3.fromRGB(238, 242, 255), Enum.Material.SmoothPlastic),
			partSpec("Head", "Ball", Vector3.new(0.74, 0.76, 0.74), CFrame.new(0, 2.94, 0), Color3.fromRGB(238, 242, 255), Enum.Material.SmoothPlastic),
			partSpec("Eyes", "Block", Vector3.new(0.48, 0.13, 0.14), CFrame.new(0, 2.98, -0.35), Color3.fromRGB(45, 245, 216), Enum.Material.Neon, nil, true),
			partSpec("HeadCrown", "Cylinder", Vector3.new(0.24, 0.88, 0.88), CFrame.new(0, 3.24, 0) * CYL_UP, Color3.fromRGB(186, 238, 255), Enum.Material.Neon, nil, true),
			partSpec("CrescentHalo", "Cylinder", Vector3.new(0.16, 2.18, 2.18), CFrame.new(0, 2.82, 0.42) * CFrame.Angles(0, math.rad(90), 0), Color3.fromRGB(186, 238, 255), Enum.Material.Neon, nil, true),
			partSpec("AuraCore", "Ball", Vector3.new(0.58, 0.58, 0.58), CFrame.new(0.88, 2.38, -0.28), Color3.fromRGB(45, 245, 216), Enum.Material.Neon, nil, true),
			partSpec("OrbitRing", "Cylinder", Vector3.new(0.12, 2.25, 2.25), CFrame.new(0, 0.62, 0) * CYL_UP, Color3.fromRGB(168, 85, 247), Enum.Material.Neon, 0.15, true),
		},
	},
	ApolakiChariot = {
		id = "ApolakiChariot",
		name = "Apolaki",
		rarity = "Celestial",
		biomeId = "BathalaSky",
		setId = "AlamatLegends",
		basePhpPerSec = 700000000000,
		basePhpPerMin = 42000000000000,
		silhouette = "Apolaki",
		moveStyle = "float",
		primaryColor = Color3.fromRGB(255, 209, 42),
		accentColor = Color3.fromRGB(255, 118, 32),
		modelParts = {
			partSpec("SolarRobe", "Cylinder", Vector3.new(1.48, 1.26, 1.26), CFrame.new(0, 1.12, 0) * CYL_UP, Color3.fromRGB(255, 168, 38), Enum.Material.SmoothPlastic),
			partSpec("Torso", "Block", Vector3.new(1.08, 1.08, 0.64), CFrame.new(0, 2.12, 0), Color3.fromRGB(255, 209, 42), Enum.Material.Metal),
			partSpec("AuraCore", "Ball", Vector3.new(0.52, 0.52, 0.28), CFrame.new(0, 2.16, -0.36), Color3.fromRGB(255, 118, 32), Enum.Material.Neon, nil, true),
			partSpec("Cape", "Block", Vector3.new(1.24, 1.62, 0.14), CFrame.new(0, 1.66, 0.46) * CFrame.Angles(math.rad(18), 0, 0), Color3.fromRGB(255, 118, 32), Enum.Material.Fabric),
			partSpec("LeftArm", "Block", Vector3.new(0.28, 0.92, 0.28), CFrame.new(-0.72, 2.08, -0.1) * CFrame.Angles(math.rad(-18), 0, math.rad(16)), Color3.fromRGB(255, 209, 42), Enum.Material.SmoothPlastic),
			partSpec("RightArm", "Block", Vector3.new(0.28, 0.92, 0.28), CFrame.new(0.72, 2.12, -0.18) * CFrame.Angles(math.rad(-34), 0, math.rad(-16)), Color3.fromRGB(255, 209, 42), Enum.Material.SmoothPlastic),
			partSpec("Head", "Ball", Vector3.new(0.76, 0.78, 0.76), CFrame.new(0, 2.98, 0), Color3.fromRGB(255, 224, 168), Enum.Material.SmoothPlastic),
			partSpec("Eyes", "Block", Vector3.new(0.5, 0.14, 0.14), CFrame.new(0, 3.02, -0.36), Color3.fromRGB(255, 228, 86), Enum.Material.Neon, nil, true),
			partSpec("HeadCrown", "Cylinder", Vector3.new(0.26, 0.92, 0.92), CFrame.new(0, 3.28, 0) * CYL_UP, Color3.fromRGB(255, 228, 86), Enum.Material.Neon, nil, true),
			partSpec("SunRayVert", "Block", Vector3.new(0.28, 2.48, 0.18), CFrame.new(0, 2.74, 0.44), Color3.fromRGB(255, 228, 86), Enum.Material.Neon, nil, true),
			partSpec("SunRayHoriz", "Block", Vector3.new(2.48, 0.28, 0.18), CFrame.new(0, 2.74, 0.44), Color3.fromRGB(255, 228, 86), Enum.Material.Neon, nil, true),
			partSpec("SolarSpear", "Cylinder", Vector3.new(2.45, 0.16, 0.16), CFrame.new(0.92, 2.18, -0.24) * CYL_UP, Color3.fromRGB(255, 118, 32), Enum.Material.Neon, nil, true),
		},
	},
	CelestialBakunawa = {
		id = "CelestialBakunawa",
		name = "Bakunawa",
		rarity = "Celestial",
		biomeId = "BathalaSky",
		setId = "AlamatLegends",
		basePhpPerSec = 950000000000,
		basePhpPerMin = 57000000000000,
		silhouette = "Bakunawa",
		moveStyle = "fly",
		primaryColor = Color3.fromRGB(45, 245, 216),
		accentColor = Color3.fromRGB(255, 255, 255),
		modelParts = {
			partSpec("SerpentCore", "Block", Vector3.new(1.04, 0.78, 1.38), CFrame.new(0, 1.92, -0.05), Color3.fromRGB(45, 245, 216), Enum.Material.SmoothPlastic),
			partSpec("TailSegment1", "Block", Vector3.new(0.88, 0.62, 1.12), CFrame.new(0, 1.62, 0.94) * CFrame.Angles(math.rad(-14), 0, 0), Color3.fromRGB(32, 210, 200), Enum.Material.SmoothPlastic),
			partSpec("TailSegment2", "Block", Vector3.new(0.68, 0.5, 1.06), CFrame.new(0, 1.28, 1.88) * CFrame.Angles(math.rad(-18), 0, 0), Color3.fromRGB(45, 245, 216), Enum.Material.SmoothPlastic),
			partSpec("TailSegment3", "Wedge", Vector3.new(0.46, 0.56, 1.08), CFrame.new(0, 0.98, 2.76) * CFrame.Angles(math.rad(-22), 0, 0), Color3.fromRGB(235, 255, 255), Enum.Material.Neon, nil, true),
			partSpec("DragonHead", "Block", Vector3.new(0.86, 0.72, 1.18), CFrame.new(0, 2.48, -0.92) * CFrame.Angles(math.rad(12), 0, 0), Color3.fromRGB(75, 255, 232), Enum.Material.SmoothPlastic),
			partSpec("Eyes", "Block", Vector3.new(0.88, 0.2, 0.22), CFrame.new(0, 2.58, -1.36), Color3.fromRGB(255, 242, 168), Enum.Material.Neon, nil, true),
			partSpec("HeadCrown", "Wedge", Vector3.new(0.28, 0.68, 0.92), CFrame.new(0, 2.98, -0.64), Color3.fromRGB(235, 255, 255), Enum.Material.Neon, nil, true),
			partSpec("AuraCore", "Ball", Vector3.new(0.88, 0.88, 0.88), CFrame.new(0, 2.32, 0.58), Color3.fromRGB(255, 255, 240), Enum.Material.Neon, nil, true),
			partSpec("LeftWing", "Wedge", Vector3.new(0.22, 1.48, 1.24), CFrame.new(-1.18, 2.24, -0.22) * CFrame.Angles(0, 0, math.rad(46)), Color3.fromRGB(45, 245, 216), Enum.Material.Neon, nil, true),
			partSpec("RightWing", "Wedge", Vector3.new(0.22, 1.48, 1.24), CFrame.new(1.18, 2.24, -0.22) * CFrame.Angles(0, 0, math.rad(-46)), Color3.fromRGB(45, 245, 216), Enum.Material.Neon, nil, true),
		},
	},
	BituinOrrery = {
		id = "BituinOrrery",
		name = "Kaptan",
		rarity = "Celestial",
		biomeId = "BathalaSky",
		setId = "AlamatLegends",
		basePhpPerSec = 1200000000000,
		basePhpPerMin = 72000000000000,
		silhouette = "Kaptan",
		moveStyle = "float",
		primaryColor = Color3.fromRGB(128, 224, 255),
		accentColor = Color3.fromRGB(255, 224, 112),
		modelParts = makeDiwataParts(Color3.fromRGB(128, 224, 255), Color3.fromRGB(255, 224, 112), Color3.fromRGB(45, 245, 216), true),
	},
	BathalaThrone = {
		id = "BathalaThrone",
		name = "Bathala",
		rarity = "Celestial",
		biomeId = "BathalaSky",
		setId = "AlamatLegends",
		basePhpPerSec = 1500000000000,
		basePhpPerMin = 90000000000000,
		silhouette = "Bathala",
		moveStyle = "float",
		primaryColor = Color3.fromRGB(255, 218, 72),
		accentColor = Color3.fromRGB(45, 245, 216),
		modelParts = {
			partSpec("DivineRobe", "Cylinder", Vector3.new(1.68, 1.48, 1.48), CFrame.new(0, 1.18, 0) * CYL_UP, Color3.fromRGB(255, 209, 42), Enum.Material.SmoothPlastic),
			partSpec("Torso", "Block", Vector3.new(1.18, 1.18, 0.72), CFrame.new(0, 2.26, 0), Color3.fromRGB(255, 224, 92), Enum.Material.Metal),
			partSpec("Cape", "Block", Vector3.new(1.42, 1.82, 0.14), CFrame.new(0, 1.78, 0.48) * CFrame.Angles(math.rad(18), 0, 0), Color3.fromRGB(45, 245, 216), Enum.Material.Neon, 0.16, true),
			partSpec("LeftArm", "Block", Vector3.new(0.3, 0.96, 0.3), CFrame.new(-0.82, 2.22, -0.12) * CFrame.Angles(math.rad(-22), 0, math.rad(18)), Color3.fromRGB(255, 224, 92), Enum.Material.SmoothPlastic),
			partSpec("RightArm", "Block", Vector3.new(0.3, 0.96, 0.3), CFrame.new(0.82, 2.22, -0.12) * CFrame.Angles(math.rad(-22), 0, math.rad(-18)), Color3.fromRGB(255, 224, 92), Enum.Material.SmoothPlastic),
			partSpec("Head", "Ball", Vector3.new(0.82, 0.84, 0.82), CFrame.new(0, 3.2, 0), Color3.fromRGB(248, 252, 255), Enum.Material.Neon, nil, true),
			partSpec("Eyes", "Block", Vector3.new(0.54, 0.15, 0.16), CFrame.new(0, 3.24, -0.38), Color3.fromRGB(45, 245, 216), Enum.Material.Neon, nil, true),
			partSpec("HeadCrown", "Cylinder", Vector3.new(0.28, 0.96, 0.96), CFrame.new(0, 3.56, 0) * CYL_UP, Color3.fromRGB(255, 236, 128), Enum.Material.Neon, nil, true),
			partSpec("OuterHalo", "Cylinder", Vector3.new(0.16, 2.65, 2.65), CFrame.new(0, 2.86, 0.48) * CFrame.Angles(0, math.rad(90), 0), Color3.fromRGB(45, 245, 216), Enum.Material.Neon, nil, true),
			partSpec("InnerHalo", "Cylinder", Vector3.new(0.14, 1.85, 1.85), CFrame.new(0, 2.86, 0.44) * CFrame.Angles(0, math.rad(90), 0), Color3.fromRGB(255, 236, 128), Enum.Material.Neon, nil, true),
			partSpec("AuraCore", "Ball", Vector3.new(0.64, 0.64, 0.64), CFrame.new(0, 2.26, -0.68), Color3.fromRGB(235, 255, 255), Enum.Material.Neon, nil, true),
			partSpec("SkyRing", "Cylinder", Vector3.new(0.16, 2.38, 2.38), CFrame.new(0, 0.56, 0) * CYL_UP, Color3.fromRGB(45, 245, 216), Enum.Material.Neon, 0.15, true),
		},
	},
} :: { [TrophyId]: TrophyDef }

GameConfig.TrophyOrder = {
	-- 1. Barangay Yard (8)
	"BambooSipa",
	"ClayBanga",
	"TsinelasTrophy",
	"ToyTrumpo",
	"LataTinCan",
	"KawayanStilts",
	"WovenBanig",
	"BambooAlkansiya",
	-- 2. Palengke (8)
	"SorbetesCone",
	"KwekKwekSkewer",
	"SumanWrap",
	"TahoCup",
	"PandesalBasket",
	"WovenBilao",
	"HaloHaloGoblet",
	"MangoCrate",
	-- 3. Fiesta Plaza (8)
	"SungkaBoard",
	"MiniJeepney",
	"TricycleSidecar",
	"BarongBust",
	"BanderitasArch",
	"LechonPlatter",
	"GlowingParol",
	"GoldenSalakot",
	-- 4. Rice Terraces (8)
	"IfugaoBale",
	"PalaySheaf",
	"BululGuardian",
	"CordilleraGong",
	"TamarawHorn",
	"WovenTapis",
	"PineMistLantern",
	"BanaueTerraces",
	-- 5. Mayon Ridge (8)
	"CagsawaBelfry",
	"SiliEmberPot",
	"AbacaLoom",
	"MagmaBanga",
	"MayonCrest",
	"ObsidianCarabao",
	"LavaParol",
	"DaragangCrown",
	-- 6. Chocolate Hills (8)
	"BoholTarsier",
	"LobocGuitar",
	"CalamayShell",
	"ChocolateHills",
	"HigantesMask",
	"AtiAtihanHeaddress",
	"MorionesHelm",
	"SilverCarabao",
	-- 7. Enchanted Forest (8)
	"BaleteShrine",
	"FireflyBanga",
	"DiwataMirror",
	"RizalMonument",
	"KapreLantern",
	"TikbalangMane",
	"MakilingHarp",
	"IbongAdarna",
	-- 8. Pearl Sea (8)
	"VintaSailboat",
	"KulintangGongs",
	"SouthSeaPearl",
	"JeepneyCrown",
	"CoralPagoda",
	"CapizChandelier",
	"SirenaTrident",
	"AmanSinayaOrb",
	-- 9. Mythic Diwata (8)
	"SantoNinoStandard",
	"BernabeGauntlet",
	"SampaguitaScepter",
	"KampilanBlade",
	"BathalaSunDisc",
	"MythicSarimanok",
	"HananPhoenix",
	"AnitunStormIdol",
	-- 10. Bathala Sky (8)
	"StarlightParol",
	"CloudCarabao",
	"TalaCrown",
	"MayariMoonCrest",
	"ApolakiChariot",
	"CelestialBakunawa",
	"BituinOrrery",
	"BathalaThrone",
} :: { TrophyId }

GameConfig.TrophySets = {
	StreetGames = {
		id = "StreetGames",
		name = "Street Games Set",
		bonusMultiplier = 0.05,
		trophyIds = { "BambooSipa", "ClayBanga", "TsinelasTrophy" },
	},
	FiestaIcons = {
		id = "FiestaIcons",
		name = "Fiesta Icons Set",
		bonusMultiplier = 0.10,
		trophyIds = { "MiniJeepney", "GoldenSalakot", "GlowingParol" },
	},
	AlamatLegends = {
		id = "AlamatLegends",
		name = "Alamat Legends Set",
		bonusMultiplier = 0.15,
		trophyIds = { "SilverCarabao", "MythicSarimanok", "CelestialBakunawa" },
	},
} :: { [TrophySetId]: TrophySetDef }

GameConfig.TrophySetOrder = {
	"StreetGames",
	"FiestaIcons",
	"AlamatLegends",
} :: { TrophySetId }

function GameConfig.getGachaCrate(crateId: string): GachaCrateDef?
	return (GameConfig.GachaCrates :: { [string]: GachaCrateDef })[crateId]
end

function GameConfig.getTrophy(trophyId: string): TrophyDef?
	return (GameConfig.Trophies :: { [string]: TrophyDef })[trophyId]
end

local LEGACY_GIANT_VARIANT: TrophyVariantDef = {
	id = "Crystal",
	label = "GIANT",
	multiplier = 2.0,
	scale = 1.48,
	weight = 0,
	color = Color3.fromRGB(244, 63, 94),
}

function GameConfig.getTrophyVariant(variantId: string): TrophyVariantDef
	if variantId == "Giant" then
		return LEGACY_GIANT_VARIANT
	end
	local found = (GameConfig.TrophyVariants :: { [string]: TrophyVariantDef })[variantId]
	return found or GameConfig.TrophyVariants.Normal
end

function GameConfig.computeTrophyRate(trophyId: string, variantId: string, level: number): number
	local trophy = GameConfig.getTrophy(trophyId)
	if not trophy then
		return 0
	end
	local variant = GameConfig.getTrophyVariant(variantId)
	local levelMult = 1 + math.max(level - 1, 0) * 0.15
	return math.floor(trophy.basePhpPerMin * variant.multiplier * levelMult + 0.5)
end

function GameConfig.computeSetBonus(ownedTrophies: { [string]: unknown }): number
	local totalBonus = 0
	for _, setId in ipairs(GameConfig.TrophySetOrder) do
		local setDef = GameConfig.TrophySets[setId]
		local complete = true
		for _, tid in ipairs(setDef.trophyIds) do
			if ownedTrophies[tid] == nil then
				complete = false
				break
			end
		end
		if complete then
			totalBonus += setDef.bonusMultiplier
		end
	end
	return math.min(totalBonus, 0.30)
end

local VARIANT_TINTS = {
	SilverBody = Color3.fromRGB(214, 224, 238),
	SilverNeon = Color3.fromRGB(238, 246, 255),
	GoldenBody = Color3.fromRGB(255, 209, 42),
	GoldenNeon = Color3.fromRGB(255, 232, 118),
	CrystalBody = Color3.fromRGB(118, 222, 255),
	CrystalNeon = Color3.fromRGB(186, 248, 255),
	BathalaBody = Color3.fromRGB(45, 245, 216),
	BathalaNeon = Color3.fromRGB(255, 232, 108),
}

local ARTICULATED_PART_ROLES: { [string]: string } = {
	LeftWing = "LeftWing",
	RightWing = "RightWing",
	TailSegment1 = "TailSegment1",
	TailSegment2 = "TailSegment2",
	TailSegment3 = "TailSegment3",
	LeftArm = "LeftArm",
	RightArm = "RightArm",
	Cape = "Cape",
	AuraCore = "AuraCore",
	HeadCrown = "HeadCrown",
}

local function applyVariantStyle(
	part: BasePart,
	variantId: string?,
	baseColor: Color3,
	baseMaterial: Enum.Material,
	isNeon: boolean,
	baseTransparency: number?
)
	if variantId == "Silver" then
		if isNeon then
			part.Material = Enum.Material.Neon
			part.Color = baseColor:Lerp(VARIANT_TINTS.SilverNeon, 0.65)
		else
			part.Material = Enum.Material.Foil
			part.Reflectance = 0.35
			part.Color = baseColor:Lerp(VARIANT_TINTS.SilverBody, 0.72)
		end
	elseif variantId == "Golden" then
		if isNeon then
			part.Material = Enum.Material.Neon
			part.Color = baseColor:Lerp(VARIANT_TINTS.GoldenNeon, 0.65)
		else
			part.Material = Enum.Material.Foil
			part.Reflectance = 0.28
			part.Color = baseColor:Lerp(VARIANT_TINTS.GoldenBody, 0.74)
		end
	elseif variantId == "Crystal" then
		if isNeon then
			part.Material = Enum.Material.Neon
			part.Color = baseColor:Lerp(VARIANT_TINTS.CrystalNeon, 0.72)
		else
			part.Material = Enum.Material.Glass
			part.Reflectance = 0.45
			part.Color = baseColor:Lerp(VARIANT_TINTS.CrystalBody, 0.7)
			part.Transparency = math.max(baseTransparency or 0, 0.22)
		end
	elseif variantId == "Bathala" then
		if isNeon then
			part.Material = Enum.Material.Neon
			part.Color = baseColor:Lerp(VARIANT_TINTS.BathalaNeon, 0.74)
		elseif baseTransparency ~= nil and baseTransparency > 0 then
			part.Material = Enum.Material.Glass
			part.Reflectance = 0.5
			part.Color = baseColor:Lerp(VARIANT_TINTS.BathalaBody, 0.68)
			part.Transparency = math.max(baseTransparency, 0.18)
		else
			part.Material = Enum.Material.Foil
			part.Reflectance = 0.48
			part.Color = baseColor:Lerp(VARIANT_TINTS.BathalaBody, 0.66)
		end
	else
		part.Material = if isNeon then Enum.Material.Neon else baseMaterial
		part.Color = baseColor
	end

	if variantId ~= "Crystal" and variantId ~= "Bathala" and baseTransparency ~= nil then
		part.Transparency = baseTransparency
	elseif variantId == "Bathala" and baseTransparency ~= nil and isNeon then
		part.Transparency = baseTransparency
	end
end

function GameConfig.buildTrophyModel(trophyId: string, variantId: string?, scale: number?): Model
	local variantDef = GameConfig.getTrophyVariant(variantId or "Normal")
	local totalScale = variantDef.scale * (scale or 1)

	-- (a) Prefer custom artist asset in ReplicatedStorage.Assets.Trophies[trophyId] if present
	local assetsFolder = ReplicatedStorage:FindFirstChild("Assets")
	local trophiesFolder = if assetsFolder then assetsFolder:FindFirstChild("Trophies") else nil
	local customAsset = if trophiesFolder then trophiesFolder:FindFirstChild(trophyId) else nil
	if customAsset then
		local model: Model? = nil
		if customAsset:IsA("Model") then
			model = customAsset:Clone()
		elseif customAsset:IsA("BasePart") then
			local wrapper = Instance.new("Model")
			local clonedPart = customAsset:Clone()
			clonedPart.Parent = wrapper
			wrapper.PrimaryPart = clonedPart
			model = wrapper
		end

		if model then
			model.Name = trophyId

			if not model.PrimaryPart then
				local firstPart = model:FindFirstChildWhichIsA("BasePart", true)
				if firstPart then
					model.PrimaryPart = firstPart
				else
					local fallbackRoot = Instance.new("Part")
					fallbackRoot.Name = "Root"
					fallbackRoot.Size = Vector3.new(0.2, 0.2, 0.2)
					fallbackRoot.CFrame = CFrame.new(0, 0, 0)
					fallbackRoot.Transparency = 1
					fallbackRoot.Anchored = true
					fallbackRoot.CanCollide = false
					fallbackRoot.CanTouch = false
					fallbackRoot.CanQuery = false
					fallbackRoot.Parent = model
					model.PrimaryPart = fallbackRoot
				end
			end

			if math.abs(totalScale - 1) > 0.001 then
				model:ScaleTo(totalScale)
			end

			for _, desc in ipairs(model:GetDescendants()) do
				if desc:IsA("BasePart") then
					desc.Anchored = true
					desc.CanCollide = false
					desc.CanTouch = false
					desc.CanQuery = false
					if desc ~= model.PrimaryPart and variantId and variantId ~= "Normal" and variantId ~= "Giant" then
						applyVariantStyle(
							desc,
							variantId,
							desc.Color,
							desc.Material,
							desc.Material == Enum.Material.Neon,
							desc.Transparency
						)
					end
				end
			end

			return model
		end
	end

	-- (b) Procedural multi-part fallback built from TrophyDef.modelParts
	local model = Instance.new("Model")
	model.Name = trophyId

	local root = Instance.new("Part")
	root.Name = "Root"
	root.Size = Vector3.new(0.2, 0.2, 0.2)
	root.CFrame = CFrame.new(0, 0, 0)
	root.Transparency = 1
	root.Anchored = true
	root.CanCollide = false
	root.CanTouch = false
	root.CanQuery = false
	root.Parent = model
	model.PrimaryPart = root

	local trophyDef = GameConfig.getTrophy(trophyId)
	if not trophyDef then
		return model
	end

	for _, spec in ipairs(trophyDef.modelParts) do
		local part: BasePart
		if spec.shape == "Wedge" then
			part = Instance.new("WedgePart")
		else
			local stdPart = Instance.new("Part")
			if spec.shape == "Ball" then
				stdPart.Shape = Enum.PartType.Ball
			elseif spec.shape == "Cylinder" then
				stdPart.Shape = Enum.PartType.Cylinder
			else
				stdPart.Shape = Enum.PartType.Block
			end
			stdPart.TopSurface = Enum.SurfaceType.Smooth
			stdPart.BottomSurface = Enum.SurfaceType.Smooth
			part = stdPart
		end

		part.Name = spec.name
		part.Size = spec.size * totalScale
		local scaledPos = spec.offset.Position * totalScale
		local rotOnly = spec.offset - spec.offset.Position
		local localCF = CFrame.new(scaledPos) * rotOnly
		part.CFrame = localCF
		part:SetAttribute("BaseOffset", localCF)
		local role = ARTICULATED_PART_ROLES[spec.name]
		if role then
			part:SetAttribute("ArticulationRole", role)
		end
		part.Anchored = true
		part.CanCollide = false
		part.CanTouch = false
		part.CanQuery = false

		applyVariantStyle(part, variantId, spec.color, spec.material, spec.neon == true, spec.transparency)

		part.Parent = model
	end

	return model
end

GameConfig.buildFolkloreModel = GameConfig.buildTrophyModel

local function buildProceduralModelFromSpecs(
	modelName: string,
	specs: { TrophyPartSpec },
	scale: number?
): Model
	local totalScale = scale or 1
	local model = Instance.new("Model")
	model.Name = modelName

	local root = Instance.new("Part")
	root.Name = "Root"
	root.Size = Vector3.new(0.2, 0.2, 0.2)
	root.CFrame = CFrame.new(0, 0, 0)
	root.Transparency = 1
	root.Anchored = true
	root.CanCollide = false
	root.CanTouch = false
	root.CanQuery = false
	root.Parent = model
	model.PrimaryPart = root

	for _, spec in ipairs(specs) do
		local part: BasePart
		if spec.shape == "Wedge" then
			part = Instance.new("WedgePart")
		else
			local stdPart = Instance.new("Part")
			if spec.shape == "Ball" then
				stdPart.Shape = Enum.PartType.Ball
			elseif spec.shape == "Cylinder" then
				stdPart.Shape = Enum.PartType.Cylinder
			else
				stdPart.Shape = Enum.PartType.Block
			end
			stdPart.TopSurface = Enum.SurfaceType.Smooth
			stdPart.BottomSurface = Enum.SurfaceType.Smooth
			part = stdPart
		end

		part.Name = spec.name
		part.Size = spec.size * totalScale
		local scaledPos = spec.offset.Position * totalScale
		local rotOnly = spec.offset - spec.offset.Position
		part.CFrame = CFrame.new(scaledPos) * rotOnly
		part.Anchored = true
		part.CanCollide = false
		part.CanTouch = false
		part.CanQuery = false
		part.Material = if spec.neon then Enum.Material.Neon else spec.material
		part.Color = spec.color
		if spec.transparency ~= nil then
			part.Transparency = spec.transparency
		end
		part.Parent = model
	end

	return model
end

-- 5 Unique 3D Palayok Crate Sculptures
local PALAYOK_CRATE_SPECS: { [string]: { TrophyPartSpec } } = {
	CommonPalayok = {
		partSpec("StandRing", "Cylinder", Vector3.new(0.26, 1.32, 1.32), CFrame.new(0, 0.13, 0) * CYL_UP, Color3.fromRGB(132, 74, 38), Enum.Material.Wood),
		partSpec("ClayBelly", "Ball", Vector3.new(2.2, 2.0, 2.2), CFrame.new(0, 1.18, 0), Color3.fromRGB(194, 96, 46), Enum.Material.Sandstone),
		partSpec("RopeBand", "Cylinder", Vector3.new(0.24, 2.24, 2.24), CFrame.new(0, 1.32, 0) * CYL_UP, Color3.fromRGB(218, 186, 122), Enum.Material.Fabric),
		partSpec("ClayNeck", "Cylinder", Vector3.new(0.55, 1.15, 1.15), CFrame.new(0, 2.18, 0) * CYL_UP, Color3.fromRGB(182, 86, 40), Enum.Material.Sandstone),
		partSpec("ClayLip", "Cylinder", Vector3.new(0.22, 1.48, 1.48), CFrame.new(0, 2.48, 0) * CYL_UP, Color3.fromRGB(206, 108, 54), Enum.Material.Sandstone),
		partSpec("RopeCollar", "Cylinder", Vector3.new(0.18, 1.28, 1.28), CFrame.new(0, 2.12, 0) * CYL_UP, Color3.fromRGB(224, 194, 132), Enum.Material.Fabric),
	},
	GoldenPalayok = {
		partSpec("GildedBase", "Cylinder", Vector3.new(0.32, 1.55, 1.55), CFrame.new(0, 0.16, 0) * CYL_UP, Color3.fromRGB(196, 142, 24), Enum.Material.Metal),
		partSpec("GoldBelly", "Ball", Vector3.new(2.28, 2.08, 2.28), CFrame.new(0, 1.24, 0), Color3.fromRGB(255, 209, 42), Enum.Material.Metal),
		partSpec("FiligreeBand", "Cylinder", Vector3.new(0.26, 2.34, 2.34), CFrame.new(0, 1.36, 0) * CYL_UP, Color3.fromRGB(255, 232, 112), Enum.Material.Neon, nil, true),
		partSpec("HandleLeft", "Block", Vector3.new(0.28, 0.72, 0.28), CFrame.new(-1.18, 1.45, 0) * CFrame.Angles(0, 0, math.rad(14)), Color3.fromRGB(238, 184, 34), Enum.Material.Metal),
		partSpec("HandleRight", "Block", Vector3.new(0.28, 0.72, 0.28), CFrame.new(1.18, 1.45, 0) * CFrame.Angles(0, 0, math.rad(-14)), Color3.fromRGB(238, 184, 34), Enum.Material.Metal),
		partSpec("GoldNeck", "Cylinder", Vector3.new(0.52, 1.22, 1.22), CFrame.new(0, 2.28, 0) * CYL_UP, Color3.fromRGB(245, 194, 36), Enum.Material.Metal),
		partSpec("LidFinial", "Ball", Vector3.new(0.52, 0.52, 0.52), CFrame.new(0, 2.74, 0), Color3.fromRGB(255, 242, 148), Enum.Material.Neon, nil, true),
	},
	RoyalPalayok = {
		partSpec("MarblePlinth", "Cylinder", Vector3.new(0.36, 1.75, 1.75), CFrame.new(0, 0.18, 0) * CYL_UP, Color3.fromRGB(64, 34, 108), Enum.Material.Marble),
		partSpec("RoyalBelly", "Ball", Vector3.new(2.3, 2.12, 2.3), CFrame.new(0, 1.28, 0), Color3.fromRGB(132, 58, 214), Enum.Material.SmoothPlastic),
		partSpec("GoldBelt", "Cylinder", Vector3.new(0.28, 2.36, 2.36), CFrame.new(0, 1.38, 0) * CYL_UP, Color3.fromRGB(255, 209, 42), Enum.Material.Metal),
		partSpec("RoyalNeck", "Cylinder", Vector3.new(0.48, 1.32, 1.32), CFrame.new(0, 2.28, 0) * CYL_UP, Color3.fromRGB(168, 85, 247), Enum.Material.Metal),
		partSpec("CrownPointC", "Wedge", Vector3.new(0.32, 0.78, 0.34), CFrame.new(0, 2.78, -0.52), Color3.fromRGB(255, 209, 42), Enum.Material.Metal),
		partSpec("CrownPointL", "Wedge", Vector3.new(0.28, 0.65, 0.3), CFrame.new(-0.56, 2.72, 0) * CFrame.Angles(0, 0, math.rad(16)), Color3.fromRGB(255, 209, 42), Enum.Material.Metal),
		partSpec("CrownPointR", "Wedge", Vector3.new(0.28, 0.65, 0.3), CFrame.new(0.56, 2.72, 0) * CFrame.Angles(0, 0, math.rad(-16)), Color3.fromRGB(255, 209, 42), Enum.Material.Metal),
		partSpec("AmethystGem", "Ball", Vector3.new(0.52, 0.52, 0.52), CFrame.new(0, 1.38, -1.16), Color3.fromRGB(214, 134, 255), Enum.Material.Neon, nil, true),
	},
	MythicPalayok = {
		partSpec("ObsidianBase", "Cylinder", Vector3.new(0.38, 1.85, 1.85), CFrame.new(0, 0.19, 0) * CYL_UP, Color3.fromRGB(36, 24, 34), Enum.Material.Marble),
		partSpec("CrimsonBelly", "Ball", Vector3.new(2.35, 2.15, 2.35), CFrame.new(0, 1.32, 0), Color3.fromRGB(218, 38, 72), Enum.Material.SmoothPlastic),
		partSpec("GoldFiligree", "Cylinder", Vector3.new(0.26, 2.42, 2.42), CFrame.new(0, 1.36, 0) * CYL_UP, Color3.fromRGB(255, 209, 42), Enum.Material.Metal),
		partSpec("FlameFinL", "Wedge", Vector3.new(0.24, 1.45, 0.62), CFrame.new(-1.32, 1.78, 0) * CFrame.Angles(0, 0, math.rad(28)), Color3.fromRGB(255, 118, 38), Enum.Material.Neon, nil, true),
		partSpec("FlameFinR", "Wedge", Vector3.new(0.24, 1.45, 0.62), CFrame.new(1.32, 1.78, 0) * CFrame.Angles(0, 0, math.rad(-28)), Color3.fromRGB(255, 118, 38), Enum.Material.Neon, nil, true),
		partSpec("MysticRim", "Cylinder", Vector3.new(0.34, 1.52, 1.52), CFrame.new(0, 2.42, 0) * CYL_UP, Color3.fromRGB(255, 209, 42), Enum.Material.Metal),
		partSpec("EmberCore", "Ball", Vector3.new(0.76, 0.76, 0.76), CFrame.new(0, 2.82, 0), Color3.fromRGB(255, 148, 52), Enum.Material.Neon, nil, true),
	},
	CelestialPalayok = {
		partSpec("StarBase", "Cylinder", Vector3.new(0.32, 1.95, 1.95), CFrame.new(0, 0.16, 0) * CYL_UP, Color3.fromRGB(20, 30, 62), Enum.Material.Marble),
		partSpec("CosmicBelly", "Ball", Vector3.new(2.25, 2.05, 2.25), CFrame.new(0, 1.58, 0), Color3.fromRGB(32, 224, 218), Enum.Material.Glass, 0.12),
		partSpec("InnerStarCore", "Ball", Vector3.new(1.25, 1.25, 1.25), CFrame.new(0, 1.58, 0), Color3.fromRGB(235, 255, 255), Enum.Material.Neon, nil, true),
		partSpec("OrbitRing1", "Cylinder", Vector3.new(0.14, 3.05, 3.05), CFrame.new(0, 1.58, 0) * CFrame.Angles(math.rad(68), 0, math.rad(24)), Color3.fromRGB(45, 245, 216), Enum.Material.Neon, nil, true),
		partSpec("OrbitRing2", "Cylinder", Vector3.new(0.14, 2.95, 2.95), CFrame.new(0, 1.58, 0) * CFrame.Angles(math.rad(-68), 0, math.rad(-24)), Color3.fromRGB(168, 128, 255), Enum.Material.Neon, nil, true),
		partSpec("CelestialRim", "Cylinder", Vector3.new(0.28, 1.48, 1.48), CFrame.new(0, 2.68, 0) * CYL_UP, Color3.fromRGB(224, 248, 255), Enum.Material.Metal),
		partSpec("LunarCrown", "Ball", Vector3.new(0.62, 0.62, 0.62), CFrame.new(0, 3.16, 0), Color3.fromRGB(255, 250, 188), Enum.Material.Neon, nil, true),
	},
}

function GameConfig.buildPalayokCrateModel(crateId: string, scale: number?): Model
	local specs = PALAYOK_CRATE_SPECS[crateId] or PALAYOK_CRATE_SPECS.CommonPalayok
	return buildProceduralModelFromSpecs(crateId, specs, scale)
end

-- 5 Unique 3D Game Icon Models for Progression Selector
local GAME_ICON_SPECS: { [string]: { TrophyPartSpec } } = {
	TumbangPreso = {
		partSpec("ChalkBase", "Cylinder", Vector3.new(0.18, 2.35, 2.35), CFrame.new(0, 0.09, 0) * CYL_UP, Color3.fromRGB(235, 235, 240), Enum.Material.Concrete),
		partSpec("TinCan", "Cylinder", Vector3.new(1.55, 0.92, 0.92), CFrame.new(0.38, 0.95, 0) * CYL_UP, Color3.fromRGB(218, 224, 232), Enum.Material.Metal),
		partSpec("CanLabel", "Cylinder", Vector3.new(0.75, 0.96, 0.96), CFrame.new(0.38, 0.95, 0) * CYL_UP, Color3.fromRGB(239, 68, 68), Enum.Material.SmoothPlastic),
		partSpec("SlipperSole", "Block", Vector3.new(0.72, 0.22, 1.55), CFrame.new(-0.68, 1.25, -0.15) * CFrame.Angles(math.rad(-25), math.rad(28), math.rad(-18)), Color3.fromRGB(56, 189, 248), Enum.Material.SmoothPlastic),
		partSpec("SlipperStrap", "Block", Vector3.new(0.62, 0.2, 0.72), CFrame.new(-0.68, 1.42, -0.25) * CFrame.Angles(math.rad(-25), math.rad(28), math.rad(-18)), Color3.fromRGB(255, 209, 42), Enum.Material.SmoothPlastic),
	},
	HampasPalayok = {
		partSpec("ArchPostL", "Cylinder", Vector3.new(2.45, 0.22, 0.22), CFrame.new(-1.05, 1.22, 0) * CYL_UP, Color3.fromRGB(163, 190, 76), Enum.Material.Wood),
		partSpec("ArchPostR", "Cylinder", Vector3.new(2.45, 0.22, 0.22), CFrame.new(1.05, 1.22, 0) * CYL_UP, Color3.fromRGB(163, 190, 76), Enum.Material.Wood),
		partSpec("ArchTop", "Cylinder", Vector3.new(2.45, 0.22, 0.22), CFrame.new(0, 2.45, 0), Color3.fromRGB(180, 122, 64), Enum.Material.Wood),
		partSpec("Rope", "Cylinder", Vector3.new(0.75, 0.1, 0.1), CFrame.new(0, 2.02, 0) * CYL_UP, Color3.fromRGB(224, 196, 132), Enum.Material.Fabric),
		partSpec("ClayPot", "Ball", Vector3.new(1.18, 1.08, 1.18), CFrame.new(0, 1.28, 0), Color3.fromRGB(194, 96, 46), Enum.Material.Sandstone),
		partSpec("BatStick", "Cylinder", Vector3.new(1.85, 0.18, 0.18), CFrame.new(-0.48, 0.88, -0.65) * CFrame.Angles(0, math.rad(28), math.rad(-32)), Color3.fromRGB(255, 209, 42), Enum.Material.Wood),
	},
	LuksongTinik = {
		partSpec("MatBase", "Block", Vector3.new(2.45, 0.18, 1.55), CFrame.new(0, 0.09, 0), Color3.fromRGB(34, 197, 94), Enum.Material.SmoothPlastic),
		partSpec("HurdlePostL", "Cylinder", Vector3.new(1.95, 0.22, 0.22), CFrame.new(-0.98, 1.05, 0) * CYL_UP, Color3.fromRGB(163, 190, 76), Enum.Material.Wood),
		partSpec("HurdlePostR", "Cylinder", Vector3.new(1.95, 0.22, 0.22), CFrame.new(0.98, 1.05, 0) * CYL_UP, Color3.fromRGB(163, 190, 76), Enum.Material.Wood),
		partSpec("HurdleBar", "Cylinder", Vector3.new(2.18, 0.22, 0.22), CFrame.new(0, 1.48, 0), Color3.fromRGB(255, 209, 42), Enum.Material.Neon, nil, true),
		partSpec("JumpArcStar", "Ball", Vector3.new(0.58, 0.58, 0.58), CFrame.new(0, 2.28, 0), Color3.fromRGB(72, 248, 148), Enum.Material.Neon, nil, true),
	},
	PaloSebo = {
		partSpec("SafetyMat", "Cylinder", Vector3.new(0.24, 2.15, 2.15), CFrame.new(0, 0.12, 0) * CYL_UP, Color3.fromRGB(239, 68, 68), Enum.Material.SmoothPlastic),
		partSpec("BambooPole", "Cylinder", Vector3.new(2.75, 0.36, 0.36), CFrame.new(0, 1.48, 0) * CYL_UP, Color3.fromRGB(168, 198, 82), Enum.Material.Wood),
		partSpec("PoleRing1", "Cylinder", Vector3.new(0.14, 0.42, 0.42), CFrame.new(0, 1.0, 0) * CYL_UP, Color3.fromRGB(134, 158, 56), Enum.Material.Wood),
		partSpec("PoleRing2", "Cylinder", Vector3.new(0.14, 0.42, 0.42), CFrame.new(0, 1.95, 0) * CYL_UP, Color3.fromRGB(134, 158, 56), Enum.Material.Wood),
		partSpec("SummitFlag", "Block", Vector3.new(1.05, 0.58, 0.12), CFrame.new(0.58, 2.52, 0), Color3.fromRGB(239, 68, 68), Enum.Material.Neon, nil, true),
		partSpec("PrizeBag", "Ball", Vector3.new(0.52, 0.58, 0.52), CFrame.new(-0.34, 2.48, 0), Color3.fromRGB(255, 209, 42), Enum.Material.Metal),
	},
	OpenRange = {
		partSpec("StandFoot", "Block", Vector3.new(1.65, 0.24, 1.15), CFrame.new(0, 0.12, 0), Color3.fromRGB(142, 92, 48), Enum.Material.Wood),
		partSpec("TargetOuter", "Cylinder", Vector3.new(0.22, 2.05, 2.05), CFrame.new(0, 1.42, 0.18) * CFrame.Angles(0, math.rad(90), 0), Color3.fromRGB(239, 68, 68), Enum.Material.SmoothPlastic),
		partSpec("TargetMid", "Cylinder", Vector3.new(0.26, 1.38, 1.38), CFrame.new(0, 1.42, 0.14) * CFrame.Angles(0, math.rad(90), 0), Color3.fromRGB(248, 250, 252), Enum.Material.SmoothPlastic),
		partSpec("TargetBullseye", "Cylinder", Vector3.new(0.3, 0.68, 0.68), CFrame.new(0, 1.42, 0.1) * CFrame.Angles(0, math.rad(90), 0), Color3.fromRGB(255, 209, 42), Enum.Material.Neon, nil, true),
		partSpec("LaunchArc", "Block", Vector3.new(0.22, 0.22, 1.65), CFrame.new(0, 1.65, -0.58) * CFrame.Angles(math.rad(18), 0, 0), Color3.fromRGB(45, 245, 216), Enum.Material.Neon, nil, true),
	},
}

function GameConfig.buildGameIconModel(gameId: string, scale: number?): Model
	local specs = GAME_ICON_SPECS[gameId] or GAME_ICON_SPECS.TumbangPreso
	return buildProceduralModelFromSpecs(gameId, specs, scale)
end

-- ============================================================================
-- MILESTONE 6: PERSONAL RESIDENTIAL BAHAY LOTS & 4-STAGE HOUSE CONSTRUCTION
-- ============================================================================
GameConfig.LotStorageMaxMinutes = 15

GameConfig.BahayStages = {
	{
		stage = 1,
		name = "Bahay Kubo",
		cost = 0,
		pedestalSlots = 2,
		basePhpPerMin = 4,
		incomeMult = 1.0,
		bonusRange = 0,
		trainMult = 1.0,
		luckBonus = 0,
		perkLabel = "2 Yard Slots · Starter Home",
		summary = "Bamboo walls, nipa roof, wooden steps, 2 Folklore yard slots",
		accentColor = Color3.fromRGB(163, 190, 76),
	},
	{
		stage = 2,
		name = "Tisa Ancestral Cottage",
		cost = 400,
		pedestalSlots = 4,
		basePhpPerMin = 10,
		incomeMult = 1.15,
		bonusRange = 0,
		trainMult = 1.15,
		luckBonus = 0,
		perkLabel = "4 Yard Slots · +15% AFK Php/s & Train",
		summary = "Stone plinth, cream/teal clapboard walls, capiz windows, wooden balkonahe, terracotta roof, 4 Folklore yard slots",
		accentColor = Color3.fromRGB(56, 189, 248),
	},
	{
		stage = 3,
		name = "2-Story Bahay na Bato",
		cost = 1200,
		pedestalSlots = 6,
		basePhpPerMin = 20,
		incomeMult = 1.35,
		bonusRange = 15,
		trainMult = 1.25,
		luckBonus = 0,
		perkLabel = "6 Yard Slots · +35% Php/s & +15m Range",
		summary = "Stone lower level, timber upper floor, capiz windows, balcony, 6 Folklore yard slots",
		accentColor = Color3.fromRGB(255, 209, 42),
	},
	{
		stage = 4,
		name = "Grand Filipino Villa",
		cost = 3000,
		pedestalSlots = 8,
		basePhpPerMin = 35,
		incomeMult = 1.65,
		bonusRange = 30,
		trainMult = 1.40,
		luckBonus = 0.10,
		perkLabel = "8 Yard Slots · +65% Php/s & +10% Luck",
		summary = "Multi-wing villa, arched colonnade, wrap-around azotea, terracotta ridges, courtyard fountain, 8 Folklore yard slots",
		accentColor = Color3.fromRGB(239, 68, 68),
	},
} :: { BahayStageDef }

local DEFAULT_LOT_SIZE = Vector3.new(76, 0.4, 84)
local BOULEVARD_COURTVIEW_TARGET = Vector3.new(0, 5.2, 50)

local function buildResidentialLot(
	id: number,
	label: string,
	originPos: Vector3,
	lookAtPos: Vector3
): ResidentialLotDef
	local lotCF = CFrame.lookAt(originPos, lookAtPos)
	local frontPathPos = (lotCF * CFrame.new(0, 3.2, -37)).Position
	local spawnCFrame = CFrame.lookAt(frontPathPos, Vector3.new(BOULEVARD_COURTVIEW_TARGET.X, 5.2, BOULEVARD_COURTVIEW_TARGET.Z))
	local homeReturnCFrame = CFrame.lookAt(frontPathPos, Vector3.new(originPos.X, 5.2, originPos.Z))
	local trainerPos = (lotCF * CFrame.new(22, 2.3, -36)).Position
	local teleporterPos = (lotCF * CFrame.new(-10, 0.3, -50)).Position

	return {
		id = id,
		label = label,
		originPos = originPos,
		lookAtPos = lookAtPos,
		lotSize = DEFAULT_LOT_SIZE,
		spawnCFrame = spawnCFrame,
		homeReturnCFrame = homeReturnCFrame,
		trainerPos = trainerPos,
		teleporterPos = teleporterPos,
		arenaWarpCFrame = GameConfig.Environment.ArenaWarpCFrame,
	}
end

-- Linear Fiesta Boulevard residential plots (3 West facing East, 3 East facing West)
-- Local X = 76 studs along boulevard (Z), Local Z = 84 studs depth (X = +/-20..+/-104, 36-stud green gaps)
GameConfig.ResidentialLots = {
	buildResidentialLot(1, "LOT 01", Vector3.new(-62, 2, 122), Vector3.new(0, 2, 122)),
	buildResidentialLot(2, "LOT 02", Vector3.new(-62, 2, 234), Vector3.new(0, 2, 234)),
	buildResidentialLot(3, "LOT 03", Vector3.new(-62, 2, 346), Vector3.new(0, 2, 346)),
	buildResidentialLot(4, "LOT 04", Vector3.new(62, 2, 122), Vector3.new(0, 2, 122)),
	buildResidentialLot(5, "LOT 05", Vector3.new(62, 2, 234), Vector3.new(0, 2, 234)),
	buildResidentialLot(6, "LOT 06", Vector3.new(62, 2, 346), Vector3.new(0, 2, 346)),
} :: { ResidentialLotDef }

function GameConfig.getBahayStage(stage: number): BahayStageDef?
	return GameConfig.BahayStages[stage]
end

function GameConfig.getResidentialLot(lotId: number): ResidentialLotDef?
	return GameConfig.ResidentialLots[lotId]
end

function GameConfig.getShopItem(itemId: string): ShopItemDef?
	for _, item in ipairs(GameConfig.ShopItems) do
		if item.id == itemId then
			return item
		end
	end
	return nil
end

function GameConfig.getMinigame(id: string): MinigameDef?
	return (GameConfig.Minigames :: { [string]: MinigameDef })[id]
end

function GameConfig.getRarity(tier: string): RarityDef?
	return (GameConfig.Rarities :: { [string]: RarityDef })[tier]
end

function GameConfig.getUnlockedThrowLine(throwPower: number): ThrowLineDef
	local best = GameConfig.ThrowLines[1]
	for _, line in ipairs(GameConfig.ThrowLines) do
		if throwPower >= line.requiredPower then
			best = line
		end
	end
	return best
end

function GameConfig.getNextThrowLine(throwPower: number): ThrowLineDef?
	for _, line in ipairs(GameConfig.ThrowLines) do
		if throwPower < line.requiredPower then
			return line
		end
	end
	return nil
end

function GameConfig.rollBonusRarity(streak: number): RarityDef?
	-- Higher streaks unlock higher-tier fiesta bonus drops!
	local roll = math.random()
	local luckBoost = math.min(math.max(streak - 1, 0) * 0.06, 0.30)
	local score = roll + luckBoost

	if streak >= 4 and score >= 1.12 then
		return GameConfig.Rarities.Celestial
	elseif streak >= 3 and score >= 0.96 then
		return GameConfig.Rarities.Mythic
	elseif streak >= 2 and score >= 0.80 then
		return GameConfig.Rarities.Legendary
	elseif score >= 0.68 then
		return GameConfig.Rarities.Epic
	elseif score >= 0.52 then
		return GameConfig.Rarities.Rare
	end
	return nil
end

function GameConfig.getMaxRangeStuds(throwPower: number, bonusRange: number?): number
	local baseRange = math.clamp(35 + throwPower * 0.65, 35, 320)
	return math.clamp(baseRange + (bonusRange or 0), 35, 520)
end

function GameConfig.getRangeZone(distStuds: number): OpenRangeZoneDef
	local zones = GameConfig.OpenRange.Zones
	local clamped = math.max(distStuds, 0)
	for _, zone in ipairs(zones) do
		if clamped >= zone.minDist and clamped < zone.maxDist then
			return zone
		end
	end
	return zones[#zones]
end

-- ============================================================================
-- SEQUENTIAL GAME PROGRESSION, PER-GAME STAT TIERS & MAP WAYPOINTS
-- ============================================================================
GameConfig.GameProgressionOrder = {
	"TumbangPreso",
	"HampasPalayok",
	"LuksongTinik",
	"PaloSebo",
	"OpenRange",
} :: { ProgressionGameId }

GameConfig.GameProgression = {
	TumbangPreso = {
		id = "TumbangPreso",
		order = 1,
		title = "TUMBANG PRESO",
		subtitle = "Aim & throw your Tsinelas to knock down the can!",
		accentColor = Color3.fromRGB(56, 189, 248),
		unlockCost = 0,
		statName = "Throw Power",
		prevGameId = nil,
		prevMilestoneTarget = nil,
		prevMilestoneLabel = nil,
		warpCFrame = CFrame.lookAt(Vector3.new(102, 5.2, 0), Vector3.new(138, 5.2, 0)),
		tiers = {
			{ level = 1, label = "Rookie Arm", requiredStat = 0, mult = 1.0, reachMult = 1.00, reachLabel = "Base Throw Envelope" },
			{ level = 2, label = "Street Pitcher", requiredStat = 50, mult = 1.5, reachMult = 1.18, reachLabel = "+18% Hit Envelope" },
			{ level = 3, label = "Barangay Ace", requiredStat = 150, mult = 2.25, reachMult = 1.36, reachLabel = "+36% Hit Envelope" },
			{ level = 4, label = "Tsinelas Sniper", requiredStat = 350, mult = 3.5, reachMult = 1.55, reachLabel = "+55% Hit Envelope" },
			{ level = 5, label = "Fiesta Cannon", requiredStat = 700, mult = 5.0, reachMult = 1.80, reachLabel = "+80% Legend Envelope" },
		},
	},
	HampasPalayok = {
		id = "HampasPalayok",
		order = 2,
		title = "HAMPAS PALAYOK",
		subtitle = "Smash the swinging clay pot for big Php!",
		accentColor = Color3.fromRGB(255, 168, 38),
		unlockCost = 150,
		statName = "Swing Power",
		prevGameId = "TumbangPreso",
		prevMilestoneTarget = 3,
		prevMilestoneLabel = "3 Tumbang Preso Hits",
		warpCFrame = CFrame.lookAt(Vector3.new(58, 5.2, 32), Vector3.new(76, 5.2, 32)),
		tiers = {
			{ level = 1, label = "Rookie Swinger", requiredStat = 0, mult = 1.0, reachMult = 1.00, reachLabel = "Base Bat Reach" },
			{ level = 2, label = "Clay Crusher", requiredStat = 50, mult = 1.6, reachMult = 1.15, reachLabel = "+15% Bat Reach" },
			{ level = 3, label = "Fiesta Slugger", requiredStat = 150, mult = 2.5, reachMult = 1.32, reachLabel = "+32% Bat Reach" },
			{ level = 4, label = "Palayok Breaker", requiredStat = 350, mult = 4.0, reachMult = 1.50, reachLabel = "+50% Bat Reach" },
			{ level = 5, label = "Grand Smasher", requiredStat = 700, mult = 6.0, reachMult = 1.72, reachLabel = "+72% Grand Bat Reach" },
		},
	},
	LuksongTinik = {
		id = "LuksongTinik",
		order = 3,
		title = "LUKSONG TINIK",
		subtitle = "Time your jump to clear the rising fiesta bar!",
		accentColor = Color3.fromRGB(34, 197, 94),
		unlockCost = 650,
		statName = "Jump Power",
		prevGameId = "HampasPalayok",
		prevMilestoneTarget = 3,
		prevMilestoneLabel = "3 Palayok Smashes",
		warpCFrame = CFrame.lookAt(Vector3.new(44, 5.2, -68), Vector3.new(64, 5.2, -76)),
		tiers = {
			{ level = 1, label = "Hopper", requiredStat = 0, mult = 1.0, reachMult = 1.00, reachLabel = "Base Hurdle Arc" },
			{ level = 2, label = "Spring Step", requiredStat = 50, mult = 1.75, reachMult = 1.14, reachLabel = "+14% Hurdle Clearance" },
			{ level = 3, label = "Sky Vaulter", requiredStat = 150, mult = 2.8, reachMult = 1.28, reachLabel = "+28% Hurdle Clearance" },
			{ level = 4, label = "Cloud Leaper", requiredStat = 350, mult = 4.5, reachMult = 1.44, reachLabel = "+44% Hurdle Clearance" },
			{ level = 5, label = "Mythic Flyer", requiredStat = 700, mult = 7.0, reachMult = 1.65, reachLabel = "+65% Sky Hurdle Arc" },
		},
	},
	PaloSebo = {
		id = "PaloSebo",
		order = 4,
		title = "PALO SEBO",
		subtitle = "Climb the greased bamboo pole to the summit!",
		accentColor = Color3.fromRGB(239, 68, 68),
		unlockCost = 2500,
		statName = "Grip Power",
		prevGameId = "LuksongTinik",
		prevMilestoneTarget = 3,
		prevMilestoneLabel = "3 Luksong Tinik Clears",
		warpCFrame = CFrame.lookAt(Vector3.new(-46, 5.2, -64), Vector3.new(-58, 5.2, -76)),
		tiers = {
			{ level = 1, label = "Slippery Grip", requiredStat = 0, mult = 1.0, reachMult = 1.00, reachLabel = "32-Stud Pole Tier" },
			{ level = 2, label = "Bamboo Climber", requiredStat = 50, mult = 2.0, reachMult = 1.15, reachLabel = "36-Stud Pole Tier" },
			{ level = 3, label = "Iron Palms", requiredStat = 150, mult = 3.25, reachMult = 1.32, reachLabel = "40-Stud Pole Tier" },
			{ level = 4, label = "Summit Seeker", requiredStat = 350, mult = 5.5, reachMult = 1.50, reachLabel = "44-Stud Pole Tier" },
			{ level = 5, label = "Fiesta King", requiredStat = 700, mult = 8.5, reachMult = 1.75, reachLabel = "46-Stud Summit Tier" },
		},
	},
	OpenRange = {
		id = "OpenRange",
		order = 5,
		title = "OPEN FIESTA RANGE",
		subtitle = "Launch across the creek toward Celestial Peak!",
		accentColor = Color3.fromRGB(45, 245, 216),
		unlockCost = 10000,
		statName = "Range Mastery",
		prevGameId = "PaloSebo",
		prevMilestoneTarget = 2,
		prevMilestoneLabel = "2 Palo Sebo Summits",
		warpCFrame = CFrame.lookAt(Vector3.new(0, 5.2, -162), Vector3.new(0, 5.2, -260)),
		tiers = {
			{ level = 1, label = "Meadow Scout", requiredStat = 0, mult = 1.0, reachMult = 1.00, reachLabel = "Base Range Scope" },
			{ level = 2, label = "Street Launcher", requiredStat = 100, mult = 2.25, reachMult = 1.12, reachLabel = "+12% Range Reach" },
			{ level = 3, label = "Plaza Sniper", requiredStat = 250, mult = 4.0, reachMult = 1.25, reachLabel = "+25% Range Reach" },
			{ level = 4, label = "Mythic Striker", requiredStat = 500, mult = 7.0, reachMult = 1.40, reachLabel = "+40% Range Reach" },
			{ level = 5, label = "Celestial Legend", requiredStat = 1000, mult = 12.0, reachMult = 1.60, reachLabel = "+60% Celestial Reach" },
		},
	},
} :: { [ProgressionGameId]: GameProgressionDef }

GameConfig.MapWaypoints = {
	{
		id = "MyBahay",
		label = "MY BAHAY",
		subtitle = "Your personal lot & Folklore yard",
		accentColor = Color3.fromRGB(163, 190, 76),
		cframe = nil,
	},
	{
		id = "CoveredCourt",
		label = "COVERED COURT",
		subtitle = "Central Barangay Fiesta plaza",
		accentColor = Color3.fromRGB(37, 99, 235),
		cframe = GameConfig.Environment.ArenaWarpCFrame,
	},
	{
		id = "TumbangPreso",
		label = "TUMBANG PRESO",
		subtitle = "Game 1 · Throw & knock the can",
		accentColor = Color3.fromRGB(56, 189, 248),
		cframe = CFrame.lookAt(Vector3.new(102, 5.2, 0), Vector3.new(138, 5.2, 0)),
	},
	{
		id = "HampasPalayok",
		label = "HAMPAS PALAYOK",
		subtitle = "Game 2 · Smash the swinging pot",
		accentColor = Color3.fromRGB(255, 168, 38),
		cframe = CFrame.lookAt(Vector3.new(58, 5.2, 32), Vector3.new(76, 5.2, 32)),
	},
	{
		id = "LuksongTinik",
		label = "LUKSONG TINIK",
		subtitle = "Game 3 · Clear the rising hurdle",
		accentColor = Color3.fromRGB(34, 197, 94),
		cframe = CFrame.lookAt(Vector3.new(44, 5.2, -68), Vector3.new(64, 5.2, -76)),
	},
	{
		id = "PaloSebo",
		label = "PALO SEBO",
		subtitle = "Game 4 · Climb the bamboo pole",
		accentColor = Color3.fromRGB(239, 68, 68),
		cframe = CFrame.lookAt(Vector3.new(-46, 5.2, -64), Vector3.new(-58, 5.2, -76)),
	},
	{
		id = "OpenRange",
		label = "OPEN RANGE",
		subtitle = "Game 5 · Long-distance fiesta range",
		accentColor = Color3.fromRGB(45, 245, 216),
		cframe = CFrame.lookAt(Vector3.new(0, 5.2, -162), Vector3.new(0, 5.2, -260)),
	},
	{
		id = "GachaPalayok",
		label = "GACHA PALAYOK",
		subtitle = "Smash Palayok Crates for Folklore",
		accentColor = Color3.fromRGB(168, 85, 247),
		cframe = GameConfig.Plaza.GachaWarpCFrame,
	},
	{
		id = "SariSariStore",
		label = "SARI-SARI STORE",
		subtitle = "Fiesta gear, hats & power boosts",
		accentColor = Color3.fromRGB(255, 209, 42),
		cframe = CFrame.lookAt(Vector3.new(60, 5.2, -24), Vector3.new(74, 5.2, -30)),
	},
} :: { MapWaypointDef }

function GameConfig.getGameProgression(gameId: string): GameProgressionDef?
	return (GameConfig.GameProgression :: { [string]: GameProgressionDef })[gameId]
end

function GameConfig.getGameStatTier(gameId: string, statValue: number): (GameStatTierDef?, GameStatTierDef?)
	local prog = GameConfig.getGameProgression(gameId)
	if not prog then
		return nil, nil
	end
	local current = prog.tiers[1]
	local nextTier: GameStatTierDef? = nil
	for i, tier in ipairs(prog.tiers) do
		if statValue >= tier.requiredStat then
			current = tier
			nextTier = prog.tiers[i + 1]
		else
			nextTier = tier
			break
		end
	end
	return current, nextTier
end

function GameConfig.getGameReachMultiplier(gameId: string, statValue: number): number
	local current = GameConfig.getGameStatTier(gameId, statValue)
	if current then
		return current.reachMult
	end
	return 1.0
end

function GameConfig.getMapWaypoint(waypointId: string): MapWaypointDef?
	for _, wp in ipairs(GameConfig.MapWaypoints) do
		if wp.id == waypointId then
			return wp
		end
	end
	return nil
end

-- ============================================================================
-- SIZE ESCALATION TIERS (Normal -> Big -> Large -> Huge -> Massive -> Gigantic -> Colossal)
-- ============================================================================
GameConfig.SizeTiers = {
	Normal = {
		id = "Normal",
		label = "NORMAL",
		mult = 1.0,
		scale = 1.0,
		oddsText = "1 in 6",
		oddsDenom = 6,
		color = Color3.fromRGB(214, 220, 228),
	},
	Big = {
		id = "Big",
		label = "BIG",
		mult = 2.0,
		scale = 1.35,
		oddsText = "1 in 31",
		oddsDenom = 31,
		color = Color3.fromRGB(56, 189, 248),
	},
	Large = {
		id = "Large",
		label = "LARGE",
		mult = 3.0,
		scale = 1.75,
		oddsText = "1 in 80",
		oddsDenom = 80,
		color = Color3.fromRGB(168, 85, 247),
	},
	Huge = {
		id = "Huge",
		label = "HUGE",
		mult = 5.0,
		scale = 2.3,
		oddsText = "1 in 280",
		oddsDenom = 280,
		color = Color3.fromRGB(255, 209, 42),
	},
	Massive = {
		id = "Massive",
		label = "MASSIVE",
		mult = 10.0,
		scale = 3.0,
		oddsText = "1 in 1,440",
		oddsDenom = 1440,
		color = Color3.fromRGB(244, 63, 94),
	},
	Gigantic = {
		id = "Gigantic",
		label = "GIGANTIC",
		mult = 25.0,
		scale = 3.6,
		oddsText = "1 in 11,400",
		oddsDenom = 11400,
		color = Color3.fromRGB(255, 118, 42),
	},
	Colossal = {
		id = "Colossal",
		label = "COLOSSAL",
		mult = 50.0,
		scale = 4.2,
		oddsText = "1 in 34,800",
		oddsDenom = 34800,
		color = Color3.fromRGB(45, 245, 216),
	},
} :: { [SizeTierId]: SizeTierDef }

GameConfig.SizeTierOrder = {
	"Normal",
	"Big",
	"Large",
	"Huge",
	"Massive",
	"Gigantic",
	"Colossal",
} :: { SizeTierId }

function GameConfig.getSizeTier(tierId: string?): SizeTierDef
	if tierId then
		local found = (GameConfig.SizeTiers :: { [string]: SizeTierDef })[tierId]
		if found then
			return found
		end
	end
	return GameConfig.SizeTiers.Normal
end

function GameConfig.computeTrophyRatePerSec(
	trophyId: string,
	sizeTierId: string?,
	variantId: string?,
	level: number?
): number
	local trophy = GameConfig.getTrophy(trophyId)
	if not trophy then
		return 0
	end
	local sizeTier = GameConfig.getSizeTier(sizeTierId)
	local variant = GameConfig.getTrophyVariant(variantId or "Normal")
	local lv = level or 1
	local levelMult = 1 + math.max(lv - 1, 0) * 0.15
	return math.max(1, math.floor(trophy.basePhpPerSec * sizeTier.mult * variant.multiplier * levelMult + 0.5))
end

-- ============================================================================
-- 10 FILIPINO BIOMES (80 COLLECTIBLES + 10 UNLOCKABLE TRAILS)
-- ============================================================================
GameConfig.Biomes = {
	BarangayYard = {
		id = "BarangayYard",
		name = "Barangay Yard",
		index = 1,
		minDist = 0,
		maxDist = 50,
		requiredRange = 0,
		color = Color3.fromRGB(76, 175, 80),
		accentColor = Color3.fromRGB(163, 190, 76),
		tab = "World",
		trophyIds = {
			"BambooSipa",
			"ClayBanga",
			"TsinelasTrophy",
			"ToyTrumpo",
			"LataTinCan",
			"KawayanStilts",
			"WovenBanig",
			"BambooAlkansiya",
		},
		trailId = "BanigTrail",
		trailName = "Banig Trail +2%",
		trailBonus = 0.02,
		trailColor = Color3.fromRGB(163, 190, 76),
	},
	Palengke = {
		id = "Palengke",
		name = "Palengke",
		index = 2,
		minDist = 50,
		maxDist = 100,
		requiredRange = 50,
		color = Color3.fromRGB(245, 158, 11),
		accentColor = Color3.fromRGB(255, 209, 42),
		tab = "World",
		trophyIds = {
			"SorbetesCone",
			"KwekKwekSkewer",
			"SumanWrap",
			"TahoCup",
			"PandesalBasket",
			"WovenBilao",
			"HaloHaloGoblet",
			"MangoCrate",
		},
		trailId = "SampaguitaTrail",
		trailName = "Sampaguita Trail +4%",
		trailBonus = 0.04,
		trailColor = Color3.fromRGB(255, 248, 225),
	},
	FiestaPlaza = {
		id = "FiestaPlaza",
		name = "Fiesta Plaza",
		index = 3,
		minDist = 100,
		maxDist = 150,
		requiredRange = 100,
		color = Color3.fromRGB(56, 189, 248),
		accentColor = Color3.fromRGB(239, 68, 68),
		tab = "World",
		trophyIds = {
			"SungkaBoard",
			"MiniJeepney",
			"TricycleSidecar",
			"BarongBust",
			"BanderitasArch",
			"LechonPlatter",
			"GlowingParol",
			"GoldenSalakot",
		},
		trailId = "PalayokTrail",
		trailName = "Palayok Trail +6%",
		trailBonus = 0.06,
		trailColor = Color3.fromRGB(194, 96, 46),
	},
	RiceTerraces = {
		id = "RiceTerraces",
		name = "Rice Terraces",
		index = 4,
		minDist = 150,
		maxDist = 200,
		requiredRange = 150,
		color = Color3.fromRGB(34, 197, 94),
		accentColor = Color3.fromRGB(255, 224, 90),
		tab = "World",
		trophyIds = {
			"IfugaoBale",
			"PalaySheaf",
			"BululGuardian",
			"CordilleraGong",
			"TamarawHorn",
			"WovenTapis",
			"PineMistLantern",
			"BanaueTerraces",
		},
		trailId = "ParolGlow",
		trailName = "Parol Glow +8%",
		trailBonus = 0.08,
		trailColor = Color3.fromRGB(255, 224, 90),
	},
	MayonRidge = {
		id = "MayonRidge",
		name = "Mayon Ridge",
		index = 5,
		minDist = 200,
		maxDist = 250,
		requiredRange = 200,
		color = Color3.fromRGB(239, 68, 68),
		accentColor = Color3.fromRGB(255, 128, 42),
		tab = "World",
		trophyIds = {
			"CagsawaBelfry",
			"SiliEmberPot",
			"AbacaLoom",
			"MagmaBanga",
			"MayonCrest",
			"ObsidianCarabao",
			"LavaParol",
			"DaragangCrown",
		},
		trailId = "VolcanoEmber",
		trailName = "Volcano Ember +10%",
		trailBonus = 0.10,
		trailColor = Color3.fromRGB(255, 108, 28),
	},
	ChocolateHills = {
		id = "ChocolateHills",
		name = "Chocolate Hills",
		index = 6,
		minDist = 250,
		maxDist = 300,
		requiredRange = 250,
		color = Color3.fromRGB(148, 94, 52),
		accentColor = Color3.fromRGB(134, 212, 82),
		tab = "World",
		trophyIds = {
			"BoholTarsier",
			"LobocGuitar",
			"CalamayShell",
			"ChocolateHills",
			"HigantesMask",
			"AtiAtihanHeaddress",
			"MorionesHelm",
			"SilverCarabao",
		},
		trailId = "TarsierBreeze",
		trailName = "Tarsier Breeze +11%",
		trailBonus = 0.11,
		trailColor = Color3.fromRGB(134, 212, 82),
	},
	EnchantedForest = {
		id = "EnchantedForest",
		name = "Enchanted Forest",
		index = 7,
		minDist = 300,
		maxDist = 350,
		requiredRange = 300,
		color = Color3.fromRGB(168, 85, 247),
		accentColor = Color3.fromRGB(96, 232, 186),
		tab = "Mystery",
		trophyIds = {
			"BaleteShrine",
			"FireflyBanga",
			"DiwataMirror",
			"RizalMonument",
			"KapreLantern",
			"TikbalangMane",
			"MakilingHarp",
			"IbongAdarna",
		},
		trailId = "DiwataMist",
		trailName = "Diwata Mist +12%",
		trailBonus = 0.12,
		trailColor = Color3.fromRGB(168, 85, 247),
	},
	PearlSea = {
		id = "PearlSea",
		name = "Pearl Sea",
		index = 8,
		minDist = 350,
		maxDist = 400,
		requiredRange = 350,
		color = Color3.fromRGB(14, 165, 233),
		accentColor = Color3.fromRGB(168, 244, 255),
		tab = "Mystery",
		trophyIds = {
			"VintaSailboat",
			"KulintangGongs",
			"SouthSeaPearl",
			"JeepneyCrown",
			"CoralPagoda",
			"CapizChandelier",
			"SirenaTrident",
			"AmanSinayaOrb",
		},
		trailId = "PearlWave",
		trailName = "Pearl Wave +14%",
		trailBonus = 0.14,
		trailColor = Color3.fromRGB(56, 218, 255),
	},
	MythicDiwata = {
		id = "MythicDiwata",
		name = "Mythic Diwata",
		index = 9,
		minDist = 400,
		maxDist = 450,
		requiredRange = 400,
		color = Color3.fromRGB(244, 63, 94),
		accentColor = Color3.fromRGB(255, 209, 42),
		tab = "Special",
		trophyIds = {
			"SantoNinoStandard",
			"BernabeGauntlet",
			"SampaguitaScepter",
			"KampilanBlade",
			"BathalaSunDisc",
			"MythicSarimanok",
			"HananPhoenix",
			"AnitunStormIdol",
		},
		trailId = "SarimanokFlame",
		trailName = "Sarimanok Flame +16%",
		trailBonus = 0.16,
		trailColor = Color3.fromRGB(244, 63, 94),
	},
	BathalaSky = {
		id = "BathalaSky",
		name = "Bathala Sky",
		index = 10,
		minDist = 450,
		maxDist = 500,
		requiredRange = 450,
		color = Color3.fromRGB(45, 245, 216),
		accentColor = Color3.fromRGB(255, 242, 168),
		tab = "Special",
		trophyIds = {
			"StarlightParol",
			"CloudCarabao",
			"TalaCrown",
			"MayariMoonCrest",
			"ApolakiChariot",
			"CelestialBakunawa",
			"BituinOrrery",
			"BathalaThrone",
		},
		trailId = "BathalaAura",
		trailName = "Bathala Aura +20%",
		trailBonus = 0.20,
		trailColor = Color3.fromRGB(45, 245, 216),
	},
} :: { [BiomeId]: BiomeDef }

GameConfig.BiomeOrder = {
	"BarangayYard",
	"Palengke",
	"FiestaPlaza",
	"RiceTerraces",
	"MayonRidge",
	"ChocolateHills",
	"EnchantedForest",
	"PearlSea",
	"MythicDiwata",
	"BathalaSky",
} :: { BiomeId }

function GameConfig.getBiome(id: string): BiomeDef?
	return (GameConfig.Biomes :: { [string]: BiomeDef })[id]
end

function GameConfig.getBiomeForDist(dist: number): BiomeDef
	local clamped = math.max(dist, 0)
	for _, biomeId in ipairs(GameConfig.BiomeOrder) do
		local biome = GameConfig.Biomes[biomeId]
		if clamped >= biome.minDist and clamped < biome.maxDist then
			return biome
		end
	end
	return GameConfig.Biomes[GameConfig.BiomeOrder[#GameConfig.BiomeOrder]]
end

function GameConfig.getNextBiome(maxRange: number): BiomeDef?
	for _, biomeId in ipairs(GameConfig.BiomeOrder) do
		local biome = GameConfig.Biomes[biomeId]
		if maxRange < biome.requiredRange then
			return biome
		end
	end
	return nil
end

-- ============================================================================
-- 21 PROGRESSIVE FILIPINO LAUNCHERS / GEAR & LUCK DICE SYSTEM
-- ============================================================================
GameConfig.DiceMults = {
	Wood = {
		tier = "Wood",
		minMult = 1,
		maxMult = 2,
		color = Color3.fromRGB(180, 122, 64),
		label = "x1-x2",
	},
	Bronze = {
		tier = "Bronze",
		minMult = 2,
		maxMult = 3,
		color = Color3.fromRGB(205, 127, 50),
		label = "x2-x3",
	},
	Silver = {
		tier = "Silver",
		minMult = 2,
		maxMult = 4,
		color = Color3.fromRGB(198, 208, 218),
		label = "x2-x4",
	},
	Gold = {
		tier = "Gold",
		minMult = 3,
		maxMult = 5,
		color = Color3.fromRGB(255, 209, 42),
		label = "x3-x5",
	},
	Diamond = {
		tier = "Diamond",
		minMult = 4,
		maxMult = 6,
		color = Color3.fromRGB(56, 189, 248),
		label = "x4-x6",
	},
	Mythic = {
		tier = "Mythic",
		minMult = 5,
		maxMult = 7,
		color = Color3.fromRGB(244, 63, 94),
		label = "x5-x7",
	},
	Celestial = {
		tier = "Celestial",
		minMult = 6,
		maxMult = 8,
		color = Color3.fromRGB(45, 245, 216),
		label = "x6-x8",
	},
} :: { [DiceTier]: DiceMultDef }

GameConfig.Gear = {
	KawayanTirador = {
		id = "KawayanTirador",
		name = "Kawayan Tirador",
		rarity = "Common",
		cost = 0,
		rangeBonus = 0,
		diceSlots = { "Wood" },
		primaryColor = Color3.fromRGB(163, 190, 76),
		accentColor = Color3.fromRGB(239, 68, 68),
		shapeStyle = "Slingshot",
	},
	PalengkeSlingshot = {
		id = "PalengkeSlingshot",
		name = "Palengke Slingshot",
		rarity = "Common",
		cost = 2000,
		rangeBonus = 10,
		diceSlots = { "Wood", "Wood" },
		primaryColor = Color3.fromRGB(180, 122, 64),
		accentColor = Color3.fromRGB(255, 209, 42),
		shapeStyle = "Slingshot",
	},
	BangaSling = {
		id = "BangaSling",
		name = "Banga Clay Sling",
		rarity = "Common",
		cost = 25000,
		rangeBonus = 22,
		diceSlots = { "Wood", "Bronze" },
		primaryColor = Color3.fromRGB(194, 96, 46),
		accentColor = Color3.fromRGB(224, 194, 132),
		shapeStyle = "Slingshot",
	},
	TsinelasBlaster = {
		id = "TsinelasBlaster",
		name = "Tsinelas Blaster",
		rarity = "Uncommon",
		cost = 300000,
		rangeBonus = 36,
		diceSlots = { "Bronze", "Bronze" },
		primaryColor = Color3.fromRGB(56, 189, 248),
		accentColor = Color3.fromRGB(255, 209, 42),
		shapeStyle = "Blaster",
	},
	LataPopCannon = {
		id = "LataPopCannon",
		name = "Lata Pop Cannon",
		rarity = "Uncommon",
		cost = 1500000,
		rangeBonus = 52,
		diceSlots = { "Bronze", "Silver" },
		primaryColor = Color3.fromRGB(214, 222, 232),
		accentColor = Color3.fromRGB(239, 68, 68),
		shapeStyle = "Blaster",
	},
	BambooBoga = {
		id = "BambooBoga",
		name = "Bamboo Boga Blaster",
		rarity = "Uncommon",
		cost = 20000000,
		rangeBonus = 70,
		diceSlots = { "Bronze", "Bronze", "Silver" },
		primaryColor = Color3.fromRGB(34, 197, 94),
		accentColor = Color3.fromRGB(255, 168, 38),
		shapeStyle = "Blaster",
	},
	JeepneyHornLauncher = {
		id = "JeepneyHornLauncher",
		name = "Jeepney Horn Launcher",
		rarity = "Rare",
		cost = 300000000,
		rangeBonus = 90,
		diceSlots = { "Silver", "Silver" },
		primaryColor = Color3.fromRGB(239, 68, 68),
		accentColor = Color3.fromRGB(232, 238, 246),
		shapeStyle = "HornCannon",
	},
	VintaWindLauncher = {
		id = "VintaWindLauncher",
		name = "Vinta Wind Launcher",
		rarity = "Rare",
		cost = 3000000000,
		rangeBonus = 112,
		diceSlots = { "Silver", "Gold" },
		primaryColor = Color3.fromRGB(56, 189, 248),
		accentColor = Color3.fromRGB(239, 68, 68),
		shapeStyle = "HornCannon",
	},
	KulintangSonicCannon = {
		id = "KulintangSonicCannon",
		name = "Kulintang Sonic Cannon",
		rarity = "Rare",
		cost = 40000000000,
		rangeBonus = 135,
		diceSlots = { "Silver", "Silver", "Gold" },
		primaryColor = Color3.fromRGB(238, 184, 48),
		accentColor = Color3.fromRGB(168, 85, 247),
		shapeStyle = "HornCannon",
	},
	ParolStarCannon = {
		id = "ParolStarCannon",
		name = "Parol Star Cannon",
		rarity = "Epic",
		cost = 500000000000,
		rangeBonus = 160,
		diceSlots = { "Gold", "Gold" },
		primaryColor = Color3.fromRGB(255, 224, 90),
		accentColor = Color3.fromRGB(168, 85, 247),
		shapeStyle = "StarCannon",
	},
	MayonMagmaLauncher = {
		id = "MayonMagmaLauncher",
		name = "Mayon Magma Launcher",
		rarity = "Epic",
		cost = 6000000000000,
		rangeBonus = 185,
		diceSlots = { "Gold", "Diamond" },
		primaryColor = Color3.fromRGB(92, 86, 98),
		accentColor = Color3.fromRGB(255, 108, 28),
		shapeStyle = "StarCannon",
	},
	TamarawChargeCannon = {
		id = "TamarawChargeCannon",
		name = "Tamaraw Charge Cannon",
		rarity = "Epic",
		cost = 75000000000000,
		rangeBonus = 212,
		diceSlots = { "Gold", "Gold", "Diamond" },
		primaryColor = Color3.fromRGB(148, 86, 247),
		accentColor = Color3.fromRGB(255, 209, 42),
		shapeStyle = "StarCannon",
	},
	SalakotDiscLauncher = {
		id = "SalakotDiscLauncher",
		name = "Salakot Disc Launcher",
		rarity = "Legendary",
		cost = 750000000000000,
		rangeBonus = 240,
		diceSlots = { "Diamond", "Diamond" },
		primaryColor = Color3.fromRGB(255, 209, 42),
		accentColor = Color3.fromRGB(239, 68, 68),
		shapeStyle = "OrnateBow",
	},
	CarabaoWarBow = {
		id = "CarabaoWarBow",
		name = "Carabao Horn Bow",
		rarity = "Legendary",
		cost = 6e15,
		rangeBonus = 268,
		diceSlots = { "Diamond", "Diamond", "Gold" },
		primaryColor = Color3.fromRGB(208, 218, 228),
		accentColor = Color3.fromRGB(255, 209, 42),
		shapeStyle = "OrnateBow",
	},
	BanaueSunBow = {
		id = "BanaueSunBow",
		name = "Banaue Sun Bow",
		rarity = "Legendary",
		cost = 40e15,
		rangeBonus = 298,
		diceSlots = { "Diamond", "Mythic" },
		primaryColor = Color3.fromRGB(72, 198, 92),
		accentColor = Color3.fromRGB(255, 218, 68),
		shapeStyle = "OrnateBow",
	},
	SarimanokBow = {
		id = "SarimanokBow",
		name = "Sarimanok Flame Bow",
		rarity = "Mythic",
		cost = 300e15,
		rangeBonus = 330,
		diceSlots = { "Diamond", "Mythic", "Mythic" },
		primaryColor = Color3.fromRGB(244, 63, 94),
		accentColor = Color3.fromRGB(255, 209, 42),
		shapeStyle = "OrnateBow",
	},
	AdarnaChordLauncher = {
		id = "AdarnaChordLauncher",
		name = "Adarna Chord Cannon",
		rarity = "Mythic",
		cost = 1.5e18,
		rangeBonus = 362,
		diceSlots = { "Mythic", "Mythic", "Mythic" },
		primaryColor = Color3.fromRGB(255, 114, 68),
		accentColor = Color3.fromRGB(56, 189, 248),
		shapeStyle = "StarCannon",
	},
	MakilingCrystalRail = {
		id = "MakilingCrystalRail",
		name = "Makiling Crystal Rail",
		rarity = "Mythic",
		cost = 6e18,
		rangeBonus = 395,
		diceSlots = { "Mythic", "Mythic", "Celestial" },
		primaryColor = Color3.fromRGB(52, 218, 148),
		accentColor = Color3.fromRGB(255, 214, 78),
		shapeStyle = "CelestialRail",
	},
	BakunawaLunarRail = {
		id = "BakunawaLunarRail",
		name = "Bakunawa Lunar Rail",
		rarity = "Celestial",
		cost = 20e18,
		rangeBonus = 430,
		diceSlots = { "Mythic", "Celestial", "Celestial" },
		primaryColor = Color3.fromRGB(45, 245, 216),
		accentColor = Color3.fromRGB(235, 255, 255),
		shapeStyle = "CelestialRail",
	},
	MayariStarlightRail = {
		id = "MayariStarlightRail",
		name = "Mayari Starlight Rail",
		rarity = "Celestial",
		cost = 300e18,
		rangeBonus = 465,
		diceSlots = { "Celestial", "Celestial", "Celestial" },
		primaryColor = Color3.fromRGB(128, 224, 255),
		accentColor = Color3.fromRGB(168, 85, 247),
		shapeStyle = "CelestialRail",
	},
	BathalaCelestialRail = {
		id = "BathalaCelestialRail",
		name = "Bathala Celestial Rail",
		rarity = "Celestial",
		cost = 25e21,
		rangeBonus = 500,
		diceSlots = { "Celestial", "Celestial", "Celestial", "Celestial" },
		primaryColor = Color3.fromRGB(255, 218, 72),
		accentColor = Color3.fromRGB(45, 245, 216),
		shapeStyle = "CelestialRail",
	},
} :: { [string]: GearDef }

GameConfig.GearOrder = {
	"KawayanTirador",
	"PalengkeSlingshot",
	"BangaSling",
	"TsinelasBlaster",
	"LataPopCannon",
	"BambooBoga",
	"JeepneyHornLauncher",
	"VintaWindLauncher",
	"KulintangSonicCannon",
	"ParolStarCannon",
	"MayonMagmaLauncher",
	"TamarawChargeCannon",
	"SalakotDiscLauncher",
	"CarabaoWarBow",
	"BanaueSunBow",
	"SarimanokBow",
	"AdarnaChordLauncher",
	"MakilingCrystalRail",
	"BakunawaLunarRail",
	"MayariStarlightRail",
	"BathalaCelestialRail",
} :: { string }

function GameConfig.getGear(gearId: string): GearDef?
	return GameConfig.Gear[gearId]
end

function GameConfig.buildGearModel(gearId: string, scale: number?): Model
	local gear = GameConfig.getGear(gearId) or GameConfig.Gear.KawayanTirador
	local p = gear.primaryColor
	local a = gear.accentColor
	local highTier = (
		gear.rarity == "Epic"
		or gear.rarity == "Legendary"
		or gear.rarity == "Mythic"
		or gear.rarity == "Celestial"
	)
	local bodyMat = if highTier then Enum.Material.Metal else Enum.Material.Wood
	local accentMat = if highTier then Enum.Material.Neon else Enum.Material.SmoothPlastic
	local specs: { TrophyPartSpec }

	if gear.shapeStyle == "Slingshot" then
		specs = {
			partSpec("Grip", "Cylinder", Vector3.new(1.15, 0.34, 0.34), CFrame.new(0, 0.58, 0) * CYL_UP, p, Enum.Material.Wood),
			partSpec("ForkLeft", "Cylinder", Vector3.new(1.1, 0.24, 0.24), CFrame.new(-0.42, 1.48, 0) * CFrame.Angles(0, 0, math.rad(118)), p, Enum.Material.Wood),
			partSpec("ForkRight", "Cylinder", Vector3.new(1.1, 0.24, 0.24), CFrame.new(0.42, 1.48, 0) * CFrame.Angles(0, 0, math.rad(62)), p, Enum.Material.Wood),
			partSpec("BandLeft", "Block", Vector3.new(0.12, 0.14, 0.85), CFrame.new(-0.68, 1.92, 0.38) * CFrame.Angles(0, math.rad(-22), 0), a, Enum.Material.SmoothPlastic),
			partSpec("BandRight", "Block", Vector3.new(0.12, 0.14, 0.85), CFrame.new(0.68, 1.92, 0.38) * CFrame.Angles(0, math.rad(22), 0), a, Enum.Material.SmoothPlastic),
			partSpec("Pouch", "Block", Vector3.new(0.42, 0.26, 0.18), CFrame.new(0, 1.92, 0.78), Color3.fromRGB(96, 56, 30), Enum.Material.Fabric),
		}
	elseif gear.shapeStyle == "Blaster" then
		specs = {
			partSpec("Grip", "Block", Vector3.new(0.36, 0.95, 0.44), CFrame.new(0, 0.52, 0.58) * CFrame.Angles(math.rad(-14), 0, 0), Color3.fromRGB(58, 56, 62), Enum.Material.SmoothPlastic),
			partSpec("Receiver", "Block", Vector3.new(0.58, 0.68, 1.65), CFrame.new(0, 1.18, 0.08), p, Enum.Material.SmoothPlastic),
			partSpec("Barrel", "Cylinder", Vector3.new(1.45, 0.48, 0.48), CFrame.new(0, 1.24, -1.12) * CFrame.Angles(0, math.rad(90), 0), a, Enum.Material.Metal),
			partSpec("MuzzleRing", "Cylinder", Vector3.new(0.24, 0.64, 0.64), CFrame.new(0, 1.24, -1.82) * CFrame.Angles(0, math.rad(90), 0), p, accentMat, nil, highTier),
			partSpec("TopSight", "Block", Vector3.new(0.22, 0.26, 0.78), CFrame.new(0, 1.64, -0.15), a, accentMat, nil, highTier),
		}
	elseif gear.shapeStyle == "HornCannon" then
		specs = {
			partSpec("Grip", "Block", Vector3.new(0.38, 0.92, 0.48), CFrame.new(0, 0.5, 0.62) * CFrame.Angles(math.rad(-12), 0, 0), Color3.fromRGB(52, 50, 56), Enum.Material.Metal),
			partSpec("TubeBack", "Cylinder", Vector3.new(1.4, 0.62, 0.62), CFrame.new(0, 1.22, 0.15) * CFrame.Angles(0, math.rad(90), 0), p, Enum.Material.Metal),
			partSpec("HornMid", "Cylinder", Vector3.new(0.95, 0.88, 0.88), CFrame.new(0, 1.22, -0.88) * CFrame.Angles(0, math.rad(90), 0), a, Enum.Material.Metal),
			partSpec("HornBell", "Cylinder", Vector3.new(0.55, 1.32, 1.32), CFrame.new(0, 1.22, -1.52) * CFrame.Angles(0, math.rad(90), 0), p, Enum.Material.Metal),
			partSpec("BellGlow", "Cylinder", Vector3.new(0.18, 1.02, 1.02), CFrame.new(0, 1.22, -1.78) * CFrame.Angles(0, math.rad(90), 0), a, Enum.Material.Neon, nil, true),
			partSpec("FinTop", "Wedge", Vector3.new(0.2, 0.52, 0.92), CFrame.new(0, 1.78, -0.2), a, Enum.Material.Metal),
		}
	elseif gear.shapeStyle == "StarCannon" then
		specs = {
			partSpec("Grip", "Block", Vector3.new(0.42, 0.95, 0.52), CFrame.new(0, 0.52, 0.68) * CFrame.Angles(math.rad(-12), 0, 0), Color3.fromRGB(48, 42, 58), Enum.Material.Metal),
			partSpec("CoreChamber", "Ball", Vector3.new(1.12, 1.12, 1.12), CFrame.new(0, 1.28, -0.08), a, Enum.Material.Neon, nil, true),
			partSpec("Chassis", "Block", Vector3.new(0.86, 0.78, 1.85), CFrame.new(0, 1.24, -0.05), p, bodyMat),
			partSpec("StarBarrel", "Cylinder", Vector3.new(1.45, 0.62, 0.62), CFrame.new(0, 1.28, -1.35) * CFrame.Angles(0, math.rad(90), 0), p, Enum.Material.Metal),
			partSpec("StarFinL", "Wedge", Vector3.new(0.18, 0.78, 0.95), CFrame.new(-0.68, 1.32, -1.05) * CFrame.Angles(0, 0, math.rad(72)), a, Enum.Material.Neon, nil, true),
			partSpec("StarFinR", "Wedge", Vector3.new(0.18, 0.78, 0.95), CFrame.new(0.68, 1.32, -1.05) * CFrame.Angles(0, 0, math.rad(-72)), a, Enum.Material.Neon, nil, true),
		}
	elseif gear.shapeStyle == "OrnateBow" then
		specs = {
			partSpec("Riser", "Block", Vector3.new(0.32, 1.05, 0.36), CFrame.new(0, 1.25, -0.25), p, bodyMat),
			partSpec("LimbUpper", "Block", Vector3.new(0.24, 1.25, 0.24), CFrame.new(0, 2.22, 0.05) * CFrame.Angles(math.rad(24), 0, 0), p, bodyMat),
			partSpec("LimbLower", "Block", Vector3.new(0.24, 1.25, 0.24), CFrame.new(0, 0.28, 0.05) * CFrame.Angles(math.rad(-24), 0, 0), p, bodyMat),
			partSpec("BowString", "Cylinder", Vector3.new(2.55, 0.06, 0.06), CFrame.new(0, 1.25, 0.34) * CYL_UP, a, Enum.Material.Neon, nil, true),
			partSpec("ArrowShaft", "Cylinder", Vector3.new(2.05, 0.12, 0.12), CFrame.new(0, 1.25, -0.45) * CFrame.Angles(0, math.rad(90), 0), a, Enum.Material.Neon, nil, true),
			partSpec("CrestGem", "Ball", Vector3.new(0.46, 0.46, 0.46), CFrame.new(0, 1.25, -0.48), a, Enum.Material.Neon, nil, true),
		}
	else
		-- CelestialRail
		specs = {
			partSpec("Grip", "Block", Vector3.new(0.38, 0.92, 0.48), CFrame.new(0, 0.52, 0.75) * CFrame.Angles(math.rad(-14), 0, 0), Color3.fromRGB(28, 34, 62), Enum.Material.Metal),
			partSpec("RailTop", "Block", Vector3.new(0.32, 0.24, 2.85), CFrame.new(0, 1.56, -0.58), p, Enum.Material.Metal),
			partSpec("RailBottom", "Block", Vector3.new(0.32, 0.24, 2.85), CFrame.new(0, 0.96, -0.58), p, Enum.Material.Metal),
			partSpec("EnergyBeam", "Block", Vector3.new(0.22, 0.22, 2.72), CFrame.new(0, 1.26, -0.62), a, Enum.Material.Neon, nil, true),
			partSpec("OrbitHalo", "Cylinder", Vector3.new(0.14, 1.38, 1.38), CFrame.new(0, 1.26, -0.95) * CFrame.Angles(0, math.rad(90), 0), a, Enum.Material.Neon, nil, true),
			partSpec("CoreOrb", "Ball", Vector3.new(0.62, 0.62, 0.62), CFrame.new(0, 1.26, 0.28), a, Enum.Material.Neon, nil, true),
		}
	end

	return buildProceduralModelFromSpecs(gear.id, specs, scale)
end

-- ============================================================================
-- 6 DUMMY UPGRADE TIERS & 7 PEN CAPACITY TIERS
-- ============================================================================
GameConfig.DummyStages = {
	{
		stage = 1,
		name = "Bamboo Dummy",
		cost = 0,
		gainPerShot = 5,
		color = Color3.fromRGB(163, 190, 76),
		accentColor = Color3.fromRGB(180, 122, 64),
		material = Enum.Material.Wood,
		scale = 1.0,
	},
	{
		stage = 2,
		name = "Clay Palayok Dummy",
		cost = 250,
		gainPerShot = 12,
		color = Color3.fromRGB(194, 96, 46),
		accentColor = Color3.fromRGB(255, 209, 42),
		material = Enum.Material.Sandstone,
		scale = 1.08,
	},
	{
		stage = 3,
		name = "Coconut Dummy",
		cost = 2500,
		gainPerShot = 28,
		color = Color3.fromRGB(122, 74, 38),
		accentColor = Color3.fromRGB(52, 168, 72),
		material = Enum.Material.WoodPlanks,
		scale = 1.15,
	},
	{
		stage = 4,
		name = "Adobe Stone Dummy",
		cost = 25000,
		gainPerShot = 65,
		color = Color3.fromRGB(148, 146, 138),
		accentColor = Color3.fromRGB(56, 189, 248),
		material = Enum.Material.Slate,
		scale = 1.24,
	},
	{
		stage = 5,
		name = "Golden Carabao Dummy",
		cost = 350000,
		gainPerShot = 150,
		color = Color3.fromRGB(255, 209, 42),
		accentColor = Color3.fromRGB(239, 68, 68),
		material = Enum.Material.Metal,
		scale = 1.34,
	},
	{
		stage = 6,
		name = "Mythic Bakunawa Dummy",
		cost = 5000000,
		gainPerShot = 350,
		color = Color3.fromRGB(45, 245, 216),
		accentColor = Color3.fromRGB(244, 63, 94),
		material = Enum.Material.Neon,
		scale = 1.45,
	},
} :: { DummyStageDef }

function GameConfig.getDummyStage(stage: number): DummyStageDef?
	return GameConfig.DummyStages[stage]
end

GameConfig.PenSlotTiers = {
	{ tier = 1, slots = 4, cost = 0, label = "4 SLOTS" },
	{ tier = 2, slots = 6, cost = 500, label = "6 SLOTS" },
	{ tier = 3, slots = 8, cost = 5000, label = "8 SLOTS" },
	{ tier = 4, slots = 10, cost = 50000, label = "10 SLOTS" },
	{ tier = 5, slots = 12, cost = 750000, label = "12 SLOTS" },
	{ tier = 6, slots = 14, cost = 12000000, label = "14 SLOTS" },
	{ tier = 7, slots = 16, cost = 250000000, label = "16 SLOTS" },
} :: { PenSlotTierDef }

function GameConfig.getPenSlotTier(tier: number): PenSlotTierDef?
	return GameConfig.PenSlotTiers[tier]
end

-- ============================================================================
-- DYNAMIC LIVE ODDS CALCULATOR (DETAILS MODAL)
-- ============================================================================
local function formatIntWithCommas(n: number): string
	local rounded = math.max(1, math.floor(n + 0.5))
	local formatted = tostring(rounded)
	while true do
		local nextStr, count = string.gsub(formatted, "^(-?%d+)(%d%d%d)", "%1,%2")
		formatted = nextStr
		if count == 0 then
			break
		end
	end
	return formatted
end

local function formatOddsProbability(prob: number): string
	local clamped = math.clamp(prob, 0, 1)
	if clamped <= 0 then
		return "0%"
	end
	if clamped >= 0.01 then
		return string.format("%.1f%%", clamped * 100)
	end
	local denom = math.max(2, math.floor((1 / clamped) + 0.5))
	return "1 in " .. formatIntWithCommas(denom)
end

local function formatOddsMult(mult: number): string
	if math.floor(mult) == mult then
		return "x" .. tostring(math.floor(mult))
	end
	local formatted = string.format("%.2f", mult):gsub("%.?0+$", "")
	return "x" .. formatted
end

local function computeMutationProbs(totalLuck: number): { [string]: number }
	local luckBoost = math.sqrt(math.max(1, totalLuck))
	local checks: { { id: string, baseDenom: number, cap: number } } = {
		{ id = "Bathala", baseDenom = 1200, cap = 0.25 },
		{ id = "Crystal", baseDenom = 260, cap = 0.35 },
		{ id = "Golden", baseDenom = 48, cap = 0.45 },
		{ id = "Silver", baseDenom = 14, cap = 0.55 },
	}
	local probs: { [string]: number } = {}
	local remaining = 1.0
	for _, entry in ipairs(checks) do
		local rawChance = math.min(entry.cap, luckBoost / entry.baseDenom)
		probs[entry.id] = remaining * rawChance
		remaining *= (1 - rawChance)
	end
	probs.Normal = remaining
	return probs
end

local function computeSizeProbs(totalLuck: number): { [string]: number }
	local luckMult = math.max(1, totalLuck)
	local checkOrder: { SizeTierId } = { "Colossal", "Gigantic", "Massive", "Huge", "Large", "Big" }
	local probs: { [string]: number } = {}
	local remaining = 1.0
	for _, tierId in ipairs(checkOrder) do
		local tierDef = GameConfig.SizeTiers[tierId]
		if tierDef and tierDef.oddsDenom > 0 then
			local cap = if tierId == "Big" or tierId == "Large" then 0.58 else 0.45
			local rawChance = math.min(cap, luckMult / tierDef.oddsDenom)
			probs[tierId] = remaining * rawChance
			remaining *= (1 - rawChance)
		end
	end
	probs.Normal = remaining
	return probs
end

function GameConfig.computeOddsTable(gearId: string?): OddsTableResult
	local gear = if gearId then GameConfig.getGear(gearId) else nil
	local activeGear = gear or GameConfig.Gear.KawayanTirador

	local avgLuck = 1.0
	local maxLuck = 1.0
	local diceNames: { string } = {}
	for _, dieTier in ipairs(activeGear.diceSlots) do
		local dieDef = GameConfig.DiceMults[dieTier]
		if dieDef then
			avgLuck *= (dieDef.minMult + dieDef.maxMult) / 2
			maxLuck *= dieDef.maxMult
		end
		table.insert(diceNames, dieTier)
	end
	local luckyLuck = maxLuck * 2.0

	local diceCount = #diceNames
	local diceSummary = if diceCount == 1
		then "1 Die (" .. diceNames[1] .. ")"
		else tostring(diceCount) .. " Dice (" .. table.concat(diceNames, ", ") .. ")"

	local mutAvg = computeMutationProbs(avgLuck)
	local mutMax = computeMutationProbs(maxLuck)
	local mutLucky = computeMutationProbs(luckyLuck)

	local mutationRows: { OddsRowDef } = {}
	for _, variantId in ipairs(GameConfig.TrophyVariantOrder) do
		local vDef = GameConfig.TrophyVariants[variantId]
		local multText = formatOddsMult(vDef.multiplier) .. " Php/s"
		local label = if variantId == "Normal"
			then "Normal"
			else variantId .. " (" .. multText .. ")"
		table.insert(mutationRows, {
			id = variantId,
			label = label,
			multText = multText,
			color = vDef.color,
			avgText = formatOddsProbability(mutAvg[variantId] or 0),
			maxText = formatOddsProbability(mutMax[variantId] or 0),
			luckyText = formatOddsProbability(mutLucky[variantId] or 0),
		})
	end

	local sizeAvg = computeSizeProbs(avgLuck)
	local sizeMax = computeSizeProbs(maxLuck)
	local sizeLucky = computeSizeProbs(luckyLuck)

	local sizeDisplayNames: { [SizeTierId]: string } = {
		Normal = "Normal",
		Big = "BIG!",
		Large = "LARGE!",
		Huge = "HUGE!",
		Massive = "MASSIVE!!",
		Gigantic = "GIGANTIC!!",
		Colossal = "COLOSSAL!!!",
	}

	local sizeRows: { OddsRowDef } = {}
	for _, tierId in ipairs(GameConfig.SizeTierOrder) do
		local sDef = GameConfig.SizeTiers[tierId]
		local multText = formatOddsMult(sDef.mult)
		local displayName = sizeDisplayNames[tierId] or tierId
		table.insert(sizeRows, {
			id = tierId,
			label = displayName .. " (" .. multText .. ")",
			multText = multText,
			color = sDef.color,
			avgText = formatOddsProbability(sizeAvg[tierId] or 0),
			maxText = formatOddsProbability(sizeMax[tierId] or 0),
			luckyText = formatOddsProbability(sizeLucky[tierId] or 0),
		})
	end

	return {
		gearName = activeGear.name,
		diceSummary = diceSummary,
		avgLuck = avgLuck,
		maxLuck = maxLuck,
		luckyLuck = luckyLuck,
		mutations = mutationRows,
		sizes = sizeRows,
	}
end

return GameConfig
