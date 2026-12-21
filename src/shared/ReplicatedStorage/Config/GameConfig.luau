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

export type GachaCrateId =
	"CommonPalayok"
	| "GoldenPalayok"
	| "RoyalPalayok"
	| "MythicPalayok"
	| "CelestialPalayok"
export type TrophyVariantId = "Normal" | "Golden" | "Giant"
export type TrophySetId = "StreetGames" | "FiestaIcons" | "AlamatLegends"
export type TrophyId =
	-- Common (8)
	"BambooSipa"
	| "ClayBanga"
	| "TsinelasTrophy"
	| "SorbetesCone"
	| "KwekKwekSkewer"
	| "SumanWrap"
	| "TahoCup"
	| "ToyTrumpo"
	-- Rare (8)
	| "MiniJeepney"
	| "TricycleSidecar"
	| "WovenBilao"
	| "BambooAlkansiya"
	| "HaloHaloGoblet"
	| "BarongBust"
	| "PandesalBasket"
	| "SungkaBoard"
	-- Epic (8)
	| "GoldenSalakot"
	| "GlowingParol"
	| "LechonPlatter"
	| "VintaSailboat"
	| "KulintangGongs"
	| "TamarawHorn"
	| "ChocolateHills"
	| "MayonCrest"
	-- Legendary (8)
	| "SilverCarabao"
	| "RizalMonument"
	| "JeepneyCrown"
	| "SantoNinoStandard"
	| "BanaueTerraces"
	| "HigantesMask"
	| "AtiAtihanHeaddress"
	| "MorionesHelm"
	-- Mythic (8)
	| "MythicSarimanok"
	| "IbongAdarna"
	| "MakilingHarp"
	| "KapreLantern"
	| "TikbalangMane"
	| "SirenaTrident"
	| "BernabeGauntlet"
	| "BathalaSunDisc"
	-- Celestial (8)
	| "CelestialBakunawa"
	| "MayariMoonCrest"
	| "TalaCrown"
	| "ApolakiChariot"
	| "AmanSinayaOrb"
	| "HananPhoenix"
	| "AnitunStormIdol"
	| "BathalaThrone"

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
		oddsSummary = "Common 62% · Rare 28% · Epic 8% · Leg 2%",
		odds = {
			Common = 62,
			Rare = 28,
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
			Common = 18,
			Rare = 48,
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

GameConfig.Trophies = {
	-- ========================================================================
	-- COMMON (8): basePhpPerMin 6..35
	-- ========================================================================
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
			partSpec("LeadWasher", "Cylinder", Vector3.new(0.28, 1.1, 1.1), CFrame.new(0, 0.14, 0) * CYL_UP, Color3.fromRGB(175, 182, 190), Enum.Material.Metal),
			partSpec("BambooRing", "Cylinder", Vector3.new(0.22, 0.85, 0.85), CFrame.new(0, 0.36, 0) * CYL_UP, Color3.fromRGB(163, 190, 76), Enum.Material.Wood),
			partSpec("Stem", "Cylinder", Vector3.new(1.1, 0.28, 0.28), CFrame.new(0, 0.95, 0) * CYL_UP, Color3.fromRGB(186, 206, 92), Enum.Material.Wood),
			partSpec("PlumeCenter", "Block", Vector3.new(0.25, 1.2, 0.25), CFrame.new(0, 1.95, 0), Color3.fromRGB(239, 68, 68), Enum.Material.SmoothPlastic),
			partSpec("PlumeLeft", "Block", Vector3.new(0.22, 1.15, 0.45), CFrame.new(-0.45, 1.85, 0) * CFrame.Angles(0, 0, math.rad(28)), Color3.fromRGB(255, 209, 42), Enum.Material.SmoothPlastic),
			partSpec("PlumeRight", "Block", Vector3.new(0.22, 1.15, 0.45), CFrame.new(0.45, 1.85, 0) * CFrame.Angles(0, 0, math.rad(-28)), Color3.fromRGB(56, 189, 248), Enum.Material.SmoothPlastic),
			partSpec("PlumeFront", "Block", Vector3.new(0.45, 1.15, 0.22), CFrame.new(0, 1.85, 0.45) * CFrame.Angles(math.rad(28), 0, 0), Color3.fromRGB(34, 197, 94), Enum.Material.SmoothPlastic),
		},
	},
	ClayBanga = {
		id = "ClayBanga",
		name = "Clay Banga",
		rarity = "Common",
		setId = "StreetGames",
		basePhpPerMin = 10,
		silhouette = "Banga",
		primaryColor = Color3.fromRGB(194, 96, 46),
		accentColor = Color3.fromRGB(255, 209, 42),
		modelParts = {
			partSpec("BaseRing", "Cylinder", Vector3.new(0.32, 1.25, 1.25), CFrame.new(0, 0.16, 0) * CYL_UP, Color3.fromRGB(142, 68, 34), Enum.Material.Slate),
			partSpec("Belly", "Ball", Vector3.new(2.1, 1.95, 2.1), CFrame.new(0, 1.15, 0), Color3.fromRGB(194, 96, 46), Enum.Material.Sandstone),
			partSpec("GoldBand", "Cylinder", Vector3.new(0.22, 2.08, 2.08), CFrame.new(0, 1.35, 0) * CYL_UP, Color3.fromRGB(255, 209, 42), Enum.Material.Metal),
			partSpec("Neck", "Cylinder", Vector3.new(0.55, 1.05, 1.05), CFrame.new(0, 2.15, 0) * CYL_UP, Color3.fromRGB(182, 86, 40), Enum.Material.Sandstone),
			partSpec("LipRim", "Cylinder", Vector3.new(0.22, 1.4, 1.4), CFrame.new(0, 2.48, 0) * CYL_UP, Color3.fromRGB(255, 209, 42), Enum.Material.Metal),
			partSpec("InnerVoid", "Cylinder", Vector3.new(0.18, 0.92, 0.92), CFrame.new(0, 2.52, 0) * CYL_UP, Color3.fromRGB(48, 28, 18), Enum.Material.SmoothPlastic),
		},
	},
	TsinelasTrophy = {
		id = "TsinelasTrophy",
		name = "Rubber Tsinelas",
		rarity = "Common",
		setId = "StreetGames",
		basePhpPerMin = 14,
		silhouette = "Tsinelas",
		primaryColor = Color3.fromRGB(56, 189, 248),
		accentColor = Color3.fromRGB(255, 209, 42),
		modelParts = {
			partSpec("StandBase", "Cylinder", Vector3.new(0.3, 1.8, 1.8), CFrame.new(0, 0.15, 0) * CYL_UP, Color3.fromRGB(255, 209, 42), Enum.Material.Metal),
			partSpec("StandPost", "Cylinder", Vector3.new(0.55, 0.42, 0.42), CFrame.new(0, 0.55, 0) * CYL_UP, Color3.fromRGB(232, 184, 34), Enum.Material.Metal),
			partSpec("Sole", "Block", Vector3.new(1.15, 0.34, 2.55), CFrame.new(0, 1.55, 0) * CFrame.Angles(math.rad(-18), 0, 0), Color3.fromRGB(56, 189, 248), Enum.Material.SmoothPlastic),
			partSpec("SoleTrim", "Block", Vector3.new(1.2, 0.12, 2.6), CFrame.new(0, 1.38, -0.05) * CFrame.Angles(math.rad(-18), 0, 0), Color3.fromRGB(248, 250, 252), Enum.Material.SmoothPlastic),
			partSpec("StrapLeft", "Block", Vector3.new(0.2, 0.22, 1.15), CFrame.new(-0.28, 1.85, -0.22) * CFrame.Angles(math.rad(-18), math.rad(28), math.rad(-16)), Color3.fromRGB(255, 209, 42), Enum.Material.SmoothPlastic),
			partSpec("StrapRight", "Block", Vector3.new(0.2, 0.22, 1.15), CFrame.new(0.28, 1.85, -0.22) * CFrame.Angles(math.rad(-18), math.rad(-28), math.rad(16)), Color3.fromRGB(255, 209, 42), Enum.Material.SmoothPlastic),
			partSpec("ToePost", "Cylinder", Vector3.new(0.42, 0.2, 0.2), CFrame.new(0, 1.72, -0.78) * CYL_UP, Color3.fromRGB(255, 209, 42), Enum.Material.Metal),
		},
	},
	SorbetesCone = {
		id = "SorbetesCone",
		name = "Dirty Ice Cream Cone",
		rarity = "Common",
		setId = "StreetGames",
		basePhpPerMin = 18,
		silhouette = "Sorbetes",
		primaryColor = Color3.fromRGB(168, 85, 247),
		accentColor = Color3.fromRGB(255, 209, 42),
		modelParts = {
			partSpec("StandBase", "Cylinder", Vector3.new(0.24, 1.2, 1.2), CFrame.new(0, 0.12, 0) * CYL_UP, Color3.fromRGB(224, 174, 108), Enum.Material.Wood),
			partSpec("ConeLower", "Cylinder", Vector3.new(0.9, 0.65, 0.65), CFrame.new(0, 0.65, 0) * CYL_UP, Color3.fromRGB(218, 158, 84), Enum.Material.Sandstone),
			partSpec("ConeUpper", "Cylinder", Vector3.new(0.75, 1.15, 1.15), CFrame.new(0, 1.35, 0) * CYL_UP, Color3.fromRGB(232, 172, 96), Enum.Material.Sandstone),
			partSpec("ScoopUbe", "Ball", Vector3.new(1.18, 1.1, 1.18), CFrame.new(-0.22, 2.02, 0), Color3.fromRGB(154, 72, 224), Enum.Material.SmoothPlastic),
			partSpec("ScoopCheese", "Ball", Vector3.new(1.08, 1.02, 1.08), CFrame.new(0.32, 2.08, 0.15), Color3.fromRGB(255, 206, 62), Enum.Material.SmoothPlastic),
			partSpec("ScoopMango", "Ball", Vector3.new(0.95, 0.92, 0.95), CFrame.new(0.05, 2.62, -0.05), Color3.fromRGB(255, 158, 42), Enum.Material.SmoothPlastic),
		},
	},
	KwekKwekSkewer = {
		id = "KwekKwekSkewer",
		name = "Kwek-Kwek Skewer",
		rarity = "Common",
		setId = "StreetGames",
		basePhpPerMin = 22,
		silhouette = "KwekKwek",
		primaryColor = Color3.fromRGB(255, 114, 24),
		accentColor = Color3.fromRGB(218, 184, 118),
		modelParts = {
			partSpec("CupBase", "Cylinder", Vector3.new(0.75, 1.25, 1.25), CFrame.new(0, 0.38, 0) * CYL_UP, Color3.fromRGB(244, 240, 232), Enum.Material.SmoothPlastic),
			partSpec("SaucePool", "Cylinder", Vector3.new(0.14, 1.12, 1.12), CFrame.new(0, 0.72, 0) * CYL_UP, Color3.fromRGB(122, 54, 24), Enum.Material.Glass),
			partSpec("BambooStick", "Cylinder", Vector3.new(2.5, 0.14, 0.14), CFrame.new(0, 1.55, 0) * CYL_UP, Color3.fromRGB(216, 188, 112), Enum.Material.Wood),
			partSpec("Egg1", "Ball", Vector3.new(0.76, 0.72, 0.76), CFrame.new(0, 1.18, 0), Color3.fromRGB(255, 108, 20), Enum.Material.SmoothPlastic),
			partSpec("Egg2", "Ball", Vector3.new(0.78, 0.74, 0.78), CFrame.new(0, 1.82, 0), Color3.fromRGB(255, 124, 32), Enum.Material.SmoothPlastic),
			partSpec("Egg3", "Ball", Vector3.new(0.74, 0.7, 0.74), CFrame.new(0, 2.44, 0), Color3.fromRGB(255, 108, 20), Enum.Material.SmoothPlastic),
		},
	},
	SumanWrap = {
		id = "SumanWrap",
		name = "Suman Wrap",
		rarity = "Common",
		setId = "StreetGames",
		basePhpPerMin = 26,
		silhouette = "Suman",
		primaryColor = Color3.fromRGB(58, 152, 62),
		accentColor = Color3.fromRGB(228, 204, 134),
		modelParts = {
			partSpec("LeafPlate", "Cylinder", Vector3.new(0.18, 2.2, 2.2), CFrame.new(0, 0.09, 0) * CYL_UP, Color3.fromRGB(46, 132, 52), Enum.Material.Grass),
			partSpec("SumanBottom", "Block", Vector3.new(0.75, 0.55, 1.9), CFrame.new(-0.35, 0.45, 0) * CFrame.Angles(0, math.rad(10), 0), Color3.fromRGB(72, 168, 68), Enum.Material.Fabric),
			partSpec("SumanRight", "Block", Vector3.new(0.75, 0.55, 1.9), CFrame.new(0.42, 0.45, 0.06) * CFrame.Angles(0, math.rad(-8), 0), Color3.fromRGB(64, 154, 62), Enum.Material.Fabric),
			partSpec("SumanTop", "Block", Vector3.new(0.72, 0.52, 1.85), CFrame.new(0.04, 0.96, 0) * CFrame.Angles(0, math.rad(4), 0), Color3.fromRGB(84, 182, 76), Enum.Material.Fabric),
			partSpec("TieRibbon1", "Block", Vector3.new(0.78, 0.58, 0.16), CFrame.new(0.04, 0.96, -0.45), Color3.fromRGB(228, 204, 134), Enum.Material.Wood),
			partSpec("TieRibbon2", "Block", Vector3.new(0.78, 0.58, 0.16), CFrame.new(0.04, 0.96, 0.45), Color3.fromRGB(228, 204, 134), Enum.Material.Wood),
		},
	},
	TahoCup = {
		id = "TahoCup",
		name = "Taho Cup",
		rarity = "Common",
		setId = "StreetGames",
		basePhpPerMin = 30,
		silhouette = "Taho",
		primaryColor = Color3.fromRGB(248, 244, 232),
		accentColor = Color3.fromRGB(134, 72, 34),
		modelParts = {
			partSpec("CupBase", "Cylinder", Vector3.new(0.22, 1.15, 1.15), CFrame.new(0, 0.11, 0) * CYL_UP, Color3.fromRGB(235, 235, 240), Enum.Material.SmoothPlastic),
			partSpec("TofuLayer", "Cylinder", Vector3.new(1.35, 1.32, 1.32), CFrame.new(0, 0.88, 0) * CYL_UP, Color3.fromRGB(252, 246, 232), Enum.Material.SmoothPlastic),
			partSpec("ArnibalSyrup", "Cylinder", Vector3.new(0.42, 1.38, 1.38), CFrame.new(0, 1.68, 0) * CYL_UP, Color3.fromRGB(122, 62, 24), Enum.Material.Glass),
			partSpec("CupRim", "Cylinder", Vector3.new(0.18, 1.5, 1.5), CFrame.new(0, 1.92, 0) * CYL_UP, Color3.fromRGB(245, 245, 250), Enum.Material.SmoothPlastic),
			partSpec("SagoPearl1", "Ball", Vector3.new(0.32, 0.32, 0.32), CFrame.new(-0.28, 1.98, 0.18), Color3.fromRGB(52, 32, 20), Enum.Material.SmoothPlastic),
			partSpec("SagoPearl2", "Ball", Vector3.new(0.32, 0.32, 0.32), CFrame.new(0.24, 1.98, -0.14), Color3.fromRGB(52, 32, 20), Enum.Material.SmoothPlastic),
			partSpec("Straw", "Cylinder", Vector3.new(1.5, 0.18, 0.18), CFrame.new(0.32, 2.25, 0) * CFrame.Angles(0, 0, math.rad(72)), Color3.fromRGB(239, 68, 68), Enum.Material.SmoothPlastic),
		},
	},
	ToyTrumpo = {
		id = "ToyTrumpo",
		name = "Toy Trumpo",
		rarity = "Common",
		setId = "StreetGames",
		basePhpPerMin = 35,
		silhouette = "Trumpo",
		primaryColor = Color3.fromRGB(214, 148, 72),
		accentColor = Color3.fromRGB(239, 68, 68),
		modelParts = {
			partSpec("SpinBase", "Cylinder", Vector3.new(0.22, 1.35, 1.35), CFrame.new(0, 0.11, 0) * CYL_UP, Color3.fromRGB(168, 174, 182), Enum.Material.Slate),
			partSpec("NailTip", "Cylinder", Vector3.new(0.55, 0.2, 0.2), CFrame.new(0, 0.45, 0) * CYL_UP, Color3.fromRGB(208, 214, 222), Enum.Material.Metal),
			partSpec("LowerCone", "Cylinder", Vector3.new(0.65, 1.05, 1.05), CFrame.new(0, 1.0, 0) * CYL_UP, Color3.fromRGB(198, 134, 64), Enum.Material.Wood),
			partSpec("BellyWood", "Ball", Vector3.new(1.68, 1.25, 1.68), CFrame.new(0, 1.68, 0), Color3.fromRGB(220, 156, 78), Enum.Material.Wood),
			partSpec("RedStripe", "Cylinder", Vector3.new(0.24, 1.72, 1.72), CFrame.new(0, 1.72, 0) * CYL_UP, Color3.fromRGB(239, 68, 68), Enum.Material.SmoothPlastic),
			partSpec("TopKnob", "Cylinder", Vector3.new(0.45, 0.42, 0.42), CFrame.new(0, 2.38, 0) * CYL_UP, Color3.fromRGB(255, 209, 42), Enum.Material.Wood),
		},
	},

	-- ========================================================================
	-- RARE (8): basePhpPerMin 120..850
	-- ========================================================================
	MiniJeepney = {
		id = "MiniJeepney",
		name = "Mini Jeepney",
		rarity = "Rare",
		setId = "FiestaIcons",
		basePhpPerMin = 120,
		silhouette = "Jeepney",
		primaryColor = Color3.fromRGB(239, 68, 68),
		accentColor = Color3.fromRGB(255, 209, 42),
		modelParts = {
			partSpec("WheelFL", "Cylinder", Vector3.new(0.26, 0.68, 0.68), CFrame.new(-0.92, 0.34, -0.82), Color3.fromRGB(38, 38, 42), Enum.Material.SmoothPlastic),
			partSpec("WheelFR", "Cylinder", Vector3.new(0.26, 0.68, 0.68), CFrame.new(0.92, 0.34, -0.82), Color3.fromRGB(38, 38, 42), Enum.Material.SmoothPlastic),
			partSpec("WheelRL", "Cylinder", Vector3.new(0.26, 0.68, 0.68), CFrame.new(-0.92, 0.34, 0.85), Color3.fromRGB(38, 38, 42), Enum.Material.SmoothPlastic),
			partSpec("WheelRR", "Cylinder", Vector3.new(0.26, 0.68, 0.68), CFrame.new(0.92, 0.34, 0.85), Color3.fromRGB(38, 38, 42), Enum.Material.SmoothPlastic),
			partSpec("Chassis", "Block", Vector3.new(1.7, 0.95, 2.55), CFrame.new(0, 0.85, 0.15), Color3.fromRGB(239, 68, 68), Enum.Material.SmoothPlastic),
			partSpec("ChromeHood", "Block", Vector3.new(1.45, 0.72, 0.85), CFrame.new(0, 0.78, -1.35), Color3.fromRGB(225, 232, 240), Enum.Material.Metal),
			partSpec("Windshield", "Block", Vector3.new(1.55, 0.55, 0.16), CFrame.new(0, 1.48, -0.88) * CFrame.Angles(math.rad(-14), 0, 0), Color3.fromRGB(140, 215, 250), Enum.Material.Glass, 0.25),
			partSpec("Roof", "Block", Vector3.new(1.78, 0.22, 2.45), CFrame.new(0, 1.78, 0.22), Color3.fromRGB(255, 209, 42), Enum.Material.SmoothPlastic),
		},
	},
	TricycleSidecar = {
		id = "TricycleSidecar",
		name = "Tricycle Sidecar",
		rarity = "Rare",
		setId = "FiestaIcons",
		basePhpPerMin = 180,
		silhouette = "Tricycle",
		primaryColor = Color3.fromRGB(56, 189, 248),
		accentColor = Color3.fromRGB(255, 209, 42),
		modelParts = {
			partSpec("BikeWheelF", "Cylinder", Vector3.new(0.24, 0.72, 0.72), CFrame.new(-0.75, 0.36, -0.85), Color3.fromRGB(36, 36, 42), Enum.Material.SmoothPlastic),
			partSpec("BikeWheelR", "Cylinder", Vector3.new(0.24, 0.72, 0.72), CFrame.new(-0.75, 0.36, 0.85), Color3.fromRGB(36, 36, 42), Enum.Material.SmoothPlastic),
			partSpec("SideWheel", "Cylinder", Vector3.new(0.24, 0.68, 0.68), CFrame.new(1.02, 0.34, 0.35), Color3.fromRGB(36, 36, 42), Enum.Material.SmoothPlastic),
			partSpec("MotoFrame", "Block", Vector3.new(0.52, 0.75, 1.85), CFrame.new(-0.75, 0.82, 0), Color3.fromRGB(239, 68, 68), Enum.Material.Metal),
			partSpec("SidecarCab", "Block", Vector3.new(1.32, 1.05, 1.78), CFrame.new(0.32, 0.92, 0.12), Color3.fromRGB(56, 189, 248), Enum.Material.SmoothPlastic),
			partSpec("CanopyRoof", "Block", Vector3.new(2.15, 0.18, 1.95), CFrame.new(-0.08, 1.92, 0.05), Color3.fromRGB(255, 209, 42), Enum.Material.SmoothPlastic),
			partSpec("Headlight", "Ball", Vector3.new(0.34, 0.34, 0.34), CFrame.new(-0.75, 1.15, -1.02), Color3.fromRGB(255, 244, 175), Enum.Material.Neon, nil, true),
		},
	},
	WovenBilao = {
		id = "WovenBilao",
		name = "Woven Bilao",
		rarity = "Rare",
		setId = "FiestaIcons",
		basePhpPerMin = 260,
		silhouette = "Bilao",
		primaryColor = Color3.fromRGB(208, 168, 92),
		accentColor = Color3.fromRGB(58, 162, 68),
		modelParts = {
			partSpec("StandBase", "Cylinder", Vector3.new(0.26, 1.35, 1.35), CFrame.new(0, 0.13, 0) * CYL_UP, Color3.fromRGB(142, 92, 46), Enum.Material.Wood),
			partSpec("TrayDisc", "Cylinder", Vector3.new(0.24, 2.35, 2.35), CFrame.new(0, 1.38, 0) * CFrame.Angles(math.rad(-25), 0, math.rad(90)), Color3.fromRGB(214, 174, 96), Enum.Material.WoodPlanks),
			partSpec("TrayRim", "Cylinder", Vector3.new(0.32, 2.48, 2.48), CFrame.new(0, 1.38, 0.06) * CFrame.Angles(math.rad(-25), 0, math.rad(90)), Color3.fromRGB(168, 122, 58), Enum.Material.Wood),
			partSpec("BananaLeaf", "Cylinder", Vector3.new(0.14, 1.95, 1.95), CFrame.new(0, 1.44, -0.05) * CFrame.Angles(math.rad(-25), 0, math.rad(90)), Color3.fromRGB(52, 154, 62), Enum.Material.Grass),
			partSpec("PancitMound", "Ball", Vector3.new(1.45, 0.72, 1.45), CFrame.new(0, 1.56, -0.14), Color3.fromRGB(238, 186, 84), Enum.Material.SmoothPlastic),
			partSpec("Kalamansi1", "Ball", Vector3.new(0.36, 0.36, 0.36), CFrame.new(-0.45, 1.75, -0.35), Color3.fromRGB(34, 197, 94), Enum.Material.SmoothPlastic),
		},
	},
	BambooAlkansiya = {
		id = "BambooAlkansiya",
		name = "Bamboo Alkansiya",
		rarity = "Rare",
		setId = "StreetGames",
		basePhpPerMin = 350,
		silhouette = "Alkansiya",
		primaryColor = Color3.fromRGB(163, 190, 76),
		accentColor = Color3.fromRGB(255, 209, 42),
		modelParts = {
			partSpec("BottomNode", "Cylinder", Vector3.new(0.28, 1.38, 1.38), CFrame.new(0, 0.14, 0) * CYL_UP, Color3.fromRGB(132, 158, 56), Enum.Material.Wood),
			partSpec("BambooBody", "Cylinder", Vector3.new(2.05, 1.24, 1.24), CFrame.new(0, 1.25, 0) * CYL_UP, Color3.fromRGB(168, 196, 82), Enum.Material.Wood),
			partSpec("MidNode", "Cylinder", Vector3.new(0.18, 1.34, 1.34), CFrame.new(0, 1.25, 0) * CYL_UP, Color3.fromRGB(138, 164, 60), Enum.Material.Wood),
			partSpec("TopNode", "Cylinder", Vector3.new(0.28, 1.38, 1.38), CFrame.new(0, 2.34, 0) * CYL_UP, Color3.fromRGB(132, 158, 56), Enum.Material.Wood),
			partSpec("CoinSlot", "Block", Vector3.new(0.65, 0.14, 0.16), CFrame.new(0, 2.48, 0), Color3.fromRGB(28, 24, 20), Enum.Material.SmoothPlastic),
			partSpec("GoldCoin", "Cylinder", Vector3.new(0.12, 0.62, 0.62), CFrame.new(0, 2.75, 0), Color3.fromRGB(255, 209, 42), Enum.Material.Metal),
		},
	},
	HaloHaloGoblet = {
		id = "HaloHaloGoblet",
		name = "Halo-Halo Goblet",
		rarity = "Rare",
		setId = "FiestaIcons",
		basePhpPerMin = 460,
		silhouette = "HaloHalo",
		primaryColor = Color3.fromRGB(186, 98, 255),
		accentColor = Color3.fromRGB(255, 209, 42),
		modelParts = {
			partSpec("GobletFoot", "Cylinder", Vector3.new(0.24, 1.25, 1.25), CFrame.new(0, 0.12, 0) * CYL_UP, Color3.fromRGB(215, 240, 255), Enum.Material.Glass, 0.25),
			partSpec("GobletStem", "Cylinder", Vector3.new(0.55, 0.34, 0.34), CFrame.new(0, 0.5, 0) * CYL_UP, Color3.fromRGB(215, 240, 255), Enum.Material.Glass, 0.25),
			partSpec("GlassCup", "Cylinder", Vector3.new(1.25, 1.38, 1.38), CFrame.new(0, 1.38, 0) * CYL_UP, Color3.fromRGB(224, 244, 255), Enum.Material.Glass, 0.3),
			partSpec("ShavedIce", "Ball", Vector3.new(1.38, 1.15, 1.38), CFrame.new(0, 2.02, 0), Color3.fromRGB(246, 248, 255), Enum.Material.SmoothPlastic),
			partSpec("UbeScoop", "Ball", Vector3.new(0.86, 0.78, 0.86), CFrame.new(-0.18, 2.58, 0), Color3.fromRGB(154, 72, 232), Enum.Material.SmoothPlastic),
			partSpec("LecheFlan", "Block", Vector3.new(0.62, 0.34, 0.45), CFrame.new(0.32, 2.52, 0.12) * CFrame.Angles(0, math.rad(18), math.rad(-14)), Color3.fromRGB(255, 198, 52), Enum.Material.SmoothPlastic),
			partSpec("LongSpoon", "Block", Vector3.new(0.14, 1.65, 0.12), CFrame.new(0.45, 2.45, -0.15) * CFrame.Angles(0, 0, math.rad(-20)), Color3.fromRGB(222, 228, 236), Enum.Material.Metal),
		},
	},
	BarongBust = {
		id = "BarongBust",
		name = "Barong Tagalog Bust",
		rarity = "Rare",
		setId = "FiestaIcons",
		basePhpPerMin = 580,
		silhouette = "Barong",
		primaryColor = Color3.fromRGB(252, 245, 224),
		accentColor = Color3.fromRGB(255, 209, 42),
		modelParts = {
			partSpec("StandBase", "Cylinder", Vector3.new(0.28, 1.35, 1.35), CFrame.new(0, 0.14, 0) * CYL_UP, Color3.fromRGB(118, 74, 38), Enum.Material.Wood),
			partSpec("StandPost", "Cylinder", Vector3.new(0.65, 0.28, 0.28), CFrame.new(0, 0.6, 0) * CYL_UP, Color3.fromRGB(142, 92, 48), Enum.Material.Wood),
			partSpec("Torso", "Block", Vector3.new(1.55, 1.48, 0.78), CFrame.new(0, 1.62, 0), Color3.fromRGB(252, 245, 224), Enum.Material.Fabric),
			partSpec("EmbroideryPanel", "Block", Vector3.new(0.68, 1.18, 0.84), CFrame.new(0, 1.66, -0.02), Color3.fromRGB(244, 212, 128), Enum.Material.SmoothPlastic),
			partSpec("Collar", "Cylinder", Vector3.new(0.32, 0.72, 0.72), CFrame.new(0, 2.46, 0) * CYL_UP, Color3.fromRGB(255, 250, 235), Enum.Material.Fabric),
			partSpec("ShoulderTrim", "Block", Vector3.new(1.75, 0.24, 0.82), CFrame.new(0, 2.26, 0), Color3.fromRGB(246, 236, 206), Enum.Material.Fabric),
		},
	},
	PandesalBasket = {
		id = "PandesalBasket",
		name = "Pandesal Basket",
		rarity = "Rare",
		setId = "StreetGames",
		basePhpPerMin = 710,
		silhouette = "Pandesal",
		primaryColor = Color3.fromRGB(214, 146, 68),
		accentColor = Color3.fromRGB(168, 114, 52),
		modelParts = {
			partSpec("BasketBase", "Cylinder", Vector3.new(0.85, 1.95, 1.95), CFrame.new(0, 0.43, 0) * CYL_UP, Color3.fromRGB(168, 112, 52), Enum.Material.WoodPlanks),
			partSpec("BasketRim", "Cylinder", Vector3.new(0.24, 2.15, 2.15), CFrame.new(0, 0.88, 0) * CYL_UP, Color3.fromRGB(196, 138, 68), Enum.Material.Wood),
			partSpec("Bun1", "Ball", Vector3.new(0.76, 0.56, 0.76), CFrame.new(-0.42, 1.05, 0.25), Color3.fromRGB(224, 158, 82), Enum.Material.Sandstone),
			partSpec("Bun2", "Ball", Vector3.new(0.76, 0.56, 0.76), CFrame.new(0.42, 1.05, 0.2), Color3.fromRGB(214, 144, 68), Enum.Material.Sandstone),
			partSpec("Bun3", "Ball", Vector3.new(0.78, 0.58, 0.78), CFrame.new(0, 1.08, -0.4), Color3.fromRGB(228, 162, 86), Enum.Material.Sandstone),
			partSpec("BunTop", "Ball", Vector3.new(0.82, 0.62, 0.82), CFrame.new(0, 1.48, 0), Color3.fromRGB(234, 170, 92), Enum.Material.Sandstone),
		},
	},
	SungkaBoard = {
		id = "SungkaBoard",
		name = "Sungka Board",
		rarity = "Rare",
		setId = "StreetGames",
		basePhpPerMin = 850,
		silhouette = "Sungka",
		primaryColor = Color3.fromRGB(142, 82, 42),
		accentColor = Color3.fromRGB(248, 240, 224),
		modelParts = {
			partSpec("StandFoot", "Block", Vector3.new(1.2, 0.34, 1.6), CFrame.new(0, 0.17, 0), Color3.fromRGB(96, 54, 28), Enum.Material.Wood),
			partSpec("BoatBody", "Block", Vector3.new(1.15, 0.45, 2.75), CFrame.new(0, 0.58, 0), Color3.fromRGB(148, 86, 44), Enum.Material.Wood),
			partSpec("HeadLeft", "Ball", Vector3.new(0.92, 0.55, 0.72), CFrame.new(0, 0.68, -1.45), Color3.fromRGB(168, 102, 54), Enum.Material.Wood),
			partSpec("HeadRight", "Ball", Vector3.new(0.92, 0.55, 0.72), CFrame.new(0, 0.68, 1.45), Color3.fromRGB(168, 102, 54), Enum.Material.Wood),
			partSpec("ShellPile1", "Ball", Vector3.new(0.32, 0.24, 0.32), CFrame.new(-0.24, 0.88, -0.45), Color3.fromRGB(248, 242, 228), Enum.Material.Marble),
			partSpec("ShellPile2", "Ball", Vector3.new(0.32, 0.24, 0.32), CFrame.new(0.24, 0.88, 0.45), Color3.fromRGB(248, 242, 228), Enum.Material.Marble),
		},
	},

	-- ========================================================================
	-- EPIC (8): basePhpPerMin 4500..35000
	-- ========================================================================
	GoldenSalakot = {
		id = "GoldenSalakot",
		name = "Golden Salakot",
		rarity = "Epic",
		setId = "FiestaIcons",
		basePhpPerMin = 4500,
		silhouette = "Salakot",
		primaryColor = Color3.fromRGB(255, 209, 42),
		accentColor = Color3.fromRGB(239, 68, 68),
		modelParts = {
			partSpec("StandBase", "Cylinder", Vector3.new(0.28, 1.35, 1.35), CFrame.new(0, 0.14, 0) * CYL_UP, Color3.fromRGB(130, 84, 44), Enum.Material.Wood),
			partSpec("StandPost", "Cylinder", Vector3.new(0.85, 0.34, 0.34), CFrame.new(0, 0.68, 0) * CYL_UP, Color3.fromRGB(150, 98, 52), Enum.Material.Wood),
			partSpec("BrimLower", "Cylinder", Vector3.new(0.26, 2.9, 2.9), CFrame.new(0, 1.18, 0) * CYL_UP, Color3.fromRGB(255, 209, 42), Enum.Material.Metal),
			partSpec("CrownMid", "Cylinder", Vector3.new(0.42, 2.05, 2.05), CFrame.new(0, 1.52, 0) * CYL_UP, Color3.fromRGB(245, 192, 32), Enum.Material.Metal),
			partSpec("RedRibbon", "Cylinder", Vector3.new(0.2, 1.38, 1.38), CFrame.new(0, 1.82, 0) * CYL_UP, Color3.fromRGB(239, 68, 68), Enum.Material.SmoothPlastic),
			partSpec("CrownTop", "Ball", Vector3.new(1.1, 0.85, 1.1), CFrame.new(0, 2.05, 0), Color3.fromRGB(255, 218, 64), Enum.Material.Metal),
			partSpec("SpireFinial", "Cylinder", Vector3.new(0.58, 0.24, 0.24), CFrame.new(0, 2.55, 0) * CYL_UP, Color3.fromRGB(255, 238, 130), Enum.Material.Neon, nil, true),
		},
	},
	GlowingParol = {
		id = "GlowingParol",
		name = "Glowing Star Parol",
		rarity = "Epic",
		setId = "FiestaIcons",
		basePhpPerMin = 7000,
		silhouette = "Parol",
		primaryColor = Color3.fromRGB(255, 224, 90),
		accentColor = Color3.fromRGB(56, 189, 248),
		modelParts = {
			partSpec("StandBase", "Cylinder", Vector3.new(0.3, 1.4, 1.4), CFrame.new(0, 0.15, 0) * CYL_UP, Color3.fromRGB(140, 92, 46), Enum.Material.Wood),
			partSpec("StandPost", "Cylinder", Vector3.new(0.65, 0.24, 0.24), CFrame.new(0, 0.6, 0) * CYL_UP, Color3.fromRGB(163, 190, 76), Enum.Material.Wood),
			partSpec("StarCore", "Ball", Vector3.new(1.15, 1.15, 0.55), CFrame.new(0, 1.95, 0), Color3.fromRGB(255, 232, 110), Enum.Material.Neon, nil, true),
			partSpec("StarRayVertical", "Block", Vector3.new(0.52, 2.35, 0.36), CFrame.new(0, 1.95, 0), Color3.fromRGB(255, 215, 65), Enum.Material.Neon, nil, true),
			partSpec("StarRayDiag1", "Block", Vector3.new(0.48, 2.25, 0.34), CFrame.new(0, 1.95, 0) * CFrame.Angles(0, 0, math.rad(60)), Color3.fromRGB(56, 189, 248), Enum.Material.Neon, nil, true),
			partSpec("StarRayDiag2", "Block", Vector3.new(0.48, 2.25, 0.34), CFrame.new(0, 1.95, 0) * CFrame.Angles(0, 0, math.rad(-60)), Color3.fromRGB(239, 68, 68), Enum.Material.Neon, nil, true),
			partSpec("TasselLeft", "Block", Vector3.new(0.22, 0.9, 0.14), CFrame.new(-0.55, 0.72, 0) * CFrame.Angles(0, 0, math.rad(12)), Color3.fromRGB(255, 209, 42), Enum.Material.SmoothPlastic),
			partSpec("TasselRight", "Block", Vector3.new(0.22, 0.9, 0.14), CFrame.new(0.55, 0.72, 0) * CFrame.Angles(0, 0, math.rad(-12)), Color3.fromRGB(56, 189, 248), Enum.Material.SmoothPlastic),
		},
	},
	LechonPlatter = {
		id = "LechonPlatter",
		name = "Lechon Fiesta Platter",
		rarity = "Epic",
		setId = "FiestaIcons",
		basePhpPerMin = 10500,
		silhouette = "Lechon",
		primaryColor = Color3.fromRGB(196, 86, 28),
		accentColor = Color3.fromRGB(255, 209, 42),
		modelParts = {
			partSpec("SilverPlatter", "Cylinder", Vector3.new(0.24, 2.55, 2.55), CFrame.new(0, 0.12, 0) * CYL_UP, Color3.fromRGB(224, 232, 240), Enum.Material.Metal),
			partSpec("LeafBed", "Cylinder", Vector3.new(0.14, 2.2, 2.2), CFrame.new(0, 0.28, 0) * CYL_UP, Color3.fromRGB(48, 152, 62), Enum.Material.Grass),
			partSpec("RoastBody", "Ball", Vector3.new(1.38, 1.05, 1.95), CFrame.new(0, 0.88, 0.08), Color3.fromRGB(196, 86, 28), Enum.Material.SmoothPlastic),
			partSpec("RoastHead", "Ball", Vector3.new(0.82, 0.74, 0.86), CFrame.new(0, 0.94, -0.95), Color3.fromRGB(208, 96, 34), Enum.Material.SmoothPlastic),
			partSpec("AppleGarnish", "Ball", Vector3.new(0.36, 0.36, 0.36), CFrame.new(0, 0.88, -1.42), Color3.fromRGB(239, 68, 68), Enum.Material.SmoothPlastic),
			partSpec("GoldSpit", "Cylinder", Vector3.new(2.8, 0.14, 0.14), CFrame.new(0, 0.88, 0) * CFrame.Angles(0, math.rad(90), 0), Color3.fromRGB(255, 209, 42), Enum.Material.Metal),
		},
	},
	VintaSailboat = {
		id = "VintaSailboat",
		name = "Vinta Sailboat",
		rarity = "Epic",
		setId = "FiestaIcons",
		basePhpPerMin = 14500,
		silhouette = "Vinta",
		primaryColor = Color3.fromRGB(239, 68, 68),
		accentColor = Color3.fromRGB(56, 189, 248),
		modelParts = {
			partSpec("WaveBase", "Block", Vector3.new(1.85, 0.24, 2.55), CFrame.new(0, 0.12, 0), Color3.fromRGB(38, 158, 224), Enum.Material.Glass, 0.2),
			partSpec("Hull", "Block", Vector3.new(0.75, 0.45, 2.35), CFrame.new(0, 0.44, 0), Color3.fromRGB(142, 86, 44), Enum.Material.Wood),
			partSpec("OutriggerLeft", "Cylinder", Vector3.new(2.05, 0.16, 0.16), CFrame.new(-0.88, 0.36, 0) * CFrame.Angles(0, math.rad(90), 0), Color3.fromRGB(186, 162, 92), Enum.Material.Wood),
			partSpec("OutriggerRight", "Cylinder", Vector3.new(2.05, 0.16, 0.16), CFrame.new(0.88, 0.36, 0) * CFrame.Angles(0, math.rad(90), 0), Color3.fromRGB(186, 162, 92), Enum.Material.Wood),
			partSpec("Mast", "Cylinder", Vector3.new(2.25, 0.14, 0.14), CFrame.new(0, 1.55, -0.1) * CYL_UP, Color3.fromRGB(168, 118, 62), Enum.Material.Wood),
			partSpec("SailStripe1", "Block", Vector3.new(0.14, 0.65, 1.65), CFrame.new(0, 1.25, 0.12), Color3.fromRGB(239, 68, 68), Enum.Material.Fabric),
			partSpec("SailStripe2", "Block", Vector3.new(0.14, 0.58, 1.55), CFrame.new(0, 1.85, 0.12), Color3.fromRGB(255, 209, 42), Enum.Material.Fabric),
			partSpec("SailStripe3", "Block", Vector3.new(0.14, 0.52, 1.42), CFrame.new(0, 2.38, 0.12), Color3.fromRGB(168, 85, 247), Enum.Material.Fabric),
		},
	},
	KulintangGongs = {
		id = "KulintangGongs",
		name = "Kulintang Gong Set",
		rarity = "Epic",
		setId = "FiestaIcons",
		basePhpPerMin = 19000,
		silhouette = "Kulintang",
		primaryColor = Color3.fromRGB(238, 184, 48),
		accentColor = Color3.fromRGB(168, 85, 247),
		modelParts = {
			partSpec("RackFrame", "Block", Vector3.new(2.55, 0.62, 0.95), CFrame.new(0, 0.31, 0), Color3.fromRGB(118, 42, 34), Enum.Material.Wood),
			partSpec("GoldTrim", "Block", Vector3.new(2.62, 0.16, 1.02), CFrame.new(0, 0.62, 0), Color3.fromRGB(255, 209, 42), Enum.Material.Metal),
			partSpec("Gong1", "Cylinder", Vector3.new(0.45, 0.68, 0.68), CFrame.new(-0.85, 0.92, 0) * CYL_UP, Color3.fromRGB(236, 178, 42), Enum.Material.Metal),
			partSpec("Gong2", "Cylinder", Vector3.new(0.42, 0.62, 0.62), CFrame.new(-0.28, 0.9, 0) * CYL_UP, Color3.fromRGB(246, 192, 54), Enum.Material.Metal),
			partSpec("Gong3", "Cylinder", Vector3.new(0.38, 0.56, 0.56), CFrame.new(0.28, 0.88, 0) * CYL_UP, Color3.fromRGB(236, 178, 42), Enum.Material.Metal),
			partSpec("Gong4", "Cylinder", Vector3.new(0.34, 0.5, 0.5), CFrame.new(0.82, 0.86, 0) * CYL_UP, Color3.fromRGB(246, 192, 54), Enum.Material.Metal),
			partSpec("BossGlow", "Ball", Vector3.new(0.28, 0.22, 0.28), CFrame.new(-0.85, 1.18, 0), Color3.fromRGB(255, 232, 118), Enum.Material.Neon, nil, true),
		},
	},
	TamarawHorn = {
		id = "TamarawHorn",
		name = "Tamaraw Horn Trophy",
		rarity = "Epic",
		setId = "AlamatLegends",
		basePhpPerMin = 24000,
		silhouette = "Tamaraw",
		primaryColor = Color3.fromRGB(68, 62, 74),
		accentColor = Color3.fromRGB(168, 85, 247),
		modelParts = {
			partSpec("Plinth", "Block", Vector3.new(1.75, 0.34, 1.55), CFrame.new(0, 0.17, 0), Color3.fromRGB(72, 46, 30), Enum.Material.Wood),
			partSpec("MountPost", "Cylinder", Vector3.new(0.75, 0.42, 0.42), CFrame.new(0, 0.68, 0) * CYL_UP, Color3.fromRGB(238, 192, 56), Enum.Material.Metal),
			partSpec("SkullShield", "Block", Vector3.new(1.05, 1.12, 0.72), CFrame.new(0, 1.38, 0), Color3.fromRGB(58, 54, 64), Enum.Material.Slate),
			partSpec("HornLeft", "Wedge", Vector3.new(0.32, 1.35, 0.38), CFrame.new(-0.68, 2.08, -0.05) * CFrame.Angles(0, 0, math.rad(28)), Color3.fromRGB(224, 214, 194), Enum.Material.Marble),
			partSpec("HornRight", "Wedge", Vector3.new(0.32, 1.35, 0.38), CFrame.new(0.68, 2.08, -0.05) * CFrame.Angles(0, 0, math.rad(-28)), Color3.fromRGB(224, 214, 194), Enum.Material.Marble),
			partSpec("CrestGem", "Ball", Vector3.new(0.36, 0.36, 0.36), CFrame.new(0, 1.62, -0.38), Color3.fromRGB(168, 85, 247), Enum.Material.Neon, nil, true),
		},
	},
	ChocolateHills = {
		id = "ChocolateHills",
		name = "Chocolate Hills Diorama",
		rarity = "Epic",
		setId = "FiestaIcons",
		basePhpPerMin = 29500,
		silhouette = "ChocolateHills",
		primaryColor = Color3.fromRGB(134, 86, 46),
		accentColor = Color3.fromRGB(52, 168, 72),
		modelParts = {
			partSpec("DioramaBase", "Cylinder", Vector3.new(0.32, 2.6, 2.6), CFrame.new(0, 0.16, 0) * CYL_UP, Color3.fromRGB(54, 146, 62), Enum.Material.Grass),
			partSpec("GoldRim", "Cylinder", Vector3.new(0.18, 2.68, 2.68), CFrame.new(0, 0.09, 0) * CYL_UP, Color3.fromRGB(255, 209, 42), Enum.Material.Metal),
			partSpec("HillCenter", "Ball", Vector3.new(1.32, 1.48, 1.32), CFrame.new(0, 0.78, -0.15), Color3.fromRGB(138, 86, 46), Enum.Material.Sandstone),
			partSpec("HillLeft", "Ball", Vector3.new(1.08, 1.15, 1.08), CFrame.new(-0.72, 0.62, 0.45), Color3.fromRGB(122, 74, 38), Enum.Material.Sandstone),
			partSpec("HillRight", "Ball", Vector3.new(1.12, 1.22, 1.12), CFrame.new(0.72, 0.66, 0.38), Color3.fromRGB(148, 94, 52), Enum.Material.Sandstone),
			partSpec("SunOrb", "Ball", Vector3.new(0.52, 0.52, 0.52), CFrame.new(0.65, 2.05, -0.45), Color3.fromRGB(255, 224, 92), Enum.Material.Neon, nil, true),
		},
	},
	MayonCrest = {
		id = "MayonCrest",
		name = "Mayon Volcano Crest",
		rarity = "Epic",
		setId = "AlamatLegends",
		basePhpPerMin = 35000,
		silhouette = "Mayon",
		primaryColor = Color3.fromRGB(92, 108, 98),
		accentColor = Color3.fromRGB(255, 114, 38),
		modelParts = {
			partSpec("BaseRing", "Cylinder", Vector3.new(0.3, 2.55, 2.55), CFrame.new(0, 0.15, 0) * CYL_UP, Color3.fromRGB(52, 134, 64), Enum.Material.Grass),
			partSpec("ConeLower", "Cylinder", Vector3.new(0.85, 2.15, 2.15), CFrame.new(0, 0.72, 0) * CYL_UP, Color3.fromRGB(78, 104, 82), Enum.Material.Slate),
			partSpec("ConeMid", "Cylinder", Vector3.new(0.75, 1.45, 1.45), CFrame.new(0, 1.48, 0) * CYL_UP, Color3.fromRGB(98, 94, 92), Enum.Material.Slate),
			partSpec("ConePeak", "Cylinder", Vector3.new(0.62, 0.82, 0.82), CFrame.new(0, 2.12, 0) * CYL_UP, Color3.fromRGB(118, 108, 102), Enum.Material.Slate),
			partSpec("LavaCrater", "Ball", Vector3.new(0.56, 0.38, 0.56), CFrame.new(0, 2.48, 0), Color3.fromRGB(255, 108, 28), Enum.Material.Neon, nil, true),
			partSpec("CloudRing", "Cylinder", Vector3.new(0.18, 1.68, 1.68), CFrame.new(0, 1.82, 0) * CYL_UP, Color3.fromRGB(248, 250, 255), Enum.Material.SmoothPlastic, 0.25),
		},
	},

	-- ========================================================================
	-- LEGENDARY (8): basePhpPerMin 250000..2500000
	-- ========================================================================
	SilverCarabao = {
		id = "SilverCarabao",
		name = "Silver Carabao",
		rarity = "Legendary",
		setId = "AlamatLegends",
		basePhpPerMin = 250000,
		silhouette = "Carabao",
		primaryColor = Color3.fromRGB(198, 208, 218),
		accentColor = Color3.fromRGB(255, 209, 42),
		modelParts = {
			partSpec("Plinth", "Block", Vector3.new(1.7, 0.32, 2.5), CFrame.new(0, 0.16, 0), Color3.fromRGB(74, 58, 98), Enum.Material.Marble),
			partSpec("LegFL", "Block", Vector3.new(0.28, 0.7, 0.28), CFrame.new(-0.42, 0.66, -0.68), Color3.fromRGB(184, 194, 206), Enum.Material.Metal),
			partSpec("LegFR", "Block", Vector3.new(0.28, 0.7, 0.28), CFrame.new(0.42, 0.66, -0.68), Color3.fromRGB(184, 194, 206), Enum.Material.Metal),
			partSpec("LegRL", "Block", Vector3.new(0.28, 0.7, 0.28), CFrame.new(-0.42, 0.66, 0.68), Color3.fromRGB(184, 194, 206), Enum.Material.Metal),
			partSpec("LegRR", "Block", Vector3.new(0.28, 0.7, 0.28), CFrame.new(0.42, 0.66, 0.68), Color3.fromRGB(184, 194, 206), Enum.Material.Metal),
			partSpec("Body", "Block", Vector3.new(1.18, 0.92, 1.92), CFrame.new(0, 1.32, 0), Color3.fromRGB(208, 218, 228), Enum.Material.Metal),
			partSpec("Head", "Block", Vector3.new(0.76, 0.68, 0.82), CFrame.new(0, 1.62, -1.18) * CFrame.Angles(math.rad(-12), 0, 0), Color3.fromRGB(218, 226, 236), Enum.Material.Metal),
			partSpec("HornLeft", "Wedge", Vector3.new(0.22, 0.85, 0.28), CFrame.new(-0.68, 2.02, -1.05) * CFrame.Angles(math.rad(15), math.rad(35), math.rad(42)), Color3.fromRGB(255, 209, 42), Enum.Material.Neon, nil, true),
			partSpec("HornRight", "Wedge", Vector3.new(0.22, 0.85, 0.28), CFrame.new(0.68, 2.02, -1.05) * CFrame.Angles(math.rad(15), math.rad(-35), math.rad(-42)), Color3.fromRGB(255, 209, 42), Enum.Material.Neon, nil, true),
		},
	},
	RizalMonument = {
		id = "RizalMonument",
		name = "Rizal Monument Miniature",
		rarity = "Legendary",
		setId = "FiestaIcons",
		basePhpPerMin = 420000,
		silhouette = "Monument",
		primaryColor = Color3.fromRGB(214, 212, 204),
		accentColor = Color3.fromRGB(255, 209, 42),
		modelParts = {
			partSpec("StepBase", "Block", Vector3.new(2.2, 0.32, 2.2), CFrame.new(0, 0.16, 0), Color3.fromRGB(192, 188, 178), Enum.Material.Granite),
			partSpec("Pedestal", "Block", Vector3.new(1.45, 0.72, 1.45), CFrame.new(0, 0.68, 0), Color3.fromRGB(216, 212, 202), Enum.Material.Marble),
			partSpec("Obelisk", "Block", Vector3.new(0.62, 1.75, 0.62), CFrame.new(0, 1.92, 0.18), Color3.fromRGB(228, 224, 214), Enum.Material.Marble),
			partSpec("StatueBody", "Block", Vector3.new(0.42, 0.92, 0.34), CFrame.new(0, 1.48, -0.45), Color3.fromRGB(82, 68, 52), Enum.Material.Metal),
			partSpec("StatueHead", "Ball", Vector3.new(0.32, 0.32, 0.32), CFrame.new(0, 2.08, -0.45), Color3.fromRGB(92, 76, 58), Enum.Material.Metal),
			partSpec("GoldStarTop", "Ball", Vector3.new(0.36, 0.36, 0.36), CFrame.new(0, 2.95, 0.18), Color3.fromRGB(255, 218, 68), Enum.Material.Neon, nil, true),
		},
	},
	JeepneyCrown = {
		id = "JeepneyCrown",
		name = "Jeepney King Chrome Crown",
		rarity = "Legendary",
		setId = "FiestaIcons",
		basePhpPerMin = 650000,
		silhouette = "Crown",
		primaryColor = Color3.fromRGB(232, 238, 246),
		accentColor = Color3.fromRGB(255, 209, 42),
		modelParts = {
			partSpec("VelvetBase", "Cylinder", Vector3.new(0.34, 1.95, 1.95), CFrame.new(0, 0.17, 0) * CYL_UP, Color3.fromRGB(178, 32, 48), Enum.Material.Fabric),
			partSpec("ChromeBand", "Cylinder", Vector3.new(0.62, 1.78, 1.78), CFrame.new(0, 0.65, 0) * CYL_UP, Color3.fromRGB(232, 238, 246), Enum.Material.Metal),
			partSpec("GoldRim", "Cylinder", Vector3.new(0.22, 1.88, 1.88), CFrame.new(0, 0.98, 0) * CYL_UP, Color3.fromRGB(255, 209, 42), Enum.Material.Metal),
			partSpec("HorseOrnament", "Wedge", Vector3.new(0.32, 0.95, 0.72), CFrame.new(0, 1.55, -0.45), Color3.fromRGB(242, 246, 252), Enum.Material.Metal),
			partSpec("SpikeLeft", "Wedge", Vector3.new(0.26, 0.75, 0.34), CFrame.new(-0.72, 1.38, 0) * CFrame.Angles(0, 0, math.rad(16)), Color3.fromRGB(255, 209, 42), Enum.Material.Metal),
			partSpec("SpikeRight", "Wedge", Vector3.new(0.26, 0.75, 0.34), CFrame.new(0.72, 1.38, 0) * CFrame.Angles(0, 0, math.rad(-16)), Color3.fromRGB(255, 209, 42), Enum.Material.Metal),
			partSpec("NeonJewel", "Ball", Vector3.new(0.42, 0.42, 0.42), CFrame.new(0, 1.15, -0.88), Color3.fromRGB(56, 189, 248), Enum.Material.Neon, nil, true),
		},
	},
	SantoNinoStandard = {
		id = "SantoNinoStandard",
		name = "Santo Nino Fiesta Standard",
		rarity = "Legendary",
		setId = "FiestaIcons",
		basePhpPerMin = 950000,
		silhouette = "Standard",
		primaryColor = Color3.fromRGB(224, 42, 54),
		accentColor = Color3.fromRGB(255, 209, 42),
		modelParts = {
			partSpec("Plinth", "Cylinder", Vector3.new(0.32, 1.55, 1.55), CFrame.new(0, 0.16, 0) * CYL_UP, Color3.fromRGB(255, 209, 42), Enum.Material.Metal),
			partSpec("Staff", "Cylinder", Vector3.new(2.55, 0.18, 0.18), CFrame.new(0, 1.48, 0) * CYL_UP, Color3.fromRGB(245, 198, 48), Enum.Material.Metal),
			partSpec("Crossbar", "Cylinder", Vector3.new(1.85, 0.16, 0.16), CFrame.new(0, 2.38, 0), Color3.fromRGB(255, 209, 42), Enum.Material.Metal),
			partSpec("BannerCloth", "Block", Vector3.new(1.48, 1.42, 0.14), CFrame.new(0, 1.62, 0.08), Color3.fromRGB(224, 42, 54), Enum.Material.Fabric),
			partSpec("GoldEmblem", "Ball", Vector3.new(0.58, 0.58, 0.24), CFrame.new(0, 1.72, -0.02), Color3.fromRGB(255, 224, 86), Enum.Material.Neon, nil, true),
			partSpec("TopOrb", "Ball", Vector3.new(0.42, 0.42, 0.42), CFrame.new(0, 2.86, 0), Color3.fromRGB(255, 218, 62), Enum.Material.Metal),
		},
	},
	BanaueTerraces = {
		id = "BanaueTerraces",
		name = "Banaue Rice Terraces Gold",
		rarity = "Legendary",
		setId = "AlamatLegends",
		basePhpPerMin = 1300000,
		silhouette = "Terraces",
		primaryColor = Color3.fromRGB(72, 184, 72),
		accentColor = Color3.fromRGB(255, 209, 42),
		modelParts = {
			partSpec("GoldBase", "Cylinder", Vector3.new(0.28, 2.55, 2.55), CFrame.new(0, 0.14, 0) * CYL_UP, Color3.fromRGB(255, 209, 42), Enum.Material.Metal),
			partSpec("Tier1", "Cylinder", Vector3.new(0.42, 2.25, 2.25), CFrame.new(0, 0.48, 0) * CYL_UP, Color3.fromRGB(54, 152, 62), Enum.Material.Grass),
			partSpec("Tier2", "Cylinder", Vector3.new(0.42, 1.75, 1.75), CFrame.new(0, 0.9, 0.08) * CYL_UP, Color3.fromRGB(78, 178, 72), Enum.Material.Grass),
			partSpec("Tier3", "Cylinder", Vector3.new(0.42, 1.25, 1.25), CFrame.new(0, 1.32, 0.16) * CYL_UP, Color3.fromRGB(118, 202, 78), Enum.Material.Grass),
			partSpec("Tier4Gold", "Cylinder", Vector3.new(0.38, 0.78, 0.78), CFrame.new(0, 1.72, 0.24) * CYL_UP, Color3.fromRGB(255, 214, 62), Enum.Material.Metal),
			partSpec("HutRoof", "Wedge", Vector3.new(0.48, 0.45, 0.48), CFrame.new(0, 2.12, 0.24), Color3.fromRGB(186, 128, 64), Enum.Material.Wood),
		},
	},
	HigantesMask = {
		id = "HigantesMask",
		name = "Higantes Giant Mask",
		rarity = "Legendary",
		setId = "FiestaIcons",
		basePhpPerMin = 1680000,
		silhouette = "Mask",
		primaryColor = Color3.fromRGB(255, 198, 148),
		accentColor = Color3.fromRGB(239, 68, 68),
		modelParts = {
			partSpec("StandBase", "Cylinder", Vector3.new(0.3, 1.5, 1.5), CFrame.new(0, 0.15, 0) * CYL_UP, Color3.fromRGB(142, 86, 44), Enum.Material.Wood),
			partSpec("StandNeck", "Cylinder", Vector3.new(0.55, 0.45, 0.45), CFrame.new(0, 0.58, 0) * CYL_UP, Color3.fromRGB(255, 209, 42), Enum.Material.Metal),
			partSpec("MaskHead", "Ball", Vector3.new(1.58, 1.75, 1.32), CFrame.new(0, 1.65, 0), Color3.fromRGB(252, 202, 152), Enum.Material.SmoothPlastic),
			partSpec("CheekLeft", "Ball", Vector3.new(0.45, 0.35, 0.25), CFrame.new(-0.48, 1.48, -0.58), Color3.fromRGB(244, 92, 108), Enum.Material.SmoothPlastic),
			partSpec("CheekRight", "Ball", Vector3.new(0.45, 0.35, 0.25), CFrame.new(0.48, 1.48, -0.58), Color3.fromRGB(244, 92, 108), Enum.Material.SmoothPlastic),
			partSpec("FiestaHat", "Cylinder", Vector3.new(0.34, 2.15, 2.15), CFrame.new(0, 2.48, 0) * CYL_UP, Color3.fromRGB(239, 68, 68), Enum.Material.SmoothPlastic),
			partSpec("HatCrown", "Cylinder", Vector3.new(0.55, 1.25, 1.25), CFrame.new(0, 2.86, 0) * CYL_UP, Color3.fromRGB(255, 209, 42), Enum.Material.Neon, nil, true),
		},
	},
	AtiAtihanHeaddress = {
		id = "AtiAtihanHeaddress",
		name = "Ati-Atihan Feather Headdress",
		rarity = "Legendary",
		setId = "FiestaIcons",
		basePhpPerMin = 2080000,
		silhouette = "Headdress",
		primaryColor = Color3.fromRGB(239, 68, 68),
		accentColor = Color3.fromRGB(255, 209, 42),
		modelParts = {
			partSpec("StandBase", "Cylinder", Vector3.new(0.3, 1.45, 1.45), CFrame.new(0, 0.15, 0) * CYL_UP, Color3.fromRGB(48, 38, 36), Enum.Material.Marble),
			partSpec("Headband", "Cylinder", Vector3.new(0.52, 1.32, 1.32), CFrame.new(0, 0.78, 0) * CYL_UP, Color3.fromRGB(255, 209, 42), Enum.Material.Metal),
			partSpec("PlumeCenter", "Block", Vector3.new(0.36, 1.85, 0.18), CFrame.new(0, 1.88, 0), Color3.fromRGB(239, 68, 68), Enum.Material.Neon, nil, true),
			partSpec("PlumeL1", "Block", Vector3.new(0.32, 1.68, 0.16), CFrame.new(-0.58, 1.74, 0) * CFrame.Angles(0, 0, math.rad(22)), Color3.fromRGB(255, 209, 42), Enum.Material.SmoothPlastic),
			partSpec("PlumeR1", "Block", Vector3.new(0.32, 1.68, 0.16), CFrame.new(0.58, 1.74, 0) * CFrame.Angles(0, 0, math.rad(-22)), Color3.fromRGB(56, 189, 248), Enum.Material.SmoothPlastic),
			partSpec("PlumeL2", "Block", Vector3.new(0.28, 1.42, 0.16), CFrame.new(-1.02, 1.48, 0) * CFrame.Angles(0, 0, math.rad(44)), Color3.fromRGB(34, 197, 94), Enum.Material.SmoothPlastic),
			partSpec("PlumeR2", "Block", Vector3.new(0.28, 1.42, 0.16), CFrame.new(1.02, 1.48, 0) * CFrame.Angles(0, 0, math.rad(-44)), Color3.fromRGB(168, 85, 247), Enum.Material.SmoothPlastic),
		},
	},
	MorionesHelm = {
		id = "MorionesHelm",
		name = "Moriones Centurion Helm",
		rarity = "Legendary",
		setId = "FiestaIcons",
		basePhpPerMin = 2500000,
		silhouette = "Helm",
		primaryColor = Color3.fromRGB(232, 192, 54),
		accentColor = Color3.fromRGB(224, 42, 54),
		modelParts = {
			partSpec("Plinth", "Cylinder", Vector3.new(0.3, 1.48, 1.48), CFrame.new(0, 0.15, 0) * CYL_UP, Color3.fromRGB(68, 52, 46), Enum.Material.Marble),
			partSpec("HelmDome", "Ball", Vector3.new(1.48, 1.48, 1.56), CFrame.new(0, 1.38, 0), Color3.fromRGB(238, 194, 52), Enum.Material.Metal),
			partSpec("FaceMask", "Block", Vector3.new(1.12, 0.92, 0.36), CFrame.new(0, 1.12, -0.68), Color3.fromRGB(244, 212, 172), Enum.Material.SmoothPlastic),
			partSpec("VisorRim", "Block", Vector3.new(1.38, 0.22, 0.52), CFrame.new(0, 1.62, -0.64), Color3.fromRGB(255, 218, 68), Enum.Material.Metal),
			partSpec("CrestArch", "Block", Vector3.new(0.28, 0.85, 1.85), CFrame.new(0, 2.32, 0.08), Color3.fromRGB(224, 42, 54), Enum.Material.Fabric),
			partSpec("CrestGlow", "Block", Vector3.new(0.18, 0.35, 1.92), CFrame.new(0, 2.68, 0.08), Color3.fromRGB(255, 224, 92), Enum.Material.Neon, nil, true),
		},
	},

	-- ========================================================================
	-- MYTHIC (8): basePhpPerMin 50M..800M
	-- ========================================================================
	MythicSarimanok = {
		id = "MythicSarimanok",
		name = "Mythic Sarimanok",
		rarity = "Mythic",
		setId = "AlamatLegends",
		basePhpPerMin = 50000000,
		silhouette = "Sarimanok",
		primaryColor = Color3.fromRGB(244, 63, 94),
		accentColor = Color3.fromRGB(255, 209, 42),
		modelParts = {
			partSpec("Pedestal", "Cylinder", Vector3.new(0.36, 1.6, 1.6), CFrame.new(0, 0.18, 0) * CYL_UP, Color3.fromRGB(255, 209, 42), Enum.Material.Metal),
			partSpec("Legs", "Block", Vector3.new(0.48, 0.62, 0.28), CFrame.new(0, 0.65, 0), Color3.fromRGB(240, 190, 32), Enum.Material.Metal),
			partSpec("Body", "Ball", Vector3.new(1.15, 1.05, 1.68), CFrame.new(0, 1.38, 0), Color3.fromRGB(244, 63, 94), Enum.Material.SmoothPlastic),
			partSpec("NeckHead", "Block", Vector3.new(0.5, 0.95, 0.56), CFrame.new(0, 2.1, -0.68) * CFrame.Angles(math.rad(14), 0, 0), Color3.fromRGB(244, 63, 94), Enum.Material.SmoothPlastic),
			partSpec("Beak", "Wedge", Vector3.new(0.24, 0.45, 0.26), CFrame.new(0, 2.38, -1.12) * CFrame.Angles(math.rad(-90), 0, 0), Color3.fromRGB(255, 209, 42), Enum.Material.Metal),
			partSpec("CrownCrest", "Wedge", Vector3.new(0.2, 0.58, 0.72), CFrame.new(0, 2.74, -0.58), Color3.fromRGB(255, 224, 80), Enum.Material.Neon, nil, true),
			partSpec("WingLeft", "Wedge", Vector3.new(0.24, 1.25, 1.35), CFrame.new(-0.92, 1.68, 0.08) * CFrame.Angles(0, 0, math.rad(34)), Color3.fromRGB(56, 189, 248), Enum.Material.SmoothPlastic),
			partSpec("TailFan", "Block", Vector3.new(1.35, 1.45, 0.22), CFrame.new(0, 2.05, 1.05) * CFrame.Angles(math.rad(-38), 0, 0), Color3.fromRGB(255, 110, 130), Enum.Material.Neon, nil, true),
		},
	},
	IbongAdarna = {
		id = "IbongAdarna",
		name = "Ibong Adarna Phoenix",
		rarity = "Mythic",
		setId = "AlamatLegends",
		basePhpPerMin = 95000000,
		silhouette = "Adarna",
		primaryColor = Color3.fromRGB(255, 114, 68),
		accentColor = Color3.fromRGB(56, 189, 248),
		modelParts = {
			partSpec("BranchBase", "Cylinder", Vector3.new(0.34, 1.75, 1.75), CFrame.new(0, 0.17, 0) * CYL_UP, Color3.fromRGB(112, 72, 42), Enum.Material.Wood),
			partSpec("Body", "Ball", Vector3.new(1.12, 1.08, 1.52), CFrame.new(0, 1.35, 0), Color3.fromRGB(255, 96, 62), Enum.Material.Neon, nil, true),
			partSpec("WingL", "Wedge", Vector3.new(0.22, 1.55, 1.35), CFrame.new(-1.05, 1.82, 0) * CFrame.Angles(0, 0, math.rad(42)), Color3.fromRGB(255, 209, 42), Enum.Material.Neon, nil, true),
			partSpec("WingR", "Wedge", Vector3.new(0.22, 1.55, 1.35), CFrame.new(1.05, 1.82, 0) * CFrame.Angles(0, 0, math.rad(-42)), Color3.fromRGB(56, 189, 248), Enum.Material.Neon, nil, true),
			partSpec("Head", "Ball", Vector3.new(0.62, 0.62, 0.68), CFrame.new(0, 2.22, -0.52), Color3.fromRGB(255, 224, 96), Enum.Material.Metal),
			partSpec("TailPlume1", "Block", Vector3.new(0.32, 1.75, 0.16), CFrame.new(-0.38, 1.48, 0.92) * CFrame.Angles(math.rad(-45), 0, math.rad(14)), Color3.fromRGB(168, 85, 247), Enum.Material.Neon, nil, true),
			partSpec("TailPlume2", "Block", Vector3.new(0.32, 1.75, 0.16), CFrame.new(0.38, 1.48, 0.92) * CFrame.Angles(math.rad(-45), 0, math.rad(-14)), Color3.fromRGB(45, 245, 216), Enum.Material.Neon, nil, true),
		},
	},
	MakilingHarp = {
		id = "MakilingHarp",
		name = "Diwata Maria Makiling Harp",
		rarity = "Mythic",
		setId = "AlamatLegends",
		basePhpPerMin = 155000000,
		silhouette = "Harp",
		primaryColor = Color3.fromRGB(255, 214, 78),
		accentColor = Color3.fromRGB(52, 218, 148),
		modelParts = {
			partSpec("MossBase", "Cylinder", Vector3.new(0.32, 1.7, 1.7), CFrame.new(0, 0.16, 0) * CYL_UP, Color3.fromRGB(42, 148, 88), Enum.Material.Grass),
			partSpec("Pillar", "Cylinder", Vector3.new(2.25, 0.28, 0.28), CFrame.new(-0.68, 1.42, 0) * CYL_UP, Color3.fromRGB(255, 209, 42), Enum.Material.Metal),
			partSpec("SoundBox", "Block", Vector3.new(0.38, 2.15, 0.45), CFrame.new(0.45, 1.32, 0) * CFrame.Angles(0, 0, math.rad(-22)), Color3.fromRGB(238, 186, 52), Enum.Material.Metal),
			partSpec("TopArch", "Block", Vector3.new(1.55, 0.28, 0.34), CFrame.new(-0.08, 2.48, 0) * CFrame.Angles(0, 0, math.rad(12)), Color3.fromRGB(255, 224, 96), Enum.Material.Metal),
			partSpec("StringsGlow", "Block", Vector3.new(0.95, 1.65, 0.08), CFrame.new(-0.1, 1.45, 0), Color3.fromRGB(72, 248, 188), Enum.Material.Neon, 0.15, true),
			partSpec("ForestGem", "Ball", Vector3.new(0.44, 0.44, 0.44), CFrame.new(-0.68, 2.68, 0), Color3.fromRGB(45, 245, 216), Enum.Material.Neon, nil, true),
		},
	},
	KapreLantern = {
		id = "KapreLantern",
		name = "Kapre Pipe & Lantern",
		rarity = "Mythic",
		setId = "AlamatLegends",
		basePhpPerMin = 240000000,
		silhouette = "Lantern",
		primaryColor = Color3.fromRGB(244, 88, 42),
		accentColor = Color3.fromRGB(255, 209, 42),
		modelParts = {
			partSpec("RootBase", "Cylinder", Vector3.new(0.36, 1.85, 1.85), CFrame.new(0, 0.18, 0) * CYL_UP, Color3.fromRGB(82, 52, 34), Enum.Material.Wood),
			partSpec("LanternFrame", "Block", Vector3.new(1.15, 1.45, 1.15), CFrame.new(0, 1.15, 0), Color3.fromRGB(48, 44, 48), Enum.Material.Metal),
			partSpec("EmberCore", "Ball", Vector3.new(0.86, 1.05, 0.86), CFrame.new(0, 1.15, 0), Color3.fromRGB(255, 118, 32), Enum.Material.Neon, nil, true),
			partSpec("LanternCap", "Cylinder", Vector3.new(0.45, 1.45, 1.45), CFrame.new(0, 2.02, 0) * CYL_UP, Color3.fromRGB(58, 52, 58), Enum.Material.Metal),
			partSpec("PipeStem", "Cylinder", Vector3.new(1.35, 0.22, 0.22), CFrame.new(0.75, 0.65, -0.45) * CFrame.Angles(0, math.rad(35), math.rad(12)), Color3.fromRGB(122, 72, 40), Enum.Material.Wood),
			partSpec("PipeEmber", "Ball", Vector3.new(0.38, 0.38, 0.38), CFrame.new(1.32, 0.82, -0.78), Color3.fromRGB(255, 78, 38), Enum.Material.Neon, nil, true),
		},
	},
	TikbalangMane = {
		id = "TikbalangMane",
		name = "Tikbalang Golden Mane",
		rarity = "Mythic",
		setId = "AlamatLegends",
		basePhpPerMin = 350000000,
		silhouette = "Tikbalang",
		primaryColor = Color3.fromRGB(255, 198, 42),
		accentColor = Color3.fromRGB(244, 63, 94),
		modelParts = {
			partSpec("Plinth", "Cylinder", Vector3.new(0.34, 1.65, 1.65), CFrame.new(0, 0.17, 0) * CYL_UP, Color3.fromRGB(42, 34, 48), Enum.Material.Marble),
			partSpec("Neck", "Block", Vector3.new(0.78, 1.35, 0.88), CFrame.new(0, 1.05, 0.15) * CFrame.Angles(math.rad(-14), 0, 0), Color3.fromRGB(68, 54, 48), Enum.Material.Slate),
			partSpec("HorseHead", "Block", Vector3.new(0.72, 0.78, 1.35), CFrame.new(0, 1.95, -0.35) * CFrame.Angles(math.rad(16), 0, 0), Color3.fromRGB(78, 62, 54), Enum.Material.Slate),
			partSpec("GoldenMane1", "Wedge", Vector3.new(0.34, 1.15, 0.72), CFrame.new(0, 2.38, 0.25), Color3.fromRGB(255, 214, 64), Enum.Material.Neon, nil, true),
			partSpec("GoldenMane2", "Wedge", Vector3.new(0.3, 0.95, 0.65), CFrame.new(0, 1.62, 0.62) * CFrame.Angles(math.rad(-25), 0, 0), Color3.fromRGB(255, 184, 38), Enum.Material.Neon, nil, true),
			partSpec("EyeGlow", "Block", Vector3.new(0.78, 0.18, 0.22), CFrame.new(0, 2.08, -0.62), Color3.fromRGB(244, 63, 94), Enum.Material.Neon, nil, true),
		},
	},
	SirenaTrident = {
		id = "SirenaTrident",
		name = "Sirena Pearl Trident",
		rarity = "Mythic",
		setId = "AlamatLegends",
		basePhpPerMin = 480000000,
		silhouette = "Trident",
		primaryColor = Color3.fromRGB(56, 214, 248),
		accentColor = Color3.fromRGB(255, 248, 232),
		modelParts = {
			partSpec("CoralBase", "Cylinder", Vector3.new(0.34, 1.65, 1.65), CFrame.new(0, 0.17, 0) * CYL_UP, Color3.fromRGB(244, 96, 128), Enum.Material.Sandstone),
			partSpec("Shaft", "Cylinder", Vector3.new(1.85, 0.22, 0.22), CFrame.new(0, 1.18, 0) * CYL_UP, Color3.fromRGB(255, 214, 72), Enum.Material.Metal),
			partSpec("CrossGuard", "Block", Vector3.new(1.55, 0.24, 0.24), CFrame.new(0, 2.02, 0), Color3.fromRGB(255, 214, 72), Enum.Material.Metal),
			partSpec("CenterProng", "Wedge", Vector3.new(0.24, 1.05, 0.24), CFrame.new(0, 2.58, 0), Color3.fromRGB(56, 224, 255), Enum.Material.Neon, nil, true),
			partSpec("LeftProng", "Wedge", Vector3.new(0.22, 0.85, 0.22), CFrame.new(-0.68, 2.45, 0), Color3.fromRGB(56, 224, 255), Enum.Material.Neon, nil, true),
			partSpec("RightProng", "Wedge", Vector3.new(0.22, 0.85, 0.22), CFrame.new(0.68, 2.45, 0), Color3.fromRGB(56, 224, 255), Enum.Material.Neon, nil, true),
			partSpec("PearlOrb", "Ball", Vector3.new(0.52, 0.52, 0.52), CFrame.new(0, 2.02, 0), Color3.fromRGB(255, 252, 242), Enum.Material.Neon, nil, true),
		},
	},
	BernabeGauntlet = {
		id = "BernabeGauntlet",
		name = "Bernabe Stone Gauntlet",
		rarity = "Mythic",
		setId = "AlamatLegends",
		basePhpPerMin = 630000000,
		silhouette = "Gauntlet",
		primaryColor = Color3.fromRGB(132, 138, 148),
		accentColor = Color3.fromRGB(244, 63, 94),
		modelParts = {
			partSpec("RockBase", "Cylinder", Vector3.new(0.36, 1.75, 1.75), CFrame.new(0, 0.18, 0) * CYL_UP, Color3.fromRGB(78, 82, 92), Enum.Material.Granite),
			partSpec("Forearm", "Block", Vector3.new(0.95, 1.05, 0.92), CFrame.new(0, 0.92, 0), Color3.fromRGB(124, 130, 142), Enum.Material.Slate),
			partSpec("FistCore", "Block", Vector3.new(1.28, 1.02, 1.15), CFrame.new(0, 1.88, 0), Color3.fromRGB(142, 148, 160), Enum.Material.Granite),
			partSpec("Thumb", "Block", Vector3.new(0.45, 0.72, 0.45), CFrame.new(-0.72, 1.78, -0.32) * CFrame.Angles(0, 0, math.rad(22)), Color3.fromRGB(132, 138, 148), Enum.Material.Slate),
			partSpec("RuneCrack1", "Block", Vector3.new(1.34, 0.18, 1.22), CFrame.new(0, 1.52, 0), Color3.fromRGB(244, 63, 94), Enum.Material.Neon, nil, true),
			partSpec("KnuckleGlow", "Block", Vector3.new(1.18, 0.24, 0.28), CFrame.new(0, 2.38, -0.35), Color3.fromRGB(255, 178, 48), Enum.Material.Neon, nil, true),
		},
	},
	BathalaSunDisc = {
		id = "BathalaSunDisc",
		name = "Bathala Sun Disc",
		rarity = "Mythic",
		setId = "AlamatLegends",
		basePhpPerMin = 800000000,
		silhouette = "SunDisc",
		primaryColor = Color3.fromRGB(255, 209, 42),
		accentColor = Color3.fromRGB(244, 63, 94),
		modelParts = {
			partSpec("AltarBase", "Cylinder", Vector3.new(0.36, 1.75, 1.75), CFrame.new(0, 0.18, 0) * CYL_UP, Color3.fromRGB(62, 42, 34), Enum.Material.Marble),
			partSpec("StandPost", "Cylinder", Vector3.new(0.75, 0.34, 0.34), CFrame.new(0, 0.68, 0) * CYL_UP, Color3.fromRGB(255, 209, 42), Enum.Material.Metal),
			partSpec("SunCore", "Cylinder", Vector3.new(0.32, 1.55, 1.55), CFrame.new(0, 1.88, 0) * CFrame.Angles(0, math.rad(90), 0), Color3.fromRGB(255, 214, 62), Enum.Material.Neon, nil, true),
			partSpec("RayVert", "Block", Vector3.new(0.34, 2.55, 0.2), CFrame.new(0, 1.88, 0), Color3.fromRGB(255, 184, 38), Enum.Material.Metal),
			partSpec("RayHoriz", "Block", Vector3.new(2.55, 0.34, 0.2), CFrame.new(0, 1.88, 0), Color3.fromRGB(255, 184, 38), Enum.Material.Metal),
			partSpec("RayDiag1", "Block", Vector3.new(0.28, 2.35, 0.18), CFrame.new(0, 1.88, 0) * CFrame.Angles(0, 0, math.rad(45)), Color3.fromRGB(244, 63, 94), Enum.Material.Neon, nil, true),
			partSpec("RayDiag2", "Block", Vector3.new(0.28, 2.35, 0.18), CFrame.new(0, 1.88, 0) * CFrame.Angles(0, 0, math.rad(-45)), Color3.fromRGB(244, 63, 94), Enum.Material.Neon, nil, true),
		},
	},

	-- ========================================================================
	-- CELESTIAL (8): basePhpPerMin 25B..1.2T
	-- ========================================================================
	CelestialBakunawa = {
		id = "CelestialBakunawa",
		name = "Celestial Bakunawa",
		rarity = "Celestial",
		setId = "AlamatLegends",
		basePhpPerMin = 25000000000,
		silhouette = "Bakunawa",
		primaryColor = Color3.fromRGB(45, 245, 216),
		accentColor = Color3.fromRGB(255, 255, 255),
		modelParts = {
			partSpec("MoonBase", "Cylinder", Vector3.new(0.36, 2.1, 2.1), CFrame.new(0, 0.18, 0) * CYL_UP, Color3.fromRGB(24, 34, 64), Enum.Material.Marble),
			partSpec("CoilLower", "Block", Vector3.new(1.65, 0.52, 0.62), CFrame.new(0, 0.62, 0.35) * CFrame.Angles(0, math.rad(22), 0), Color3.fromRGB(45, 245, 216), Enum.Material.SmoothPlastic),
			partSpec("CoilMid", "Block", Vector3.new(1.55, 0.48, 0.56), CFrame.new(-0.45, 1.18, -0.25) * CFrame.Angles(math.rad(16), math.rad(-35), math.rad(18)), Color3.fromRGB(32, 210, 200), Enum.Material.SmoothPlastic),
			partSpec("CoilUpper", "Block", Vector3.new(1.4, 0.46, 0.52), CFrame.new(0.38, 1.78, -0.15) * CFrame.Angles(math.rad(-14), math.rad(32), math.rad(-18)), Color3.fromRGB(45, 245, 216), Enum.Material.SmoothPlastic),
			partSpec("DragonHead", "Block", Vector3.new(0.76, 0.64, 1.05), CFrame.new(0, 2.48, -0.55) * CFrame.Angles(math.rad(12), 0, 0), Color3.fromRGB(75, 255, 232), Enum.Material.Metal),
			partSpec("CrestFin", "Wedge", Vector3.new(0.22, 0.58, 0.85), CFrame.new(0, 2.95, -0.32), Color3.fromRGB(235, 255, 255), Enum.Material.Neon, nil, true),
			partSpec("LunarOrb", "Ball", Vector3.new(0.88, 0.88, 0.88), CFrame.new(0, 1.75, 0.42), Color3.fromRGB(255, 255, 240), Enum.Material.Neon, nil, true),
			partSpec("WingLeft", "Wedge", Vector3.new(0.2, 1.15, 0.95), CFrame.new(-1.05, 2.05, -0.25) * CFrame.Angles(0, 0, math.rad(40)), Color3.fromRGB(45, 245, 216), Enum.Material.Neon, nil, true),
		},
	},
	MayariMoonCrest = {
		id = "MayariMoonCrest",
		name = "Cosmic Mayari Moon Crest",
		rarity = "Celestial",
		setId = "AlamatLegends",
		basePhpPerMin = 55000000000,
		silhouette = "Mayari",
		primaryColor = Color3.fromRGB(168, 224, 255),
		accentColor = Color3.fromRGB(45, 245, 216),
		modelParts = {
			partSpec("CosmicBase", "Cylinder", Vector3.new(0.36, 1.95, 1.95), CFrame.new(0, 0.18, 0) * CYL_UP, Color3.fromRGB(22, 28, 58), Enum.Material.Marble),
			partSpec("CrescentLower", "Block", Vector3.new(1.55, 0.34, 0.34), CFrame.new(0, 1.05, 0) * CFrame.Angles(0, 0, math.rad(-14)), Color3.fromRGB(186, 238, 255), Enum.Material.Neon, nil, true),
			partSpec("CrescentLeft", "Block", Vector3.new(0.34, 1.65, 0.34), CFrame.new(-0.78, 1.85, 0) * CFrame.Angles(0, 0, math.rad(18)), Color3.fromRGB(186, 238, 255), Enum.Material.Neon, nil, true),
			partSpec("CrescentUpper", "Block", Vector3.new(1.35, 0.32, 0.32), CFrame.new(-0.08, 2.68, 0) * CFrame.Angles(0, 0, math.rad(18)), Color3.fromRGB(224, 248, 255), Enum.Material.Neon, nil, true),
			partSpec("StarCore", "Ball", Vector3.new(0.76, 0.76, 0.76), CFrame.new(0.28, 1.85, 0), Color3.fromRGB(45, 245, 216), Enum.Material.Neon, nil, true),
			partSpec("OrbitRing", "Cylinder", Vector3.new(0.12, 2.25, 2.25), CFrame.new(0, 1.85, 0) * CFrame.Angles(math.rad(65), 0, math.rad(25)), Color3.fromRGB(168, 85, 247), Enum.Material.Neon, 0.15, true),
		},
	},
	TalaCrown = {
		id = "TalaCrown",
		name = "Tala Starlight Crown",
		rarity = "Celestial",
		setId = "AlamatLegends",
		basePhpPerMin = 110000000000,
		silhouette = "TalaCrown",
		primaryColor = Color3.fromRGB(110, 245, 255),
		accentColor = Color3.fromRGB(255, 238, 148),
		modelParts = {
			partSpec("StarBase", "Cylinder", Vector3.new(0.32, 1.95, 1.95), CFrame.new(0, 0.16, 0) * CYL_UP, Color3.fromRGB(24, 34, 68), Enum.Material.Marble),
			partSpec("CrownBand", "Cylinder", Vector3.new(0.55, 1.72, 1.72), CFrame.new(0, 0.85, 0) * CYL_UP, Color3.fromRGB(218, 246, 255), Enum.Material.Metal),
			partSpec("SpikeCenter", "Wedge", Vector3.new(0.28, 1.35, 0.32), CFrame.new(0, 1.75, -0.78), Color3.fromRGB(45, 245, 216), Enum.Material.Neon, nil, true),
			partSpec("SpikeLeft", "Wedge", Vector3.new(0.24, 1.05, 0.28), CFrame.new(-0.78, 1.58, 0) * CFrame.Angles(0, 0, math.rad(14)), Color3.fromRGB(128, 234, 255), Enum.Material.Neon, nil, true),
			partSpec("SpikeRight", "Wedge", Vector3.new(0.24, 1.05, 0.28), CFrame.new(0.78, 1.58, 0) * CFrame.Angles(0, 0, math.rad(-14)), Color3.fromRGB(128, 234, 255), Enum.Material.Neon, nil, true),
			partSpec("FloatingStar", "Ball", Vector3.new(0.68, 0.68, 0.68), CFrame.new(0, 2.28, 0), Color3.fromRGB(255, 246, 168), Enum.Material.Neon, nil, true),
		},
	},
	ApolakiChariot = {
		id = "ApolakiChariot",
		name = "Apolaki Solar Chariot",
		rarity = "Celestial",
		setId = "AlamatLegends",
		basePhpPerMin = 210000000000,
		silhouette = "Chariot",
		primaryColor = Color3.fromRGB(255, 209, 42),
		accentColor = Color3.fromRGB(45, 245, 216),
		modelParts = {
			partSpec("SolarWheelL", "Cylinder", Vector3.new(0.22, 1.25, 1.25), CFrame.new(-1.05, 0.62, 0.2), Color3.fromRGB(255, 209, 42), Enum.Material.Neon, nil, true),
			partSpec("SolarWheelR", "Cylinder", Vector3.new(0.22, 1.25, 1.25), CFrame.new(1.05, 0.62, 0.2), Color3.fromRGB(255, 209, 42), Enum.Material.Neon, nil, true),
			partSpec("ChariotBody", "Block", Vector3.new(1.65, 0.95, 1.55), CFrame.new(0, 0.95, 0.15), Color3.fromRGB(255, 198, 52), Enum.Material.Metal),
			partSpec("FrontShield", "Block", Vector3.new(1.75, 1.25, 0.28), CFrame.new(0, 1.22, -0.68), Color3.fromRGB(45, 245, 216), Enum.Material.Neon, nil, true),
			partSpec("SunCore", "Ball", Vector3.new(0.88, 0.88, 0.88), CFrame.new(0, 2.02, 0.15), Color3.fromRGB(255, 244, 152), Enum.Material.Neon, nil, true),
			partSpec("WingCrestL", "Wedge", Vector3.new(0.2, 1.15, 1.25), CFrame.new(-1.02, 1.85, 0.1) * CFrame.Angles(0, 0, math.rad(35)), Color3.fromRGB(255, 142, 42), Enum.Material.Neon, nil, true),
			partSpec("WingCrestR", "Wedge", Vector3.new(0.2, 1.15, 1.25), CFrame.new(1.02, 1.85, 0.1) * CFrame.Angles(0, 0, math.rad(-35)), Color3.fromRGB(255, 142, 42), Enum.Material.Neon, nil, true),
		},
	},
	AmanSinayaOrb = {
		id = "AmanSinayaOrb",
		name = "Aman Sinaya Ocean Orb",
		rarity = "Celestial",
		setId = "AlamatLegends",
		basePhpPerMin = 360000000000,
		silhouette = "OceanOrb",
		primaryColor = Color3.fromRGB(32, 218, 255),
		accentColor = Color3.fromRGB(45, 245, 216),
		modelParts = {
			partSpec("AbyssBase", "Cylinder", Vector3.new(0.36, 1.95, 1.95), CFrame.new(0, 0.18, 0) * CYL_UP, Color3.fromRGB(18, 54, 92), Enum.Material.Marble),
			partSpec("WavePillar", "Cylinder", Vector3.new(0.85, 0.65, 0.65), CFrame.new(0, 0.78, 0) * CYL_UP, Color3.fromRGB(45, 204, 248), Enum.Material.Glass, 0.2),
			partSpec("OceanSphere", "Ball", Vector3.new(1.38, 1.38, 1.38), CFrame.new(0, 1.82, 0), Color3.fromRGB(32, 218, 255), Enum.Material.Neon, nil, true),
			partSpec("TidalRing1", "Cylinder", Vector3.new(0.14, 2.25, 2.25), CFrame.new(0, 1.82, 0) * CFrame.Angles(math.rad(68), 0, math.rad(22)), Color3.fromRGB(45, 245, 216), Enum.Material.Neon, nil, true),
			partSpec("TidalRing2", "Cylinder", Vector3.new(0.14, 2.15, 2.15), CFrame.new(0, 1.82, 0) * CFrame.Angles(math.rad(-68), 0, math.rad(-22)), Color3.fromRGB(168, 244, 255), Enum.Material.Neon, nil, true),
			partSpec("CrownDrop", "Ball", Vector3.new(0.45, 0.58, 0.45), CFrame.new(0, 2.86, 0), Color3.fromRGB(235, 255, 255), Enum.Material.Neon, nil, true),
		},
	},
	HananPhoenix = {
		id = "HananPhoenix",
		name = "Hanan Dawn Phoenix",
		rarity = "Celestial",
		setId = "AlamatLegends",
		basePhpPerMin = 580000000000,
		silhouette = "DawnPhoenix",
		primaryColor = Color3.fromRGB(255, 168, 92),
		accentColor = Color3.fromRGB(45, 245, 216),
		modelParts = {
			partSpec("DawnBase", "Cylinder", Vector3.new(0.36, 1.95, 1.95), CFrame.new(0, 0.18, 0) * CYL_UP, Color3.fromRGB(52, 34, 72), Enum.Material.Marble),
			partSpec("PhoenixBody", "Ball", Vector3.new(1.18, 1.22, 1.48), CFrame.new(0, 1.48, 0), Color3.fromRGB(255, 148, 86), Enum.Material.Neon, nil, true),
			partSpec("WingLeft", "Wedge", Vector3.new(0.24, 1.85, 1.55), CFrame.new(-1.18, 2.02, 0) * CFrame.Angles(0, 0, math.rad(46)), Color3.fromRGB(255, 218, 96), Enum.Material.Neon, nil, true),
			partSpec("WingRight", "Wedge", Vector3.new(0.24, 1.85, 1.55), CFrame.new(1.18, 2.02, 0) * CFrame.Angles(0, 0, math.rad(-46)), Color3.fromRGB(45, 245, 216), Enum.Material.Neon, nil, true),
			partSpec("DawnHalo", "Cylinder", Vector3.new(0.14, 1.85, 1.85), CFrame.new(0, 2.32, 0.45) * CFrame.Angles(0, math.rad(90), 0), Color3.fromRGB(255, 242, 168), Enum.Material.Neon, nil, true),
			partSpec("CrestHead", "Wedge", Vector3.new(0.36, 0.78, 0.68), CFrame.new(0, 2.48, -0.45), Color3.fromRGB(255, 232, 132), Enum.Material.Metal),
		},
	},
	AnitunStormIdol = {
		id = "AnitunStormIdol",
		name = "Anitun Tabu Storm Idol",
		rarity = "Celestial",
		setId = "AlamatLegends",
		basePhpPerMin = 850000000000,
		silhouette = "StormIdol",
		primaryColor = Color3.fromRGB(118, 214, 255),
		accentColor = Color3.fromRGB(168, 85, 247),
		modelParts = {
			partSpec("CloudBase", "Ball", Vector3.new(2.15, 0.58, 2.15), CFrame.new(0, 0.29, 0), Color3.fromRGB(72, 86, 128), Enum.Material.SmoothPlastic),
			partSpec("IdolTorso", "Block", Vector3.new(1.05, 1.35, 0.85), CFrame.new(0, 1.28, 0), Color3.fromRGB(198, 234, 255), Enum.Material.Marble),
			partSpec("IdolHead", "Ball", Vector3.new(0.75, 0.78, 0.75), CFrame.new(0, 2.28, 0), Color3.fromRGB(218, 244, 255), Enum.Material.Marble),
			partSpec("BoltLeft", "Block", Vector3.new(0.24, 1.55, 0.24), CFrame.new(-0.98, 1.72, 0) * CFrame.Angles(0, 0, math.rad(24)), Color3.fromRGB(45, 245, 216), Enum.Material.Neon, nil, true),
			partSpec("BoltRight", "Block", Vector3.new(0.24, 1.55, 0.24), CFrame.new(0.98, 1.72, 0) * CFrame.Angles(0, 0, math.rad(-24)), Color3.fromRGB(168, 85, 247), Enum.Material.Neon, nil, true),
			partSpec("StormRing", "Cylinder", Vector3.new(0.14, 2.35, 2.35), CFrame.new(0, 1.72, 0) * CFrame.Angles(math.rad(78), 0, 0), Color3.fromRGB(96, 224, 255), Enum.Material.Neon, nil, true),
		},
	},
	BathalaThrone = {
		id = "BathalaThrone",
		name = "Bathala Eternal Throne",
		rarity = "Celestial",
		setId = "AlamatLegends",
		basePhpPerMin = 1200000000000,
		silhouette = "Throne",
		primaryColor = Color3.fromRGB(255, 218, 72),
		accentColor = Color3.fromRGB(45, 245, 216),
		modelParts = {
			partSpec("DaisBase", "Cylinder", Vector3.new(0.38, 2.35, 2.35), CFrame.new(0, 0.19, 0) * CYL_UP, Color3.fromRGB(24, 30, 58), Enum.Material.Marble),
			partSpec("Seat", "Block", Vector3.new(1.45, 0.58, 1.25), CFrame.new(0, 0.68, 0), Color3.fromRGB(255, 209, 42), Enum.Material.Metal),
			partSpec("ArmLeft", "Block", Vector3.new(0.28, 0.72, 1.25), CFrame.new(-0.78, 1.05, 0), Color3.fromRGB(255, 218, 68), Enum.Material.Metal),
			partSpec("ArmRight", "Block", Vector3.new(0.28, 0.72, 1.25), CFrame.new(0.78, 1.05, 0), Color3.fromRGB(255, 218, 68), Enum.Material.Metal),
			partSpec("ThroneBack", "Block", Vector3.new(1.55, 1.95, 0.34), CFrame.new(0, 1.82, 0.52), Color3.fromRGB(255, 209, 42), Enum.Material.Metal),
			partSpec("CelestialHalo", "Cylinder", Vector3.new(0.16, 2.05, 2.05), CFrame.new(0, 2.38, 0.68) * CFrame.Angles(0, math.rad(90), 0), Color3.fromRGB(45, 245, 216), Enum.Material.Neon, nil, true),
			partSpec("EternalOrb", "Ball", Vector3.new(0.68, 0.68, 0.68), CFrame.new(0, 1.55, -0.05), Color3.fromRGB(235, 255, 255), Enum.Material.Neon, nil, true),
		},
	},
} :: { [TrophyId]: TrophyDef }

