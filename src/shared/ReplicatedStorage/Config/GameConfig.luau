--!strict
--[=[
	GameConfig.luau
	Shared configuration for the Barangay Fiesta Hub ("Laro ng Lahi").
	Defines Php currency, Rarity Tiers, scaled Living Barangay landmarks,
	Sari-Sari Store items, and the 4 traditional Filipino minigame zones.
]=]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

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
	setId: TrophySetId,
	basePhpPerMin: number,
	silhouette: string,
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
		modelParts = {
			{
				name = "LeadWasher",
				shape = "Cylinder",
				size = Vector3.new(0.28, 1.1, 1.1),
				offset = CFrame.new(0, 0.14, 0) * CFrame.Angles(0, 0, math.rad(90)),
				color = Color3.fromRGB(175, 182, 190),
				material = Enum.Material.Metal,
			},
			{
				name = "BambooRing",
				shape = "Cylinder",
				size = Vector3.new(0.22, 0.85, 0.85),
				offset = CFrame.new(0, 0.36, 0) * CFrame.Angles(0, 0, math.rad(90)),
				color = Color3.fromRGB(163, 190, 76),
				material = Enum.Material.Wood,
			},
			{
				name = "Stem",
				shape = "Cylinder",
				size = Vector3.new(1.1, 0.28, 0.28),
				offset = CFrame.new(0, 0.95, 0) * CFrame.Angles(0, 0, math.rad(90)),
				color = Color3.fromRGB(186, 206, 92),
				material = Enum.Material.Wood,
			},
			{
				name = "PlumeCenter",
				shape = "Block",
				size = Vector3.new(0.25, 1.2, 0.25),
				offset = CFrame.new(0, 1.95, 0),
				color = Color3.fromRGB(239, 68, 68),
				material = Enum.Material.SmoothPlastic,
			},
			{
				name = "PlumeLeft",
				shape = "Block",
				size = Vector3.new(0.22, 1.15, 0.45),
				offset = CFrame.new(-0.45, 1.85, 0) * CFrame.Angles(0, 0, math.rad(28)),
				color = Color3.fromRGB(255, 209, 42),
				material = Enum.Material.SmoothPlastic,
			},
			{
				name = "PlumeRight",
				shape = "Block",
				size = Vector3.new(0.22, 1.15, 0.45),
				offset = CFrame.new(0.45, 1.85, 0) * CFrame.Angles(0, 0, math.rad(-28)),
				color = Color3.fromRGB(56, 189, 248),
				material = Enum.Material.SmoothPlastic,
			},
			{
				name = "PlumeFront",
				shape = "Block",
				size = Vector3.new(0.45, 1.15, 0.22),
				offset = CFrame.new(0, 1.85, 0.45) * CFrame.Angles(math.rad(28), 0, 0),
				color = Color3.fromRGB(34, 197, 94),
				material = Enum.Material.SmoothPlastic,
			},
			{
				name = "PlumeBack",
				shape = "Block",
				size = Vector3.new(0.45, 1.15, 0.22),
				offset = CFrame.new(0, 1.85, -0.45) * CFrame.Angles(math.rad(-28), 0, 0),
				color = Color3.fromRGB(239, 68, 68),
				material = Enum.Material.SmoothPlastic,
			},
		},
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
		modelParts = {
			{
				name = "BaseRing",
				shape = "Cylinder",
				size = Vector3.new(0.32, 1.25, 1.25),
				offset = CFrame.new(0, 0.16, 0) * CFrame.Angles(0, 0, math.rad(90)),
				color = Color3.fromRGB(142, 68, 34),
				material = Enum.Material.Slate,
			},
			{
				name = "Belly",
				shape = "Ball",
				size = Vector3.new(2.1, 1.95, 2.1),
				offset = CFrame.new(0, 1.15, 0),
				color = Color3.fromRGB(194, 96, 46),
				material = Enum.Material.Sandstone,
			},
			{
				name = "GoldBand",
				shape = "Cylinder",
				size = Vector3.new(0.22, 2.08, 2.08),
				offset = CFrame.new(0, 1.35, 0) * CFrame.Angles(0, 0, math.rad(90)),
				color = Color3.fromRGB(255, 209, 42),
				material = Enum.Material.Metal,
			},
			{
				name = "Neck",
				shape = "Cylinder",
				size = Vector3.new(0.55, 1.05, 1.05),
				offset = CFrame.new(0, 2.15, 0) * CFrame.Angles(0, 0, math.rad(90)),
				color = Color3.fromRGB(182, 86, 40),
				material = Enum.Material.Sandstone,
			},
			{
				name = "LipRim",
				shape = "Cylinder",
				size = Vector3.new(0.22, 1.4, 1.4),
				offset = CFrame.new(0, 2.48, 0) * CFrame.Angles(0, 0, math.rad(90)),
				color = Color3.fromRGB(255, 209, 42),
				material = Enum.Material.Metal,
			},
			{
				name = "InnerVoid",
				shape = "Cylinder",
				size = Vector3.new(0.18, 0.92, 0.92),
				offset = CFrame.new(0, 2.52, 0) * CFrame.Angles(0, 0, math.rad(90)),
				color = Color3.fromRGB(48, 28, 18),
				material = Enum.Material.SmoothPlastic,
			},
		},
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
		modelParts = {
			{
				name = "StandBase",
				shape = "Cylinder",
				size = Vector3.new(0.3, 1.8, 1.8),
				offset = CFrame.new(0, 0.15, 0) * CFrame.Angles(0, 0, math.rad(90)),
				color = Color3.fromRGB(255, 209, 42),
				material = Enum.Material.Metal,
			},
			{
				name = "StandPost",
				shape = "Cylinder",
				size = Vector3.new(0.55, 0.42, 0.42),
				offset = CFrame.new(0, 0.55, 0) * CFrame.Angles(0, 0, math.rad(90)),
				color = Color3.fromRGB(232, 184, 34),
				material = Enum.Material.Metal,
			},
			{
				name = "Sole",
				shape = "Block",
				size = Vector3.new(1.15, 0.34, 2.55),
				offset = CFrame.new(0, 1.55, 0) * CFrame.Angles(math.rad(-18), 0, 0),
				color = Color3.fromRGB(56, 189, 248),
				material = Enum.Material.SmoothPlastic,
			},
			{
				name = "SoleTrim",
				shape = "Block",
				size = Vector3.new(1.2, 0.12, 2.6),
				offset = CFrame.new(0, 1.38, -0.05) * CFrame.Angles(math.rad(-18), 0, 0),
				color = Color3.fromRGB(248, 250, 252),
				material = Enum.Material.SmoothPlastic,
			},
			{
				name = "StrapLeft",
				shape = "Block",
				size = Vector3.new(0.2, 0.22, 1.15),
				offset = CFrame.new(-0.28, 1.85, -0.22) * CFrame.Angles(math.rad(-18), math.rad(28), math.rad(-16)),
				color = Color3.fromRGB(255, 209, 42),
				material = Enum.Material.SmoothPlastic,
			},
			{
				name = "StrapRight",
				shape = "Block",
				size = Vector3.new(0.2, 0.22, 1.15),
				offset = CFrame.new(0.28, 1.85, -0.22) * CFrame.Angles(math.rad(-18), math.rad(-28), math.rad(16)),
				color = Color3.fromRGB(255, 209, 42),
				material = Enum.Material.SmoothPlastic,
			},
			{
				name = "ToePost",
				shape = "Cylinder",
				size = Vector3.new(0.42, 0.2, 0.2),
				offset = CFrame.new(0, 1.72, -0.78) * CFrame.Angles(0, 0, math.rad(90)),
				color = Color3.fromRGB(255, 209, 42),
				material = Enum.Material.Metal,
			},
		},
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
		modelParts = {
			{
				name = "WheelFL",
				shape = "Cylinder",
				size = Vector3.new(0.26, 0.68, 0.68),
				offset = CFrame.new(-0.92, 0.34, -0.82),
				color = Color3.fromRGB(38, 38, 42),
				material = Enum.Material.SmoothPlastic,
			},
			{
				name = "WheelFR",
				shape = "Cylinder",
				size = Vector3.new(0.26, 0.68, 0.68),
				offset = CFrame.new(0.92, 0.34, -0.82),
				color = Color3.fromRGB(38, 38, 42),
				material = Enum.Material.SmoothPlastic,
			},
			{
				name = "WheelRL",
				shape = "Cylinder",
				size = Vector3.new(0.26, 0.68, 0.68),
				offset = CFrame.new(-0.92, 0.34, 0.85),
				color = Color3.fromRGB(38, 38, 42),
				material = Enum.Material.SmoothPlastic,
			},
			{
				name = "WheelRR",
				shape = "Cylinder",
				size = Vector3.new(0.26, 0.68, 0.68),
				offset = CFrame.new(0.92, 0.34, 0.85),
				color = Color3.fromRGB(38, 38, 42),
				material = Enum.Material.SmoothPlastic,
			},
			{
				name = "Chassis",
				shape = "Block",
				size = Vector3.new(1.7, 0.95, 2.55),
				offset = CFrame.new(0, 0.85, 0.15),
				color = Color3.fromRGB(239, 68, 68),
				material = Enum.Material.SmoothPlastic,
			},
			{
				name = "ChromeHood",
				shape = "Block",
				size = Vector3.new(1.45, 0.72, 0.85),
				offset = CFrame.new(0, 0.78, -1.35),
				color = Color3.fromRGB(225, 232, 240),
				material = Enum.Material.Metal,
			},
			{
				name = "Windshield",
				shape = "Block",
				size = Vector3.new(1.55, 0.55, 0.16),
				offset = CFrame.new(0, 1.48, -0.88) * CFrame.Angles(math.rad(-14), 0, 0),
				color = Color3.fromRGB(140, 215, 250),
				material = Enum.Material.Glass,
				transparency = 0.25,
			},
			{
				name = "Roof",
				shape = "Block",
				size = Vector3.new(1.78, 0.22, 2.45),
				offset = CFrame.new(0, 1.78, 0.22),
				color = Color3.fromRGB(255, 209, 42),
				material = Enum.Material.SmoothPlastic,
			},
			{
				name = "Headlights",
				shape = "Block",
				size = Vector3.new(1.3, 0.24, 0.12),
				offset = CFrame.new(0, 0.72, -1.8),
				color = Color3.fromRGB(255, 246, 180),
				material = Enum.Material.Neon,
				neon = true,
			},
		},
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
		modelParts = {
			{
				name = "StandBase",
				shape = "Cylinder",
				size = Vector3.new(0.28, 1.35, 1.35),
				offset = CFrame.new(0, 0.14, 0) * CFrame.Angles(0, 0, math.rad(90)),
				color = Color3.fromRGB(130, 84, 44),
				material = Enum.Material.Wood,
			},
			{
				name = "StandPost",
				shape = "Cylinder",
				size = Vector3.new(0.85, 0.34, 0.34),
				offset = CFrame.new(0, 0.68, 0) * CFrame.Angles(0, 0, math.rad(90)),
				color = Color3.fromRGB(150, 98, 52),
				material = Enum.Material.Wood,
			},
			{
				name = "BrimLower",
				shape = "Cylinder",
				size = Vector3.new(0.26, 2.9, 2.9),
				offset = CFrame.new(0, 1.18, 0) * CFrame.Angles(0, 0, math.rad(90)),
				color = Color3.fromRGB(255, 209, 42),
				material = Enum.Material.Metal,
			},
			{
				name = "CrownMid",
				shape = "Cylinder",
				size = Vector3.new(0.42, 2.05, 2.05),
				offset = CFrame.new(0, 1.52, 0) * CFrame.Angles(0, 0, math.rad(90)),
				color = Color3.fromRGB(245, 192, 32),
				material = Enum.Material.Metal,
			},
			{
				name = "RedRibbon",
				shape = "Cylinder",
				size = Vector3.new(0.2, 1.38, 1.38),
				offset = CFrame.new(0, 1.82, 0) * CFrame.Angles(0, 0, math.rad(90)),
				color = Color3.fromRGB(239, 68, 68),
				material = Enum.Material.SmoothPlastic,
			},
			{
				name = "CrownTop",
				shape = "Ball",
				size = Vector3.new(1.1, 0.85, 1.1),
				offset = CFrame.new(0, 2.05, 0),
				color = Color3.fromRGB(255, 218, 64),
				material = Enum.Material.Metal,
			},
			{
				name = "SpireFinial",
				shape = "Cylinder",
				size = Vector3.new(0.58, 0.24, 0.24),
				offset = CFrame.new(0, 2.55, 0) * CFrame.Angles(0, 0, math.rad(90)),
				color = Color3.fromRGB(255, 238, 130),
				material = Enum.Material.Neon,
				neon = true,
			},
		},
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
		modelParts = {
			{
				name = "StandBase",
				shape = "Cylinder",
				size = Vector3.new(0.3, 1.4, 1.4),
				offset = CFrame.new(0, 0.15, 0) * CFrame.Angles(0, 0, math.rad(90)),
				color = Color3.fromRGB(140, 92, 46),
				material = Enum.Material.Wood,
			},
			{
				name = "StandPost",
				shape = "Cylinder",
				size = Vector3.new(0.65, 0.24, 0.24),
				offset = CFrame.new(0, 0.6, 0) * CFrame.Angles(0, 0, math.rad(90)),
				color = Color3.fromRGB(163, 190, 76),
				material = Enum.Material.Wood,
			},
			{
				name = "StarCore",
				shape = "Ball",
				size = Vector3.new(1.15, 1.15, 0.55),
				offset = CFrame.new(0, 1.95, 0),
				color = Color3.fromRGB(255, 232, 110),
				material = Enum.Material.Neon,
				neon = true,
			},
			{
				name = "StarRayVertical",
				shape = "Block",
				size = Vector3.new(0.52, 2.35, 0.36),
				offset = CFrame.new(0, 1.95, 0),
				color = Color3.fromRGB(255, 215, 65),
				material = Enum.Material.Neon,
				neon = true,
			},
			{
				name = "StarRayDiag1",
				shape = "Block",
				size = Vector3.new(0.48, 2.25, 0.34),
				offset = CFrame.new(0, 1.95, 0) * CFrame.Angles(0, 0, math.rad(60)),
				color = Color3.fromRGB(56, 189, 248),
				material = Enum.Material.Neon,
				neon = true,
			},
			{
				name = "StarRayDiag2",
				shape = "Block",
				size = Vector3.new(0.48, 2.25, 0.34),
				offset = CFrame.new(0, 1.95, 0) * CFrame.Angles(0, 0, math.rad(-60)),
				color = Color3.fromRGB(239, 68, 68),
				material = Enum.Material.Neon,
				neon = true,
			},
			{
				name = "TasselLeft",
				shape = "Block",
				size = Vector3.new(0.22, 0.9, 0.14),
				offset = CFrame.new(-0.55, 0.72, 0) * CFrame.Angles(0, 0, math.rad(12)),
				color = Color3.fromRGB(255, 209, 42),
				material = Enum.Material.SmoothPlastic,
			},
			{
				name = "TasselRight",
				shape = "Block",
				size = Vector3.new(0.22, 0.9, 0.14),
				offset = CFrame.new(0.55, 0.72, 0) * CFrame.Angles(0, 0, math.rad(-12)),
				color = Color3.fromRGB(56, 189, 248),
				material = Enum.Material.SmoothPlastic,
			},
		},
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
		modelParts = {
			{
				name = "Plinth",
				shape = "Block",
				size = Vector3.new(1.7, 0.32, 2.5),
				offset = CFrame.new(0, 0.16, 0),
				color = Color3.fromRGB(74, 58, 98),
				material = Enum.Material.Marble,
			},
			{
				name = "LegFL",
				shape = "Block",
				size = Vector3.new(0.28, 0.7, 0.28),
				offset = CFrame.new(-0.42, 0.66, -0.68),
				color = Color3.fromRGB(184, 194, 206),
				material = Enum.Material.Metal,
			},
			{
				name = "LegFR",
				shape = "Block",
				size = Vector3.new(0.28, 0.7, 0.28),
				offset = CFrame.new(0.42, 0.66, -0.68),
				color = Color3.fromRGB(184, 194, 206),
				material = Enum.Material.Metal,
			},
			{
				name = "LegRL",
				shape = "Block",
				size = Vector3.new(0.28, 0.7, 0.28),
				offset = CFrame.new(-0.42, 0.66, 0.68),
				color = Color3.fromRGB(184, 194, 206),
				material = Enum.Material.Metal,
			},
			{
				name = "LegRR",
				shape = "Block",
				size = Vector3.new(0.28, 0.7, 0.28),
				offset = CFrame.new(0.42, 0.66, 0.68),
				color = Color3.fromRGB(184, 194, 206),
				material = Enum.Material.Metal,
			},
			{
				name = "Body",
				shape = "Block",
				size = Vector3.new(1.18, 0.92, 1.92),
				offset = CFrame.new(0, 1.32, 0),
				color = Color3.fromRGB(208, 218, 228),
				material = Enum.Material.Metal,
			},
			{
				name = "Head",
				shape = "Block",
				size = Vector3.new(0.76, 0.68, 0.82),
				offset = CFrame.new(0, 1.62, -1.18) * CFrame.Angles(math.rad(-12), 0, 0),
				color = Color3.fromRGB(218, 226, 236),
				material = Enum.Material.Metal,
			},
			{
				name = "HornLeft",
				shape = "Wedge",
				size = Vector3.new(0.22, 0.85, 0.28),
				offset = CFrame.new(-0.68, 2.02, -1.05) * CFrame.Angles(math.rad(15), math.rad(35), math.rad(42)),
				color = Color3.fromRGB(168, 85, 247),
				material = Enum.Material.Neon,
				neon = true,
			},
			{
				name = "HornRight",
				shape = "Wedge",
				size = Vector3.new(0.22, 0.85, 0.28),
				offset = CFrame.new(0.68, 2.02, -1.05) * CFrame.Angles(math.rad(15), math.rad(-35), math.rad(-42)),
				color = Color3.fromRGB(168, 85, 247),
				material = Enum.Material.Neon,
				neon = true,
			},
		},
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
		modelParts = {
			{
				name = "Pedestal",
				shape = "Cylinder",
				size = Vector3.new(0.36, 1.6, 1.6),
				offset = CFrame.new(0, 0.18, 0) * CFrame.Angles(0, 0, math.rad(90)),
				color = Color3.fromRGB(255, 209, 42),
				material = Enum.Material.Metal,
			},
			{
				name = "Legs",
				shape = "Block",
				size = Vector3.new(0.48, 0.62, 0.28),
				offset = CFrame.new(0, 0.65, 0),
				color = Color3.fromRGB(240, 190, 32),
				material = Enum.Material.Metal,
			},
			{
				name = "Body",
				shape = "Ball",
				size = Vector3.new(1.15, 1.05, 1.68),
				offset = CFrame.new(0, 1.38, 0),
				color = Color3.fromRGB(244, 63, 94),
				material = Enum.Material.SmoothPlastic,
			},
			{
				name = "NeckHead",
				shape = "Block",
				size = Vector3.new(0.5, 0.95, 0.56),
				offset = CFrame.new(0, 2.1, -0.68) * CFrame.Angles(math.rad(14), 0, 0),
				color = Color3.fromRGB(244, 63, 94),
				material = Enum.Material.SmoothPlastic,
			},
			{
				name = "Beak",
				shape = "Wedge",
				size = Vector3.new(0.24, 0.45, 0.26),
				offset = CFrame.new(0, 2.38, -1.12) * CFrame.Angles(math.rad(-90), 0, 0),
				color = Color3.fromRGB(255, 209, 42),
				material = Enum.Material.Metal,
			},
			{
				name = "CrownCrest",
				shape = "Wedge",
				size = Vector3.new(0.2, 0.58, 0.72),
				offset = CFrame.new(0, 2.74, -0.58),
				color = Color3.fromRGB(255, 224, 80),
				material = Enum.Material.Neon,
				neon = true,
			},
			{
				name = "WingLeft",
				shape = "Wedge",
				size = Vector3.new(0.24, 1.25, 1.35),
				offset = CFrame.new(-0.92, 1.68, 0.08) * CFrame.Angles(0, 0, math.rad(34)),
				color = Color3.fromRGB(56, 189, 248),
				material = Enum.Material.SmoothPlastic,
			},
			{
				name = "WingRight",
				shape = "Wedge",
				size = Vector3.new(0.24, 1.25, 1.35),
				offset = CFrame.new(0.92, 1.68, 0.08) * CFrame.Angles(0, 0, math.rad(-34)),
				color = Color3.fromRGB(255, 209, 42),
				material = Enum.Material.SmoothPlastic,
			},
			{
				name = "TailFan",
				shape = "Block",
				size = Vector3.new(1.35, 1.45, 0.22),
				offset = CFrame.new(0, 2.05, 1.05) * CFrame.Angles(math.rad(-38), 0, 0),
				color = Color3.fromRGB(255, 110, 130),
				material = Enum.Material.Neon,
				neon = true,
			},
		},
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
		modelParts = {
			{
				name = "MoonBase",
				shape = "Cylinder",
				size = Vector3.new(0.36, 2.1, 2.1),
				offset = CFrame.new(0, 0.18, 0) * CFrame.Angles(0, 0, math.rad(90)),
				color = Color3.fromRGB(24, 34, 64),
				material = Enum.Material.Marble,
			},
			{
				name = "CoilLower",
				shape = "Block",
				size = Vector3.new(1.65, 0.52, 0.62),
				offset = CFrame.new(0, 0.62, 0.35) * CFrame.Angles(0, math.rad(22), 0),
				color = Color3.fromRGB(45, 245, 216),
				material = Enum.Material.SmoothPlastic,
			},
			{
				name = "CoilMid",
				shape = "Block",
				size = Vector3.new(1.55, 0.48, 0.56),
				offset = CFrame.new(-0.45, 1.18, -0.25) * CFrame.Angles(math.rad(16), math.rad(-35), math.rad(18)),
				color = Color3.fromRGB(32, 210, 200),
				material = Enum.Material.SmoothPlastic,
			},
			{
				name = "CoilUpper",
				shape = "Block",
				size = Vector3.new(1.4, 0.46, 0.52),
				offset = CFrame.new(0.38, 1.78, -0.15) * CFrame.Angles(math.rad(-14), math.rad(32), math.rad(-18)),
				color = Color3.fromRGB(45, 245, 216),
				material = Enum.Material.SmoothPlastic,
			},
			{
				name = "DragonHead",
				shape = "Block",
				size = Vector3.new(0.76, 0.64, 1.05),
				offset = CFrame.new(0, 2.48, -0.55) * CFrame.Angles(math.rad(12), 0, 0),
				color = Color3.fromRGB(75, 255, 232),
				material = Enum.Material.Metal,
			},
			{
				name = "CrestFin",
				shape = "Wedge",
				size = Vector3.new(0.22, 0.58, 0.85),
				offset = CFrame.new(0, 2.95, -0.32),
				color = Color3.fromRGB(235, 255, 255),
				material = Enum.Material.Neon,
				neon = true,
			},
			{
				name = "LunarOrb",
				shape = "Ball",
				size = Vector3.new(0.88, 0.88, 0.88),
				offset = CFrame.new(0, 1.75, 0.42),
				color = Color3.fromRGB(255, 255, 240),
				material = Enum.Material.Neon,
				neon = true,
			},
			{
				name = "WingLeft",
				shape = "Wedge",
				size = Vector3.new(0.2, 1.15, 0.95),
				offset = CFrame.new(-1.05, 2.05, -0.25) * CFrame.Angles(0, 0, math.rad(40)),
				color = Color3.fromRGB(45, 245, 216),
				material = Enum.Material.Neon,
				neon = true,
			},
			{
				name = "WingRight",
				shape = "Wedge",
				size = Vector3.new(0.2, 1.15, 0.95),
				offset = CFrame.new(1.05, 2.05, -0.25) * CFrame.Angles(0, 0, math.rad(-40)),
				color = Color3.fromRGB(45, 245, 216),
				material = Enum.Material.Neon,
				neon = true,
			},
		},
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

