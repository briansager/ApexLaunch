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

local shopBoothPos = Vector3.new(50, 2, -46)
local shopOriginCFrame = CFrame.lookAt(shopBoothPos, Vector3.new(0, shopBoothPos.Y, 0))
local shopPadCFrame = shopOriginCFrame * CFrame.new(0, 0.3, -9.2)

GameConfig.Plaza = {
	FloorTopY = 2,
	SpawnPos = Vector3.new(29, 5, 12), -- Offset laterally so East hoop pole never bisects Tumbang Preso sign
	ShopBoothPos = shopBoothPos,
	ShopOriginCFrame = shopOriginCFrame,
	ShopPadCFrame = shopPadCFrame,
	ShopPadPos = shopPadCFrame.Position,
	ShowcasePos = Vector3.new(20, 2, -26),
}

-- Scaled Living Barangay environment landmarks (shared across builder & controllers)
GameConfig.Environment = {
	CourtCenter = Vector3.new(0, 2, 0),
	CourtOuterSize = Vector3.new(92, 0.5, 92),
	CourtPlaySize = Vector3.new(68, 0.55, 48),
	StagePos = Vector3.new(-62, 2, -62),
	DykeZ = -102,
	RiverCenterZ = -124,
	RiverWidth = 34,
	BridgeCenterX = 0,
	LookoutPos = Vector3.new(0, 2, -156),
}

-- Canonical geometry constants shared by BarangayBuilder & FiestaController
GameConfig.ZoneGeometry = {
	PaloSebo = {
		PoleBasePos = Vector3.new(0, 2, -66),
		PoleHeight = 32,
		PoleRadius = 0.85,
		MatRadius = 12,
	},
	TumbangPreso = {
		ThrowLineX = 54,
		CanBasePos = Vector3.new(78, 2, 0),
		CanHeight = 3.2,
		CanRadius = 1.25,
		LaneZ = 0,
	},
	LuksongTinik = {
		LaneStartX = -52,
		BarX = -68,
		LaneEndX = -82,
		LaneZ = 0,
		BaseBarHeight = 2.2,
		BarRisePerRound = 1.05,
	},
	HampasPalayok = {
		ArchCenterPos = Vector3.new(0, 2, 66),
		ArchHeight = 18,
		RopeLength = 8.5,
		PotRadius = 2.3,
		PlayerPos = Vector3.new(0, 5, 59),
	},
	TrainingCorner = {
		PadPos = Vector3.new(34, 2.3, 18),
		StandPos = Vector3.new(38, 5, 18),
		TargetPos = Vector3.new(54, 2, 18),
		AutoGainPerThrow = 5,
		BonusTapGain = 15,
		AutoIntervalSeconds = 1.2,
	},
}

-- Unlockable Tumbang Preso Throwing Lines (driven by Throw Power from Training Corner)
GameConfig.ThrowLines = {
	{
		id = 1,
		name = "Rookie Line",
		requiredPower = 0,
		multiplier = 1.0,
		throwLineX = 54,
		color = Color3.fromRGB(255, 255, 255),
	},
	{
		id = 2,
		name = "Barangay Champion Line",
		requiredPower = 100,
		multiplier = 1.5,
		throwLineX = 48,
		color = Color3.fromRGB(255, 209, 42),
	},
	{
		id = 3,
		name = "Fiesta Legend Line",
		requiredPower = 250,
		multiplier = 2.0,
		throwLineX = 42,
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
		centerPos = Vector3.new(0, 2, -66),
		entryPadPos = Vector3.new(0, 2.3, -44),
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
		centerPos = Vector3.new(66, 2, 0),
		entryPadPos = Vector3.new(44, 2.3, 0),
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
		centerPos = Vector3.new(-66, 2, 0),
		entryPadPos = Vector3.new(-44, 2.3, 0),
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
		centerPos = Vector3.new(0, 2, 66),
		entryPadPos = Vector3.new(0, 2.3, 44),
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

return GameConfig
