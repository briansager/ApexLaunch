--!strict
--[=[
	GameConfig.luau
	Shared configuration for the Barangay Fiesta Hub ("Laro ng Lahi").
	Defines Php currency, Rarity Tiers, scaled Living Barangay landmarks,
	Sari-Sari Store items, and the 4 traditional Filipino minigame zones.
]=]

export type MinigameId = "PaloSebo" | "TumbangPreso" | "LuksongTinik" | "HampasPalayok"

export type RarityTier = "Common" | "Rare" | "Epic" | "Legendary" | "Mythic" | "Celestial"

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

export type GachaCrateId = "CommonPalayok" | "GoldenPalayok" | "RoyalPalayok"
export type TrophyVariantId = "Normal" | "Golden" | "Giant"
export type TrophySetId = "StreetGames" | "FiestaIcons" | "AlamatLegends"
export type TrophyId =
	"BambooSipa"
	| "ClayBanga"
	| "TsinelasTrophy"
	| "MiniJeepney"
	| "GoldenSalakot"
	| "GlowingParol"
	| "SilverCarabao"
	| "MythicSarimanok"
	| "CelestialBakunawa"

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

export type TrophyDef = {
	id: TrophyId,
	name: string,
	rarity: RarityTier,
	setId: TrophySetId,
	basePhpPerMin: number,
	silhouette: string,
	primaryColor: Color3,
	accentColor: Color3,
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

export type BahayStageDef = {
	stage: number,
	name: string,
	cost: number,
	pedestalSlots: number,
	basePhpPerMin: number,
	summary: string,
	accentColor: Color3,
}

local GameConfig = {}

GameConfig.GameTitle = "BARANGAY FIESTA!"
GameConfig.CurrencyName = "Php"
GameConfig.CurrencySymbol = "Php "
GameConfig.StarterBarya = 50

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
}