local GOLDEN_TINT = Color3.fromRGB(255, 209, 42)
local GOLDEN_NEON_TINT = Color3.fromRGB(255, 224, 96)

function GameConfig.buildTrophyModel(trophyId: string, variantId: string?, scale: number?): Model
	local variantDef = GameConfig.getTrophyVariant(variantId or "Normal")
	local totalScale = variantDef.scale * (scale or 1)
	local isGolden = (variantId == "Golden")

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
					if isGolden then
						if desc.Material == Enum.Material.Neon then
							desc.Color = desc.Color:Lerp(GOLDEN_NEON_TINT, 0.65)
						else
							desc.Material = Enum.Material.Metal
							desc.Reflectance = 0.2
							desc.Color = desc.Color:Lerp(GOLDEN_TINT, 0.72)
						end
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
		part.CFrame = CFrame.new(scaledPos) * rotOnly
		part.Anchored = true
		part.CanCollide = false
		part.CanTouch = false
		part.CanQuery = false

		if isGolden then
			if spec.neon then
				part.Material = Enum.Material.Neon
				part.Color = spec.color:Lerp(GOLDEN_NEON_TINT, 0.65)
			else
				part.Material = Enum.Material.Metal
				part.Reflectance = 0.2
				part.Color = spec.color:Lerp(GOLDEN_TINT, 0.72)
			end
		else
			part.Material = if spec.neon then Enum.Material.Neon else spec.material
			part.Color = spec.color
		end

		if spec.transparency ~= nil then
			part.Transparency = spec.transparency
		end

		part.Parent = model
	end

	return model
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
		perkLabel = "2 Pedestals · Starter Home",
		summary = "Bamboo walls, nipa roof, wooden steps, 2 yard pedestals",
		accentColor = Color3.fromRGB(163, 190, 76),
	},
	{
		stage = 2,
		name = "Painted Concrete House",
		cost = 400,
		pedestalSlots = 4,
		basePhpPerMin = 10,
		incomeMult = 1.15,
		bonusRange = 0,
		trainMult = 1.15,
		luckBonus = 0,
		perkLabel = "4 Pedestals · +15% AFK Php & Train",
		summary = "Pastel walls, metal roof, tiled porch, flower boxes, 4 yard pedestals",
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
		perkLabel = "6 Pedestals · +35% Php & +15m Range",
		summary = "Stone lower level, timber upper floor, capiz windows, balcony, 6 yard pedestals",
		accentColor = Color3.fromRGB(255, 209, 42),
	},
	{
		stage = 4,
		name = "Fiesta Mansion",
		cost = 3000,
		pedestalSlots = 8,
		basePhpPerMin = 35,
		incomeMult = 1.65,
		bonusRange = 30,
		trainMult = 1.40,
		luckBonus = 0.10,
		perkLabel = "8 Pedestals · +65% Php & +10% Luck",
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
	local teleporterPos = (lotCF * CFrame.new(-10, 0.3, -44)).Position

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
	local baseRange = math.clamp(35 + throwPower * 0.65, 35, 225)
	return math.clamp(baseRange + (bonusRange or 0), 35, 255)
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
