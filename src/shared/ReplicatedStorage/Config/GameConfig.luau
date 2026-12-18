--!strict
--[=[
	GameConfig.luau
	Shared configuration for the Barangay Fiesta Hub ("Laro ng Lahi").
	Defines Barya currency, Plaza & Sari-Sari Store coordinates, Shop items,
	and the 4 traditional Filipino minigame zones (Palo Sebo, Tumbang Preso,
	Luksong Tinik, Hampas Palayok).
]=]

export type MinigameId = "PaloSebo" | "TumbangPreso" | "LuksongTinik" | "HampasPalayok"

export type MinigameDef = {
	id: MinigameId,
	title: string,
	subtitle: string,
	actionVerb: string,
	accentColor: Color3,
	centerPos: Vector3,
	entryPadPos: Vector3,
	baseReward: number,
	maxRewardPerCall: number,
	cooldownSeconds: number,
}

export type ShopItemId = "RainbowTrail" | "GoldenTsinelas" | "FiestaSalakot" | "TurboBoots"

export type ShopItemDef = {
	id: ShopItemId,
	name: string,
	description: string,
	price: number,
	accentColor: Color3,
}

local GameConfig = {}

GameConfig.GameTitle = "BARANGAY FIESTA!"
GameConfig.CurrencyName = "Barya"
GameConfig.CurrencySymbol = "₱"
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

GameConfig.Plaza = {
	FloorTopY = 2,
	SpawnPos = Vector3.new(0, 5, 0),
	ShopBoothPos = Vector3.new(34, 2, -34),
	ShopPadPos = Vector3.new(26, 2.3, -26),
}

-- Living Barangay environment landmarks (shared across builder & future controllers)
GameConfig.Environment = {
	CourtCenter = Vector3.new(0, 2, 0),
	CourtOuterSize = Vector3.new(76, 0.5, 76),
	CourtPlaySize = Vector3.new(56, 0.55, 40),
	StagePos = Vector3.new(-46, 2, -46),
	DykeZ = -78,
	RiverCenterZ = -98,
	RiverWidth = 28,
	BridgeCenterX = 0,
	LookoutPos = Vector3.new(0, 2, -124),
}

-- Canonical geometry constants shared by BarangayBuilder & FiestaController
GameConfig.ZoneGeometry = {
	PaloSebo = {
		PoleBasePos = Vector3.new(0, 2, -52),
		PoleHeight = 32,
		PoleRadius = 0.85,
		MatRadius = 11,
	},
	TumbangPreso = {
		ThrowLineX = 42,
		CanBasePos = Vector3.new(66, 2, 0),
		CanHeight = 3.2,
		CanRadius = 1.25,
		LaneZ = 0,
	},
	LuksongTinik = {
		LaneStartX = -40,
		BarX = -56,
		LaneEndX = -70,
		LaneZ = 0,
		BaseBarHeight = 2.4,
		BarRisePerRound = 1.15,
	},
	HampasPalayok = {
		ArchCenterPos = Vector3.new(0, 2, 52),
		ArchHeight = 18,
		RopeLength = 8.5,
		PotRadius = 2.2,
		PlayerPos = Vector3.new(0, 5, 45),
	},
}

GameConfig.Minigames = {
	PaloSebo = {
		id = "PaloSebo",
		title = "PALO SEBO",
		subtitle = "Tap fast to climb the greased bamboo pole!",
		actionVerb = "CLIMB!",
		accentColor = Color3.fromRGB(239, 68, 68),
		centerPos = Vector3.new(0, 2, -52),
		entryPadPos = Vector3.new(0, 2.3, -34),
		baseReward = 45,
		maxRewardPerCall = 120,
		cooldownSeconds = 0.8,
	},
	TumbangPreso = {
		id = "TumbangPreso",
		title = "TUMBANG PRESO",
		subtitle = "Aim & throw your Tsinelas to knock down the can!",
		actionVerb = "THROW!",
		accentColor = Color3.fromRGB(56, 189, 248),
		centerPos = Vector3.new(54, 2, 0),
		entryPadPos = Vector3.new(34, 2.3, 0),
		baseReward = 20,
		maxRewardPerCall = 100,
		cooldownSeconds = 0.8,
	},
	LuksongTinik = {
		id = "LuksongTinik",
		title = "LUKSONG TINIK",
		subtitle = "Time your jump to clear the rising bar!",
		actionVerb = "JUMP!",
		accentColor = Color3.fromRGB(34, 197, 94),
		centerPos = Vector3.new(-54, 2, 0),
		entryPadPos = Vector3.new(-34, 2.3, 0),
		baseReward = 15,
		maxRewardPerCall = 150,
		cooldownSeconds = 0.7,
	},
	HampasPalayok = {
		id = "HampasPalayok",
		title = "HAMPAS PALAYOK",
		subtitle = "Swing when the clay pot crosses the star!",
		actionVerb = "SWING!",
		accentColor = Color3.fromRGB(255, 168, 38),
		centerPos = Vector3.new(0, 2, 52),
		entryPadPos = Vector3.new(0, 2.3, 34),
		baseReward = 30,
		maxRewardPerCall = 140,
		cooldownSeconds = 0.7,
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
		accentColor = Color3.fromRGB(56, 189, 248),
	},
	{
		id = "GoldenTsinelas",
		name = "Golden Tsinelas",
		description = "Throws a shiny gold slipper & gives +15% Barya!",
		price = 120,
		accentColor = Color3.fromRGB(255, 209, 42),
	},
	{
		id = "FiestaSalakot",
		name = "Fiesta Salakot Hat",
		description = "Classic woven Salakot hat with golden sparkles!",
		price = 180,
		accentColor = Color3.fromRGB(239, 68, 68),
	},
	{
		id = "TurboBoots",
		name = "Turbo Fiesta Boots",
		description = "Run super fast (+8 speed) around the Barangay!",
		price = 250,
		accentColor = Color3.fromRGB(34, 197, 94),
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

return GameConfig
