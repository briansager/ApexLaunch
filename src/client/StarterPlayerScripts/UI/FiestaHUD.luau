--!strict
--[=[
	FiestaHUD.luau
	Shoot-an-Animal-style Barangay Fiesta Hub HUD:
	- Left-side chunky cartoon HUD stack: Shop (red), Index (blue), Map (green), Games (orange),
	  Range counter pill, and Php counter pill with live Php/s income
	- Top-right bar: Plaza, My Bahay, Stats, Music toggle, Aa Big-Text toggle (1.0 <-> 1.16),
	  and [TEMP] +100T Php QA helper button
	- Right-side "My Folklore" toggle & slide-out drawer (ON YOUR YARD: X/Y, ROAM/PICK UP, SELL, EQUIP BEST)
	- Tabbed 80-Folklore Fiesta Index Modal (World / Mystery / Special tabs, biome list, 4x2 3D grid,
	  right-hand 3D Preview with moveStyle tag & Trail Reward panel)
	- Horizontal 3-Card Gear Shop Modal (all 21 launchers, 3D ViewportFrame, Luck Dice badges, range bonus)
	- Bottom Tool & Trophy Hotbar ([1] Equipped Launcher + [2..5] Folklore) + Top Pop-Up Unlock Banners
	- Scoped Range Overlay (Tirador Scope vignette + crosshair, SHOOT A TARGET!, W/S ZOOM slider, E LEAVE),
	  Training Overlay (RANGE + NEXT BIOME bar + LEAVE),
	  and 4-Beat Hatch Reveal Overlay (Starburst -> 5-Die Multiplicative Luck -> 7-Tier Colossal Palayok -> 3D Reward)
	- Uses ONLY Enum.Font.FredokaOne, Enum.Font.Cartoon, and Enum.Font.SourceSansBold
]=]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local GameConfig = require(ReplicatedStorage:WaitForChild("Config"):WaitForChild("GameConfig"))
local CfgAny = GameConfig :: any

export type MinigameId = GameConfig.MinigameId
export type ShopItemId = GameConfig.ShopItemId
export type GachaCrateId = GameConfig.GachaCrateId
export type TrophyId = GameConfig.TrophyId

export type TrophyOwnedState = {
	level: number,
	bestVariant: string,
	count: number,
}

export type TrophyInstance = {
	uid: string,
	trophyId: string,
	sizeTier: string,
	phpPerSec: number,
	equippedSlot: number?,
}

export type UnlockAlertEntry = {
	kind: string,
	targetId: string,
	title: string?,
	cost: number?,
}

export type HatchDiceResult = {
	tier: string,
	mult: number,
}

export type HatchRevealPayload = {
	ok: boolean?,
	diceResults: { HatchDiceResult }?,
	totalLuck: number?,
	sizeTier: string?,
	sizeLabel: string?,
	oddsText: string?,
	trophyId: string,
	trophyName: string?,
	rarity: string?,
	phpPerSec: number?,
	uid: string?,
	biomeId: string?,
	biomeName: string?,
}

export type GameStatEntry = {
	level: number,
	statValue: number,
	bestStreak: number?,
	hits: number?,
	smashes: number?,
	bestCombo: number?,
	maxStack: number?,
	clears: number?,
	maxHeight: number?,
	summits: number?,
	rangePower: number?,
	farHits: number?,
	reachMult: number?,
	reachLabel: string?,
}

export type DisplayedTrophyEntry = {
	slot: number?,
	slotIdx: number?,
	trophyId: string,
	variant: string?,
	variantId: string?,
	level: number?,
	rate: number?,
	ratePerMin: number?,
}

export type ShopState = {
	barya: number,
	throwPower: number?,
	owned: { [string]: boolean },
	equipped: { [string]: boolean },
	trophies: { [string]: TrophyOwnedState }?,
	equippedTrophy: string?,
	lotId: number?,
	houseStage: number?,
	lotStoredPhp: number?,
	lotPhpPerMin: number?,
	lotPhpPerSec: number?,
	unlockedGames: { [string]: boolean }?,
	gameStats: { [string]: GameStatEntry }?,
	displayedTrophies: { DisplayedTrophyEntry }?,
	ownedGear: { [string]: boolean }?,
	equippedGearId: string?,
	dummyStage: number?,
	penSlotTier: number?,
	maxPenSlots: number?,
	unlockedTrails: { [string]: boolean }?,
	equippedTrailId: string?,
	trophyInstances: { TrophyInstance }?,
	discoveredTrophies: { [string]: boolean }?,
	unlockAlerts: { UnlockAlertEntry }?,
}

export type GachaRevealPayload = {
	trophyId: string,
	trophyName: string,
	rarity: string,
	variantId: string?,
	variantLabel: string?,
	variantMultiplier: number?,
	phpPerMin: number?,
	phpPerSec: number?,
	isDuplicate: boolean?,
	newLevel: number?,
	bonusPhp: number?,
}

export type MinigameMeterState = {
	label: string,
	value01: number,
	showNeedle: boolean?,
	sweetSpotStart: number?,
	sweetSpotEnd: number?,
	scoreText: string,
	actionText: string,
}

export type FiestaHUDController = {
	screenGui: ScreenGui,
	updateShopState: (self: FiestaHUDController, state: ShopState) -> (),
	updateProgressionState: (
		self: FiestaHUDController,
		unlockedGames: { [string]: boolean }?,
		gameStats: { [string]: GameStatEntry }?
	) -> (),
	pulsePhpCounter: (self: FiestaHUDController) -> (),
	pulseCashPill: (self: FiestaHUDController, delta: number?) -> (),
	playCelebration: (self: FiestaHUDController, title: string, subtitle: string?, accentColor: Color3?) -> (),
	playConfettiBurst: (self: FiestaHUDController, accentColor: Color3?, count: number?) -> (),
	setPlazaPrompt: (self: FiestaHUDController, promptText: string?, quickPlayLabel: string?) -> (),
	setArrivalHint: (self: FiestaHUDController, text: string?) -> (),
	setRangeHUD: (self: FiestaHUDController, visible: boolean, maxRangeStuds: number?, currentZoneName: string?) -> (),
	setRangeOverlay: (self: FiestaHUDController, visible: boolean, biomeName: string?, zoomAlpha: number?) -> (),
	setScopeCrosshairPos: (self: FiestaHUDController, screenPos: Vector2?) -> (),
	setTrainingOverlay: (
		self: FiestaHUDController,
		visible: boolean,
		currentRange: number?,
		nextBiomeName: string?,
		nextBiomeRange: number?
	) -> (),
	playHatchReveal: (self: FiestaHUDController, result: HatchRevealPayload, onContinue: (() -> ())?) -> (),
	setHotbarSelection: (self: FiestaHUDController, slot: number) -> (),
	enterMinigameUI: (self: FiestaHUDController, def: GameConfig.MinigameDef) -> (),
	updateMinigameMeter: (self: FiestaHUDController, meter: MinigameMeterState) -> (),
	exitMinigameUI: (self: FiestaHUDController) -> (),
	enterTrainingUI: (self: FiestaHUDController, throwPower: number) -> (),
	updateTrainingUI: (self: FiestaHUDController, throwPower: number) -> (),
	exitTrainingUI: (self: FiestaHUDController) -> (),
	setTrainingBonusVisible: (self: FiestaHUDController, visible: boolean, xScale: number?, yScale: number?) -> (),
	setShopOpen: (self: FiestaHUDController, isOpen: boolean) -> (),
	isShopOpen: (self: FiestaHUDController) -> boolean,
	setGamesOpen: (self: FiestaHUDController, isOpen: boolean) -> (),
	isGamesOpen: (self: FiestaHUDController) -> boolean,
	setIndexOpen: (self: FiestaHUDController, isOpen: boolean) -> (),
	isIndexOpen: (self: FiestaHUDController) -> boolean,
	setGachaOpen: (self: FiestaHUDController, isOpen: boolean) -> (),
	isGachaOpen: (self: FiestaHUDController) -> boolean,
	setDisplayedOpen: (self: FiestaHUDController, isOpen: boolean) -> (),
	isDisplayedOpen: (self: FiestaHUDController) -> boolean,
	setMapOpen: (self: FiestaHUDController, isOpen: boolean) -> (),
	isMapOpen: (self: FiestaHUDController) -> boolean,
	setStatsOpen: (self: FiestaHUDController, isOpen: boolean) -> (),
	isStatsOpen: (self: FiestaHUDController) -> boolean,
	isDetailsOpen: (self: FiestaHUDController) -> boolean,
	openDetailsModal: (self: FiestaHUDController) -> (),
	isAnyModalOpen: (self: FiestaHUDController) -> boolean,
	playGachaReveal: (self: FiestaHUDController, result: GachaRevealPayload, onContinue: (() -> ())?) -> (),
	playGachaSpectacleUI: (self: FiestaHUDController, payload: GachaRevealPayload, onContinue: (() -> ())?) -> (),
	showTrophyReveal: (self: FiestaHUDController, payload: GachaRevealPayload, onContinue: (() -> ())?) -> (),
	showServerBanner: (self: FiestaHUDController, text: string, accentColor: Color3?) -> (),
	showServerAnnouncement: (self: FiestaHUDController, text: string, accentColor: Color3?) -> (),
	showUpgradeCelebration: (self: FiestaHUDController, stageDef: GameConfig.BahayStageDef) -> (),
	showToast: (self: FiestaHUDController, message: string, bgColor: Color3?) -> (),
	showRewardToast: (self: FiestaHUDController, message: string, bgColor: Color3?) -> (),
	clearToast: (self: FiestaHUDController) -> (),
	onActionPressed: (self: FiestaHUDController, callback: () -> ()) -> (),
	onExitPressed: (self: FiestaHUDController, callback: () -> ()) -> (),
	onLeaveTrainingPressed: (self: FiestaHUDController, callback: () -> ()) -> (),
	onTrainingBonusClicked: (self: FiestaHUDController, callback: () -> ()) -> (),
	onPlazaPressed: (self: FiestaHUDController, callback: () -> ()) -> (),
	onHomePressed: (self: FiestaHUDController, callback: () -> ()) -> (),
	onQuickPlayPressed: (self: FiestaHUDController, callback: () -> ()) -> (),
	onGameSelected: (self: FiestaHUDController, callback: (MinigameId) -> ()) -> (),
	onShopItemClicked: (self: FiestaHUDController, callback: (ShopItemId) -> ()) -> (),
	onGachaCrateClicked: (self: FiestaHUDController, callback: (GachaCrateId) -> ()) -> (),
	onTrophyCarryClicked: (self: FiestaHUDController, callback: (TrophyId) -> ()) -> (),
	onTrophyPlaceClicked: (self: FiestaHUDController, callback: (TrophyId) -> ()) -> (),
	setEquipBestHandler: (self: FiestaHUDController, callback: () -> ()) -> (),
	setEquipBestVisible: (self: FiestaHUDController, visible: boolean) -> (),
	setMapTeleportHandler: (self: FiestaHUDController, callback: (waypointId: string) -> ()) -> (),
	setUnlockGameHandler: (self: FiestaHUDController, callback: (gameId: string) -> ()) -> (),
	setAddInfiniteMoneyHandler: (self: FiestaHUDController, callback: () -> ()) -> (),
	setMusicToggleHandler: (self: FiestaHUDController, callback: (muted: boolean) -> ()) -> (),
	setMusicMuted: (self: FiestaHUDController, muted: boolean) -> (),
	setBuyGearHandler: (self: FiestaHUDController, callback: (gearId: string) -> ()) -> (),
	setEquipGearHandler: (self: FiestaHUDController, callback: (gearId: string) -> ()) -> (),
	setSellTrophyHandler: (self: FiestaHUDController, callback: (uid: string) -> ()) -> (),
	setPickUpTrophyHandler: (self: FiestaHUDController, callback: (uid: string) -> ()) -> (),
	setEquipTrailHandler: (self: FiestaHUDController, callback: (biomeId: string) -> ()) -> (),
	setUnlockBannerBuyHandler: (self: FiestaHUDController, callback: (kind: string, targetId: string) -> ()) -> (),
	setHotbarSelectHandler: (self: FiestaHUDController, callback: (slot: number) -> ()) -> (),
	setRangeLeaveHandler: (self: FiestaHUDController, callback: () -> ()) -> (),
	setTrainLeaveHandler: (self: FiestaHUDController, callback: () -> ()) -> (),
	setOnboardingBanner: (
		self: FiestaHUDController,
		visible: boolean,
		title: string?,
		subtitle: string?,
		highlightTopRight: boolean?
	) -> (),
	setOnboardingSkipHandler: (self: FiestaHUDController, callback: () -> ()) -> (),
	destroy: (self: FiestaHUDController) -> (),
}

local FiestaHUD = {}

-- Module-level shared handler slots (grouped in one table to keep top-level locals lean)
local globalHandlers: {
	musicMuted: boolean,
	musicToggle: ((muted: boolean) -> ())?,
	activeMusicVisualUpdater: ((boolean) -> ())?,
	equipBest: (() -> ())?,
	mapTeleport: ((waypointId: string) -> ())?,
	unlockGame: ((gameId: string) -> ())?,
	-- [TEMP QA TEST HELPER - REMOVE BEFORE RELEASE]
	addInfiniteMoney: (() -> ())?,
	buyGear: ((gearId: string) -> ())?,
	equipGear: ((gearId: string) -> ())?,
	sellTrophy: ((uid: string) -> ())?,
	pickUpTrophy: ((uid: string) -> ())?,
	equipTrail: ((biomeId: string) -> ())?,
	unlockBannerBuy: ((kind: string, targetId: string) -> ())?,
	hotbarSelect: ((slot: number) -> ())?,
	rangeLeave: (() -> ())?,
	trainLeave: (() -> ())?,
	onboardingSkip: (() -> ())?,
} = {
	musicMuted = false,
}

function FiestaHUD.setMusicToggleHandler(callback: (muted: boolean) -> ())
	globalHandlers.musicToggle = callback
end

function FiestaHUD.setMusicMuted(muted: boolean)
	globalHandlers.musicMuted = muted
	if globalHandlers.activeMusicVisualUpdater then
		globalHandlers.activeMusicVisualUpdater(muted)
	end
end

function FiestaHUD.setEquipBestHandler(callback: () -> ())
	globalHandlers.equipBest = callback
end

function FiestaHUD.setMapTeleportHandler(callback: (waypointId: string) -> ())
	globalHandlers.mapTeleport = callback
end

function FiestaHUD.setUnlockGameHandler(callback: (gameId: string) -> ())
	globalHandlers.unlockGame = callback
end

-- [TEMP QA TEST HELPER - REMOVE BEFORE RELEASE]
function FiestaHUD.setAddInfiniteMoneyHandler(callback: () -> ())
	globalHandlers.addInfiniteMoney = callback
end

function FiestaHUD.setBuyGearHandler(callback: (gearId: string) -> ())
	globalHandlers.buyGear = callback
end

function FiestaHUD.setEquipGearHandler(callback: (gearId: string) -> ())
	globalHandlers.equipGear = callback
end

function FiestaHUD.setSellTrophyHandler(callback: (uid: string) -> ())
	globalHandlers.sellTrophy = callback
end

function FiestaHUD.setPickUpTrophyHandler(callback: (uid: string) -> ())
	globalHandlers.pickUpTrophy = callback
end

function FiestaHUD.setEquipTrailHandler(callback: (biomeId: string) -> ())
	globalHandlers.equipTrail = callback
end

function FiestaHUD.setUnlockBannerBuyHandler(callback: (kind: string, targetId: string) -> ())
	globalHandlers.unlockBannerBuy = callback
end

function FiestaHUD.setHotbarSelectHandler(callback: (slot: number) -> ())
	globalHandlers.hotbarSelect = callback
end

function FiestaHUD.setRangeLeaveHandler(callback: () -> ())
	globalHandlers.rangeLeave = callback
end

function FiestaHUD.setTrainLeaveHandler(callback: () -> ())
	globalHandlers.trainLeave = callback
end

function FiestaHUD.setOnboardingSkipHandler(callback: () -> ())
	globalHandlers.onboardingSkip = callback
end

local C = GameConfig.Colors

local PALETTE = {
	SilhouetteDark = Color3.fromRGB(22, 24, 30),
	SilhouetteWell = Color3.fromRGB(206, 198, 186),
	UnlockedAmbient = Color3.fromRGB(195, 195, 205),
	UnlockedLight = Color3.fromRGB(255, 250, 240),
	MusicActive = Color3.fromRGB(255, 148, 46),
	MusicMuted = Color3.fromRGB(108, 56, 62),
	BigTextOff = Color3.fromRGB(56, 189, 248),
	BigTextOn = Color3.fromRGB(34, 197, 94),
	OrangeBadge = Color3.fromRGB(249, 115, 22),
	BlueDrawer = Color3.fromRGB(37, 99, 235),
	TempQA = Color3.fromRGB(192, 38, 211),
	DarkPill = Color3.fromRGB(22, 26, 38),
	GreenText = Color3.fromRGB(134, 239, 172),
	GreenDarkBg = Color3.fromRGB(20, 62, 38),
	MutedBtn = Color3.fromRGB(148, 142, 136),
	CardLocked = Color3.fromRGB(230, 224, 214),
}

local TWEENS = {
	Pop = TweenInfo.new(0.24, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
	ModalOpen = TweenInfo.new(0.22, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
	ModalClose = TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
	Hover = TweenInfo.new(0.11, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
	Press = TweenInfo.new(0.08, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
	SpringBack = TweenInfo.new(0.20, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
	Pulse = TweenInfo.new(0.22, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
	Scale = TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
	Fast = TweenInfo.new(0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
	Stagger = TweenInfo.new(0.18, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
	FloatPop = TweenInfo.new(0.82, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
	GoldFade = TweenInfo.new(0.42, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
}

local STAGGER_SERIALS: { [Instance]: number } = {}

local CONFETTI_COLORS: { Color3 } = {
	Color3.fromRGB(255, 209, 42),
	Color3.fromRGB(239, 68, 68),
	Color3.fromRGB(34, 197, 94),
	Color3.fromRGB(56, 189, 248),
	Color3.fromRGB(244, 114, 182),
	Color3.fromRGB(249, 115, 22),
	Color3.fromRGB(255, 255, 255),
}

local MODAL_MOTION = {
	DrawerOpenPos = UDim2.new(1, -12, 0.5, 0),
	DrawerClosedPos = UDim2.new(1, 56, 0.5, 0),
	Serials = {} :: { [Frame]: number },
	Closing = {} :: { [Frame]: boolean },
}

local SHIMMER_RARITY_GRADIENTS: { [string]: ColorSequence } = {
	Legendary = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(245, 168, 24)),
		ColorSequenceKeypoint.new(0.38, Color3.fromRGB(255, 214, 64)),
		ColorSequenceKeypoint.new(0.5, Color3.fromRGB(255, 255, 232)),
		ColorSequenceKeypoint.new(0.62, Color3.fromRGB(255, 214, 64)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(245, 168, 24)),
	}),
	Mythic = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(168, 48, 255)),
		ColorSequenceKeypoint.new(0.36, Color3.fromRGB(244, 72, 182)),
		ColorSequenceKeypoint.new(0.5, Color3.fromRGB(255, 238, 255)),
		ColorSequenceKeypoint.new(0.64, Color3.fromRGB(244, 72, 182)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(168, 48, 255)),
	}),
	Celestial = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(56, 224, 255)),
		ColorSequenceKeypoint.new(0.28, Color3.fromRGB(168, 124, 255)),
		ColorSequenceKeypoint.new(0.5, Color3.fromRGB(255, 255, 255)),
		ColorSequenceKeypoint.new(0.72, Color3.fromRGB(255, 224, 112)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(56, 224, 255)),
	}),
}

local CONTROL_REMINDERS: { [MinigameId]: string } = {
	PaloSebo = "Tap SPACE or CLIMB to beat the grease!",
	TumbangPreso = "Press SPACE to lock aim & throw! (SHIFT = Lock Aim)",
	LuksongTinik = "Press SPACE or JUMP right before the hurdle!",
	HampasPalayok = "Press SPACE or SWING when the pot hits the star!",
}

local RARITY_ESCALATION_ORDER: { string } = {
	"Common",
	"Uncommon",
	"Rare",
	"Epic",
	"Legendary",
	"Mythic",
	"Celestial",
}

local FALLBACK_SIZE_TIERS: { { id: string, label: string, oddsText: string, color: Color3 } } = {
	{ id = "Normal", label = "NORMAL", oddsText = "1 in 6", color = Color3.fromRGB(186, 194, 206) },
	{ id = "Big", label = "BIG", oddsText = "1 in 31", color = Color3.fromRGB(74, 222, 128) },
	{ id = "Large", label = "LARGE", oddsText = "1 in 80", color = Color3.fromRGB(56, 189, 248) },
	{ id = "Huge", label = "HUGE", oddsText = "1 in 280", color = Color3.fromRGB(192, 132, 252) },
	{ id = "Massive", label = "MASSIVE", oddsText = "1 in 1,440", color = Color3.fromRGB(255, 209, 42) },
	{ id = "Gigantic", label = "GIGANTIC", oddsText = "1 in 11,400", color = Color3.fromRGB(255, 108, 42) },
	{ id = "Colossal", label = "COLOSSAL!!!", oddsText = "1 in 34,800", color = Color3.fromRGB(255, 72, 214) },
}

local MOVE_STYLE_COLORS: { [string]: Color3 } = {
	FLYER = Color3.fromRGB(14, 165, 233),
	STRIDER = Color3.fromRGB(234, 88, 12),
	HOPPER = Color3.fromRGB(22, 163, 74),
	SPIRIT = Color3.fromRGB(147, 51, 234),
}

local function getMoveStyleBadge(moveStyle: string?): (string, Color3)
	local upper = if moveStyle and moveStyle ~= "" then string.upper(moveStyle) else "STRIDER"
	local col = MOVE_STYLE_COLORS[upper] or Color3.fromRGB(99, 102, 241)
	return upper, col
end

-- ============================================================================
-- SAFE GAMECONFIG ACCESSORS (Forward & Backward Compatible)
-- ============================================================================
local function formatPhp(amount: number): string
	return GameConfig.formatPhp(amount)
end

local function formatPhpPerSec(amount: number): string
	if type(CfgAny.formatPhpPerSec) == "function" then
		return CfgAny.formatPhpPerSec(amount)
	end
	return GameConfig.formatPhp(amount) .. "/s"
end

local function formatNum(amount: number): string
	return GameConfig.formatNumber(amount)
end

local function getRarityColor(rarity: string?): Color3
	if rarity and CfgAny.Rarities and CfgAny.Rarities[rarity] then
		return CfgAny.Rarities[rarity].color
	end
	if rarity == "Uncommon" then
		return Color3.fromRGB(74, 222, 128)
	end
	return C.SunYellow
end

local function getRarityLabel(rarity: string?): string
	if rarity and CfgAny.Rarities and CfgAny.Rarities[rarity] then
		return CfgAny.Rarities[rarity].label
	end
	return string.upper(rarity or "COMMON")
end

local function getSizeTierInfo(sizeTierId: string?): { id: string, label: string, oddsText: string, color: Color3 }
	local id = sizeTierId or "Normal"
	if type(CfgAny.SizeTiers) == "table" and CfgAny.SizeTiers[id] then
		local st = CfgAny.SizeTiers[id]
		return {
			id = st.id or id,
			label = st.label or string.upper(id),
			oddsText = st.oddsText or "1 in 6",
			color = st.color or C.SunYellow,
		}
	end
	for _, entry in ipairs(FALLBACK_SIZE_TIERS) do
		if entry.id == id or string.upper(entry.id) == string.upper(id) then
			return entry
		end
	end
	if type(CfgAny.getSizeTier) == "function" then
		local st = CfgAny.getSizeTier(id)
		if st then
			return {
				id = st.id or id,
				label = st.label or string.upper(id),
				oddsText = st.oddsText or "1 in 6",
				color = st.color or C.SunYellow,
			}
		end
	end
	return FALLBACK_SIZE_TIERS[1]
end

local function getDiceVisual(tier: string): (Color3, string)
	if CfgAny.DiceMults and CfgAny.DiceMults[tier] then
		local dm = CfgAny.DiceMults[tier]
		local lbl = string.format("x%d-%d", dm.minMult or 1, dm.maxMult or 2)
		return dm.color or C.SunYellow, lbl
	end
	return C.SunYellow, tier
end

local function getBiomeList(): { any }
	local out: { any } = {}
	if type(CfgAny.BiomeOrder) == "table" and type(CfgAny.Biomes) == "table" then
		for _, bid in ipairs(CfgAny.BiomeOrder) do
			local b = CfgAny.Biomes[bid]
			if b then
				table.insert(out, b)
			end
		end
	end
	return out
end

local function getGearList(): { any }
	local out: { any } = {}
	if type(CfgAny.GearOrder) == "table" and type(CfgAny.Gear) == "table" then
		for _, gid in ipairs(CfgAny.GearOrder) do
			local g = CfgAny.Gear[gid]
			if g then
				table.insert(out, g)
			end
		end
	end
	return out
end

-- ============================================================================
-- SHARED UI PRIMITIVES & 3D VIEWPORTFRAME HELPERS
-- ============================================================================
local function addCorner(parent: GuiObject, radius: number)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, radius)
	corner.Parent = parent
end

local function addStroke(parent: GuiObject, thickness: number, color: Color3?): UIStroke
	local stroke = Instance.new("UIStroke")
	stroke.Color = color or C.DarkOutline
	stroke.Thickness = thickness
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Parent = parent
	return stroke
end

local function addSizeConstraint(parent: GuiObject, minSize: Vector2, maxSize: Vector2)
	local constraint = Instance.new("UISizeConstraint")
	constraint.MinSize = minSize
	constraint.MaxSize = maxSize
	constraint.Parent = parent
end

local function addPadding(parent: GuiObject, left: number, right: number, top: number, bottom: number)
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft = UDim.new(0, left)
	pad.PaddingRight = UDim.new(0, right)
	pad.PaddingTop = UDim.new(0, top)
	pad.PaddingBottom = UDim.new(0, bottom)
	pad.Parent = parent
end

local function ensureUIScale(parent: GuiObject): UIScale
	local existing = parent:FindFirstChildOfClass("UIScale")
	if existing then
		return existing
	end
	local uiScale = Instance.new("UIScale")
	uiScale.Scale = 1
	uiScale.Parent = parent
	return uiScale
end

local function popWidget(widget: GuiObject, startScale: number?)
	local uiScale = ensureUIScale(widget)
	uiScale.Scale = startScale or 0.78
	TweenService:Create(uiScale, TWEENS.Pop, { Scale = 1 }):Play()
end

local function animateModalOpen(frame: Frame, scaleObj: UIScale?, isDrawer: boolean?)
	MODAL_MOTION.Serials[frame] = (MODAL_MOTION.Serials[frame] or 0) + 1
	MODAL_MOTION.Closing[frame] = nil
	local uiScale = scaleObj or ensureUIScale(frame)
	frame.Visible = true
	if isDrawer then
		frame.Position = MODAL_MOTION.DrawerClosedPos
		uiScale.Scale = 0.94
		TweenService:Create(frame, TWEENS.ModalOpen, { Position = MODAL_MOTION.DrawerOpenPos }):Play()
		TweenService:Create(uiScale, TWEENS.ModalOpen, { Scale = 1.0 }):Play()
	else
		uiScale.Scale = 0.84
		TweenService:Create(uiScale, TWEENS.ModalOpen, { Scale = 1.0 }):Play()
	end
end

local function animateModalClose(frame: Frame, scaleObj: UIScale?, isDrawer: boolean?, onClosed: (() -> ())?)
	if not frame.Visible then
		MODAL_MOTION.Closing[frame] = nil
		if onClosed then
			onClosed()
		end
		return
	end
	local serial = (MODAL_MOTION.Serials[frame] or 0) + 1
	MODAL_MOTION.Serials[frame] = serial
	MODAL_MOTION.Closing[frame] = true
	local uiScale = scaleObj or ensureUIScale(frame)
	local closeTween: Tween
	if isDrawer then
		TweenService:Create(frame, TWEENS.ModalClose, { Position = MODAL_MOTION.DrawerClosedPos }):Play()
		closeTween = TweenService:Create(uiScale, TWEENS.ModalClose, { Scale = 0.94 })
	else
		closeTween = TweenService:Create(uiScale, TWEENS.ModalClose, { Scale = 0.88 })
	end
	closeTween:Play()
	closeTween.Completed:Once(function()
		if MODAL_MOTION.Serials[frame] ~= serial then
			return
		end
		MODAL_MOTION.Closing[frame] = nil
		frame.Visible = false
		uiScale.Scale = 1.0
		if isDrawer then
			frame.Position = MODAL_MOTION.DrawerOpenPos
		end
		if onClosed then
			onClosed()
		end
	end)
end

local function applyRarityShimmer(
	stroke: UIStroke,
	rarity: string?,
	shimmerList: { UIGradient }?,
	initialRotation: number?
): UIGradient?
	local existing = stroke:FindFirstChild("RarityShimmerGrad")
	if existing then
		existing:Destroy()
	end
	local seq = if rarity then SHIMMER_RARITY_GRADIENTS[rarity] else nil
	if not seq then
		return nil
	end
	stroke.Color = Color3.new(1, 1, 1)
	local grad = Instance.new("UIGradient")
	grad.Name = "RarityShimmerGrad"
	grad.Color = seq
	grad.Rotation = initialRotation or 0
	grad.Parent = stroke
	if shimmerList then
		table.insert(shimmerList, grad)
	end
	return grad
end

local function attachButtonJuice(button: GuiButton)
	if button:GetAttribute("ButtonJuiceAttached") then
		return
	end
	button:SetAttribute("ButtonJuiceAttached", true)

	local uiScale = ensureUIScale(button)
	local isHovered = false
	local activeTween: Tween? = nil

	local function tweenScale(targetScale: number, info: TweenInfo)
		if activeTween then
			activeTween:Cancel()
		end
		local tw = TweenService:Create(uiScale, info, { Scale = targetScale })
		activeTween = tw
		tw:Play()
	end

	button.MouseEnter:Connect(function()
		isHovered = true
		if button.Active then
			tweenScale(1.05, TWEENS.Hover)
		end
	end)
	button.MouseLeave:Connect(function()
		isHovered = false
		tweenScale(1.0, TWEENS.Press)
	end)
	button.MouseButton1Down:Connect(function()
		if button.Active then
			tweenScale(0.93, TWEENS.Press)
		end
	end)
	button.MouseButton1Up:Connect(function()
		local restScale = if isHovered and button.Active then 1.05 else 1.0
		tweenScale(restScale, TWEENS.SpringBack)
	end)
end

local function attachButtonBounce(button: GuiButton)
	attachButtonJuice(button)
end

local function staggerRevealChildren(container: GuiObject, maxItems: number?, stepDelay: number?)
	local serial = (STAGGER_SERIALS[container] or 0) + 1
	STAGGER_SERIALS[container] = serial

	local items: { GuiObject } = {}
	for _, child in ipairs(container:GetChildren()) do
		if child:IsA("GuiObject") and child.Visible then
			table.insert(items, child)
		end
	end
	table.sort(items, function(a: GuiObject, b: GuiObject): boolean
		return a.LayoutOrder < b.LayoutOrder
	end)

	local limit = math.min(#items, maxItems or 12)
	local delayStep = stepDelay or 0.02
	for idx = 1, limit do
		local item = items[idx]
		local uiScale = ensureUIScale(item)
		uiScale.Scale = 0.86
		local waitSec = (idx - 1) * delayStep
		if waitSec <= 0 then
			TweenService:Create(uiScale, TWEENS.Stagger, { Scale = 1.0 }):Play()
		else
			task.delay(waitSec, function()
				if STAGGER_SERIALS[container] ~= serial or item.Parent == nil then
					return
				end
				TweenService:Create(uiScale, TWEENS.Stagger, { Scale = 1.0 }):Play()
			end)
		end
	end
end

local function spawnFloatingPhpPopup(screenGui: ScreenGui, phpPill: Frame, delta: number)
	if delta <= 0 or not phpPill.Visible or screenGui.Parent == nil then
		return
	end
	local absPos = phpPill.AbsolutePosition
	local absSize = phpPill.AbsoluteSize
	local startX = if absSize.X > 0 then math.floor(absPos.X + absSize.X * 0.55) + math.random(-14, 18) else 156
	local startY = if absSize.Y > 0 then math.floor(absPos.Y + 4) else 320

	local popLbl = Instance.new("TextLabel")
	popLbl.Name = "FloatingPhpPopup"
	popLbl.AnchorPoint = Vector2.new(0.5, 1)
	popLbl.Position = UDim2.fromOffset(startX, startY)
	popLbl.Size = UDim2.fromOffset(180, 28)
	popLbl.BackgroundTransparency = 1
	popLbl.Text = "+" .. formatPhp(delta)
	popLbl.TextSize = 20
	popLbl.ZIndex = 72
	popLbl.Font = Enum.Font.FredokaOne
	popLbl.TextColor3 = C.SunYellow
	popLbl.TextStrokeColor3 = C.DarkOutline
	popLbl.TextStrokeTransparency = 0.05
	popLbl.Parent = screenGui

	local popScale = ensureUIScale(popLbl)
	popScale.Scale = 0.62
	TweenService:Create(popScale, TWEENS.Pop, { Scale = 1.06 }):Play()

	local driftTween = TweenService:Create(popLbl, TWEENS.FloatPop, {
		Position = UDim2.fromOffset(startX, startY - 42),
		TextTransparency = 1,
		TextStrokeTransparency = 1,
	})
	driftTween:Play()
	driftTween.Completed:Once(function()
		if popLbl.Parent then
			popLbl:Destroy()
		end
	end)
end

local function playCashPillPulse(screenGui: ScreenGui, phpPill: Frame, phpLbl: TextLabel, delta: number?)
	local uiScale = ensureUIScale(phpPill)
	uiScale.Scale = 1.13
	TweenService:Create(uiScale, TWEENS.Pulse, { Scale = 1.0 }):Play()

	phpPill.BackgroundColor3 = PALETTE.DarkPill:Lerp(C.SunYellow, 0.34)
	TweenService:Create(phpPill, TWEENS.GoldFade, { BackgroundColor3 = PALETTE.DarkPill }):Play()

	local pillStroke = phpPill:FindFirstChildOfClass("UIStroke")
	if pillStroke then
		pillStroke.Thickness = 5.0
		pillStroke.Color = Color3.fromRGB(255, 240, 148)
		TweenService:Create(pillStroke, TWEENS.GoldFade, { Thickness = 3.4, Color = C.SunYellow }):Play()
	end

	phpLbl.TextColor3 = C.SunYellow
	TweenService:Create(phpLbl, TWEENS.GoldFade, { TextColor3 = C.White }):Play()

	if delta and delta > 0 then
		spawnFloatingPhpPopup(screenGui, phpPill, delta)
	end
end

type ConfettiPiece = {
	frame: Frame,
	x: number,
	y: number,
	vx: number,
	vy: number,
	rotSpeed: number,
	swayPhase: number,
	swayAmp: number,
	age: number,
	lifetime: number,
}

local function spawnConfettiBurst(screenGui: ScreenGui, accentColor: Color3?, count: number?)
	if screenGui.Parent == nil then
		return
	end
	local layer = Instance.new("Frame")
	layer.Name = "CelebrationConfettiLayer"
	layer.Size = UDim2.fromScale(1, 1)
	layer.BackgroundTransparency = 1
	layer.BorderSizePixel = 0
	layer.ClipsDescendants = false
	layer.Active = false
	layer.ZIndex = 70
	layer.Parent = screenGui

	-- Crisp 2D radial starburst behind the top-center celebration banner
	local burstOrigin = Instance.new("Frame")
	burstOrigin.Name = "CelebrationStarburst"
	burstOrigin.AnchorPoint = Vector2.new(0.5, 0.5)
	burstOrigin.Position = UDim2.new(0.5, 0, 0, 94)
	burstOrigin.Size = UDim2.fromOffset(220, 220)
	burstOrigin.BackgroundTransparency = 1
	burstOrigin.ZIndex = 65
	burstOrigin.Parent = layer
	local burstScale = ensureUIScale(burstOrigin)
	burstScale.Scale = 0.35

	local burstCol = accentColor or C.SunYellow
	local rayFadeInfo = TweenInfo.new(0.42, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	for rayIdx = 1, 6 do
		local ray = Instance.new("Frame")
		ray.AnchorPoint = Vector2.new(0.5, 0.5)
		ray.Position = UDim2.fromScale(0.5, 0.5)
		ray.Size = UDim2.fromOffset(220, 12)
		ray.Rotation = (rayIdx - 1) * 30
		ray.BackgroundColor3 = if rayIdx % 2 == 1 then burstCol else C.SunYellow
		ray.BackgroundTransparency = 0.25
		ray.BorderSizePixel = 0
		ray.ZIndex = 65
		ray.Parent = burstOrigin
		addCorner(ray, 6)
		TweenService:Create(ray, rayFadeInfo, { BackgroundTransparency = 1 }):Play()
	end
	TweenService:Create(burstScale, rayFadeInfo, { Scale = 1.38 }):Play()
	TweenService:Create(burstOrigin, rayFadeInfo, { Rotation = 42 }):Play()

	local pieceCount = math.clamp(count or 28, 10, 40)
	local pieces: { ConfettiPiece } = {}
	for i = 1, pieceCount do
		local isDiamond = (i % 4 == 0)
		local w = if isDiamond then 9 else math.random(9, 14)
		local h = if isDiamond then 9 else math.random(5, 8)
		local pieceColor = if accentColor and (i % 3 == 1)
			then accentColor
			else CONFETTI_COLORS[((i - 1) % #CONFETTI_COLORS) + 1]

		local f = Instance.new("Frame")
		f.Name = "Confetti_" .. tostring(i)
		f.AnchorPoint = Vector2.new(0.5, 0.5)
		f.Size = UDim2.fromOffset(w, h)
		f.BackgroundColor3 = pieceColor
		f.BorderSizePixel = 0
		f.ZIndex = 70
		f.Parent = layer
		addCorner(f, if isDiamond then 2 else 3)

		local startX = math.random(-135, 135)
		local startY = 86 + math.random(-14, 18)
		f.Position = UDim2.new(0.5, startX, 0, startY)
		f.Rotation = math.random(0, 359)

		table.insert(pieces, {
			frame = f,
			x = startX,
			y = startY,
			vx = math.random(-270, 270),
			vy = math.random(-245, -75),
			rotSpeed = math.random(-420, 420),
			swayPhase = math.random() * math.pi * 2,
			swayAmp = math.random(18, 46),
			age = 0,
			lifetime = 1.15 + math.random() * 0.45,
		})
	end

	local elapsed = 0
	local conn: RBXScriptConnection? = nil
	conn = RunService.RenderStepped:Connect(function(dt: number)
		elapsed += dt
		if layer.Parent == nil or elapsed >= 1.85 then
			if conn then
				conn:Disconnect()
				conn = nil
			end
			if layer.Parent then
				layer:Destroy()
			end
			return
		end

		local alive = 0
		for _, p in ipairs(pieces) do
			p.age += dt
			if p.age < p.lifetime then
				alive += 1
				p.vy += 580 * dt
				p.vx *= math.max(0, 1 - 1.15 * dt)
				p.x += (p.vx + math.sin(p.age * 7.5 + p.swayPhase) * p.swayAmp) * dt
				p.y += p.vy * dt
				p.frame.Position = UDim2.new(0.5, math.floor(p.x + 0.5), 0, math.floor(p.y + 0.5))
				p.frame.Rotation = (p.frame.Rotation + p.rotSpeed * dt) % 360
				local remaining = p.lifetime - p.age
				if remaining < 0.4 then
					p.frame.BackgroundTransparency = math.clamp(1 - (remaining / 0.4), 0, 1)
				end
			else
				p.frame.Visible = false
			end
		end

		if alive == 0 then
			if conn then
				conn:Disconnect()
				conn = nil
			end
			if layer.Parent then
				layer:Destroy()
			end
		end
	end)
end

local function computeCompletedBiomes(
	discovered: { [string]: boolean },
	trophies: { [string]: TrophyOwnedState },
	unlockedTrails: { [string]: boolean }
): { [string]: boolean }
	local completed: { [string]: boolean } = {}
	for _, b in ipairs(getBiomeList()) do
		local bid = tostring(b.id)
		local trailId = tostring(b.trailId or b.id)
		if unlockedTrails[trailId] == true or unlockedTrails[bid] == true then
			completed[bid] = true
		else
			local tids: { string } = b.trophyIds or {}
			if #tids > 0 then
				local allFound = true
				for _, tid in ipairs(tids) do
					if discovered[tid] ~= true and trophies[tid] == nil then
						allFound = false
						break
					end
				end
				if allFound then
					completed[bid] = true
				end
			end
		end
	end
	return completed
end

local function styleBoldText(label: TextLabel | TextButton, font: Enum.Font)
	label.Font = font
	label.TextColor3 = C.White
	label.TextStrokeColor3 = C.DarkOutline
	label.TextStrokeTransparency = 0.05
end

type ViewportPreview = {
	container: Frame,
	stroke: UIStroke,
	viewport: ViewportFrame,
	worldModel: WorldModel,
	camera: Camera,
	orbitCenter: Vector3,
	orbitDistance: number,
	orbitHeight: number,
	phaseOffset: number,
}

local function updatePreviewCamera(preview: ViewportPreview, baseAngle: number)
	local angle = baseAngle + preview.phaseOffset
	local dist = preview.orbitDistance
	local center = preview.orbitCenter
	local camPos = center + Vector3.new(math.cos(angle) * dist, preview.orbitHeight, math.sin(angle) * dist)
	preview.camera.CFrame = CFrame.lookAt(camPos, center)
end

local function createViewportPreview(
	parent: Instance,
	size: UDim2,
	position: UDim2,
	anchorPoint: Vector2,
	bgColor: Color3,
	strokeColor: Color3,
	cornerRadius: number,
	phaseOffset: number
): ViewportPreview
	local container = Instance.new("Frame")
	container.Name = "ViewportContainer"
	container.AnchorPoint = anchorPoint
	container.Position = position
	container.Size = size
	container.BackgroundColor3 = bgColor
	container.BorderSizePixel = 0
	container.ClipsDescendants = true
	container.Parent = parent
	addCorner(container, cornerRadius)

	local stroke = addStroke(container, 2.4, strokeColor)

	local viewport = Instance.new("ViewportFrame")
	viewport.Name = "PreviewViewport"
	viewport.Size = UDim2.fromScale(1, 1)
	viewport.BackgroundTransparency = 1
	viewport.BorderSizePixel = 0
	viewport.ZIndex = 2
	viewport.LightDirection = Vector3.new(-1, -1.2, -1).Unit
	viewport.Ambient = PALETTE.UnlockedAmbient
	viewport.LightColor = PALETTE.UnlockedLight
	viewport.Parent = container
	addCorner(viewport, cornerRadius)

	local worldModel = Instance.new("WorldModel")
	worldModel.Name = "PreviewWorld"
	worldModel.Parent = viewport

	local camera = Instance.new("Camera")
	camera.Name = "PreviewCamera"
	camera.FieldOfView = 38
	camera.Parent = viewport
	viewport.CurrentCamera = camera

	return {
		container = container,
		stroke = stroke,
		viewport = viewport,
		worldModel = worldModel,
		camera = camera,
		orbitCenter = Vector3.zero,
		orbitDistance = 4.5,
		orbitHeight = 1.2,
		phaseOffset = phaseOffset,
	}
end

local function mountPreviewModel(preview: ViewportPreview, model: Model, unlocked: boolean, spinAngle: number)
	preview.worldModel:ClearAllChildren()
	model.Parent = preview.worldModel
	local bboxCF, bboxSize = model:GetBoundingBox()
	local maxDim = math.max(bboxSize.X, bboxSize.Y, bboxSize.Z, 1.4)
	preview.orbitCenter = bboxCF.Position
	preview.orbitDistance = maxDim * 1.68
	preview.orbitHeight = maxDim * 0.34

	if unlocked then
		preview.viewport.ImageColor3 = Color3.new(1, 1, 1)
		preview.viewport.Ambient = PALETTE.UnlockedAmbient
		preview.viewport.LightColor = PALETTE.UnlockedLight
	else
		preview.viewport.ImageColor3 = Color3.new(0, 0, 0)
		preview.viewport.Ambient = Color3.new(0, 0, 0)
		preview.viewport.LightColor = Color3.new(0, 0, 0)
	end

	updatePreviewCamera(preview, spinAngle)
end

-- ============================================================================
-- PROCEDURAL THICK-OUTLINED VECTOR ICON BUILDER (Zero Broken Asset IDs)
-- ============================================================================
local function makeVecPart(
	parent: Instance,
	size: UDim2,
	pos: UDim2,
	color: Color3,
	cornerRadius: number?,
	strokeThickness: number?,
	strokeColor: Color3?,
	rotation: number?,
	zIndex: number?
): Frame
	local part = Instance.new("Frame")
	part.AnchorPoint = Vector2.new(0.5, 0.5)
	part.Size = size
	part.Position = pos
	part.BackgroundColor3 = color
	part.BorderSizePixel = 0
	if rotation then
		part.Rotation = rotation
	end
	if zIndex then
		part.ZIndex = zIndex
	end
	part.Parent = parent
	if cornerRadius and cornerRadius > 0 then
		addCorner(part, cornerRadius)
	end
	if strokeThickness and strokeThickness > 0 then
		addStroke(part, strokeThickness, strokeColor or C.DarkOutline)
	end
	return part
end

local function createVectorIcon(kind: string, parent: Instance, size: UDim2?, pos: UDim2?, anchor: Vector2?): Frame
	local root = Instance.new("Frame")
	root.Name = "VectorIcon_" .. kind
	root.AnchorPoint = anchor or Vector2.new(0.5, 0.5)
	root.Position = pos or UDim2.fromScale(0.5, 0.5)
	root.Size = size or UDim2.fromOffset(36, 36)
	root.BackgroundTransparency = 1
	root.BorderSizePixel = 0
	root.Parent = parent

	if kind == "shop" then
		-- Shop awning storefront + gleaming gold coin
		makeVecPart(root, UDim2.fromScale(0.76, 0.52), UDim2.fromScale(0.46, 0.68), C.Cream, 4, 2.2, C.DarkOutline, 0, 1)
		makeVecPart(root, UDim2.fromScale(0.30, 0.24), UDim2.fromScale(0.32, 0.66), C.SkyBlue, 3, 1.5, C.DarkOutline, 0, 2)
		makeVecPart(root, UDim2.fromScale(0.20, 0.30), UDim2.fromScale(0.60, 0.72), Color3.fromRGB(168, 102, 52), 3, 1.5, C.DarkOutline, 0, 2)
		for i = 1, 4 do
			local stripeCol = if i % 2 == 1 then C.White else C.SunYellow
			makeVecPart(root, UDim2.fromScale(0.23, 0.30), UDim2.fromScale(0.16 + (i - 1) * 0.20, 0.30), stripeCol, 5, 2.0, C.DarkOutline, 0, 3)
		end
		makeVecPart(root, UDim2.fromScale(0.38, 0.42), UDim2.fromScale(0.80, 0.76), C.SunYellow, 16, 2.2, C.DarkOutline, 0, 5)
		makeVecPart(root, UDim2.fromScale(0.18, 0.20), UDim2.fromScale(0.80, 0.76), Color3.fromRGB(255, 244, 174), 10, 1.2, Color3.fromRGB(196, 134, 18), 0, 6)
	elseif kind == "index" then
		-- Open book + vibrant red ribbon bookmark
		makeVecPart(root, UDim2.fromScale(0.88, 0.68), UDim2.fromScale(0.50, 0.55), Color3.fromRGB(235, 174, 48), 5, 2.2, C.DarkOutline, 0, 1)
		makeVecPart(root, UDim2.fromScale(0.42, 0.62), UDim2.fromScale(0.29, 0.48), C.Cream, 4, 2.0, C.DarkOutline, -6, 2)
		makeVecPart(root, UDim2.fromScale(0.42, 0.62), UDim2.fromScale(0.71, 0.48), C.Cream, 4, 2.0, C.DarkOutline, 6, 2)
		makeVecPart(root, UDim2.fromScale(0.24, 0.07), UDim2.fromScale(0.28, 0.38), Color3.fromRGB(168, 156, 140), 2, 0, nil, -6, 3)
		makeVecPart(root, UDim2.fromScale(0.24, 0.07), UDim2.fromScale(0.29, 0.54), Color3.fromRGB(168, 156, 140), 2, 0, nil, -6, 3)
		makeVecPart(root, UDim2.fromScale(0.24, 0.07), UDim2.fromScale(0.72, 0.38), Color3.fromRGB(168, 156, 140), 2, 0, nil, 6, 3)
		makeVecPart(root, UDim2.fromScale(0.24, 0.07), UDim2.fromScale(0.71, 0.54), Color3.fromRGB(168, 156, 140), 2, 0, nil, 6, 3)
		makeVecPart(root, UDim2.fromScale(0.08, 0.66), UDim2.fromScale(0.50, 0.50), C.DarkOutline, 2, 0, nil, 0, 4)
		makeVecPart(root, UDim2.fromScale(0.16, 0.50), UDim2.fromScale(0.56, 0.66), C.FiestaRed, 3, 1.8, C.DarkOutline, 0, 5)
	elseif kind == "map" then
		-- Accordion-folded parchment map + compass pin
		makeVecPart(root, UDim2.fromScale(0.30, 0.64), UDim2.fromScale(0.22, 0.58), C.Cream, 4, 2.0, C.DarkOutline, -8, 1)
		makeVecPart(root, UDim2.fromScale(0.30, 0.64), UDim2.fromScale(0.50, 0.54), Color3.fromRGB(240, 228, 198), 4, 2.0, C.DarkOutline, 5, 2)
		makeVecPart(root, UDim2.fromScale(0.30, 0.64), UDim2.fromScale(0.78, 0.58), C.Cream, 4, 2.0, C.DarkOutline, -6, 1)
		makeVecPart(root, UDim2.fromScale(0.64, 0.14), UDim2.fromScale(0.50, 0.62), C.SkyBlue, 4, 1.2, C.DarkOutline, -12, 3)
		makeVecPart(root, UDim2.fromScale(0.20, 0.22), UDim2.fromScale(0.52, 0.46), C.FiestaRed, 2, 1.8, C.DarkOutline, 45, 4)
		makeVecPart(root, UDim2.fromScale(0.34, 0.38), UDim2.fromScale(0.52, 0.30), C.FiestaRed, 16, 2.2, C.DarkOutline, 0, 5)
		makeVecPart(root, UDim2.fromScale(0.13, 0.15), UDim2.fromScale(0.52, 0.30), C.White, 8, 0, nil, 0, 6)
	elseif kind == "games" then
		-- Golden trophy cup + star sparkle
		makeVecPart(root, UDim2.fromScale(0.24, 0.30), UDim2.fromScale(0.22, 0.38), C.SunYellow, 10, 2.0, C.DarkOutline, 0, 1)
		makeVecPart(root, UDim2.fromScale(0.24, 0.30), UDim2.fromScale(0.78, 0.38), C.SunYellow, 10, 2.0, C.DarkOutline, 0, 1)
		makeVecPart(root, UDim2.fromScale(0.50, 0.48), UDim2.fromScale(0.50, 0.38), C.SunYellow, 10, 2.2, C.DarkOutline, 0, 3)
		makeVecPart(root, UDim2.fromScale(0.58, 0.14), UDim2.fromScale(0.50, 0.18), Color3.fromRGB(255, 232, 110), 4, 2.0, C.DarkOutline, 0, 4)
		makeVecPart(root, UDim2.fromScale(0.16, 0.24), UDim2.fromScale(0.50, 0.68), C.SunYellow, 3, 2.0, C.DarkOutline, 0, 2)
		makeVecPart(root, UDim2.fromScale(0.48, 0.18), UDim2.fromScale(0.50, 0.84), Color3.fromRGB(168, 92, 34), 4, 2.2, C.DarkOutline, 0, 3)
		makeVecPart(root, UDim2.fromScale(0.18, 0.18), UDim2.fromScale(0.50, 0.40), C.White, 2, 1.2, C.DarkOutline, 45, 5)
		makeVecPart(root, UDim2.fromScale(0.16, 0.16), UDim2.fromScale(0.50, 0.40), C.White, 2, 0, nil, 0, 6)
	elseif kind == "crosshair" then
		-- Concentric target rings + 4 cardinal ticks
		makeVecPart(root, UDim2.fromScale(0.76, 0.76), UDim2.fromScale(0.50, 0.50), C.SkyBlue, 32, 2.4, C.DarkOutline, 0, 1)
		makeVecPart(root, UDim2.fromScale(0.46, 0.46), UDim2.fromScale(0.50, 0.50), C.White, 24, 2.0, C.DarkOutline, 0, 2)
		makeVecPart(root, UDim2.fromScale(0.14, 0.26), UDim2.fromScale(0.50, 0.10), C.SunYellow, 3, 1.6, C.DarkOutline, 0, 3)
		makeVecPart(root, UDim2.fromScale(0.14, 0.26), UDim2.fromScale(0.50, 0.90), C.SunYellow, 3, 1.6, C.DarkOutline, 0, 3)
		makeVecPart(root, UDim2.fromScale(0.26, 0.14), UDim2.fromScale(0.10, 0.50), C.SunYellow, 3, 1.6, C.DarkOutline, 0, 3)
		makeVecPart(root, UDim2.fromScale(0.26, 0.14), UDim2.fromScale(0.90, 0.50), C.SunYellow, 3, 1.6, C.DarkOutline, 0, 3)
		makeVecPart(root, UDim2.fromScale(0.20, 0.20), UDim2.fromScale(0.50, 0.50), C.FiestaRed, 12, 1.4, C.DarkOutline, 0, 4)
	elseif kind == "phpStack" then
		-- Stacked green/gold bills + gleaming coin badge
		makeVecPart(root, UDim2.fromScale(0.74, 0.46), UDim2.fromScale(0.44, 0.38), Color3.fromRGB(28, 168, 84), 5, 2.0, C.DarkOutline, -12, 1)
		makeVecPart(root, UDim2.fromScale(0.76, 0.48), UDim2.fromScale(0.46, 0.54), C.LeafGreen, 5, 2.2, C.DarkOutline, 4, 2)
		makeVecPart(root, UDim2.fromScale(0.22, 0.46), UDim2.fromScale(0.46, 0.54), C.SunYellow, 2, 1.4, C.DarkOutline, 4, 3)
		makeVecPart(root, UDim2.fromScale(0.44, 0.46), UDim2.fromScale(0.76, 0.72), C.SunYellow, 16, 2.2, C.DarkOutline, 0, 4)
		makeVecPart(root, UDim2.fromScale(0.20, 0.22), UDim2.fromScale(0.76, 0.72), Color3.fromRGB(255, 244, 174), 10, 1.2, Color3.fromRGB(196, 134, 18), 0, 5)
	elseif kind == "deal" then
		-- Compact angled starburst / tag badge
		makeVecPart(root, UDim2.fromScale(0.96, 0.88), UDim2.fromScale(0.50, 0.50), C.SunYellow, 7, 2.2, C.DarkOutline, 0, 1)
		makeVecPart(root, UDim2.fromScale(0.34, 0.74), UDim2.fromScale(0.14, 0.50), C.SunYellow, 4, 1.8, C.DarkOutline, 45, 0)
		makeVecPart(root, UDim2.fromScale(0.34, 0.74), UDim2.fromScale(0.86, 0.50), C.SunYellow, 4, 1.8, C.DarkOutline, 45, 0)
		local dealLbl = Instance.new("TextLabel")
		dealLbl.Name = "DealTagLabel"
		dealLbl.BackgroundTransparency = 1
		dealLbl.Size = UDim2.fromScale(1, 1)
		dealLbl.Text = "DEAL!"
		dealLbl.TextSize = 11
		dealLbl.ZIndex = 3
		styleBoldText(dealLbl, Enum.Font.FredokaOne)
		dealLbl.TextColor3 = C.FiestaRed
		dealLbl.TextStrokeColor3 = C.White
		dealLbl.TextStrokeTransparency = 0.05
		dealLbl.Parent = root
	elseif kind == "paw" then
		-- Stylized multi-pad paw print with thick dark UIStroke
		makeVecPart(root, UDim2.fromScale(0.54, 0.44), UDim2.fromScale(0.50, 0.68), C.SunYellow, 16, 2.6, C.DarkOutline, 0, 2)
		makeVecPart(root, UDim2.fromScale(0.28, 0.16), UDim2.fromScale(0.50, 0.62), Color3.fromRGB(255, 244, 184), 8, 0, nil, 0, 3)
		makeVecPart(root, UDim2.fromScale(0.22, 0.28), UDim2.fromScale(0.17, 0.44), C.SunYellow, 12, 2.4, C.DarkOutline, -24, 2)
		makeVecPart(root, UDim2.fromScale(0.22, 0.30), UDim2.fromScale(0.38, 0.24), C.SunYellow, 12, 2.4, C.DarkOutline, -8, 2)
		makeVecPart(root, UDim2.fromScale(0.22, 0.30), UDim2.fromScale(0.62, 0.24), C.SunYellow, 12, 2.4, C.DarkOutline, 8, 2)
		makeVecPart(root, UDim2.fromScale(0.22, 0.28), UDim2.fromScale(0.83, 0.44), C.SunYellow, 12, 2.4, C.DarkOutline, 24, 2)
	elseif kind == "clover" then
		-- 4-leaf lucky clover + golden center star sparkle
		local leafGreen = Color3.fromRGB(46, 212, 108)
		makeVecPart(root, UDim2.fromScale(0.14, 0.36), UDim2.fromScale(0.50, 0.78), Color3.fromRGB(22, 148, 68), 4, 1.8, C.DarkOutline, 14, 1)
		makeVecPart(root, UDim2.fromScale(0.42, 0.42), UDim2.fromScale(0.32, 0.32), leafGreen, 18, 2.2, C.DarkOutline, 0, 2)
		makeVecPart(root, UDim2.fromScale(0.42, 0.42), UDim2.fromScale(0.68, 0.32), leafGreen, 18, 2.2, C.DarkOutline, 0, 2)
		makeVecPart(root, UDim2.fromScale(0.42, 0.42), UDim2.fromScale(0.32, 0.62), leafGreen, 18, 2.2, C.DarkOutline, 0, 2)
		makeVecPart(root, UDim2.fromScale(0.42, 0.42), UDim2.fromScale(0.68, 0.62), leafGreen, 18, 2.2, C.DarkOutline, 0, 2)
		makeVecPart(root, UDim2.fromScale(0.28, 0.28), UDim2.fromScale(0.50, 0.47), C.SunYellow, 3, 1.6, C.DarkOutline, 45, 4)
		makeVecPart(root, UDim2.fromScale(0.22, 0.22), UDim2.fromScale(0.50, 0.47), Color3.fromRGB(255, 248, 196), 3, 0, nil, 0, 5)
	end

	return root
end

local function createDetailsPillButton(
	parent: Instance,
	name: string,
	pos: UDim2,
	anchor: Vector2,
	width: number,
	height: number,
	textSize: number?,
	zIndex: number?
): TextButton
	local btn = Instance.new("TextButton")
	btn.Name = name
	btn.AnchorPoint = anchor
	btn.Position = pos
	btn.Size = UDim2.fromOffset(width, height)
	btn.BackgroundColor3 = Color3.fromRGB(34, 186, 86)
	btn.BorderSizePixel = 0
	btn.AutoButtonColor = true
	btn.Text = "DETAILS"
	btn.TextSize = textSize or 15
	if zIndex then
		btn.ZIndex = zIndex
	end
	styleBoldText(btn, Enum.Font.FredokaOne)
	btn.TextColor3 = C.White
	btn.Parent = parent
	addCorner(btn, 10)
	addStroke(btn, 2.6, C.SunYellow)
	attachButtonBounce(btn)
	return btn
end

local function createLuckDiePip(parent: Instance, diceTier: string, dieSize: number, order: number): Frame
	local dColor, dLabel = getDiceVisual(diceTier)

	local die = Instance.new("Frame")
	die.Name = "LuckDie_" .. diceTier
	die.Size = UDim2.fromOffset(dieSize, dieSize)
	die.BackgroundColor3 = dColor
	die.BorderSizePixel = 0
	die.LayoutOrder = order
	die.Parent = parent
	addCorner(die, 9)
	addStroke(die, 2.4, C.DarkOutline)

	local gloss = Instance.new("Frame")
	gloss.Name = "DieGloss"
	gloss.AnchorPoint = Vector2.new(0.5, 0)
	gloss.Position = UDim2.new(0.5, 0, 0, 3)
	gloss.Size = UDim2.new(1, -8, 0, 6)
	gloss.BackgroundColor3 = C.White
	gloss.BackgroundTransparency = 0.68
	gloss.BorderSizePixel = 0
	gloss.ZIndex = 2
	gloss.Parent = die
	addCorner(gloss, 4)

	local pipTL = Instance.new("Frame")
	pipTL.Position = UDim2.fromOffset(4, 4)
	pipTL.Size = UDim2.fromOffset(5, 5)
	pipTL.BackgroundColor3 = C.White
	pipTL.BorderSizePixel = 0
	pipTL.ZIndex = 2
	pipTL.Parent = die
	addCorner(pipTL, 3)
	addStroke(pipTL, 1, C.DarkOutline)

	local pipBR = Instance.new("Frame")
	pipBR.AnchorPoint = Vector2.new(1, 1)
	pipBR.Position = UDim2.new(1, -4, 1, -4)
	pipBR.Size = UDim2.fromOffset(5, 5)
	pipBR.BackgroundColor3 = C.White
	pipBR.BorderSizePixel = 0
	pipBR.ZIndex = 2
	pipBR.Parent = die
	addCorner(pipBR, 3)
	addStroke(pipBR, 1, C.DarkOutline)

	local multLbl = Instance.new("TextLabel")
	multLbl.Name = "DieMultLabel"
	multLbl.BackgroundTransparency = 1
	multLbl.Size = UDim2.fromScale(1, 1)
	multLbl.Text = dLabel
	multLbl.TextSize = if dieSize <= 36 then 11 else 13
	multLbl.ZIndex = 3
	styleBoldText(multLbl, Enum.Font.FredokaOne)
	multLbl.Parent = die

	return die
end

local function createBiomePreviewTile(parent: Instance, primaryColor: Color3, accentColor: Color3): Frame
	local tile = Instance.new("Frame")
	tile.Name = "BiomePreviewTile"
	tile.AnchorPoint = Vector2.new(0, 0.5)
	tile.Position = UDim2.new(0, 6, 0.5, 0)
	tile.Size = UDim2.fromOffset(40, 40)
	tile.BackgroundColor3 = primaryColor:Lerp(Color3.fromRGB(235, 245, 255), 0.56)
	tile.BorderSizePixel = 0
	tile.ClipsDescendants = true
	tile.Parent = parent
	addCorner(tile, 9)
	addStroke(tile, 2.2, C.DarkOutline)

	-- Mini sun/sky emblem
	makeVecPart(
		tile,
		UDim2.fromOffset(11, 11),
		UDim2.fromScale(0.74, 0.26),
		accentColor:Lerp(C.SunYellow, 0.45),
		6,
		1.2,
		C.DarkOutline,
		0,
		1
	)
	-- Distant mountain peak
	makeVecPart(
		tile,
		UDim2.fromOffset(26, 26),
		UDim2.fromScale(0.28, 0.88),
		primaryColor:Lerp(C.DarkOutline, 0.28),
		4,
		1.2,
		C.DarkOutline,
		45,
		2
	)
	-- Foreground rolling terrain hill
	makeVecPart(
		tile,
		UDim2.fromOffset(46, 22),
		UDim2.fromScale(0.60, 0.90),
		primaryColor,
		12,
		1.4,
		C.DarkOutline,
		-8,
		3
	)
	-- Accent landmark dot
	makeVecPart(
		tile,
		UDim2.fromOffset(8, 8),
		UDim2.fromScale(0.76, 0.72),
		accentColor,
		4,
		1.2,
		C.DarkOutline,
		0,
		4
	)

	return tile
end

local function createSilhouetteHalo(container: Frame, rarityColor: Color3, visible: boolean): Frame
	local halo = Instance.new("Frame")
	halo.Name = "SilhouetteHalo"
	halo.AnchorPoint = Vector2.new(0.5, 0.5)
	halo.Position = UDim2.fromScale(0.5, 0.5)
	halo.Size = UDim2.fromScale(0.84, 0.84)
	halo.BackgroundColor3 = rarityColor:Lerp(Color3.fromRGB(220, 228, 244), 0.55)
	halo.BackgroundTransparency = 0.56
	halo.BorderSizePixel = 0
	halo.Visible = visible
	halo.ZIndex = 0
	halo.Parent = container
	addCorner(halo, 999)
	return halo
end

-- ============================================================================
-- MODULE-LEVEL WIDGET TYPES & BUILDERS (Keeps FiestaHUD.new locals <= 60!)
-- ============================================================================
type LeftHudWidgets = {
	container: Frame,
	shopBtn: TextButton,
	indexBtn: TextButton,
	mapBtn: TextButton,
	gamesBtn: TextButton,
	rangePill: Frame,
	rangeLbl: TextLabel,
	phpPill: Frame,
	phpLbl: TextLabel,
	rateLbl: TextLabel,
}

local function buildLeftHud(screenGui: ScreenGui): LeftHudWidgets
	local container = Instance.new("Frame")
	container.Name = "LeftHudStack"
	container.AnchorPoint = Vector2.new(0, 0.5)
	container.Position = UDim2.new(0, 14, 0.5, 10)
	container.Size = UDim2.fromOffset(186, 0)
	container.AutomaticSize = Enum.AutomaticSize.Y
	container.BackgroundTransparency = 1
	container.Parent = screenGui

	local stack = Instance.new("UIListLayout")
	stack.FillDirection = Enum.FillDirection.Vertical
	stack.HorizontalAlignment = Enum.HorizontalAlignment.Left
	stack.Padding = UDim.new(0, 8)
	stack.SortOrder = Enum.SortOrder.LayoutOrder
	stack.Parent = container

	-- 2x2 Chunky Cartoon Action Grid: Shop (red), Index (blue), Map (green), Games (orange)
	local gridFrame = Instance.new("Frame")
	gridFrame.Name = "ActionBadgeGrid"
	gridFrame.Size = UDim2.fromOffset(180, 144)
	gridFrame.BackgroundTransparency = 1
	gridFrame.ClipsDescendants = false
	gridFrame.LayoutOrder = 1
	gridFrame.Parent = container

	local grid = Instance.new("UIGridLayout")
	grid.CellSize = UDim2.fromOffset(86, 68)
	grid.CellPadding = UDim2.fromOffset(8, 8)
	grid.SortOrder = Enum.SortOrder.LayoutOrder
	grid.Parent = gridFrame

	local function makeBadgeBtn(name: string, iconKind: string, labelTxt: string, bg: Color3, order: number): TextButton
		local btn = Instance.new("TextButton")
		btn.Name = name
		btn.BackgroundColor3 = bg
		btn.BorderSizePixel = 0
		btn.ClipsDescendants = false
		btn.AutoButtonColor = true
		btn.Text = ""
		btn.LayoutOrder = order
		btn.Parent = gridFrame
		addCorner(btn, 14)
		addStroke(btn, 3.2)
		attachButtonBounce(btn)

		createVectorIcon(iconKind, btn, UDim2.fromOffset(38, 34), UDim2.new(0.5, 0, 0, 6), Vector2.new(0.5, 0))

		local lbl = Instance.new("TextLabel")
		lbl.BackgroundTransparency = 1
		lbl.AnchorPoint = Vector2.new(0.5, 1)
		lbl.Position = UDim2.new(0.5, 0, 1, -3)
		lbl.Size = UDim2.new(1, -6, 0, 21)
		lbl.Text = labelTxt
		lbl.TextSize = 15
		styleBoldText(lbl, Enum.Font.FredokaOne)
		lbl.Parent = btn

		return btn
	end

	local shopBtn = makeBadgeBtn("ShopToggleButton", "shop", "SHOP", C.FiestaRed, 1)
	local dealTag = createVectorIcon("deal", shopBtn, UDim2.fromOffset(44, 18), UDim2.new(1, -4, 0, 2), Vector2.new(0.5, 0.5))
	dealTag.Rotation = 12
	dealTag.ZIndex = 6

	local indexBtn = makeBadgeBtn("IndexToggleButton", "index", "INDEX", PALETTE.BlueDrawer, 2)
	local mapBtn = makeBadgeBtn("MapToggleButton", "map", "MAP", C.LeafGreen, 3)
	local gamesBtn = makeBadgeBtn("GamesSelectorButton", "games", "GAMES", PALETTE.OrangeBadge, 4)

	-- Range Counter Pill
	local rangePill = Instance.new("Frame")
	rangePill.Name = "RangeCounterPill"
	rangePill.Size = UDim2.fromOffset(0, 42)
	rangePill.AutomaticSize = Enum.AutomaticSize.X
	rangePill.BackgroundColor3 = PALETTE.DarkPill
	rangePill.BorderSizePixel = 0
	rangePill.LayoutOrder = 2
	rangePill.Parent = container
	addCorner(rangePill, 14)
	addStroke(rangePill, 3.2, C.SkyBlue)
	addPadding(rangePill, 8, 12, 0, 0)

	local rLayout = Instance.new("UIListLayout")
	rLayout.FillDirection = Enum.FillDirection.Horizontal
	rLayout.VerticalAlignment = Enum.VerticalAlignment.Center
	rLayout.Padding = UDim.new(0, 8)
	rLayout.SortOrder = Enum.SortOrder.LayoutOrder
	rLayout.Parent = rangePill

	local rangeIcon = createVectorIcon("crosshair", rangePill, UDim2.fromOffset(30, 30))
	rangeIcon.LayoutOrder = 1

	local rangeLbl = Instance.new("TextLabel")
	rangeLbl.Name = "RangeValueLabel"
	rangeLbl.BackgroundTransparency = 1
	rangeLbl.Size = UDim2.fromOffset(0, 28)
	rangeLbl.AutomaticSize = Enum.AutomaticSize.X
	rangeLbl.Text = "RANGE 45"
	rangeLbl.TextSize = 19
	rangeLbl.LayoutOrder = 2
	styleBoldText(rangeLbl, Enum.Font.FredokaOne)
	rangeLbl.TextColor3 = C.SkyBlue
	rangeLbl.Parent = rangePill

	-- Php Counter Pill + Live Php/s Rate
	local phpPill = Instance.new("Frame")
	phpPill.Name = "PhpCounterPill"
	phpPill.Size = UDim2.fromOffset(0, 50)
	phpPill.AutomaticSize = Enum.AutomaticSize.X
	phpPill.BackgroundColor3 = PALETTE.DarkPill
	phpPill.BorderSizePixel = 0
	phpPill.LayoutOrder = 3
	phpPill.Parent = container
	addCorner(phpPill, 15)
	addStroke(phpPill, 3.4, C.SunYellow)
	addPadding(phpPill, 8, 12, 0, 0)

	local pLayout = Instance.new("UIListLayout")
	pLayout.FillDirection = Enum.FillDirection.Horizontal
	pLayout.VerticalAlignment = Enum.VerticalAlignment.Center
	pLayout.Padding = UDim.new(0, 8)
	pLayout.SortOrder = Enum.SortOrder.LayoutOrder
	pLayout.Parent = phpPill

	local coinBadge = createVectorIcon("phpStack", phpPill, UDim2.fromOffset(34, 32))
	coinBadge.Name = "GoldCoinBadge"
	coinBadge.LayoutOrder = 1

	local phpLbl = Instance.new("TextLabel")
	phpLbl.Name = "PhpValueLabel"
	phpLbl.BackgroundTransparency = 1
	phpLbl.Size = UDim2.fromOffset(0, 32)
	phpLbl.AutomaticSize = Enum.AutomaticSize.X
	phpLbl.Text = formatPhp(GameConfig.StarterBarya)
	phpLbl.TextSize = 22
	phpLbl.LayoutOrder = 2
	styleBoldText(phpLbl, Enum.Font.FredokaOne)
	phpLbl.Parent = phpPill

	local rateLbl = Instance.new("TextLabel")
	rateLbl.Name = "PhpRateBadge"
	rateLbl.Size = UDim2.fromOffset(0, 26)
	rateLbl.AutomaticSize = Enum.AutomaticSize.X
	rateLbl.BackgroundColor3 = PALETTE.GreenDarkBg
	rateLbl.BorderSizePixel = 0
	rateLbl.Text = "+" .. formatPhpPerSec(0)
	rateLbl.TextSize = 15
	rateLbl.LayoutOrder = 3
	styleBoldText(rateLbl, Enum.Font.SourceSansBold)
	rateLbl.TextColor3 = PALETTE.GreenText
	rateLbl.Parent = phpPill
	addCorner(rateLbl, 9)
	addStroke(rateLbl, 1.8, C.LeafGreen)
	addPadding(rateLbl, 8, 8, 0, 0)

	return {
		container = container,
		shopBtn = shopBtn,
		indexBtn = indexBtn,
		mapBtn = mapBtn,
		gamesBtn = gamesBtn,
		rangePill = rangePill,
		rangeLbl = rangeLbl,
		phpPill = phpPill,
		phpLbl = phpLbl,
		rateLbl = rateLbl,
	}
end

type TopRightBarWidgets = {
	bar: Frame,
	gamesBtn: TextButton,
	plazaBtn: TextButton,
	homeBtn: TextButton,
	statsBtn: TextButton,
	highlightStrokes: { UIStroke },
	tempQaBtn: TextButton,
	updateMusicVisual: (muted: boolean) -> (),
}

local function buildTopRightBar(screenGui: ScreenGui): TopRightBarWidgets
	local bar = Instance.new("Frame")
	bar.Name = "TopRightNavBar"
	bar.AnchorPoint = Vector2.new(1, 0)
	bar.Position = UDim2.new(1, -12, 0, 8)
	bar.Size = UDim2.fromOffset(0, 38)
	bar.AutomaticSize = Enum.AutomaticSize.X
	bar.BackgroundTransparency = 1
	bar.Parent = screenGui

	local layout = Instance.new("UIListLayout")
	layout.FillDirection = Enum.FillDirection.Horizontal
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Right
	layout.VerticalAlignment = Enum.VerticalAlignment.Center
	layout.Padding = UDim.new(0, 6)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = bar

	local highlightStrokes: { UIStroke } = {}

	local function makeTopBtn(name: string, txt: string, w: number, bg: Color3, order: number): TextButton
		local btn = Instance.new("TextButton")
		btn.Name = name
		btn.Size = UDim2.fromOffset(w, 36)
		btn.BackgroundColor3 = bg
		btn.BorderSizePixel = 0
		btn.AutoButtonColor = true
		btn.Text = txt
		btn.TextSize = 16
		btn.LayoutOrder = order
		styleBoldText(btn, Enum.Font.FredokaOne)
		btn.Parent = bar
		addCorner(btn, 11)
		local stroke = addStroke(btn, 2.6)
		table.insert(highlightStrokes, stroke)
		attachButtonBounce(btn)
		return btn
	end

	local gamesBtn = makeTopBtn("TopGamesButton", "GAMES", 82, PALETTE.OrangeBadge, 1)
	local plazaBtn = makeTopBtn("PlazaReturnButton", "PLAZA", 80, C.SunYellow, 2)
	local homeBtn = makeTopBtn("HomeReturnButton", "MY BAHAY", 104, C.LeafGreen, 3)
	local statsBtn = makeTopBtn("StatsToggleButton", "STATS", 78, PALETTE.BlueDrawer, 4)

	local musicBtn = Instance.new("TextButton")
	musicBtn.Name = "MusicMuteButton"
	musicBtn.Size = UDim2.fromOffset(34, 34)
	musicBtn.BackgroundColor3 = PALETTE.MusicActive
	musicBtn.BorderSizePixel = 0
	musicBtn.AutoButtonColor = true
	musicBtn.Text = "♪"
	musicBtn.TextSize = 18
	musicBtn.LayoutOrder = 5
	styleBoldText(musicBtn, Enum.Font.FredokaOne)
	musicBtn.Parent = bar
	addCorner(musicBtn, 17)
	addStroke(musicBtn, 2.6)
	attachButtonBounce(musicBtn)

	local muteSlash = Instance.new("Frame")
	muteSlash.Name = "MuteSlash"
	muteSlash.AnchorPoint = Vector2.new(0.5, 0.5)
	muteSlash.Position = UDim2.fromScale(0.5, 0.5)
	muteSlash.Size = UDim2.fromOffset(24, 3)
	muteSlash.Rotation = -45
	muteSlash.BackgroundColor3 = C.FiestaRed
	muteSlash.BorderSizePixel = 0
	muteSlash.Visible = false
	muteSlash.ZIndex = 3
	muteSlash.Parent = musicBtn
	addCorner(muteSlash, 2)
	addStroke(muteSlash, 1, C.White)

	local function updateMusicVisual(muted: boolean)
		musicBtn.BackgroundColor3 = if muted then PALETTE.MusicMuted else PALETTE.MusicActive
		musicBtn.TextTransparency = if muted then 0.35 else 0
		muteSlash.Visible = muted
	end
	globalHandlers.activeMusicVisualUpdater = updateMusicVisual
	updateMusicVisual(globalHandlers.musicMuted)

	musicBtn.MouseButton1Click:Connect(function()
		globalHandlers.musicMuted = not globalHandlers.musicMuted
		updateMusicVisual(globalHandlers.musicMuted)
		if globalHandlers.musicToggle then
			globalHandlers.musicToggle(globalHandlers.musicMuted)
		end
	end)

	-- Aa Big-Text Toggle (UIScale 1.0 <-> 1.16)
	local hudBigTextScale = Instance.new("UIScale")
	hudBigTextScale.Name = "HudBigTextScale"
	hudBigTextScale.Scale = 1.0
	hudBigTextScale.Parent = screenGui

	local bigTextEnabled = false
	local bigTextBtn = Instance.new("TextButton")
	bigTextBtn.Name = "BigTextToggleButton"
	bigTextBtn.Size = UDim2.fromOffset(34, 34)
	bigTextBtn.BackgroundColor3 = PALETTE.BigTextOff
	bigTextBtn.BorderSizePixel = 0
	bigTextBtn.AutoButtonColor = true
	bigTextBtn.Text = "Aa"
	bigTextBtn.TextSize = 16
	bigTextBtn.LayoutOrder = 6
	styleBoldText(bigTextBtn, Enum.Font.FredokaOne)
	bigTextBtn.Parent = bar
	addCorner(bigTextBtn, 17)
	addStroke(bigTextBtn, 2.6)
	attachButtonBounce(bigTextBtn)

	bigTextBtn.MouseButton1Click:Connect(function()
		bigTextEnabled = not bigTextEnabled
		bigTextBtn.BackgroundColor3 = if bigTextEnabled then PALETTE.BigTextOn else PALETTE.BigTextOff
		TweenService:Create(hudBigTextScale, TWEENS.Scale, { Scale = if bigTextEnabled then 1.16 else 1.0 }):Play()
	end)

	-- [TEMP QA TEST HELPER - REMOVE BEFORE RELEASE]
	-- Compact bottom-right QA pill so it never crowds the top-right nav bar
	local tempQaBtn = Instance.new("TextButton")
	tempQaBtn.Name = "TempAddMoneyButton"
	tempQaBtn.AnchorPoint = Vector2.new(1, 1)
	tempQaBtn.Position = UDim2.new(1, -12, 1, -10)
	tempQaBtn.Size = UDim2.fromOffset(110, 25)
	tempQaBtn.BackgroundColor3 = PALETTE.TempQA
	tempQaBtn.BorderSizePixel = 0
	tempQaBtn.AutoButtonColor = true
	tempQaBtn.Text = "[TEMP] +100T Php"
	tempQaBtn.TextSize = 11
	tempQaBtn.ZIndex = 35
	styleBoldText(tempQaBtn, Enum.Font.SourceSansBold)
	tempQaBtn.Parent = screenGui
	addCorner(tempQaBtn, 8)
	addStroke(tempQaBtn, 2, C.SunYellow)
	addPadding(tempQaBtn, 4, 4, 0, 0)
	attachButtonBounce(tempQaBtn)

	tempQaBtn.MouseButton1Click:Connect(function()
		if globalHandlers.addInfiniteMoney then
			globalHandlers.addInfiniteMoney()
		end
	end)

	return {
		bar = bar,
		gamesBtn = gamesBtn,
		plazaBtn = plazaBtn,
		homeBtn = homeBtn,
		statsBtn = statsBtn,
		highlightStrokes = highlightStrokes,
		tempQaBtn = tempQaBtn,
		updateMusicVisual = updateMusicVisual,
	}
end

type OnboardingBannerWidgets = {
	banner: Frame,
	chevron: TextLabel,
	titleLbl: TextLabel,
	subtitleLbl: TextLabel,
	skipBtn: TextButton,
}

local function buildOnboardingBanner(screenGui: ScreenGui): OnboardingBannerWidgets
	local banner = Instance.new("Frame")
	banner.Name = "OnboardingBanner"
	banner.AnchorPoint = Vector2.new(1, 0)
	banner.Position = UDim2.new(1, -12, 0, 52)
	banner.Size = UDim2.fromOffset(320, 74)
	banner.BackgroundColor3 = PALETTE.DarkPill
	banner.BorderSizePixel = 0
	banner.ClipsDescendants = false
	banner.Visible = false
	banner.ZIndex = 42
	banner.Parent = screenGui
	addCorner(banner, 14)
	addStroke(banner, 3, C.SunYellow)

	local chevron = Instance.new("TextLabel")
	chevron.Name = "OnboardingChevron"
	chevron.AnchorPoint = Vector2.new(0.5, 1)
	chevron.Position = UDim2.new(0.24, 0, 0, 2)
	chevron.Size = UDim2.fromOffset(32, 22)
	chevron.BackgroundTransparency = 1
	chevron.Text = "^"
	chevron.TextSize = 26
	chevron.ZIndex = 44
	styleBoldText(chevron, Enum.Font.FredokaOne)
	chevron.TextColor3 = C.SunYellow
	chevron.Parent = banner

	local titleLbl = Instance.new("TextLabel")
	titleLbl.Name = "OnboardingTitle"
	titleLbl.BackgroundTransparency = 1
	titleLbl.Position = UDim2.fromOffset(12, 7)
	titleLbl.Size = UDim2.new(1, -80, 0, 22)
	titleLbl.Text = "QUICK TELEPORT & PLAY!"
	titleLbl.TextSize = 16
	titleLbl.TextXAlignment = Enum.TextXAlignment.Left
	titleLbl.TextTruncate = Enum.TextTruncate.AtEnd
	titleLbl.ZIndex = 43
	styleBoldText(titleLbl, Enum.Font.FredokaOne)
	titleLbl.TextColor3 = C.SunYellow
	titleLbl.Parent = banner

	local subtitleLbl = Instance.new("TextLabel")
	subtitleLbl.Name = "OnboardingSubtitle"
	subtitleLbl.BackgroundTransparency = 1
	subtitleLbl.Position = UDim2.fromOffset(12, 30)
	subtitleLbl.Size = UDim2.new(1, -80, 0, 38)
	subtitleLbl.Text = "Use top-right GAMES / PLAZA or follow the gold arrow!"
	subtitleLbl.TextSize = 13
	subtitleLbl.TextWrapped = true
	subtitleLbl.TextXAlignment = Enum.TextXAlignment.Left
	subtitleLbl.TextYAlignment = Enum.TextYAlignment.Top
	subtitleLbl.ZIndex = 43
	styleBoldText(subtitleLbl, Enum.Font.SourceSansBold)
	subtitleLbl.TextColor3 = C.White
	subtitleLbl.Parent = banner

	local skipBtn = Instance.new("TextButton")
	skipBtn.Name = "OnboardingSkipBtn"
	skipBtn.AnchorPoint = Vector2.new(1, 0.5)
	skipBtn.Position = UDim2.new(1, -10, 0.5, 0)
	skipBtn.Size = UDim2.fromOffset(56, 30)
	skipBtn.BackgroundColor3 = C.FiestaRed
	skipBtn.BorderSizePixel = 0
	skipBtn.AutoButtonColor = true
	skipBtn.Text = "SKIP"
	skipBtn.TextSize = 14
	skipBtn.ZIndex = 43
	styleBoldText(skipBtn, Enum.Font.FredokaOne)
	skipBtn.Parent = banner
	addCorner(skipBtn, 9)
	addStroke(skipBtn, 2.2)
	attachButtonBounce(skipBtn)

	return {
		banner = banner,
		chevron = chevron,
		titleLbl = titleLbl,
		subtitleLbl = subtitleLbl,
		skipBtn = skipBtn,
	}
end

type RightTrophyDrawerWidgets = {
	toggleBtn: TextButton,
	drawer: Frame,
	drawerScale: UIScale,
	closeBtn: TextButton,
	slotsPill: TextLabel,
	totalRateLbl: TextLabel,
	list: ScrollingFrame,
	equipBestBtn: TextButton,
	previews: { ViewportPreview },
	shimmers: { UIGradient },
}

local function buildRightTrophyDrawer(screenGui: ScreenGui): RightTrophyDrawerWidgets
	local toggleBtn = Instance.new("TextButton")
	toggleBtn.Name = "MyTrophiesToggleButton"
	toggleBtn.AnchorPoint = Vector2.new(1, 0.5)
	toggleBtn.Position = UDim2.new(1, -12, 0.5, 0)
	toggleBtn.Size = UDim2.fromOffset(102, 78)
	toggleBtn.BackgroundColor3 = PALETTE.BlueDrawer
	toggleBtn.BorderSizePixel = 0
	toggleBtn.AutoButtonColor = true
	toggleBtn.Text = ""
	toggleBtn.ZIndex = 35
	toggleBtn.Parent = screenGui
	addCorner(toggleBtn, 16)
	addStroke(toggleBtn, 3.2, C.SunYellow)
	attachButtonBounce(toggleBtn)

	createVectorIcon("paw", toggleBtn, UDim2.fromOffset(44, 42), UDim2.new(0.5, 0, 0, 6), Vector2.new(0.5, 0))

	local toggleLbl = Instance.new("TextLabel")
	toggleLbl.Name = "MyFolkloreLabel"
	toggleLbl.BackgroundTransparency = 1
	toggleLbl.AnchorPoint = Vector2.new(0.5, 1)
	toggleLbl.Position = UDim2.new(0.5, 0, 1, -4)
	toggleLbl.Size = UDim2.new(1, -6, 0, 22)
	toggleLbl.Text = "MY FOLKLORE"
	toggleLbl.TextSize = 13
	toggleLbl.ZIndex = 36
	styleBoldText(toggleLbl, Enum.Font.FredokaOne)
	toggleLbl.Parent = toggleBtn

	local drawer = Instance.new("Frame")
	drawer.Name = "MyFolkloreDrawer"
	drawer.AnchorPoint = Vector2.new(1, 0.5)
	drawer.Position = UDim2.new(1, -12, 0.5, 0)
	drawer.Size = UDim2.fromScale(0.32, 0.78)
	drawer.BackgroundColor3 = C.Cream
	drawer.BorderSizePixel = 0
	drawer.Visible = false
	drawer.ZIndex = 50
	drawer.Parent = screenGui
	addCorner(drawer, 20)
	addStroke(drawer, 3.4)
	addSizeConstraint(drawer, Vector2.new(295, 320), Vector2.new(395, 560))
	local drawerScale = ensureUIScale(drawer)

	local banner = Instance.new("Frame")
	banner.Size = UDim2.new(1, 0, 0, 56)
	banner.BackgroundColor3 = PALETTE.BlueDrawer
	banner.BorderSizePixel = 0
	banner.Parent = drawer
	addCorner(banner, 18)
	addStroke(banner, 3)

	local title = Instance.new("TextLabel")
	title.BackgroundTransparency = 1
	title.Position = UDim2.fromOffset(14, 4)
	title.Size = UDim2.new(1, -60, 0, 26)
	title.Text = "MY FOLKLORE"
	title.TextSize = 22
	title.TextXAlignment = Enum.TextXAlignment.Left
	styleBoldText(title, Enum.Font.FredokaOne)
	title.Parent = banner

	local slotsPill = Instance.new("TextLabel")
	slotsPill.Name = "YardSlotsPill"
	slotsPill.BackgroundTransparency = 1
	slotsPill.Position = UDim2.fromOffset(14, 30)
	slotsPill.Size = UDim2.new(1, -60, 0, 20)
	slotsPill.Text = "ON YOUR YARD: 0/4"
	slotsPill.TextSize = 14
	slotsPill.TextXAlignment = Enum.TextXAlignment.Left
	styleBoldText(slotsPill, Enum.Font.SourceSansBold)
	slotsPill.TextColor3 = C.SunYellow
	slotsPill.Parent = banner

	local closeBtn = Instance.new("TextButton")
	closeBtn.AnchorPoint = Vector2.new(1, 0.5)
	closeBtn.Position = UDim2.new(1, -10, 0.5, 0)
	closeBtn.Size = UDim2.fromOffset(36, 36)
	closeBtn.BackgroundColor3 = C.FiestaRed
	closeBtn.BorderSizePixel = 0
	closeBtn.Text = "X"
	closeBtn.TextSize = 20
	styleBoldText(closeBtn, Enum.Font.FredokaOne)
	closeBtn.Parent = banner
	addCorner(closeBtn, 11)
	addStroke(closeBtn, 2.5)
	attachButtonBounce(closeBtn)

	local totalRateLbl = Instance.new("TextLabel")
	totalRateLbl.Name = "DrawerTotalRate"
	totalRateLbl.Position = UDim2.fromOffset(12, 62)
	totalRateLbl.Size = UDim2.new(1, -24, 0, 28)
	totalRateLbl.BackgroundColor3 = PALETTE.GreenDarkBg
	totalRateLbl.BorderSizePixel = 0
	totalRateLbl.Text = "TOTAL: +" .. formatPhpPerSec(0)
	totalRateLbl.TextSize = 16
	styleBoldText(totalRateLbl, Enum.Font.FredokaOne)
	totalRateLbl.TextColor3 = PALETTE.GreenText
	totalRateLbl.Parent = drawer
	addCorner(totalRateLbl, 10)
	addStroke(totalRateLbl, 2, C.LeafGreen)

	local list = Instance.new("ScrollingFrame")
	list.Name = "TrophyInstanceList"
	list.BackgroundTransparency = 1
	list.Position = UDim2.fromOffset(10, 96)
	list.Size = UDim2.new(1, -20, 1, -162)
	list.CanvasSize = UDim2.fromOffset(0, 0)
	list.AutomaticCanvasSize = Enum.AutomaticSize.Y
	list.ScrollingDirection = Enum.ScrollingDirection.Y
	list.ScrollBarThickness = 7
	list.BorderSizePixel = 0
	list.Parent = drawer
	addPadding(list, 2, 10, 2, 6)

	local listLayout = Instance.new("UIListLayout")
	listLayout.Padding = UDim.new(0, 8)
	listLayout.SortOrder = Enum.SortOrder.LayoutOrder
	listLayout.Parent = list

	local equipBestBtn = Instance.new("TextButton")
	equipBestBtn.Name = "DrawerEquipBestButton"
	equipBestBtn.AnchorPoint = Vector2.new(0.5, 1)
	equipBestBtn.Position = UDim2.new(0.5, 0, 1, -12)
	equipBestBtn.Size = UDim2.new(1, -24, 0, 46)
	equipBestBtn.BackgroundColor3 = C.LeafGreen
	equipBestBtn.BorderSizePixel = 0
	equipBestBtn.AutoButtonColor = true
	equipBestBtn.Text = "EQUIP BEST"
	equipBestBtn.TextSize = 22
	styleBoldText(equipBestBtn, Enum.Font.FredokaOne)
	equipBestBtn.Parent = drawer
	addCorner(equipBestBtn, 14)
	addStroke(equipBestBtn, 3)
	attachButtonBounce(equipBestBtn)

	equipBestBtn.MouseButton1Click:Connect(function()
		if globalHandlers.equipBest then
			globalHandlers.equipBest()
		end
	end)

	return {
		toggleBtn = toggleBtn,
		drawer = drawer,
		drawerScale = drawerScale,
		closeBtn = closeBtn,
		slotsPill = slotsPill,
		totalRateLbl = totalRateLbl,
		list = list,
		equipBestBtn = equipBestBtn,
		previews = {},
		shimmers = {},
	}
end

type TabbedIndexWidgets = {
	modal: Frame,
	modalScale: UIScale,
	closeBtn: TextButton,
	foundPill: TextLabel,
	tabBtns: { [string]: TextButton },
	biomeList: ScrollingFrame,
	itemGrid: ScrollingFrame,
	previewViewport: ViewportPreview,
	previewHalo: Frame,
	previewShimmer: UIGradient?,
	previewNameLbl: TextLabel,
	previewRarityLbl: TextLabel,
	previewMoveStyleLbl: TextLabel,
	previewRateLbl: TextLabel,
	previewBiomeLbl: TextLabel,
	trailNameLbl: TextLabel,
	trailBonusLbl: TextLabel,
	trailSwatch: Frame,
	trailRibbonStripe: Frame,
	trailBoxStroke: UIStroke,
	trailBtn: TextButton,
	gridPreviews: { ViewportPreview },
	gridShimmers: { UIGradient },
	activeTab: string,
	selectedBiomeId: string?,
	selectedTrophyId: string?,
}

local function buildTabbedIndexModal(screenGui: ScreenGui): TabbedIndexWidgets
	local modal = Instance.new("Frame")
	modal.Name = "FiestaIndexModal"
	modal.AnchorPoint = Vector2.new(0.5, 0.5)
	modal.Position = UDim2.fromScale(0.5, 0.5)
	modal.Size = UDim2.fromScale(0.88, 0.84)
	modal.BackgroundColor3 = C.Cream
	modal.BorderSizePixel = 0
	modal.Visible = false
	modal.ZIndex = 52
	modal.Parent = screenGui
	addCorner(modal, 20)
	addStroke(modal, 3.4)
	addSizeConstraint(modal, Vector2.new(500, 330), Vector2.new(840, 520))
	local modalScale = ensureUIScale(modal)

	local banner = Instance.new("Frame")
	banner.Size = UDim2.new(1, 0, 0, 52)
	banner.BackgroundColor3 = PALETTE.BlueDrawer
	banner.BorderSizePixel = 0
	banner.Parent = modal
	addCorner(banner, 18)
	addStroke(banner, 3)

	local title = Instance.new("TextLabel")
	title.BackgroundTransparency = 1
	title.Position = UDim2.fromOffset(16, 0)
	title.Size = UDim2.fromOffset(180, 52)
	title.Text = "FIESTA INDEX"
	title.TextSize = 24
	title.TextXAlignment = Enum.TextXAlignment.Left
	styleBoldText(title, Enum.Font.FredokaOne)
	title.Parent = banner

	local foundPill = Instance.new("TextLabel")
	foundPill.AnchorPoint = Vector2.new(0, 0.5)
	foundPill.Position = UDim2.new(0, 198, 0.5, 0)
	foundPill.Size = UDim2.fromOffset(124, 28)
	foundPill.BackgroundColor3 = PALETTE.DarkPill
	foundPill.BorderSizePixel = 0
	foundPill.Text = "0/80 FOUND"
	foundPill.TextSize = 14
	styleBoldText(foundPill, Enum.Font.SourceSansBold)
	foundPill.Parent = banner
	addCorner(foundPill, 9)
	addStroke(foundPill, 2, C.SunYellow)

	local indexSub = Instance.new("TextLabel")
	indexSub.Name = "FolkloreSubtitle"
	indexSub.BackgroundTransparency = 1
	indexSub.AnchorPoint = Vector2.new(0, 0.5)
	indexSub.Position = UDim2.new(0, 332, 0.5, 0)
	indexSub.Size = UDim2.new(1, -390, 0, 24)
	indexSub.Text = "80 FILIPINO FOLKLORE & MYTHIC HEROES"
	indexSub.TextSize = 13
	indexSub.TextXAlignment = Enum.TextXAlignment.Left
	indexSub.TextTruncate = Enum.TextTruncate.AtEnd
	styleBoldText(indexSub, Enum.Font.Cartoon)
	indexSub.TextColor3 = C.SunYellow
	indexSub.Parent = banner

	local closeBtn = Instance.new("TextButton")
	closeBtn.AnchorPoint = Vector2.new(1, 0.5)
	closeBtn.Position = UDim2.new(1, -10, 0.5, 0)
	closeBtn.Size = UDim2.fromOffset(36, 36)
	closeBtn.BackgroundColor3 = C.FiestaRed
	closeBtn.BorderSizePixel = 0
	closeBtn.Text = "X"
	closeBtn.TextSize = 20
	styleBoldText(closeBtn, Enum.Font.FredokaOne)
	closeBtn.Parent = banner
	addCorner(closeBtn, 11)
	addStroke(closeBtn, 2.4)
	attachButtonBounce(closeBtn)

	-- Top 3 Tabs: World / Mystery / Special
	local tabBar = Instance.new("Frame")
	tabBar.BackgroundTransparency = 1
	tabBar.Position = UDim2.fromOffset(12, 58)
	tabBar.Size = UDim2.new(1, -24, 0, 36)
	tabBar.Parent = modal

	local tabLayout = Instance.new("UIListLayout")
	tabLayout.FillDirection = Enum.FillDirection.Horizontal
	tabLayout.Padding = UDim.new(0, 8)
	tabLayout.SortOrder = Enum.SortOrder.LayoutOrder
	tabLayout.Parent = tabBar

	local tabBtns: { [string]: TextButton } = {}
	for idx, tabName in ipairs({ "World", "Mystery", "Special" }) do
		local tBtn = Instance.new("TextButton")
		tBtn.Name = "Tab_" .. tabName
		tBtn.Size = UDim2.fromOffset(124, 34)
		tBtn.BackgroundColor3 = if idx == 1 then C.SunYellow else C.White
		tBtn.BorderSizePixel = 0
		tBtn.AutoButtonColor = true
		tBtn.Text = string.upper(tabName)
		tBtn.TextSize = 17
		tBtn.LayoutOrder = idx
		styleBoldText(tBtn, Enum.Font.FredokaOne)
		tBtn.TextColor3 = if idx == 1 then C.White else C.DarkOutline
		tBtn.Parent = tabBar
		addCorner(tBtn, 11)
		addStroke(tBtn, 2.4)
		attachButtonBounce(tBtn)
		tabBtns[tabName] = tBtn
	end

	-- 3-Column Body
	local body = Instance.new("Frame")
	body.BackgroundTransparency = 1
	body.Position = UDim2.fromOffset(12, 100)
	body.Size = UDim2.new(1, -24, 1, -110)
	body.Parent = modal

	-- Left: Biome List
	local biomeList = Instance.new("ScrollingFrame")
	biomeList.Name = "BiomeList"
	biomeList.Position = UDim2.fromOffset(0, 0)
	biomeList.Size = UDim2.new(0, 186, 1, 0)
	biomeList.BackgroundColor3 = Color3.fromRGB(244, 238, 224)
	biomeList.BorderSizePixel = 0
	biomeList.CanvasSize = UDim2.fromOffset(0, 0)
	biomeList.AutomaticCanvasSize = Enum.AutomaticSize.Y
	biomeList.ScrollingDirection = Enum.ScrollingDirection.Y
	biomeList.ScrollBarThickness = 6
	biomeList.Parent = body
	addCorner(biomeList, 14)
	addStroke(biomeList, 2.4)
	addPadding(biomeList, 6, 10, 6, 6)

	local biomeLayout = Instance.new("UIListLayout")
	biomeLayout.Padding = UDim.new(0, 6)
	biomeLayout.SortOrder = Enum.SortOrder.LayoutOrder
	biomeLayout.Parent = biomeList

	-- Center: 4x2 Grid of 8 Biome Items
	local itemGrid = Instance.new("ScrollingFrame")
	itemGrid.Name = "BiomeItemGrid"
	itemGrid.Position = UDim2.fromOffset(194, 0)
	itemGrid.Size = UDim2.new(1, -412, 1, 0)
	itemGrid.BackgroundColor3 = Color3.fromRGB(244, 238, 224)
	itemGrid.BorderSizePixel = 0
	itemGrid.CanvasSize = UDim2.fromOffset(0, 0)
	itemGrid.AutomaticCanvasSize = Enum.AutomaticSize.Y
	itemGrid.ScrollingDirection = Enum.ScrollingDirection.Y
	itemGrid.ScrollBarThickness = 6
	itemGrid.Parent = body
	addCorner(itemGrid, 14)
	addStroke(itemGrid, 2.4)
	addPadding(itemGrid, 6, 10, 6, 6)

	local itemGridLayout = Instance.new("UIGridLayout")
	itemGridLayout.CellSize = UDim2.new(0.25, -7, 0, 142)
	itemGridLayout.CellPadding = UDim2.fromOffset(6, 6)
	itemGridLayout.FillDirection = Enum.FillDirection.Horizontal
	itemGridLayout.FillDirectionMaxCells = 4
	itemGridLayout.SortOrder = Enum.SortOrder.LayoutOrder
	itemGridLayout.Parent = itemGrid

	-- Right: Preview & Trail Reward Panel
	local rightPanel = Instance.new("Frame")
	rightPanel.Name = "PreviewAndTrailPanel"
	rightPanel.AnchorPoint = Vector2.new(1, 0)
	rightPanel.Position = UDim2.fromScale(1, 0)
	rightPanel.Size = UDim2.new(0, 210, 1, 0)
	rightPanel.BackgroundColor3 = C.White
	rightPanel.BorderSizePixel = 0
	rightPanel.Parent = body
	addCorner(rightPanel, 14)
	addStroke(rightPanel, 2.6)

	local previewViewport = createViewportPreview(
		rightPanel,
		UDim2.new(1, -20, 0, 126),
		UDim2.new(0.5, 0, 0, 10),
		Vector2.new(0.5, 0),
		PALETTE.SilhouetteWell,
		C.SkyBlue,
		12,
		0
	)
	local previewHalo = createSilhouetteHalo(previewViewport.container, C.SkyBlue, false)

	local previewRarityLbl = Instance.new("TextLabel")
	previewRarityLbl.Position = UDim2.fromOffset(10, 142)
	previewRarityLbl.Size = UDim2.new(0.5, -13, 0, 22)
	previewRarityLbl.BackgroundColor3 = C.SkyBlue
	previewRarityLbl.BorderSizePixel = 0
	previewRarityLbl.Text = "COMMON"
	previewRarityLbl.TextSize = 11
	styleBoldText(previewRarityLbl, Enum.Font.SourceSansBold)
	previewRarityLbl.Parent = rightPanel
	addCorner(previewRarityLbl, 7)
	addStroke(previewRarityLbl, 1.8)

	local previewMoveStyleLbl = Instance.new("TextLabel")
	previewMoveStyleLbl.Name = "PreviewMoveStyleTag"
	previewMoveStyleLbl.AnchorPoint = Vector2.new(1, 0)
	previewMoveStyleLbl.Position = UDim2.new(1, -10, 0, 142)
	previewMoveStyleLbl.Size = UDim2.new(0.5, -13, 0, 22)
	previewMoveStyleLbl.BackgroundColor3 = MOVE_STYLE_COLORS.STRIDER
	previewMoveStyleLbl.BorderSizePixel = 0
	previewMoveStyleLbl.Text = "STRIDER"
	previewMoveStyleLbl.TextSize = 11
	styleBoldText(previewMoveStyleLbl, Enum.Font.SourceSansBold)
	previewMoveStyleLbl.Parent = rightPanel
	addCorner(previewMoveStyleLbl, 7)
	addStroke(previewMoveStyleLbl, 1.8)

	local previewNameLbl = Instance.new("TextLabel")
	previewNameLbl.BackgroundTransparency = 1
	previewNameLbl.Position = UDim2.fromOffset(8, 168)
	previewNameLbl.Size = UDim2.new(1, -16, 0, 24)
	previewNameLbl.Font = Enum.Font.FredokaOne
	previewNameLbl.Text = "Select folklore"
	previewNameLbl.TextColor3 = C.DarkOutline
	previewNameLbl.TextSize = 17
	previewNameLbl.TextTruncate = Enum.TextTruncate.AtEnd
	previewNameLbl.Parent = rightPanel

	local previewRateLbl = Instance.new("TextLabel")
	previewRateLbl.BackgroundTransparency = 1
	previewRateLbl.Position = UDim2.fromOffset(8, 192)
	previewRateLbl.Size = UDim2.new(1, -16, 0, 20)
	previewRateLbl.Font = Enum.Font.SourceSansBold
	previewRateLbl.Text = "+Php 0/s"
	previewRateLbl.TextColor3 = C.LeafGreen
	previewRateLbl.TextSize = 15
	previewRateLbl.Parent = rightPanel

	local previewBiomeLbl = Instance.new("TextLabel")
	previewBiomeLbl.BackgroundTransparency = 1
	previewBiomeLbl.Position = UDim2.fromOffset(8, 214)
	previewBiomeLbl.Size = UDim2.new(1, -16, 0, 18)
	previewBiomeLbl.Font = Enum.Font.Cartoon
	previewBiomeLbl.Text = "Barangay Yard"
	previewBiomeLbl.TextColor3 = Color3.fromRGB(108, 96, 88)
	previewBiomeLbl.TextSize = 14
	previewBiomeLbl.Parent = rightPanel

	-- Compact Trail-Bonus Pill at bottom of rightPanel (zero clipping)
	local trailBox = Instance.new("Frame")
	trailBox.Name = "TrailBonusPill"
	trailBox.AnchorPoint = Vector2.new(0.5, 1)
	trailBox.Position = UDim2.new(0.5, 0, 1, -8)
	trailBox.Size = UDim2.new(1, -16, 0, 102)
	trailBox.BackgroundColor3 = PALETTE.DarkPill
	trailBox.BorderSizePixel = 0
	trailBox.Parent = rightPanel
	addCorner(trailBox, 13)
	local trailBoxStroke = addStroke(trailBox, 2.4, C.SunYellow)

	-- Colored Trail Ribbon Icon
	local trailSwatch = Instance.new("Frame")
	trailSwatch.Name = "TrailRibbonIcon"
	trailSwatch.Position = UDim2.fromOffset(8, 10)
	trailSwatch.Size = UDim2.fromOffset(28, 34)
	trailSwatch.BackgroundColor3 = C.SunYellow
	trailSwatch.BorderSizePixel = 0
	trailSwatch.ClipsDescendants = true
	trailSwatch.Parent = trailBox
	addCorner(trailSwatch, 8)
	addStroke(trailSwatch, 2, C.DarkOutline)

	local trailRibbonStripe = makeVecPart(
		trailSwatch,
		UDim2.fromOffset(10, 42),
		UDim2.fromScale(0.5, 0.5),
		C.White,
		4,
		0,
		nil,
		24,
		2
	)
	trailRibbonStripe.BackgroundTransparency = 0.42
	makeVecPart(trailSwatch, UDim2.fromOffset(6, 6), UDim2.fromScale(0.28, 0.25), C.White, 4, 0, nil, 0, 3)

	local trailNameLbl = Instance.new("TextLabel")
	trailNameLbl.Name = "TrailNameLabel"
	trailNameLbl.BackgroundTransparency = 1
	trailNameLbl.Position = UDim2.fromOffset(42, 7)
	trailNameLbl.Size = UDim2.new(1, -48, 0, 19)
	trailNameLbl.Text = "Banig Trail"
	trailNameLbl.TextSize = 14
	trailNameLbl.TextTruncate = Enum.TextTruncate.AtEnd
	trailNameLbl.TextXAlignment = Enum.TextXAlignment.Left
	styleBoldText(trailNameLbl, Enum.Font.FredokaOne)
	trailNameLbl.Parent = trailBox

	local trailBonusLbl = Instance.new("TextLabel")
	trailBonusLbl.Name = "TrailBonusBadge"
	trailBonusLbl.Position = UDim2.fromOffset(42, 28)
	trailBonusLbl.Size = UDim2.fromOffset(0, 19)
	trailBonusLbl.AutomaticSize = Enum.AutomaticSize.X
	trailBonusLbl.BackgroundColor3 = PALETTE.GreenDarkBg
	trailBonusLbl.BorderSizePixel = 0
	trailBonusLbl.Text = "+2% Php/s"
	trailBonusLbl.TextSize = 12
	styleBoldText(trailBonusLbl, Enum.Font.SourceSansBold)
	trailBonusLbl.TextColor3 = PALETTE.GreenText
	trailBonusLbl.Parent = trailBox
	addCorner(trailBonusLbl, 6)
	addStroke(trailBonusLbl, 1.5, C.LeafGreen)
	addPadding(trailBonusLbl, 7, 7, 0, 0)

	local trailBtn = Instance.new("TextButton")
	trailBtn.Name = "TrailActionButton"
	trailBtn.AnchorPoint = Vector2.new(0.5, 1)
	trailBtn.Position = UDim2.new(0.5, 0, 1, -8)
	trailBtn.Size = UDim2.new(1, -16, 0, 32)
	trailBtn.BackgroundColor3 = PALETTE.MutedBtn
	trailBtn.BorderSizePixel = 0
	trailBtn.AutoButtonColor = true
	trailBtn.Text = "LOCKED (0/8)"
	trailBtn.TextSize = 14
	styleBoldText(trailBtn, Enum.Font.FredokaOne)
	trailBtn.Parent = trailBox
	addCorner(trailBtn, 9)
	addStroke(trailBtn, 2)
	attachButtonBounce(trailBtn)

	return {
		modal = modal,
		modalScale = modalScale,
		closeBtn = closeBtn,
		foundPill = foundPill,
		tabBtns = tabBtns,
		biomeList = biomeList,
		itemGrid = itemGrid,
		previewViewport = previewViewport,
		previewHalo = previewHalo,
		previewShimmer = nil,
		previewNameLbl = previewNameLbl,
		previewRarityLbl = previewRarityLbl,
		previewMoveStyleLbl = previewMoveStyleLbl,
		previewRateLbl = previewRateLbl,
		previewBiomeLbl = previewBiomeLbl,
		trailNameLbl = trailNameLbl,
		trailBonusLbl = trailBonusLbl,
		trailSwatch = trailSwatch,
		trailRibbonStripe = trailRibbonStripe,
		trailBoxStroke = trailBoxStroke,
		trailBtn = trailBtn,
		gridPreviews = {},
		gridShimmers = {},
		activeTab = "World",
		selectedBiomeId = nil,
		selectedTrophyId = nil,
	}
end

type GearCardWidgets = {
	gearId: string,
	cost: number,
	actionBtn: TextButton,
	preview: ViewportPreview,
}

type GearShopWidgets = {
	modal: Frame,
	modalScale: UIScale,
	closeBtn: TextButton,
	detailsBtn: TextButton,
	scroller: ScrollingFrame,
	cards: { GearCardWidgets },
	previews: { ViewportPreview },
	shimmers: { UIGradient },
}

local function buildGearShopModal(screenGui: ScreenGui): GearShopWidgets
	local modal = Instance.new("Frame")
	modal.Name = "GearShopModal"
	modal.AnchorPoint = Vector2.new(0.5, 0.5)
	modal.Position = UDim2.fromScale(0.5, 0.5)
	modal.Size = UDim2.fromScale(0.88, 0.84)
	modal.BackgroundColor3 = C.Cream
	modal.BorderSizePixel = 0
	modal.Visible = false
	modal.ZIndex = 52
	modal.Parent = screenGui
	addCorner(modal, 20)
	addStroke(modal, 3.4)
	addSizeConstraint(modal, Vector2.new(480, 430), Vector2.new(800, 506))
	local modalScale = ensureUIScale(modal)

	local banner = Instance.new("Frame")
	banner.Size = UDim2.new(1, 0, 0, 54)
	banner.BackgroundColor3 = C.FiestaRed
	banner.BorderSizePixel = 0
	banner.Parent = modal
	addCorner(banner, 18)
	addStroke(banner, 3)

	local title = Instance.new("TextLabel")
	title.BackgroundTransparency = 1
	title.Position = UDim2.fromOffset(18, 0)
	title.Size = UDim2.new(1, -76, 1, 0)
	title.Text = "GEAR SHOP · 21 LAUNCHERS"
	title.TextSize = 24
	title.TextXAlignment = Enum.TextXAlignment.Left
	styleBoldText(title, Enum.Font.FredokaOne)
	title.Parent = banner

	local closeBtn = Instance.new("TextButton")
	closeBtn.AnchorPoint = Vector2.new(1, 0.5)
	closeBtn.Position = UDim2.new(1, -10, 0.5, 0)
	closeBtn.Size = UDim2.fromOffset(38, 38)
	closeBtn.BackgroundColor3 = C.SunYellow
	closeBtn.BorderSizePixel = 0
	closeBtn.Text = "X"
	closeBtn.TextSize = 21
	styleBoldText(closeBtn, Enum.Font.FredokaOne)
	closeBtn.Parent = banner
	addCorner(closeBtn, 12)
	addStroke(closeBtn, 2.5)
	attachButtonBounce(closeBtn)

	local scroller = Instance.new("ScrollingFrame")
	scroller.Name = "GearHorizontalScroller"
	scroller.BackgroundTransparency = 1
	scroller.Position = UDim2.fromOffset(14, 60)
	scroller.Size = UDim2.new(1, -28, 1, -104)
	scroller.CanvasSize = UDim2.fromOffset(0, 0)
	scroller.AutomaticCanvasSize = Enum.AutomaticSize.X
	scroller.ScrollingDirection = Enum.ScrollingDirection.X
	scroller.ScrollBarThickness = 8
	scroller.BorderSizePixel = 0
	scroller.Parent = modal
	addPadding(scroller, 4, 4, 4, 12)

	local hLayout = Instance.new("UIListLayout")
	hLayout.FillDirection = Enum.FillDirection.Horizontal
	hLayout.VerticalAlignment = Enum.VerticalAlignment.Center
	hLayout.Padding = UDim.new(0, 12)
	hLayout.SortOrder = Enum.SortOrder.LayoutOrder
	hLayout.Parent = scroller

	local footer = Instance.new("Frame")
	footer.Name = "GearShopFooter"
	footer.AnchorPoint = Vector2.new(0.5, 1)
	footer.Position = UDim2.new(0.5, 0, 1, -8)
	footer.Size = UDim2.new(1, -28, 0, 32)
	footer.BackgroundColor3 = PALETTE.DarkPill
	footer.BorderSizePixel = 0
	footer.Parent = modal
	addCorner(footer, 10)
	addStroke(footer, 2, C.SunYellow)

	local footerLbl = Instance.new("TextLabel")
	footerLbl.Name = "GearShopFooterLabel"
	footerLbl.BackgroundTransparency = 1
	footerLbl.Position = UDim2.fromOffset(12, 0)
	footerLbl.Size = UDim2.new(1, -118, 1, 0)
	footerLbl.Text = "Better dice = bigger rewards & better mutations!"
	footerLbl.TextSize = 14
	footerLbl.TextXAlignment = Enum.TextXAlignment.Left
	footerLbl.TextTruncate = Enum.TextTruncate.AtEnd
	styleBoldText(footerLbl, Enum.Font.Cartoon)
	footerLbl.TextColor3 = C.SunYellow
	footerLbl.Parent = footer

	local detailsBtn = createDetailsPillButton(
		footer,
		"GearShopDetailsButton",
		UDim2.new(1, -4, 0.5, 0),
		Vector2.new(1, 0.5),
		94,
		24,
		13,
		3
	)

	local cards: { GearCardWidgets } = {}
	local previews: { ViewportPreview } = {}
	local shimmers: { UIGradient } = {}

	local gearList = getGearList()
	for idx, gear in ipairs(gearList) do
		local rColor = getRarityColor(gear.rarity)
		local rLabel = getRarityLabel(gear.rarity)

		local card = Instance.new("Frame")
		card.Name = "GearCard_" .. tostring(gear.id)
		card.Size = UDim2.fromOffset(228, 376)
		card.BackgroundColor3 = C.White
		card.BorderSizePixel = 0
		card.ClipsDescendants = false
		card.LayoutOrder = idx
		card.Parent = scroller
		addCorner(card, 16)
		local cardStroke = addStroke(card, 3, rColor)
		applyRarityShimmer(cardStroke, gear.rarity, shimmers, (idx - 1) * 28)

		local nameLbl = Instance.new("TextLabel")
		nameLbl.BackgroundTransparency = 1
		nameLbl.Position = UDim2.fromOffset(8, 6)
		nameLbl.Size = UDim2.new(1, -16, 0, 20)
		nameLbl.Font = Enum.Font.FredokaOne
		nameLbl.Text = gear.name or tostring(gear.id)
		nameLbl.TextColor3 = C.DarkOutline
		nameLbl.TextSize = 17
		nameLbl.TextTruncate = Enum.TextTruncate.AtEnd
		nameLbl.Parent = card

		local subLbl = Instance.new("TextLabel")
		subLbl.AnchorPoint = Vector2.new(0.5, 0)
		subLbl.Position = UDim2.new(0.5, 0, 0, 28)
		subLbl.Size = UDim2.fromOffset(104, 18)
		subLbl.BackgroundColor3 = rColor
		subLbl.BorderSizePixel = 0
		subLbl.Text = rLabel
		subLbl.TextSize = 11
		styleBoldText(subLbl, Enum.Font.SourceSansBold)
		subLbl.Parent = card
		addCorner(subLbl, 6)
		addStroke(subLbl, 1.5)

		local preview = createViewportPreview(
			card,
			UDim2.new(1, -24, 0, 108),
			UDim2.new(0.5, 0, 0, 50),
			Vector2.new(0.5, 0),
			rColor:Lerp(Color3.fromRGB(246, 242, 234), 0.76),
			rColor,
			12,
			(idx - 1) * 0.45
		)
		applyRarityShimmer(preview.stroke, gear.rarity, shimmers, (idx - 1) * 28 + 16)
		if type(CfgAny.buildGearModel) == "function" then
			local okModel, gModel = pcall(CfgAny.buildGearModel, gear.id, 1)
			if okModel and typeof(gModel) == "Instance" and gModel:IsA("Model") then
				mountPreviewModel(preview, gModel, true, 0)
			end
		end
		table.insert(previews, preview)

		local rangeBonus = gear.rangeBonus or 0
		local rangePill = Instance.new("TextLabel")
		rangePill.AnchorPoint = Vector2.new(0.5, 0)
		rangePill.Position = UDim2.new(0.5, 0, 0, 164)
		rangePill.Size = UDim2.new(1, -24, 0, 22)
		rangePill.BackgroundColor3 = PALETTE.DarkPill
		rangePill.BorderSizePixel = 0
		rangePill.Text = if rangeBonus > 0 then string.format("+%dm RANGE", rangeBonus) else "STARTER RANGE"
		rangePill.TextSize = 13
		styleBoldText(rangePill, Enum.Font.SourceSansBold)
		rangePill.TextColor3 = C.SkyBlue
		rangePill.Parent = card
		addCorner(rangePill, 8)
		addStroke(rangePill, 1.6, C.SkyBlue)

		-- Dedicated Luck Dice Slot Pips Tray (Y=194..294, clean 22px breathing room above actionBtn at Y=316..362)
		local diceSlots: { string } = gear.diceSlots or {}
		local diceTray = Instance.new("Frame")
		diceTray.Name = "LuckDiceTray"
		diceTray.AnchorPoint = Vector2.new(0.5, 0)
		diceTray.Position = UDim2.new(0.5, 0, 0, 194)
		diceTray.Size = UDim2.new(1, -18, 0, 100)
		diceTray.BackgroundColor3 = Color3.fromRGB(246, 242, 232)
		diceTray.BorderSizePixel = 0
		diceTray.ClipsDescendants = false
		diceTray.Parent = card
		addCorner(diceTray, 10)
		addStroke(diceTray, 1.8, rColor:Lerp(C.DarkOutline, 0.35))

		local diceTitle = Instance.new("TextLabel")
		diceTitle.BackgroundTransparency = 1
		diceTitle.Position = UDim2.fromOffset(0, 5)
		diceTitle.Size = UDim2.new(1, 0, 0, 16)
		diceTitle.Font = Enum.Font.SourceSansBold
		diceTitle.Text = string.format("LUCK DICE (%d)", #diceSlots)
		diceTitle.TextColor3 = Color3.fromRGB(92, 82, 74)
		diceTitle.TextSize = 11
		diceTitle.Parent = diceTray

		local diceRow = Instance.new("Frame")
		diceRow.Name = "LuckDiceRow"
		diceRow.BackgroundTransparency = 1
		diceRow.Position = UDim2.fromOffset(4, 24)
		diceRow.Size = UDim2.new(1, -8, 0, 70)
		diceRow.ClipsDescendants = false
		diceRow.Parent = diceTray

		local dLayout = Instance.new("UIListLayout")
		dLayout.FillDirection = Enum.FillDirection.Horizontal
		dLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
		dLayout.VerticalAlignment = Enum.VerticalAlignment.Center
		dLayout.Padding = UDim.new(0, if #diceSlots >= 5 then 5 else 6)
		dLayout.SortOrder = Enum.SortOrder.LayoutOrder
		dLayout.Parent = diceRow

		local dieSize = if #diceSlots >= 5 then 34 else 42
		for dIdx, dTier in ipairs(diceSlots) do
			createLuckDiePip(diceRow, dTier, dieSize, dIdx)
		end

		local actionBtn = Instance.new("TextButton")
		actionBtn.Name = "GearActionButton"
		actionBtn.AnchorPoint = Vector2.new(0.5, 0)
		actionBtn.Position = UDim2.new(0.5, 0, 0, 316)
		actionBtn.Size = UDim2.new(1, -20, 0, 46)
		actionBtn.BackgroundColor3 = C.LeafGreen
		actionBtn.BorderSizePixel = 0
		actionBtn.AutoButtonColor = true
		actionBtn.Text = if (gear.cost or 0) <= 0 then "EQUIP" else formatPhp(gear.cost or 0)
		actionBtn.TextSize = 18
		styleBoldText(actionBtn, Enum.Font.FredokaOne)
		actionBtn.Parent = card
		addCorner(actionBtn, 12)
		addStroke(actionBtn, 2.8)
		attachButtonBounce(actionBtn)

		local gearIdStr = tostring(gear.id)
		table.insert(cards, {
			gearId = gearIdStr,
			cost = gear.cost or 0,
			actionBtn = actionBtn,
			preview = preview,
		})
	end

	return {
		modal = modal,
		modalScale = modalScale,
		closeBtn = closeBtn,
		detailsBtn = detailsBtn,
		scroller = scroller,
		cards = cards,
		previews = previews,
		shimmers = shimmers,
	}
end

type HotbarSlotWidgets = {
	btn: TextButton,
	stroke: UIStroke,
	keyLbl: TextLabel,
	titleLbl: TextLabel,
	subLbl: TextLabel,
}

type BottomHotbarWidgets = {
	bar: Frame,
	slots: { HotbarSlotWidgets },
	selectedSlot: number,
}

local function buildBottomHotbar(screenGui: ScreenGui): BottomHotbarWidgets
	local bar = Instance.new("Frame")
	bar.Name = "BottomHotbar"
	bar.AnchorPoint = Vector2.new(0.5, 1)
	bar.Position = UDim2.new(0.5, 0, 1, -10)
	bar.Size = UDim2.fromOffset(368, 66)
	bar.BackgroundTransparency = 1
	bar.ZIndex = 36
	bar.Parent = screenGui

	local layout = Instance.new("UIListLayout")
	layout.FillDirection = Enum.FillDirection.Horizontal
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	layout.VerticalAlignment = Enum.VerticalAlignment.Center
	layout.Padding = UDim.new(0, 8)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = bar

	local slots: { HotbarSlotWidgets } = {}
	for i = 1, 5 do
		local btn = Instance.new("TextButton")
		btn.Name = "HotbarSlot_" .. tostring(i)
		btn.Size = UDim2.fromOffset(66, 62)
		btn.BackgroundColor3 = PALETTE.DarkPill
		btn.BorderSizePixel = 0
		btn.AutoButtonColor = true
		btn.Text = ""
		btn.LayoutOrder = i
		btn.Parent = bar
		addCorner(btn, 13)
		local stroke = addStroke(btn, if i == 1 then 3.4 else 2.4, if i == 1 then C.SunYellow else C.DarkOutline)
		attachButtonBounce(btn)

		local keyLbl = Instance.new("TextLabel")
		keyLbl.Position = UDim2.fromOffset(4, 3)
		keyLbl.Size = UDim2.fromOffset(18, 18)
		keyLbl.BackgroundColor3 = if i == 1 then C.SunYellow else Color3.fromRGB(56, 62, 80)
		keyLbl.BorderSizePixel = 0
		keyLbl.Text = tostring(i)
		keyLbl.TextSize = 12
		styleBoldText(keyLbl, Enum.Font.FredokaOne)
		keyLbl.Parent = btn
		addCorner(keyLbl, 5)

		local titleLbl = Instance.new("TextLabel")
		titleLbl.BackgroundTransparency = 1
		titleLbl.Position = UDim2.fromOffset(4, 22)
		titleLbl.Size = UDim2.new(1, -8, 0, 22)
		titleLbl.Text = if i == 1 then "TIRADOR" else "-"
		titleLbl.TextSize = 11
		titleLbl.TextTruncate = Enum.TextTruncate.AtEnd
		styleBoldText(titleLbl, Enum.Font.FredokaOne)
		titleLbl.Parent = btn

		local subLbl = Instance.new("TextLabel")
		subLbl.BackgroundTransparency = 1
		subLbl.AnchorPoint = Vector2.new(0.5, 1)
		subLbl.Position = UDim2.new(0.5, 0, 1, -3)
		subLbl.Size = UDim2.new(1, -8, 0, 15)
		subLbl.Text = if i == 1 then "GEAR" else ""
		subLbl.TextSize = 10
		subLbl.TextTruncate = Enum.TextTruncate.AtEnd
		styleBoldText(subLbl, Enum.Font.SourceSansBold)
		subLbl.TextColor3 = PALETTE.GreenText
		subLbl.Parent = btn

		btn.MouseButton1Click:Connect(function()
			if globalHandlers.hotbarSelect then
				globalHandlers.hotbarSelect(i)
			end
		end)

		table.insert(slots, {
			btn = btn,
			stroke = stroke,
			keyLbl = keyLbl,
			titleLbl = titleLbl,
			subLbl = subLbl,
		})
	end

	return {
		bar = bar,
		slots = slots,
		selectedSlot = 1,
	}
end

type UnlockBannerWidgets = {
	frame: Frame,
	titleLbl: TextLabel,
	buyBtn: TextButton,
	dismissBtn: TextButton,
	activeAlert: UnlockAlertEntry?,
	dismissedKey: string?,
}

local function buildUnlockBanner(screenGui: ScreenGui): UnlockBannerWidgets
	local frame = Instance.new("Frame")
	frame.Name = "TopUnlockBanner"
	frame.AnchorPoint = Vector2.new(0.5, 0)
	frame.Position = UDim2.new(0.5, 0, 0, 10)
	frame.Size = UDim2.fromOffset(396, 46)
	frame.BackgroundColor3 = PALETTE.DarkPill
	frame.BorderSizePixel = 0
	frame.Visible = false
	frame.ZIndex = 48
	frame.Parent = screenGui
	addCorner(frame, 14)
	addStroke(frame, 3, C.SunYellow)

	local titleLbl = Instance.new("TextLabel")
	titleLbl.BackgroundTransparency = 1
	titleLbl.Position = UDim2.fromOffset(14, 0)
	titleLbl.Size = UDim2.new(1, -148, 1, 0)
	titleLbl.Text = "NEW GEAR UNLOCKED!"
	titleLbl.TextSize = 18
	titleLbl.TextXAlignment = Enum.TextXAlignment.Left
	titleLbl.TextTruncate = Enum.TextTruncate.AtEnd
	styleBoldText(titleLbl, Enum.Font.FredokaOne)
	titleLbl.TextColor3 = C.SunYellow
	titleLbl.Parent = frame

	local buyBtn = Instance.new("TextButton")
	buyBtn.Name = "UnlockBannerBuyButton"
	buyBtn.AnchorPoint = Vector2.new(1, 0.5)
	buyBtn.Position = UDim2.new(1, -42, 0.5, 0)
	buyBtn.Size = UDim2.fromOffset(88, 32)
	buyBtn.BackgroundColor3 = C.LeafGreen
	buyBtn.BorderSizePixel = 0
	buyBtn.AutoButtonColor = true
	buyBtn.Text = "BUY"
	buyBtn.TextSize = 17
	styleBoldText(buyBtn, Enum.Font.FredokaOne)
	buyBtn.Parent = frame
	addCorner(buyBtn, 10)
	addStroke(buyBtn, 2.2)
	attachButtonBounce(buyBtn)

	local dismissBtn = Instance.new("TextButton")
	dismissBtn.AnchorPoint = Vector2.new(1, 0.5)
	dismissBtn.Position = UDim2.new(1, -8, 0.5, 0)
	dismissBtn.Size = UDim2.fromOffset(28, 28)
	dismissBtn.BackgroundColor3 = C.FiestaRed
	dismissBtn.BorderSizePixel = 0
	dismissBtn.Text = "X"
	dismissBtn.TextSize = 15
	styleBoldText(dismissBtn, Enum.Font.FredokaOne)
	dismissBtn.Parent = frame
	addCorner(dismissBtn, 8)
	addStroke(dismissBtn, 2)
	attachButtonJuice(dismissBtn)

	return {
		frame = frame,
		titleLbl = titleLbl,
		buyBtn = buyBtn,
		dismissBtn = dismissBtn,
		activeAlert = nil,
		dismissedKey = nil,
	}
end

type RangeOverlayWidgets = {
	layer: Frame,
	scopeRing: Frame,
	biomePill: TextLabel,
	zoomFill: Frame,
	zoomKnob: Frame,
	leaveBtn: TextButton,
	detailsBtn: TextButton,
}

local function buildScopeReticle(layer: Frame): Frame
	local scopeGroup = Instance.new("Frame")
	scopeGroup.Name = "TiradorScopeOverlay"
	scopeGroup.Size = UDim2.fromScale(1, 1)
	scopeGroup.BackgroundTransparency = 1
	scopeGroup.Active = false
	scopeGroup.ZIndex = 1
	scopeGroup.Parent = layer

	local vigColor = Color3.fromRGB(8, 10, 18)
	local vigSeq = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.14),
		NumberSequenceKeypoint.new(0.55, 0.56),
		NumberSequenceKeypoint.new(1, 1),
	})

	local function makeVigEdge(name: string, anchor: Vector2, pos: UDim2, size: UDim2, rot: number)
		local bar = Instance.new("Frame")
		bar.Name = name
		bar.AnchorPoint = anchor
		bar.Position = pos
		bar.Size = size
		bar.BackgroundColor3 = vigColor
		bar.BackgroundTransparency = 0
		bar.BorderSizePixel = 0
		bar.Active = false
		bar.ZIndex = 1
		bar.Parent = scopeGroup

		local grad = Instance.new("UIGradient")
		grad.Transparency = vigSeq
		grad.Rotation = rot
		grad.Parent = bar
	end

	makeVigEdge("VignetteTop", Vector2.new(0, 0), UDim2.fromScale(0, 0), UDim2.new(1, 0, 0.15, 0), 90)
	makeVigEdge("VignetteBottom", Vector2.new(0, 1), UDim2.fromScale(0, 1), UDim2.new(1, 0, 0.15, 0), 270)
	makeVigEdge("VignetteLeft", Vector2.new(0, 0), UDim2.fromScale(0, 0), UDim2.new(0.14, 0, 1, 0), 0)
	makeVigEdge("VignetteRight", Vector2.new(1, 0), UDim2.fromScale(1, 0), UDim2.new(0.14, 0, 1, 0), 180)

	-- Crisp Circular Scope Lens Ring (100% transparent interior so 3D targets stay crisp & clickable)
	local scopeRing = Instance.new("Frame")
	scopeRing.Name = "ScopeLensRing"
	scopeRing.AnchorPoint = Vector2.new(0.5, 0.5)
	scopeRing.Position = UDim2.fromScale(0.5, 0.5)
	scopeRing.Size = UDim2.fromScale(0.68, 0.68)
	scopeRing.BackgroundTransparency = 1
	scopeRing.BorderSizePixel = 0
	scopeRing.Active = false
	scopeRing.ZIndex = 2
	scopeRing.Parent = scopeGroup

	local aspect = Instance.new("UIAspectRatioConstraint")
	aspect.AspectRatio = 1
	aspect.Parent = scopeRing

	local ringCorner = Instance.new("UICorner")
	ringCorner.CornerRadius = UDim.new(0.5, 0)
	ringCorner.Parent = scopeRing

	local outerStroke = addStroke(scopeRing, 4.2, Color3.fromRGB(14, 18, 28))
	outerStroke.Transparency = 0.16

	local innerRing = Instance.new("Frame")
	innerRing.Name = "ScopeInnerGoldRing"
	innerRing.AnchorPoint = Vector2.new(0.5, 0.5)
	innerRing.Position = UDim2.fromScale(0.5, 0.5)
	innerRing.Size = UDim2.fromScale(0.955, 0.955)
	innerRing.BackgroundTransparency = 1
	innerRing.BorderSizePixel = 0
	innerRing.Active = false
	innerRing.ZIndex = 2
	innerRing.Parent = scopeRing

	local innerCorner = Instance.new("UICorner")
	innerCorner.CornerRadius = UDim.new(0.5, 0)
	innerCorner.Parent = innerRing

	local goldStroke = addStroke(innerRing, 1.6, C.SunYellow)
	goldStroke.Transparency = 0.42

	-- Fine Horizontal & Vertical Crosshair Hairlines (with open center gap around aim dot)
	local function makeHairline(name: string, anchor: Vector2, pos: UDim2, size: UDim2)
		local line = Instance.new("Frame")
		line.Name = name
		line.AnchorPoint = anchor
		line.Position = pos
		line.Size = size
		line.BackgroundColor3 = Color3.fromRGB(20, 24, 34)
		line.BackgroundTransparency = 0.18
		line.BorderSizePixel = 0
		line.Active = false
		line.ZIndex = 3
		line.Parent = scopeRing
		local lineStroke = addStroke(line, 0.8, C.White)
		lineStroke.Transparency = 0.65
	end

	makeHairline("CrosshairLeft", Vector2.new(0, 0.5), UDim2.fromScale(0.03, 0.5), UDim2.new(0.42, 0, 0, 2))
	makeHairline("CrosshairRight", Vector2.new(1, 0.5), UDim2.fromScale(0.97, 0.5), UDim2.new(0.42, 0, 0, 2))
	makeHairline("CrosshairTop", Vector2.new(0.5, 0), UDim2.fromScale(0.5, 0.03), UDim2.new(0, 2, 0.42, 0))
	makeHairline("CrosshairBottom", Vector2.new(0.5, 1), UDim2.fromScale(0.5, 0.97), UDim2.new(0, 2, 0.42, 0))

	-- Subtle Mil-Dot Rangefinder Ticks
	for _, offset in ipairs({ 0.25, 0.36, 0.64, 0.75 }) do
		local hTick = Instance.new("Frame")
		hTick.AnchorPoint = Vector2.new(0.5, 0.5)
		hTick.Position = UDim2.fromScale(offset, 0.5)
		hTick.Size = UDim2.fromOffset(2, 10)
		hTick.BackgroundColor3 = C.SunYellow
		hTick.BackgroundTransparency = 0.28
		hTick.BorderSizePixel = 0
		hTick.Active = false
		hTick.ZIndex = 3
		hTick.Parent = scopeRing

		local vTick = Instance.new("Frame")
		vTick.AnchorPoint = Vector2.new(0.5, 0.5)
		vTick.Position = UDim2.fromScale(0.5, offset)
		vTick.Size = UDim2.fromOffset(10, 2)
		vTick.BackgroundColor3 = C.SunYellow
		vTick.BackgroundTransparency = 0.28
		vTick.BorderSizePixel = 0
		vTick.Active = false
		vTick.ZIndex = 3
		vTick.Parent = scopeRing
	end

	-- Bright Gold/Red Center Aim Dot
	local aimDot = Instance.new("Frame")
	aimDot.Name = "CenterAimDot"
	aimDot.AnchorPoint = Vector2.new(0.5, 0.5)
	aimDot.Position = UDim2.fromScale(0.5, 0.5)
	aimDot.Size = UDim2.fromOffset(8, 8)
	aimDot.BackgroundColor3 = C.FiestaRed
	aimDot.BorderSizePixel = 0
	aimDot.Active = false
	aimDot.ZIndex = 4
	aimDot.Parent = scopeRing

	local dotCorner = Instance.new("UICorner")
	dotCorner.CornerRadius = UDim.new(0.5, 0)
	dotCorner.Parent = aimDot
	addStroke(aimDot, 1.8, C.SunYellow)

	return scopeRing
end

local function buildRangeOverlay(screenGui: ScreenGui): RangeOverlayWidgets
	local layer = Instance.new("Frame")
	layer.Name = "FiestaRangeOverlay"
	layer.Size = UDim2.fromScale(1, 1)
	layer.BackgroundTransparency = 1
	layer.Visible = false
	layer.ZIndex = 40
	layer.Parent = screenGui

	local scopeRing = buildScopeReticle(layer)

	local topBanner = Instance.new("Frame")
	topBanner.AnchorPoint = Vector2.new(0.5, 0)
	topBanner.Position = UDim2.new(0.5, 0, 0, 14)
	topBanner.Size = UDim2.fromOffset(310, 62)
	topBanner.BackgroundColor3 = PALETTE.DarkPill
	topBanner.BorderSizePixel = 0
	topBanner.ZIndex = 10
	topBanner.Parent = layer
	addCorner(topBanner, 16)
	addStroke(topBanner, 3.2, C.SunYellow)

	local shootLbl = Instance.new("TextLabel")
	shootLbl.BackgroundTransparency = 1
	shootLbl.Position = UDim2.fromOffset(8, 4)
	shootLbl.Size = UDim2.new(1, -16, 0, 30)
	shootLbl.Text = "SHOOT A TARGET!"
	shootLbl.TextSize = 25
	styleBoldText(shootLbl, Enum.Font.FredokaOne)
	shootLbl.TextColor3 = C.SunYellow
	shootLbl.Parent = topBanner

	local biomePill = Instance.new("TextLabel")
	biomePill.AnchorPoint = Vector2.new(0.5, 1)
	biomePill.Position = UDim2.new(0.5, 0, 1, -6)
	biomePill.Size = UDim2.new(1, -32, 0, 22)
	biomePill.BackgroundColor3 = C.LeafGreen
	biomePill.BorderSizePixel = 0
	biomePill.Text = "BARANGAY YARD"
	biomePill.TextSize = 14
	styleBoldText(biomePill, Enum.Font.SourceSansBold)
	biomePill.Parent = topBanner
	addCorner(biomePill, 8)
	addStroke(biomePill, 1.8)

	-- Left-Side Vertical W ZOOM IN / S ZOOM OUT Slider
	local zoomPanel = Instance.new("Frame")
	zoomPanel.Name = "ZoomSliderPanel"
	zoomPanel.AnchorPoint = Vector2.new(0, 0.5)
	zoomPanel.Position = UDim2.new(0, 18, 0.5, 0)
	zoomPanel.Size = UDim2.fromOffset(104, 224)
	zoomPanel.BackgroundColor3 = PALETTE.DarkPill
	zoomPanel.BackgroundTransparency = 0.12
	zoomPanel.BorderSizePixel = 0
	zoomPanel.ZIndex = 10
	zoomPanel.Parent = layer
	addCorner(zoomPanel, 15)
	addStroke(zoomPanel, 2.8, C.SkyBlue)

	local wLbl = Instance.new("TextLabel")
	wLbl.BackgroundTransparency = 1
	wLbl.Position = UDim2.fromOffset(4, 6)
	wLbl.Size = UDim2.new(1, -8, 0, 22)
	wLbl.Text = "W ZOOM IN"
	wLbl.TextSize = 13
	styleBoldText(wLbl, Enum.Font.FredokaOne)
	wLbl.TextColor3 = C.SkyBlue
	wLbl.Parent = zoomPanel

	local track = Instance.new("Frame")
	track.AnchorPoint = Vector2.new(0.5, 0.5)
	track.Position = UDim2.fromScale(0.5, 0.5)
	track.Size = UDim2.fromOffset(16, 154)
	track.BackgroundColor3 = Color3.fromRGB(48, 54, 72)
	track.BorderSizePixel = 0
	track.Parent = zoomPanel
	addCorner(track, 8)
	addStroke(track, 2)

	local zoomFill = Instance.new("Frame")
	zoomFill.AnchorPoint = Vector2.new(0.5, 1)
	zoomFill.Position = UDim2.fromScale(0.5, 1)
	zoomFill.Size = UDim2.fromScale(1, 0.5)
	zoomFill.BackgroundColor3 = C.SkyBlue
	zoomFill.BorderSizePixel = 0
	zoomFill.Parent = track
	addCorner(zoomFill, 8)

	local zoomKnob = Instance.new("Frame")
	zoomKnob.AnchorPoint = Vector2.new(0.5, 0.5)
	zoomKnob.Position = UDim2.fromScale(0.5, 0.5)
	zoomKnob.Size = UDim2.fromOffset(28, 16)
	zoomKnob.BackgroundColor3 = C.SunYellow
	zoomKnob.BorderSizePixel = 0
	zoomKnob.ZIndex = 3
	zoomKnob.Parent = track
	addCorner(zoomKnob, 6)
	addStroke(zoomKnob, 2.2)

	local sLbl = Instance.new("TextLabel")
	sLbl.BackgroundTransparency = 1
	sLbl.AnchorPoint = Vector2.new(0.5, 1)
	sLbl.Position = UDim2.new(0.5, 0, 1, -6)
	sLbl.Size = UDim2.new(1, -8, 0, 22)
	sLbl.Text = "S ZOOM OUT"
	sLbl.TextSize = 13
	styleBoldText(sLbl, Enum.Font.FredokaOne)
	sLbl.TextColor3 = C.Cream
	sLbl.Parent = zoomPanel

	-- Top-Left DETAILS Button (cleanly clear of center biome banner, left zoom slider, and top-right E LEAVE)
	local detailsBtn = createDetailsPillButton(
		layer,
		"RangeDetailsButton",
		UDim2.new(0, 18, 0, 16),
		Vector2.new(0, 0),
		106,
		42,
		17,
		12
	)

	-- Top-Right E LEAVE Button
	local leaveBtn = Instance.new("TextButton")
	leaveBtn.Name = "RangeLeaveButton"
	leaveBtn.AnchorPoint = Vector2.new(1, 0)
	leaveBtn.Position = UDim2.new(1, -16, 0, 16)
	leaveBtn.Size = UDim2.fromOffset(124, 46)
	leaveBtn.BackgroundColor3 = C.FiestaRed
	leaveBtn.BorderSizePixel = 0
	leaveBtn.AutoButtonColor = true
	leaveBtn.Text = "E LEAVE"
	leaveBtn.TextSize = 21
	leaveBtn.ZIndex = 10
	styleBoldText(leaveBtn, Enum.Font.FredokaOne)
	leaveBtn.Parent = layer
	addCorner(leaveBtn, 14)
	addStroke(leaveBtn, 3)
	attachButtonBounce(leaveBtn)

	leaveBtn.MouseButton1Click:Connect(function()
		if globalHandlers.rangeLeave then
			globalHandlers.rangeLeave()
		end
	end)

	return {
		layer = layer,
		scopeRing = scopeRing,
		biomePill = biomePill,
		zoomFill = zoomFill,
		zoomKnob = zoomKnob,
		leaveBtn = leaveBtn,
		detailsBtn = detailsBtn,
	}
end

type HatchRevealWidgets = {
	overlay: Frame,
	flashFrame: Frame,
	starburst: Frame,
	speedLines: Frame,
	diceStage: Frame,
	diceRow: Frame,
	diceTotalLbl: TextLabel,
	palayokStage: Frame,
	palayokPot: TextLabel,
	palayokOddsLbl: TextLabel,
	palayokOddsStroke: UIStroke,
	rewardCard: Frame,
	rewardRays: Frame,
	rewardViewport: ViewportPreview,
	rewardRarityLbl: TextLabel,
	rewardSizeLbl: TextLabel,
	rewardNameLbl: TextLabel,
	rewardRateLbl: TextLabel,
	continueBtn: TextButton,
	skipBtn: TextButton,
}

local function buildRadialSpeedLines(overlay: Frame): Frame
	local holder = Instance.new("Frame")
	holder.Name = "RadialSpeedLines"
	holder.AnchorPoint = Vector2.new(0.5, 0.5)
	holder.Position = UDim2.fromScale(0.5, 0.5)
	holder.Size = UDim2.fromOffset(760, 760)
	holder.BackgroundTransparency = 1
	holder.Visible = false
	holder.ZIndex = 76
	holder.Parent = overlay

	for i = 1, 12 do
		local ray = Instance.new("Frame")
		ray.Name = "SpeedRay_" .. tostring(i)
		ray.AnchorPoint = Vector2.new(0.5, 0.5)
		ray.Position = UDim2.fromScale(0.5, 0.5)
		ray.Size = UDim2.fromOffset(if i % 2 == 0 then 720 else 640, if i % 2 == 0 then 10 else 6)
		ray.Rotation = (i - 1) * 15
		ray.BackgroundColor3 = if i % 2 == 0 then C.SunYellow else C.White
		ray.BackgroundTransparency = 0.62
		ray.BorderSizePixel = 0
		ray.ZIndex = 76
		ray.Parent = holder
		addCorner(ray, 4)
	end

	return holder
end

type AnimatedHatchDie = {
	slot: Frame,
	face: TextLabel,
	badge: TextLabel,
	baseSize: number,
	finalMult: number,
	landed: boolean,
	lastEdgeFlip: boolean,
}

local function createAnimatedHatchDieSlot(
	parent: Instance,
	idx: number,
	dColor: Color3,
	dieBoxSize: number,
	finalMult: number,
	diceCount: number
): AnimatedHatchDie
	local slot = Instance.new("Frame")
	slot.Name = "RollDieSlot_" .. tostring(idx)
	slot.Size = UDim2.fromOffset(dieBoxSize, dieBoxSize + 20)
	slot.BackgroundTransparency = 1
	slot.BorderSizePixel = 0
	slot.LayoutOrder = idx * 2
	slot.Parent = parent

	local face = Instance.new("TextLabel")
	face.Name = "RollDie_" .. tostring(idx)
	face.AnchorPoint = Vector2.new(0.5, 0.5)
	face.Position = UDim2.new(0.5, 0, 0.5, -8)
	face.Size = UDim2.fromOffset(dieBoxSize, dieBoxSize)
	face.BackgroundColor3 = dColor
	face.BorderSizePixel = 0
	face.Text = "x2"
	face.TextSize = if diceCount >= 5 then 24 else 28
	face.ZIndex = 79
	styleBoldText(face, Enum.Font.FredokaOne)
	face.Parent = slot
	addCorner(face, 14)
	addStroke(face, 3.2, C.SunYellow)
	ensureUIScale(face)

	local gloss = Instance.new("Frame")
	gloss.Name = "DieGloss"
	gloss.AnchorPoint = Vector2.new(0.5, 0)
	gloss.Position = UDim2.new(0.5, 0, 0, 4)
	gloss.Size = UDim2.new(0.76, 0, 0.22, 0)
	gloss.BackgroundColor3 = C.White
	gloss.BackgroundTransparency = 0.72
	gloss.BorderSizePixel = 0
	gloss.ZIndex = 79
	gloss.Parent = face
	addCorner(gloss, 6)

	local badge = Instance.new("TextLabel")
	badge.Name = "DieMultBadge_" .. tostring(idx)
	badge.AnchorPoint = Vector2.new(0.5, 1)
	badge.Position = UDim2.new(0.5, 0, 1, 2)
	badge.Size = UDim2.fromOffset(50, 22)
	badge.BackgroundColor3 = PALETTE.DarkPill
	badge.BorderSizePixel = 0
	badge.Text = "x" .. tostring(finalMult)
	badge.TextSize = 14
	badge.Visible = false
	badge.ZIndex = 81
	styleBoldText(badge, Enum.Font.FredokaOne)
	badge.TextColor3 = PALETTE.GreenText
	badge.Parent = slot
	addCorner(badge, 8)
	addStroke(badge, 2.0, C.LeafGreen)
	ensureUIScale(badge)

	return {
		slot = slot,
		face = face,
		badge = badge,
		baseSize = dieBoxSize,
		finalMult = finalMult,
		landed = false,
		lastEdgeFlip = false,
	}
end

local function buildHatchRevealOverlay(screenGui: ScreenGui): HatchRevealWidgets
	local overlay = Instance.new("Frame")
	overlay.Name = "HatchRevealOverlay"
	overlay.Size = UDim2.fromScale(1, 1)
	overlay.BackgroundColor3 = Color3.fromRGB(14, 16, 24)
	overlay.BackgroundTransparency = 0.22
	overlay.Visible = false
	overlay.ZIndex = 75
	overlay.Parent = screenGui

	local flashFrame = Instance.new("Frame")
	flashFrame.Size = UDim2.fromScale(1, 1)
	flashFrame.BackgroundColor3 = C.White
	flashFrame.BackgroundTransparency = 1
	flashFrame.BorderSizePixel = 0
	flashFrame.ZIndex = 84
	flashFrame.Parent = overlay

	local speedLines = buildRadialSpeedLines(overlay)

	local starburst = Instance.new("Frame")
	starburst.AnchorPoint = Vector2.new(0.5, 0.5)
	starburst.Position = UDim2.fromScale(0.5, 0.5)
	starburst.Size = UDim2.fromOffset(360, 360)
	starburst.BackgroundColor3 = C.SunYellow
	starburst.BackgroundTransparency = 0.25
	starburst.BorderSizePixel = 0
	starburst.Visible = false
	starburst.ZIndex = 76
	starburst.Parent = overlay
	addCorner(starburst, 48)
	addStroke(starburst, 6, C.DarkOutline)

	-- Beat 2: Up to 5-Die Multiplicative Luck Roll Stage
	local diceStage = Instance.new("Frame")
	diceStage.AnchorPoint = Vector2.new(0.5, 0.5)
	diceStage.Position = UDim2.fromScale(0.5, 0.48)
	diceStage.Size = UDim2.fromOffset(640, 228)
	diceStage.BackgroundTransparency = 1
	diceStage.Visible = false
	diceStage.ZIndex = 78
	diceStage.Parent = overlay

	local diceTitle = Instance.new("TextLabel")
	diceTitle.BackgroundTransparency = 1
	diceTitle.Position = UDim2.fromOffset(0, 0)
	diceTitle.Size = UDim2.new(1, 0, 0, 36)
	diceTitle.Text = "ROLLING LUCK DICE!"
	diceTitle.TextSize = 28
	styleBoldText(diceTitle, Enum.Font.FredokaOne)
	diceTitle.TextColor3 = C.SunYellow
	diceTitle.Parent = diceStage

	local diceRow = Instance.new("Frame")
	diceRow.BackgroundTransparency = 1
	diceRow.Position = UDim2.fromOffset(0, 44)
	diceRow.Size = UDim2.new(1, 0, 0, 114)
	diceRow.Parent = diceStage

	local diceLayout = Instance.new("UIListLayout")
	diceLayout.FillDirection = Enum.FillDirection.Horizontal
	diceLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	diceLayout.VerticalAlignment = Enum.VerticalAlignment.Center
	diceLayout.Padding = UDim.new(0, 8)
	diceLayout.SortOrder = Enum.SortOrder.LayoutOrder
	diceLayout.Parent = diceRow

	local diceTotalLbl = Instance.new("TextLabel")
	diceTotalLbl.AnchorPoint = Vector2.new(0.5, 1)
	diceTotalLbl.Position = UDim2.new(0.5, 0, 1, 0)
	diceTotalLbl.Size = UDim2.fromOffset(0, 42)
	diceTotalLbl.AutomaticSize = Enum.AutomaticSize.X
	diceTotalLbl.BackgroundColor3 = PALETTE.DarkPill
	diceTotalLbl.BorderSizePixel = 0
	diceTotalLbl.Text = "LUCK x2"
	diceTotalLbl.TextSize = 22
	styleBoldText(diceTotalLbl, Enum.Font.FredokaOne)
	diceTotalLbl.TextColor3 = PALETTE.GreenText
	diceTotalLbl.Parent = diceStage
	addCorner(diceTotalLbl, 13)
	addStroke(diceTotalLbl, 2.8, C.LeafGreen)
	addPadding(diceTotalLbl, 18, 18, 0, 0)

	-- Beat 3: 7-Tier Palayok Size Escalation Stage
	local palayokStage = Instance.new("Frame")
	palayokStage.AnchorPoint = Vector2.new(0.5, 0.5)
	palayokStage.Position = UDim2.fromScale(0.5, 0.48)
	palayokStage.Size = UDim2.fromOffset(440, 268)
	palayokStage.BackgroundTransparency = 1
	palayokStage.Visible = false
	palayokStage.ZIndex = 78
	palayokStage.Parent = overlay

	local palayokPot = Instance.new("TextLabel")
	palayokPot.AnchorPoint = Vector2.new(0.5, 0.5)
	palayokPot.Position = UDim2.fromScale(0.5, 0.42)
	palayokPot.Size = UDim2.fromOffset(146, 146)
	palayokPot.BackgroundColor3 = Color3.fromRGB(214, 108, 52)
	palayokPot.BorderSizePixel = 0
	palayokPot.Text = "PALAYOK!"
	palayokPot.TextSize = 24
	styleBoldText(palayokPot, Enum.Font.FredokaOne)
	palayokPot.Parent = palayokStage
	addCorner(palayokPot, 999)
	addStroke(palayokPot, 4.5, C.SunYellow)

	local palayokOddsLbl = Instance.new("TextLabel")
	palayokOddsLbl.AnchorPoint = Vector2.new(0.5, 1)
	palayokOddsLbl.Position = UDim2.new(0.5, 0, 1, 0)
	palayokOddsLbl.Size = UDim2.fromOffset(410, 48)
	palayokOddsLbl.BackgroundColor3 = PALETTE.DarkPill
	palayokOddsLbl.BorderSizePixel = 0
	palayokOddsLbl.Text = "NORMAL [1 in 6]"
	palayokOddsLbl.TextSize = 24
	styleBoldText(palayokOddsLbl, Enum.Font.FredokaOne)
	palayokOddsLbl.TextColor3 = C.SunYellow
	palayokOddsLbl.Parent = palayokStage
	addCorner(palayokOddsLbl, 14)
	local palayokOddsStroke = addStroke(palayokOddsLbl, 3, C.SunYellow)

	-- Beat 4: Final 3D Reward Card
	local rewardCard = Instance.new("Frame")
	rewardCard.AnchorPoint = Vector2.new(0.5, 0.5)
	rewardCard.Position = UDim2.fromScale(0.5, 0.5)
	rewardCard.Size = UDim2.fromScale(0.68, 0.78)
	rewardCard.BackgroundColor3 = C.Cream
	rewardCard.BorderSizePixel = 0
	rewardCard.Visible = false
	rewardCard.ZIndex = 79
	rewardCard.Parent = overlay
	addCorner(rewardCard, 22)
	addStroke(rewardCard, 4, C.SunYellow)
	addSizeConstraint(rewardCard, Vector2.new(310, 300), Vector2.new(430, 390))

	local rewardRays = Instance.new("Frame")
	rewardRays.AnchorPoint = Vector2.new(0.5, 0.5)
	rewardRays.Position = UDim2.fromScale(0.5, 0.42)
	rewardRays.Size = UDim2.fromOffset(170, 170)
	rewardRays.BackgroundColor3 = C.SunYellow
	rewardRays.BackgroundTransparency = 0.65
	rewardRays.BorderSizePixel = 0
	rewardRays.ZIndex = 79
	rewardRays.Parent = rewardCard
	addCorner(rewardRays, 32)

	local rewardRarityLbl = Instance.new("TextLabel")
	rewardRarityLbl.Position = UDim2.fromOffset(16, 12)
	rewardRarityLbl.Size = UDim2.fromOffset(132, 30)
	rewardRarityLbl.BackgroundColor3 = C.SunYellow
	rewardRarityLbl.BorderSizePixel = 0
	rewardRarityLbl.Text = "LEGENDARY"
	rewardRarityLbl.TextSize = 16
	rewardRarityLbl.ZIndex = 80
	styleBoldText(rewardRarityLbl, Enum.Font.FredokaOne)
	rewardRarityLbl.Parent = rewardCard
	addCorner(rewardRarityLbl, 10)
	addStroke(rewardRarityLbl, 2.4)

	local rewardSizeLbl = Instance.new("TextLabel")
	rewardSizeLbl.AnchorPoint = Vector2.new(1, 0)
	rewardSizeLbl.Position = UDim2.new(1, -16, 0, 12)
	rewardSizeLbl.Size = UDim2.fromOffset(132, 30)
	rewardSizeLbl.BackgroundColor3 = C.FiestaRed
	rewardSizeLbl.BorderSizePixel = 0
	rewardSizeLbl.Text = "MASSIVE"
	rewardSizeLbl.TextSize = 16
	rewardSizeLbl.ZIndex = 80
	styleBoldText(rewardSizeLbl, Enum.Font.FredokaOne)
	rewardSizeLbl.Parent = rewardCard
	addCorner(rewardSizeLbl, 10)
	addStroke(rewardSizeLbl, 2.4)

	local rewardViewport = createViewportPreview(
		rewardCard,
		UDim2.fromOffset(164, 150),
		UDim2.new(0.5, 0, 0, 50),
		Vector2.new(0.5, 0),
		Color3.fromRGB(246, 240, 228),
		C.SunYellow,
		16,
		0
	)
	rewardViewport.container.ZIndex = 80

	local rewardNameLbl = Instance.new("TextLabel")
	rewardNameLbl.BackgroundTransparency = 1
	rewardNameLbl.Position = UDim2.fromOffset(16, 206)
	rewardNameLbl.Size = UDim2.new(1, -32, 0, 34)
	rewardNameLbl.Font = Enum.Font.FredokaOne
	rewardNameLbl.Text = "Celestial Bakunawa"
	rewardNameLbl.TextColor3 = C.DarkOutline
	rewardNameLbl.TextScaled = true
	rewardNameLbl.ZIndex = 80
	rewardNameLbl.Parent = rewardCard

	local rewardRateLbl = Instance.new("TextLabel")
	rewardRateLbl.AnchorPoint = Vector2.new(0.5, 0)
	rewardRateLbl.Position = UDim2.new(0.5, 0, 0, 246)
	rewardRateLbl.Size = UDim2.fromOffset(220, 36)
	rewardRateLbl.BackgroundColor3 = PALETTE.GreenDarkBg
	rewardRateLbl.BorderSizePixel = 0
	rewardRateLbl.Text = "+Php 49/s"
	rewardRateLbl.TextSize = 22
	rewardRateLbl.ZIndex = 80
	styleBoldText(rewardRateLbl, Enum.Font.FredokaOne)
	rewardRateLbl.TextColor3 = PALETTE.GreenText
	rewardRateLbl.Parent = rewardCard
	addCorner(rewardRateLbl, 12)
	addStroke(rewardRateLbl, 2.4, C.LeafGreen)

	local continueBtn = Instance.new("TextButton")
	continueBtn.Name = "HatchContinueButton"
	continueBtn.AnchorPoint = Vector2.new(0.5, 1)
	continueBtn.Position = UDim2.new(0.5, 0, 1, -14)
	continueBtn.Size = UDim2.new(1, -36, 0, 50)
	continueBtn.BackgroundColor3 = C.LeafGreen
	continueBtn.BorderSizePixel = 0
	continueBtn.AutoButtonColor = true
	continueBtn.Text = "CLICK TO CONTINUE"
	continueBtn.TextSize = 22
	continueBtn.ZIndex = 81
	styleBoldText(continueBtn, Enum.Font.FredokaOne)
	continueBtn.Parent = rewardCard
	addCorner(continueBtn, 15)
	addStroke(continueBtn, 3)
	attachButtonBounce(continueBtn)

	local skipBtn = Instance.new("TextButton")
	skipBtn.AnchorPoint = Vector2.new(0.5, 1)
	skipBtn.Position = UDim2.new(0.5, 0, 1, -20)
	skipBtn.Size = UDim2.fromOffset(124, 38)
	skipBtn.BackgroundColor3 = PALETTE.DarkPill
	skipBtn.BorderSizePixel = 0
	skipBtn.Text = "SKIP >>"
	skipBtn.TextSize = 16
	skipBtn.Visible = false
	skipBtn.ZIndex = 82
	styleBoldText(skipBtn, Enum.Font.FredokaOne)
	skipBtn.Parent = overlay
	addCorner(skipBtn, 10)
	addStroke(skipBtn, 2.2, C.SunYellow)
	attachButtonJuice(skipBtn)

	return {
		overlay = overlay,
		flashFrame = flashFrame,
		starburst = starburst,
		speedLines = speedLines,
		diceStage = diceStage,
		diceRow = diceRow,
		diceTotalLbl = diceTotalLbl,
		palayokStage = palayokStage,
		palayokPot = palayokPot,
		palayokOddsLbl = palayokOddsLbl,
		palayokOddsStroke = palayokOddsStroke,
		rewardCard = rewardCard,
		rewardRays = rewardRays,
		rewardViewport = rewardViewport,
		rewardRarityLbl = rewardRarityLbl,
		rewardSizeLbl = rewardSizeLbl,
		rewardNameLbl = rewardNameLbl,
		rewardRateLbl = rewardRateLbl,
		continueBtn = continueBtn,
		skipBtn = skipBtn,
	}
end

type TrainingOverlayWidgets = {
	layer: Frame,
	card: Frame,
	rangeLbl: TextLabel,
	nextLbl: TextLabel,
	progressLbl: TextLabel,
	fill: Frame,
	leaveBtn: TextButton,
	bonusBtn: TextButton,
}

local function buildTrainingOverlay(screenGui: ScreenGui): TrainingOverlayWidgets
	local layer = Instance.new("Frame")
	layer.Name = "TrainingBenchOverlay"
	layer.Size = UDim2.fromScale(1, 1)
	layer.BackgroundTransparency = 1
	layer.Visible = false
	layer.ZIndex = 42
	layer.Parent = screenGui

	-- Top Range Bar: Crosshair icon + bold RANGE readout + NEXT BIOME + inline current / next progress bar
	local card = Instance.new("Frame")
	card.Name = "TrainingTopCard"
	card.AnchorPoint = Vector2.new(0.5, 0)
	card.Position = UDim2.new(0.5, 0, 0, 12)
	card.Size = UDim2.fromOffset(440, 82)
	card.BackgroundColor3 = PALETTE.DarkPill
	card.BorderSizePixel = 0
	card.Parent = layer
	addCorner(card, 16)
	addStroke(card, 3.4, C.SkyBlue)

	createVectorIcon("crosshair", card, UDim2.fromOffset(34, 34), UDim2.fromOffset(12, 8), Vector2.new(0, 0))

	local rangeLbl = Instance.new("TextLabel")
	rangeLbl.Name = "TrainingRangeValue"
	rangeLbl.BackgroundTransparency = 1
	rangeLbl.Position = UDim2.fromOffset(52, 8)
	rangeLbl.Size = UDim2.fromOffset(168, 32)
	rangeLbl.Text = "RANGE 45"
	rangeLbl.TextSize = 23
	rangeLbl.TextXAlignment = Enum.TextXAlignment.Left
	styleBoldText(rangeLbl, Enum.Font.FredokaOne)
	rangeLbl.TextColor3 = C.SkyBlue
	rangeLbl.Parent = card

	local nextLbl = Instance.new("TextLabel")
	nextLbl.Name = "TrainingNextBiome"
	nextLbl.AnchorPoint = Vector2.new(1, 0)
	nextLbl.Position = UDim2.new(1, -12, 0, 11)
	nextLbl.Size = UDim2.fromOffset(196, 26)
	nextLbl.BackgroundColor3 = Color3.fromRGB(36, 44, 64)
	nextLbl.BorderSizePixel = 0
	nextLbl.Text = "NEXT: PALENGKE"
	nextLbl.TextSize = 13
	nextLbl.TextTruncate = Enum.TextTruncate.AtEnd
	styleBoldText(nextLbl, Enum.Font.SourceSansBold)
	nextLbl.TextColor3 = C.SunYellow
	nextLbl.Parent = card
	addCorner(nextLbl, 8)
	addStroke(nextLbl, 1.8, C.SunYellow)
	addPadding(nextLbl, 6, 6, 0, 0)

	local track = Instance.new("Frame")
	track.Name = "RangeProgressTrack"
	track.Position = UDim2.fromOffset(12, 48)
	track.Size = UDim2.new(1, -24, 0, 24)
	track.BackgroundColor3 = Color3.fromRGB(14, 18, 28)
	track.BorderSizePixel = 0
	track.ClipsDescendants = true
	track.Parent = card
	addCorner(track, 11)
	addStroke(track, 2.2, C.DarkOutline)

	local fill = Instance.new("Frame")
	fill.Name = "RangeProgressFill"
	fill.Size = UDim2.fromScale(0, 1)
	fill.BackgroundColor3 = C.SkyBlue
	fill.BorderSizePixel = 0
	fill.Parent = track
	addCorner(fill, 10)

	local progressLbl = Instance.new("TextLabel")
	progressLbl.Name = "RangeProgressReadout"
	progressLbl.BackgroundTransparency = 1
	progressLbl.Size = UDim2.fromScale(1, 1)
	progressLbl.Text = "45 / 50"
	progressLbl.TextSize = 15
	progressLbl.ZIndex = 3
	styleBoldText(progressLbl, Enum.Font.FredokaOne)
	progressLbl.Parent = track

	-- Bold centered red LEAVE button cleanly positioned directly below the Top Range Bar
	local leaveBtn = Instance.new("TextButton")
	leaveBtn.Name = "LeaveTrainingButton"
	leaveBtn.AnchorPoint = Vector2.new(0.5, 0)
	leaveBtn.Position = UDim2.new(0.5, 0, 0, 102)
	leaveBtn.Size = UDim2.fromOffset(138, 38)
	leaveBtn.BackgroundColor3 = C.FiestaRed
	leaveBtn.BorderSizePixel = 0
	leaveBtn.AutoButtonColor = true
	leaveBtn.Text = "LEAVE"
	leaveBtn.TextSize = 20
	styleBoldText(leaveBtn, Enum.Font.FredokaOne)
	leaveBtn.Parent = layer
	addCorner(leaveBtn, 13)
	addStroke(leaveBtn, 3)
	attachButtonBounce(leaveBtn)

	local bonusBtn = Instance.new("TextButton")
	bonusBtn.Name = "TrainingBonusButton"
	bonusBtn.AnchorPoint = Vector2.new(0.5, 0.5)
	bonusBtn.Position = UDim2.fromScale(0.62, 0.42)
	bonusBtn.Size = UDim2.fromOffset(138, 48)
	bonusBtn.BackgroundColor3 = C.SunYellow
	bonusBtn.BorderSizePixel = 0
	bonusBtn.AutoButtonColor = true
	bonusBtn.Text = "x2 BONUS!"
	bonusBtn.TextSize = 21
	bonusBtn.Visible = false
	bonusBtn.ZIndex = 45
	styleBoldText(bonusBtn, Enum.Font.FredokaOne)
	bonusBtn.Parent = layer
	addCorner(bonusBtn, 16)
	addStroke(bonusBtn, 3.2, C.FiestaRed)
	attachButtonBounce(bonusBtn)

	return {
		layer = layer,
		card = card,
		rangeLbl = rangeLbl,
		nextLbl = nextLbl,
		progressLbl = progressLbl,
		fill = fill,
		leaveBtn = leaveBtn,
		bonusBtn = bonusBtn,
	}
end

-- ============================================================================
-- PRESERVED LEGACY MODALS & MINIGAME UI (Games, Stats, Map, Gacha, Reveal)
-- ============================================================================
type MinigameUIWidgets = {
	layer: Frame,
	header: Frame,
	title: TextLabel,
	subtitle: TextLabel,
	meterLabel: TextLabel,
	meterScoreLabel: TextLabel,
	sweetSpot: Frame,
	meterFill: Frame,
	meterNeedle: Frame,
	actionBtn: TextButton,
	exitBtn: TextButton,
	shiftLockHint: TextLabel,
}

local function buildMinigameUI(screenGui: ScreenGui): MinigameUIWidgets
	local minigameLayer = Instance.new("Frame")
	minigameLayer.Name = "ActiveMinigameOverlay"
	minigameLayer.Size = UDim2.fromScale(1, 1)
	minigameLayer.BackgroundTransparency = 1
	minigameLayer.Visible = false
	minigameLayer.Parent = screenGui

	local mgHeader = Instance.new("Frame")
	mgHeader.AnchorPoint = Vector2.new(0.5, 0)
	mgHeader.Position = UDim2.new(0.5, 0, 0, 10)
	mgHeader.Size = UDim2.fromOffset(310, 50)
	mgHeader.BackgroundColor3 = C.FiestaRed
	mgHeader.BorderSizePixel = 0
	mgHeader.Parent = minigameLayer
	addCorner(mgHeader, 14)
	addStroke(mgHeader, 2.8)

	local mgTitle = Instance.new("TextLabel")
	mgTitle.BackgroundTransparency = 1
	mgTitle.Position = UDim2.fromOffset(8, 2)
	mgTitle.Size = UDim2.new(1, -16, 0, 26)
	mgTitle.Text = "PALO SEBO"
	mgTitle.TextSize = 22
	styleBoldText(mgTitle, Enum.Font.FredokaOne)
	mgTitle.Parent = mgHeader

	local mgSubtitle = Instance.new("TextLabel")
	mgSubtitle.BackgroundTransparency = 1
	mgSubtitle.Position = UDim2.fromOffset(8, 28)
	mgSubtitle.Size = UDim2.new(1, -16, 0, 18)
	mgSubtitle.Font = Enum.Font.Cartoon
	mgSubtitle.Text = "Tap SPACE or CLIMB to beat the grease!"
	mgSubtitle.TextColor3 = C.Cream
	mgSubtitle.TextStrokeColor3 = C.DarkOutline
	mgSubtitle.TextStrokeTransparency = 0.2
	mgSubtitle.TextSize = 14
	mgSubtitle.Parent = mgHeader

	local mgBottom = Instance.new("Frame")
	mgBottom.AnchorPoint = Vector2.new(0.5, 1)
	mgBottom.Position = UDim2.new(0.5, 0, 1, -14)
	mgBottom.Size = UDim2.fromOffset(330, 114)
	mgBottom.BackgroundTransparency = 1
	mgBottom.Parent = minigameLayer

	local meterCard = Instance.new("Frame")
	meterCard.Size = UDim2.new(1, 0, 0, 54)
	meterCard.BackgroundColor3 = C.Cream
	meterCard.BorderSizePixel = 0
	meterCard.Parent = mgBottom
	addCorner(meterCard, 14)
	addStroke(meterCard, 2.8)

	local meterLabel = Instance.new("TextLabel")
	meterLabel.BackgroundTransparency = 1
	meterLabel.Position = UDim2.fromOffset(12, 4)
	meterLabel.Size = UDim2.new(0.6, -12, 0, 20)
	meterLabel.Font = Enum.Font.FredokaOne
	meterLabel.Text = "HEIGHT"
	meterLabel.TextColor3 = C.DarkOutline
	meterLabel.TextSize = 16
	meterLabel.TextXAlignment = Enum.TextXAlignment.Left
	meterLabel.Parent = meterCard

	local meterScoreLabel = Instance.new("TextLabel")
	meterScoreLabel.BackgroundTransparency = 1
	meterScoreLabel.Position = UDim2.new(0.6, 0, 0, 4)
	meterScoreLabel.Size = UDim2.new(0.4, -12, 0, 20)
	meterScoreLabel.Font = Enum.Font.SourceSansBold
	meterScoreLabel.Text = "Streak: 0"
	meterScoreLabel.TextColor3 = C.FiestaRed
	meterScoreLabel.TextSize = 16
	meterScoreLabel.TextXAlignment = Enum.TextXAlignment.Right
	meterScoreLabel.Parent = meterCard

	local meterTrack = Instance.new("Frame")
	meterTrack.Name = "MeterTrack"
	meterTrack.Position = UDim2.fromOffset(12, 27)
	meterTrack.Size = UDim2.new(1, -24, 0, 18)
	meterTrack.BackgroundColor3 = C.DarkOutline
	meterTrack.BorderSizePixel = 0
	meterTrack.ClipsDescendants = false
	meterTrack.ZIndex = 2
	meterTrack.Parent = meterCard
	addCorner(meterTrack, 9)

	local sweetSpot = Instance.new("Frame")
	sweetSpot.Name = "MeterTarget"
	sweetSpot.Position = UDim2.fromScale(0.4, 0)
	sweetSpot.Size = UDim2.fromScale(0.2, 1)
	sweetSpot.BackgroundColor3 = C.SunYellow
	sweetSpot.BorderSizePixel = 0
	sweetSpot.Visible = false
	sweetSpot.ZIndex = 3
	sweetSpot.Parent = meterTrack
	addCorner(sweetSpot, 6)

	local meterFill = Instance.new("Frame")
	meterFill.Name = "MeterFill"
	meterFill.Size = UDim2.fromScale(0.5, 1)
	meterFill.BackgroundColor3 = C.LeafGreen
	meterFill.BorderSizePixel = 0
	meterFill.ZIndex = 3
	meterFill.Parent = meterTrack
	addCorner(meterFill, 9)

	local meterNeedle = Instance.new("Frame")
	meterNeedle.Name = "MeterCursor"
	meterNeedle.AnchorPoint = Vector2.new(0.5, 0.5)
	meterNeedle.Position = UDim2.new(0.5, 0, 0.5, 0)
	meterNeedle.Size = UDim2.fromOffset(10, 26)
	meterNeedle.BackgroundColor3 = C.White
	meterNeedle.BorderSizePixel = 0
	meterNeedle.Visible = false
	meterNeedle.ZIndex = 6
	meterNeedle.Parent = meterTrack
	addCorner(meterNeedle, 4)
	addStroke(meterNeedle, 2.4)

	local actionBtn = Instance.new("TextButton")
	actionBtn.Name = "MinigameActionButton"
	actionBtn.AnchorPoint = Vector2.new(0.5, 1)
	actionBtn.Position = UDim2.new(0.5, 0, 1, 0)
	actionBtn.Size = UDim2.fromOffset(250, 50)
	actionBtn.BackgroundColor3 = C.LeafGreen
	actionBtn.BorderSizePixel = 0
	actionBtn.AutoButtonColor = true
	actionBtn.Text = "CLIMB! [SPACE]"
	actionBtn.TextSize = 22
	styleBoldText(actionBtn, Enum.Font.FredokaOne)
	actionBtn.Parent = mgBottom
	addCorner(actionBtn, 14)
	addStroke(actionBtn, 3)
	attachButtonBounce(actionBtn)

	local exitBtn = Instance.new("TextButton")
	exitBtn.Name = "ExitMinigameButton"
	exitBtn.AnchorPoint = Vector2.new(1, 1)
	exitBtn.Position = UDim2.new(1, -14, 1, -14)
	exitBtn.Size = UDim2.fromOffset(108, 46)
	exitBtn.BackgroundColor3 = C.FiestaRed
	exitBtn.BorderSizePixel = 0
	exitBtn.AutoButtonColor = true
	exitBtn.Text = "EXIT"
	exitBtn.TextSize = 21
	styleBoldText(exitBtn, Enum.Font.FredokaOne)
	exitBtn.Parent = minigameLayer
	addCorner(exitBtn, 14)
	addStroke(exitBtn, 2.8)
	attachButtonBounce(exitBtn)

	local shiftLockHint = Instance.new("TextLabel")
	shiftLockHint.Name = "ShiftLockHintBadge"
	shiftLockHint.AnchorPoint = Vector2.new(0, 1)
	shiftLockHint.Position = UDim2.new(0, 14, 1, -74)
	shiftLockHint.Size = UDim2.fromOffset(152, 30)
	shiftLockHint.BackgroundColor3 = C.DarkOutline
	shiftLockHint.BackgroundTransparency = 0.12
	shiftLockHint.BorderSizePixel = 0
	shiftLockHint.Font = Enum.Font.SourceSansBold
	shiftLockHint.Text = "SHIFT = LOCK AIM"
	shiftLockHint.TextColor3 = C.SunYellow
	shiftLockHint.TextStrokeColor3 = C.DarkOutline
	shiftLockHint.TextStrokeTransparency = 0.25
	shiftLockHint.TextSize = 14
	shiftLockHint.Visible = false
	shiftLockHint.Parent = minigameLayer
	addCorner(shiftLockHint, 9)
	addStroke(shiftLockHint, 2.2, C.SunYellow)

	return {
		layer = minigameLayer,
		header = mgHeader,
		title = mgTitle,
		subtitle = mgSubtitle,
		meterLabel = meterLabel,
		meterScoreLabel = meterScoreLabel,
		sweetSpot = sweetSpot,
		meterFill = meterFill,
		meterNeedle = meterNeedle,
		actionBtn = actionBtn,
		exitBtn = exitBtn,
		shiftLockHint = shiftLockHint,
	}
end

type RevealUIWidgets = {
	overlay: Frame,
	flashFrame: Frame,
	starburst: Frame,
	rarityBanner: Frame,
	rarityBannerStroke: UIStroke,
	rarityBannerLbl: TextLabel,
	raritySubLbl: TextLabel,
	pot: TextLabel,
	rollLbl: TextLabel,
	card: Frame,
	cardStroke: UIStroke,
	cardShimmer: UIGradient?,
	rays: Frame,
	rayBars: { Frame },
	previewViewport: ViewportPreview,
	rarityBadge: TextLabel,
	variantBadge: TextLabel,
	trophyName: TextLabel,
	variantLbl: TextLabel,
	rateLbl: TextLabel,
	equipBtn: TextButton,
	continueBtn: TextButton,
	skipBtn: TextButton,
}

local function buildRevealUI(screenGui: ScreenGui): RevealUIWidgets
	local revealOverlay = Instance.new("Frame")
	revealOverlay.Name = "GachaRevealOverlay"
	revealOverlay.Size = UDim2.fromScale(1, 1)
	revealOverlay.BackgroundColor3 = Color3.fromRGB(16, 12, 20)
	revealOverlay.BackgroundTransparency = 1
	revealOverlay.Visible = false
	revealOverlay.ZIndex = 70
	revealOverlay.Parent = screenGui

	local flashFrame = Instance.new("Frame")
	flashFrame.Name = "ShatterFlash"
	flashFrame.Size = UDim2.fromScale(1, 1)
	flashFrame.BackgroundColor3 = C.White
	flashFrame.BackgroundTransparency = 1
	flashFrame.BorderSizePixel = 0
	flashFrame.ZIndex = 80
	flashFrame.Parent = revealOverlay

	local starburst = Instance.new("Frame")
	starburst.Name = "ShatterStarburst"
	starburst.AnchorPoint = Vector2.new(0.5, 0.5)
	starburst.Position = UDim2.fromScale(0.5, 0.5)
	starburst.Size = UDim2.fromOffset(360, 360)
	starburst.BackgroundColor3 = C.SunYellow
	starburst.BackgroundTransparency = 0.2
	starburst.BorderSizePixel = 0
	starburst.Rotation = 15
	starburst.Visible = false
	starburst.ZIndex = 72
	starburst.Parent = revealOverlay
	addCorner(starburst, 48)
	addStroke(starburst, 6, C.White)

	for i = 1, 6 do
		local burstRay = Instance.new("Frame")
		burstRay.Name = "BurstRay_" .. tostring(i)
		burstRay.AnchorPoint = Vector2.new(0.5, 0.5)
		burstRay.Position = UDim2.fromScale(0.5, 0.5)
		burstRay.Size = UDim2.fromOffset(580, if i % 2 == 0 then 22 else 12)
		burstRay.Rotation = (i - 1) * 30
		burstRay.BackgroundColor3 = if i % 2 == 0 then C.White else C.SunYellow
		burstRay.BackgroundTransparency = 0.35
		burstRay.BorderSizePixel = 0
		burstRay.ZIndex = 72
		burstRay.Parent = starburst
		addCorner(burstRay, 8)
	end

	-- Dramatic Top-Center Escalating Rarity Flash Banner (Common -> Celestial)
	local rarityBanner = Instance.new("Frame")
	rarityBanner.Name = "RarityEscalationBanner"
	rarityBanner.AnchorPoint = Vector2.new(0.5, 0)
	rarityBanner.Position = UDim2.new(0.5, 0, 0, 22)
	rarityBanner.Size = UDim2.fromOffset(420, 86)
	rarityBanner.BackgroundColor3 = PALETTE.DarkPill
	rarityBanner.BorderSizePixel = 0
	rarityBanner.Visible = false
	rarityBanner.ZIndex = 75
	rarityBanner.Parent = revealOverlay
	addCorner(rarityBanner, 20)
	local rarityBannerStroke = addStroke(rarityBanner, 4.2, C.SunYellow)

	local rarityBannerLbl = Instance.new("TextLabel")
	rarityBannerLbl.Name = "RarityFlashTitle"
	rarityBannerLbl.BackgroundTransparency = 1
	rarityBannerLbl.Position = UDim2.fromOffset(14, 6)
	rarityBannerLbl.Size = UDim2.new(1, -28, 0, 46)
	rarityBannerLbl.Text = "COMMON!"
	rarityBannerLbl.TextSize = 36
	rarityBannerLbl.ZIndex = 76
	styleBoldText(rarityBannerLbl, Enum.Font.FredokaOne)
	rarityBannerLbl.Parent = rarityBanner

	local raritySubLbl = Instance.new("TextLabel")
	raritySubLbl.Name = "RarityFlashSub"
	raritySubLbl.BackgroundTransparency = 1
	raritySubLbl.AnchorPoint = Vector2.new(0.5, 1)
	raritySubLbl.Position = UDim2.new(0.5, 0, 1, -8)
	raritySubLbl.Size = UDim2.new(1, -28, 0, 22)
	raritySubLbl.Text = "PALAYOK CRACKING..."
	raritySubLbl.TextSize = 15
	raritySubLbl.ZIndex = 76
	styleBoldText(raritySubLbl, Enum.Font.SourceSansBold)
	raritySubLbl.TextColor3 = C.SunYellow
	raritySubLbl.Parent = rarityBanner

	local revealPot = Instance.new("TextLabel")
	revealPot.AnchorPoint = Vector2.new(0.5, 0.5)
	revealPot.Position = UDim2.fromScale(0.5, 0.46)
	revealPot.Size = UDim2.fromOffset(140, 140)
	revealPot.BackgroundColor3 = Color3.fromRGB(214, 108, 52)
	revealPot.BorderSizePixel = 0
	revealPot.Text = "SMASH!"
	revealPot.TextSize = 26
	revealPot.Visible = false
	revealPot.ZIndex = 72
	styleBoldText(revealPot, Enum.Font.FredokaOne)
	revealPot.Parent = revealOverlay
	addCorner(revealPot, 70)
	addStroke(revealPot, 4, C.SunYellow)

	local revealRollLbl = Instance.new("TextLabel")
	revealRollLbl.AnchorPoint = Vector2.new(0.5, 0.5)
	revealRollLbl.Position = UDim2.fromScale(0.5, 0.46)
	revealRollLbl.Size = UDim2.fromOffset(420, 64)
	revealRollLbl.BackgroundColor3 = C.DarkOutline
	revealRollLbl.BorderSizePixel = 0
	revealRollLbl.Text = "ROLLING LUCK..."
	revealRollLbl.TextSize = 30
	revealRollLbl.Visible = false
	revealRollLbl.ZIndex = 73
	styleBoldText(revealRollLbl, Enum.Font.FredokaOne)
	revealRollLbl.Parent = revealOverlay
	addCorner(revealRollLbl, 18)
	addStroke(revealRollLbl, 3.5, C.SunYellow)

	local revealCard = Instance.new("Frame")
	revealCard.Name = "GachaRevealCard"
	revealCard.AnchorPoint = Vector2.new(0.5, 0.5)
	revealCard.Position = UDim2.fromScale(0.5, 0.52)
	revealCard.Size = UDim2.fromScale(0.76, 0.80)
	revealCard.BackgroundColor3 = C.Cream
	revealCard.BorderSizePixel = 0
	revealCard.ClipsDescendants = false
	revealCard.Visible = false
	revealCard.ZIndex = 74
	revealCard.Parent = revealOverlay
	addCorner(revealCard, 24)
	local cardStroke = addStroke(revealCard, 4.5, C.SunYellow)
	addSizeConstraint(revealCard, Vector2.new(330, 340), Vector2.new(470, 440))

	local revealRays = Instance.new("Frame")
	revealRays.Name = "RotatingRarityRays"
	revealRays.AnchorPoint = Vector2.new(0.5, 0.5)
	revealRays.Position = UDim2.new(0.5, 0, 0, 148)
	revealRays.Size = UDim2.fromOffset(210, 210)
	revealRays.BackgroundColor3 = C.SunYellow
	revealRays.BackgroundTransparency = 0.72
	revealRays.BorderSizePixel = 0
	revealRays.ZIndex = 74
	revealRays.Parent = revealCard
	addCorner(revealRays, 42)

	local rayBars: { Frame } = {}
	for i = 1, 6 do
		local ray = Instance.new("Frame")
		ray.Name = "RarityRay_" .. tostring(i)
		ray.AnchorPoint = Vector2.new(0.5, 0.5)
		ray.Position = UDim2.fromScale(0.5, 0.5)
		ray.Size = UDim2.fromOffset(250, 14)
		ray.Rotation = (i - 1) * 30
		ray.BackgroundColor3 = C.SunYellow
		ray.BackgroundTransparency = 0.62
		ray.BorderSizePixel = 0
		ray.ZIndex = 74
		ray.Parent = revealRays
		addCorner(ray, 7)
		table.insert(rayBars, ray)
	end

	local badgeRow = Instance.new("Frame")
	badgeRow.Name = "RarityVariantRow"
	badgeRow.AnchorPoint = Vector2.new(0.5, 0)
	badgeRow.Position = UDim2.new(0.5, 0, 0, 14)
	badgeRow.Size = UDim2.new(1, -28, 0, 34)
	badgeRow.BackgroundTransparency = 1
	badgeRow.ZIndex = 76
	badgeRow.Parent = revealCard

	local badgeLayout = Instance.new("UIListLayout")
	badgeLayout.FillDirection = Enum.FillDirection.Horizontal
	badgeLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	badgeLayout.VerticalAlignment = Enum.VerticalAlignment.Center
	badgeLayout.Padding = UDim.new(0, 8)
	badgeLayout.SortOrder = Enum.SortOrder.LayoutOrder
	badgeLayout.Parent = badgeRow

	local revealRarityBadge = Instance.new("TextLabel")
	revealRarityBadge.Name = "RarityBadge"
	revealRarityBadge.Size = UDim2.fromOffset(150, 32)
	revealRarityBadge.BackgroundColor3 = C.SunYellow
	revealRarityBadge.BorderSizePixel = 0
	revealRarityBadge.Text = "LEGENDARY"
	revealRarityBadge.TextSize = 18
	revealRarityBadge.LayoutOrder = 1
	revealRarityBadge.ZIndex = 76
	styleBoldText(revealRarityBadge, Enum.Font.FredokaOne)
	revealRarityBadge.Parent = badgeRow
	addCorner(revealRarityBadge, 11)
	addStroke(revealRarityBadge, 2.5)

	local revealVariantBadge = Instance.new("TextLabel")
	revealVariantBadge.Name = "VariantBadge"
	revealVariantBadge.Size = UDim2.fromOffset(142, 32)
	revealVariantBadge.BackgroundColor3 = PALETTE.OrangeBadge
	revealVariantBadge.BorderSizePixel = 0
	revealVariantBadge.Text = "GOLDEN 1.5x"
	revealVariantBadge.TextSize = 16
	revealVariantBadge.LayoutOrder = 2
	revealVariantBadge.ZIndex = 76
	styleBoldText(revealVariantBadge, Enum.Font.FredokaOne)
	revealVariantBadge.Parent = badgeRow
	addCorner(revealVariantBadge, 11)
	addStroke(revealVariantBadge, 2.5)

	local previewViewport = createViewportPreview(
		revealCard,
		UDim2.fromOffset(176, 176),
		UDim2.new(0.5, 0, 0, 146),
		Vector2.new(0.5, 0.5),
		Color3.fromRGB(246, 240, 226),
		C.SunYellow,
		22,
		0
	)
	previewViewport.container.ZIndex = 75
	previewViewport.viewport.ZIndex = 76

	local revealTrophyName = Instance.new("TextLabel")
	revealTrophyName.Name = "FolkloreNameLabel"
	revealTrophyName.BackgroundTransparency = 1
	revealTrophyName.Position = UDim2.new(0, 16, 0, 242)
	revealTrophyName.Size = UDim2.new(1, -32, 0, 38)
	revealTrophyName.Font = Enum.Font.FredokaOne
	revealTrophyName.Text = "Celestial Bakunawa"
	revealTrophyName.TextColor3 = C.DarkOutline
	revealTrophyName.TextScaled = true
	revealTrophyName.ZIndex = 76
	revealTrophyName.Parent = revealCard

	local revealRateLbl = Instance.new("TextLabel")
	revealRateLbl.Name = "IncomeRatePill"
	revealRateLbl.AnchorPoint = Vector2.new(0.5, 0)
	revealRateLbl.Position = UDim2.new(0.5, 0, 0, 284)
	revealRateLbl.Size = UDim2.fromOffset(186, 32)
	revealRateLbl.BackgroundColor3 = PALETTE.GreenDarkBg
	revealRateLbl.BorderSizePixel = 0
	revealRateLbl.Text = "+Php 140/s"
	revealRateLbl.TextSize = 20
	revealRateLbl.ZIndex = 76
	styleBoldText(revealRateLbl, Enum.Font.FredokaOne)
	revealRateLbl.TextColor3 = PALETTE.GreenText
	revealRateLbl.Parent = revealCard
	addCorner(revealRateLbl, 11)
	addStroke(revealRateLbl, 2.4, C.LeafGreen)

	local revealVariantLbl = Instance.new("TextLabel")
	revealVariantLbl.Name = "VariantSubLabel"
	revealVariantLbl.BackgroundTransparency = 1
	revealVariantLbl.Position = UDim2.new(0, 16, 0, 320)
	revealVariantLbl.Size = UDim2.new(1, -32, 0, 22)
	revealVariantLbl.Font = Enum.Font.SourceSansBold
	revealVariantLbl.Text = "GOLDEN VARIANT (1.5x)"
	revealVariantLbl.TextColor3 = C.FiestaRed
	revealVariantLbl.TextSize = 15
	revealVariantLbl.ZIndex = 76
	revealVariantLbl.Parent = revealCard

	local revealEquipBtn = Instance.new("TextButton")
	revealEquipBtn.AnchorPoint = Vector2.new(0, 1)
	revealEquipBtn.Position = UDim2.new(0, 16, 1, -14)
	revealEquipBtn.Size = UDim2.new(0.42, 0, 0, 48)
	revealEquipBtn.BackgroundColor3 = C.SkyBlue
	revealEquipBtn.BorderSizePixel = 0
	revealEquipBtn.AutoButtonColor = true
	revealEquipBtn.Text = "EQUIP / CARRY"
	revealEquipBtn.TextSize = 16
	revealEquipBtn.ZIndex = 77
	styleBoldText(revealEquipBtn, Enum.Font.FredokaOne)
	revealEquipBtn.Parent = revealCard
	addCorner(revealEquipBtn, 14)
	addStroke(revealEquipBtn, 2.8)
	attachButtonBounce(revealEquipBtn)

	local revealContinueBtn = Instance.new("TextButton")
	revealContinueBtn.AnchorPoint = Vector2.new(1, 1)
	revealContinueBtn.Position = UDim2.new(1, -16, 1, -14)
	revealContinueBtn.Size = UDim2.new(0.50, 0, 0, 48)
	revealContinueBtn.BackgroundColor3 = C.LeafGreen
	revealContinueBtn.BorderSizePixel = 0
	revealContinueBtn.AutoButtonColor = true
	revealContinueBtn.Text = "CLICK TO CONTINUE"
	revealContinueBtn.TextSize = 16
	revealContinueBtn.ZIndex = 77
	styleBoldText(revealContinueBtn, Enum.Font.FredokaOne)
	revealContinueBtn.Parent = revealCard
	addCorner(revealContinueBtn, 14)
	addStroke(revealContinueBtn, 2.8)
	attachButtonBounce(revealContinueBtn)

	local revealSkipBtn = Instance.new("TextButton")
	revealSkipBtn.AnchorPoint = Vector2.new(0.5, 1)
	revealSkipBtn.Position = UDim2.new(0.5, 0, 1, -20)
	revealSkipBtn.Size = UDim2.fromOffset(120, 36)
	revealSkipBtn.BackgroundColor3 = C.DarkOutline
	revealSkipBtn.BorderSizePixel = 0
	revealSkipBtn.Text = "SKIP >>"
	revealSkipBtn.TextSize = 16
	revealSkipBtn.Visible = false
	revealSkipBtn.ZIndex = 77
	styleBoldText(revealSkipBtn, Enum.Font.FredokaOne)
	revealSkipBtn.Parent = revealOverlay
	addCorner(revealSkipBtn, 10)
	addStroke(revealSkipBtn, 2, C.SunYellow)
	attachButtonJuice(revealSkipBtn)

	return {
		overlay = revealOverlay,
		flashFrame = flashFrame,
		starburst = starburst,
		rarityBanner = rarityBanner,
		rarityBannerStroke = rarityBannerStroke,
		rarityBannerLbl = rarityBannerLbl,
		raritySubLbl = raritySubLbl,
		pot = revealPot,
		rollLbl = revealRollLbl,
		card = revealCard,
		cardStroke = cardStroke,
		cardShimmer = nil,
		rays = revealRays,
		rayBars = rayBars,
		previewViewport = previewViewport,
		rarityBadge = revealRarityBadge,
		variantBadge = revealVariantBadge,
		trophyName = revealTrophyName,
		variantLbl = revealVariantLbl,
		rateLbl = revealRateLbl,
		equipBtn = revealEquipBtn,
		continueBtn = revealContinueBtn,
		skipBtn = revealSkipBtn,
	}
end

type GameLadderWidgets = {
	card: Frame,
	cardStroke: UIStroke,
	starBadge: TextLabel,
	statusLbl: TextLabel,
	playBtn: TextButton,
	teleportBtn: TextButton,
	unlockBtn: TextButton,
	preview: ViewportPreview,
}

type GamesModalWidgets = {
	modal: Frame,
	modalScale: UIScale,
	closeBtn: TextButton,
	cards: { [string]: GameLadderWidgets },
	previews: { ViewportPreview },
}

local function buildGamesModal(
	screenGui: ScreenGui,
	onPlayGame: (MinigameId) -> (),
	onCloseRequest: () -> ()
): GamesModalWidgets
	local modal = Instance.new("Frame")
	modal.Name = "GameSelectorModal"
	modal.AnchorPoint = Vector2.new(0.5, 0.5)
	modal.Position = UDim2.fromScale(0.5, 0.5)
	modal.Size = UDim2.fromScale(0.82, 0.84)
	modal.BackgroundColor3 = C.Cream
	modal.BorderSizePixel = 0
	modal.Visible = false
	modal.ZIndex = 50
	modal.Parent = screenGui
	addCorner(modal, 20)
	addStroke(modal, 3.2)
	addSizeConstraint(modal, Vector2.new(320, 250), Vector2.new(560, 490))
	local modalScale = ensureUIScale(modal)

	local banner = Instance.new("Frame")
	banner.Size = UDim2.new(1, 0, 0, 54)
	banner.BackgroundColor3 = PALETTE.OrangeBadge
	banner.BorderSizePixel = 0
	banner.Parent = modal
	addCorner(banner, 18)
	addStroke(banner, 3)

	local title = Instance.new("TextLabel")
	title.BackgroundTransparency = 1
	title.Position = UDim2.fromOffset(18, 0)
	title.Size = UDim2.new(1, -76, 1, 0)
	title.Text = "FIESTA GAMES LADDER"
	title.TextSize = 25
	title.TextXAlignment = Enum.TextXAlignment.Left
	styleBoldText(title, Enum.Font.FredokaOne)
	title.Parent = banner

	local closeBtn = Instance.new("TextButton")
	closeBtn.AnchorPoint = Vector2.new(1, 0.5)
	closeBtn.Position = UDim2.new(1, -10, 0.5, 0)
	closeBtn.Size = UDim2.fromOffset(38, 38)
	closeBtn.BackgroundColor3 = C.FiestaRed
	closeBtn.BorderSizePixel = 0
	closeBtn.Text = "X"
	closeBtn.TextSize = 21
	styleBoldText(closeBtn, Enum.Font.FredokaOne)
	closeBtn.Parent = banner
	addCorner(closeBtn, 12)
	addStroke(closeBtn, 2.5)
	attachButtonBounce(closeBtn)

	local list = Instance.new("ScrollingFrame")
	list.BackgroundTransparency = 1
	list.Position = UDim2.fromOffset(12, 62)
	list.Size = UDim2.new(1, -24, 1, -72)
	list.CanvasSize = UDim2.fromOffset(0, 0)
	list.AutomaticCanvasSize = Enum.AutomaticSize.Y
	list.ScrollingDirection = Enum.ScrollingDirection.Y
	list.ScrollBarThickness = 8
	list.BorderSizePixel = 0
	list.Parent = modal
	addPadding(list, 0, 10, 0, 8)

	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, 10)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = list

	local cards: { [string]: GameLadderWidgets } = {}
	local previews: { ViewportPreview } = {}

	for stepIdx, progId in ipairs(GameConfig.GameProgressionOrder) do
		local progDef = GameConfig.GameProgression[progId]
		local accent = progDef.accentColor

		local card = Instance.new("Frame")
		card.Name = "GameStep_" .. progId
		card.Size = UDim2.new(1, -4, 0, 92)
		card.BackgroundColor3 = C.White
		card.BorderSizePixel = 0
		card.LayoutOrder = stepIdx
		card.Parent = list
		addCorner(card, 14)
		local cardStroke = addStroke(card, 2.8, accent)

		local preview = createViewportPreview(
			card,
			UDim2.fromOffset(72, 72),
			UDim2.new(0, 10, 0.5, 0),
			Vector2.new(0, 0.5),
			accent:Lerp(Color3.fromRGB(246, 242, 234), 0.72),
			accent,
			12,
			(stepIdx - 1) * 0.7
		)
		local iconModel = GameConfig.buildGameIconModel(progId, 1)
		mountPreviewModel(preview, iconModel, true, 0)
		table.insert(previews, preview)

		local nameLbl = Instance.new("TextLabel")
		nameLbl.BackgroundTransparency = 1
		nameLbl.Position = UDim2.fromOffset(92, 8)
		nameLbl.Size = UDim2.new(1, -242, 0, 26)
		nameLbl.Font = Enum.Font.FredokaOne
		nameLbl.Text = string.format("%d. %s", stepIdx, progDef.title)
		nameLbl.TextColor3 = C.DarkOutline
		nameLbl.TextSize = 19
		nameLbl.TextTruncate = Enum.TextTruncate.AtEnd
		nameLbl.TextXAlignment = Enum.TextXAlignment.Left
		nameLbl.Parent = card

		local starBadge = Instance.new("TextLabel")
		starBadge.Position = UDim2.fromOffset(92, 36)
		starBadge.Size = UDim2.fromOffset(124, 20)
		starBadge.BackgroundColor3 = accent
		starBadge.BorderSizePixel = 0
		starBadge.Text = "★1 " .. progDef.statName
		starBadge.TextSize = 12
		styleBoldText(starBadge, Enum.Font.SourceSansBold)
		starBadge.Parent = card
		addCorner(starBadge, 7)
		addStroke(starBadge, 1.5)

		local statusLbl = Instance.new("TextLabel")
		statusLbl.BackgroundTransparency = 1
		statusLbl.Position = UDim2.fromOffset(92, 60)
		statusLbl.Size = UDim2.new(1, -242, 0, 24)
		statusLbl.Font = Enum.Font.Cartoon
		statusLbl.Text = progDef.subtitle
		statusLbl.TextColor3 = Color3.fromRGB(92, 82, 74)
		statusLbl.TextSize = 13
		statusLbl.TextTruncate = Enum.TextTruncate.AtEnd
		statusLbl.TextXAlignment = Enum.TextXAlignment.Left
		statusLbl.Parent = card

		local playBtn = Instance.new("TextButton")
		playBtn.AnchorPoint = Vector2.new(1, 0)
		playBtn.Position = UDim2.new(1, -10, 0, 10)
		playBtn.Size = UDim2.fromOffset(130, 34)
		playBtn.BackgroundColor3 = C.LeafGreen
		playBtn.BorderSizePixel = 0
		playBtn.Text = "PLAY"
		playBtn.TextSize = 15
		styleBoldText(playBtn, Enum.Font.FredokaOne)
		playBtn.Parent = card
		addCorner(playBtn, 10)
		addStroke(playBtn, 2.2)
		attachButtonBounce(playBtn)

		local teleportBtn = Instance.new("TextButton")
		teleportBtn.AnchorPoint = Vector2.new(1, 1)
		teleportBtn.Position = UDim2.new(1, -10, 1, -10)
		teleportBtn.Size = UDim2.fromOffset(130, 30)
		teleportBtn.BackgroundColor3 = C.SkyBlue
		teleportBtn.BorderSizePixel = 0
		teleportBtn.Text = "TELEPORT"
		teleportBtn.TextSize = 14
		styleBoldText(teleportBtn, Enum.Font.FredokaOne)
		teleportBtn.Parent = card
		addCorner(teleportBtn, 9)
		addStroke(teleportBtn, 2)
		attachButtonBounce(teleportBtn)

		local unlockBtn = Instance.new("TextButton")
		unlockBtn.AnchorPoint = Vector2.new(1, 0.5)
		unlockBtn.Position = UDim2.new(1, -10, 0.5, 0)
		unlockBtn.Size = UDim2.fromOffset(138, 54)
		unlockBtn.BackgroundColor3 = C.SunYellow
		unlockBtn.BorderSizePixel = 0
		unlockBtn.Text = "UNLOCK (" .. formatPhp(progDef.unlockCost) .. ")"
		unlockBtn.TextSize = 13
		unlockBtn.TextWrapped = true
		unlockBtn.Visible = false
		styleBoldText(unlockBtn, Enum.Font.FredokaOne)
		unlockBtn.Parent = card
		addCorner(unlockBtn, 12)
		addStroke(unlockBtn, 2.4)
		addPadding(unlockBtn, 6, 6, 4, 4)
		attachButtonBounce(unlockBtn)

		playBtn.MouseButton1Click:Connect(function()
			if not playBtn.Active then
				return
			end
			onCloseRequest()
			if progId == "OpenRange" then
				if globalHandlers.mapTeleport then
					globalHandlers.mapTeleport("OpenRange")
				end
			else
				onPlayGame(progId :: MinigameId)
			end
		end)

		teleportBtn.MouseButton1Click:Connect(function()
			if not teleportBtn.Active then
				return
			end
			onCloseRequest()
			if globalHandlers.mapTeleport then
				globalHandlers.mapTeleport(progId)
			end
		end)

		unlockBtn.MouseButton1Click:Connect(function()
			if not unlockBtn.Active then
				return
			end
			if globalHandlers.unlockGame then
				globalHandlers.unlockGame(progId)
			end
		end)

		cards[progId] = {
			card = card,
			cardStroke = cardStroke,
			starBadge = starBadge,
			statusLbl = statusLbl,
			playBtn = playBtn,
			teleportBtn = teleportBtn,
			unlockBtn = unlockBtn,
			preview = preview,
		}
	end

	return {
		modal = modal,
		modalScale = modalScale,
		closeBtn = closeBtn,
		cards = cards,
		previews = previews,
	}
end

type StatRowWidgets = {
	tierBadge: TextLabel,
	multBadge: TextLabel,
	reachBadge: TextLabel,
	statValueLbl: TextLabel,
	nextLbl: TextLabel,
	barFill: Frame,
	preview: ViewportPreview,
}

type StatsModalWidgets = {
	modal: Frame,
	closeBtn: TextButton,
	rows: { [string]: StatRowWidgets },
	previews: { ViewportPreview },
}

local function buildStatsModal(screenGui: ScreenGui): StatsModalWidgets
	local modal = Instance.new("Frame")
	modal.Name = "GameStatsModal"
	modal.AnchorPoint = Vector2.new(0.5, 0.5)
	modal.Position = UDim2.fromScale(0.5, 0.5)
	modal.Size = UDim2.fromScale(0.82, 0.82)
	modal.BackgroundColor3 = C.Cream
	modal.BorderSizePixel = 0
	modal.Visible = false
	modal.ZIndex = 50
	modal.Parent = screenGui
	addCorner(modal, 20)
	addStroke(modal, 3.2)
	addSizeConstraint(modal, Vector2.new(320, 250), Vector2.new(560, 480))

	local banner = Instance.new("Frame")
	banner.Size = UDim2.new(1, 0, 0, 54)
	banner.BackgroundColor3 = PALETTE.OrangeBadge
	banner.BorderSizePixel = 0
	banner.Parent = modal
	addCorner(banner, 18)
	addStroke(banner, 3)

	local title = Instance.new("TextLabel")
	title.BackgroundTransparency = 1
	title.Position = UDim2.fromOffset(18, 0)
	title.Size = UDim2.new(1, -76, 1, 0)
	title.Text = "PER-GAME MASTERY STATS"
	title.TextSize = 23
	title.TextXAlignment = Enum.TextXAlignment.Left
	styleBoldText(title, Enum.Font.FredokaOne)
	title.Parent = banner

	local closeBtn = Instance.new("TextButton")
	closeBtn.AnchorPoint = Vector2.new(1, 0.5)
	closeBtn.Position = UDim2.new(1, -10, 0.5, 0)
	closeBtn.Size = UDim2.fromOffset(38, 38)
	closeBtn.BackgroundColor3 = C.FiestaRed
	closeBtn.BorderSizePixel = 0
	closeBtn.Text = "X"
	closeBtn.TextSize = 21
	styleBoldText(closeBtn, Enum.Font.FredokaOne)
	closeBtn.Parent = banner
	addCorner(closeBtn, 12)
	addStroke(closeBtn, 2.5)
	attachButtonBounce(closeBtn)

	local list = Instance.new("ScrollingFrame")
	list.BackgroundTransparency = 1
	list.Position = UDim2.fromOffset(12, 62)
	list.Size = UDim2.new(1, -24, 1, -72)
	list.CanvasSize = UDim2.fromOffset(0, 0)
	list.AutomaticCanvasSize = Enum.AutomaticSize.Y
	list.ScrollingDirection = Enum.ScrollingDirection.Y
	list.ScrollBarThickness = 8
	list.BorderSizePixel = 0
	list.Parent = modal
	addPadding(list, 0, 10, 0, 8)

	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, 10)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = list

	local rows: { [string]: StatRowWidgets } = {}
	local previews: { ViewportPreview } = {}

	for idx, progId in ipairs(GameConfig.GameProgressionOrder) do
		local progDef = GameConfig.GameProgression[progId]
		local accent = progDef.accentColor

		local card = Instance.new("Frame")
		card.Size = UDim2.new(1, -4, 0, 108)
		card.BackgroundColor3 = C.White
		card.BorderSizePixel = 0
		card.LayoutOrder = idx
		card.Parent = list
		addCorner(card, 14)
		addStroke(card, 2.6, accent)

		local preview = createViewportPreview(
			card,
			UDim2.fromOffset(68, 68),
			UDim2.new(0, 10, 0.5, 0),
			Vector2.new(0, 0.5),
			accent:Lerp(Color3.fromRGB(246, 242, 234), 0.72),
			accent,
			12,
			(idx - 1) * 0.65
		)
		local iconModel = GameConfig.buildGameIconModel(progId, 1)
		mountPreviewModel(preview, iconModel, true, 0)
		table.insert(previews, preview)

		local nameLbl = Instance.new("TextLabel")
		nameLbl.BackgroundTransparency = 1
		nameLbl.Position = UDim2.fromOffset(88, 6)
		nameLbl.Size = UDim2.new(1, -210, 0, 22)
		nameLbl.Font = Enum.Font.FredokaOne
		nameLbl.Text = progDef.title
		nameLbl.TextColor3 = C.DarkOutline
		nameLbl.TextSize = 18
		nameLbl.TextXAlignment = Enum.TextXAlignment.Left
		nameLbl.Parent = card

		local multBadge = Instance.new("TextLabel")
		multBadge.AnchorPoint = Vector2.new(1, 0)
		multBadge.Position = UDim2.new(1, -10, 0, 6)
		multBadge.Size = UDim2.fromOffset(104, 22)
		multBadge.BackgroundColor3 = C.LeafGreen
		multBadge.BorderSizePixel = 0
		multBadge.Text = "+0% MULT"
		multBadge.TextSize = 12
		styleBoldText(multBadge, Enum.Font.SourceSansBold)
		multBadge.Parent = card
		addCorner(multBadge, 7)
		addStroke(multBadge, 1.5)

		local tierBadge = Instance.new("TextLabel")
		tierBadge.BackgroundTransparency = 1
		tierBadge.Position = UDim2.fromOffset(88, 28)
		tierBadge.Size = UDim2.new(0.5, -50, 0, 18)
		tierBadge.Font = Enum.Font.SourceSansBold
		tierBadge.Text = "★1/5"
		tierBadge.TextColor3 = accent
		tierBadge.TextSize = 14
		tierBadge.TextXAlignment = Enum.TextXAlignment.Left
		tierBadge.Parent = card

		local statValueLbl = Instance.new("TextLabel")
		statValueLbl.BackgroundTransparency = 1
		statValueLbl.AnchorPoint = Vector2.new(1, 0)
		statValueLbl.Position = UDim2.new(1, -10, 0, 28)
		statValueLbl.Size = UDim2.new(0.5, -50, 0, 18)
		statValueLbl.Font = Enum.Font.SourceSansBold
		statValueLbl.Text = progDef.statName .. ": 0"
		statValueLbl.TextColor3 = C.DarkOutline
		statValueLbl.TextSize = 14
		statValueLbl.TextXAlignment = Enum.TextXAlignment.Right
		statValueLbl.Parent = card

		local reachBadge = Instance.new("TextLabel")
		reachBadge.Name = "ReachTierBadge"
		reachBadge.Position = UDim2.fromOffset(88, 48)
		reachBadge.Size = UDim2.new(1, -98, 0, 20)
		reachBadge.BackgroundColor3 = PALETTE.DarkPill
		reachBadge.BorderSizePixel = 0
		reachBadge.Text = "REACH: Base Reach (1.0x)"
		reachBadge.TextSize = 12
		reachBadge.TextXAlignment = Enum.TextXAlignment.Left
		reachBadge.TextTruncate = Enum.TextTruncate.AtEnd
		styleBoldText(reachBadge, Enum.Font.SourceSansBold)
		reachBadge.TextColor3 = C.SkyBlue
		reachBadge.Parent = card
		addCorner(reachBadge, 7)
		addStroke(reachBadge, 1.5, C.SkyBlue)
		addPadding(reachBadge, 8, 8, 0, 0)

		local track = Instance.new("Frame")
		track.Position = UDim2.fromOffset(88, 72)
		track.Size = UDim2.new(1, -98, 0, 12)
		track.BackgroundColor3 = C.DarkOutline
		track.BorderSizePixel = 0
		track.Parent = card
		addCorner(track, 6)

		local barFill = Instance.new("Frame")
		barFill.Size = UDim2.fromScale(0, 1)
		barFill.BackgroundColor3 = accent
		barFill.BorderSizePixel = 0
		barFill.Parent = track
		addCorner(barFill, 6)

		local nextLbl = Instance.new("TextLabel")
		nextLbl.BackgroundTransparency = 1
		nextLbl.Position = UDim2.fromOffset(88, 87)
		nextLbl.Size = UDim2.new(1, -98, 0, 16)
		nextLbl.Font = Enum.Font.Cartoon
		nextLbl.Text = "NEXT TIER"
		nextLbl.TextColor3 = Color3.fromRGB(92, 82, 74)
		nextLbl.TextSize = 12
		nextLbl.TextXAlignment = Enum.TextXAlignment.Left
		nextLbl.Parent = card

		rows[progId] = {
			tierBadge = tierBadge,
			multBadge = multBadge,
			reachBadge = reachBadge,
			statValueLbl = statValueLbl,
			nextLbl = nextLbl,
			barFill = barFill,
			preview = preview,
		}
	end

	return {
		modal = modal,
		closeBtn = closeBtn,
		rows = rows,
		previews = previews,
	}
end

type MapWaypointWidgets = {
	id: string,
	label: string,
	subtitle: string,
	accentColor: Color3,
	btn: TextButton,
	titleLbl: TextLabel,
	subLbl: TextLabel,
	lockBadge: TextLabel,
	isLocked: boolean,
}

type MapModalWidgets = {
	modal: Frame,
	closeBtn: TextButton,
	waypoints: { [string]: MapWaypointWidgets },
}

local function buildMapModal(
	screenGui: ScreenGui,
	onCloseRequest: () -> (),
	onLockedWaypoint: ((label: string) -> ())?
): MapModalWidgets
	local modal = Instance.new("Frame")
	modal.Name = "WorldMapModal"
	modal.AnchorPoint = Vector2.new(0.5, 0.5)
	modal.Position = UDim2.fromScale(0.5, 0.5)
	modal.Size = UDim2.fromScale(0.82, 0.80)
	modal.BackgroundColor3 = C.Cream
	modal.BorderSizePixel = 0
	modal.Visible = false
	modal.ZIndex = 50
	modal.Parent = screenGui
	addCorner(modal, 20)
	addStroke(modal, 3.2)
	addSizeConstraint(modal, Vector2.new(330, 260), Vector2.new(580, 470))

	local banner = Instance.new("Frame")
	banner.Size = UDim2.new(1, 0, 0, 54)
	banner.BackgroundColor3 = C.LeafGreen
	banner.BorderSizePixel = 0
	banner.Parent = modal
	addCorner(banner, 18)
	addStroke(banner, 3)

	local title = Instance.new("TextLabel")
	title.BackgroundTransparency = 1
	title.Position = UDim2.fromOffset(18, 0)
	title.Size = UDim2.new(1, -76, 1, 0)
	title.Text = "BARANGAY MAP TELEPORTER"
	title.TextSize = 23
	title.TextXAlignment = Enum.TextXAlignment.Left
	styleBoldText(title, Enum.Font.FredokaOne)
	title.Parent = banner

	local closeBtn = Instance.new("TextButton")
	closeBtn.AnchorPoint = Vector2.new(1, 0.5)
	closeBtn.Position = UDim2.new(1, -10, 0.5, 0)
	closeBtn.Size = UDim2.fromOffset(38, 38)
	closeBtn.BackgroundColor3 = C.FiestaRed
	closeBtn.BorderSizePixel = 0
	closeBtn.Text = "X"
	closeBtn.TextSize = 21
	styleBoldText(closeBtn, Enum.Font.FredokaOne)
	closeBtn.Parent = banner
	addCorner(closeBtn, 12)
	addStroke(closeBtn, 2.5)
	attachButtonBounce(closeBtn)

	local grid = Instance.new("ScrollingFrame")
	grid.BackgroundTransparency = 1
	grid.Position = UDim2.fromOffset(12, 64)
	grid.Size = UDim2.new(1, -24, 1, -74)
	grid.CanvasSize = UDim2.fromOffset(0, 0)
	grid.AutomaticCanvasSize = Enum.AutomaticSize.Y
	grid.ScrollingDirection = Enum.ScrollingDirection.Y
	grid.ScrollBarThickness = 8
	grid.BorderSizePixel = 0
	grid.Parent = modal
	addPadding(grid, 2, 10, 2, 8)

	local gLayout = Instance.new("UIGridLayout")
	gLayout.CellSize = UDim2.new(0.5, -6, 0, 74)
	gLayout.CellPadding = UDim2.fromOffset(8, 8)
	gLayout.SortOrder = Enum.SortOrder.LayoutOrder
	gLayout.Parent = grid

	local waypoints: { [string]: MapWaypointWidgets } = {}

	local function addWaypointCard(wpId: string, wpLabel: string, wpSubtitle: string, wpAccent: Color3, order: number)
		local isGacha = (wpId == "GachaPalayok")
		local cleanSub = if wpId == "MyBahay"
			then "Your personal lot & folklore yard"
			elseif isGacha then "1-click warp to the Gacha Shrine"
			else string.gsub(wpSubtitle, "[Tt]roph[yi][e]?[s]?", "Folklore")

		local wpBtn = Instance.new("TextButton")
		wpBtn.Name = "Waypoint_" .. wpId
		wpBtn.BackgroundColor3 = wpAccent
		wpBtn.BorderSizePixel = 0
		wpBtn.AutoButtonColor = true
		wpBtn.Text = ""
		wpBtn.LayoutOrder = order
		wpBtn.Parent = grid
		addCorner(wpBtn, 14)
		addStroke(wpBtn, if isGacha then 3.2 else 2.8, if isGacha then C.SunYellow else C.DarkOutline)
		attachButtonBounce(wpBtn)

		local wTitle = Instance.new("TextLabel")
		wTitle.BackgroundTransparency = 1
		wTitle.Position = UDim2.fromOffset(10, 10)
		wTitle.Size = UDim2.new(1, -82, 0, 26)
		wTitle.Text = wpLabel
		wTitle.TextSize = 18
		wTitle.TextXAlignment = Enum.TextXAlignment.Left
		wTitle.TextTruncate = Enum.TextTruncate.AtEnd
		styleBoldText(wTitle, Enum.Font.FredokaOne)
		wTitle.Parent = wpBtn

		local lockBadge = Instance.new("TextLabel")
		lockBadge.Name = "LockedBadge"
		lockBadge.AnchorPoint = Vector2.new(1, 0)
		lockBadge.Position = UDim2.new(1, -8, 0, 8)
		lockBadge.Size = UDim2.fromOffset(66, 22)
		lockBadge.BackgroundColor3 = if isGacha then C.SunYellow else PALETTE.DarkPill
		lockBadge.BorderSizePixel = 0
		lockBadge.Text = if isGacha then "SHRINE" else "LOCKED"
		lockBadge.TextSize = 12
		lockBadge.Visible = isGacha
		styleBoldText(lockBadge, Enum.Font.FredokaOne)
		lockBadge.TextColor3 = if isGacha then C.DarkOutline else C.SunYellow
		lockBadge.Parent = wpBtn
		addCorner(lockBadge, 7)
		addStroke(lockBadge, 1.8, if isGacha then C.DarkOutline else C.FiestaRed)

		local wSub = Instance.new("TextLabel")
		wSub.BackgroundTransparency = 1
		wSub.Position = UDim2.fromOffset(10, 38)
		wSub.Size = UDim2.new(1, -20, 0, 24)
		wSub.Font = Enum.Font.Cartoon
		wSub.Text = cleanSub
		wSub.TextColor3 = C.Cream
		wSub.TextStrokeColor3 = C.DarkOutline
		wSub.TextStrokeTransparency = 0.2
		wSub.TextSize = 13
		wSub.TextXAlignment = Enum.TextXAlignment.Left
		wSub.TextTruncate = Enum.TextTruncate.AtEnd
		wSub.Parent = wpBtn

		local entry: MapWaypointWidgets = {
			id = wpId,
			label = wpLabel,
			subtitle = cleanSub,
			accentColor = wpAccent,
			btn = wpBtn,
			titleLbl = wTitle,
			subLbl = wSub,
			lockBadge = lockBadge,
			isLocked = false,
		}
		waypoints[wpId] = entry

		wpBtn.MouseButton1Click:Connect(function()
			if entry.isLocked then
				popWidget(entry.lockBadge, 0.78)
				if onLockedWaypoint then
					onLockedWaypoint(entry.label)
				end
				return
			end
			onCloseRequest()
			if globalHandlers.mapTeleport then
				globalHandlers.mapTeleport(wpId)
			end
		end)
	end

	for idx, wp in ipairs(GameConfig.MapWaypoints) do
		local order = if wp.id == "GachaPalayok" then 3 elseif idx >= 3 then idx + 1 else idx
		addWaypointCard(wp.id, wp.label, wp.subtitle, wp.accentColor, order)
	end
	if not waypoints["GachaPalayok"] then
		addWaypointCard(
			"GachaPalayok",
			"GACHA PALAYOK",
			"1-click warp to the Gacha Shrine",
			Color3.fromRGB(168, 85, 247),
			3
		)
	end

	return {
		modal = modal,
		closeBtn = closeBtn,
		waypoints = waypoints,
	}
end

type GachaRowWidgets = {
	button: TextButton,
	price: number,
	preview: ViewportPreview,
}

type GachaModalWidgets = {
	modal: Frame,
	closeBtn: TextButton,
	detailsBtn: TextButton,
	rows: { [string]: GachaRowWidgets },
	previews: { ViewportPreview },
}

local function buildGachaModal(
	screenGui: ScreenGui,
	onCrateClicked: (GachaCrateId) -> ()
): GachaModalWidgets
	local modal = Instance.new("Frame")
	modal.Name = "GachaPalayokModal"
	modal.AnchorPoint = Vector2.new(0.5, 0.5)
	modal.Position = UDim2.fromScale(0.5, 0.5)
	modal.Size = UDim2.fromScale(0.80, 0.84)
	modal.BackgroundColor3 = C.Cream
	modal.BorderSizePixel = 0
	modal.Visible = false
	modal.ZIndex = 50
	modal.Parent = screenGui
	addCorner(modal, 20)
	addStroke(modal, 3.2)
	addSizeConstraint(modal, Vector2.new(310, 240), Vector2.new(540, 480))

	local banner = Instance.new("Frame")
	banner.Size = UDim2.new(1, 0, 0, 54)
	banner.BackgroundColor3 = GameConfig.Rarities.Epic.color
	banner.BorderSizePixel = 0
	banner.Parent = modal
	addCorner(banner, 18)
	addStroke(banner, 3)

	local title = Instance.new("TextLabel")
	title.BackgroundTransparency = 1
	title.Position = UDim2.fromOffset(18, 0)
	title.Size = UDim2.new(1, -162, 1, 0)
	title.Text = "GACHA PALAYOK!"
	title.TextSize = 24
	title.TextTruncate = Enum.TextTruncate.AtEnd
	title.TextXAlignment = Enum.TextXAlignment.Left
	styleBoldText(title, Enum.Font.FredokaOne)
	title.Parent = banner

	local detailsBtn = createDetailsPillButton(
		banner,
		"GachaDetailsButton",
		UDim2.new(1, -56, 0.5, 0),
		Vector2.new(1, 0.5),
		88,
		34,
		14,
		3
	)

	local closeBtn = Instance.new("TextButton")
	closeBtn.AnchorPoint = Vector2.new(1, 0.5)
	closeBtn.Position = UDim2.new(1, -10, 0.5, 0)
	closeBtn.Size = UDim2.fromOffset(38, 38)
	closeBtn.BackgroundColor3 = C.FiestaRed
	closeBtn.BorderSizePixel = 0
	closeBtn.Text = "X"
	closeBtn.TextSize = 21
	styleBoldText(closeBtn, Enum.Font.FredokaOne)
	closeBtn.Parent = banner
	addCorner(closeBtn, 12)
	addStroke(closeBtn, 2.5)
	attachButtonBounce(closeBtn)

	local list = Instance.new("ScrollingFrame")
	list.BackgroundTransparency = 1
	list.Position = UDim2.fromOffset(12, 64)
	list.Size = UDim2.new(1, -24, 1, -74)
	list.CanvasSize = UDim2.fromOffset(0, 0)
	list.AutomaticCanvasSize = Enum.AutomaticSize.Y
	list.ScrollingDirection = Enum.ScrollingDirection.Y
	list.ScrollBarThickness = 8
	list.BorderSizePixel = 0
	list.Parent = modal
	addPadding(list, 0, 10, 0, 8)

	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, 10)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = list

	local rows: { [string]: GachaRowWidgets } = {}
	local previews: { ViewportPreview } = {}

	for i, crateId in ipairs(GameConfig.GachaCrateOrder) do
		local crate = GameConfig.GachaCrates[crateId]
		local card = Instance.new("Frame")
		card.Name = "CrateCard_" .. crateId
		card.Size = UDim2.new(1, -4, 0, 90)
		card.BackgroundColor3 = C.White
		card.BorderSizePixel = 0
		card.LayoutOrder = i
		card.Parent = list
		addCorner(card, 14)
		addStroke(card, 2.8, crate.accentColor)

		local preview = createViewportPreview(
			card,
			UDim2.fromOffset(70, 70),
			UDim2.new(0, 10, 0.5, 0),
			Vector2.new(0, 0.5),
			crate.accentColor:Lerp(Color3.fromRGB(246, 242, 234), 0.72),
			crate.accentColor,
			14,
			(i - 1) * 0.75
		)
		local crateModel = GameConfig.buildPalayokCrateModel(crateId, 1)
		mountPreviewModel(preview, crateModel, true, 0)
		table.insert(previews, preview)

		local cTitle = Instance.new("TextLabel")
		cTitle.BackgroundTransparency = 1
		cTitle.Position = UDim2.fromOffset(90, 10)
		cTitle.Size = UDim2.new(1, -222, 0, 26)
		cTitle.Font = Enum.Font.FredokaOne
		cTitle.Text = crate.name
		cTitle.TextColor3 = C.DarkOutline
		cTitle.TextSize = 20
		cTitle.TextTruncate = Enum.TextTruncate.AtEnd
		cTitle.TextXAlignment = Enum.TextXAlignment.Left
		cTitle.Parent = card

		local cOdds = Instance.new("TextLabel")
		cOdds.BackgroundTransparency = 1
		cOdds.Position = UDim2.fromOffset(90, 38)
		cOdds.Size = UDim2.new(1, -222, 0, 40)
		cOdds.Font = Enum.Font.Cartoon
		cOdds.Text = crate.oddsSummary
		cOdds.TextColor3 = Color3.fromRGB(92, 82, 74)
		cOdds.TextSize = 13
		cOdds.TextWrapped = true
		cOdds.TextXAlignment = Enum.TextXAlignment.Left
		cOdds.Parent = card

		local smashBtn = Instance.new("TextButton")
		smashBtn.AnchorPoint = Vector2.new(1, 0.5)
		smashBtn.Position = UDim2.new(1, -10, 0.5, 0)
		smashBtn.Size = UDim2.fromOffset(118, 52)
		smashBtn.BackgroundColor3 = C.LeafGreen
		smashBtn.BorderSizePixel = 0
		smashBtn.AutoButtonColor = true
		smashBtn.Text = formatPhp(crate.price)
		smashBtn.TextSize = 18
		styleBoldText(smashBtn, Enum.Font.FredokaOne)
		smashBtn.Parent = card
		addCorner(smashBtn, 14)
		addStroke(smashBtn, 2.8)
		attachButtonBounce(smashBtn)

		smashBtn.MouseButton1Click:Connect(function()
			onCrateClicked(crateId)
		end)

		rows[crateId] = {
			button = smashBtn,
			price = crate.price,
			preview = preview,
		}
	end

	return {
		modal = modal,
		closeBtn = closeBtn,
		detailsBtn = detailsBtn,
		rows = rows,
		previews = previews,
	}
end

type OddsRowData = {
	id: string,
	label: string,
	multText: string,
	color: Color3,
	avgText: string,
	maxText: string,
	luckyText: string,
}

type OddsTableData = {
	gearName: string,
	diceSummary: string,
	avgLuck: number,
	maxLuck: number,
	luckyLuck: number,
	mutations: { OddsRowData },
	sizes: { OddsRowData },
}

type DetailsOddsWidgets = {
	modal: Frame,
	modalScale: UIScale,
	closeBtn: TextButton,
	activeGearLbl: TextLabel,
	tableScroll: ScrollingFrame,
}

local DETAILS_RULE_LINES: { string } = {
	"1. Every shot rolls your equipped Tirador's Luck Dice and multiplies them together.",
	"2. Higher Luck boosts Mutation & Size Tier odds for bigger Php/s multipliers.",
	"3. Better Gear in the Shop unlocks more dice slots and higher-tier dice.",
	"4. Caught Folklore roam your yard and auto-earn Php/s automatically!",
}

local function buildDetailsOddsModal(screenGui: ScreenGui): DetailsOddsWidgets
	local modal = Instance.new("Frame")
	modal.Name = "DetailsOddsModal"
	modal.AnchorPoint = Vector2.new(0.5, 0.5)
	modal.Position = UDim2.fromScale(0.5, 0.5)
	modal.Size = UDim2.fromScale(0.84, 0.84)
	modal.BackgroundColor3 = Color3.fromRGB(22, 25, 32)
	modal.BorderSizePixel = 0
	modal.Visible = false
	modal.ZIndex = 56
	modal.Parent = screenGui
	addCorner(modal, 20)
	addStroke(modal, 3.6, C.SunYellow)
	addSizeConstraint(modal, Vector2.new(440, 320), Vector2.new(760, 510))
	local modalScale = ensureUIScale(modal)

	-- Vibrant Green/Gold Header Bar
	local banner = Instance.new("Frame")
	banner.Name = "DetailsHeaderBanner"
	banner.Size = UDim2.new(1, 0, 0, 54)
	banner.BackgroundColor3 = Color3.fromRGB(24, 156, 74)
	banner.BorderSizePixel = 0
	banner.Parent = modal
	addCorner(banner, 18)
	addStroke(banner, 3, C.SunYellow)

	createVectorIcon("clover", banner, UDim2.fromOffset(36, 36), UDim2.new(0, 14, 0.5, 0), Vector2.new(0, 0.5))

	local title = Instance.new("TextLabel")
	title.Name = "DetailsHeaderTitle"
	title.BackgroundTransparency = 1
	title.Position = UDim2.fromOffset(58, 0)
	title.Size = UDim2.new(1, -116, 1, 0)
	title.Text = "LUCKY TIRADOR & ODDS"
	title.TextSize = 24
	title.TextXAlignment = Enum.TextXAlignment.Left
	title.TextTruncate = Enum.TextTruncate.AtEnd
	styleBoldText(title, Enum.Font.FredokaOne)
	title.TextColor3 = C.SunYellow
	title.Parent = banner

	local closeBtn = Instance.new("TextButton")
	closeBtn.Name = "DetailsCloseButton"
	closeBtn.AnchorPoint = Vector2.new(1, 0.5)
	closeBtn.Position = UDim2.new(1, -10, 0.5, 0)
	closeBtn.Size = UDim2.fromOffset(38, 38)
	closeBtn.BackgroundColor3 = C.FiestaRed
	closeBtn.BorderSizePixel = 0
	closeBtn.AutoButtonColor = true
	closeBtn.Text = "X"
	closeBtn.TextSize = 21
	styleBoldText(closeBtn, Enum.Font.FredokaOne)
	closeBtn.Parent = banner
	addCorner(closeBtn, 12)
	addStroke(closeBtn, 2.6)
	attachButtonBounce(closeBtn)

	-- Concise 4-Line Rule Summary + Dynamic Gold Active-Dice Status Line
	local summaryCard = Instance.new("Frame")
	summaryCard.Name = "OddsSummaryCard"
	summaryCard.Position = UDim2.fromOffset(14, 62)
	summaryCard.Size = UDim2.new(1, -28, 0, 108)
	summaryCard.BackgroundColor3 = Color3.fromRGB(30, 34, 44)
	summaryCard.BorderSizePixel = 0
	summaryCard.Parent = modal
	addCorner(summaryCard, 12)
	addStroke(summaryCard, 2, Color3.fromRGB(66, 74, 94))

	for lineIdx, ruleText in ipairs(DETAILS_RULE_LINES) do
		local ruleLbl = Instance.new("TextLabel")
		ruleLbl.Name = "RuleLine_" .. tostring(lineIdx)
		ruleLbl.BackgroundTransparency = 1
		ruleLbl.Position = UDim2.fromOffset(12, 6 + (lineIdx - 1) * 18)
		ruleLbl.Size = UDim2.new(1, -24, 0, 17)
		ruleLbl.Font = Enum.Font.SourceSansBold
		ruleLbl.Text = ruleText
		ruleLbl.TextColor3 = Color3.fromRGB(228, 234, 246)
		ruleLbl.TextSize = 13
		ruleLbl.TextXAlignment = Enum.TextXAlignment.Left
		ruleLbl.TextTruncate = Enum.TextTruncate.AtEnd
		ruleLbl.Parent = summaryCard
	end

	local activeGearLbl = Instance.new("TextLabel")
	activeGearLbl.Name = "ActiveGearDiceStatus"
	activeGearLbl.AnchorPoint = Vector2.new(0, 1)
	activeGearLbl.Position = UDim2.new(0, 12, 1, -6)
	activeGearLbl.Size = UDim2.new(1, -24, 0, 22)
	activeGearLbl.BackgroundTransparency = 1
	activeGearLbl.Text = "ACTIVE GEAR: Kawayan Tirador • 1 Die (Bronze)"
	activeGearLbl.TextSize = 14
	activeGearLbl.TextXAlignment = Enum.TextXAlignment.Left
	activeGearLbl.TextTruncate = Enum.TextTruncate.AtEnd
	styleBoldText(activeGearLbl, Enum.Font.FredokaOne)
	activeGearLbl.TextColor3 = Color3.fromRGB(255, 209, 42)
	activeGearLbl.Parent = summaryCard

	-- Sticky Column Headers Bar
	local colHeader = Instance.new("Frame")
	colHeader.Name = "OddsColumnHeaders"
	colHeader.Position = UDim2.fromOffset(14, 178)
	colHeader.Size = UDim2.new(1, -28, 0, 30)
	colHeader.BackgroundColor3 = Color3.fromRGB(34, 40, 52)
	colHeader.BorderSizePixel = 0
	colHeader.Parent = modal
	addCorner(colHeader, 9)
	addStroke(colHeader, 2, Color3.fromRGB(82, 92, 118))

	local function makeColHdr(name: string, text: string, xScale: number, wScale: number, col: Color3, alignLeft: boolean)
		local lbl = Instance.new("TextLabel")
		lbl.Name = name
		lbl.BackgroundTransparency = 1
		lbl.Position = UDim2.new(xScale, if alignLeft then 10 else 0, 0, 0)
		lbl.Size = UDim2.new(wScale, if alignLeft then -12 else 0, 1, 0)
		lbl.Text = text
		lbl.TextSize = 12
		lbl.TextXAlignment = if alignLeft then Enum.TextXAlignment.Left else Enum.TextXAlignment.Center
		lbl.TextTruncate = Enum.TextTruncate.AtEnd
		styleBoldText(lbl, Enum.Font.FredokaOne)
		lbl.TextColor3 = col
		lbl.Parent = colHeader
	end

	makeColHdr("ColTier", "TIER", 0.00, 0.37, C.White, true)
	makeColHdr("ColAvg", "Average Shot", 0.37, 0.21, Color3.fromRGB(214, 222, 238), false)
	makeColHdr("ColMax", "Best Roll (All Max)", 0.58, 0.22, PALETTE.GreenText, false)
	makeColHdr("ColLucky", "Lucky Shot", 0.80, 0.20, Color3.fromRGB(255, 209, 42), false)

	-- Scrollable Live Probability Table
	local tableScroll = Instance.new("ScrollingFrame")
	tableScroll.Name = "OddsTableScroll"
	tableScroll.Position = UDim2.fromOffset(14, 214)
	tableScroll.Size = UDim2.new(1, -28, 1, -226)
	tableScroll.BackgroundColor3 = Color3.fromRGB(16, 19, 25)
	tableScroll.BorderSizePixel = 0
	tableScroll.CanvasSize = UDim2.fromOffset(0, 0)
	tableScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
	tableScroll.ScrollingDirection = Enum.ScrollingDirection.Y
	tableScroll.ScrollBarThickness = 7
	tableScroll.Parent = modal
	addCorner(tableScroll, 12)
	addStroke(tableScroll, 2, Color3.fromRGB(56, 64, 82))
	addPadding(tableScroll, 6, 12, 6, 8)

	local tableLayout = Instance.new("UIListLayout")
	tableLayout.Padding = UDim.new(0, 4)
	tableLayout.SortOrder = Enum.SortOrder.LayoutOrder
	tableLayout.Parent = tableScroll

	return {
		modal = modal,
		modalScale = modalScale,
		closeBtn = closeBtn,
		activeGearLbl = activeGearLbl,
		tableScroll = tableScroll,
	}
end

local function populateDetailsOddsTable(detailsUI: DetailsOddsWidgets, gearId: string, animateStagger: boolean?)
	for _, child in ipairs(detailsUI.tableScroll:GetChildren()) do
		if child:IsA("GuiObject") then
			child:Destroy()
		end
	end

	local odds: OddsTableData? = nil
	if type(CfgAny.computeOddsTable) == "function" then
		local ok, res = pcall(CfgAny.computeOddsTable, gearId)
		if ok and type(res) == "table" then
			odds = res :: OddsTableData
		end
	end

	if not odds then
		detailsUI.activeGearLbl.Text = "ACTIVE GEAR: " .. tostring(gearId)
		return
	end

	detailsUI.activeGearLbl.Text = string.format("ACTIVE GEAR: %s • %s", odds.gearName, odds.diceSummary)

	local order = 0
	local function addSectionHeader(titleText: string)
		order += 1
		local sec = Instance.new("Frame")
		sec.Name = "Section_" .. tostring(order)
		sec.Size = UDim2.new(1, 0, 0, 26)
		sec.BackgroundColor3 = Color3.fromRGB(38, 44, 58)
		sec.BorderSizePixel = 0
		sec.LayoutOrder = order
		sec.Parent = detailsUI.tableScroll
		addCorner(sec, 7)
		addStroke(sec, 1.5, C.SunYellow)

		local lbl = Instance.new("TextLabel")
		lbl.BackgroundTransparency = 1
		lbl.Position = UDim2.fromOffset(10, 0)
		lbl.Size = UDim2.new(1, -20, 1, 0)
		lbl.Text = titleText
		lbl.TextSize = 13
		lbl.TextXAlignment = Enum.TextXAlignment.Left
		styleBoldText(lbl, Enum.Font.FredokaOne)
		lbl.TextColor3 = Color3.fromRGB(255, 209, 42)
		lbl.Parent = sec
	end

	local function addOddsRow(row: OddsRowData, rowIndex: number)
		order += 1
		local rowFrame = Instance.new("Frame")
		rowFrame.Name = "OddsRow_" .. tostring(row.id)
		rowFrame.Size = UDim2.new(1, 0, 0, 28)
		rowFrame.BackgroundColor3 = if rowIndex % 2 == 1
			then Color3.fromRGB(26, 30, 40)
			else Color3.fromRGB(21, 24, 33)
		rowFrame.BorderSizePixel = 0
		rowFrame.LayoutOrder = order
		rowFrame.Parent = detailsUI.tableScroll
		addCorner(rowFrame, 6)

		local tierText = row.label
		if row.multText and row.multText ~= "" and not string.find(tierText, "(", 1, true) then
			tierText = string.format("%s %s", tierText, row.multText)
		end

		local tierLbl = Instance.new("TextLabel")
		tierLbl.BackgroundTransparency = 1
		tierLbl.Position = UDim2.fromOffset(10, 0)
		tierLbl.Size = UDim2.new(0.37, -12, 1, 0)
		tierLbl.Text = tierText
		tierLbl.TextSize = 13
		tierLbl.TextXAlignment = Enum.TextXAlignment.Left
		tierLbl.TextTruncate = Enum.TextTruncate.AtEnd
		styleBoldText(tierLbl, Enum.Font.FredokaOne)
		tierLbl.TextColor3 = row.color or C.White
		tierLbl.Parent = rowFrame

		local avgLbl = Instance.new("TextLabel")
		avgLbl.BackgroundTransparency = 1
		avgLbl.Position = UDim2.fromScale(0.37, 0)
		avgLbl.Size = UDim2.fromScale(0.21, 1)
		avgLbl.Font = Enum.Font.SourceSansBold
		avgLbl.Text = row.avgText
		avgLbl.TextColor3 = Color3.fromRGB(224, 230, 242)
		avgLbl.TextSize = 14
		avgLbl.Parent = rowFrame

		local maxLbl = Instance.new("TextLabel")
		maxLbl.BackgroundTransparency = 1
		maxLbl.Position = UDim2.fromScale(0.58, 0)
		maxLbl.Size = UDim2.fromScale(0.22, 1)
		maxLbl.Font = Enum.Font.SourceSansBold
		maxLbl.Text = row.maxText
		maxLbl.TextColor3 = PALETTE.GreenText
		maxLbl.TextSize = 14
		maxLbl.Parent = rowFrame

		local luckyLbl = Instance.new("TextLabel")
		luckyLbl.BackgroundTransparency = 1
		luckyLbl.Position = UDim2.fromScale(0.80, 0)
		luckyLbl.Size = UDim2.fromScale(0.20, 1)
		luckyLbl.Text = row.luckyText
		luckyLbl.TextSize = 14
		styleBoldText(luckyLbl, Enum.Font.FredokaOne)
		luckyLbl.TextColor3 = Color3.fromRGB(255, 209, 42)
		luckyLbl.Parent = rowFrame
	end

	addSectionHeader("MUTATION / VARIANT")
	for idx, row in ipairs(odds.mutations) do
		addOddsRow(row, idx)
	end

	addSectionHeader("SIZE TIER")
	for idx, row in ipairs(odds.sizes) do
		addOddsRow(row, idx)
	end

	if animateStagger then
		staggerRevealChildren(detailsUI.tableScroll, 14, 0.016)
	end
end

type BannersAndPromptsWidgets = {
	plazaBar: Frame,
	quickPlayBtn: TextButton,
	onboardingPill: TextButton,
	toastLabel: TextLabel,
	serverBanner: TextLabel,
	upgradeBanner: Frame,
	upgradeBannerTitle: TextLabel,
	upgradeBannerPerk: TextLabel,
	rangeHudPill: Frame,
	rangeTitleLbl: TextLabel,
	rangeHintLbl: TextLabel,
}

local function buildBannersAndPrompts(screenGui: ScreenGui): BannersAndPromptsWidgets
	local plazaBar = Instance.new("Frame")
	plazaBar.Name = "PlazaPromptBar"
	plazaBar.AnchorPoint = Vector2.new(0.5, 1)
	plazaBar.Position = UDim2.new(0.5, 0, 1, -86)
	plazaBar.Size = UDim2.new(0.46, 0, 0, 52)
	plazaBar.BackgroundTransparency = 1
	plazaBar.Parent = screenGui
	addSizeConstraint(plazaBar, Vector2.new(200, 42), Vector2.new(430, 52))

	local quickPlayBtn = Instance.new("TextButton")
	quickPlayBtn.Name = "QuickPlayPadButton"
	quickPlayBtn.AnchorPoint = Vector2.new(0.5, 1)
	quickPlayBtn.Position = UDim2.new(0.5, 0, 1, 0)
	quickPlayBtn.Size = UDim2.new(0.84, 0, 0, 46)
	quickPlayBtn.BackgroundColor3 = C.LeafGreen
	quickPlayBtn.BorderSizePixel = 0
	quickPlayBtn.AutoButtonColor = true
	quickPlayBtn.Text = "PLAY! [E]"
	quickPlayBtn.TextScaled = true
	quickPlayBtn.Visible = false
	styleBoldText(quickPlayBtn, Enum.Font.FredokaOne)
	quickPlayBtn.Parent = plazaBar
	addCorner(quickPlayBtn, 15)
	addStroke(quickPlayBtn, 3)
	attachButtonBounce(quickPlayBtn)
	addPadding(quickPlayBtn, 12, 12, 6, 6)

	local onboardingPill = Instance.new("TextButton")
	onboardingPill.Name = "OnboardingHintPill"
	onboardingPill.AnchorPoint = Vector2.new(0.5, 1)
	onboardingPill.Position = UDim2.new(0.5, 0, 1, -2)
	onboardingPill.Size = UDim2.new(1, 0, 0, 34)
	onboardingPill.BackgroundColor3 = C.Cream
	onboardingPill.BorderSizePixel = 0
	onboardingPill.AutoButtonColor = true
	onboardingPill.Font = Enum.Font.SourceSansBold
	onboardingPill.Text = "Train on your Dummy Bench, then shoot targets on the Fiesta Range!"
	onboardingPill.TextColor3 = C.DarkOutline
	onboardingPill.TextScaled = true
	onboardingPill.Visible = true
	onboardingPill.Parent = plazaBar
	addCorner(onboardingPill, 12)
	addStroke(onboardingPill, 2.5)
	attachButtonJuice(onboardingPill)
	popWidget(onboardingPill, 0.84)
	addPadding(onboardingPill, 10, 10, 5, 5)

	local toastLabel = Instance.new("TextLabel")
	toastLabel.Name = "RewardToast"
	toastLabel.AnchorPoint = Vector2.new(0.5, 0)
	toastLabel.Position = UDim2.new(0.5, 0, 0, 62)
	toastLabel.Size = UDim2.fromOffset(0, 40)
	toastLabel.AutomaticSize = Enum.AutomaticSize.X
	toastLabel.BackgroundColor3 = C.SunYellow
	toastLabel.BorderSizePixel = 0
	toastLabel.Text = "+Php 25"
	toastLabel.TextSize = 20
	toastLabel.TextScaled = true
	toastLabel.Visible = false
	toastLabel.ZIndex = 60
	styleBoldText(toastLabel, Enum.Font.FredokaOne)
	toastLabel.Parent = screenGui
	addCorner(toastLabel, 14)
	addStroke(toastLabel, 3)
	addSizeConstraint(toastLabel, Vector2.new(220, 38), Vector2.new(540, 44))
	addPadding(toastLabel, 14, 14, 4, 4)

	local toastTextConstraint = Instance.new("UITextSizeConstraint")
	toastTextConstraint.MaxTextSize = 20
	toastTextConstraint.MinTextSize = 13
	toastTextConstraint.Parent = toastLabel

	local serverBanner = Instance.new("TextLabel")
	serverBanner.Name = "ServerAnnouncementBanner"
	serverBanner.AnchorPoint = Vector2.new(0.5, 0)
	serverBanner.Position = UDim2.new(0.5, 0, 0, 62)
	serverBanner.Size = UDim2.new(0.70, 0, 0, 42)
	serverBanner.BackgroundColor3 = GameConfig.Rarities.Celestial.color
	serverBanner.BorderSizePixel = 0
	serverBanner.Text = "SERVER ANNOUNCEMENT!"
	serverBanner.TextScaled = true
	serverBanner.Visible = false
	serverBanner.ZIndex = 65
	styleBoldText(serverBanner, Enum.Font.FredokaOne)
	serverBanner.Parent = screenGui
	addCorner(serverBanner, 14)
	addStroke(serverBanner, 3.2)
	addSizeConstraint(serverBanner, Vector2.new(260, 36), Vector2.new(540, 46))
	addPadding(serverBanner, 14, 14, 6, 6)

	local upgradeBanner = Instance.new("Frame")
	upgradeBanner.Name = "BahayUpgradeBanner"
	upgradeBanner.AnchorPoint = Vector2.new(0.5, 0)
	upgradeBanner.Position = UDim2.new(0.5, 0, 0, 62)
	upgradeBanner.Size = UDim2.new(0.70, 0, 0, 62)
	upgradeBanner.BackgroundColor3 = C.LeafGreen
	upgradeBanner.BorderSizePixel = 0
	upgradeBanner.Visible = false
	upgradeBanner.ZIndex = 66
	upgradeBanner.Parent = screenGui
	addCorner(upgradeBanner, 16)
	addStroke(upgradeBanner, 3.2)
	addSizeConstraint(upgradeBanner, Vector2.new(280, 56), Vector2.new(520, 66))
	addPadding(upgradeBanner, 14, 14, 5, 5)

	local upgradeBannerTitle = Instance.new("TextLabel")
	upgradeBannerTitle.BackgroundTransparency = 1
	upgradeBannerTitle.Size = UDim2.new(1, 0, 0, 28)
	upgradeBannerTitle.Text = "BAHAY UPGRADED!"
	upgradeBannerTitle.TextSize = 20
	upgradeBannerTitle.TextTruncate = Enum.TextTruncate.AtEnd
	upgradeBannerTitle.ZIndex = 67
	styleBoldText(upgradeBannerTitle, Enum.Font.FredokaOne)
	upgradeBannerTitle.Parent = upgradeBanner

	local upgradeBannerPerk = Instance.new("TextLabel")
	upgradeBannerPerk.BackgroundTransparency = 1
	upgradeBannerPerk.Position = UDim2.fromOffset(0, 28)
	upgradeBannerPerk.Size = UDim2.new(1, 0, 0, 22)
	upgradeBannerPerk.Font = Enum.Font.SourceSansBold
	upgradeBannerPerk.Text = "+15% Passive Php"
	upgradeBannerPerk.TextColor3 = C.SunYellow
	upgradeBannerPerk.TextStrokeColor3 = C.DarkOutline
	upgradeBannerPerk.TextStrokeTransparency = 0.1
	upgradeBannerPerk.TextSize = 15
	upgradeBannerPerk.TextTruncate = Enum.TextTruncate.AtEnd
	upgradeBannerPerk.ZIndex = 67
	upgradeBannerPerk.Parent = upgradeBanner

	local rangeHudPill = Instance.new("Frame")
	rangeHudPill.Name = "OpenRangeHUDPill"
	rangeHudPill.AnchorPoint = Vector2.new(0, 1)
	rangeHudPill.Position = UDim2.new(0, 14, 1, -14)
	rangeHudPill.Size = UDim2.fromOffset(0, 46)
	rangeHudPill.AutomaticSize = Enum.AutomaticSize.X
	rangeHudPill.BackgroundColor3 = PALETTE.DarkPill
	rangeHudPill.BackgroundTransparency = 0.08
	rangeHudPill.BorderSizePixel = 0
	rangeHudPill.Visible = false
	rangeHudPill.ZIndex = 35
	rangeHudPill.Parent = screenGui
	addCorner(rangeHudPill, 12)
	addStroke(rangeHudPill, 2.6, C.SkyBlue)
	addPadding(rangeHudPill, 12, 12, 4, 4)

	local rStack = Instance.new("UIListLayout")
	rStack.FillDirection = Enum.FillDirection.Vertical
	rStack.VerticalAlignment = Enum.VerticalAlignment.Center
	rStack.Padding = UDim.new(0, 1)
	rStack.SortOrder = Enum.SortOrder.LayoutOrder
	rStack.Parent = rangeHudPill

	local rangeTitleLbl = Instance.new("TextLabel")
	rangeTitleLbl.BackgroundTransparency = 1
	rangeTitleLbl.Size = UDim2.fromOffset(0, 20)
	rangeTitleLbl.AutomaticSize = Enum.AutomaticSize.X
	rangeTitleLbl.Font = Enum.Font.FredokaOne
	rangeTitleLbl.Text = "OPEN RANGE · MAX 45m"
	rangeTitleLbl.TextColor3 = C.SunYellow
	rangeTitleLbl.TextStrokeColor3 = C.DarkOutline
	rangeTitleLbl.TextStrokeTransparency = 0.15
	rangeTitleLbl.TextSize = 17
	rangeTitleLbl.TextXAlignment = Enum.TextXAlignment.Left
	rangeTitleLbl.LayoutOrder = 1
	rangeTitleLbl.Parent = rangeHudPill

	local rangeHintLbl = Instance.new("TextLabel")
	rangeHintLbl.BackgroundTransparency = 1
	rangeHintLbl.Size = UDim2.fromOffset(0, 16)
	rangeHintLbl.AutomaticSize = Enum.AutomaticSize.X
	rangeHintLbl.Font = Enum.Font.SourceSansBold
	rangeHintLbl.Text = "CLICK / SPACE TO SHOOT"
	rangeHintLbl.TextColor3 = C.White
	rangeHintLbl.TextStrokeColor3 = C.DarkOutline
	rangeHintLbl.TextStrokeTransparency = 0.25
	rangeHintLbl.TextSize = 13
	rangeHintLbl.TextXAlignment = Enum.TextXAlignment.Left
	rangeHintLbl.LayoutOrder = 2
	rangeHintLbl.Parent = rangeHudPill

	return {
		plazaBar = plazaBar,
		quickPlayBtn = quickPlayBtn,
		onboardingPill = onboardingPill,
		toastLabel = toastLabel,
		serverBanner = serverBanner,
		upgradeBanner = upgradeBanner,
		upgradeBannerTitle = upgradeBannerTitle,
		upgradeBannerPerk = upgradeBannerPerk,
		rangeHudPill = rangeHudPill,
		rangeTitleLbl = rangeTitleLbl,
		rangeHintLbl = rangeHintLbl,
	}
end

-- ============================================================================
-- MAIN CONSTRUCTOR (Root-scope locals kept <= 45!)
-- ============================================================================
function FiestaHUD.new(parent: Instance): FiestaHUDController
	local screenGui = Instance.new("ScreenGui")
	screenGui.Name = "BarangayFiestaHUD"
	screenGui.ResetOnSpawn = false
	screenGui.IgnoreGuiInset = true
	screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	screenGui.Parent = parent

	local callbacks: {
		action: (() -> ())?,
		exit: (() -> ())?,
		leaveTraining: (() -> ())?,
		trainingBonus: (() -> ())?,
		plaza: (() -> ())?,
		home: (() -> ())?,
		quickPlay: (() -> ())?,
		gameSelected: ((MinigameId) -> ())?,
		shopItem: ((ShopItemId) -> ())?,
		gachaCrate: ((GachaCrateId) -> ())?,
		trophyCarry: ((TrophyId) -> ())?,
		trophyPlace: ((TrophyId) -> ())?,
	} = {}

	local hudState: {
		toastSerial: number,
		lastToastMsg: string?,
		lastQuickPlayLabel: string?,
		onboardingDismissed: boolean,
		onboardingSerial: number,
		onboardingBannerVisible: boolean,
		onboardingHighlightTopRight: boolean,
		onboardingAnimConn: RBXScriptConnection?,
		onboardingAnimTime: number,
		latestBarya: number,
		latestThrowPower: number,
		latestLotId: number?,
		latestHouseStage: number,
		latestLotPhpPerSec: number,
		latestMaxPenSlots: number,
		latestOwnedGear: { [string]: boolean },
		latestEquippedGearId: string,
		latestUnlockedTrails: { [string]: boolean },
		latestEquippedTrailId: string?,
		latestTrophyInstances: { TrophyInstance },
		latestDiscovered: { [string]: boolean },
		latestTrophies: { [string]: TrophyOwnedState },
		latestUnlockedGames: { [string]: boolean },
		latestGameStats: { [string]: GameStatEntry },
		modalSpinAngle: number,
		shimmerAngle: number,
		modalSpinConn: RBXScriptConnection?,
		revealSerial: number,
		revealSkipRequested: boolean,
		revealCurrentTrophyId: TrophyId?,
		revealOnContinue: (() -> ())?,
		hatchSerial: number,
		hatchSkipRequested: boolean,
		hatchOnContinue: (() -> ())?,
		hatchIsColossal: boolean,
		bannerSerial: number,
		upgradeBannerSerial: number,
		lastKnownHouseStage: number?,
		lastKnownBarya: number?,
		lastCashPopAt: number,
		lastKnownDummyStage: number?,
		lastKnownPenSlotTier: number?,
		lastKnownMaxPenSlots: number?,
		lastKnownEquippedGearId: string?,
		lastKnownCompletedBiomes: { [string]: boolean }?,
		inActivityMode: boolean,
		lastMinigameActionAt: number,
	} = {
		toastSerial = 0,
		lastToastMsg = nil,
		lastQuickPlayLabel = nil,
		onboardingDismissed = false,
		onboardingSerial = 0,
		onboardingBannerVisible = false,
		onboardingHighlightTopRight = false,
		onboardingAnimConn = nil,
		onboardingAnimTime = 0,
		latestBarya = GameConfig.StarterBarya,
		latestThrowPower = 0,
		latestLotId = nil,
		latestHouseStage = 1,
		latestLotPhpPerSec = 0,
		latestMaxPenSlots = 4,
		latestOwnedGear = { KawayanTirador = true },
		latestEquippedGearId = "KawayanTirador",
		latestUnlockedTrails = {},
		latestEquippedTrailId = nil,
		latestTrophyInstances = {},
		latestDiscovered = {},
		latestTrophies = {},
		latestUnlockedGames = { TumbangPreso = true },
		latestGameStats = {},
		modalSpinAngle = 0,
		shimmerAngle = 0,
		modalSpinConn = nil,
		revealSerial = 0,
		revealSkipRequested = false,
		revealCurrentTrophyId = nil,
		revealOnContinue = nil,
		hatchSerial = 0,
		hatchSkipRequested = false,
		hatchOnContinue = nil,
		hatchIsColossal = false,
		bannerSerial = 0,
		upgradeBannerSerial = 0,
		lastKnownHouseStage = nil,
		lastKnownBarya = nil,
		lastCashPopAt = 0,
		lastKnownDummyStage = nil,
		lastKnownPenSlotTier = nil,
		lastKnownMaxPenSlots = nil,
		lastKnownEquippedGearId = nil,
		lastKnownCompletedBiomes = nil,
		inActivityMode = false,
		lastMinigameActionAt = 0,
	}

	-- Build all major HUD modules via hoisted helpers
	local leftHud = buildLeftHud(screenGui)
	local topRight = buildTopRightBar(screenGui)
	local onboardingUI = buildOnboardingBanner(screenGui)
	local rightDrawer = buildRightTrophyDrawer(screenGui)
	local indexUI = buildTabbedIndexModal(screenGui)
	local gearShopUI = buildGearShopModal(screenGui)
	local hotbarUI = buildBottomHotbar(screenGui)
	local unlockBannerUI = buildUnlockBanner(screenGui)
	local rangeOverlayUI = buildRangeOverlay(screenGui)
	local hatchUI = buildHatchRevealOverlay(screenGui)
	local trainUI = buildTrainingOverlay(screenGui)
	local mgUI = buildMinigameUI(screenGui)
	local revealUI = buildRevealUI(screenGui)
	local promptsUI = buildBannersAndPrompts(screenGui)
	local statsUI = buildStatsModal(screenGui)
	local detailsUI = buildDetailsOddsModal(screenGui)

	local closeAllModals: () -> ()
	local gamesUI = buildGamesModal(screenGui, function(gid: MinigameId)
		if callbacks.gameSelected then
			callbacks.gameSelected(gid)
		end
	end, function()
		closeAllModals()
	end)
	local mapUI = buildMapModal(screenGui, function()
		closeAllModals()
	end, function(lockedLabel: string)
		hudState.toastSerial += 1
		local serial = hudState.toastSerial
		promptsUI.toastLabel.Text = "Unlock " .. lockedLabel .. " in GAMES first!"
		promptsUI.toastLabel.BackgroundColor3 = C.FiestaRed
		promptsUI.toastLabel.Visible = true
		popWidget(promptsUI.toastLabel, 0.78)
		task.delay(1.8, function()
			if hudState.toastSerial == serial then
				promptsUI.toastLabel.Visible = false
			end
		end)
	end)
	local gachaUI = buildGachaModal(screenGui, function(cid: GachaCrateId)
		if callbacks.gachaCrate then
			callbacks.gachaCrate(cid)
		end
	end)

	-- =========================================================================
	-- UNIFIED 3D MODAL SPIN LOOP
	-- =========================================================================
	local function stopModalSpin()
		if hudState.modalSpinConn then
			hudState.modalSpinConn:Disconnect()
			hudState.modalSpinConn = nil
		end
	end

	local function anySpinModalOpen(): boolean
		return indexUI.modal.Visible
			or rightDrawer.drawer.Visible
			or gearShopUI.modal.Visible
			or gachaUI.modal.Visible
			or gamesUI.modal.Visible
			or statsUI.modal.Visible
			or (hatchUI.overlay.Visible and hatchUI.rewardCard.Visible)
			or (revealUI.overlay.Visible and revealUI.card.Visible)
	end

	local function startModalSpin()
		if hudState.modalSpinConn or not anySpinModalOpen() then
			return
		end
		hudState.modalSpinConn = RunService.RenderStepped:Connect(function(dt: number)
			if not anySpinModalOpen() then
				stopModalSpin()
				return
			end
			hudState.modalSpinAngle = (hudState.modalSpinAngle + dt * 0.9) % (math.pi * 2)
			hudState.shimmerAngle = (hudState.shimmerAngle + dt * 95) % 360
			if indexUI.modal.Visible then
				updatePreviewCamera(indexUI.previewViewport, hudState.modalSpinAngle)
				if indexUI.previewShimmer then
					indexUI.previewShimmer.Rotation = hudState.shimmerAngle
				end
				for _, p in ipairs(indexUI.gridPreviews) do
					updatePreviewCamera(p, hudState.modalSpinAngle)
				end
				for sIdx, grad in ipairs(indexUI.gridShimmers) do
					grad.Rotation = (hudState.shimmerAngle + (sIdx - 1) * 24) % 360
				end
			elseif rightDrawer.drawer.Visible then
				for _, p in ipairs(rightDrawer.previews) do
					updatePreviewCamera(p, hudState.modalSpinAngle)
				end
				for sIdx, grad in ipairs(rightDrawer.shimmers) do
					grad.Rotation = (hudState.shimmerAngle + (sIdx - 1) * 24) % 360
				end
			elseif gearShopUI.modal.Visible then
				for _, p in ipairs(gearShopUI.previews) do
					updatePreviewCamera(p, hudState.modalSpinAngle)
				end
				for sIdx, grad in ipairs(gearShopUI.shimmers) do
					grad.Rotation = (hudState.shimmerAngle + (sIdx - 1) * 20) % 360
				end
			elseif gachaUI.modal.Visible then
				for _, p in ipairs(gachaUI.previews) do
					updatePreviewCamera(p, hudState.modalSpinAngle)
				end
			elseif gamesUI.modal.Visible then
				for _, p in ipairs(gamesUI.previews) do
					updatePreviewCamera(p, hudState.modalSpinAngle)
				end
			elseif statsUI.modal.Visible then
				for _, p in ipairs(statsUI.previews) do
					updatePreviewCamera(p, hudState.modalSpinAngle)
				end
			end
			if hatchUI.overlay.Visible and hatchUI.rewardCard.Visible then
				updatePreviewCamera(hatchUI.rewardViewport, hudState.modalSpinAngle)
				hatchUI.rewardRays.Rotation = (hatchUI.rewardRays.Rotation + dt * 48) % 360
				if hudState.hatchIsColossal then
					local hue = (os.clock() * 0.55) % 1
					local rainbowCol = Color3.fromHSV(hue, 0.9, 1)
					hatchUI.rewardSizeLbl.BackgroundColor3 = rainbowCol
					hatchUI.rewardRays.BackgroundColor3 = rainbowCol
					local cStroke = hatchUI.rewardCard:FindFirstChildOfClass("UIStroke")
					if cStroke then
						cStroke.Color = rainbowCol
					end
				end
			end
			if revealUI.overlay.Visible and revealUI.card.Visible then
				updatePreviewCamera(revealUI.previewViewport, hudState.modalSpinAngle)
				revealUI.rays.Rotation = (revealUI.rays.Rotation + dt * 52) % 360
				if revealUI.cardShimmer then
					revealUI.cardShimmer.Rotation = hudState.shimmerAngle
				end
			end
		end)
	end

	closeAllModals = function()
		local allFrames: { Frame } = {
			gearShopUI.modal,
			gamesUI.modal,
			indexUI.modal,
			gachaUI.modal,
			rightDrawer.drawer,
			mapUI.modal,
			statsUI.modal,
			detailsUI.modal,
		}
		for _, f in ipairs(allFrames) do
			MODAL_MOTION.Serials[f] = (MODAL_MOTION.Serials[f] or 0) + 1
			MODAL_MOTION.Closing[f] = nil
			f.Visible = false
			local s = f:FindFirstChildOfClass("UIScale")
			if s then
				s.Scale = 1.0
			end
		end
		rightDrawer.drawer.Position = MODAL_MOTION.DrawerOpenPos
		stopModalSpin()
	end

	-- =========================================================================
	-- REFRESHERS: MY FOLKLORE DRAWER, TABBED 80-FOLKLORE INDEX, GEAR SHOP, HOTBAR
	-- =========================================================================
	local function isTrophyDiscovered(tid: string): boolean
		return hudState.latestDiscovered[tid] == true or hudState.latestTrophies[tid] ~= nil
	end

	local function refreshRightDrawer(animateStagger: boolean?)
		for _, child in ipairs(rightDrawer.list:GetChildren()) do
			if child:IsA("GuiObject") then
				child:Destroy()
			end
		end
		table.clear(rightDrawer.previews)
		table.clear(rightDrawer.shimmers)

		local instances = table.clone(hudState.latestTrophyInstances)
		table.sort(instances, function(a: TrophyInstance, b: TrophyInstance): boolean
			if a.phpPerSec ~= b.phpPerSec then
				return a.phpPerSec > b.phpPerSec
			end
			return a.uid < b.uid
		end)

		local onPlotCount = 0
		for _, inst in ipairs(instances) do
			if inst.equippedSlot ~= nil then
				onPlotCount += 1
			end
		end

		rightDrawer.slotsPill.Text = string.format("ON YOUR YARD: %d/%d", onPlotCount, hudState.latestMaxPenSlots)
		rightDrawer.totalRateLbl.Text = "TOTAL: +" .. formatPhpPerSec(hudState.latestLotPhpPerSec)

		if #instances == 0 then
			local emptyCard = Instance.new("Frame")
			emptyCard.Size = UDim2.new(1, -4, 0, 108)
			emptyCard.BackgroundColor3 = C.White
			emptyCard.BorderSizePixel = 0
			emptyCard.Parent = rightDrawer.list
			addCorner(emptyCard, 14)
			addStroke(emptyCard, 2.4, C.SkyBlue)

			local emptyLbl = Instance.new("TextLabel")
			emptyLbl.BackgroundTransparency = 1
			emptyLbl.Position = UDim2.fromOffset(14, 14)
			emptyLbl.Size = UDim2.new(1, -28, 1, -28)
			emptyLbl.Font = Enum.Font.FredokaOne
			emptyLbl.Text = "No folklore caught yet!\nStep onto the Fiesta Range to shoot & collect Filipino folklore!"
			emptyLbl.TextColor3 = C.DarkOutline
			emptyLbl.TextSize = 16
			emptyLbl.TextWrapped = true
			emptyLbl.Parent = emptyCard
			return
		end

		for i, inst in ipairs(instances) do
			local trophyDef = GameConfig.getTrophy(inst.trophyId)
			local tName = if trophyDef then trophyDef.name else inst.trophyId
			local rColor = if trophyDef then getRarityColor(trophyDef.rarity) else C.SkyBlue
			local stInfo = getSizeTierInfo(inst.sizeTier)
			local isEquipped = inst.equippedSlot ~= nil

			local card = Instance.new("Frame")
			card.Name = "TrophyInst_" .. inst.uid
			card.Size = UDim2.new(1, -4, 0, 96)
			card.BackgroundColor3 = C.White
			card.BorderSizePixel = 0
			card.LayoutOrder = i
			card.Parent = rightDrawer.list
			addCorner(card, 14)
			local cardStroke = addStroke(card, 2.6, if isEquipped then C.LeafGreen else rColor)
			if trophyDef then
				applyRarityShimmer(cardStroke, trophyDef.rarity, rightDrawer.shimmers, (i - 1) * 32)
			end

			local preview = createViewportPreview(
				card,
				UDim2.fromOffset(66, 66),
				UDim2.new(0, 8, 0.5, 0),
				Vector2.new(0, 0.5),
				rColor:Lerp(Color3.fromRGB(246, 242, 234), 0.74),
				rColor,
				11,
				(i - 1) * 0.5
			)
			if trophyDef then
				applyRarityShimmer(preview.stroke, trophyDef.rarity, rightDrawer.shimmers, (i - 1) * 32 + 16)
			end
			if trophyDef then
				local okM, mdl = pcall(GameConfig.buildTrophyModel, inst.trophyId, "Normal", 1)
				if okM and typeof(mdl) == "Instance" and mdl:IsA("Model") then
					mountPreviewModel(preview, mdl, true, hudState.modalSpinAngle)
				end
			end
			table.insert(rightDrawer.previews, preview)

			local nameLbl = Instance.new("TextLabel")
			nameLbl.BackgroundTransparency = 1
			nameLbl.Position = UDim2.fromOffset(82, 6)
			nameLbl.Size = UDim2.new(1, -90, 0, 22)
			nameLbl.Font = Enum.Font.FredokaOne
			nameLbl.Text = tName
			nameLbl.TextColor3 = C.DarkOutline
			nameLbl.TextSize = 16
			nameLbl.TextTruncate = Enum.TextTruncate.AtEnd
			nameLbl.TextXAlignment = Enum.TextXAlignment.Left
			nameLbl.Parent = card

			if stInfo.id ~= "Normal" then
				local sizeTag = Instance.new("TextLabel")
				sizeTag.Position = UDim2.fromOffset(82, 30)
				sizeTag.Size = UDim2.fromOffset(72, 18)
				sizeTag.BackgroundColor3 = stInfo.color
				sizeTag.BorderSizePixel = 0
				sizeTag.Text = stInfo.label
				sizeTag.TextSize = 11
				styleBoldText(sizeTag, Enum.Font.FredokaOne)
				sizeTag.Parent = card
				addCorner(sizeTag, 6)
				addStroke(sizeTag, 1.5)
			end

			local rateLbl = Instance.new("TextLabel")
			rateLbl.BackgroundTransparency = 1
			rateLbl.Position = UDim2.fromOffset(if stInfo.id ~= "Normal" then 158 else 82, 29)
			rateLbl.Size = UDim2.new(1, -166, 0, 20)
			rateLbl.Font = Enum.Font.SourceSansBold
			rateLbl.Text = "+" .. formatPhpPerSec(inst.phpPerSec)
			rateLbl.TextColor3 = C.LeafGreen
			rateLbl.TextSize = 15
			rateLbl.TextXAlignment = Enum.TextXAlignment.Left
			rateLbl.Parent = card

			local pickBtn = Instance.new("TextButton")
			pickBtn.AnchorPoint = Vector2.new(0, 1)
			pickBtn.Position = UDim2.new(0, 82, 1, -8)
			pickBtn.Size = UDim2.new(0.5, -48, 0, 30)
			pickBtn.BackgroundColor3 = if isEquipped then PALETTE.BlueDrawer else C.LeafGreen
			pickBtn.BorderSizePixel = 0
			pickBtn.AutoButtonColor = true
			pickBtn.Text = if isEquipped then "PICK UP" else "ROAM"
			pickBtn.TextSize = 13
			styleBoldText(pickBtn, Enum.Font.FredokaOne)
			pickBtn.Parent = card
			addCorner(pickBtn, 9)
			addStroke(pickBtn, 2)
			attachButtonBounce(pickBtn)

			local sellBtn = Instance.new("TextButton")
			sellBtn.AnchorPoint = Vector2.new(1, 1)
			sellBtn.Position = UDim2.new(1, -8, 1, -8)
			sellBtn.Size = UDim2.new(0.5, -48, 0, 30)
			sellBtn.BackgroundColor3 = C.FiestaRed
			sellBtn.BorderSizePixel = 0
			sellBtn.AutoButtonColor = true
			sellBtn.Text = "SELL"
			sellBtn.TextSize = 13
			styleBoldText(sellBtn, Enum.Font.FredokaOne)
			sellBtn.Parent = card
			addCorner(sellBtn, 9)
			addStroke(sellBtn, 2)
			attachButtonBounce(sellBtn)

			local uidCopy = inst.uid
			pickBtn.MouseButton1Click:Connect(function()
				if globalHandlers.pickUpTrophy then
					globalHandlers.pickUpTrophy(uidCopy)
				end
			end)
			sellBtn.MouseButton1Click:Connect(function()
				if globalHandlers.sellTrophy then
					globalHandlers.sellTrophy(uidCopy)
				end
			end)
		end

		if animateStagger then
			staggerRevealChildren(rightDrawer.list, 8, 0.024)
		end
	end

	local function refreshIndexPreview(trophyId: string?, biome: any)
		indexUI.selectedTrophyId = trophyId
		if not trophyId then
			return
		end
		local trophyDef = GameConfig.getTrophy(trophyId)
		local unlocked = isTrophyDiscovered(trophyId)
		local rColor = if trophyDef then getRarityColor(trophyDef.rarity) else C.SkyBlue
		local rLabel = if trophyDef then getRarityLabel(trophyDef.rarity) else "COMMON"

		indexUI.previewRarityLbl.Text = rLabel
		indexUI.previewRarityLbl.BackgroundColor3 = rColor
		local mLabel, mColor = getMoveStyleBadge(if trophyDef then (trophyDef :: any).moveStyle else nil)
		indexUI.previewMoveStyleLbl.Text = mLabel
		indexUI.previewMoveStyleLbl.BackgroundColor3 = if unlocked then mColor else mColor:Lerp(PALETTE.DarkPill, 0.45)
		indexUI.previewNameLbl.Text = if unlocked and trophyDef then trophyDef.name else "???"
		indexUI.previewBiomeLbl.Text = if biome then biome.name else "Barangay"

		local rateSec = 0
		if trophyDef then
			local tAny = trophyDef :: any
			rateSec = tAny.basePhpPerSec or math.max(1, math.floor((trophyDef.basePhpPerMin or 60) / 60))
		end
		indexUI.previewRateLbl.Text = if unlocked then ("+" .. formatPhpPerSec(rateSec)) else "LOCKED"
		indexUI.previewRateLbl.TextColor3 = if unlocked then C.LeafGreen else PALETTE.MutedBtn

		indexUI.previewViewport.container.BackgroundColor3 = if unlocked
			then rColor:Lerp(Color3.fromRGB(246, 242, 234), 0.72)
			else rColor:Lerp(Color3.fromRGB(62, 68, 86), 0.74)
		indexUI.previewViewport.stroke.Color = if unlocked then rColor else rColor:Lerp(C.White, 0.16)
		indexUI.previewShimmer = applyRarityShimmer(
			indexUI.previewViewport.stroke,
			if trophyDef then trophyDef.rarity else nil,
			nil,
			hudState.shimmerAngle
		)
		indexUI.previewHalo.BackgroundColor3 = rColor:Lerp(Color3.fromRGB(220, 228, 244), 0.55)
		indexUI.previewHalo.Visible = not unlocked

		if trophyDef then
			local okM, mdl = pcall(GameConfig.buildTrophyModel, trophyId, "Normal", 1)
			if okM and typeof(mdl) == "Instance" and mdl:IsA("Model") then
				mountPreviewModel(indexUI.previewViewport, mdl, unlocked, hudState.modalSpinAngle)
			end
		end
	end

	local function refreshTabbedIndex()
		local allBiomes = getBiomeList()
		local totalDiscovered = 0
		for _, tid in ipairs(GameConfig.TrophyOrder) do
			if isTrophyDiscovered(tid) then
				totalDiscovered += 1
			end
		end
		indexUI.foundPill.Text = string.format("%d/%d FOUND", totalDiscovered, #GameConfig.TrophyOrder)

		for tName, btn in pairs(indexUI.tabBtns) do
			local active = (tName == indexUI.activeTab)
			btn.BackgroundColor3 = if active then C.SunYellow else C.White
			btn.TextColor3 = if active then C.White else C.DarkOutline
		end

		-- Filter biomes for active tab
		local tabBiomes: { any } = {}
		for _, b in ipairs(allBiomes) do
			if (b.tab or "World") == indexUI.activeTab then
				table.insert(tabBiomes, b)
			end
		end
		if #tabBiomes == 0 then
			tabBiomes = allBiomes
		end

		-- Ensure selectedBiomeId is in tabBiomes
		local selectedBiome: any = nil
		for _, b in ipairs(tabBiomes) do
			if b.id == indexUI.selectedBiomeId then
				selectedBiome = b
				break
			end
		end
		if not selectedBiome and #tabBiomes > 0 then
			selectedBiome = tabBiomes[1]
			indexUI.selectedBiomeId = selectedBiome.id
		end

		-- Rebuild left biome list
		for _, child in ipairs(indexUI.biomeList:GetChildren()) do
			if child:IsA("GuiObject") then
				child:Destroy()
			end
		end
		for idx, b in ipairs(tabBiomes) do
			local tids: { string } = b.trophyIds or {}
			local foundInBiome = 0
			for _, tid in ipairs(tids) do
				if isTrophyDiscovered(tid) then
					foundInBiome += 1
				end
			end
			local pct = if #tids > 0 then math.floor((foundInBiome / #tids) * 100 + 0.5) else 0
			local isSel = (selectedBiome ~= nil and b.id == selectedBiome.id)

			local bColor = b.color or C.LeafGreen
			local bAccent = b.accentColor or C.SunYellow

			local bBtn = Instance.new("TextButton")
			bBtn.Size = UDim2.new(1, -2, 0, 58)
			bBtn.BackgroundColor3 = if isSel then bColor else C.White
			bBtn.BorderSizePixel = 0
			bBtn.AutoButtonColor = true
			bBtn.Text = ""
			bBtn.LayoutOrder = idx
			bBtn.Parent = indexUI.biomeList
			addCorner(bBtn, 11)
			addStroke(bBtn, if isSel then 3 else 2, if isSel then C.SunYellow else bColor)
			attachButtonJuice(bBtn)

			createBiomePreviewTile(bBtn, bColor, bAccent)

			local bName = Instance.new("TextLabel")
			bName.BackgroundTransparency = 1
			bName.Position = UDim2.fromOffset(52, 6)
			bName.Size = UDim2.new(1, -56, 0, 20)
			bName.Font = Enum.Font.FredokaOne
			bName.Text = b.name or tostring(b.id)
			bName.TextColor3 = if isSel then C.White else C.DarkOutline
			bName.TextStrokeTransparency = if isSel then 0.1 else 1
			bName.TextSize = 13
			bName.TextTruncate = Enum.TextTruncate.AtEnd
			bName.TextXAlignment = Enum.TextXAlignment.Left
			bName.Parent = bBtn

			local bPct = Instance.new("TextLabel")
			bPct.BackgroundTransparency = 1
			bPct.Position = UDim2.fromOffset(52, 29)
			bPct.Size = UDim2.fromOffset(42, 19)
			bPct.Font = Enum.Font.SourceSansBold
			bPct.Text = string.format("%d%%", pct)
			bPct.TextColor3 = if isSel then C.SunYellow else Color3.fromRGB(96, 86, 78)
			bPct.TextStrokeTransparency = if isSel then 0.15 else 1
			bPct.TextSize = 12
			bPct.TextXAlignment = Enum.TextXAlignment.Left
			bPct.Parent = bBtn

			local bCountPill = Instance.new("TextLabel")
			bCountPill.AnchorPoint = Vector2.new(1, 0)
			bCountPill.Position = UDim2.new(1, -6, 0, 29)
			bCountPill.Size = UDim2.fromOffset(44, 19)
			bCountPill.BackgroundColor3 = if isSel then PALETTE.DarkPill else bColor:Lerp(PALETTE.DarkPill, 0.65)
			bCountPill.BorderSizePixel = 0
			bCountPill.Text = string.format("%d/%d", foundInBiome, #tids)
			bCountPill.TextSize = 11
			styleBoldText(bCountPill, Enum.Font.SourceSansBold)
			bCountPill.TextColor3 = if foundInBiome >= #tids and #tids > 0 then PALETTE.GreenText else C.White
			bCountPill.Parent = bBtn
			addCorner(bCountPill, 6)
			addStroke(bCountPill, 1.4, if isSel then C.SunYellow else C.DarkOutline)

			bBtn.MouseButton1Click:Connect(function()
				indexUI.selectedBiomeId = b.id
				indexUI.selectedTrophyId = nil
				refreshTabbedIndex()
			end)
		end

		-- Rebuild center 4x2 item grid for selectedBiome
		for _, child in ipairs(indexUI.itemGrid:GetChildren()) do
			if child:IsA("GuiObject") then
				child:Destroy()
			end
		end
		table.clear(indexUI.gridPreviews)
		table.clear(indexUI.gridShimmers)

		local biomeTids: { string } = if selectedBiome and selectedBiome.trophyIds then selectedBiome.trophyIds else {}
		local biomeFound = 0
		for idx, tid in ipairs(biomeTids) do
			local trophyDef = GameConfig.getTrophy(tid)
			local unlocked = isTrophyDiscovered(tid)
			if unlocked then
				biomeFound += 1
			end
			local rColor = if trophyDef then getRarityColor(trophyDef.rarity) else C.SkyBlue
			local rLabel = if trophyDef then getRarityLabel(trophyDef.rarity) else "COMMON"

			local card = Instance.new("TextButton")
			card.Name = "IdxCard_" .. tid
			card.BackgroundColor3 = if unlocked then C.White else Color3.fromRGB(36, 40, 52)
			card.BorderSizePixel = 0
			card.AutoButtonColor = true
			card.Text = ""
			card.LayoutOrder = idx
			card.Parent = indexUI.itemGrid
			addCorner(card, 12)
			attachButtonJuice(card)
			local cardStroke = addStroke(
				card,
				if unlocked then 2.6 else 2.2,
				if unlocked then rColor else rColor:Lerp(Color3.fromRGB(96, 104, 124), 0.35)
			)
			if trophyDef then
				applyRarityShimmer(cardStroke, trophyDef.rarity, indexUI.gridShimmers, (idx - 1) * 32)
			end

			local rPill = Instance.new("TextLabel")
			rPill.Position = UDim2.fromOffset(5, 5)
			rPill.Size = UDim2.new(1, -10, 0, 16)
			rPill.BackgroundColor3 = if unlocked then rColor else rColor:Lerp(Color3.fromRGB(32, 36, 48), 0.45)
			rPill.BorderSizePixel = 0
			rPill.Text = rLabel
			rPill.TextSize = 10
			styleBoldText(rPill, Enum.Font.SourceSansBold)
			rPill.Parent = card
			addCorner(rPill, 5)

			local pView = createViewportPreview(
				card,
				UDim2.new(1, -12, 0, 82),
				UDim2.new(0.5, 0, 0, 24),
				Vector2.new(0.5, 0),
				if unlocked
					then rColor:Lerp(Color3.fromRGB(246, 242, 234), 0.76)
					else rColor:Lerp(Color3.fromRGB(62, 68, 86), 0.74),
				if unlocked then rColor else rColor:Lerp(C.White, 0.16),
				9,
				(idx - 1) * 0.45
			)
			if not unlocked then
				createSilhouetteHalo(pView.container, rColor, true)
			end
			if trophyDef then
				applyRarityShimmer(pView.stroke, trophyDef.rarity, indexUI.gridShimmers, (idx - 1) * 32 + 16)
			end
			if trophyDef then
				local okM, mdl = pcall(GameConfig.buildTrophyModel, tid, "Normal", 1)
				if okM and typeof(mdl) == "Instance" and mdl:IsA("Model") then
					mountPreviewModel(pView, mdl, unlocked, hudState.modalSpinAngle)
				end
			end
			table.insert(indexUI.gridPreviews, pView)

			local nLbl = Instance.new("TextLabel")
			nLbl.BackgroundTransparency = 1
			nLbl.AnchorPoint = Vector2.new(0.5, 1)
			nLbl.Position = UDim2.new(0.5, 0, 1, -4)
			nLbl.Size = UDim2.new(1, -8, 0, 24)
			nLbl.Font = Enum.Font.FredokaOne
			nLbl.Text = if unlocked and trophyDef then trophyDef.name else "???"
			nLbl.TextColor3 = if unlocked then C.DarkOutline else rColor:Lerp(Color3.fromRGB(224, 228, 240), 0.55)
			nLbl.TextStrokeTransparency = if unlocked then 1 else 0.25
			nLbl.TextSize = if unlocked then 12 else 13
			nLbl.TextTruncate = Enum.TextTruncate.AtEnd
			nLbl.Parent = card

			card.MouseButton1Click:Connect(function()
				refreshIndexPreview(tid, selectedBiome)
			end)
		end

		-- Update right-hand Preview & Trail Reward panel
		local firstTid = indexUI.selectedTrophyId
		if not firstTid or not table.find(biomeTids, firstTid) then
			firstTid = biomeTids[1]
		end
		refreshIndexPreview(firstTid, selectedBiome)

		if selectedBiome then
			local trailId = selectedBiome.trailId or selectedBiome.id
			local trailUnlocked = (hudState.latestUnlockedTrails[trailId] == true)
				or (#biomeTids > 0 and biomeFound >= #biomeTids)
			local trailEquipped = (hudState.latestEquippedTrailId == trailId)
			local rawTrailName = selectedBiome.trailName or (selectedBiome.name .. " Trail")
			local cleanTrailName = string.gsub(rawTrailName, "%s*%+%d+%%$", "")
			local bonusPct = math.floor(((selectedBiome.trailBonus or 0.02) * 100) + 0.5)
			local trailColor = selectedBiome.trailColor or selectedBiome.color or C.SunYellow

			indexUI.trailNameLbl.Text = cleanTrailName
			indexUI.trailBonusLbl.Text = string.format("+%d%% Php/s", bonusPct)
			indexUI.trailSwatch.BackgroundColor3 = trailColor
			indexUI.trailRibbonStripe.BackgroundColor3 = selectedBiome.accentColor or C.White
			indexUI.trailBoxStroke.Color = if trailUnlocked then trailColor else C.SunYellow
			if trailEquipped then
				indexUI.trailBtn.Text = "EQUIPPED"
				indexUI.trailBtn.BackgroundColor3 = C.SkyBlue
			elseif trailUnlocked then
				indexUI.trailBtn.Text = "EQUIP TRAIL"
				indexUI.trailBtn.BackgroundColor3 = C.LeafGreen
			else
				indexUI.trailBtn.Text = string.format("LOCKED (%d/%d)", biomeFound, #biomeTids)
				indexUI.trailBtn.BackgroundColor3 = PALETTE.MutedBtn
			end
		end
	end

	for tabName, btn in pairs(indexUI.tabBtns) do
		btn.MouseButton1Click:Connect(function()
			indexUI.activeTab = tabName
			indexUI.selectedBiomeId = nil
			indexUI.selectedTrophyId = nil
			refreshTabbedIndex()
		end)
	end

	indexUI.trailBtn.MouseButton1Click:Connect(function()
		if indexUI.selectedBiomeId and globalHandlers.equipTrail then
			globalHandlers.equipTrail(indexUI.selectedBiomeId)
		end
	end)

	local function refreshGearShop()
		for _, card in ipairs(gearShopUI.cards) do
			local isOwned = hudState.latestOwnedGear[card.gearId] == true or card.cost <= 0
			local isEquipped = hudState.latestEquippedGearId == card.gearId
			if isEquipped then
				card.actionBtn.Text = "EQUIPPED"
				card.actionBtn.BackgroundColor3 = C.SkyBlue
			elseif isOwned then
				card.actionBtn.Text = "EQUIP"
				card.actionBtn.BackgroundColor3 = C.SunYellow
			else
				card.actionBtn.Text = formatPhp(card.cost)
				card.actionBtn.BackgroundColor3 = if hudState.latestBarya >= card.cost
					then C.LeafGreen
					else PALETTE.MutedBtn
			end
		end
	end

	for _, card in ipairs(gearShopUI.cards) do
		card.actionBtn.MouseButton1Click:Connect(function()
			local isOwned = hudState.latestOwnedGear[card.gearId] == true or card.cost <= 0
			if isOwned then
				if globalHandlers.equipGear then
					globalHandlers.equipGear(card.gearId)
				end
			else
				if globalHandlers.buyGear then
					globalHandlers.buyGear(card.gearId)
				end
			end
		end)
	end

	local function refreshHotbar()
		-- Slot 1: Equipped Launcher
		local gearDef = if type(CfgAny.getGear) == "function" then CfgAny.getGear(hudState.latestEquippedGearId) else nil
		local slot1 = hotbarUI.slots[1]
		slot1.titleLbl.Text = if gearDef then gearDef.name else "TIRADOR"
		slot1.subLbl.Text = "LAUNCHER"
		slot1.subLbl.TextColor3 = C.SunYellow

		-- Slots 2..5: Top unequipped trophies (fallback to top owned instances)
		local unequipped: { TrophyInstance } = {}
		local fallbackAll: { TrophyInstance } = {}
		for _, inst in ipairs(hudState.latestTrophyInstances) do
			table.insert(fallbackAll, inst)
			if inst.equippedSlot == nil then
				table.insert(unequipped, inst)
			end
		end
		local pool = if #unequipped > 0 then unequipped else fallbackAll
		table.sort(pool, function(a: TrophyInstance, b: TrophyInstance): boolean
			return a.phpPerSec > b.phpPerSec
		end)

		for sIdx = 2, 5 do
			local slotW = hotbarUI.slots[sIdx]
			local inst = pool[sIdx - 1]
			if inst then
				local tDef = GameConfig.getTrophy(inst.trophyId)
				slotW.titleLbl.Text = if tDef then tDef.name else inst.trophyId
				slotW.subLbl.Text = formatPhpPerSec(inst.phpPerSec)
				slotW.subLbl.TextColor3 = PALETTE.GreenText
			else
				slotW.titleLbl.Text = "-"
				slotW.subLbl.Text = ""
			end
		end
	end

	local function applyHotbarSelection(slot: number)
		local clamped = math.clamp(math.floor(slot), 0, 5)
		hotbarUI.selectedSlot = clamped
		for i, slotW in ipairs(hotbarUI.slots) do
			local selected = (i == clamped)
			slotW.stroke.Thickness = if selected then 3.4 else 2.2
			slotW.stroke.Color = if selected then C.SunYellow else C.DarkOutline
			slotW.keyLbl.BackgroundColor3 = if selected then C.SunYellow else Color3.fromRGB(56, 62, 80)
			if selected then
				popWidget(slotW.btn, 0.9)
			end
		end
	end

	local function refreshUnlockBanner(alerts: { UnlockAlertEntry }?)
		if not alerts or #alerts == 0 then
			unlockBannerUI.activeAlert = nil
			unlockBannerUI.frame.Visible = false
			return
		end
		local top = alerts[1]
		local key = tostring(top.kind) .. ":" .. tostring(top.targetId)
		if unlockBannerUI.dismissedKey == key then
			unlockBannerUI.frame.Visible = false
			return
		end
		unlockBannerUI.activeAlert = top
		local defaultTitle = if top.kind == "Dummy"
			then "NEW DUMMY UNLOCKED!"
			elseif top.kind == "PenSlots" then "NEW PEN SIZE UNLOCKED!"
			else "NEW GEAR UNLOCKED!"
		unlockBannerUI.titleLbl.Text = top.title or defaultTitle
		unlockBannerUI.buyBtn.Text = if top.cost and top.cost > 0 then ("BUY " .. formatPhp(top.cost)) else "BUY"
		if not unlockBannerUI.frame.Visible then
			unlockBannerUI.frame.Visible = true
			popWidget(unlockBannerUI.frame, 0.82)
		end
	end

	unlockBannerUI.buyBtn.MouseButton1Click:Connect(function()
		local alert = unlockBannerUI.activeAlert
		if alert and globalHandlers.unlockBannerBuy then
			globalHandlers.unlockBannerBuy(alert.kind, alert.targetId)
		end
	end)

	unlockBannerUI.dismissBtn.MouseButton1Click:Connect(function()
		local alert = unlockBannerUI.activeAlert
		if alert then
			unlockBannerUI.dismissedKey = tostring(alert.kind) .. ":" .. tostring(alert.targetId)
		end
		unlockBannerUI.frame.Visible = false
	end)

	local function refreshProgressionVisuals()
		for _, progId in ipairs(GameConfig.GameProgressionOrder) do
			local progDef = GameConfig.GameProgression[progId]
			local isUnlocked = hudState.latestUnlockedGames[progId] == true or progDef.unlockCost <= 0
			local prevDef = if progDef.prevGameId then GameConfig.getGameProgression(progDef.prevGameId) else nil
			local prevUnlocked = (progDef.prevGameId == nil)
				or (hudState.latestUnlockedGames[progDef.prevGameId] == true)
				or (prevDef ~= nil and prevDef.unlockCost <= 0)
			local statEntry = hudState.latestGameStats[progId]
			local tierLevel = if statEntry and statEntry.level then math.clamp(statEntry.level, 1, #progDef.tiers) else 1
			local statVal = if statEntry and statEntry.statValue then statEntry.statValue else 0

			local gWidgets = gamesUI.cards[progId]
			if gWidgets then
				gWidgets.starBadge.Text = string.format("★%d %s", tierLevel, progDef.statName)
				if isUnlocked then
					gWidgets.card.BackgroundColor3 = C.White
					gWidgets.cardStroke.Color = progDef.accentColor
					gWidgets.statusLbl.Text = progDef.subtitle
					gWidgets.playBtn.Visible = true
					gWidgets.playBtn.Active = true
					gWidgets.playBtn.AutoButtonColor = true
					gWidgets.playBtn.Text = "PLAY"
					gWidgets.teleportBtn.Visible = true
					gWidgets.teleportBtn.Active = true
					gWidgets.teleportBtn.AutoButtonColor = true
					gWidgets.unlockBtn.Visible = false
					gWidgets.unlockBtn.Active = false
				else
					gWidgets.card.BackgroundColor3 = PALETTE.CardLocked
					gWidgets.cardStroke.Color = PALETTE.MutedBtn
					gWidgets.playBtn.Visible = false
					gWidgets.playBtn.Active = false
					gWidgets.teleportBtn.Visible = false
					gWidgets.teleportBtn.Active = false
					gWidgets.unlockBtn.Visible = true
					if prevUnlocked then
						gWidgets.statusLbl.Text = progDef.prevMilestoneLabel or "Ready to unlock!"
						gWidgets.unlockBtn.Active = true
						gWidgets.unlockBtn.AutoButtonColor = true
						gWidgets.unlockBtn.Text = "UNLOCK (" .. formatPhp(progDef.unlockCost) .. ")"
						gWidgets.unlockBtn.BackgroundColor3 = if hudState.latestBarya >= progDef.unlockCost
							then C.SunYellow
							else PALETTE.MutedBtn
					else
						local prevTitle = if prevDef then prevDef.title else (progDef.prevGameId or "previous game")
						gWidgets.statusLbl.Text = "LOCKED (Unlock " .. prevTitle .. " first)"
						gWidgets.unlockBtn.Active = false
						gWidgets.unlockBtn.AutoButtonColor = false
						gWidgets.unlockBtn.Text = "LOCKED"
						gWidgets.unlockBtn.BackgroundColor3 = PALETTE.MutedBtn
					end
				end
			end

			local sWidgets = statsUI.rows[progId]
			if sWidgets then
				local resolvedCur, resolvedNext = GameConfig.getGameStatTier(progId, statVal)
				local curTier = resolvedCur or progDef.tiers[tierLevel] or progDef.tiers[1]
				local bonusPct = math.floor(((curTier.mult - 1) * 100) + 0.5)
				local curTierAny = curTier :: any
				local reachText = if type(curTierAny.reachLabel) == "string" and curTierAny.reachLabel ~= ""
					then curTierAny.reachLabel
					elseif statEntry and type(statEntry.reachLabel) == "string" and statEntry.reachLabel ~= "" then statEntry.reachLabel
					elseif type(curTierAny.reachMult) == "number" and curTierAny.reachMult > 1 then string.format(
						"+%d%% Reach",
						math.floor(((curTierAny.reachMult - 1) * 100) + 0.5)
					)
					else "Base Reach (1.0x)"
				sWidgets.tierBadge.Text = string.format("★%d/%d %s", curTier.level, #progDef.tiers, curTier.label)
				sWidgets.multBadge.Text = string.format("+%d%% MULT", bonusPct)
				sWidgets.reachBadge.Text = "REACH: " .. reachText
				sWidgets.statValueLbl.Text = string.format("%s: %s", progDef.statName, formatNum(statVal))
				if resolvedNext then
					local span = math.max(1, resolvedNext.requiredStat - curTier.requiredStat)
					local frac = math.clamp((statVal - curTier.requiredStat) / span, 0, 1)
					sWidgets.barFill.Size = UDim2.fromScale(frac, 1)
					sWidgets.nextLbl.Text = string.format(
						"NEXT: ★%d %s (%s %s)",
						resolvedNext.level,
						resolvedNext.label,
						formatNum(resolvedNext.requiredStat),
						progDef.statName
					)
				else
					sWidgets.barFill.Size = UDim2.fromScale(1, 1)
					sWidgets.nextLbl.Text = string.format("MAX TIER MASTERED! (%.1fx)", curTier.mult)
				end
			end
		end

		for wpId, wpEntry in pairs(mapUI.waypoints) do
			local progDef = GameConfig.getGameProgression(wpId)
			if progDef then
				local unlocked = hudState.latestUnlockedGames[wpId] == true or progDef.unlockCost <= 0
				wpEntry.isLocked = not unlocked
				if unlocked then
					wpEntry.btn.BackgroundColor3 = wpEntry.accentColor
					wpEntry.btn.AutoButtonColor = true
					wpEntry.titleLbl.TextTransparency = 0
					wpEntry.subLbl.Text = wpEntry.subtitle
					wpEntry.lockBadge.Visible = false
				else
					wpEntry.btn.BackgroundColor3 = PALETTE.MutedBtn
					wpEntry.btn.AutoButtonColor = false
					wpEntry.titleLbl.TextTransparency = 0.25
					wpEntry.subLbl.Text = "Unlock in GAMES first!"
					wpEntry.lockBadge.Visible = true
				end
			end
		end
	end

	-- =========================================================================
	-- MODAL OPEN/CLOSE & ONBOARDING HELPERS
	-- =========================================================================
	local function dismissOnboarding(fade: boolean)
		if hudState.onboardingDismissed then
			return
		end
		hudState.onboardingDismissed = true
		hudState.onboardingSerial += 1
		local mySerial = hudState.onboardingSerial
		if fade and promptsUI.onboardingPill.Visible then
			local fadeInfo = TweenInfo.new(0.55, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
			TweenService:Create(promptsUI.onboardingPill, fadeInfo, { BackgroundTransparency = 1, TextTransparency = 1 }):Play()
			task.delay(0.58, function()
				if hudState.onboardingSerial == mySerial then
					promptsUI.onboardingPill.Visible = false
				end
			end)
		else
			promptsUI.onboardingPill.Visible = false
		end
	end

	local function openModal(frame: Frame, isOpen: boolean, onBeforeOpen: (() -> ())?)
		local isDrawer = (frame == rightDrawer.drawer)
		local scaleObj: UIScale? = if frame == indexUI.modal
			then indexUI.modalScale
			elseif frame == gearShopUI.modal then gearShopUI.modalScale
			elseif frame == gamesUI.modal then gamesUI.modalScale
			elseif frame == detailsUI.modal then detailsUI.modalScale
			elseif isDrawer then rightDrawer.drawerScale
			else nil
		if isOpen then
			dismissOnboarding(false)
			if hudState.onboardingBannerVisible then
				applyOnboardingBannerState(false, nil, nil, false)
				if globalHandlers.onboardingSkip then
					globalHandlers.onboardingSkip()
				end
			end
			closeAllModals()
			if onBeforeOpen then
				onBeforeOpen()
			end
			animateModalOpen(frame, scaleObj, isDrawer)
			startModalSpin()
		else
			animateModalClose(frame, scaleObj, isDrawer, function()
				if not anySpinModalOpen() then
					stopModalSpin()
				end
			end)
		end
	end

	local function stopOnboardingAnim()
		if hudState.onboardingAnimConn then
			hudState.onboardingAnimConn:Disconnect()
			hudState.onboardingAnimConn = nil
		end
		onboardingUI.chevron.Position = UDim2.new(0.24, 0, 0, 2)
		for _, stroke in ipairs(topRight.highlightStrokes) do
			stroke.Color = C.DarkOutline
			stroke.Thickness = 2.6
		end
	end

	local function applyOnboardingBannerState(
		visible: boolean,
		title: string?,
		subtitle: string?,
		highlightTopRight: boolean?
	)
		hudState.onboardingBannerVisible = visible
		hudState.onboardingHighlightTopRight = highlightTopRight == true
		if visible then
			if title then
				onboardingUI.titleLbl.Text = title
			end
			if subtitle then
				onboardingUI.subtitleLbl.Text = subtitle
			end
			onboardingUI.banner.Visible = not hudState.inActivityMode
			if onboardingUI.banner.Visible then
				popWidget(onboardingUI.banner, 0.88)
			end
			if not hudState.onboardingAnimConn then
				hudState.onboardingAnimTime = 0
				hudState.onboardingAnimConn = RunService.RenderStepped:Connect(function(dt: number)
					if not hudState.onboardingBannerVisible then
						stopOnboardingAnim()
						return
					end
					hudState.onboardingAnimTime += dt
					local wave = math.sin(hudState.onboardingAnimTime * 7.2)
					onboardingUI.chevron.Position = UDim2.new(0.24, 0, 0, 2 - math.abs(wave) * 6)
					if hudState.onboardingHighlightTopRight and not hudState.inActivityMode then
						local pulse = (math.sin(hudState.onboardingAnimTime * 6.0) + 1) * 0.5
						local glowColor = C.DarkOutline:Lerp(C.SunYellow, 0.35 + pulse * 0.65)
						local thickness = 2.6 + pulse * 1.1
						for _, stroke in ipairs(topRight.highlightStrokes) do
							stroke.Color = glowColor
							stroke.Thickness = thickness
						end
					else
						for _, stroke in ipairs(topRight.highlightStrokes) do
							stroke.Color = C.DarkOutline
							stroke.Thickness = 2.6
						end
					end
				end)
			end
		else
			onboardingUI.banner.Visible = false
			stopOnboardingAnim()
		end
	end

	onboardingUI.skipBtn.MouseButton1Click:Connect(function()
		applyOnboardingBannerState(false, nil, nil, false)
		if globalHandlers.onboardingSkip then
			globalHandlers.onboardingSkip()
		end
	end)

	local function syncCornerVisibility()
		local showMain = not hudState.inActivityMode
		leftHud.container.Visible = showMain
		topRight.bar.Visible = showMain
		topRight.tempQaBtn.Visible = showMain
		rightDrawer.toggleBtn.Visible = showMain
		hotbarUI.bar.Visible = showMain
		onboardingUI.banner.Visible = showMain and hudState.onboardingBannerVisible
	end

	-- Wire all HUD buttons
	leftHud.shopBtn.MouseButton1Click:Connect(function()
		local isOpen = gearShopUI.modal.Visible and not MODAL_MOTION.Closing[gearShopUI.modal]
		openModal(gearShopUI.modal, not isOpen, refreshGearShop)
	end)
	gearShopUI.closeBtn.MouseButton1Click:Connect(function()
		openModal(gearShopUI.modal, false)
	end)

	leftHud.indexBtn.MouseButton1Click:Connect(function()
		local isOpen = indexUI.modal.Visible and not MODAL_MOTION.Closing[indexUI.modal]
		openModal(indexUI.modal, not isOpen, refreshTabbedIndex)
	end)
	indexUI.closeBtn.MouseButton1Click:Connect(function()
		openModal(indexUI.modal, false)
	end)

	leftHud.mapBtn.MouseButton1Click:Connect(function()
		local isOpen = mapUI.modal.Visible and not MODAL_MOTION.Closing[mapUI.modal]
		openModal(mapUI.modal, not isOpen, refreshProgressionVisuals)
	end)
	mapUI.closeBtn.MouseButton1Click:Connect(function()
		openModal(mapUI.modal, false)
	end)

	leftHud.gamesBtn.MouseButton1Click:Connect(function()
		local isOpen = gamesUI.modal.Visible and not MODAL_MOTION.Closing[gamesUI.modal]
		openModal(gamesUI.modal, not isOpen, refreshProgressionVisuals)
	end)
	topRight.gamesBtn.MouseButton1Click:Connect(function()
		local isOpen = gamesUI.modal.Visible and not MODAL_MOTION.Closing[gamesUI.modal]
		openModal(gamesUI.modal, not isOpen, refreshProgressionVisuals)
	end)
	gamesUI.closeBtn.MouseButton1Click:Connect(function()
		openModal(gamesUI.modal, false)
	end)

	topRight.statsBtn.MouseButton1Click:Connect(function()
		local isOpen = statsUI.modal.Visible and not MODAL_MOTION.Closing[statsUI.modal]
		openModal(statsUI.modal, not isOpen, refreshProgressionVisuals)
	end)
	statsUI.closeBtn.MouseButton1Click:Connect(function()
		openModal(statsUI.modal, false)
	end)

	rightDrawer.toggleBtn.MouseButton1Click:Connect(function()
		local isOpen = rightDrawer.drawer.Visible and not MODAL_MOTION.Closing[rightDrawer.drawer]
		openModal(rightDrawer.drawer, not isOpen, function()
			refreshRightDrawer(true)
		end)
	end)
	rightDrawer.closeBtn.MouseButton1Click:Connect(function()
		openModal(rightDrawer.drawer, false)
	end)

	gachaUI.closeBtn.MouseButton1Click:Connect(function()
		openModal(gachaUI.modal, false)
	end)

	local function refreshDetailsModal(animateStagger: boolean?)
		populateDetailsOddsTable(detailsUI, hudState.latestEquippedGearId, animateStagger)
	end

	rangeOverlayUI.detailsBtn.MouseButton1Click:Connect(function()
		local isOpen = detailsUI.modal.Visible and not MODAL_MOTION.Closing[detailsUI.modal]
		openModal(detailsUI.modal, not isOpen, function()
			refreshDetailsModal(true)
		end)
	end)
	gachaUI.detailsBtn.MouseButton1Click:Connect(function()
		openModal(detailsUI.modal, true, function()
			refreshDetailsModal(true)
		end)
	end)
	gearShopUI.detailsBtn.MouseButton1Click:Connect(function()
		openModal(detailsUI.modal, true, function()
			refreshDetailsModal(true)
		end)
	end)
	detailsUI.closeBtn.MouseButton1Click:Connect(function()
		openModal(detailsUI.modal, false)
	end)

	topRight.plazaBtn.MouseButton1Click:Connect(function()
		closeAllModals()
		if callbacks.plaza then
			callbacks.plaza()
		end
	end)
	topRight.homeBtn.MouseButton1Click:Connect(function()
		closeAllModals()
		if callbacks.home then
			callbacks.home()
		end
	end)

	local function triggerMinigameAction()
		local now = os.clock()
		if now - hudState.lastMinigameActionAt < 0.08 then
			return
		end
		hudState.lastMinigameActionAt = now
		if callbacks.action then
			callbacks.action()
		end
	end
	mgUI.actionBtn.MouseButton1Down:Connect(triggerMinigameAction)
	mgUI.actionBtn.Activated:Connect(triggerMinigameAction)
	mgUI.exitBtn.MouseButton1Click:Connect(function()
		if callbacks.exit then
			callbacks.exit()
		end
	end)
	trainUI.leaveBtn.MouseButton1Click:Connect(function()
		if globalHandlers.trainLeave then
			globalHandlers.trainLeave()
		elseif callbacks.leaveTraining then
			callbacks.leaveTraining()
		end
	end)
	trainUI.bonusBtn.MouseButton1Click:Connect(function()
		trainUI.bonusBtn.Visible = false
		if callbacks.trainingBonus then
			callbacks.trainingBonus()
		end
	end)
	promptsUI.quickPlayBtn.MouseButton1Click:Connect(function()
		if callbacks.quickPlay then
			callbacks.quickPlay()
		end
	end)
	promptsUI.onboardingPill.MouseButton1Click:Connect(function()
		dismissOnboarding(false)
	end)

	-- =========================================================================
	-- 4-BEAT HATCH REVEAL OVERLAY LOGIC
	-- =========================================================================
	local function showHatchBeat4(result: HatchRevealPayload)
		hatchUI.starburst.Visible = false
		hatchUI.speedLines.Visible = false
		hatchUI.diceStage.Visible = false
		hatchUI.palayokStage.Visible = false
		hatchUI.skipBtn.Visible = false

		local rColor = getRarityColor(result.rarity)
		local stInfo = getSizeTierInfo(result.sizeTier)
		local trophyDef = GameConfig.getTrophy(result.trophyId)
		hudState.hatchIsColossal = (string.upper(stInfo.id) == "COLOSSAL")

		hatchUI.rewardRarityLbl.Text = getRarityLabel(result.rarity)
		hatchUI.rewardRarityLbl.BackgroundColor3 = rColor
		hatchUI.rewardSizeLbl.Text = result.sizeLabel or stInfo.label
		hatchUI.rewardSizeLbl.BackgroundColor3 = stInfo.color
		hatchUI.rewardNameLbl.Text = result.trophyName or (if trophyDef then trophyDef.name else result.trophyId)
		hatchUI.rewardRateLbl.Text = "+" .. formatPhpPerSec(result.phpPerSec or 1)
		hatchUI.rewardRays.BackgroundColor3 = rColor

		local cStroke = hatchUI.rewardCard:FindFirstChildOfClass("UIStroke")
		if cStroke then
			cStroke.Color = rColor
		end
		if trophyDef then
			local okM, mdl = pcall(GameConfig.buildTrophyModel, result.trophyId, "Normal", 1)
			if okM and typeof(mdl) == "Instance" and mdl:IsA("Model") then
				mountPreviewModel(hatchUI.rewardViewport, mdl, true, hudState.modalSpinAngle)
			end
		end

		hatchUI.rewardCard.Visible = true
		popWidget(hatchUI.rewardCard, 0.65)
		startModalSpin()
	end

	hatchUI.skipBtn.MouseButton1Click:Connect(function()
		hudState.hatchSkipRequested = true
	end)

	hatchUI.continueBtn.MouseButton1Click:Connect(function()
		hudState.hatchSerial += 1
		hudState.hatchIsColossal = false
		hatchUI.overlay.Visible = false
		hatchUI.rewardCard.Visible = false
		hatchUI.speedLines.Visible = false
		stopModalSpin()
		local cb = hudState.hatchOnContinue
		hudState.hatchOnContinue = nil
		if cb then
			cb()
		end
	end)

	-- Gacha Palayok Spectacle & Trophy Reveal helpers + button callbacks
	local function dismissRevealOverlay(triggerCarry: boolean)
		local tid = hudState.revealCurrentTrophyId
		hudState.revealSerial += 1
		revealUI.overlay.Visible = false
		revealUI.card.Visible = false
		revealUI.rarityBanner.Visible = false
		revealUI.starburst.Visible = false
		revealUI.pot.Visible = false
		revealUI.skipBtn.Visible = false
		stopModalSpin()
		local cb = hudState.revealOnContinue
		hudState.revealOnContinue = nil
		if triggerCarry and tid and callbacks.trophyCarry then
			callbacks.trophyCarry(tid)
		end
		if cb then
			cb()
		end
	end

	local function presentRevealCard(payload: GachaRevealPayload, withStarburstFlash: boolean)
		revealUI.pot.Visible = false
		revealUI.rollLbl.Visible = false
		revealUI.skipBtn.Visible = false
		revealUI.rarityBanner.Visible = false
		revealUI.overlay.BackgroundTransparency = 0.42

		local rColor = getRarityColor(payload.rarity)
		local trophyDef = GameConfig.getTrophy(payload.trophyId)
		local variantId = payload.variantId or "Normal"
		local variantLabel = payload.variantLabel or string.upper(variantId)
		local variantMult = payload.variantMultiplier or 1.0
		local phpPerSec = payload.phpPerSec
			or math.max(1, math.floor((payload.phpPerMin or 60) / 60 + 0.5))

		hudState.revealCurrentTrophyId = payload.trophyId :: TrophyId
		revealUI.rarityBadge.Text = getRarityLabel(payload.rarity)
		revealUI.rarityBadge.BackgroundColor3 = rColor
		if variantMult > 1.01 or (variantLabel ~= "" and string.upper(variantLabel) ~= "NORMAL") then
			revealUI.variantBadge.Text = string.format("%s %.1fx", string.upper(variantLabel), variantMult)
			revealUI.variantBadge.BackgroundColor3 = PALETTE.OrangeBadge
		else
			revealUI.variantBadge.Text = "NORMAL"
			revealUI.variantBadge.BackgroundColor3 = PALETTE.BlueDrawer
		end

		revealUI.rays.BackgroundColor3 = rColor
		for _, bar in ipairs(revealUI.rayBars) do
			bar.BackgroundColor3 = rColor
		end
		revealUI.cardStroke.Color = rColor
		revealUI.cardShimmer = applyRarityShimmer(revealUI.cardStroke, payload.rarity, nil, hudState.shimmerAngle)
		revealUI.previewViewport.stroke.Color = rColor

		revealUI.trophyName.Text = payload.trophyName or (if trophyDef then trophyDef.name else payload.trophyId)
		revealUI.rateLbl.Text = "+" .. formatPhpPerSec(phpPerSec)
		if payload.isDuplicate then
			local lvl = payload.newLevel or 2
			local bonusTxt = if payload.bonusPhp and payload.bonusPhp > 0
				then (" · +" .. formatPhp(payload.bonusPhp))
				else ""
			revealUI.variantLbl.Text = string.format("LEVEL UP! LV.%d%s", lvl, bonusTxt)
		else
			revealUI.variantLbl.Text = string.format("%s VARIANT (%.1fx)", string.upper(variantLabel), variantMult)
		end

		local okM, mdl = pcall(GameConfig.buildTrophyModel, payload.trophyId, variantId, 1)
		if okM and typeof(mdl) == "Instance" and mdl:IsA("Model") then
			mountPreviewModel(revealUI.previewViewport, mdl, true, hudState.modalSpinAngle)
		end

		if withStarburstFlash then
			revealUI.starburst.BackgroundColor3 = rColor
			revealUI.starburst.Visible = true
			revealUI.starburst.Rotation = 14
			popWidget(revealUI.starburst, 0.38)
			revealUI.flashFrame.BackgroundColor3 = rColor:Lerp(C.White, 0.65)
			revealUI.flashFrame.BackgroundTransparency = 0.08
			TweenService:Create(revealUI.flashFrame, TWEENS.Fast, { BackgroundTransparency = 1 }):Play()
			task.delay(0.24, function()
				revealUI.starburst.Visible = false
			end)
		else
			revealUI.starburst.Visible = false
		end

		revealUI.card.Visible = true
		popWidget(revealUI.card, 0.62)
		startModalSpin()
	end

	revealUI.skipBtn.MouseButton1Click:Connect(function()
		hudState.revealSkipRequested = true
	end)
	revealUI.continueBtn.MouseButton1Click:Connect(function()
		dismissRevealOverlay(false)
	end)
	revealUI.equipBtn.MouseButton1Click:Connect(function()
		dismissRevealOverlay(true)
	end)

	local function triggerCelebrationBanner(
		title: string,
		subtitle: string?,
		accentColor: Color3?,
		confettiCount: number?
	)
		hudState.upgradeBannerSerial += 1
		local serial = hudState.upgradeBannerSerial
		local col = accentColor or C.LeafGreen
		promptsUI.toastLabel.Visible = false
		promptsUI.upgradeBanner.BackgroundColor3 = col
		promptsUI.upgradeBannerTitle.Text = title
		promptsUI.upgradeBannerPerk.Text = if subtitle and subtitle ~= "" then subtitle else "FIESTA MILESTONE UNLOCKED!"
		promptsUI.upgradeBanner.Visible = true
		popWidget(promptsUI.upgradeBanner, 0.72)
		spawnConfettiBurst(screenGui, col, confettiCount or 28)

		task.delay(4.0, function()
			if hudState.upgradeBannerSerial == serial then
				promptsUI.upgradeBanner.Visible = false
			end
		end)
	end

	local function triggerUpgradeCelebration(stageDef: GameConfig.BahayStageDef)
		triggerCelebrationBanner(
			"BAHAY UPGRADED: " .. string.upper(stageDef.name) .. "!",
			stageDef.perkLabel,
			stageDef.accentColor,
			34
		)
	end

	local function refreshTrainingLabels(currentRange: number, nextBiomeName: string?, nextBiomeRange: number?)
		local rounded = math.floor(currentRange + 0.5)
		trainUI.rangeLbl.Text = "RANGE " .. formatNum(rounded)
		local targetName = nextBiomeName
		local targetRange = nextBiomeRange
		if not targetName and type(CfgAny.getNextBiome) == "function" then
			local nb = CfgAny.getNextBiome(rounded)
			if nb then
				targetName = nb.name
				targetRange = nb.requiredRange or nb.minDist
			end
		end
		if targetName and targetRange and targetRange > 0 then
			local frac = math.clamp(rounded / math.max(1, targetRange), 0, 1)
			trainUI.nextLbl.Text = "NEXT: " .. string.upper(targetName)
			trainUI.progressLbl.Text = string.format("%s / %s", formatNum(rounded), formatNum(targetRange))
			trainUI.fill.Size = UDim2.fromScale(frac, 1)
			trainUI.fill.BackgroundColor3 = C.SkyBlue
		else
			trainUI.nextLbl.Text = "MAX: BATHALA SKY"
			trainUI.progressLbl.Text = formatNum(rounded) .. " / MAX"
			trainUI.fill.Size = UDim2.fromScale(1, 1)
			trainUI.fill.BackgroundColor3 = C.LeafGreen
		end
	end

	-- Auto-fade onboarding hint after 9s
	task.delay(9.0, function()
		if hudState.onboardingSerial == 0 then
			dismissOnboarding(true)
		end
	end)

	refreshProgressionVisuals()

	local controller: FiestaHUDController = {
		screenGui = screenGui,

		updateShopState = function(_self: FiestaHUDController, state: ShopState)
			hudState.latestBarya = state.barya
			hudState.latestThrowPower = state.throwPower or hudState.latestThrowPower
			hudState.latestLotId = state.lotId
			hudState.latestLotPhpPerSec = state.lotPhpPerSec or math.floor((state.lotPhpPerMin or 0) / 60 + 0.5)
			hudState.latestMaxPenSlots = state.maxPenSlots or hudState.latestMaxPenSlots
			hudState.latestTrophies = state.trophies or hudState.latestTrophies
			if state.ownedGear then
				hudState.latestOwnedGear = state.ownedGear
			end
			if state.equippedGearId then
				hudState.latestEquippedGearId = state.equippedGearId
			end
			if state.unlockedTrails then
				hudState.latestUnlockedTrails = state.unlockedTrails
			end
			hudState.latestEquippedTrailId = if state.equippedTrailId ~= nil and state.equippedTrailId ~= ""
				then state.equippedTrailId
				else nil
			if state.trophyInstances then
				hudState.latestTrophyInstances = state.trophyInstances
			end
			if state.discoveredTrophies then
				hudState.latestDiscovered = state.discoveredTrophies
			end

			-- Update Left-Side HUD Stack (Range & Php + Php/s)
			local stageDef = GameConfig.getBahayStage(state.houseStage or 1) or GameConfig.BahayStages[1]
			local gearDef = if type(CfgAny.getGear) == "function" then CfgAny.getGear(hudState.latestEquippedGearId) else nil
			local bonusRange = (stageDef.bonusRange or 0) + (if gearDef then (gearDef.rangeBonus or 0) else 0)
			local maxRange = GameConfig.getMaxRangeStuds(hudState.latestThrowPower, bonusRange)
			leftHud.rangeLbl.Text = "RANGE " .. formatNum(math.floor(maxRange + 0.5))
			leftHud.phpLbl.Text = formatPhp(state.barya)
			leftHud.rateLbl.Text = "+" .. formatPhpPerSec(hudState.latestLotPhpPerSec)

			-- Update Gacha Palayok affordability
			for _, crateId in ipairs(GameConfig.GachaCrateOrder) do
				local gRow = gachaUI.rows[crateId]
				if gRow then
					gRow.button.Text = formatPhp(gRow.price)
					gRow.button.BackgroundColor3 = if state.barya >= gRow.price then C.LeafGreen else PALETTE.MutedBtn
				end
			end

			-- Celebrate Bahay stage upgrades, Dummy/Pen unlocks, Launcher equips & Biome Trails
			hudState.latestHouseStage = stageDef.stage
			if hudState.lastKnownHouseStage ~= nil and stageDef.stage > hudState.lastKnownHouseStage then
				triggerUpgradeCelebration(stageDef)
			end
			hudState.lastKnownHouseStage = stageDef.stage

			-- Golden cash pill pulse + floating +Php popup on meaningful gains
			if hudState.lastKnownBarya ~= nil and state.barya > hudState.lastKnownBarya then
				local baryaDelta = state.barya - hudState.lastKnownBarya
				local nowClock = os.clock()
				local bigTickThreshold = math.max(25, hudState.latestLotPhpPerSec * 1.6)
				if baryaDelta >= bigTickThreshold and (nowClock - hudState.lastCashPopAt) >= 0.28 then
					hudState.lastCashPopAt = nowClock
					playCashPillPulse(screenGui, leftHud.phpPill, leftHud.phpLbl, baryaDelta)
				elseif baryaDelta >= 5 and (nowClock - hudState.lastCashPopAt) >= 1.25 then
					hudState.lastCashPopAt = nowClock
					playCashPillPulse(screenGui, leftHud.phpPill, leftHud.phpLbl, nil)
				end
			end
			hudState.lastKnownBarya = state.barya

			-- Celebrate Dummy stage upgrade
			if state.dummyStage ~= nil then
				if hudState.lastKnownDummyStage ~= nil and state.dummyStage > hudState.lastKnownDummyStage then
					local dDef = if type(CfgAny.getDummyStage) == "function"
						then CfgAny.getDummyStage(state.dummyStage)
						else nil
					local dName = if dDef and dDef.name then string.upper(dDef.name) else ("DUMMY TIER " .. tostring(state.dummyStage))
					local dPerk = if dDef and dDef.gainPerShot
						then string.format("%s · +%s RANGE/SHOT!", dName, formatNum(dDef.gainPerShot))
						else dName
					triggerCelebrationBanner(
						"NEW DUMMY UNLOCKED!",
						dPerk,
						if dDef and dDef.accentColor then dDef.accentColor else PALETTE.OrangeBadge,
						28
					)
				end
				hudState.lastKnownDummyStage = state.dummyStage
			end

			-- Celebrate Pen Slot tier upgrade
			local penTierUp = state.penSlotTier ~= nil
				and hudState.lastKnownPenSlotTier ~= nil
				and state.penSlotTier > hudState.lastKnownPenSlotTier
			local maxPenUp = state.maxPenSlots ~= nil
				and hudState.lastKnownMaxPenSlots ~= nil
				and state.maxPenSlots > hudState.lastKnownMaxPenSlots
			if penTierUp or maxPenUp then
				local pDef = if state.penSlotTier and type(CfgAny.getPenSlotTier) == "function"
					then CfgAny.getPenSlotTier(state.penSlotTier)
					else nil
				local slotCount = (if pDef and pDef.slots then pDef.slots else state.maxPenSlots) or hudState.latestMaxPenSlots
				triggerCelebrationBanner(
					"YARD PEN EXPANDED!",
					string.format("NOW HOLDS %d FOLKLORE ON YOUR YARD!", slotCount),
					C.LeafGreen,
					28
				)
			end
			if state.penSlotTier ~= nil then
				hudState.lastKnownPenSlotTier = state.penSlotTier
			end
			if state.maxPenSlots ~= nil then
				hudState.lastKnownMaxPenSlots = state.maxPenSlots
			end

			-- Celebrate equipping a new Launcher
			if state.equippedGearId ~= nil and state.equippedGearId ~= "" then
				if hudState.lastKnownEquippedGearId ~= nil and state.equippedGearId ~= hudState.lastKnownEquippedGearId then
					local eqGear = if type(CfgAny.getGear) == "function" then CfgAny.getGear(state.equippedGearId) else nil
					local gName = if eqGear and eqGear.name then string.upper(eqGear.name) else string.upper(state.equippedGearId)
					local gSub = if eqGear and (eqGear.rangeBonus or 0) > 0
						then string.format("%s · +%dm RANGE!", gName, eqGear.rangeBonus)
						else gName
					local gCol = if eqGear then getRarityColor(eqGear.rarity) else C.SkyBlue
					triggerCelebrationBanner("NEW LAUNCHER EQUIPPED!", gSub, gCol, 24)
				end
				hudState.lastKnownEquippedGearId = state.equippedGearId
			end

			-- Celebrate completing a Biome Trail in FIESTA INDEX
			local completedBiomes = computeCompletedBiomes(
				hudState.latestDiscovered,
				hudState.latestTrophies,
				hudState.latestUnlockedTrails
			)
			if hudState.lastKnownCompletedBiomes ~= nil then
				for bid in pairs(completedBiomes) do
					if not hudState.lastKnownCompletedBiomes[bid] then
						local bDef = if type(CfgAny.getBiome) == "function" then CfgAny.getBiome(bid) else nil
						local bName = if bDef and bDef.name then string.upper(bDef.name) else string.upper(bid)
						local tName = if bDef and bDef.trailName then bDef.trailName else (bName .. " Trail")
						local bCol = if bDef and (bDef.trailColor or bDef.color) then (bDef.trailColor or bDef.color) else C.SunYellow
						triggerCelebrationBanner("BIOME TRAIL COMPLETED!", tName .. " UNLOCKED IN FIESTA INDEX!", bCol, 34)
						break
					end
				end
			end
			hudState.lastKnownCompletedBiomes = completedBiomes

			if state.unlockedGames then
				hudState.latestUnlockedGames = state.unlockedGames
			end
			if state.gameStats then
				hudState.latestGameStats = state.gameStats
			end

			refreshHotbar()
			refreshUnlockBanner(state.unlockAlerts)
			refreshProgressionVisuals()
			if gearShopUI.modal.Visible then
				refreshGearShop()
			end
			if rightDrawer.drawer.Visible then
				refreshRightDrawer(false)
			end
			if indexUI.modal.Visible then
				refreshTabbedIndex()
			end
			if detailsUI.modal.Visible then
				refreshDetailsModal(false)
			end
		end,

		updateProgressionState = function(
			_self: FiestaHUDController,
			unlockedGames: { [string]: boolean }?,
			gameStats: { [string]: GameStatEntry }?
		)
			if unlockedGames then
				hudState.latestUnlockedGames = unlockedGames
			end
			if gameStats then
				hudState.latestGameStats = gameStats
			end
			refreshProgressionVisuals()
		end,

		pulsePhpCounter = function(_self: FiestaHUDController)
			playCashPillPulse(screenGui, leftHud.phpPill, leftHud.phpLbl, nil)
		end,

		pulseCashPill = function(_self: FiestaHUDController, delta: number?)
			playCashPillPulse(screenGui, leftHud.phpPill, leftHud.phpLbl, delta)
		end,

		playCelebration = function(_self: FiestaHUDController, title: string, subtitle: string?, accentColor: Color3?)
			triggerCelebrationBanner(title, subtitle, accentColor, 28)
		end,

		playConfettiBurst = function(_self: FiestaHUDController, accentColor: Color3?, count: number?)
			spawnConfettiBurst(screenGui, accentColor, count)
		end,

		setPlazaPrompt = function(_self: FiestaHUDController, _promptText: string?, quickPlayLabel: string?)
			if quickPlayLabel then
				dismissOnboarding(false)
				promptsUI.quickPlayBtn.Text = quickPlayLabel
				if not promptsUI.quickPlayBtn.Visible or hudState.lastQuickPlayLabel ~= quickPlayLabel then
					promptsUI.quickPlayBtn.Visible = true
					popWidget(promptsUI.quickPlayBtn, 0.78)
				end
				hudState.lastQuickPlayLabel = quickPlayLabel
			else
				promptsUI.quickPlayBtn.Visible = false
				hudState.lastQuickPlayLabel = nil
			end
		end,

		setArrivalHint = function(_self: FiestaHUDController, text: string?)
			if text and text ~= "" then
				hudState.onboardingSerial += 1
				local mySerial = hudState.onboardingSerial
				hudState.onboardingDismissed = false
				promptsUI.onboardingPill.Text = text
				promptsUI.onboardingPill.BackgroundTransparency = 0
				promptsUI.onboardingPill.TextTransparency = 0
				if not promptsUI.quickPlayBtn.Visible then
					promptsUI.onboardingPill.Visible = true
					popWidget(promptsUI.onboardingPill, 0.84)
				end
				task.delay(8.0, function()
					if hudState.onboardingSerial == mySerial then
						dismissOnboarding(true)
					end
				end)
			else
				dismissOnboarding(false)
			end
		end,

		setRangeHUD = function(_self: FiestaHUDController, visible: boolean, maxRangeStuds: number?, currentZoneName: string?)
			if visible then
				local zonePrefix = if currentZoneName and currentZoneName ~= ""
					then string.upper(currentZoneName)
					else "OPEN RANGE"
				promptsUI.rangeTitleLbl.Text = string.format("%s · MAX %dm", zonePrefix, math.floor((maxRangeStuds or 45) + 0.5))
				if not promptsUI.rangeHudPill.Visible then
					promptsUI.rangeHudPill.Visible = true
					popWidget(promptsUI.rangeHudPill, 0.86)
				end
			else
				promptsUI.rangeHudPill.Visible = false
			end
		end,

		setRangeOverlay = function(_self: FiestaHUDController, visible: boolean, biomeName: string?, zoomAlpha: number?)
			if visible then
				dismissOnboarding(false)
				closeAllModals()
				hudState.inActivityMode = true
				syncCornerVisibility()
				promptsUI.plazaBar.Visible = false
				rangeOverlayUI.biomePill.Text = string.upper(biomeName or "BARANGAY YARD")
				local alpha = math.clamp(zoomAlpha or 0.5, 0, 1)
				rangeOverlayUI.zoomFill.Size = UDim2.fromScale(1, alpha)
				rangeOverlayUI.zoomKnob.Position = UDim2.fromScale(0.5, 1 - alpha)
				local ringScale = 0.74 - alpha * 0.12
				rangeOverlayUI.scopeRing.Size = UDim2.fromScale(ringScale, ringScale)
				rangeOverlayUI.layer.Visible = true
			else
				rangeOverlayUI.layer.Visible = false
				rangeOverlayUI.scopeRing.Position = UDim2.fromScale(0.5, 0.5)
				hudState.inActivityMode = false
				promptsUI.plazaBar.Visible = true
				syncCornerVisibility()
			end
		end,

		setScopeCrosshairPos = function(_self: FiestaHUDController, screenPos: Vector2?)
			if screenPos then
				rangeOverlayUI.scopeRing.Position = UDim2.fromOffset(screenPos.X, screenPos.Y)
			else
				rangeOverlayUI.scopeRing.Position = UDim2.fromScale(0.5, 0.5)
			end
		end,

		setTrainingOverlay = function(
			_self: FiestaHUDController,
			visible: boolean,
			currentRange: number?,
			nextBiomeName: string?,
			nextBiomeRange: number?
		)
			if visible then
				dismissOnboarding(false)
				closeAllModals()
				hudState.inActivityMode = true
				syncCornerVisibility()
				promptsUI.plazaBar.Visible = false
				mgUI.layer.Visible = false
				trainUI.layer.Visible = true
				refreshTrainingLabels(currentRange or hudState.latestThrowPower, nextBiomeName, nextBiomeRange)
			else
				trainUI.layer.Visible = false
				trainUI.bonusBtn.Visible = false
				hudState.inActivityMode = false
				promptsUI.plazaBar.Visible = true
				syncCornerVisibility()
			end
		end,

		playHatchReveal = function(_self: FiestaHUDController, result: HatchRevealPayload, onContinue: (() -> ())?)
			closeAllModals()
			hudState.hatchSerial += 1
			local mySerial = hudState.hatchSerial
			hudState.hatchSkipRequested = false
			hudState.hatchIsColossal = false
			hudState.hatchOnContinue = onContinue

			hatchUI.overlay.Visible = true
			hatchUI.speedLines.Visible = false
			hatchUI.diceStage.Visible = false
			hatchUI.palayokStage.Visible = false
			hatchUI.rewardCard.Visible = false
			hatchUI.skipBtn.Visible = false

			task.spawn(function()
				-- Beat 1: Comic White/Black Starburst Flash
				hatchUI.starburst.Visible = true
				hatchUI.starburst.BackgroundColor3 = C.SunYellow
				hatchUI.starburst.Rotation = 12
				hatchUI.flashFrame.BackgroundTransparency = 0.08
				popWidget(hatchUI.starburst, 0.45)
				TweenService:Create(hatchUI.flashFrame, TWEENS.Fast, { BackgroundTransparency = 1 }):Play()
				task.wait(0.28)
				if hudState.hatchSerial ~= mySerial then
					return
				end

				-- Beat 2: Animated 5 Multiplicative Gold Dice (3D-style flip tumble -> bounce landings -> popping xN badges -> LUCK xTOTAL slam!)
				hatchUI.skipBtn.Visible = true
				hatchUI.speedLines.Visible = true
				hatchUI.diceStage.Visible = true
				for _, child in ipairs(hatchUI.diceRow:GetChildren()) do
					if child:IsA("GuiObject") then
						child:Destroy()
					end
				end
				local rawDice: { HatchDiceResult } = if result.diceResults and #result.diceResults > 0
					then result.diceResults
					else { { tier = "Gold", mult = math.max(2, result.totalLuck or 2) } }
				local diceCount = math.min(#rawDice, 5)
				local dieBoxSize = if diceCount >= 5 then 64 elseif diceCount == 4 then 70 else 76
				local diceSlots: { AnimatedHatchDie } = {}
				local mulLabels: { TextLabel } = {}
				for idx = 1, diceCount do
					if idx > 1 then
						local mulLbl = Instance.new("TextLabel")
						mulLbl.Name = "MulSign_" .. tostring(idx)
						mulLbl.BackgroundTransparency = 1
						mulLbl.Size = UDim2.fromOffset(22, 40)
						mulLbl.Text = "×"
						mulLbl.TextSize = 26
						mulLbl.TextTransparency = 0.85
						mulLbl.TextStrokeTransparency = 0.85
						mulLbl.LayoutOrder = idx * 2 - 1
						styleBoldText(mulLbl, Enum.Font.FredokaOne)
						mulLbl.TextColor3 = C.SunYellow
						mulLbl.Parent = hatchUI.diceRow
						ensureUIScale(mulLbl)
						mulLabels[idx - 1] = mulLbl
					end
					local d = rawDice[idx]
					local dColor, _ = getDiceVisual(d.tier)
					local finalMult = math.max(1, d.mult or 2)
					table.insert(diceSlots, createAnimatedHatchDieSlot(hatchUI.diceRow, idx, dColor, dieBoxSize, finalMult, diceCount))
				end

				hatchUI.diceTotalLbl.Text = "ROLLING LUCK..."
				local bounceInfo = TweenInfo.new(0.28, Enum.EasingStyle.Bounce, Enum.EasingDirection.Out)
				local slamInfo = TweenInfo.new(0.26, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
				local rollClock = 0
				local landedCount = 0
				local runningProduct = 1
				local eqParts: { string } = {}
				local firstLandAt = 0.42
				local landStagger = 0.13
				while landedCount < diceCount and hudState.hatchSerial == mySerial and not hudState.hatchSkipRequested do
					local dt = RunService.RenderStepped:Wait()
					rollClock += dt
					hatchUI.starburst.Rotation = (hatchUI.starburst.Rotation + dt * 190) % 360
					hatchUI.speedLines.Rotation = (hatchUI.speedLines.Rotation + dt * 155) % 360
					for idx, die in ipairs(diceSlots) do
						if not die.landed then
							local landTime = firstLandAt + (idx - 1) * landStagger
							if rollClock >= landTime then
								die.landed = true
								landedCount += 1
								runningProduct *= die.finalMult
								table.insert(eqParts, "x" .. tostring(die.finalMult))
								die.face.Size = UDim2.fromOffset(die.baseSize, die.baseSize)
								die.face.Text = "x" .. tostring(die.finalMult)
								die.face.Position = UDim2.new(0.5, 0, 0.5, -26)
								die.face.Rotation = if idx % 2 == 0 then 16 else -16
								TweenService:Create(die.face, bounceInfo, { Position = UDim2.new(0.5, 0, 0.5, -8) }):Play()
								TweenService:Create(die.face, TWEENS.Pop, { Rotation = 0 }):Play()
								popWidget(die.face, 0.62)

								die.badge.Text = "x" .. tostring(die.finalMult)
								die.badge.Visible = true
								popWidget(die.badge, 0.35)

								if idx > 1 and mulLabels[idx - 1] then
									local ml = mulLabels[idx - 1]
									ml.TextTransparency = 0
									ml.TextStrokeTransparency = 0.05
									popWidget(ml, 0.45)
								end
								hatchUI.diceTotalLbl.Text = table.concat(eqParts, " × ") .. " ..."
								popWidget(hatchUI.diceTotalLbl, 0.86)
							else
								-- Real 3D-style horizontal squash-flip + spin tumble
								local flipPhase = rollClock * (16 + idx * 1.4) + idx * 1.15
								local widthScale = math.max(0.08, math.abs(math.cos(flipPhase)))
								die.face.Size = UDim2.fromOffset(math.max(5, math.floor(die.baseSize * widthScale + 0.5)), die.baseSize)
								local dir = if idx % 2 == 0 then 1 else -1
								die.face.Rotation = (rollClock * 260 * dir + idx * 45) % 360
								local isEdge = widthScale < 0.22
								if isEdge and not die.lastEdgeFlip then
									die.face.Text = "x" .. tostring(math.random(2, 8))
								end
								die.lastEdgeFlip = isEdge
							end
						end
					end
				end
				if hudState.hatchSerial ~= mySerial then
					return
				end

				-- Ensure all dice are snapped cleanly if skipped mid-roll
				if landedCount < diceCount then
					runningProduct = 1
					table.clear(eqParts)
					for idx, die in ipairs(diceSlots) do
						runningProduct *= die.finalMult
						table.insert(eqParts, "x" .. tostring(die.finalMult))
						die.landed = true
						die.face.Size = UDim2.fromOffset(die.baseSize, die.baseSize)
						die.face.Position = UDim2.new(0.5, 0, 0.5, -8)
						die.face.Rotation = 0
						die.face.Text = "x" .. tostring(die.finalMult)
						die.badge.Text = "x" .. tostring(die.finalMult)
						die.badge.Visible = true
						if idx > 1 and mulLabels[idx - 1] then
							mulLabels[idx - 1].TextTransparency = 0
							mulLabels[idx - 1].TextStrokeTransparency = 0.05
						end
					end
				end

				-- Final LUCK xTOTAL slam with scale pop!
				local totalLuck = result.totalLuck or runningProduct
				if #eqParts > 1 then
					hatchUI.diceTotalLbl.Text = string.format("%s -> LUCK x%s", table.concat(eqParts, " × "), formatNum(totalLuck))
				else
					hatchUI.diceTotalLbl.Text = "LUCK x" .. formatNum(totalLuck)
				end
				local totalScale = ensureUIScale(hatchUI.diceTotalLbl)
				totalScale.Scale = 1.58
				TweenService:Create(totalScale, slamInfo, { Scale = 1.0 }):Play()
				hatchUI.flashFrame.BackgroundTransparency = 0.65
				TweenService:Create(hatchUI.flashFrame, TWEENS.Fast, { BackgroundTransparency = 1 }):Play()
				if not hudState.hatchSkipRequested then
					local holdT = 0
					while holdT < 0.44 and hudState.hatchSerial == mySerial and not hudState.hatchSkipRequested do
						local dt = RunService.RenderStepped:Wait()
						holdT += dt
						hatchUI.starburst.Rotation = (hatchUI.starburst.Rotation + dt * 110) % 360
						hatchUI.speedLines.Rotation = (hatchUI.speedLines.Rotation + dt * 95) % 360
					end
				end
				if hudState.hatchSerial ~= mySerial then
					return
				end

				-- Beat 3: Synced 7-Tier Palayok Escalation Banner (NORMAL -> ... -> GIGANTIC -> rainbow COLOSSAL!!! [1 in 34,800])
				hatchUI.diceStage.Visible = false
				if not hudState.hatchSkipRequested then
					hatchUI.palayokStage.Visible = true
					local targetTier = getSizeTierInfo(result.sizeTier)
					local steps: { { id: string, label: string, oddsText: string, color: Color3 } } = {}
					for _, st in ipairs(FALLBACK_SIZE_TIERS) do
						table.insert(steps, getSizeTierInfo(st.id))
						if string.upper(st.id) == string.upper(targetTier.id) then
							break
						end
					end
					for sIdx, st in ipairs(steps) do
						if hudState.hatchSerial ~= mySerial or hudState.hatchSkipRequested then
							break
						end
						-- Brief anticipation wobble before popping up to the next tier
						if sIdx > 1 then
							local wobbleT = 0
							while wobbleT < 0.085 and hudState.hatchSerial == mySerial and not hudState.hatchSkipRequested do
								local dt = RunService.RenderStepped:Wait()
								wobbleT += dt
								hatchUI.palayokPot.Rotation = math.sin(wobbleT * 78) * (7 + sIdx * 2.2)
								hatchUI.starburst.Rotation = (hatchUI.starburst.Rotation + dt * 160) % 360
								hatchUI.speedLines.Rotation = (hatchUI.speedLines.Rotation + dt * 140) % 360
							end
							hatchUI.palayokPot.Rotation = 0
						end
						if hudState.hatchSerial ~= mySerial or hudState.hatchSkipRequested then
							break
						end

						local potSz = math.min(208, 116 + (sIdx - 1) * 15)
						local isColossal = (string.upper(st.id) == "COLOSSAL")
						local tierLabel = if isColossal then "COLOSSAL!!!" else st.label
						local tierOdds = if isColossal and (st.oddsText == "" or st.oddsText == nil) then "1 in 34,800" else st.oddsText
						hatchUI.palayokPot.Size = UDim2.fromOffset(potSz, potSz)
						hatchUI.palayokPot.BackgroundColor3 = st.color
						hatchUI.palayokPot.Text = if st.id == "Normal" then "PALAYOK!" else tierLabel
						hatchUI.palayokOddsLbl.Text = string.format("%s [%s]", tierLabel, tierOdds)
						hatchUI.palayokOddsLbl.TextColor3 = st.color
						hatchUI.palayokOddsStroke.Color = st.color
						hatchUI.starburst.Rotation = (hatchUI.starburst.Rotation + 28) % 360
						hatchUI.speedLines.Rotation = (hatchUI.speedLines.Rotation + 24) % 360
						popWidget(hatchUI.palayokPot, 0.58)
						popWidget(hatchUI.palayokOddsLbl, 0.68)

						if isColossal then
							hatchUI.flashFrame.BackgroundTransparency = 0.16
							TweenService:Create(hatchUI.flashFrame, TWEENS.Fast, { BackgroundTransparency = 1 }):Play()
							local rainbowT = 0
							local potScale = ensureUIScale(hatchUI.palayokPot)
							while rainbowT < 0.76 and hudState.hatchSerial == mySerial and not hudState.hatchSkipRequested do
								local dt = RunService.RenderStepped:Wait()
								rainbowT += dt
								local hue = (rainbowT * 2.4) % 1
								local rCol = Color3.fromHSV(hue, 0.94, 1)
								hatchUI.palayokPot.BackgroundColor3 = rCol
								hatchUI.palayokOddsLbl.TextColor3 = rCol
								hatchUI.palayokOddsStroke.Color = rCol
								hatchUI.starburst.BackgroundColor3 = rCol
								hatchUI.starburst.Rotation = (hatchUI.starburst.Rotation + dt * 240) % 360
								hatchUI.speedLines.Rotation = (hatchUI.speedLines.Rotation + dt * 260) % 360
								if rainbowT > 0.24 then
									potScale.Scale = 1 + math.sin(rainbowT * 22) * 0.05
								end
							end
							potScale.Scale = 1
						else
							local stepHold = if sIdx >= 5 then 0.30 else 0.24
							local holdT = 0
							while holdT < stepHold and hudState.hatchSerial == mySerial and not hudState.hatchSkipRequested do
								local dt = RunService.RenderStepped:Wait()
								holdT += dt
								hatchUI.starburst.Rotation = (hatchUI.starburst.Rotation + dt * (115 + sIdx * 18)) % 360
								hatchUI.speedLines.Rotation = (hatchUI.speedLines.Rotation + dt * (105 + sIdx * 20)) % 360
							end
						end
					end

					if hudState.hatchSerial == mySerial and not hudState.hatchSkipRequested then
						hatchUI.flashFrame.BackgroundTransparency = 0.14
						TweenService:Create(hatchUI.flashFrame, TWEENS.Fast, { BackgroundTransparency = 1 }):Play()
					end
				end
				if hudState.hatchSerial ~= mySerial then
					return
				end

				-- Beat 4: Spinning 3D Reward Card + CLICK TO CONTINUE
				showHatchBeat4(result)
			end)
		end,

		setHotbarSelection = function(_self: FiestaHUDController, slot: number)
			applyHotbarSelection(slot)
		end,

		enterMinigameUI = function(_self: FiestaHUDController, def: GameConfig.MinigameDef)
			dismissOnboarding(false)
			closeAllModals()
			hudState.inActivityMode = true
			syncCornerVisibility()
			promptsUI.rangeHudPill.Visible = false
			promptsUI.plazaBar.Visible = false
			mgUI.layer.Visible = true
			mgUI.shiftLockHint.Visible = (def.id == "TumbangPreso" or def.id == "HampasPalayok")
			mgUI.header.BackgroundColor3 = def.accentColor
			mgUI.title.Text = def.title
			mgUI.subtitle.Text = CONTROL_REMINDERS[def.id] or def.subtitle
			mgUI.actionBtn.BackgroundColor3 = def.accentColor
			mgUI.actionBtn.Text = def.actionVerb .. " [SPACE]"
			mgUI.meterNeedle.Position = UDim2.new(0, 0, 0.5, 0)
			popWidget(mgUI.header, 0.8)
			popWidget(mgUI.actionBtn, 0.8)
		end,

		updateMinigameMeter = function(_self: FiestaHUDController, meter: MinigameMeterState)
			mgUI.meterLabel.Text = meter.label
			mgUI.meterScoreLabel.Text = meter.scoreText
			mgUI.actionBtn.Text = meter.actionText
			local v = math.clamp(meter.value01, 0, 1)
			if meter.showNeedle then
				mgUI.meterFill.Visible = false
				mgUI.meterNeedle.Visible = true
				mgUI.meterNeedle.Position = UDim2.new(v, 0, 0.5, 0)
			else
				mgUI.meterFill.Visible = true
				mgUI.meterNeedle.Visible = false
				mgUI.meterFill.Size = UDim2.fromScale(v, 1)
			end
			if meter.sweetSpotStart and meter.sweetSpotEnd then
				local s0 = math.clamp(meter.sweetSpotStart, 0, 1)
				local s1 = math.clamp(meter.sweetSpotEnd, s0, 1)
				mgUI.sweetSpot.Visible = true
				mgUI.sweetSpot.Position = UDim2.fromScale(s0, 0)
				mgUI.sweetSpot.Size = UDim2.fromScale(s1 - s0, 1)
			else
				mgUI.sweetSpot.Visible = false
			end
		end,

		exitMinigameUI = function(_self: FiestaHUDController)
			mgUI.layer.Visible = false
			mgUI.shiftLockHint.Visible = false
			hudState.inActivityMode = false
			promptsUI.plazaBar.Visible = true
			syncCornerVisibility()
		end,

		enterTrainingUI = function(_self: FiestaHUDController, throwPower: number)
			dismissOnboarding(false)
			closeAllModals()
			hudState.inActivityMode = true
			syncCornerVisibility()
			promptsUI.rangeHudPill.Visible = false
			promptsUI.plazaBar.Visible = false
			mgUI.layer.Visible = false
			trainUI.layer.Visible = true
			trainUI.bonusBtn.Visible = false
			refreshTrainingLabels(throwPower, nil, nil)
			popWidget(trainUI.card, 0.8)
		end,

		updateTrainingUI = function(_self: FiestaHUDController, throwPower: number)
			refreshTrainingLabels(throwPower, nil, nil)
		end,

		exitTrainingUI = function(_self: FiestaHUDController)
			trainUI.layer.Visible = false
			trainUI.bonusBtn.Visible = false
			hudState.inActivityMode = false
			promptsUI.plazaBar.Visible = true
			syncCornerVisibility()
		end,

		setTrainingBonusVisible = function(_self: FiestaHUDController, visible: boolean, xScale: number?, yScale: number?)
			if visible then
				trainUI.bonusBtn.Position = UDim2.fromScale(xScale or 0.62, yScale or 0.42)
				trainUI.bonusBtn.Visible = true
				popWidget(trainUI.bonusBtn, 0.65)
			else
				trainUI.bonusBtn.Visible = false
			end
		end,

		setShopOpen = function(_self: FiestaHUDController, isOpen: boolean)
			openModal(gearShopUI.modal, isOpen, refreshGearShop)
		end,
		isShopOpen = function(_self: FiestaHUDController): boolean
			return gearShopUI.modal.Visible
		end,

		setGamesOpen = function(_self: FiestaHUDController, isOpen: boolean)
			openModal(gamesUI.modal, isOpen, refreshProgressionVisuals)
		end,
		isGamesOpen = function(_self: FiestaHUDController): boolean
			return gamesUI.modal.Visible
		end,

		setIndexOpen = function(_self: FiestaHUDController, isOpen: boolean)
			openModal(indexUI.modal, isOpen, refreshTabbedIndex)
		end,
		isIndexOpen = function(_self: FiestaHUDController): boolean
			return indexUI.modal.Visible
		end,

		setGachaOpen = function(_self: FiestaHUDController, isOpen: boolean)
			openModal(gachaUI.modal, isOpen)
		end,
		isGachaOpen = function(_self: FiestaHUDController): boolean
			return gachaUI.modal.Visible
		end,

		setDisplayedOpen = function(_self: FiestaHUDController, isOpen: boolean)
			openModal(rightDrawer.drawer, isOpen, function()
				refreshRightDrawer(true)
			end)
		end,
		isDisplayedOpen = function(_self: FiestaHUDController): boolean
			return rightDrawer.drawer.Visible
		end,

		setMapOpen = function(_self: FiestaHUDController, isOpen: boolean)
			openModal(mapUI.modal, isOpen, refreshProgressionVisuals)
		end,
		isMapOpen = function(_self: FiestaHUDController): boolean
			return mapUI.modal.Visible
		end,

		setStatsOpen = function(_self: FiestaHUDController, isOpen: boolean)
			openModal(statsUI.modal, isOpen, refreshProgressionVisuals)
		end,
		isStatsOpen = function(_self: FiestaHUDController): boolean
			return statsUI.modal.Visible
		end,

		isDetailsOpen = function(_self: FiestaHUDController): boolean
			return detailsUI.modal.Visible
		end,
		openDetailsModal = function(_self: FiestaHUDController)
			openModal(detailsUI.modal, true, function()
				refreshDetailsModal(true)
			end)
		end,

		isAnyModalOpen = function(_self: FiestaHUDController): boolean
			return gearShopUI.modal.Visible
				or gamesUI.modal.Visible
				or indexUI.modal.Visible
				or gachaUI.modal.Visible
				or rightDrawer.drawer.Visible
				or mapUI.modal.Visible
				or statsUI.modal.Visible
				or detailsUI.modal.Visible
				or hatchUI.overlay.Visible
				or revealUI.overlay.Visible
		end,

		playGachaSpectacleUI = function(_self: FiestaHUDController, payload: GachaRevealPayload, onContinue: (() -> ())?)
			closeAllModals()
			hudState.revealSerial += 1
			local mySerial = hudState.revealSerial
			hudState.revealSkipRequested = false
			hudState.revealOnContinue = onContinue

			revealUI.overlay.BackgroundTransparency = 1
			revealUI.overlay.Visible = true
			revealUI.card.Visible = false
			revealUI.pot.Visible = false
			revealUI.rollLbl.Visible = false
			revealUI.starburst.Visible = false
			revealUI.skipBtn.Visible = false

			-- Beat 1 (0.0s -> 0.35s): Palayok Drop & Slam banner cue (3D world unobstructed)
			revealUI.rarityBanner.BackgroundColor3 = PALETTE.DarkPill
			revealUI.rarityBannerStroke.Color = C.SunYellow
			revealUI.rarityBannerLbl.Text = "PALAYOK DROP!"
			revealUI.rarityBannerLbl.TextColor3 = C.SunYellow
			revealUI.raritySubLbl.Text = "SMASHING AT THE GACHA SHRINE..."
			revealUI.raritySubLbl.TextColor3 = C.White
			revealUI.rarityBanner.Visible = true
			popWidget(revealUI.rarityBanner, 0.72)

			task.spawn(function()
				local dropT = 0
				while dropT < 0.35 and hudState.revealSerial == mySerial and not hudState.revealSkipRequested do
					dropT += RunService.RenderStepped:Wait()
				end
				if hudState.revealSerial ~= mySerial then
					return
				end

				-- Beat 2 (0.35s -> 1.45s, 1.1s wobble): Escalating Rarity Flash Banner (Common -> pulled rarity)
				local targetUpper = string.upper(payload.rarity or "Common")
				local steps: { string } = {}
				for _, rName in ipairs(RARITY_ESCALATION_ORDER) do
					table.insert(steps, rName)
					if string.upper(rName) == targetUpper then
						break
					end
				end
				if #steps == 0 then
					table.insert(steps, "Common")
				end

				local wobbleTotal = 1.1
				local stepDuration = wobbleTotal / #steps
				for sIdx, stepRarity in ipairs(steps) do
					if hudState.revealSerial ~= mySerial or hudState.revealSkipRequested then
						break
					end
					local stepColor = getRarityColor(stepRarity)
					local stepUpper = getRarityLabel(stepRarity)
					local exclaim = if stepUpper == "CELESTIAL"
						then "!!!"
						elseif stepUpper == "MYTHIC" or stepUpper == "LEGENDARY" then "!!"
						else "!"
					revealUI.rarityBanner.BackgroundColor3 = stepColor:Lerp(PALETTE.DarkPill, 0.42)
					revealUI.rarityBannerStroke.Color = stepColor
					revealUI.rarityBannerLbl.Text = stepUpper .. exclaim
					revealUI.rarityBannerLbl.TextColor3 = C.White
					revealUI.raritySubLbl.Text = if sIdx == #steps
						then "CRACKING OPEN..."
						else "RARITY RISING!"
					revealUI.raritySubLbl.TextColor3 = stepColor:Lerp(C.White, 0.35)
					popWidget(revealUI.rarityBanner, 0.74)

					local stepClock = 0
					while stepClock < stepDuration and hudState.revealSerial == mySerial and not hudState.revealSkipRequested do
						local dt = RunService.RenderStepped:Wait()
						stepClock += dt
						revealUI.rarityBanner.Rotation = math.sin(stepClock * (38 + sIdx * 8)) * (1.8 + sIdx * 0.45)
					end
					revealUI.rarityBanner.Rotation = 0
				end
				if hudState.revealSerial ~= mySerial then
					return
				end

				-- Brief 0.07s hit-stop sync before shatter burst (~1.52s)
				if not hudState.revealSkipRequested then
					task.wait(0.07)
				end
				if hudState.revealSerial ~= mySerial then
					return
				end

				-- Beat 3 (~1.52s): Bright Starburst Flash + Spinning 3D Folklore/Hero Reveal Card
				presentRevealCard(payload, true)
			end)
		end,

		showTrophyReveal = function(_self: FiestaHUDController, payload: GachaRevealPayload, onContinue: (() -> ())?)
			closeAllModals()
			hudState.revealSerial += 1
			hudState.revealSkipRequested = false
			hudState.revealOnContinue = onContinue
			revealUI.overlay.Visible = true
			presentRevealCard(payload, true)
		end,

		playGachaReveal = function(self: FiestaHUDController, result: GachaRevealPayload, onContinue: (() -> ())?)
			self:playGachaSpectacleUI(result, onContinue)
		end,

		showServerBanner = function(_self: FiestaHUDController, text: string, accentColor: Color3?)
			hudState.bannerSerial += 1
			local serial = hudState.bannerSerial
			promptsUI.serverBanner.Text = text
			promptsUI.serverBanner.BackgroundColor3 = accentColor or GameConfig.Rarities.Celestial.color
			promptsUI.serverBanner.Visible = true
			popWidget(promptsUI.serverBanner, 0.7)
			task.delay(4.5, function()
				if hudState.bannerSerial == serial then
					promptsUI.serverBanner.Visible = false
				end
			end)
		end,

		showServerAnnouncement = function(self: FiestaHUDController, text: string, accentColor: Color3?)
			self:showServerBanner(text, accentColor)
		end,

		showUpgradeCelebration = function(_self: FiestaHUDController, stageDef: GameConfig.BahayStageDef)
			triggerUpgradeCelebration(stageDef)
		end,

		showToast = function(_self: FiestaHUDController, message: string, bgColor: Color3?)
			local isRepeated = (promptsUI.toastLabel.Visible and hudState.lastToastMsg == message)
			hudState.toastSerial += 1
			local serial = hudState.toastSerial
			hudState.lastToastMsg = message
			promptsUI.toastLabel.Text = message
			promptsUI.toastLabel.BackgroundColor3 = bgColor or C.SunYellow
			promptsUI.toastLabel.Visible = true
			popWidget(promptsUI.toastLabel, if isRepeated then 0.9 else 0.72)
			task.delay(1.8, function()
				if hudState.toastSerial == serial then
					promptsUI.toastLabel.Visible = false
					hudState.lastToastMsg = nil
				end
			end)
		end,

		showRewardToast = function(self: FiestaHUDController, message: string, bgColor: Color3?)
			self:showToast(message, bgColor)
		end,

		clearToast = function(_self: FiestaHUDController)
			hudState.toastSerial += 1
			hudState.lastToastMsg = nil
			promptsUI.toastLabel.Visible = false
		end,

		onActionPressed = function(_self: FiestaHUDController, callback: () -> ())
			callbacks.action = callback
		end,
		onExitPressed = function(_self: FiestaHUDController, callback: () -> ())
			callbacks.exit = callback
		end,
		onLeaveTrainingPressed = function(_self: FiestaHUDController, callback: () -> ())
			callbacks.leaveTraining = callback
		end,
		onTrainingBonusClicked = function(_self: FiestaHUDController, callback: () -> ())
			callbacks.trainingBonus = callback
		end,
		onPlazaPressed = function(_self: FiestaHUDController, callback: () -> ())
			callbacks.plaza = callback
		end,
		onHomePressed = function(_self: FiestaHUDController, callback: () -> ())
			callbacks.home = callback
		end,
		onQuickPlayPressed = function(_self: FiestaHUDController, callback: () -> ())
			callbacks.quickPlay = callback
		end,
		onGameSelected = function(_self: FiestaHUDController, callback: (MinigameId) -> ())
			callbacks.gameSelected = callback
		end,
		onShopItemClicked = function(_self: FiestaHUDController, callback: (ShopItemId) -> ())
			callbacks.shopItem = callback
		end,
		onGachaCrateClicked = function(_self: FiestaHUDController, callback: (GachaCrateId) -> ())
			callbacks.gachaCrate = callback
		end,
		onTrophyCarryClicked = function(_self: FiestaHUDController, callback: (TrophyId) -> ())
			callbacks.trophyCarry = callback
		end,
		onTrophyPlaceClicked = function(_self: FiestaHUDController, callback: (TrophyId) -> ())
			callbacks.trophyPlace = callback
		end,

		setEquipBestHandler = function(_self: FiestaHUDController, callback: () -> ())
			FiestaHUD.setEquipBestHandler(callback)
		end,
		setEquipBestVisible = function(_self: FiestaHUDController, _visible: boolean)
			syncCornerVisibility()
		end,
		setMapTeleportHandler = function(_self: FiestaHUDController, callback: (waypointId: string) -> ())
			FiestaHUD.setMapTeleportHandler(callback)
		end,
		setUnlockGameHandler = function(_self: FiestaHUDController, callback: (gameId: string) -> ())
			FiestaHUD.setUnlockGameHandler(callback)
		end,
		setAddInfiniteMoneyHandler = function(_self: FiestaHUDController, callback: () -> ())
			FiestaHUD.setAddInfiniteMoneyHandler(callback)
		end,
		setMusicToggleHandler = function(_self: FiestaHUDController, callback: (muted: boolean) -> ())
			FiestaHUD.setMusicToggleHandler(callback)
		end,
		setMusicMuted = function(_self: FiestaHUDController, muted: boolean)
			FiestaHUD.setMusicMuted(muted)
		end,
		setBuyGearHandler = function(_self: FiestaHUDController, callback: (gearId: string) -> ())
			FiestaHUD.setBuyGearHandler(callback)
		end,
		setEquipGearHandler = function(_self: FiestaHUDController, callback: (gearId: string) -> ())
			FiestaHUD.setEquipGearHandler(callback)
		end,
		setSellTrophyHandler = function(_self: FiestaHUDController, callback: (uid: string) -> ())
			FiestaHUD.setSellTrophyHandler(callback)
		end,
		setPickUpTrophyHandler = function(_self: FiestaHUDController, callback: (uid: string) -> ())
			FiestaHUD.setPickUpTrophyHandler(callback)
		end,
		setEquipTrailHandler = function(_self: FiestaHUDController, callback: (biomeId: string) -> ())
			FiestaHUD.setEquipTrailHandler(callback)
		end,
		setUnlockBannerBuyHandler = function(_self: FiestaHUDController, callback: (kind: string, targetId: string) -> ())
			FiestaHUD.setUnlockBannerBuyHandler(callback)
		end,
		setHotbarSelectHandler = function(_self: FiestaHUDController, callback: (slot: number) -> ())
			FiestaHUD.setHotbarSelectHandler(callback)
		end,
		setRangeLeaveHandler = function(_self: FiestaHUDController, callback: () -> ())
			FiestaHUD.setRangeLeaveHandler(callback)
		end,
		setTrainLeaveHandler = function(_self: FiestaHUDController, callback: () -> ())
			FiestaHUD.setTrainLeaveHandler(callback)
		end,
		setOnboardingBanner = function(
			_self: FiestaHUDController,
			visible: boolean,
			title: string?,
			subtitle: string?,
			highlightTopRight: boolean?
		)
			applyOnboardingBannerState(visible, title, subtitle, highlightTopRight)
		end,
		setOnboardingSkipHandler = function(_self: FiestaHUDController, callback: () -> ())
			FiestaHUD.setOnboardingSkipHandler(callback)
		end,

		destroy = function(_self: FiestaHUDController)
			stopModalSpin()
			stopOnboardingAnim()
			if globalHandlers.activeMusicVisualUpdater == topRight.updateMusicVisual then
				globalHandlers.activeMusicVisualUpdater = nil
			end
			screenGui:Destroy()
		end,
	}

	return controller
end

return FiestaHUD
