--!strict
--[=[
	FiestaHUD.luau
	16:9-budgeted classic Roblox simulator HUD for the Barangay Fiesta Hub:
	- Bottom-left: unified big-number PhpCounterPill with gold coin badge & live (+Php X/min)
	- Left-edge stack: chunky SHOP, INDEX, MAP, STATS buttons
	- Top-right: chunky GAMES / PLAZA / MY BAHAY + ♪ Music + Aa Big-Text (UIScale 1.0 <-> 1.16)
	- Bottom-right: primary DISPLAYED button -> DisplayedTrophiesModal with EQUIP BEST
	- Temporary [TEMP] +100T Php QA helper button (marked for removal before release)
	- Modals: Sequential Game Selector (5-step ladder), Per-Game Stat Checker, World Map Teleporter (9 zones),
	  Displayed Trophies Drawer, 5-tier Gacha Palayok with 3D ViewportFrame icons, 48-trophy Rarity Index,
	  and Sari-Sari Store
	- Uses ONLY Enum.Font.FredokaOne, Enum.Font.Cartoon, and Enum.Font.SourceSansBold
]=]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local GameConfig = require(ReplicatedStorage:WaitForChild("Config"):WaitForChild("GameConfig"))

export type MinigameId = GameConfig.MinigameId
export type ShopItemId = GameConfig.ShopItemId
export type GachaCrateId = GameConfig.GachaCrateId
export type TrophyId = GameConfig.TrophyId

export type TrophyOwnedState = {
	level: number,
	bestVariant: string,
	count: number,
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
	unlockedGames: { [string]: boolean }?,
	gameStats: { [string]: GameStatEntry }?,
	displayedTrophies: { DisplayedTrophyEntry }?,
}

export type GachaRevealPayload = {
	trophyId: string,
	trophyName: string,
	rarity: string,
	variantId: string,
	variantLabel: string,
	variantMultiplier: number,
	phpPerMin: number,
	isDuplicate: boolean,
	newLevel: number,
	bonusPhp: number,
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
	setPlazaPrompt: (self: FiestaHUDController, promptText: string?, quickPlayLabel: string?) -> (),
	setArrivalHint: (self: FiestaHUDController, text: string?) -> (),
	setRangeHUD: (self: FiestaHUDController, visible: boolean, maxRangeStuds: number?, currentZoneName: string?) -> (),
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
	playGachaReveal: (self: FiestaHUDController, result: GachaRevealPayload) -> (),
	showServerBanner: (self: FiestaHUDController, text: string, accentColor: Color3?) -> (),
	showUpgradeCelebration: (self: FiestaHUDController, stageDef: GameConfig.BahayStageDef) -> (),
	showToast: (self: FiestaHUDController, message: string, bgColor: Color3?) -> (),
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
	destroy: (self: FiestaHUDController) -> (),
}

local FiestaHUD = {}

local musicMutedState = false
local musicToggleHandler: ((muted: boolean) -> ())? = nil
local activeMusicVisualUpdater: ((boolean) -> ())? = nil
local equipBestHandler: (() -> ())? = nil
local mapTeleportHandler: ((waypointId: string) -> ())? = nil
local unlockGameHandler: ((gameId: string) -> ())? = nil
-- [TEMP QA TEST HELPER - REMOVE BEFORE RELEASE]
local addInfiniteMoneyHandler: (() -> ())? = nil

function FiestaHUD.setMusicToggleHandler(callback: (muted: boolean) -> ())
	musicToggleHandler = callback
end

function FiestaHUD.setMusicMuted(muted: boolean)
	musicMutedState = muted
	if activeMusicVisualUpdater then
		activeMusicVisualUpdater(muted)
	end
end

function FiestaHUD.setEquipBestHandler(callback: () -> ())
	equipBestHandler = callback
end

function FiestaHUD.setMapTeleportHandler(callback: (waypointId: string) -> ())
	mapTeleportHandler = callback
end

function FiestaHUD.setUnlockGameHandler(callback: (gameId: string) -> ())
	unlockGameHandler = callback
end

-- [TEMP QA TEST HELPER - REMOVE BEFORE RELEASE]
function FiestaHUD.setAddInfiniteMoneyHandler(callback: () -> ())
	addInfiniteMoneyHandler = callback
end

local C = GameConfig.Colors