-- Canonical geometry constants shared by BarangayBuilder & FiestaController
GameConfig.ZoneGeometry = {
	PaloSebo = {
		PoleBasePos = Vector3.new(-58, 2, -76),
		PoleHeight = 32,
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
		LaneStartX = 48,
		BarX = 64,
		LaneEndX = 78,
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

-- Multi-Tier Open Fiesta Range across the North Creek Bridge
GameConfig.OpenRange = {
	FiringLineZ = -170,
	EndZ = -390,
	Width = 260,
	BaseY = 2,
	Zones = {
		{
			id = 1,
			name = "Rookie Meadow",
			minDist = 0,
			maxDist = 40,
			phpReward = 15,
			color = GameConfig.Colors.LeafGreen,
			rarity = "Common",
		},
		{
			id = 2,
			name = "Barangay Street",
			minDist = 40,
			maxDist = 80,
			phpReward = 35,
			color = GameConfig.Colors.SkyBlue,
			rarity = "Rare",
		},
		{
			id = 3,
			name = "Fiesta Plaza",
			minDist = 80,
			maxDist = 125,
			phpReward = 75,
			color = GameConfig.Colors.SunYellow,
			rarity = "Epic",
		},
		{
			id = 4,
			name = "Mythic Ridge",
			minDist = 125,
			maxDist = 170,
			phpReward = 150,
			color = GameConfig.Rarities.Mythic.color,
			rarity = "Mythic",
		},
		{
			id = 5,
			name = "Celestial Peak",
			minDist = 170,
			maxDist = 220,
			phpReward = 300,
			color = GameConfig.Rarities.Celestial.color,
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
-- MILESTONE 5: GACHA PALAYOK CATALOG, VARIANTS, TROPHIES & COLLECTION SETS
-- ============================================================================
GameConfig.GachaCrates = {
	CommonPalayok = {
		id = "CommonPalayok",
		name = "Common Palayok",
		price = 100,
		accentColor = Color3.fromRGB(194, 96, 46),
		oddsSummary = "Common 48% • Rare 30% • Epic 14% • Leg+ 8%",
		odds = {
			Common = 48,
			Rare = 30,
			Epic = 14,
			Legendary = 6,
			Mythic = 1.6,
			Celestial = 0.4,
		},
	},
	GoldenPalayok = {
		id = "GoldenPalayok",
		name = "Golden Palayok",
		price = 350,
		accentColor = Color3.fromRGB(255, 209, 42),
		oddsSummary = "Rare 34% • Epic 26% • Leg 15% • Mythic/Cel 7%",
		odds = {
			Common = 18,
			Rare = 34,
			Epic = 26,
			Legendary = 15,
			Mythic = 5.5,
			Celestial = 1.5,
		},
	},
	RoyalPalayok = {
		id = "RoyalPalayok",
		name = "Fiesta Royal Palayok",
		price = 900,
		accentColor = Color3.fromRGB(168, 85, 247),
		oddsSummary = "Epic 32% • Leg 30% • Mythic 16% • Celestial 6%",
		odds = {
			Common = 0,
			Rare = 16,
			Epic = 32,
			Legendary = 30,
			Mythic = 16,
			Celestial = 6,
		},
	},
} :: { [GachaCrateId]: GachaCrateDef }

GameConfig.GachaCrateOrder = {
	"CommonPalayok",
	"GoldenPalayok",
	"RoyalPalayok",
} :: { GachaCrateId }

GameConfig.TrophyVariants = {
	Normal = {
		id = "Normal",
		label = "NORMAL",
		multiplier = 1.0,
		scale = 1.0,
		weight = 72,
		color = Color3.fromRGB(214, 220, 228),
	},
	Golden = {
		id = "Golden",
		label = "GOLDEN",
		multiplier = 1.5,
		scale = 1.15,
		weight = 20,
		color = Color3.fromRGB(255, 209, 42),
	},
	Giant = {
		id = "Giant",
		label = "GIANT",
		multiplier = 2.0,
		scale = 1.48,
		weight = 8,
		color = Color3.fromRGB(244, 63, 94),
	},
} :: { [TrophyVariantId]: TrophyVariantDef }

GameConfig.TrophyVariantOrder = {
	"Normal",
	"Golden",
	"Giant",
} :: { TrophyVariantId }

GameConfig.Trophies = {
	BambooSipa = {
		id = "BambooSipa",
		name = "Bamboo Sipa",
		rarity = "Common",
		setId = "StreetGames",
		basePhpPerMin = 6,
		silhouette = "Sipa",
		primaryColor = Color3.fromRGB(163, 190, 76),
		accentColor = Color3.fromRGB(239, 68, 68),
	},
	ClayBanga = {
		id = "ClayBanga",
		name = "Clay Banga",
		rarity = "Rare",
		setId = "StreetGames",
		basePhpPerMin = 12,
		silhouette = "Banga",
		primaryColor = Color3.fromRGB(194, 96, 46),
		accentColor = Color3.fromRGB(255, 209, 42),
	},
	TsinelasTrophy = {
		id = "TsinelasTrophy",
		name = "Champion Tsinelas",
		rarity = "Epic",
		setId = "StreetGames",
		basePhpPerMin = 22,
		silhouette = "Tsinelas",
		primaryColor = Color3.fromRGB(56, 189, 248),
		accentColor = Color3.fromRGB(255, 209, 42),
	},
	MiniJeepney = {
		id = "MiniJeepney",
		name = "Mini Jeepney",
		rarity = "Rare",
		setId = "FiestaIcons",
		basePhpPerMin = 15,
		silhouette = "Jeepney",
		primaryColor = Color3.fromRGB(239, 68, 68),
		accentColor = Color3.fromRGB(255, 209, 42),
	},
	GoldenSalakot = {
		id = "GoldenSalakot",
		name = "Golden Salakot",
		rarity = "Legendary",
		setId = "FiestaIcons",
		basePhpPerMin = 38,
		silhouette = "Salakot",
		primaryColor = Color3.fromRGB(255, 209, 42),
		accentColor = Color3.fromRGB(239, 68, 68),
	},
	GlowingParol = {
		id = "GlowingParol",
		name = "Glowing Parol",
		rarity = "Legendary",
		setId = "FiestaIcons",
		basePhpPerMin = 44,
		silhouette = "Parol",
		primaryColor = Color3.fromRGB(255, 224, 90),
		accentColor = Color3.fromRGB(56, 189, 248),
	},
	SilverCarabao = {
		id = "SilverCarabao",
		name = "Silver Carabao",
		rarity = "Epic",
		setId = "AlamatLegends",
		basePhpPerMin = 28,
		silhouette = "Carabao",
		primaryColor = Color3.fromRGB(198, 208, 218),
		accentColor = Color3.fromRGB(168, 85, 247),
	},
	MythicSarimanok = {
		id = "MythicSarimanok",
		name = "Mythic Sarimanok",
		rarity = "Mythic",
		setId = "AlamatLegends",
		basePhpPerMin = 78,
		silhouette = "Sarimanok",
		primaryColor = Color3.fromRGB(244, 63, 94),
		accentColor = Color3.fromRGB(255, 209, 42),
	},
	CelestialBakunawa = {
		id = "CelestialBakunawa",
		name = "Celestial Bakunawa",
		rarity = "Celestial",
		setId = "AlamatLegends",
		basePhpPerMin = 140,
		silhouette = "Bakunawa",
		primaryColor = Color3.fromRGB(45, 245, 216),
		accentColor = Color3.fromRGB(255, 255, 255),
	},
} :: { [TrophyId]: TrophyDef }

GameConfig.TrophyOrder = {
	"BambooSipa",
	"ClayBanga",
	"TsinelasTrophy",
	"MiniJeepney",
	"GoldenSalakot",
	"GlowingParol",
	"SilverCarabao",
	"MythicSarimanok",
	"CelestialBakunawa",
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

function GameConfig.getTrophyVariant(variantId: string): TrophyVariantDef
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
		summary = "Bamboo walls, nipa roof, wooden steps, 2 yard pedestals",
		accentColor = Color3.fromRGB(163, 190, 76),
	},
	{
		stage = 2,
		name = "Painted Concrete House",
		cost = 400,
		pedestalSlots = 4,
		basePhpPerMin = 10,
		summary = "Pastel walls, metal roof, tiled porch, flower boxes, 4 yard pedestals",
		accentColor = Color3.fromRGB(56, 189, 248),
	},
	{
		stage = 3,
		name = "2-Story Bahay na Bato",
		cost = 1200,
		pedestalSlots = 6,
		basePhpPerMin = 20,
		summary = "Stone lower level, timber upper floor, capiz windows, balcony, 6 yard pedestals",
		accentColor = Color3.fromRGB(255, 209, 42),
	},
	{
		stage = 4,
		name = "Fiesta Mansion",
		cost = 3000,
		pedestalSlots = 8,
		basePhpPerMin = 35,
		summary = "Decorated courtyard, grand balcony, glowing parols & banderitas, 8 yard pedestals",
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

	return {
		id = id,
		label = label,
		originPos = originPos,
		lookAtPos = lookAtPos,
		lotSize = DEFAULT_LOT_SIZE,
		spawnCFrame = spawnCFrame,
		homeReturnCFrame = homeReturnCFrame,
		trainerPos = trainerPos,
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

function GameConfig.getMaxRangeStuds(throwPower: number): number
	return math.clamp(35 + throwPower * 0.65, 35, 225)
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

return GameConfig