GameConfig.TrophyOrder = {
	-- Common (8)
	"BambooSipa",
	"ClayBanga",
	"TsinelasTrophy",
	"SorbetesCone",
	"KwekKwekSkewer",
	"SumanWrap",
	"TahoCup",
	"ToyTrumpo",
	-- Rare (8)
	"MiniJeepney",
	"TricycleSidecar",
	"WovenBilao",
	"BambooAlkansiya",
	"HaloHaloGoblet",
	"BarongBust",
	"PandesalBasket",
	"SungkaBoard",
	-- Epic (8)
	"GoldenSalakot",
	"GlowingParol",
	"LechonPlatter",
	"VintaSailboat",
	"KulintangGongs",
	"TamarawHorn",
	"ChocolateHills",
	"MayonCrest",
	-- Legendary (8)
	"SilverCarabao",
	"RizalMonument",
	"JeepneyCrown",
	"SantoNinoStandard",
	"BanaueTerraces",
	"HigantesMask",
	"AtiAtihanHeaddress",
	"MorionesHelm",
	-- Mythic (8)
	"MythicSarimanok",
	"IbongAdarna",
	"MakilingHarp",
	"KapreLantern",
	"TikbalangMane",
	"SirenaTrident",
	"BernabeGauntlet",
	"BathalaSunDisc",
	-- Celestial (8)
	"CelestialBakunawa",
	"MayariMoonCrest",
	"TalaCrown",
	"ApolakiChariot",
	"AmanSinayaOrb",
	"HananPhoenix",
	"AnitunStormIdol",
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
			{ level = 1, label = "Rookie Arm", requiredStat = 0, mult = 1.0 },
			{ level = 2, label = "Street Pitcher", requiredStat = 50, mult = 1.5 },
			{ level = 3, label = "Barangay Ace", requiredStat = 150, mult = 2.25 },
			{ level = 4, label = "Tsinelas Sniper", requiredStat = 350, mult = 3.5 },
			{ level = 5, label = "Fiesta Cannon", requiredStat = 700, mult = 5.0 },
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
			{ level = 1, label = "Rookie Swinger", requiredStat = 0, mult = 1.0 },
			{ level = 2, label = "Clay Crusher", requiredStat = 50, mult = 1.6 },
			{ level = 3, label = "Fiesta Slugger", requiredStat = 150, mult = 2.5 },
			{ level = 4, label = "Palayok Breaker", requiredStat = 350, mult = 4.0 },
			{ level = 5, label = "Grand Smasher", requiredStat = 700, mult = 6.0 },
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
			{ level = 1, label = "Hopper", requiredStat = 0, mult = 1.0 },
			{ level = 2, label = "Spring Step", requiredStat = 50, mult = 1.75 },
			{ level = 3, label = "Sky Vaulter", requiredStat = 150, mult = 2.8 },
			{ level = 4, label = "Cloud Leaper", requiredStat = 350, mult = 4.5 },
			{ level = 5, label = "Mythic Flyer", requiredStat = 700, mult = 7.0 },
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
			{ level = 1, label = "Slippery Grip", requiredStat = 0, mult = 1.0 },
			{ level = 2, label = "Bamboo Climber", requiredStat = 50, mult = 2.0 },
			{ level = 3, label = "Iron Palms", requiredStat = 150, mult = 3.25 },
			{ level = 4, label = "Summit Seeker", requiredStat = 350, mult = 5.5 },
			{ level = 5, label = "Fiesta King", requiredStat = 700, mult = 8.5 },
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
			{ level = 1, label = "Meadow Scout", requiredStat = 0, mult = 1.0 },
			{ level = 2, label = "Street Launcher", requiredStat = 100, mult = 2.25 },
			{ level = 3, label = "Plaza Sniper", requiredStat = 250, mult = 4.0 },
			{ level = 4, label = "Mythic Striker", requiredStat = 500, mult = 7.0 },
			{ level = 5, label = "Celestial Legend", requiredStat = 1000, mult = 12.0 },
		},
	},
} :: { [ProgressionGameId]: GameProgressionDef }

GameConfig.MapWaypoints = {
	{
		id = "MyBahay",
		label = "MY BAHAY",
		subtitle = "Your personal lot & trophy pedestals",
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
		subtitle = "Open 5 tiers of Palayok crates",
		accentColor = Color3.fromRGB(168, 85, 247),
		cframe = CFrame.lookAt(Vector3.new(-56, 5.2, -30), Vector3.new(-74, 5.2, -30)),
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

function GameConfig.getMapWaypoint(waypointId: string): MapWaypointDef?
	for _, wp in ipairs(GameConfig.MapWaypoints) do
		if wp.id == waypointId then
			return wp
		end
	end
	return nil
end

return GameConfig