local TWEEN_POP = TweenInfo.new(0.24, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
local TWEEN_PRESS = TweenInfo.new(0.08, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local TWEEN_PULSE = TweenInfo.new(0.22, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
local TWEEN_SCALE = TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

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
	uiScale.Scale = startScale or 0.76
	TweenService:Create(uiScale, TWEEN_POP, { Scale = 1 }):Play()
end

local function attachButtonBounce(button: GuiButton)
	local uiScale = ensureUIScale(button)
	button.MouseEnter:Connect(function()
		TweenService:Create(uiScale, TWEEN_PRESS, { Scale = 1.06 }):Play()
	end)
	button.MouseLeave:Connect(function()
		TweenService:Create(uiScale, TWEEN_PRESS, { Scale = 1.0 }):Play()
	end)
	button.MouseButton1Down:Connect(function()
		TweenService:Create(uiScale, TWEEN_PRESS, { Scale = 0.92 }):Play()
	end)
	button.MouseButton1Up:Connect(function()
		TweenService:Create(uiScale, TWEEN_POP, { Scale = 1.04 }):Play()
	end)
end

local function styleBoldText(label: TextLabel | TextButton, font: Enum.Font)
	label.Font = font
	label.TextColor3 = C.White
	label.TextStrokeColor3 = C.DarkOutline
	label.TextStrokeTransparency = 0.06
end

local function formatPhp(amount: number): string
	return GameConfig.formatPhp(amount)
end

local function formatNum(amount: number): string
	return GameConfig.formatNumber(amount)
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

type ShopRowWidgets = {
	button: TextButton,
}

type GachaRowWidgets = {
	button: TextButton,
	price: number,
	preview: ViewportPreview,
}

type GameLadderWidgets = {
	card: Frame,
	cardStroke: UIStroke,
	stepBadge: TextLabel,
	starBadge: TextLabel,
	subLbl: TextLabel,
	statusLbl: TextLabel,
	playBtn: TextButton,
	teleportBtn: TextButton,
	unlockBtn: TextButton,
	preview: ViewportPreview,
}

type StatRowWidgets = {
	tierBadge: TextLabel,
	multBadge: TextLabel,
	statValueLbl: TextLabel,
	nextLbl: TextLabel,
	barFill: Frame,
	preview: ViewportPreview,
}

type IndexCardWidgets = {
	card: Frame,
	cardStroke: UIStroke,
	preview: ViewportPreview,
	renderedVariant: string?,
	renderedUnlocked: boolean?,
	starBadge: TextLabel,
	nameLbl: TextLabel,
	ratePill: TextLabel,
	lockedBadge: TextLabel,
	carryBtn: TextButton,
	placeBtn: TextButton,
}

local SILHOUETTE_DARK = Color3.fromRGB(22, 24, 30)
local SILHOUETTE_WELL_BG = Color3.fromRGB(206, 198, 186)
local UNLOCKED_AMBIENT = Color3.fromRGB(195, 195, 205)
local UNLOCKED_LIGHT = Color3.fromRGB(255, 250, 240)
local MUSIC_ACTIVE_COLOR = Color3.fromRGB(255, 148, 46)
local MUSIC_MUTED_COLOR = Color3.fromRGB(108, 56, 62)
local BIG_TEXT_OFF_COLOR = Color3.fromRGB(56, 189, 248)
local BIG_TEXT_ON_COLOR = Color3.fromRGB(34, 197, 94)
local STATS_BTN_COLOR = Color3.fromRGB(249, 115, 22)
local DISPLAYED_BTN_COLOR = Color3.fromRGB(37, 99, 235)
local TEMP_QA_COLOR = Color3.fromRGB(192, 38, 211)
local DARK_PILL_BG = Color3.fromRGB(22, 26, 38)

local CONTROL_REMINDERS: { [MinigameId]: string } = {
	PaloSebo = "Tap SPACE or CLIMB to beat the grease!",
	TumbangPreso = "Press SPACE to lock aim & throw! (SHIFT = Lock Aim)",
	LuksongTinik = "Press SPACE or JUMP right before the hurdle!",
	HampasPalayok = "Press SPACE or SWING when the pot hits the star!",
}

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

type RevealUIWidgets = {
	overlay: Frame,
	pot: TextLabel,
	rollLbl: TextLabel,
	card: Frame,
	rays: Frame,
	rarityBadge: TextLabel,
	trophyName: TextLabel,
	variantLbl: TextLabel,
	rateLbl: TextLabel,
	equipBtn: TextButton,
	continueBtn: TextButton,
	skipBtn: TextButton,
}

type TrainingUIWidgets = {
	layer: Frame,
	card: Frame,
	powerLbl: TextLabel,
	nextLbl: TextLabel,
	fill: Frame,
	leaveBtn: TextButton,
	bonusBtn: TextButton,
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
	meterTrack.Position = UDim2.fromOffset(12, 27)
	meterTrack.Size = UDim2.new(1, -24, 0, 18)
	meterTrack.BackgroundColor3 = C.DarkOutline
	meterTrack.BorderSizePixel = 0
	meterTrack.Parent = meterCard
	addCorner(meterTrack, 9)

	local sweetSpot = Instance.new("Frame")
	sweetSpot.Position = UDim2.fromScale(0.4, 0)
	sweetSpot.Size = UDim2.fromScale(0.2, 1)
	sweetSpot.BackgroundColor3 = C.SunYellow
	sweetSpot.BorderSizePixel = 0
	sweetSpot.Visible = false
	sweetSpot.Parent = meterTrack
	addCorner(sweetSpot, 6)

	local meterFill = Instance.new("Frame")
	meterFill.Size = UDim2.fromScale(0.5, 1)
	meterFill.BackgroundColor3 = C.LeafGreen
	meterFill.BorderSizePixel = 0
	meterFill.Parent = meterTrack
	addCorner(meterFill, 9)

	local meterNeedle = Instance.new("Frame")
	meterNeedle.AnchorPoint = Vector2.new(0.5, 0.5)
	meterNeedle.Position = UDim2.fromScale(0.5, 0.5)
	meterNeedle.Size = UDim2.fromOffset(9, 24)
	meterNeedle.BackgroundColor3 = C.White
	meterNeedle.BorderSizePixel = 0
	meterNeedle.Visible = false
	meterNeedle.Parent = meterTrack
	addCorner(meterNeedle, 4)
	addStroke(meterNeedle, 2.2)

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

local function buildRevealUI(screenGui: ScreenGui): RevealUIWidgets
	local revealOverlay = Instance.new("Frame")
	revealOverlay.Name = "GachaRevealOverlay"
	revealOverlay.Size = UDim2.fromScale(1, 1)
	revealOverlay.BackgroundColor3 = Color3.fromRGB(16, 12, 20)
	revealOverlay.BackgroundTransparency = 0.25
	revealOverlay.Visible = false
	revealOverlay.ZIndex = 70
	revealOverlay.Parent = screenGui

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
	revealCard.AnchorPoint = Vector2.new(0.5, 0.5)
	revealCard.Position = UDim2.fromScale(0.5, 0.5)
	revealCard.Size = UDim2.fromScale(0.72, 0.76)
	revealCard.BackgroundColor3 = C.Cream
	revealCard.BorderSizePixel = 0
	revealCard.Visible = false
	revealCard.ZIndex = 74
	revealCard.Parent = revealOverlay
	addCorner(revealCard, 22)
	addStroke(revealCard, 4, C.SunYellow)
	addSizeConstraint(revealCard, Vector2.new(280, 230), Vector2.new(430, 310))

	local revealRays = Instance.new("Frame")
	revealRays.AnchorPoint = Vector2.new(0.5, 0.5)
	revealRays.Position = UDim2.fromScale(0.5, 0.36)
	revealRays.Size = UDim2.fromOffset(130, 130)
	revealRays.BackgroundColor3 = C.SunYellow
	revealRays.BackgroundTransparency = 0.65
	revealRays.BorderSizePixel = 0
	revealRays.ZIndex = 74
	revealRays.Parent = revealCard
	addCorner(revealRays, 28)

	local revealRarityBadge = Instance.new("TextLabel")
	revealRarityBadge.AnchorPoint = Vector2.new(0.5, 0)
	revealRarityBadge.Position = UDim2.new(0.5, 0, 0, 14)
	revealRarityBadge.Size = UDim2.fromOffset(170, 34)
	revealRarityBadge.BackgroundColor3 = C.SunYellow
	revealRarityBadge.BorderSizePixel = 0
	revealRarityBadge.Text = "LEGENDARY"
	revealRarityBadge.TextSize = 19
	revealRarityBadge.ZIndex = 75
	styleBoldText(revealRarityBadge, Enum.Font.FredokaOne)
	revealRarityBadge.Parent = revealCard
	addCorner(revealRarityBadge, 12)
	addStroke(revealRarityBadge, 2.5)

	local revealTrophyName = Instance.new("TextLabel")
	revealTrophyName.BackgroundTransparency = 1
	revealTrophyName.Position = UDim2.new(0, 16, 0, 62)
	revealTrophyName.Size = UDim2.new(1, -32, 0, 44)
	revealTrophyName.Font = Enum.Font.FredokaOne
	revealTrophyName.Text = "Celestial Bakunawa"
	revealTrophyName.TextColor3 = C.DarkOutline
	revealTrophyName.TextScaled = true
	revealTrophyName.ZIndex = 75
	revealTrophyName.Parent = revealCard

	local revealVariantLbl = Instance.new("TextLabel")
	revealVariantLbl.BackgroundTransparency = 1
	revealVariantLbl.Position = UDim2.new(0, 16, 0, 112)
	revealVariantLbl.Size = UDim2.new(1, -32, 0, 28)
	revealVariantLbl.Font = Enum.Font.SourceSansBold
	revealVariantLbl.Text = "GOLDEN VARIANT (1.5x)"
	revealVariantLbl.TextColor3 = C.FiestaRed
	revealVariantLbl.TextSize = 20
	revealVariantLbl.ZIndex = 75
	revealVariantLbl.Parent = revealCard

	local revealRateLbl = Instance.new("TextLabel")
	revealRateLbl.BackgroundTransparency = 1
	revealRateLbl.Position = UDim2.new(0, 16, 0, 144)
	revealRateLbl.Size = UDim2.new(1, -32, 0, 36)
	revealRateLbl.Font = Enum.Font.Cartoon
	revealRateLbl.Text = "+Php 140/min"
	revealRateLbl.TextColor3 = C.DarkOutline
	revealRateLbl.TextSize = 18
	revealRateLbl.TextWrapped = true
	revealRateLbl.ZIndex = 75
	revealRateLbl.Parent = revealCard

	local revealEquipBtn = Instance.new("TextButton")
	revealEquipBtn.AnchorPoint = Vector2.new(0, 1)
	revealEquipBtn.Position = UDim2.new(0, 18, 1, -16)
	revealEquipBtn.Size = UDim2.new(0.46, 0, 0, 48)
	revealEquipBtn.BackgroundColor3 = C.SkyBlue
	revealEquipBtn.BorderSizePixel = 0
	revealEquipBtn.AutoButtonColor = true
	revealEquipBtn.Text = "EQUIP / CARRY"
	revealEquipBtn.TextSize = 18
	revealEquipBtn.ZIndex = 76
	styleBoldText(revealEquipBtn, Enum.Font.FredokaOne)
	revealEquipBtn.Parent = revealCard
	addCorner(revealEquipBtn, 14)
	addStroke(revealEquipBtn, 2.8)
	attachButtonBounce(revealEquipBtn)

	local revealContinueBtn = Instance.new("TextButton")
	revealContinueBtn.AnchorPoint = Vector2.new(1, 1)
	revealContinueBtn.Position = UDim2.new(1, -18, 1, -16)
	revealContinueBtn.Size = UDim2.new(0.42, 0, 0, 48)
	revealContinueBtn.BackgroundColor3 = C.LeafGreen
	revealContinueBtn.BorderSizePixel = 0
	revealContinueBtn.AutoButtonColor = true
	revealContinueBtn.Text = "CONTINUE"
	revealContinueBtn.TextSize = 19
	revealContinueBtn.ZIndex = 76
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
	revealSkipBtn.ZIndex = 76
	styleBoldText(revealSkipBtn, Enum.Font.FredokaOne)
	revealSkipBtn.Parent = revealOverlay
	addCorner(revealSkipBtn, 10)
	addStroke(revealSkipBtn, 2, C.SunYellow)

	return {
		overlay = revealOverlay,
		pot = revealPot,
		rollLbl = revealRollLbl,
		card = revealCard,
		rays = revealRays,
		rarityBadge = revealRarityBadge,
		trophyName = revealTrophyName,
		variantLbl = revealVariantLbl,
		rateLbl = revealRateLbl,
		equipBtn = revealEquipBtn,
		continueBtn = revealContinueBtn,
		skipBtn = revealSkipBtn,
	}
end

local function buildTrainingUI(screenGui: ScreenGui): TrainingUIWidgets
	local trainingLayer = Instance.new("Frame")
	trainingLayer.Name = "TrainingCornerOverlay"
	trainingLayer.Size = UDim2.fromScale(1, 1)
	trainingLayer.BackgroundTransparency = 1
	trainingLayer.Visible = false
	trainingLayer.Parent = screenGui

	local trainCard = Instance.new("Frame")
	trainCard.Name = "TrainingHudCard"
	trainCard.AnchorPoint = Vector2.new(0.5, 1)
	trainCard.Position = UDim2.new(0.5, 0, 1, -14)
	trainCard.Size = UDim2.fromOffset(330, 86)
	trainCard.BackgroundColor3 = C.Cream
	trainCard.BorderSizePixel = 0
	trainCard.Parent = trainingLayer
	addCorner(trainCard, 15)
	addStroke(trainCard, 3)

	local trainPowerLbl = Instance.new("TextLabel")
	trainPowerLbl.BackgroundTransparency = 1
	trainPowerLbl.Position = UDim2.fromOffset(12, 6)
	trainPowerLbl.Size = UDim2.new(1, -24, 0, 24)
	trainPowerLbl.Font = Enum.Font.FredokaOne
	trainPowerLbl.Text = "THROW POWER: 0"
	trainPowerLbl.TextColor3 = C.DarkOutline
	trainPowerLbl.TextSize = 20
	trainPowerLbl.TextXAlignment = Enum.TextXAlignment.Left
	trainPowerLbl.Parent = trainCard

	local trainNextLbl = Instance.new("TextLabel")
	trainNextLbl.BackgroundTransparency = 1
	trainNextLbl.Position = UDim2.fromOffset(12, 31)
	trainNextLbl.Size = UDim2.new(1, -24, 0, 18)
	trainNextLbl.Font = Enum.Font.SourceSansBold
	trainNextLbl.Text = "NEXT: Barangay Champion Line (100)"
	trainNextLbl.TextColor3 = C.FiestaRed
	trainNextLbl.TextSize = 15
	trainNextLbl.TextXAlignment = Enum.TextXAlignment.Left
	trainNextLbl.Parent = trainCard

	local trainTrack = Instance.new("Frame")
	trainTrack.Position = UDim2.fromOffset(12, 54)
	trainTrack.Size = UDim2.new(1, -24, 0, 20)
	trainTrack.BackgroundColor3 = C.DarkOutline
	trainTrack.BorderSizePixel = 0
	trainTrack.Parent = trainCard
	addCorner(trainTrack, 10)

	local trainFill = Instance.new("Frame")
	trainFill.Size = UDim2.fromScale(0, 1)
	trainFill.BackgroundColor3 = C.SkyBlue
	trainFill.BorderSizePixel = 0
	trainFill.Parent = trainTrack
	addCorner(trainFill, 10)

	local leaveTrainBtn = Instance.new("TextButton")
	leaveTrainBtn.Name = "LeaveTrainingButton"
	leaveTrainBtn.AnchorPoint = Vector2.new(1, 1)
	leaveTrainBtn.Position = UDim2.new(1, -14, 1, -14)
	leaveTrainBtn.Size = UDim2.fromOffset(112, 46)
	leaveTrainBtn.BackgroundColor3 = C.FiestaRed
	leaveTrainBtn.BorderSizePixel = 0
	leaveTrainBtn.AutoButtonColor = true
	leaveTrainBtn.Text = "LEAVE"
	leaveTrainBtn.TextSize = 21
	styleBoldText(leaveTrainBtn, Enum.Font.FredokaOne)
	leaveTrainBtn.Parent = trainingLayer
	addCorner(leaveTrainBtn, 14)
	addStroke(leaveTrainBtn, 3)
	attachButtonBounce(leaveTrainBtn)

	local trainBonusBtn = Instance.new("TextButton")
	trainBonusBtn.Name = "TrainingBonusButton"
	trainBonusBtn.AnchorPoint = Vector2.new(0.5, 0.5)
	trainBonusBtn.Position = UDim2.fromScale(0.62, 0.42)
	trainBonusBtn.Size = UDim2.fromOffset(138, 48)
	trainBonusBtn.BackgroundColor3 = C.SunYellow
	trainBonusBtn.BorderSizePixel = 0
	trainBonusBtn.AutoButtonColor = true
	trainBonusBtn.Text = "x2 BONUS!"
	trainBonusBtn.TextSize = 21
	trainBonusBtn.Visible = false
	trainBonusBtn.ZIndex = 45
	styleBoldText(trainBonusBtn, Enum.Font.FredokaOne)
	trainBonusBtn.Parent = trainingLayer
	addCorner(trainBonusBtn, 16)
	addStroke(trainBonusBtn, 3.2, C.FiestaRed)
	attachButtonBounce(trainBonusBtn)

	return {
		layer = trainingLayer,
		card = trainCard,
		powerLbl = trainPowerLbl,
		nextLbl = trainNextLbl,
		fill = trainFill,
		leaveBtn = leaveTrainBtn,
		bonusBtn = trainBonusBtn,
	}
end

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

	local stroke = addStroke(container, 2.2, strokeColor)

	local viewport = Instance.new("ViewportFrame")
	viewport.Name = "PreviewViewport"
	viewport.Size = UDim2.fromScale(1, 1)
	viewport.BackgroundTransparency = 1
	viewport.BorderSizePixel = 0
	viewport.LightDirection = Vector3.new(-1, -1.2, -1).Unit
	viewport.Ambient = UNLOCKED_AMBIENT
	viewport.LightColor = UNLOCKED_LIGHT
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
		preview.viewport.Ambient = UNLOCKED_AMBIENT
		preview.viewport.LightColor = UNLOCKED_LIGHT
	else
		preview.viewport.ImageColor3 = Color3.new(0, 0, 0)
		preview.viewport.Ambient = Color3.new(0, 0, 0)
		preview.viewport.LightColor = Color3.new(0, 0, 0)
	end

	updatePreviewCamera(preview, spinAngle)
end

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
		latestBarya: number,
		latestLotId: number?,
		latestHouseStage: number,
		latestLotPhpPerMin: number,
		latestTrophies: { [string]: TrophyOwnedState },
		latestDisplayedOverride: { DisplayedTrophyEntry }?,
		latestUnlockedGames: { [string]: boolean },
		latestGameStats: { [string]: GameStatEntry },
		modalSpinAngle: number,
		modalSpinConn: RBXScriptConnection?,
		indexModelsInitialized: boolean,
		revealSerial: number,
		revealSkipRequested: boolean,
		revealCurrentTrophyId: TrophyId?,
		bannerSerial: number,
		upgradeBannerSerial: number,
		lastKnownHouseStage: number?,
		inActivityMode: boolean,
	} = {
		toastSerial = 0,
		lastToastMsg = nil,
		lastQuickPlayLabel = nil,
		onboardingDismissed = false,
		onboardingSerial = 0,
		latestBarya = GameConfig.StarterBarya,
		latestLotId = nil,
		latestHouseStage = 1,
		latestLotPhpPerMin = 0,
		latestTrophies = {},
		latestDisplayedOverride = nil,
		latestUnlockedGames = { TumbangPreso = true },
		latestGameStats = {},
		modalSpinAngle = 0,
		modalSpinConn = nil,
		indexModelsInitialized = false,
		revealSerial = 0,
		revealSkipRequested = false,
		revealCurrentTrophyId = nil,
		bannerSerial = 0,
		upgradeBannerSerial = 0,
		lastKnownHouseStage = nil,
		inActivityMode = false,
	}

	-- =========================================================================
	-- 1A. TOP-RIGHT CORNER: CHUNKY GAMES / PLAZA / MY BAHAY + ♪ MUSIC + Aa BIG TEXT
	-- =========================================================================
	local topCenterBar = Instance.new("Frame")
	topCenterBar.Name = "TopCenterNavBar"
	topCenterBar.AnchorPoint = Vector2.new(1, 0)
	topCenterBar.Position = UDim2.new(1, -12, 0, 8)
	topCenterBar.Size = UDim2.fromOffset(0, 38)
	topCenterBar.AutomaticSize = Enum.AutomaticSize.X
	topCenterBar.BackgroundTransparency = 1
	topCenterBar.Parent = screenGui

	do
		local tcLayout = Instance.new("UIListLayout")
		tcLayout.FillDirection = Enum.FillDirection.Horizontal
		tcLayout.HorizontalAlignment = Enum.HorizontalAlignment.Right
		tcLayout.VerticalAlignment = Enum.VerticalAlignment.Center
		tcLayout.Padding = UDim.new(0, 8)
		tcLayout.SortOrder = Enum.SortOrder.LayoutOrder
		tcLayout.Parent = topCenterBar
	end

	local gamesBtn = Instance.new("TextButton")
	gamesBtn.Name = "GamesSelectorButton"
	gamesBtn.Size = UDim2.fromOffset(112, 38)
	gamesBtn.BackgroundColor3 = C.SkyBlue
	gamesBtn.BorderSizePixel = 0
	gamesBtn.AutoButtonColor = true
	gamesBtn.Text = "GAMES"
	gamesBtn.TextSize = 19
	gamesBtn.LayoutOrder = 1
	styleBoldText(gamesBtn, Enum.Font.FredokaOne)
	gamesBtn.Parent = topCenterBar
	addCorner(gamesBtn, 12)
	addStroke(gamesBtn, 2.6)
	attachButtonBounce(gamesBtn)

	local plazaReturnBtn = Instance.new("TextButton")
	plazaReturnBtn.Name = "PlazaReturnButton"
	plazaReturnBtn.Size = UDim2.fromOffset(104, 38)
	plazaReturnBtn.BackgroundColor3 = C.SunYellow
	plazaReturnBtn.BorderSizePixel = 0
	plazaReturnBtn.AutoButtonColor = true
	plazaReturnBtn.Text = "PLAZA"
	plazaReturnBtn.TextSize = 19
	plazaReturnBtn.LayoutOrder = 2
	styleBoldText(plazaReturnBtn, Enum.Font.FredokaOne)
	plazaReturnBtn.Parent = topCenterBar
	addCorner(plazaReturnBtn, 12)
	addStroke(plazaReturnBtn, 2.6)
	attachButtonBounce(plazaReturnBtn)

	local homeReturnBtn = Instance.new("TextButton")
	homeReturnBtn.Name = "HomeReturnButton"
	homeReturnBtn.Size = UDim2.fromOffset(130, 38)
	homeReturnBtn.BackgroundColor3 = C.LeafGreen
	homeReturnBtn.BorderSizePixel = 0
	homeReturnBtn.AutoButtonColor = true
	homeReturnBtn.Text = "MY BAHAY"
	homeReturnBtn.TextSize = 19
	homeReturnBtn.LayoutOrder = 3
	styleBoldText(homeReturnBtn, Enum.Font.FredokaOne)
	homeReturnBtn.Parent = topCenterBar
	addCorner(homeReturnBtn, 12)
	addStroke(homeReturnBtn, 2.6)
	attachButtonBounce(homeReturnBtn)

	local updateMusicButtonVisual: (muted: boolean) -> ()
	do
		local musicMuteBtn = Instance.new("TextButton")
		musicMuteBtn.Name = "MusicMuteButton"
		musicMuteBtn.Size = UDim2.fromOffset(38, 38)
		musicMuteBtn.BackgroundColor3 = MUSIC_ACTIVE_COLOR
		musicMuteBtn.BorderSizePixel = 0
		musicMuteBtn.AutoButtonColor = true
		musicMuteBtn.Text = "♪"
		musicMuteBtn.TextSize = 20
		musicMuteBtn.LayoutOrder = 4
		styleBoldText(musicMuteBtn, Enum.Font.FredokaOne)
		musicMuteBtn.Parent = topCenterBar
		local musicCorner = Instance.new("UICorner")
		musicCorner.CornerRadius = UDim.new(0.5, 0)
		musicCorner.Parent = musicMuteBtn
		addStroke(musicMuteBtn, 2.6)
		attachButtonBounce(musicMuteBtn)

		local muteSlash = Instance.new("Frame")
		muteSlash.Name = "MuteSlash"
		muteSlash.AnchorPoint = Vector2.new(0.5, 0.5)
		muteSlash.Position = UDim2.fromScale(0.5, 0.5)
		muteSlash.Size = UDim2.fromOffset(26, 3)
		muteSlash.Rotation = -45
		muteSlash.BackgroundColor3 = C.FiestaRed
		muteSlash.BorderSizePixel = 0
		muteSlash.Visible = false
		muteSlash.ZIndex = 3
		muteSlash.Parent = musicMuteBtn
		addCorner(muteSlash, 2)
		addStroke(muteSlash, 1, C.White)

		updateMusicButtonVisual = function(muted: boolean)
			musicMuteBtn.BackgroundColor3 = if muted then MUSIC_MUTED_COLOR else MUSIC_ACTIVE_COLOR
			musicMuteBtn.TextTransparency = if muted then 0.35 else 0
			muteSlash.Visible = muted
		end

		activeMusicVisualUpdater = updateMusicButtonVisual
		updateMusicButtonVisual(musicMutedState)

		musicMuteBtn.MouseButton1Click:Connect(function()
			musicMutedState = not musicMutedState
			updateMusicButtonVisual(musicMutedState)
			if musicToggleHandler then
				musicToggleHandler(musicMutedState)
			end
		end)
	end

	-- Compact circular Aa Big-Text Toggle (1.0 <-> 1.16 UIScale)
	do
		local hudBigTextScale = Instance.new("UIScale")
		hudBigTextScale.Name = "HudBigTextScale"
		hudBigTextScale.Scale = 1.0
		hudBigTextScale.Parent = screenGui

		local bigTextEnabled = false
		local bigTextBtn = Instance.new("TextButton")
		bigTextBtn.Name = "BigTextToggleButton"
		bigTextBtn.Size = UDim2.fromOffset(38, 38)
		bigTextBtn.BackgroundColor3 = BIG_TEXT_OFF_COLOR
		bigTextBtn.BorderSizePixel = 0
		bigTextBtn.AutoButtonColor = true
		bigTextBtn.Text = "Aa"
		bigTextBtn.TextSize = 18
		bigTextBtn.LayoutOrder = 5
		styleBoldText(bigTextBtn, Enum.Font.FredokaOne)
		bigTextBtn.Parent = topCenterBar
		local btCorner = Instance.new("UICorner")
		btCorner.CornerRadius = UDim.new(0.5, 0)
		btCorner.Parent = bigTextBtn
		addStroke(bigTextBtn, 2.6)
		attachButtonBounce(bigTextBtn)

		bigTextBtn.MouseButton1Click:Connect(function()
			bigTextEnabled = not bigTextEnabled
			local targetScale = if bigTextEnabled then 1.16 else 1.0
			bigTextBtn.BackgroundColor3 = if bigTextEnabled then BIG_TEXT_ON_COLOR else BIG_TEXT_OFF_COLOR
			TweenService:Create(hudBigTextScale, TWEEN_SCALE, { Scale = targetScale }):Play()
		end)
	end

	-- =========================================================================
	-- 1B. BOTTOM-RIGHT: PRIMARY DISPLAYED BUTTON + [TEMP] +100T Php QA HELPER
	-- =========================================================================
	local displayedQuickBtn = Instance.new("TextButton")
	displayedQuickBtn.Name = "DisplayedQuickButton"
	displayedQuickBtn.AnchorPoint = Vector2.new(1, 1)
	displayedQuickBtn.Position = UDim2.new(1, -14, 1, -14)
	displayedQuickBtn.Size = UDim2.fromOffset(162, 50)
	displayedQuickBtn.BackgroundColor3 = DISPLAYED_BTN_COLOR
	displayedQuickBtn.BorderSizePixel = 0
	displayedQuickBtn.AutoButtonColor = true
	displayedQuickBtn.Text = "DISPLAYED"
	displayedQuickBtn.TextSize = 20
	displayedQuickBtn.Visible = true
	displayedQuickBtn.ZIndex = 35
	styleBoldText(displayedQuickBtn, Enum.Font.FredokaOne)
	displayedQuickBtn.Parent = screenGui
	addCorner(displayedQuickBtn, 15)
	addStroke(displayedQuickBtn, 3.2, C.SunYellow)
	attachButtonBounce(displayedQuickBtn)

	-- [TEMP QA TEST HELPER - REMOVE BEFORE RELEASE]
	local tempAddMoneyBtn = Instance.new("TextButton")
	tempAddMoneyBtn.Name = "TempAddMoneyButton"
	tempAddMoneyBtn.AnchorPoint = Vector2.new(1, 1)
	tempAddMoneyBtn.Position = UDim2.new(1, -14, 1, -72)
	tempAddMoneyBtn.Size = UDim2.fromOffset(162, 34)
	tempAddMoneyBtn.BackgroundColor3 = TEMP_QA_COLOR
	tempAddMoneyBtn.BorderSizePixel = 0
	tempAddMoneyBtn.AutoButtonColor = true
	tempAddMoneyBtn.Text = "[TEMP] +100T Php"
	tempAddMoneyBtn.TextSize = 15
	tempAddMoneyBtn.Visible = true
	tempAddMoneyBtn.ZIndex = 35
	styleBoldText(tempAddMoneyBtn, Enum.Font.SourceSansBold)
	tempAddMoneyBtn.Parent = screenGui
	addCorner(tempAddMoneyBtn, 11)
	addStroke(tempAddMoneyBtn, 2.4, C.SunYellow)
	attachButtonBounce(tempAddMoneyBtn)

	tempAddMoneyBtn.MouseButton1Click:Connect(function()
		if addInfiniteMoneyHandler then
			addInfiniteMoneyHandler()
		end
	end)

	-- =========================================================================
	-- 1C. BOTTOM-LEFT: UNIFIED BIG-NUMBER Php COUNTER PILL (COIN + Php + /min)
	-- =========================================================================
	local phpPill = Instance.new("Frame")
	phpPill.Name = "PhpCounterPill"
	phpPill.AnchorPoint = Vector2.new(0, 1)
	phpPill.Position = UDim2.new(0, 14, 1, -14)
	phpPill.Size = UDim2.fromOffset(0, 52)
	phpPill.AutomaticSize = Enum.AutomaticSize.X
	phpPill.BackgroundColor3 = DARK_PILL_BG
	phpPill.BorderSizePixel = 0
	phpPill.Parent = screenGui
	addCorner(phpPill, 16)
	addStroke(phpPill, 3.5, C.SunYellow)
	addPadding(phpPill, 9, 14, 0, 0)

	do
		local phpLayout = Instance.new("UIListLayout")
		phpLayout.FillDirection = Enum.FillDirection.Horizontal
		phpLayout.HorizontalAlignment = Enum.HorizontalAlignment.Left
		phpLayout.VerticalAlignment = Enum.VerticalAlignment.Center
		phpLayout.Padding = UDim.new(0, 10)
		phpLayout.SortOrder = Enum.SortOrder.LayoutOrder
		phpLayout.Parent = phpPill

		local coinBadge = Instance.new("TextLabel")
		coinBadge.Name = "GoldCoinBadge"
		coinBadge.Size = UDim2.fromOffset(34, 34)
		coinBadge.BackgroundColor3 = C.SunYellow
		coinBadge.BorderSizePixel = 0
		coinBadge.Text = "P"
		coinBadge.TextSize = 21
		coinBadge.LayoutOrder = 1
		styleBoldText(coinBadge, Enum.Font.FredokaOne)
		coinBadge.TextColor3 = Color3.fromRGB(112, 62, 10)
		coinBadge.TextStrokeColor3 = Color3.fromRGB(255, 244, 180)
		coinBadge.TextStrokeTransparency = 0.25
		coinBadge.Parent = phpPill
		local coinCorner = Instance.new("UICorner")
		coinCorner.CornerRadius = UDim.new(0.5, 0)
		coinCorner.Parent = coinBadge
		addStroke(coinBadge, 2.4, Color3.fromRGB(196, 134, 18))
	end

	local baryaValueLabel = Instance.new("TextLabel")
	baryaValueLabel.Name = "PhpValueLabel"
	baryaValueLabel.BackgroundTransparency = 1
	baryaValueLabel.Size = UDim2.fromOffset(0, 34)
	baryaValueLabel.AutomaticSize = Enum.AutomaticSize.X
	baryaValueLabel.Text = formatPhp(GameConfig.StarterBarya)
	baryaValueLabel.TextSize = 24
	baryaValueLabel.TextXAlignment = Enum.TextXAlignment.Left
	baryaValueLabel.LayoutOrder = 2
	styleBoldText(baryaValueLabel, Enum.Font.FredokaOne)
	baryaValueLabel.Parent = phpPill

	local incomeRatePill = Instance.new("TextLabel")
	incomeRatePill.Name = "PhpRateBadge"
	incomeRatePill.Size = UDim2.fromOffset(0, 28)
	incomeRatePill.AutomaticSize = Enum.AutomaticSize.X
	incomeRatePill.BackgroundColor3 = Color3.fromRGB(20, 62, 38)
	incomeRatePill.BorderSizePixel = 0
	incomeRatePill.Text = "(+" .. formatPhp(0) .. "/min)"
	incomeRatePill.TextSize = 16
	incomeRatePill.LayoutOrder = 3
	styleBoldText(incomeRatePill, Enum.Font.SourceSansBold)
	incomeRatePill.TextColor3 = Color3.fromRGB(134, 239, 172)
	incomeRatePill.Parent = phpPill
	addCorner(incomeRatePill, 10)
	addStroke(incomeRatePill, 1.8, C.LeafGreen)
	addPadding(incomeRatePill, 9, 9, 0, 0)

	-- =========================================================================
	-- 1D. LEFT-EDGE STACK: CHUNKY SHOP, INDEX, MAP, STATS (Y >= 76)
	-- =========================================================================
	local shopBtn: TextButton
	local indexBtn: TextButton
	local mapBtn: TextButton
	local statsBtn: TextButton
	do
		local leftEdgeStack = Instance.new("Frame")
		leftEdgeStack.Name = "LeftEdgeStack"
		leftEdgeStack.AnchorPoint = Vector2.new(0, 0)
		leftEdgeStack.Position = UDim2.new(0, 14, 0, 76)
		leftEdgeStack.Size = UDim2.fromOffset(96, 0)
		leftEdgeStack.AutomaticSize = Enum.AutomaticSize.Y
		leftEdgeStack.BackgroundTransparency = 1
		leftEdgeStack.Parent = screenGui

		local leftLayout = Instance.new("UIListLayout")
		leftLayout.FillDirection = Enum.FillDirection.Vertical
		leftLayout.HorizontalAlignment = Enum.HorizontalAlignment.Left
		leftLayout.VerticalAlignment = Enum.VerticalAlignment.Top
		leftLayout.Padding = UDim.new(0, 8)
		leftLayout.SortOrder = Enum.SortOrder.LayoutOrder
		leftLayout.Parent = leftEdgeStack

		local function makeLeftButton(name: string, label: string, bg: Color3, order: number): TextButton
			local btn = Instance.new("TextButton")
			btn.Name = name
			btn.Size = UDim2.fromOffset(92, 50)
			btn.BackgroundColor3 = bg
			btn.BorderSizePixel = 0
			btn.AutoButtonColor = true
			btn.Text = label
			btn.TextSize = 20
			btn.LayoutOrder = order
			styleBoldText(btn, Enum.Font.FredokaOne)
			btn.Parent = leftEdgeStack
			addCorner(btn, 14)
			addStroke(btn, 3)
			attachButtonBounce(btn)
			return btn
		end

		shopBtn = makeLeftButton("ShopToggleButton", "SHOP", C.LeafGreen, 1)
		indexBtn = makeLeftButton("IndexToggleButton", "INDEX", GameConfig.Rarities.Epic.color, 2)
		mapBtn = makeLeftButton("MapToggleButton", "MAP", C.SkyBlue, 3)
		statsBtn = makeLeftButton("StatsToggleButton", "STATS", STATS_BTN_COLOR, 4)
	end

	-- =========================================================================
	-- 1E. BOTTOM-LEFT COMPACT OPEN FIESTA RANGE HUD PILL (ZERO MODAL LOCKOUTS)
	-- =========================================================================
	local rangeHudPill = Instance.new("Frame")
	rangeHudPill.Name = "OpenRangeHUDPill"
	rangeHudPill.AnchorPoint = Vector2.new(0, 1)
	rangeHudPill.Position = UDim2.new(0, 14, 1, -74)
	rangeHudPill.Size = UDim2.fromOffset(0, 48)
	rangeHudPill.AutomaticSize = Enum.AutomaticSize.X
	rangeHudPill.BackgroundColor3 = DARK_PILL_BG
	rangeHudPill.BackgroundTransparency = 0.08
	rangeHudPill.BorderSizePixel = 0
	rangeHudPill.Visible = false
	rangeHudPill.ZIndex = 35
	rangeHudPill.Parent = screenGui
	addCorner(rangeHudPill, 12)
	addStroke(rangeHudPill, 2.6, C.SkyBlue)
	addPadding(rangeHudPill, 12, 12, 4, 4)

	do
		local rangeStack = Instance.new("UIListLayout")
		rangeStack.FillDirection = Enum.FillDirection.Vertical
		rangeStack.HorizontalAlignment = Enum.HorizontalAlignment.Left
		rangeStack.VerticalAlignment = Enum.VerticalAlignment.Center
		rangeStack.Padding = UDim.new(0, 1)
		rangeStack.SortOrder = Enum.SortOrder.LayoutOrder
		rangeStack.Parent = rangeHudPill
	end

	local rangeTitleLbl = Instance.new("TextLabel")
	rangeTitleLbl.Name = "RangeTitleLabel"
	rangeTitleLbl.BackgroundTransparency = 1
	rangeTitleLbl.Size = UDim2.fromOffset(0, 21)
	rangeTitleLbl.AutomaticSize = Enum.AutomaticSize.X
	rangeTitleLbl.Font = Enum.Font.FredokaOne
	rangeTitleLbl.Text = "OPEN RANGE · MAX 45m"
	rangeTitleLbl.TextColor3 = C.SunYellow
	rangeTitleLbl.TextStrokeColor3 = C.DarkOutline
	rangeTitleLbl.TextStrokeTransparency = 0.15
	rangeTitleLbl.TextSize = 18
	rangeTitleLbl.TextXAlignment = Enum.TextXAlignment.Left
	rangeTitleLbl.LayoutOrder = 1
	rangeTitleLbl.Parent = rangeHudPill

	local rangeHintLbl = Instance.new("TextLabel")
	rangeHintLbl.Name = "RangeHintLabel"
	rangeHintLbl.BackgroundTransparency = 1
	rangeHintLbl.Size = UDim2.fromOffset(0, 17)
	rangeHintLbl.AutomaticSize = Enum.AutomaticSize.X
	rangeHintLbl.Font = Enum.Font.SourceSansBold
	rangeHintLbl.Text = "CLICK / SPACE TO THROW"
	rangeHintLbl.TextColor3 = C.White
	rangeHintLbl.TextStrokeColor3 = C.DarkOutline
	rangeHintLbl.TextStrokeTransparency = 0.25
	rangeHintLbl.TextSize = 14
	rangeHintLbl.TextXAlignment = Enum.TextXAlignment.Left
	rangeHintLbl.LayoutOrder = 2
	rangeHintLbl.Parent = rangeHudPill

	-- =========================================================================
	-- 2. BOTTOM-CENTER PAD PROMPT & AUTO-FADING ARRIVAL HINT (CLAMPED TO 16:9)
	-- =========================================================================
	local plazaBar = Instance.new("Frame")
	plazaBar.Name = "PlazaPromptBar"
	plazaBar.AnchorPoint = Vector2.new(0.5, 1)
	plazaBar.Position = UDim2.new(0.5, 0, 1, -14)
	plazaBar.Size = UDim2.new(0.48, 0, 0, 56)
	plazaBar.BackgroundTransparency = 1
	plazaBar.Parent = screenGui
	addSizeConstraint(plazaBar, Vector2.new(200, 44), Vector2.new(430, 56))

	local quickPlayBtn = Instance.new("TextButton")
	quickPlayBtn.Name = "QuickPlayPadButton"
	quickPlayBtn.AnchorPoint = Vector2.new(0.5, 1)
	quickPlayBtn.Position = UDim2.new(0.5, 0, 1, 0)
	quickPlayBtn.Size = UDim2.new(0.84, 0, 0, 48)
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
	onboardingPill.Size = UDim2.new(1, 0, 0, 36)
	onboardingPill.BackgroundColor3 = C.Cream
	onboardingPill.BorderSizePixel = 0
	onboardingPill.AutoButtonColor = true
	onboardingPill.Font = Enum.Font.SourceSansBold
	onboardingPill.Text = "Walk down Fiesta Boulevard or click GAMES / MAP! [E]"
	onboardingPill.TextColor3 = C.DarkOutline
	onboardingPill.TextScaled = true
	onboardingPill.Visible = true
	onboardingPill.Parent = plazaBar
	addCorner(onboardingPill, 12)
	addStroke(onboardingPill, 2.5)
	popWidget(onboardingPill, 0.84)
	addPadding(onboardingPill, 10, 10, 5, 5)

	-- =========================================================================
	-- 3. ACTIVE MINIGAME OVERLAY (KEEPS CENTRAL 60%x60% COMPLETELY CLEAR)
	-- =========================================================================
	local mgUI = buildMinigameUI(screenGui)

	-- =========================================================================
	-- 4. COALESCED SINGLE TOAST PILL (NEVER STACKS)
	-- =========================================================================
	local toastLabel = Instance.new("TextLabel")
	toastLabel.Name = "RewardToast"
	toastLabel.AnchorPoint = Vector2.new(0.5, 0)
	toastLabel.Position = UDim2.new(0.5, 0, 0, 54)
	toastLabel.Size = UDim2.fromOffset(0, 42)
	toastLabel.AutomaticSize = Enum.AutomaticSize.X
	toastLabel.BackgroundColor3 = C.SunYellow
	toastLabel.BorderSizePixel = 0
	toastLabel.Text = "+Php 25"
	toastLabel.TextSize = 21
	toastLabel.TextScaled = true
	toastLabel.Visible = false
	toastLabel.ZIndex = 60
	styleBoldText(toastLabel, Enum.Font.FredokaOne)
	toastLabel.Parent = screenGui
	addCorner(toastLabel, 14)
	addStroke(toastLabel, 3)
	addSizeConstraint(toastLabel, Vector2.new(240, 40), Vector2.new(560, 46))
	addPadding(toastLabel, 14, 14, 4, 4)

	do
		local toastTextConstraint = Instance.new("UITextSizeConstraint")
		toastTextConstraint.MaxTextSize = 21
		toastTextConstraint.MinTextSize = 13
		toastTextConstraint.Parent = toastLabel
	end

	-- =========================================================================
	-- 5. SEQUENTIAL GAME SELECTOR MODAL (5-STEP LADDER + 3D ICONS + UNLOCK)
	-- =========================================================================
	local gamesModal = Instance.new("Frame")
	gamesModal.Name = "GameSelectorModal"
	gamesModal.AnchorPoint = Vector2.new(0.5, 0.5)
	gamesModal.Position = UDim2.fromScale(0.5, 0.5)
	gamesModal.Size = UDim2.fromScale(0.82, 0.84)
	gamesModal.BackgroundColor3 = C.Cream
	gamesModal.BorderSizePixel = 0
	gamesModal.Visible = false
	gamesModal.ZIndex = 50
	gamesModal.Parent = screenGui
	addCorner(gamesModal, 20)
	addStroke(gamesModal, 3.2)
	addSizeConstraint(gamesModal, Vector2.new(320, 250), Vector2.new(560, 490))

	local closeGamesBtn: TextButton
	local gameLadderCards: { [string]: GameLadderWidgets } = {}
	local gameCardPreviews: { ViewportPreview } = {}

	do
		local gamesBanner = Instance.new("Frame")
		gamesBanner.Size = UDim2.new(1, 0, 0, 54)
		gamesBanner.BackgroundColor3 = C.SkyBlue
		gamesBanner.BorderSizePixel = 0
		gamesBanner.Parent = gamesModal
		addCorner(gamesBanner, 18)
		addStroke(gamesBanner, 3)

		local gamesTitle = Instance.new("TextLabel")
		gamesTitle.BackgroundTransparency = 1
		gamesTitle.Position = UDim2.fromOffset(18, 0)
		gamesTitle.Size = UDim2.new(1, -76, 1, 0)
		gamesTitle.Text = "FIESTA GAMES LADDER"
		gamesTitle.TextSize = 25
		gamesTitle.TextXAlignment = Enum.TextXAlignment.Left
		styleBoldText(gamesTitle, Enum.Font.FredokaOne)
		gamesTitle.Parent = gamesBanner

		closeGamesBtn = Instance.new("TextButton")
		closeGamesBtn.AnchorPoint = Vector2.new(1, 0.5)
		closeGamesBtn.Position = UDim2.new(1, -10, 0.5, 0)
		closeGamesBtn.Size = UDim2.fromOffset(38, 38)
		closeGamesBtn.BackgroundColor3 = C.FiestaRed
		closeGamesBtn.BorderSizePixel = 0
		closeGamesBtn.Text = "X"
		closeGamesBtn.TextSize = 21
		styleBoldText(closeGamesBtn, Enum.Font.FredokaOne)
		closeGamesBtn.Parent = gamesBanner
		addCorner(closeGamesBtn, 12)
		addStroke(closeGamesBtn, 2.5)
		attachButtonBounce(closeGamesBtn)

		local gamesList = Instance.new("ScrollingFrame")
		gamesList.BackgroundTransparency = 1
		gamesList.Position = UDim2.fromOffset(12, 62)
		gamesList.Size = UDim2.new(1, -24, 1, -72)
		gamesList.CanvasSize = UDim2.fromOffset(0, 0)
		gamesList.AutomaticCanvasSize = Enum.AutomaticSize.Y
		gamesList.ScrollingDirection = Enum.ScrollingDirection.Y
		gamesList.ScrollBarThickness = 8
		gamesList.BorderSizePixel = 0
		gamesList.Parent = gamesModal
		addPadding(gamesList, 0, 10, 0, 8)

		local gamesLayout = Instance.new("UIListLayout")
		gamesLayout.Padding = UDim.new(0, 10)
		gamesLayout.SortOrder = Enum.SortOrder.LayoutOrder
		gamesLayout.Parent = gamesList

		for stepIdx, progId in ipairs(GameConfig.GameProgressionOrder) do
			local progDef = GameConfig.GameProgression[progId]
			local accent = progDef.accentColor
			local displayTitle = progDef.title
			local subtitleText = progDef.subtitle

			local card = Instance.new("Frame")
			card.Name = "GameStep_" .. progId
			card.Size = UDim2.new(1, -4, 0, 92)
			card.BackgroundColor3 = C.White
			card.BorderSizePixel = 0
			card.LayoutOrder = stepIdx
			card.Parent = gamesList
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
			mountPreviewModel(preview, iconModel, true, hudState.modalSpinAngle)
			table.insert(gameCardPreviews, preview)

			local stepBadge = Instance.new("TextLabel")
			stepBadge.Position = UDim2.fromOffset(4, 4)
			stepBadge.Size = UDim2.fromOffset(26, 20)
			stepBadge.BackgroundColor3 = DARK_PILL_BG
			stepBadge.BorderSizePixel = 0
			stepBadge.Text = "#" .. tostring(stepIdx)
			stepBadge.TextSize = 12
			stepBadge.ZIndex = 4
			styleBoldText(stepBadge, Enum.Font.FredokaOne)
			stepBadge.Parent = preview.container
			addCorner(stepBadge, 6)
			addStroke(stepBadge, 1.5, C.SunYellow)

			local nameLbl = Instance.new("TextLabel")
			nameLbl.BackgroundTransparency = 1
			nameLbl.Position = UDim2.fromOffset(92, 8)
			nameLbl.Size = UDim2.new(1, -242, 0, 26)
			nameLbl.Font = Enum.Font.FredokaOne
			nameLbl.Text = string.format("%d. %s", stepIdx, displayTitle)
			nameLbl.TextColor3 = C.DarkOutline
			nameLbl.TextSize = 19
			nameLbl.TextTruncate = Enum.TextTruncate.AtEnd
			nameLbl.TextXAlignment = Enum.TextXAlignment.Left
			nameLbl.Parent = card

			local starBadge = Instance.new("TextLabel")
			starBadge.Position = UDim2.fromOffset(92, 36)
			starBadge.Size = UDim2.fromOffset(118, 22)
			starBadge.BackgroundColor3 = C.SunYellow
			starBadge.BorderSizePixel = 0
			starBadge.Text = "★1 " .. progDef.statName
			starBadge.TextSize = 12
			styleBoldText(starBadge, Enum.Font.SourceSansBold)
			starBadge.TextColor3 = C.DarkOutline
			starBadge.TextStrokeTransparency = 1
			starBadge.Parent = card
			addCorner(starBadge, 7)
			addStroke(starBadge, 1.6)

			local statusLbl = Instance.new("TextLabel")
			statusLbl.BackgroundTransparency = 1
			statusLbl.Position = UDim2.fromOffset(92, 62)
			statusLbl.Size = UDim2.new(1, -242, 0, 22)
			statusLbl.Font = Enum.Font.Cartoon
			statusLbl.Text = subtitleText
			statusLbl.TextColor3 = Color3.fromRGB(92, 82, 74)
			statusLbl.TextSize = 13
			statusLbl.TextTruncate = Enum.TextTruncate.AtEnd
			statusLbl.TextXAlignment = Enum.TextXAlignment.Left
			statusLbl.Parent = card

			local playBtn = Instance.new("TextButton")
			playBtn.Name = "Play_" .. progId
			playBtn.AnchorPoint = Vector2.new(1, 0)
			playBtn.Position = UDim2.new(1, -10, 0, 8)
			playBtn.Size = UDim2.fromOffset(130, 40)
			playBtn.BackgroundColor3 = C.LeafGreen
			playBtn.BorderSizePixel = 0
			playBtn.AutoButtonColor = true
			playBtn.Text = "PLAY"
			playBtn.TextSize = 20
			styleBoldText(playBtn, Enum.Font.FredokaOne)
			playBtn.Parent = card
			addCorner(playBtn, 12)
			addStroke(playBtn, 2.6)
			attachButtonBounce(playBtn)

			local teleportBtn = Instance.new("TextButton")
			teleportBtn.Name = "Teleport_" .. progId
			teleportBtn.AnchorPoint = Vector2.new(1, 1)
			teleportBtn.Position = UDim2.new(1, -10, 1, -8)
			teleportBtn.Size = UDim2.fromOffset(130, 30)
			teleportBtn.BackgroundColor3 = C.SkyBlue
			teleportBtn.BorderSizePixel = 0
			teleportBtn.AutoButtonColor = true
			teleportBtn.Text = "TELEPORT"
			teleportBtn.TextSize = 15
			styleBoldText(teleportBtn, Enum.Font.FredokaOne)
			teleportBtn.Parent = card
			addCorner(teleportBtn, 10)
			addStroke(teleportBtn, 2.2)
			attachButtonBounce(teleportBtn)

			local unlockBtn = Instance.new("TextButton")
			unlockBtn.Name = "Unlock_" .. progId
			unlockBtn.AnchorPoint = Vector2.new(1, 0.5)
			unlockBtn.Position = UDim2.new(1, -10, 0.5, 0)
			unlockBtn.Size = UDim2.fromOffset(134, 54)
			unlockBtn.BackgroundColor3 = C.SunYellow
			unlockBtn.BorderSizePixel = 0
			unlockBtn.AutoButtonColor = true
			unlockBtn.Text = "UNLOCK\n" .. formatPhp(progDef.unlockCost)
			unlockBtn.TextSize = 15
			unlockBtn.TextWrapped = true
			unlockBtn.Visible = false
			styleBoldText(unlockBtn, Enum.Font.FredokaOne)
			unlockBtn.Parent = card
			addCorner(unlockBtn, 13)
			addStroke(unlockBtn, 2.6)
			attachButtonBounce(unlockBtn)

			playBtn.MouseButton1Click:Connect(function()
				gamesModal.Visible = false
				if progId == "OpenRange" then
					if mapTeleportHandler then
						mapTeleportHandler("OpenRange")
					end
				elseif callbacks.gameSelected then
					callbacks.gameSelected(progId :: MinigameId)
				end
			end)

			teleportBtn.MouseButton1Click:Connect(function()
				gamesModal.Visible = false
				if mapTeleportHandler then
					mapTeleportHandler(progId)
				end
			end)

			unlockBtn.MouseButton1Click:Connect(function()
				if unlockGameHandler then
					unlockGameHandler(progId)
				end
			end)

			gameLadderCards[progId] = {
				card = card,
				cardStroke = cardStroke,
				stepBadge = stepBadge,
				starBadge = starBadge,
				subLbl = nameLbl,
				statusLbl = statusLbl,
				playBtn = playBtn,
				teleportBtn = teleportBtn,
				unlockBtn = unlockBtn,
				preview = preview,
			}
		end
	end

	-- =========================================================================
	-- 5B. WORLD MAP & INSTANT TELEPORTER MODAL (9 WAYPOINTS)
	-- =========================================================================
	local mapModal = Instance.new("Frame")
	mapModal.Name = "WorldMapModal"
	mapModal.AnchorPoint = Vector2.new(0.5, 0.5)
	mapModal.Position = UDim2.fromScale(0.5, 0.5)
	mapModal.Size = UDim2.fromScale(0.84, 0.82)
	mapModal.BackgroundColor3 = C.Cream
	mapModal.BorderSizePixel = 0
	mapModal.Visible = false
	mapModal.ZIndex = 50
	mapModal.Parent = screenGui
	addCorner(mapModal, 20)
	addStroke(mapModal, 3.2)
	addSizeConstraint(mapModal, Vector2.new(330, 260), Vector2.new(580, 470))

	local closeMapBtn: TextButton
	do
		local mapBanner = Instance.new("Frame")
		mapBanner.Size = UDim2.new(1, 0, 0, 54)
		mapBanner.BackgroundColor3 = C.CourtBlue
		mapBanner.BorderSizePixel = 0
		mapBanner.Parent = mapModal
		addCorner(mapBanner, 18)
		addStroke(mapBanner, 3)

		local mapTitle = Instance.new("TextLabel")
		mapTitle.BackgroundTransparency = 1
		mapTitle.Position = UDim2.fromOffset(18, 0)
		mapTitle.Size = UDim2.new(1, -76, 1, 0)
		mapTitle.Text = "BARANGAY WORLD MAP"
		mapTitle.TextSize = 25
		mapTitle.TextXAlignment = Enum.TextXAlignment.Left
		styleBoldText(mapTitle, Enum.Font.FredokaOne)
		mapTitle.Parent = mapBanner

		closeMapBtn = Instance.new("TextButton")
		closeMapBtn.AnchorPoint = Vector2.new(1, 0.5)
		closeMapBtn.Position = UDim2.new(1, -10, 0.5, 0)
		closeMapBtn.Size = UDim2.fromOffset(38, 38)
		closeMapBtn.BackgroundColor3 = C.FiestaRed
		closeMapBtn.BorderSizePixel = 0
		closeMapBtn.Text = "X"
		closeMapBtn.TextSize = 21
		styleBoldText(closeMapBtn, Enum.Font.FredokaOne)
		closeMapBtn.Parent = mapBanner
		addCorner(closeMapBtn, 12)
		addStroke(closeMapBtn, 2.5)
		attachButtonBounce(closeMapBtn)

		local mapGrid = Instance.new("ScrollingFrame")
		mapGrid.Name = "WorldMapGrid"
		mapGrid.BackgroundTransparency = 1
		mapGrid.Position = UDim2.fromOffset(12, 62)
		mapGrid.Size = UDim2.new(1, -24, 1, -72)
		mapGrid.CanvasSize = UDim2.fromOffset(0, 0)
		mapGrid.AutomaticCanvasSize = Enum.AutomaticSize.Y
		mapGrid.ScrollingDirection = Enum.ScrollingDirection.Y
		mapGrid.ScrollBarThickness = 8
		mapGrid.BorderSizePixel = 0
		mapGrid.Parent = mapModal
		addPadding(mapGrid, 4, 12, 4, 10)

		local mapGridLayout = Instance.new("UIGridLayout")
		mapGridLayout.CellSize = UDim2.new(0.333, -7, 0, 114)
		mapGridLayout.CellPadding = UDim2.fromOffset(8, 10)
		mapGridLayout.FillDirection = Enum.FillDirection.Horizontal
		mapGridLayout.FillDirectionMaxCells = 3
		mapGridLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
		mapGridLayout.SortOrder = Enum.SortOrder.LayoutOrder
		mapGridLayout.Parent = mapGrid

		for i, wp in ipairs(GameConfig.MapWaypoints) do
			local wpColor = wp.accentColor
			local wpCard = Instance.new("TextButton")
			wpCard.Name = "Waypoint_" .. wp.id
			wpCard.BackgroundColor3 = C.White
			wpCard.BorderSizePixel = 0
			wpCard.AutoButtonColor = true
			wpCard.Text = ""
			wpCard.LayoutOrder = i
			wpCard.Parent = mapGrid
			addCorner(wpCard, 14)
			addStroke(wpCard, 2.8, wpColor)
			attachButtonBounce(wpCard)

			local headerStrip = Instance.new("Frame")
			headerStrip.Size = UDim2.new(1, 0, 0, 26)
			headerStrip.BackgroundColor3 = wpColor
			headerStrip.BorderSizePixel = 0
			headerStrip.Parent = wpCard
			addCorner(headerStrip, 12)

			local tagLbl = Instance.new("TextLabel")
			tagLbl.BackgroundTransparency = 1
			tagLbl.Size = UDim2.fromScale(1, 1)
			tagLbl.Text = wp.label
			tagLbl.TextSize = 13
			tagLbl.TextTruncate = Enum.TextTruncate.AtEnd
			styleBoldText(tagLbl, Enum.Font.FredokaOne)
			tagLbl.Parent = headerStrip

			local wpSub = Instance.new("TextLabel")
			wpSub.BackgroundTransparency = 1
			wpSub.Position = UDim2.fromOffset(8, 30)
			wpSub.Size = UDim2.new(1, -16, 0, 44)
			wpSub.Font = Enum.Font.Cartoon
			wpSub.Text = wp.subtitle
			wpSub.TextColor3 = C.DarkOutline
			wpSub.TextSize = 13
			wpSub.TextWrapped = true
			wpSub.Parent = wpCard

			local goPill = Instance.new("TextLabel")
			goPill.AnchorPoint = Vector2.new(0.5, 1)
			goPill.Position = UDim2.new(0.5, 0, 1, -8)
			goPill.Size = UDim2.new(1, -20, 0, 26)
			goPill.BackgroundColor3 = C.LeafGreen
			goPill.BorderSizePixel = 0
			goPill.Text = "TELEPORT"
			goPill.TextSize = 14
			styleBoldText(goPill, Enum.Font.FredokaOne)
			goPill.Parent = wpCard
			addCorner(goPill, 8)
			addStroke(goPill, 1.8)

			wpCard.MouseButton1Click:Connect(function()
				mapModal.Visible = false
				if mapTeleportHandler then
					mapTeleportHandler(wp.id)
				end
			end)
		end
	end

	-- =========================================================================
	-- 5C. PER-GAME STAT CHECKER MODAL (STATS)
	-- =========================================================================
	local statsModal = Instance.new("Frame")
	statsModal.Name = "StatsModal"
	statsModal.AnchorPoint = Vector2.new(0.5, 0.5)
	statsModal.Position = UDim2.fromScale(0.5, 0.5)
	statsModal.Size = UDim2.fromScale(0.82, 0.84)
	statsModal.BackgroundColor3 = C.Cream
	statsModal.BorderSizePixel = 0
	statsModal.Visible = false
	statsModal.ZIndex = 50
	statsModal.Parent = screenGui
	addCorner(statsModal, 20)
	addStroke(statsModal, 3.2)
	addSizeConstraint(statsModal, Vector2.new(320, 250), Vector2.new(560, 490))

	local closeStatsBtn: TextButton
	local statRows: { [string]: StatRowWidgets } = {}
	local statCardPreviews: { ViewportPreview } = {}

	do
		local statsBanner = Instance.new("Frame")
		statsBanner.Size = UDim2.new(1, 0, 0, 54)
		statsBanner.BackgroundColor3 = STATS_BTN_COLOR
		statsBanner.BorderSizePixel = 0
		statsBanner.Parent = statsModal
		addCorner(statsBanner, 18)
		addStroke(statsBanner, 3)

		local statsTitle = Instance.new("TextLabel")
		statsTitle.BackgroundTransparency = 1
		statsTitle.Position = UDim2.fromOffset(18, 0)
		statsTitle.Size = UDim2.new(1, -76, 1, 0)
		statsTitle.Text = "MY GAME STATS"
		statsTitle.TextSize = 25
		statsTitle.TextXAlignment = Enum.TextXAlignment.Left
		styleBoldText(statsTitle, Enum.Font.FredokaOne)
		statsTitle.Parent = statsBanner

		closeStatsBtn = Instance.new("TextButton")
		closeStatsBtn.AnchorPoint = Vector2.new(1, 0.5)
		closeStatsBtn.Position = UDim2.new(1, -10, 0.5, 0)
		closeStatsBtn.Size = UDim2.fromOffset(38, 38)
		closeStatsBtn.BackgroundColor3 = C.FiestaRed
		closeStatsBtn.BorderSizePixel = 0
		closeStatsBtn.Text = "X"
		closeStatsBtn.TextSize = 21
		styleBoldText(closeStatsBtn, Enum.Font.FredokaOne)
		closeStatsBtn.Parent = statsBanner
		addCorner(closeStatsBtn, 12)
		addStroke(closeStatsBtn, 2.5)
		attachButtonBounce(closeStatsBtn)

		local statsList = Instance.new("ScrollingFrame")
		statsList.BackgroundTransparency = 1
		statsList.Position = UDim2.fromOffset(12, 62)
		statsList.Size = UDim2.new(1, -24, 1, -72)
		statsList.CanvasSize = UDim2.fromOffset(0, 0)
		statsList.AutomaticCanvasSize = Enum.AutomaticSize.Y
		statsList.ScrollingDirection = Enum.ScrollingDirection.Y
		statsList.ScrollBarThickness = 8
		statsList.BorderSizePixel = 0
		statsList.Parent = statsModal
		addPadding(statsList, 0, 10, 0, 8)

		local statsLayout = Instance.new("UIListLayout")
		statsLayout.Padding = UDim.new(0, 10)
		statsLayout.SortOrder = Enum.SortOrder.LayoutOrder
		statsLayout.Parent = statsList

		for idx, progId in ipairs(GameConfig.GameProgressionOrder) do
			local progDef = GameConfig.GameProgression[progId]
			local accent = progDef.accentColor
			local displayTitle = progDef.title

			local card = Instance.new("Frame")
			card.Name = "StatCard_" .. progId
			card.Size = UDim2.new(1, -4, 0, 96)
			card.BackgroundColor3 = C.White
			card.BorderSizePixel = 0
			card.LayoutOrder = idx
			card.Parent = statsList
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
			mountPreviewModel(preview, iconModel, true, hudState.modalSpinAngle)
			table.insert(statCardPreviews, preview)

			local gameLbl = Instance.new("TextLabel")
			gameLbl.BackgroundTransparency = 1
			gameLbl.Position = UDim2.fromOffset(88, 8)
			gameLbl.Size = UDim2.new(1, -210, 0, 24)
			gameLbl.Font = Enum.Font.FredokaOne
			gameLbl.Text = displayTitle .. " · " .. progDef.statName
			gameLbl.TextColor3 = C.DarkOutline
			gameLbl.TextSize = 17
			gameLbl.TextTruncate = Enum.TextTruncate.AtEnd
			gameLbl.TextXAlignment = Enum.TextXAlignment.Left
			gameLbl.Parent = card

			local tierBadge = Instance.new("TextLabel")
			tierBadge.AnchorPoint = Vector2.new(1, 0)
			tierBadge.Position = UDim2.new(1, -10, 0, 8)
			tierBadge.Size = UDim2.fromOffset(106, 24)
			tierBadge.BackgroundColor3 = accent
			tierBadge.BorderSizePixel = 0
			tierBadge.Text = "TIER 1/5"
			tierBadge.TextSize = 13
			styleBoldText(tierBadge, Enum.Font.FredokaOne)
			tierBadge.Parent = card
			addCorner(tierBadge, 8)
			addStroke(tierBadge, 1.8)

			local statValueLbl = Instance.new("TextLabel")
			statValueLbl.BackgroundTransparency = 1
			statValueLbl.Position = UDim2.fromOffset(88, 34)
			statValueLbl.Size = UDim2.new(1, -210, 0, 20)
			statValueLbl.Font = Enum.Font.SourceSansBold
			statValueLbl.Text = progDef.statName .. ": 0"
			statValueLbl.TextColor3 = Color3.fromRGB(64, 58, 54)
			statValueLbl.TextSize = 15
			statValueLbl.TextXAlignment = Enum.TextXAlignment.Left
			statValueLbl.Parent = card

			local multBadge = Instance.new("TextLabel")
			multBadge.AnchorPoint = Vector2.new(1, 0)
			multBadge.Position = UDim2.new(1, -10, 0, 35)
			multBadge.Size = UDim2.fromOffset(106, 20)
			multBadge.BackgroundColor3 = C.LeafGreen
			multBadge.BorderSizePixel = 0
			multBadge.Text = "+0% MULT"
			multBadge.TextSize = 12
			styleBoldText(multBadge, Enum.Font.SourceSansBold)
			multBadge.Parent = card
			addCorner(multBadge, 7)
			addStroke(multBadge, 1.6)

			local barTrack = Instance.new("Frame")
			barTrack.Position = UDim2.fromOffset(88, 58)
			barTrack.Size = UDim2.new(1, -98, 0, 14)
			barTrack.BackgroundColor3 = C.DarkOutline
			barTrack.BorderSizePixel = 0
			barTrack.Parent = card
			addCorner(barTrack, 7)

			local barFill = Instance.new("Frame")
			barFill.Size = UDim2.fromScale(0, 1)
			barFill.BackgroundColor3 = accent
			barFill.BorderSizePixel = 0
			barFill.Parent = barTrack
			addCorner(barFill, 7)

			local nextLbl = Instance.new("TextLabel")
			nextLbl.BackgroundTransparency = 1
			nextLbl.Position = UDim2.fromOffset(88, 74)
			nextLbl.Size = UDim2.new(1, -98, 0, 18)
			nextLbl.Font = Enum.Font.Cartoon
			nextLbl.Text = "NEXT TIER: --"
			nextLbl.TextColor3 = C.FiestaRed
			nextLbl.TextSize = 13
			nextLbl.TextTruncate = Enum.TextTruncate.AtEnd
			nextLbl.TextXAlignment = Enum.TextXAlignment.Left
			nextLbl.Parent = card

			statRows[progId] = {
				tierBadge = tierBadge,
				multBadge = multBadge,
				statValueLbl = statValueLbl,
				nextLbl = nextLbl,
				barFill = barFill,
				preview = preview,
			}
		end
	end

	-- =========================================================================
	-- 5D. DISPLAYED TROPHIES DRAWER MODAL (SORTED HIGHEST Php/min + EQUIP BEST)
	-- =========================================================================
	local displayedModal = Instance.new("Frame")
	displayedModal.Name = "DisplayedTrophiesModal"
	displayedModal.AnchorPoint = Vector2.new(0.5, 0.5)
	displayedModal.Position = UDim2.fromScale(0.5, 0.5)
	displayedModal.Size = UDim2.fromScale(0.82, 0.84)
	displayedModal.BackgroundColor3 = C.Cream
	displayedModal.BorderSizePixel = 0
	displayedModal.Visible = false
	displayedModal.ZIndex = 50
	displayedModal.Parent = screenGui
	addCorner(displayedModal, 20)
	addStroke(displayedModal, 3.2)
	addSizeConstraint(displayedModal, Vector2.new(320, 260), Vector2.new(540, 480))

	local displayedSlotsPill: TextLabel
	local closeDisplayedBtn: TextButton
	local displayedTotalLbl: TextLabel
	do
		local displayedBanner = Instance.new("Frame")
		displayedBanner.Size = UDim2.new(1, 0, 0, 54)
		displayedBanner.BackgroundColor3 = DISPLAYED_BTN_COLOR
		displayedBanner.BorderSizePixel = 0
		displayedBanner.Parent = displayedModal
		addCorner(displayedBanner, 18)
		addStroke(displayedBanner, 3)

		local displayedTitle = Instance.new("TextLabel")
		displayedTitle.BackgroundTransparency = 1
		displayedTitle.Position = UDim2.fromOffset(16, 0)
		displayedTitle.Size = UDim2.new(1, -180, 1, 0)
		displayedTitle.Text = "DISPLAYED TROPHIES"
		displayedTitle.TextSize = 23
		displayedTitle.TextXAlignment = Enum.TextXAlignment.Left
		styleBoldText(displayedTitle, Enum.Font.FredokaOne)
		displayedTitle.Parent = displayedBanner

		displayedSlotsPill = Instance.new("TextLabel")
		displayedSlotsPill.AnchorPoint = Vector2.new(1, 0.5)
		displayedSlotsPill.Position = UDim2.new(1, -56, 0.5, 0)
		displayedSlotsPill.Size = UDim2.fromOffset(106, 30)
		displayedSlotsPill.BackgroundColor3 = DARK_PILL_BG
		displayedSlotsPill.BorderSizePixel = 0
		displayedSlotsPill.Text = "0/2 SLOTS"
		displayedSlotsPill.TextSize = 14
		styleBoldText(displayedSlotsPill, Enum.Font.SourceSansBold)
		displayedSlotsPill.Parent = displayedBanner
		addCorner(displayedSlotsPill, 9)
		addStroke(displayedSlotsPill, 2, C.SunYellow)

		closeDisplayedBtn = Instance.new("TextButton")
		closeDisplayedBtn.AnchorPoint = Vector2.new(1, 0.5)
		closeDisplayedBtn.Position = UDim2.new(1, -10, 0.5, 0)
		closeDisplayedBtn.Size = UDim2.fromOffset(38, 38)
		closeDisplayedBtn.BackgroundColor3 = C.FiestaRed
		closeDisplayedBtn.BorderSizePixel = 0
		closeDisplayedBtn.Text = "X"
		closeDisplayedBtn.TextSize = 21
		styleBoldText(closeDisplayedBtn, Enum.Font.FredokaOne)
		closeDisplayedBtn.Parent = displayedBanner
		addCorner(closeDisplayedBtn, 12)
		addStroke(closeDisplayedBtn, 2.5)
		attachButtonBounce(closeDisplayedBtn)
	end

	local displayedList = Instance.new("ScrollingFrame")
	displayedList.Name = "DisplayedTrophiesList"
	displayedList.BackgroundTransparency = 1
	displayedList.Position = UDim2.fromOffset(12, 62)
	displayedList.Size = UDim2.new(1, -24, 1, -134)
	displayedList.CanvasSize = UDim2.fromOffset(0, 0)
	displayedList.AutomaticCanvasSize = Enum.AutomaticSize.Y
	displayedList.ScrollingDirection = Enum.ScrollingDirection.Y
	displayedList.ScrollBarThickness = 8
	displayedList.BorderSizePixel = 0
	displayedList.Parent = displayedModal
	addPadding(displayedList, 0, 10, 0, 8)

	do
		local displayedLayout = Instance.new("UIListLayout")
		displayedLayout.Padding = UDim.new(0, 8)
		displayedLayout.SortOrder = Enum.SortOrder.LayoutOrder
		displayedLayout.Parent = displayedList

		-- Footer bar with total Php/min readout + chunky green EQUIP BEST button
		local displayedFooter = Instance.new("Frame")
		displayedFooter.AnchorPoint = Vector2.new(0.5, 1)
		displayedFooter.Position = UDim2.new(0.5, 0, 1, -10)
		displayedFooter.Size = UDim2.new(1, -24, 0, 56)
		displayedFooter.BackgroundColor3 = DARK_PILL_BG
		displayedFooter.BorderSizePixel = 0
		displayedFooter.Parent = displayedModal
		addCorner(displayedFooter, 14)
		addStroke(displayedFooter, 2.5, C.SunYellow)

		displayedTotalLbl = Instance.new("TextLabel")
		displayedTotalLbl.BackgroundTransparency = 1
		displayedTotalLbl.Position = UDim2.fromOffset(14, 0)
		displayedTotalLbl.Size = UDim2.new(1, -190, 1, 0)
		displayedTotalLbl.Font = Enum.Font.FredokaOne
		displayedTotalLbl.Text = "TOTAL: +Php 0/min"
		displayedTotalLbl.TextColor3 = Color3.fromRGB(134, 239, 172)
		displayedTotalLbl.TextStrokeColor3 = C.DarkOutline
		displayedTotalLbl.TextStrokeTransparency = 0.1
		displayedTotalLbl.TextSize = 19
		displayedTotalLbl.TextXAlignment = Enum.TextXAlignment.Left
		displayedTotalLbl.Parent = displayedFooter

		local equipBestDrawerBtn = Instance.new("TextButton")
		equipBestDrawerBtn.Name = "EquipBestDrawerButton"
		equipBestDrawerBtn.AnchorPoint = Vector2.new(1, 0.5)
		equipBestDrawerBtn.Position = UDim2.new(1, -8, 0.5, 0)
		equipBestDrawerBtn.Size = UDim2.fromOffset(168, 42)
		equipBestDrawerBtn.BackgroundColor3 = C.LeafGreen
		equipBestDrawerBtn.BorderSizePixel = 0
		equipBestDrawerBtn.AutoButtonColor = true
		equipBestDrawerBtn.Text = "EQUIP BEST"
		equipBestDrawerBtn.TextSize = 20
		styleBoldText(equipBestDrawerBtn, Enum.Font.FredokaOne)
		equipBestDrawerBtn.Parent = displayedFooter
		addCorner(equipBestDrawerBtn, 12)
		addStroke(equipBestDrawerBtn, 2.8)
		attachButtonBounce(equipBestDrawerBtn)

		equipBestDrawerBtn.MouseButton1Click:Connect(function()
			if equipBestHandler then
				equipBestHandler()
			end
		end)
	end

	local displayedPreviews: { ViewportPreview } = {}

	-- =========================================================================
	-- 6. RARITY-TIERED SARI-SARI STORE MODAL (RESPONSIVE <= 82% + SCROLLING)
	-- =========================================================================
	local shopModal = Instance.new("Frame")
	shopModal.Name = "SariSariShopModal"
	shopModal.AnchorPoint = Vector2.new(0.5, 0.5)
	shopModal.Position = UDim2.fromScale(0.5, 0.5)
	shopModal.Size = UDim2.fromScale(0.76, 0.82)
	shopModal.BackgroundColor3 = C.Cream
	shopModal.BorderSizePixel = 0
	shopModal.Visible = false
	shopModal.ZIndex = 50
	shopModal.Parent = screenGui
	addCorner(shopModal, 20)
	addStroke(shopModal, 3.2)
	addSizeConstraint(shopModal, Vector2.new(300, 220), Vector2.new(486, 440))

	local closeShopBtn: TextButton
	local shopRows: { [string]: ShopRowWidgets } = {}

	do
		local shopBanner = Instance.new("Frame")
		shopBanner.Size = UDim2.new(1, 0, 0, 54)
		shopBanner.BackgroundColor3 = C.FiestaRed
		shopBanner.BorderSizePixel = 0
		shopBanner.Parent = shopModal
		addCorner(shopBanner, 18)
		addStroke(shopBanner, 3)

		local shopTitle = Instance.new("TextLabel")
		shopTitle.BackgroundTransparency = 1
		shopTitle.Position = UDim2.fromOffset(18, 0)
		shopTitle.Size = UDim2.new(1, -76, 1, 0)
		shopTitle.Text = "SARI-SARI STORE"
		shopTitle.TextSize = 26
		shopTitle.TextXAlignment = Enum.TextXAlignment.Left
		styleBoldText(shopTitle, Enum.Font.FredokaOne)
		shopTitle.Parent = shopBanner

		closeShopBtn = Instance.new("TextButton")
		closeShopBtn.AnchorPoint = Vector2.new(1, 0.5)
		closeShopBtn.Position = UDim2.new(1, -10, 0.5, 0)
		closeShopBtn.Size = UDim2.fromOffset(38, 38)
		closeShopBtn.BackgroundColor3 = C.SunYellow
		closeShopBtn.BorderSizePixel = 0
		closeShopBtn.Text = "X"
		closeShopBtn.TextSize = 21
		styleBoldText(closeShopBtn, Enum.Font.FredokaOne)
		closeShopBtn.Parent = shopBanner
		addCorner(closeShopBtn, 12)
		addStroke(closeShopBtn, 2.5)
		attachButtonBounce(closeShopBtn)

		local shopList = Instance.new("ScrollingFrame")
		shopList.BackgroundTransparency = 1
		shopList.Position = UDim2.fromOffset(12, 64)
		shopList.Size = UDim2.new(1, -24, 1, -74)
		shopList.CanvasSize = UDim2.fromOffset(0, 0)
		shopList.AutomaticCanvasSize = Enum.AutomaticSize.Y
		shopList.ScrollingDirection = Enum.ScrollingDirection.Y
		shopList.ScrollBarThickness = 8
		shopList.BorderSizePixel = 0
		shopList.Parent = shopModal
		addPadding(shopList, 0, 10, 0, 8)

		local shopLayout = Instance.new("UIListLayout")
		shopLayout.Padding = UDim.new(0, 10)
		shopLayout.SortOrder = Enum.SortOrder.LayoutOrder
		shopLayout.Parent = shopList

		for i, item in ipairs(GameConfig.ShopItems) do
			local rarityDef = GameConfig.Rarities[item.rarity]
			local rarityColor = if rarityDef then rarityDef.color else item.accentColor
			local rarityLabel = if rarityDef then rarityDef.label else "COMMON"

			local card = Instance.new("Frame")
			card.Size = UDim2.new(1, -8, 0, 82)
			card.BackgroundColor3 = C.White
			card.BorderSizePixel = 0
			card.LayoutOrder = i
			card.Parent = shopList
			addCorner(card, 14)
			addStroke(card, 2.6)

			local swatch = Instance.new("Frame")
			swatch.AnchorPoint = Vector2.new(0, 0.5)
			swatch.Position = UDim2.new(0, 10, 0.5, 0)
			swatch.Size = UDim2.fromOffset(14, 58)
			swatch.BackgroundColor3 = rarityColor
			swatch.BorderSizePixel = 0
			swatch.Parent = card
			addCorner(swatch, 6)
			addStroke(swatch, 2.0)

			local rarityPill = Instance.new("TextLabel")
			rarityPill.Position = UDim2.fromOffset(32, 7)
			rarityPill.Size = UDim2.fromOffset(92, 20)
			rarityPill.BackgroundColor3 = rarityColor
			rarityPill.BorderSizePixel = 0
			rarityPill.Text = rarityLabel
			rarityPill.TextSize = 12
			styleBoldText(rarityPill, Enum.Font.SourceSansBold)
			rarityPill.Parent = card
			addCorner(rarityPill, 7)
			addStroke(rarityPill, 1.8)

			local nameLbl = Instance.new("TextLabel")
			nameLbl.BackgroundTransparency = 1
			nameLbl.Position = UDim2.fromOffset(32, 29)
			nameLbl.Size = UDim2.new(1, -162, 0, 24)
			nameLbl.Font = Enum.Font.FredokaOne
			nameLbl.Text = item.name
			nameLbl.TextColor3 = C.DarkOutline
			nameLbl.TextSize = 18
			nameLbl.TextXAlignment = Enum.TextXAlignment.Left
			nameLbl.Parent = card

			local descLbl = Instance.new("TextLabel")
			descLbl.BackgroundTransparency = 1
			descLbl.Position = UDim2.fromOffset(32, 53)
			descLbl.Size = UDim2.new(1, -162, 0, 22)
			descLbl.Font = Enum.Font.Cartoon
			descLbl.Text = item.description
			descLbl.TextColor3 = Color3.fromRGB(90, 78, 72)
			descLbl.TextSize = 13
			descLbl.TextTruncate = Enum.TextTruncate.AtEnd
			descLbl.TextXAlignment = Enum.TextXAlignment.Left
			descLbl.Parent = card

			local buyBtn = Instance.new("TextButton")
			buyBtn.AnchorPoint = Vector2.new(1, 0.5)
			buyBtn.Position = UDim2.new(1, -10, 0.5, 0)
			buyBtn.Size = UDim2.fromOffset(116, 46)
			buyBtn.BackgroundColor3 = C.LeafGreen
			buyBtn.BorderSizePixel = 0
			buyBtn.AutoButtonColor = true
			buyBtn.Text = formatPhp(item.price)
			buyBtn.TextSize = 18
			styleBoldText(buyBtn, Enum.Font.FredokaOne)
			buyBtn.Parent = card
			addCorner(buyBtn, 12)
			addStroke(buyBtn, 2.6)
			attachButtonBounce(buyBtn)

			buyBtn.MouseButton1Click:Connect(function()
				if callbacks.shopItem then
					callbacks.shopItem(item.id)
				end
			end)

			shopRows[item.id] = { button = buyBtn }
		end
	end

	-- =========================================================================
	-- 7. 48-TROPHY SILHOUETTE CARD-GRID INDEX MODAL (3 CARDS PER ROW)
	-- =========================================================================
	local indexModal = Instance.new("Frame")
	indexModal.Name = "RarityIndexModal"
	indexModal.AnchorPoint = Vector2.new(0.5, 0.5)
	indexModal.Position = UDim2.fromScale(0.5, 0.5)
	indexModal.Size = UDim2.fromScale(0.84, 0.84)
	indexModal.BackgroundColor3 = C.Cream
	indexModal.BorderSizePixel = 0
	indexModal.Visible = false
	indexModal.ZIndex = 50
	indexModal.Parent = screenGui
	addCorner(indexModal, 20)
	addStroke(indexModal, 3.2)
	addSizeConstraint(indexModal, Vector2.new(330, 260), Vector2.new(580, 495))

	local indexFoundPill: TextLabel
	local indexBonusPill: TextLabel
	local closeIndexBtn: TextButton
	local indexCards: { [string]: IndexCardWidgets } = {}
	local sortedTrophyIds: { TrophyId } = {}

	local function populateCardViewport(tid: TrophyId, widgets: IndexCardWidgets, variantId: string, unlocked: boolean)
		if widgets.renderedVariant ~= variantId then
			local model = GameConfig.buildTrophyModel(tid, variantId, 1)
			mountPreviewModel(widgets.preview, model, unlocked, hudState.modalSpinAngle)
			widgets.renderedVariant = variantId
			widgets.renderedUnlocked = unlocked
		elseif widgets.renderedUnlocked ~= unlocked then
			if unlocked then
				widgets.preview.viewport.ImageColor3 = Color3.new(1, 1, 1)
				widgets.preview.viewport.Ambient = UNLOCKED_AMBIENT
				widgets.preview.viewport.LightColor = UNLOCKED_LIGHT
			else
				widgets.preview.viewport.ImageColor3 = Color3.new(0, 0, 0)
				widgets.preview.viewport.Ambient = Color3.new(0, 0, 0)
				widgets.preview.viewport.LightColor = Color3.new(0, 0, 0)
			end
			widgets.renderedUnlocked = unlocked
		end
	end

	do
		local indexBanner = Instance.new("Frame")
		indexBanner.Size = UDim2.new(1, 0, 0, 52)
		indexBanner.BackgroundColor3 = GameConfig.Rarities.Epic.color
		indexBanner.BorderSizePixel = 0
		indexBanner.Parent = indexModal
		addCorner(indexBanner, 18)
		addStroke(indexBanner, 3)

		local indexHeaderCluster = Instance.new("Frame")
		indexHeaderCluster.BackgroundTransparency = 1
		indexHeaderCluster.Position = UDim2.fromOffset(14, 0)
		indexHeaderCluster.Size = UDim2.new(1, -184, 1, 0)
		indexHeaderCluster.ClipsDescendants = true
		indexHeaderCluster.Parent = indexBanner

		local indexHeaderLayout = Instance.new("UIListLayout")
		indexHeaderLayout.FillDirection = Enum.FillDirection.Horizontal
		indexHeaderLayout.HorizontalAlignment = Enum.HorizontalAlignment.Left
		indexHeaderLayout.VerticalAlignment = Enum.VerticalAlignment.Center
		indexHeaderLayout.Padding = UDim.new(0, 6)
		indexHeaderLayout.SortOrder = Enum.SortOrder.LayoutOrder
		indexHeaderLayout.Parent = indexHeaderCluster

		local indexTitle = Instance.new("TextLabel")
		indexTitle.Name = "IndexTitlePill"
		indexTitle.BackgroundTransparency = 1
		indexTitle.Size = UDim2.fromOffset(0, 32)
		indexTitle.AutomaticSize = Enum.AutomaticSize.X
		indexTitle.Text = "INDEX"
		indexTitle.TextSize = 24
		indexTitle.TextXAlignment = Enum.TextXAlignment.Left
		indexTitle.LayoutOrder = 1
		styleBoldText(indexTitle, Enum.Font.FredokaOne)
		indexTitle.Parent = indexHeaderCluster

		indexFoundPill = Instance.new("TextLabel")
		indexFoundPill.Name = "IndexFoundPill"
		indexFoundPill.Size = UDim2.fromOffset(0, 26)
		indexFoundPill.AutomaticSize = Enum.AutomaticSize.X
		indexFoundPill.BackgroundColor3 = SILHOUETTE_DARK
		indexFoundPill.BorderSizePixel = 0
		indexFoundPill.Text = "0/" .. tostring(#GameConfig.TrophyOrder) .. " FOUND"
		indexFoundPill.TextSize = 13
		indexFoundPill.LayoutOrder = 2
		styleBoldText(indexFoundPill, Enum.Font.SourceSansBold)
		indexFoundPill.Parent = indexHeaderCluster
		addCorner(indexFoundPill, 9)
		addStroke(indexFoundPill, 2, C.SunYellow)
		addPadding(indexFoundPill, 9, 9, 0, 0)

		indexBonusPill = Instance.new("TextLabel")
		indexBonusPill.Name = "IndexBonusPill"
		indexBonusPill.Size = UDim2.fromOffset(0, 26)
		indexBonusPill.AutomaticSize = Enum.AutomaticSize.X
		indexBonusPill.BackgroundColor3 = C.LeafGreen
		indexBonusPill.BorderSizePixel = 0
		indexBonusPill.Text = "+0% Php/min"
		indexBonusPill.TextSize = 13
		indexBonusPill.LayoutOrder = 3
		styleBoldText(indexBonusPill, Enum.Font.SourceSansBold)
		indexBonusPill.Parent = indexHeaderCluster
		addCorner(indexBonusPill, 9)
		addStroke(indexBonusPill, 2)
		addPadding(indexBonusPill, 9, 9, 0, 0)

		local equipBestIndexBtn = Instance.new("TextButton")
		equipBestIndexBtn.Name = "EquipBestIndexButton"
		equipBestIndexBtn.AnchorPoint = Vector2.new(1, 0.5)
		equipBestIndexBtn.Position = UDim2.new(1, -54, 0.5, 0)
		equipBestIndexBtn.Size = UDim2.fromOffset(118, 36)
		equipBestIndexBtn.BackgroundColor3 = C.LeafGreen
		equipBestIndexBtn.BorderSizePixel = 0
		equipBestIndexBtn.AutoButtonColor = true
		equipBestIndexBtn.Text = "EQUIP BEST"
		equipBestIndexBtn.TextSize = 15
		styleBoldText(equipBestIndexBtn, Enum.Font.FredokaOne)
		equipBestIndexBtn.Parent = indexBanner
		addCorner(equipBestIndexBtn, 11)
		addStroke(equipBestIndexBtn, 2.4)
		attachButtonBounce(equipBestIndexBtn)

		equipBestIndexBtn.MouseButton1Click:Connect(function()
			if equipBestHandler then
				equipBestHandler()
			end
		end)

		closeIndexBtn = Instance.new("TextButton")
		closeIndexBtn.AnchorPoint = Vector2.new(1, 0.5)
		closeIndexBtn.Position = UDim2.new(1, -10, 0.5, 0)
		closeIndexBtn.Size = UDim2.fromOffset(36, 36)
		closeIndexBtn.BackgroundColor3 = C.FiestaRed
		closeIndexBtn.BorderSizePixel = 0
		closeIndexBtn.Text = "X"
		closeIndexBtn.TextSize = 20
		styleBoldText(closeIndexBtn, Enum.Font.FredokaOne)
		closeIndexBtn.Parent = indexBanner
		addCorner(closeIndexBtn, 11)
		addStroke(closeIndexBtn, 2.4)
		attachButtonBounce(closeIndexBtn)

		local indexList = Instance.new("ScrollingFrame")
		indexList.Name = "IndexCardGrid"
		indexList.BackgroundTransparency = 1
		indexList.Position = UDim2.fromOffset(10, 60)
		indexList.Size = UDim2.new(1, -20, 1, -68)
		indexList.CanvasSize = UDim2.fromOffset(0, 0)
		indexList.AutomaticCanvasSize = Enum.AutomaticSize.Y
		indexList.ScrollingDirection = Enum.ScrollingDirection.Y
		indexList.ScrollBarThickness = 8
		indexList.BorderSizePixel = 0
		indexList.Parent = indexModal
		addPadding(indexList, 4, 12, 4, 10)

		local indexGridLayout = Instance.new("UIGridLayout")
		indexGridLayout.CellSize = UDim2.new(0.333, -6, 0, 168)
		indexGridLayout.CellPadding = UDim2.fromOffset(8, 8)
		indexGridLayout.FillDirection = Enum.FillDirection.Horizontal
		indexGridLayout.FillDirectionMaxCells = 3
		indexGridLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
		indexGridLayout.SortOrder = Enum.SortOrder.LayoutOrder
		indexGridLayout.Parent = indexList

		-- Sort TrophyOrder by RarityOrder so all 48 trophies are cleanly grouped Common -> Celestial
		local rarityRank: { [string]: number } = {}
		for rIdx, rId in ipairs(GameConfig.RarityOrder) do
			rarityRank[rId] = rIdx
		end
		for _, tid in ipairs(GameConfig.TrophyOrder) do
			table.insert(sortedTrophyIds, tid)
		end
		table.sort(sortedTrophyIds, function(a: TrophyId, b: TrophyId): boolean
			local ta = GameConfig.Trophies[a]
			local tb = GameConfig.Trophies[b]
			local ra = if ta then (rarityRank[ta.rarity] or 99) else 99
			local rb = if tb then (rarityRank[tb.rarity] or 99) else 99
			if ra ~= rb then
				return ra < rb
			end
			local pa = if ta then ta.basePhpPerMin else 0
			local pb = if tb then tb.basePhpPerMin else 0
			return pa < pb
		end)

		for orderIdx, tid in ipairs(sortedTrophyIds) do
			local trophy = GameConfig.Trophies[tid]
			local rarityDef = GameConfig.Rarities[trophy.rarity]
			local rarityColor = if rarityDef then rarityDef.color else trophy.primaryColor
			local rarityLabel = if rarityDef then rarityDef.label else "COMMON"

			local card = Instance.new("Frame")
			card.Name = "TrophyCard_" .. tid
			card.BackgroundColor3 = Color3.fromRGB(232, 226, 216)
			card.BorderSizePixel = 0
			card.LayoutOrder = orderIdx
			card.Parent = indexList
			addCorner(card, 14)

			local cardStroke = addStroke(card, 3.2, rarityColor)

			local rarityPill = Instance.new("TextLabel")
			rarityPill.Position = UDim2.fromOffset(6, 6)
			rarityPill.Size = UDim2.fromOffset(74, 18)
			rarityPill.BackgroundColor3 = rarityColor
			rarityPill.BorderSizePixel = 0
			rarityPill.Text = rarityLabel
			rarityPill.TextSize = 10
			styleBoldText(rarityPill, Enum.Font.SourceSansBold)
			rarityPill.Parent = card
			addCorner(rarityPill, 6)
			addStroke(rarityPill, 1.5)

			local starBadge = Instance.new("TextLabel")
			starBadge.AnchorPoint = Vector2.new(1, 0)
			starBadge.Position = UDim2.new(1, -6, 0, 6)
			starBadge.Size = UDim2.fromOffset(36, 18)
			starBadge.BackgroundColor3 = C.SunYellow
			starBadge.BorderSizePixel = 0
			starBadge.Text = "★1"
			starBadge.TextSize = 11
			starBadge.Visible = false
			styleBoldText(starBadge, Enum.Font.FredokaOne)
			starBadge.Parent = card
			addCorner(starBadge, 6)
			addStroke(starBadge, 1.5)

			local preview = createViewportPreview(
				card,
				UDim2.new(1, -24, 0, 64),
				UDim2.new(0.5, 0, 0, 26),
				Vector2.new(0.5, 0),
				SILHOUETTE_WELL_BG,
				rarityColor,
				12,
				(orderIdx - 1) * 0.42
			)
			preview.container.Name = "SilhouetteBadge"
			preview.viewport.Name = "TrophyViewport"

			local nameLbl = Instance.new("TextLabel")
			nameLbl.BackgroundTransparency = 1
			nameLbl.Position = UDim2.fromOffset(6, 92)
			nameLbl.Size = UDim2.new(1, -12, 0, 18)
			nameLbl.Font = Enum.Font.FredokaOne
			nameLbl.Text = "???"
			nameLbl.TextColor3 = Color3.fromRGB(96, 90, 86)
			nameLbl.TextSize = 13
			nameLbl.TextTruncate = Enum.TextTruncate.AtEnd
			nameLbl.Parent = card

			local ratePill = Instance.new("TextLabel")
			ratePill.AnchorPoint = Vector2.new(0.5, 0)
			ratePill.Position = UDim2.new(0.5, 0, 0, 111)
			ratePill.Size = UDim2.new(1, -14, 0, 18)
			ratePill.BackgroundColor3 = C.Cream
			ratePill.BorderSizePixel = 0
			ratePill.Font = Enum.Font.SourceSansBold
			ratePill.Text = "+Php 0/min"
			ratePill.TextColor3 = C.DarkOutline
			ratePill.TextSize = 12
			ratePill.Visible = false
			ratePill.Parent = card
			addCorner(ratePill, 6)
			addStroke(ratePill, 1.4, C.LeafGreen)

			local lockedBadge = Instance.new("TextLabel")
			lockedBadge.AnchorPoint = Vector2.new(0.5, 1)
			lockedBadge.Position = UDim2.new(0.5, 0, 1, -6)
			lockedBadge.Size = UDim2.new(1, -14, 0, 24)
			lockedBadge.BackgroundColor3 = SILHOUETTE_DARK
			lockedBadge.BorderSizePixel = 0
			lockedBadge.Text = "LOCKED"
			lockedBadge.TextSize = 12
			styleBoldText(lockedBadge, Enum.Font.FredokaOne)
			lockedBadge.Parent = card
			addCorner(lockedBadge, 8)
			addStroke(lockedBadge, 1.6)

			local carryBtn = Instance.new("TextButton")
			carryBtn.AnchorPoint = Vector2.new(0, 1)
			carryBtn.Position = UDim2.new(0, 6, 1, -6)
			carryBtn.Size = UDim2.new(0.5, -8, 0, 26)
			carryBtn.BackgroundColor3 = C.SkyBlue
			carryBtn.BorderSizePixel = 0
			carryBtn.AutoButtonColor = true
			carryBtn.Text = "CARRY"
			carryBtn.TextSize = 12
			carryBtn.Visible = false
			styleBoldText(carryBtn, Enum.Font.FredokaOne)
			carryBtn.Parent = card
			addCorner(carryBtn, 8)
			addStroke(carryBtn, 1.8)
			attachButtonBounce(carryBtn)

			local placeBtn = Instance.new("TextButton")
			placeBtn.AnchorPoint = Vector2.new(1, 1)
			placeBtn.Position = UDim2.new(1, -6, 1, -6)
			placeBtn.Size = UDim2.new(0.5, -8, 0, 26)
			placeBtn.BackgroundColor3 = C.LeafGreen
			placeBtn.BorderSizePixel = 0
			placeBtn.AutoButtonColor = true
			placeBtn.Text = "PLACE"
			placeBtn.TextSize = 12
			placeBtn.Visible = false
			styleBoldText(placeBtn, Enum.Font.FredokaOne)
			placeBtn.Parent = card
			addCorner(placeBtn, 8)
			addStroke(placeBtn, 1.8)
			attachButtonBounce(placeBtn)

			carryBtn.MouseButton1Click:Connect(function()
				if callbacks.trophyCarry then
					callbacks.trophyCarry(tid)
				end
			end)
			placeBtn.MouseButton1Click:Connect(function()
				if callbacks.trophyPlace then
					callbacks.trophyPlace(tid)
				end
			end)

			indexCards[tid] = {
				card = card,
				cardStroke = cardStroke,
				preview = preview,
				renderedVariant = nil,
				renderedUnlocked = nil,
				starBadge = starBadge,
				nameLbl = nameLbl,
				ratePill = ratePill,
				lockedBadge = lockedBadge,
				carryBtn = carryBtn,
				placeBtn = placeBtn,
			}
		end
	end

	-- =========================================================================
	-- 7B. GACHA PALAYOK MODAL (5 TIERS + 3D VIEWPORTFRAME CRATE ICONS)
	-- =========================================================================
	local gachaModal = Instance.new("Frame")
	gachaModal.Name = "GachaPalayokModal"
	gachaModal.AnchorPoint = Vector2.new(0.5, 0.5)
	gachaModal.Position = UDim2.fromScale(0.5, 0.5)
	gachaModal.Size = UDim2.fromScale(0.80, 0.84)
	gachaModal.BackgroundColor3 = C.Cream
	gachaModal.BorderSizePixel = 0
	gachaModal.Visible = false
	gachaModal.ZIndex = 50
	gachaModal.Parent = screenGui
	addCorner(gachaModal, 20)
	addStroke(gachaModal, 3.2)
	addSizeConstraint(gachaModal, Vector2.new(310, 240), Vector2.new(540, 480))

	local closeGachaBtn: TextButton
	local gachaRows: { [string]: GachaRowWidgets } = {}
	local gachaPreviews: { ViewportPreview } = {}

	do
		local gachaBanner = Instance.new("Frame")
		gachaBanner.Size = UDim2.new(1, 0, 0, 54)
		gachaBanner.BackgroundColor3 = GameConfig.Rarities.Epic.color
		gachaBanner.BorderSizePixel = 0
		gachaBanner.Parent = gachaModal
		addCorner(gachaBanner, 18)
		addStroke(gachaBanner, 3)

		local gachaTitle = Instance.new("TextLabel")
		gachaTitle.BackgroundTransparency = 1
		gachaTitle.Position = UDim2.fromOffset(18, 0)
		gachaTitle.Size = UDim2.new(1, -76, 1, 0)
		gachaTitle.Text = "GACHA PALAYOK!"
		gachaTitle.TextSize = 26
		gachaTitle.TextXAlignment = Enum.TextXAlignment.Left
		styleBoldText(gachaTitle, Enum.Font.FredokaOne)
		gachaTitle.Parent = gachaBanner

		closeGachaBtn = Instance.new("TextButton")
		closeGachaBtn.AnchorPoint = Vector2.new(1, 0.5)
		closeGachaBtn.Position = UDim2.new(1, -10, 0.5, 0)
		closeGachaBtn.Size = UDim2.fromOffset(38, 38)
		closeGachaBtn.BackgroundColor3 = C.FiestaRed
		closeGachaBtn.BorderSizePixel = 0
		closeGachaBtn.Text = "X"
		closeGachaBtn.TextSize = 21
		styleBoldText(closeGachaBtn, Enum.Font.FredokaOne)
		closeGachaBtn.Parent = gachaBanner
		addCorner(closeGachaBtn, 12)
		addStroke(closeGachaBtn, 2.5)
		attachButtonBounce(closeGachaBtn)

		local gachaList = Instance.new("ScrollingFrame")
		gachaList.BackgroundTransparency = 1
		gachaList.Position = UDim2.fromOffset(12, 64)
		gachaList.Size = UDim2.new(1, -24, 1, -74)
		gachaList.CanvasSize = UDim2.fromOffset(0, 0)
		gachaList.AutomaticCanvasSize = Enum.AutomaticSize.Y
		gachaList.ScrollingDirection = Enum.ScrollingDirection.Y
		gachaList.ScrollBarThickness = 8
		gachaList.BorderSizePixel = 0
		gachaList.Parent = gachaModal
		addPadding(gachaList, 0, 10, 0, 8)

		local gachaLayout = Instance.new("UIListLayout")
		gachaLayout.Padding = UDim.new(0, 10)
		gachaLayout.SortOrder = Enum.SortOrder.LayoutOrder
		gachaLayout.Parent = gachaList

		for i, crateId in ipairs(GameConfig.GachaCrateOrder) do
			local crate = GameConfig.GachaCrates[crateId]
			local card = Instance.new("Frame")
			card.Name = "CrateCard_" .. crateId
			card.Size = UDim2.new(1, -4, 0, 90)
			card.BackgroundColor3 = C.White
			card.BorderSizePixel = 0
			card.LayoutOrder = i
			card.Parent = gachaList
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
			mountPreviewModel(preview, crateModel, true, hudState.modalSpinAngle)
			table.insert(gachaPreviews, preview)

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
				if callbacks.gachaCrate then
					callbacks.gachaCrate(crateId)
				end
			end)

			gachaRows[crateId] = {
				button = smashBtn,
				price = crate.price,
				preview = preview,
			}
		end
	end

	-- =========================================================================
	-- 7C. 3-BEAT CINEMATIC GACHA REVEAL OVERLAY (SKIPPABLE AFTER BEAT 1)
	-- =========================================================================
	local revealUI = buildRevealUI(screenGui)

	-- =========================================================================
	-- 7D. SERVER-WIDE MYTHIC / CELESTIAL ANNOUNCEMENT BANNER
	-- =========================================================================
	local serverBanner = Instance.new("TextLabel")
	serverBanner.Name = "ServerAnnouncementBanner"
	serverBanner.AnchorPoint = Vector2.new(0.5, 0)
	serverBanner.Position = UDim2.new(0.5, 0, 0, 54)
	serverBanner.Size = UDim2.new(0.72, 0, 0, 42)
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

	-- =========================================================================
	-- 7E. BAHAY UPGRADE CELEBRATION BANNER (STAGE NAME + UNLOCKED PERK LABEL)
	-- =========================================================================
	local upgradeBanner = Instance.new("Frame")
	upgradeBanner.Name = "BahayUpgradeBanner"
	upgradeBanner.AnchorPoint = Vector2.new(0.5, 0)
	upgradeBanner.Position = UDim2.new(0.5, 0, 0, 54)
	upgradeBanner.Size = UDim2.new(0.72, 0, 0, 64)
	upgradeBanner.BackgroundColor3 = C.LeafGreen
	upgradeBanner.BorderSizePixel = 0
	upgradeBanner.Visible = false
	upgradeBanner.ZIndex = 66
	upgradeBanner.Parent = screenGui
	addCorner(upgradeBanner, 16)
	addStroke(upgradeBanner, 3.2)
	addSizeConstraint(upgradeBanner, Vector2.new(280, 56), Vector2.new(520, 68))
	addPadding(upgradeBanner, 14, 14, 5, 5)

	local upgradeBannerTitle = Instance.new("TextLabel")
	upgradeBannerTitle.Name = "UpgradeBannerTitle"
	upgradeBannerTitle.BackgroundTransparency = 1
	upgradeBannerTitle.Position = UDim2.fromOffset(0, 0)
	upgradeBannerTitle.Size = UDim2.new(1, 0, 0, 28)
	upgradeBannerTitle.Text = "BAHAY UPGRADED!"
	upgradeBannerTitle.TextSize = 20
	upgradeBannerTitle.TextTruncate = Enum.TextTruncate.AtEnd
	upgradeBannerTitle.ZIndex = 67
	styleBoldText(upgradeBannerTitle, Enum.Font.FredokaOne)
	upgradeBannerTitle.Parent = upgradeBanner

	local upgradeBannerPerk = Instance.new("TextLabel")
	upgradeBannerPerk.Name = "UpgradeBannerPerk"
	upgradeBannerPerk.BackgroundTransparency = 1
	upgradeBannerPerk.Position = UDim2.fromOffset(0, 30)
	upgradeBannerPerk.Size = UDim2.new(1, 0, 0, 22)
	upgradeBannerPerk.Font = Enum.Font.SourceSansBold
	upgradeBannerPerk.Text = "4 Pedestals · +15% AFK Php & Train"
	upgradeBannerPerk.TextColor3 = C.SunYellow
	upgradeBannerPerk.TextStrokeColor3 = C.DarkOutline
	upgradeBannerPerk.TextStrokeTransparency = 0.1
	upgradeBannerPerk.TextSize = 15
	upgradeBannerPerk.TextTruncate = Enum.TextTruncate.AtEnd
	upgradeBannerPerk.ZIndex = 67
	upgradeBannerPerk.Parent = upgradeBanner

	-- =========================================================================
	-- 8. COMPACT 3-LINE FIESTA TRAINING CORNER HUD + MOVING "x2 BONUS!" TARGET
	-- =========================================================================
	local trainUI = buildTrainingUI(screenGui)

	-- =========================================================================
	-- CALLBACKS, STATE & UNIFIED 3D MODAL SPIN LOOP
	-- =========================================================================
	local function stopModalSpin()
		if hudState.modalSpinConn then
			hudState.modalSpinConn:Disconnect()
			hudState.modalSpinConn = nil
		end
	end

	local function anySpinModalOpen(): boolean
		return indexModal.Visible
			or displayedModal.Visible
			or gachaModal.Visible
			or gamesModal.Visible
			or statsModal.Visible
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
			hudState.modalSpinAngle = (hudState.modalSpinAngle + dt * 0.85) % (math.pi * 2)
			if indexModal.Visible then
				for _, tid in ipairs(sortedTrophyIds) do
					local widgets = indexCards[tid]
					if widgets and widgets.renderedVariant ~= nil then
						updatePreviewCamera(widgets.preview, hudState.modalSpinAngle)
					end
				end
			elseif displayedModal.Visible then
				for _, preview in ipairs(displayedPreviews) do
					updatePreviewCamera(preview, hudState.modalSpinAngle)
				end
			elseif gachaModal.Visible then
				for _, preview in ipairs(gachaPreviews) do
					updatePreviewCamera(preview, hudState.modalSpinAngle)
				end
			elseif gamesModal.Visible then
				for _, preview in ipairs(gameCardPreviews) do
					updatePreviewCamera(preview, hudState.modalSpinAngle)
				end
			elseif statsModal.Visible then
				for _, preview in ipairs(statCardPreviews) do
					updatePreviewCamera(preview, hudState.modalSpinAngle)
				end
			end
		end)
	end

	local function ensureIndexModelsBuilt()
		if hudState.indexModelsInitialized then
			return
		end
		hudState.indexModelsInitialized = true
		for _, tid in ipairs(sortedTrophyIds) do
			local widgets = indexCards[tid]
			if widgets then
				local entry = hudState.latestTrophies[tid]
				if entry then
					populateCardViewport(tid, widgets, entry.bestVariant or "Normal", true)
				else
					populateCardViewport(tid, widgets, "Normal", false)
				end
			end
		end
	end

	type NormalizedDisplayedTrophy = {
		slotIdx: number,
		trophyId: string,
		variantId: string,
		level: number,
		ratePerMin: number,
	}

	local function collectDisplayedTrophies(): { NormalizedDisplayedTrophy }
		if hudState.latestDisplayedOverride then
			local copied: { NormalizedDisplayedTrophy } = {}
			for idx, item in ipairs(hudState.latestDisplayedOverride) do
				local tid = item.trophyId
				local variantId = item.variantId or item.variant or "Normal"
				local level = item.level or 1
				local rate = item.ratePerMin or item.rate or GameConfig.computeTrophyRate(tid, variantId, level)
				local slotIdx = item.slotIdx or item.slot or idx
				table.insert(copied, {
					slotIdx = slotIdx,
					trophyId = tid,
					variantId = variantId,
					level = level,
					ratePerMin = rate,
				})
			end
			table.sort(copied, function(a: NormalizedDisplayedTrophy, b: NormalizedDisplayedTrophy): boolean
				if a.ratePerMin ~= b.ratePerMin then
					return a.ratePerMin > b.ratePerMin
				end
				return a.slotIdx < b.slotIdx
			end)
			return copied
		end

		local result: { NormalizedDisplayedTrophy } = {}
		local lotId = hudState.latestLotId
		if not lotId then
			return result
		end
		local worldFolder = workspace:FindFirstChild("BarangayWorld")
		local lotsContainer = if worldFolder then worldFolder:FindFirstChild("ResidentialLots") else nil
		local lotName = "Lot_" .. tostring(lotId)
		local lotFolder = if lotsContainer
			then lotsContainer:FindFirstChild(lotName)
			elseif worldFolder then worldFolder:FindFirstChild(lotName)
			else nil
		if not lotFolder then
			return result
		end

		local stageDef = GameConfig.getBahayStage(hudState.latestHouseStage) or GameConfig.BahayStages[1]
		local maxSlots = stageDef.pedestalSlots
		for slotIdx = 1, maxSlots do
			local ped = lotFolder:FindFirstChild("LotPedestal_" .. tostring(slotIdx))
			local mounted = if ped then ped:FindFirstChild("MountedTrophy") else nil
			if mounted then
				local trophyModel = mounted:FindFirstChildOfClass("Model")
				if trophyModel then
					local tid = trophyModel.Name
					local trophyDef = GameConfig.getTrophy(tid)
					if trophyDef then
						local ownedEntry = hudState.latestTrophies[tid]
						local variantId = if ownedEntry and ownedEntry.bestVariant then ownedEntry.bestVariant else "Normal"
						local level = if ownedEntry and ownedEntry.level then ownedEntry.level else 1
						local rate = GameConfig.computeTrophyRate(tid, variantId, level)
						table.insert(result, {
							slotIdx = slotIdx,
							trophyId = tid,
							variantId = variantId,
							level = level,
							ratePerMin = rate,
						})
					end
				end
			end
		end

		table.sort(result, function(a: NormalizedDisplayedTrophy, b: NormalizedDisplayedTrophy): boolean
			if a.ratePerMin ~= b.ratePerMin then
				return a.ratePerMin > b.ratePerMin
			end
			return a.slotIdx < b.slotIdx
		end)
		return result
	end

	local function refreshDisplayedDrawer()
		for _, child in ipairs(displayedList:GetChildren()) do
			if child:IsA("GuiObject") then
				child:Destroy()
			end
		end
		table.clear(displayedPreviews)

		local stageDef = GameConfig.getBahayStage(hudState.latestHouseStage) or GameConfig.BahayStages[1]
		local entries = collectDisplayedTrophies()
		displayedSlotsPill.Text = string.format("%d/%d SLOTS", #entries, stageDef.pedestalSlots)
		displayedTotalLbl.Text = "TOTAL: +" .. formatPhp(hudState.latestLotPhpPerMin) .. "/min"

		if #entries == 0 then
			local emptyCard = Instance.new("Frame")
			emptyCard.Name = "EmptyDisplayedCard"
			emptyCard.Size = UDim2.new(1, -4, 0, 118)
			emptyCard.BackgroundColor3 = C.White
			emptyCard.BorderSizePixel = 0
			emptyCard.LayoutOrder = 1
			emptyCard.Parent = displayedList
			addCorner(emptyCard, 14)
			addStroke(emptyCard, 2.4, C.SkyBlue)

			local emptyLbl = Instance.new("TextLabel")
			emptyLbl.BackgroundTransparency = 1
			emptyLbl.Position = UDim2.fromOffset(18, 18)
			emptyLbl.Size = UDim2.new(1, -36, 1, -36)
			emptyLbl.Font = Enum.Font.FredokaOne
			emptyLbl.Text = "No trophies displayed on your Bahay pedestals yet!\nClick EQUIP BEST below to place your highest Php/min trophies!"
			emptyLbl.TextColor3 = C.DarkOutline
			emptyLbl.TextSize = 18
			emptyLbl.TextWrapped = true
			emptyLbl.Parent = emptyCard
			return
		end

		for i, item in ipairs(entries) do
			local trophyDef = GameConfig.getTrophy(item.trophyId)
			if trophyDef then
				local rarityDef = GameConfig.Rarities[trophyDef.rarity]
				local rarityColor = if rarityDef then rarityDef.color else trophyDef.primaryColor
				local variantDef = GameConfig.getTrophyVariant(item.variantId)
				local clampedStars = math.clamp(item.level, 1, 5)

				local card = Instance.new("Frame")
				card.Name = "DisplayedCard_" .. tostring(i)
				card.Size = UDim2.new(1, -4, 0, 86)
				card.BackgroundColor3 = C.White
				card.BorderSizePixel = 0
				card.LayoutOrder = i
				card.Parent = displayedList
				addCorner(card, 14)
				addStroke(card, 2.8, rarityColor)

				local preview = createViewportPreview(
					card,
					UDim2.fromOffset(68, 68),
					UDim2.new(0, 10, 0.5, 0),
					Vector2.new(0, 0.5),
					trophyDef.primaryColor:Lerp(Color3.fromRGB(246, 242, 234), 0.72),
					rarityColor,
					12,
					(i - 1) * 0.6
				)
				local model = GameConfig.buildTrophyModel(item.trophyId, item.variantId, 1)
				mountPreviewModel(preview, model, true, hudState.modalSpinAngle)
				table.insert(displayedPreviews, preview)

				local rankLbl = Instance.new("TextLabel")
				rankLbl.Position = UDim2.fromOffset(4, 4)
				rankLbl.Size = UDim2.fromOffset(26, 18)
				rankLbl.BackgroundColor3 = DARK_PILL_BG
				rankLbl.BorderSizePixel = 0
				rankLbl.Text = "#" .. tostring(i)
				rankLbl.TextSize = 11
				rankLbl.ZIndex = 4
				styleBoldText(rankLbl, Enum.Font.FredokaOne)
				rankLbl.Parent = preview.container
				addCorner(rankLbl, 6)

				local nameLbl = Instance.new("TextLabel")
				nameLbl.BackgroundTransparency = 1
				nameLbl.Position = UDim2.fromOffset(88, 10)
				nameLbl.Size = UDim2.new(1, -238, 0, 26)
				nameLbl.Font = Enum.Font.FredokaOne
				nameLbl.Text = trophyDef.name
				nameLbl.TextColor3 = C.DarkOutline
				nameLbl.TextSize = 19
				nameLbl.TextTruncate = Enum.TextTruncate.AtEnd
				nameLbl.TextXAlignment = Enum.TextXAlignment.Left
				nameLbl.Parent = card

				local metaRow = Instance.new("TextLabel")
				metaRow.BackgroundTransparency = 1
				metaRow.Position = UDim2.fromOffset(88, 40)
				metaRow.Size = UDim2.new(1, -238, 0, 24)
				metaRow.Font = Enum.Font.SourceSansBold
				local variantPrefix = if item.variantId ~= "Normal" then (variantDef.label .. " · ") else ""
				metaRow.Text = string.format(
					"%s★%d · %s · SLOT %d",
					variantPrefix,
					clampedStars,
					if rarityDef then rarityDef.label else "COMMON",
					item.slotIdx
				)
				metaRow.TextColor3 = Color3.fromRGB(92, 82, 74)
				metaRow.TextSize = 14
				metaRow.TextTruncate = Enum.TextTruncate.AtEnd
				metaRow.TextXAlignment = Enum.TextXAlignment.Left
				metaRow.Parent = card

				local rateLbl = Instance.new("TextLabel")
				rateLbl.AnchorPoint = Vector2.new(1, 0.5)
				rateLbl.Position = UDim2.new(1, -10, 0.5, 0)
				rateLbl.Size = UDim2.fromOffset(136, 42)
				rateLbl.BackgroundColor3 = Color3.fromRGB(20, 62, 38)
				rateLbl.BorderSizePixel = 0
				rateLbl.Text = "+" .. formatPhp(item.ratePerMin) .. "/min"
				rateLbl.TextSize = 16
				styleBoldText(rateLbl, Enum.Font.FredokaOne)
				rateLbl.TextColor3 = Color3.fromRGB(134, 239, 172)
				rateLbl.Parent = card
				addCorner(rateLbl, 11)
				addStroke(rateLbl, 2, C.LeafGreen)
			end
		end
	end

	local function refreshProgressionVisuals()
		for _, progId in ipairs(GameConfig.GameProgressionOrder) do
			local progDef = GameConfig.GameProgression[progId]
			local isUnlocked = hudState.latestUnlockedGames[progId] == true or progDef.unlockCost <= 0
			local prevUnlocked = (progDef.prevGameId == nil) or (hudState.latestUnlockedGames[progDef.prevGameId] == true)
			local statEntry = hudState.latestGameStats[progId]
			local tierLevel = if statEntry and statEntry.level then math.clamp(statEntry.level, 1, #progDef.tiers) else 1
			local statVal = if statEntry and statEntry.statValue then statEntry.statValue else 0

			-- 1. Update Game Selector Ladder card
			local gWidgets = gameLadderCards[progId]
			if gWidgets then
				local accent = progDef.accentColor
				local subtitleText = progDef.subtitle
				gWidgets.starBadge.Text = string.format("★%d %s", tierLevel, progDef.statName)
				if isUnlocked then
					gWidgets.card.BackgroundColor3 = C.White
					gWidgets.cardStroke.Color = accent
					gWidgets.preview.viewport.ImageColor3 = Color3.new(1, 1, 1)
					gWidgets.preview.viewport.Ambient = UNLOCKED_AMBIENT
					gWidgets.preview.viewport.LightColor = UNLOCKED_LIGHT
					gWidgets.statusLbl.Text = subtitleText
					gWidgets.statusLbl.TextColor3 = Color3.fromRGB(92, 82, 74)
					gWidgets.playBtn.Visible = true
					gWidgets.teleportBtn.Visible = true
					gWidgets.unlockBtn.Visible = false
				else
					gWidgets.card.BackgroundColor3 = Color3.fromRGB(232, 226, 218)
					gWidgets.cardStroke.Color = Color3.fromRGB(148, 142, 136)
					gWidgets.preview.viewport.ImageColor3 = Color3.new(0, 0, 0)
					gWidgets.preview.viewport.Ambient = Color3.new(0, 0, 0)
					gWidgets.preview.viewport.LightColor = Color3.new(0, 0, 0)
					gWidgets.playBtn.Visible = false
					gWidgets.teleportBtn.Visible = false
					gWidgets.unlockBtn.Visible = true
					if prevUnlocked then
						local milestoneText = if progDef.prevMilestoneLabel
							then ("OR: " .. progDef.prevMilestoneLabel)
							else "Ready to unlock!"
						gWidgets.statusLbl.Text = milestoneText
						gWidgets.statusLbl.TextColor3 = C.FiestaRed
						gWidgets.unlockBtn.Text = "UNLOCK\n" .. formatPhp(progDef.unlockCost)
						gWidgets.unlockBtn.BackgroundColor3 = if hudState.latestBarya >= progDef.unlockCost
							then C.SunYellow
							else Color3.fromRGB(196, 160, 74)
					else
						gWidgets.statusLbl.Text = "Unlock previous game first!"
						gWidgets.statusLbl.TextColor3 = Color3.fromRGB(120, 110, 104)
						gWidgets.unlockBtn.Text = "LOCKED"
						gWidgets.unlockBtn.BackgroundColor3 = Color3.fromRGB(124, 120, 118)
					end
				end
			end

			-- 2. Update Stats Modal row
			local sWidgets = statRows[progId]
			if sWidgets then
				local resolvedCur, resolvedNext = GameConfig.getGameStatTier(progId, statVal)
				local curTier = resolvedCur or progDef.tiers[tierLevel] or progDef.tiers[1]
				local nextTier = resolvedNext
				local bonusPct = math.floor(((curTier.mult - 1) * 100) + 0.5)
				sWidgets.tierBadge.Text = string.format("★%d/%d %s", curTier.level, #progDef.tiers, curTier.label)
				sWidgets.multBadge.Text = string.format("+%d%% MULT", bonusPct)
				sWidgets.statValueLbl.Text = string.format("%s: %s", progDef.statName, formatNum(statVal))
				if nextTier then
					local span = math.max(1, nextTier.requiredStat - curTier.requiredStat)
					local frac = math.clamp((statVal - curTier.requiredStat) / span, 0, 1)
					sWidgets.barFill.Size = UDim2.fromScale(frac, 1)
					sWidgets.nextLbl.Text = string.format(
						"NEXT: ★%d %s (%s %s · %.1fx)",
						nextTier.level,
						nextTier.label,
						formatNum(nextTier.requiredStat),
						progDef.statName,
						nextTier.mult
					)
				else
					sWidgets.barFill.Size = UDim2.fromScale(1, 1)
					sWidgets.nextLbl.Text = string.format("MAX TIER MASTERED! (%.1fx Reward Multiplier)", curTier.mult)
				end
			end
		end
	end

	local function dismissOnboarding(fade: boolean)
		if hudState.onboardingDismissed then
			return
		end
		hudState.onboardingDismissed = true
		hudState.onboardingSerial += 1
		local mySerial = hudState.onboardingSerial
		if fade and onboardingPill.Visible then
			local fadeInfo = TweenInfo.new(0.6, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
			TweenService:Create(onboardingPill, fadeInfo, { BackgroundTransparency = 1, TextTransparency = 1 }):Play()
			local pillStroke = onboardingPill:FindFirstChildOfClass("UIStroke")
			if pillStroke then
				TweenService:Create(pillStroke, fadeInfo, { Transparency = 1 }):Play()
			end
			task.delay(0.62, function()
				if hudState.onboardingSerial == mySerial then
					onboardingPill.Visible = false
				end
			end)
		else
			onboardingPill.Visible = false
		end
	end

	local function showOnboardingHint(text: string)
		hudState.onboardingSerial += 1
		local mySerial = hudState.onboardingSerial
		hudState.onboardingDismissed = false
		onboardingPill.Text = text
		onboardingPill.BackgroundTransparency = 0
		onboardingPill.TextTransparency = 0
		local pillStroke = onboardingPill:FindFirstChildOfClass("UIStroke")
		if pillStroke then
			pillStroke.Transparency = 0
		end
		if not quickPlayBtn.Visible then
			onboardingPill.Visible = true
			popWidget(onboardingPill, 0.84)
		end
		task.delay(9.0, function()
			if hudState.onboardingSerial == mySerial then
				dismissOnboarding(true)
			end
		end)
	end

	onboardingPill.MouseButton1Click:Connect(function()
		dismissOnboarding(false)
	end)

	do
		local initialSerial = hudState.onboardingSerial
		task.delay(9.0, function()
			if hudState.onboardingSerial == initialSerial then
				dismissOnboarding(true)
			end
		end)
	end

	local function closeAllModals()
		shopModal.Visible = false
		gamesModal.Visible = false
		indexModal.Visible = false
		gachaModal.Visible = false
		displayedModal.Visible = false
		mapModal.Visible = false
		statsModal.Visible = false
		stopModalSpin()
	end

	local function openGacha(isOpen: boolean)
		if isOpen then
			dismissOnboarding(false)
			closeAllModals()
			gachaModal.Visible = true
			popWidget(gachaModal, 0.78)
			startModalSpin()
		else
			gachaModal.Visible = false
			stopModalSpin()
		end
	end

	local function openShop(isOpen: boolean)
		if isOpen then
			dismissOnboarding(false)
			closeAllModals()
			shopModal.Visible = true
			popWidget(shopModal, 0.78)
		else
			shopModal.Visible = false
		end
	end

	local function openGames(isOpen: boolean)
		if isOpen then
			dismissOnboarding(false)
			closeAllModals()
			refreshProgressionVisuals()
			gamesModal.Visible = true
			popWidget(gamesModal, 0.78)
			startModalSpin()
		else
			gamesModal.Visible = false
			stopModalSpin()
		end
	end

	local function openIndex(isOpen: boolean)
		if isOpen then
			dismissOnboarding(false)
			closeAllModals()
			ensureIndexModelsBuilt()
			indexModal.Visible = true
			popWidget(indexModal, 0.78)
			startModalSpin()
		else
			indexModal.Visible = false
			stopModalSpin()
		end
	end

	local function openDisplayed(isOpen: boolean)
		if isOpen then
			dismissOnboarding(false)
			closeAllModals()
			refreshDisplayedDrawer()
			displayedModal.Visible = true
			popWidget(displayedModal, 0.78)
			startModalSpin()
		else
			displayedModal.Visible = false
			stopModalSpin()
		end
	end

	local function openMap(isOpen: boolean)
		if isOpen then
			dismissOnboarding(false)
			closeAllModals()
			mapModal.Visible = true
			popWidget(mapModal, 0.78)
		else
			mapModal.Visible = false
		end
	end

	local function openStats(isOpen: boolean)
		if isOpen then
			dismissOnboarding(false)
			closeAllModals()
			refreshProgressionVisuals()
			statsModal.Visible = true
			popWidget(statsModal, 0.78)
			startModalSpin()
		else
			statsModal.Visible = false
			stopModalSpin()
		end
	end

	closeGachaBtn.MouseButton1Click:Connect(function()
		openGacha(false)
	end)
	shopBtn.MouseButton1Click:Connect(function()
		openShop(not shopModal.Visible)
	end)
	closeShopBtn.MouseButton1Click:Connect(function()
		openShop(false)
	end)
	gamesBtn.MouseButton1Click:Connect(function()
		openGames(not gamesModal.Visible)
	end)
	closeGamesBtn.MouseButton1Click:Connect(function()
		openGames(false)
	end)
	indexBtn.MouseButton1Click:Connect(function()
		openIndex(not indexModal.Visible)
	end)
	closeIndexBtn.MouseButton1Click:Connect(function()
		openIndex(false)
	end)
	displayedQuickBtn.MouseButton1Click:Connect(function()
		openDisplayed(not displayedModal.Visible)
	end)
	closeDisplayedBtn.MouseButton1Click:Connect(function()
		openDisplayed(false)
	end)
	mapBtn.MouseButton1Click:Connect(function()
		openMap(not mapModal.Visible)
	end)
	closeMapBtn.MouseButton1Click:Connect(function()
		openMap(false)
	end)
	statsBtn.MouseButton1Click:Connect(function()
		openStats(not statsModal.Visible)
	end)
	closeStatsBtn.MouseButton1Click:Connect(function()
		openStats(false)
	end)

	local function syncCornerActionVisibility()
		local showCorners = not hudState.inActivityMode
		displayedQuickBtn.Visible = showCorners
		tempAddMoneyBtn.Visible = showCorners
	end

	local function triggerUpgradeCelebration(stageDef: GameConfig.BahayStageDef)
		hudState.upgradeBannerSerial += 1
		local serial = hudState.upgradeBannerSerial
		toastLabel.Visible = false
		upgradeBanner.BackgroundColor3 = stageDef.accentColor
		upgradeBannerTitle.Text = "BAHAY UPGRADED: " .. string.upper(stageDef.name) .. "!"
		upgradeBannerPerk.Text = stageDef.perkLabel
		upgradeBanner.Visible = true
		popWidget(upgradeBanner, 0.72)

		task.delay(4.2, function()
			if hudState.upgradeBannerSerial == serial then
				upgradeBanner.Visible = false
			end
		end)
	end

	local function showRevealBeat3(result: GachaRevealPayload)
		revealUI.pot.Visible = false
		revealUI.rollLbl.Visible = false
		revealUI.skipBtn.Visible = false

		local rarityDef = GameConfig.getRarity(result.rarity)
		local rarityColor = if rarityDef then rarityDef.color else C.SunYellow
		local variantDef = GameConfig.getTrophyVariant(result.variantId)

		hudState.revealCurrentTrophyId = result.trophyId :: TrophyId
		revealUI.card.Visible = true
		revealUI.rarityBadge.Text = if rarityDef then rarityDef.label else string.upper(result.rarity)
		revealUI.rarityBadge.BackgroundColor3 = rarityColor
		revealUI.rays.BackgroundColor3 = rarityColor
		revealUI.trophyName.Text = result.trophyName
		revealUI.variantLbl.Text = string.format("%s VARIANT (%.1fx)", result.variantLabel, result.variantMultiplier)
		revealUI.variantLbl.TextColor3 = if result.variantId == "Normal" then C.DarkOutline else variantDef.color

		if result.isDuplicate then
			revealUI.rateLbl.Text = string.format(
				"+%s/min  •  DUPLICATE ★%d (+%s BONUS!)",
				formatPhp(result.phpPerMin),
				result.newLevel,
				formatPhp(result.bonusPhp)
			)
		else
			revealUI.rateLbl.Text = string.format("+%s/min  •  NEW DISCOVERY!", formatPhp(result.phpPerMin))
		end

		local cardStroke = revealUI.card:FindFirstChildOfClass("UIStroke")
		if cardStroke then
			cardStroke.Color = rarityColor
		end

		popWidget(revealUI.card, 0.65)
		local mySerial = hudState.revealSerial
		task.spawn(function()
			while hudState.revealSerial == mySerial and revealUI.card.Visible do
				revealUI.rays.Rotation = (revealUI.rays.Rotation + 2.2) % 360
				task.wait(0.03)
			end
		end)
	end

	revealUI.skipBtn.MouseButton1Click:Connect(function()
		hudState.revealSkipRequested = true
	end)

	revealUI.continueBtn.MouseButton1Click:Connect(function()
		hudState.revealSerial += 1
		revealUI.overlay.Visible = false
		revealUI.card.Visible = false
	end)

	revealUI.equipBtn.MouseButton1Click:Connect(function()
		local tid = hudState.revealCurrentTrophyId
		hudState.revealSerial += 1
		revealUI.overlay.Visible = false
		revealUI.card.Visible = false
		if tid and callbacks.trophyCarry then
			callbacks.trophyCarry(tid)
		end
	end)

	plazaReturnBtn.MouseButton1Click:Connect(function()
		closeAllModals()
		if callbacks.plaza then
			callbacks.plaza()
		end
	end)

	homeReturnBtn.MouseButton1Click:Connect(function()
		closeAllModals()
		if callbacks.home then
			callbacks.home()
		end
	end)

	mgUI.actionBtn.MouseButton1Click:Connect(function()
		if callbacks.action then
			callbacks.action()
		end
	end)

	mgUI.exitBtn.MouseButton1Click:Connect(function()
		if callbacks.exit then
			callbacks.exit()
		end
	end)

	trainUI.leaveBtn.MouseButton1Click:Connect(function()
		if callbacks.leaveTraining then
			callbacks.leaveTraining()
		end
	end)

	trainUI.bonusBtn.MouseButton1Click:Connect(function()
		trainUI.bonusBtn.Visible = false
		if callbacks.trainingBonus then
			callbacks.trainingBonus()
		end
	end)

	local function refreshTrainingLabels(throwPower: number)
		local rounded = math.floor(throwPower + 0.5)
		trainUI.powerLbl.Text = "THROW POWER: " .. formatNum(rounded)
		local nextLine = GameConfig.getNextThrowLine(rounded)
		if nextLine then
			local curLine = GameConfig.getUnlockedThrowLine(rounded)
			local span = math.max(1, nextLine.requiredPower - curLine.requiredPower)
			local frac = math.clamp((rounded - curLine.requiredPower) / span, 0, 1)
			trainUI.nextLbl.Text = string.format("NEXT: %s (%d)", nextLine.name, nextLine.requiredPower)
			trainUI.fill.Size = UDim2.fromScale(frac, 1)
			trainUI.fill.BackgroundColor3 = nextLine.color
		else
			trainUI.nextLbl.Text = "MAX LINE UNLOCKED: Fiesta Legend (2.0x Php!)"
			trainUI.fill.Size = UDim2.fromScale(1, 1)
			trainUI.fill.BackgroundColor3 = C.LeafGreen
		end
	end

	quickPlayBtn.MouseButton1Click:Connect(function()
		if callbacks.quickPlay then
			callbacks.quickPlay()
		end
	end)

	-- Initialize ladder/stats state with defaults
	refreshProgressionVisuals()

	local controller: FiestaHUDController = {
		screenGui = screenGui,

		updateShopState = function(_self: FiestaHUDController, state: ShopState)
			hudState.latestBarya = state.barya
			hudState.latestLotId = state.lotId
			hudState.latestLotPhpPerMin = state.lotPhpPerMin or 0
			hudState.latestTrophies = state.trophies or {}
			hudState.latestDisplayedOverride = state.displayedTrophies

			-- Unified Big-Number PhpCounterPill
			baryaValueLabel.Text = formatPhp(state.barya)
			incomeRatePill.Text = "(+" .. formatPhp(hudState.latestLotPhpPerMin) .. "/min)"

			-- Update Sari-Sari Store rows
			for _, item in ipairs(GameConfig.ShopItems) do
				local isOwned = state.owned[item.id] == true
				local isEquipped = state.equipped[item.id] == true

				local row = shopRows[item.id]
				if row then
					if isOwned then
						if isEquipped then
							row.button.Text = "EQUIPPED"
							row.button.BackgroundColor3 = C.SkyBlue
						else
							row.button.Text = "EQUIP"
							row.button.BackgroundColor3 = C.SunYellow
						end
					else
						row.button.Text = formatPhp(item.price)
						row.button.BackgroundColor3 = if state.barya >= item.price
							then C.LeafGreen
							else Color3.fromRGB(160, 152, 144)
					end
				end
			end

			-- Update 5-tier Gacha Palayok affordability colors
			for _, crateId in ipairs(GameConfig.GachaCrateOrder) do
				local gRow = gachaRows[crateId]
				if gRow then
					gRow.button.Text = formatPhp(gRow.price)
					gRow.button.BackgroundColor3 = if state.barya >= gRow.price
						then C.LeafGreen
						else Color3.fromRGB(160, 152, 144)
				end
			end

			-- Update 48-trophy Rarity Index
			local trophies = hudState.latestTrophies
			local discoveredTotal = 0
			for _, tid in ipairs(sortedTrophyIds) do
				local entry = trophies[tid]
				local trophyDef = GameConfig.Trophies[tid]
				local widgets = indexCards[tid]
				local rarityDef = GameConfig.Rarities[trophyDef.rarity]
				local rarityColor = if rarityDef then rarityDef.color else trophyDef.primaryColor
				if entry then
					discoveredTotal += 1
					if widgets then
						local bestVariant = entry.bestVariant or "Normal"
						local rate = GameConfig.computeTrophyRate(tid, bestVariant, entry.level)
						local isCarried = (state.equippedTrophy == tid)
						local clampedStars = math.clamp(entry.level, 1, 5)
						widgets.card.BackgroundColor3 = C.White
						widgets.cardStroke.Color = rarityColor
						widgets.preview.container.BackgroundColor3 =
							trophyDef.primaryColor:Lerp(Color3.fromRGB(246, 242, 234), 0.72)
						widgets.preview.stroke.Color = trophyDef.accentColor
						if hudState.indexModelsInitialized then
							populateCardViewport(tid, widgets, bestVariant, true)
						end
						widgets.starBadge.Text = "★" .. tostring(clampedStars)
						widgets.starBadge.Visible = true
						widgets.nameLbl.Text = trophyDef.name
						widgets.nameLbl.TextColor3 = C.DarkOutline
						widgets.ratePill.Text = "+" .. formatPhp(rate) .. "/min"
						widgets.ratePill.Visible = true
						widgets.lockedBadge.Visible = false
						widgets.carryBtn.Visible = true
						widgets.placeBtn.Visible = true
						widgets.carryBtn.Text = if isCarried then "STOW" else "CARRY"
						widgets.carryBtn.BackgroundColor3 = if isCarried then C.SunYellow else C.SkyBlue
					end
				elseif widgets then
					widgets.card.BackgroundColor3 = Color3.fromRGB(232, 226, 216)
					widgets.cardStroke.Color = rarityColor
					widgets.preview.container.BackgroundColor3 = SILHOUETTE_WELL_BG
					widgets.preview.stroke.Color = rarityColor
					if hudState.indexModelsInitialized then
						populateCardViewport(tid, widgets, "Normal", false)
					end
					widgets.starBadge.Visible = false
					widgets.nameLbl.Text = "???"
					widgets.nameLbl.TextColor3 = Color3.fromRGB(96, 90, 86)
					widgets.ratePill.Visible = false
					widgets.lockedBadge.Visible = true
					widgets.carryBtn.Visible = false
					widgets.placeBtn.Visible = false
				end
			end

			local totalBonusPct = math.floor(GameConfig.computeSetBonus(trophies) * 100 + 0.5)
			indexFoundPill.Text = string.format("%d/%d FOUND", discoveredTotal, #GameConfig.TrophyOrder)
			indexBonusPill.Text = string.format("+%d%% Php/min", totalBonusPct)

			-- Celebrate Bahay stage upgrades automatically
			local stageNum = state.houseStage or 1
			local stageDef = GameConfig.getBahayStage(stageNum) or GameConfig.BahayStages[1]
			hudState.latestHouseStage = stageDef.stage
			if hudState.lastKnownHouseStage ~= nil and stageDef.stage > hudState.lastKnownHouseStage then
				triggerUpgradeCelebration(stageDef)
			end
			hudState.lastKnownHouseStage = stageDef.stage

			-- Optional server progression sync bundled inside updateShopState
			if state.unlockedGames then
				hudState.latestUnlockedGames = state.unlockedGames
			end
			if state.gameStats then
				hudState.latestGameStats = state.gameStats
			end
			refreshProgressionVisuals()

			if displayedModal.Visible then
				refreshDisplayedDrawer()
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
			local uiScale = ensureUIScale(phpPill)
			uiScale.Scale = 1.18
			TweenService:Create(uiScale, TWEEN_PULSE, { Scale = 1 }):Play()
		end,

		setPlazaPrompt = function(_self: FiestaHUDController, _promptText: string?, quickPlayLabel: string?)
			if quickPlayLabel then
				dismissOnboarding(false)
				quickPlayBtn.Text = quickPlayLabel
				if not quickPlayBtn.Visible or hudState.lastQuickPlayLabel ~= quickPlayLabel then
					quickPlayBtn.Visible = true
					popWidget(quickPlayBtn, 0.78)
				end
				hudState.lastQuickPlayLabel = quickPlayLabel
			else
				quickPlayBtn.Visible = false
				hudState.lastQuickPlayLabel = nil
			end
		end,

		setArrivalHint = function(_self: FiestaHUDController, text: string?)
			if text and text ~= "" then
				showOnboardingHint(text)
			else
				dismissOnboarding(false)
			end
		end,

		setRangeHUD = function(_self: FiestaHUDController, visible: boolean, maxRangeStuds: number?, currentZoneName: string?)
			if visible then
				local zonePrefix = if currentZoneName and currentZoneName ~= ""
					then string.upper(currentZoneName)
					else "OPEN RANGE"
				local rangeMeters = math.floor((maxRangeStuds or 45) + 0.5)
				rangeTitleLbl.Text = string.format("%s · MAX %dm", zonePrefix, rangeMeters)
				rangeHintLbl.Text = "CLICK / SPACE TO THROW"
				if not rangeHudPill.Visible then
					rangeHudPill.Visible = true
					popWidget(rangeHudPill, 0.86)
				end
			else
				rangeHudPill.Visible = false
			end
		end,

		enterMinigameUI = function(_self: FiestaHUDController, def: GameConfig.MinigameDef)
			dismissOnboarding(false)
			closeAllModals()
			hudState.inActivityMode = true
			syncCornerActionVisibility()
			rangeHudPill.Visible = false
			topCenterBar.Visible = false
			plazaBar.Visible = false
			mgUI.layer.Visible = true
			mgUI.shiftLockHint.Visible = (def.id == "TumbangPreso" or def.id == "HampasPalayok")
			mgUI.header.BackgroundColor3 = def.accentColor
			mgUI.title.Text = def.title
			mgUI.subtitle.Text = CONTROL_REMINDERS[def.id] or def.subtitle
			mgUI.actionBtn.BackgroundColor3 = def.accentColor
			mgUI.actionBtn.Text = def.actionVerb .. " [SPACE]"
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
				mgUI.meterNeedle.Position = UDim2.fromScale(v, 0.5)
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
			topCenterBar.Visible = true
			plazaBar.Visible = true
			syncCornerActionVisibility()
		end,

		enterTrainingUI = function(_self: FiestaHUDController, throwPower: number)
			dismissOnboarding(false)
			closeAllModals()
			hudState.inActivityMode = true
			syncCornerActionVisibility()
			rangeHudPill.Visible = false
			topCenterBar.Visible = false
			plazaBar.Visible = false
			mgUI.layer.Visible = false
			trainUI.layer.Visible = true
			trainUI.bonusBtn.Visible = false
			refreshTrainingLabels(throwPower)
			popWidget(trainUI.card, 0.8)
		end,

		updateTrainingUI = function(_self: FiestaHUDController, throwPower: number)
			refreshTrainingLabels(throwPower)
		end,

		exitTrainingUI = function(_self: FiestaHUDController)
			trainUI.layer.Visible = false
			trainUI.bonusBtn.Visible = false
			hudState.inActivityMode = false
			topCenterBar.Visible = true
			plazaBar.Visible = true
			syncCornerActionVisibility()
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
			openShop(isOpen)
		end,

		isShopOpen = function(_self: FiestaHUDController): boolean
			return shopModal.Visible
		end,

		setGamesOpen = function(_self: FiestaHUDController, isOpen: boolean)
			openGames(isOpen)
		end,

		isGamesOpen = function(_self: FiestaHUDController): boolean
			return gamesModal.Visible
		end,

		setIndexOpen = function(_self: FiestaHUDController, isOpen: boolean)
			openIndex(isOpen)
		end,

		isIndexOpen = function(_self: FiestaHUDController): boolean
			return indexModal.Visible
		end,

		setGachaOpen = function(_self: FiestaHUDController, isOpen: boolean)
			openGacha(isOpen)
		end,

		isGachaOpen = function(_self: FiestaHUDController): boolean
			return gachaModal.Visible
		end,

		setDisplayedOpen = function(_self: FiestaHUDController, isOpen: boolean)
			openDisplayed(isOpen)
		end,

		isDisplayedOpen = function(_self: FiestaHUDController): boolean
			return displayedModal.Visible
		end,

		setMapOpen = function(_self: FiestaHUDController, isOpen: boolean)
			openMap(isOpen)
		end,

		isMapOpen = function(_self: FiestaHUDController): boolean
			return mapModal.Visible
		end,

		setStatsOpen = function(_self: FiestaHUDController, isOpen: boolean)
			openStats(isOpen)
		end,

		isStatsOpen = function(_self: FiestaHUDController): boolean
			return statsModal.Visible
		end,

		playGachaReveal = function(_self: FiestaHUDController, result: GachaRevealPayload)
			closeAllModals()
			hudState.revealSerial += 1
			local mySerial = hudState.revealSerial
			hudState.revealSkipRequested = false

			revealUI.overlay.Visible = true
			revealUI.card.Visible = false
			revealUI.rollLbl.Visible = false
			revealUI.skipBtn.Visible = false
			revealUI.pot.Visible = true
			revealUI.pot.Position = UDim2.fromScale(0.5, 0.46)
			revealUI.pot.Rotation = 0
			popWidget(revealUI.pot, 0.6)

			task.spawn(function()
				local b1 = 0
				while b1 < 0.45 and hudState.revealSerial == mySerial do
					b1 += 0.03
					revealUI.pot.Rotation = math.sin(b1 * 55) * 18
					task.wait(0.03)
				end
				if hudState.revealSerial ~= mySerial then
					return
				end

				revealUI.skipBtn.Visible = true
				revealUI.pot.Visible = false
				revealUI.rollLbl.Visible = true
				revealUI.rollLbl.Text = "ROLLING LUCK..."
				revealUI.rollLbl.BackgroundColor3 = C.DarkOutline
				popWidget(revealUI.rollLbl, 0.72)

				local b2 = 0
				while b2 < 0.33 and hudState.revealSerial == mySerial and not hudState.revealSkipRequested do
					b2 += 0.03
					task.wait(0.03)
				end
				if hudState.revealSerial ~= mySerial then
					return
				end
				if not hudState.revealSkipRequested then
					local variantDef = GameConfig.getTrophyVariant(result.variantId)
					revealUI.rollLbl.Text = string.format("%s VARIANT! %.1fx", result.variantLabel, result.variantMultiplier)
					revealUI.rollLbl.BackgroundColor3 = if result.variantId == "Normal" then C.CourtBlue else variantDef.color
					popWidget(revealUI.rollLbl, 0.75)

					local b2b = 0
					while b2b < 0.52 and hudState.revealSerial == mySerial and not hudState.revealSkipRequested do
						b2b += 0.03
						task.wait(0.03)
					end
				end
				if hudState.revealSerial ~= mySerial then
					return
				end

				showRevealBeat3(result)
			end)
		end,

		showServerBanner = function(_self: FiestaHUDController, text: string, accentColor: Color3?)
			hudState.bannerSerial += 1
			local serial = hudState.bannerSerial
			serverBanner.Text = text
			serverBanner.BackgroundColor3 = accentColor or GameConfig.Rarities.Celestial.color
			serverBanner.Visible = true
			popWidget(serverBanner, 0.7)

			task.delay(4.5, function()
				if hudState.bannerSerial == serial then
					serverBanner.Visible = false
				end
			end)
		end,

		showUpgradeCelebration = function(_self: FiestaHUDController, stageDef: GameConfig.BahayStageDef)
			triggerUpgradeCelebration(stageDef)
		end,

		showToast = function(_self: FiestaHUDController, message: string, bgColor: Color3?)
			local isRepeated = (toastLabel.Visible and hudState.lastToastMsg == message)
			hudState.toastSerial += 1
			local serial = hudState.toastSerial
			hudState.lastToastMsg = message
			toastLabel.Text = message
			toastLabel.BackgroundColor3 = bgColor or C.SunYellow
			toastLabel.Visible = true
			popWidget(toastLabel, if isRepeated then 0.9 else 0.72)

			task.delay(1.8, function()
				if hudState.toastSerial == serial then
					toastLabel.Visible = false
					hudState.lastToastMsg = nil
				end
			end)
		end,

		clearToast = function(_self: FiestaHUDController)
			hudState.toastSerial += 1
			hudState.lastToastMsg = nil
			toastLabel.Visible = false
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
			-- DISPLAYED button is always accessible in bottom-right outside minigames/training
			syncCornerActionVisibility()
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

		destroy = function(_self: FiestaHUDController)
			stopModalSpin()
			if activeMusicVisualUpdater == updateMusicButtonVisual then
				activeMusicVisualUpdater = nil
			end
			screenGui:Destroy()
		end,
	}

	return controller
end

return FiestaHUD
