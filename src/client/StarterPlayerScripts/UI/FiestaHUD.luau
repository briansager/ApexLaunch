--!strict
--[=[
	FiestaHUD.luau
	16:9-budgeted classic Roblox HUD for the Barangay Fiesta Hub:
	- Bottom-left: compact Php balance pill with reward pulse
	- Left-edge stack: compact SHOP & INDEX (Collection) buttons
	- Top-center: compact GAMES / PLAZA / MY BAHAY bar (<= 420x64 equivalent)
	- Central 60% W x 60% H stays completely clear of fixed panels
	- Coalesced toasts, Game Selector modal, Rarity Sari-Sari Store, & INDEX Collection modal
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
	setMusicToggleHandler: (self: FiestaHUDController, callback: (muted: boolean) -> ()) -> (),
	setMusicMuted: (self: FiestaHUDController, muted: boolean) -> (),
	destroy: (self: FiestaHUDController) -> (),
}

local FiestaHUD = {}

local musicMutedState = false
local musicToggleHandler: ((muted: boolean) -> ())? = nil
local activeMusicVisualUpdater: ((boolean) -> ())? = nil
local equipBestHandler: (() -> ())? = nil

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

local C = GameConfig.Colors

local TWEEN_POP = TweenInfo.new(0.24, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
local TWEEN_PRESS = TweenInfo.new(0.08, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local TWEEN_PULSE = TweenInfo.new(0.22, Enum.EasingStyle.Back, Enum.EasingDirection.Out)

local function addCorner(parent: GuiObject, radius: number)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, radius)
	corner.Parent = parent
end

local function addStroke(parent: GuiObject, thickness: number, color: Color3?)
	local stroke = Instance.new("UIStroke")
	stroke.Color = color or C.DarkOutline
	stroke.Thickness = thickness
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Parent = parent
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

local function formatNumber(n: number): string
	local rounded = math.floor(n + 0.5)
	local s = tostring(rounded)
	local formatted = s:reverse():gsub("(%d%d%d)", "%1,"):reverse():gsub("^,", "")
	return formatted
end

type ShopRowWidgets = {
	button: TextButton,
}

type IndexCardWidgets = {
	card: Frame,
	cardStroke: UIStroke,
	iconBadge: Frame,
	iconStroke: UIStroke,
	viewport: ViewportFrame,
	worldModel: WorldModel,
	camera: Camera,
	orbitCenter: Vector3,
	orbitDistance: number,
	orbitHeight: number,
	phaseOffset: number,
	renderedVariant: string?,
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

function FiestaHUD.new(parent: Instance): FiestaHUDController
	local screenGui = Instance.new("ScreenGui")
	screenGui.Name = "BarangayFiestaHUD"
	screenGui.ResetOnSpawn = false
	screenGui.IgnoreGuiInset = true
	screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	screenGui.Parent = parent

	-- =========================================================================
	-- 1A. TOP-RIGHT CORNER: COMPACT GAMES / PLAZA / MY BAHAY + MUSIC MUTE (34px)
	-- =========================================================================
	local topCenterBar = Instance.new("Frame")
	topCenterBar.Name = "TopCenterNavBar"
	topCenterBar.AnchorPoint = Vector2.new(1, 0)
	topCenterBar.Position = UDim2.new(1, -12, 0, 6)
	topCenterBar.Size = UDim2.fromOffset(0, 34)
	topCenterBar.AutomaticSize = Enum.AutomaticSize.X
	topCenterBar.BackgroundTransparency = 1
	topCenterBar.Parent = screenGui

	local tcLayout = Instance.new("UIListLayout")
	tcLayout.FillDirection = Enum.FillDirection.Horizontal
	tcLayout.HorizontalAlignment = Enum.HorizontalAlignment.Right
	tcLayout.VerticalAlignment = Enum.VerticalAlignment.Center
	tcLayout.Padding = UDim.new(0, 8)
	tcLayout.SortOrder = Enum.SortOrder.LayoutOrder
	tcLayout.Parent = topCenterBar

	local gamesBtn = Instance.new("TextButton")
	gamesBtn.Name = "GamesSelectorButton"
	gamesBtn.Size = UDim2.fromOffset(108, 34)
	gamesBtn.BackgroundColor3 = C.SkyBlue
	gamesBtn.BorderSizePixel = 0
	gamesBtn.AutoButtonColor = true
	gamesBtn.Text = "GAMES"
	gamesBtn.TextSize = 17
	gamesBtn.LayoutOrder = 1
	styleBoldText(gamesBtn, Enum.Font.FredokaOne)
	gamesBtn.Parent = topCenterBar
	addCorner(gamesBtn, 11)
	addStroke(gamesBtn, 2.4)
	attachButtonBounce(gamesBtn)

	local plazaReturnBtn = Instance.new("TextButton")
	plazaReturnBtn.Name = "PlazaReturnButton"
	plazaReturnBtn.Size = UDim2.fromOffset(104, 34)
	plazaReturnBtn.BackgroundColor3 = C.SunYellow
	plazaReturnBtn.BorderSizePixel = 0
	plazaReturnBtn.AutoButtonColor = true
	plazaReturnBtn.Text = "PLAZA"
	plazaReturnBtn.TextSize = 17
	plazaReturnBtn.LayoutOrder = 2
	styleBoldText(plazaReturnBtn, Enum.Font.FredokaOne)
	plazaReturnBtn.Parent = topCenterBar
	addCorner(plazaReturnBtn, 11)
	addStroke(plazaReturnBtn, 2.4)
	attachButtonBounce(plazaReturnBtn)

	local homeReturnBtn = Instance.new("TextButton")
	homeReturnBtn.Name = "HomeReturnButton"
	homeReturnBtn.Size = UDim2.fromOffset(124, 34)
	homeReturnBtn.BackgroundColor3 = C.LeafGreen
	homeReturnBtn.BorderSizePixel = 0
	homeReturnBtn.AutoButtonColor = true
	homeReturnBtn.Text = "MY BAHAY"
	homeReturnBtn.TextSize = 17
	homeReturnBtn.LayoutOrder = 3
	styleBoldText(homeReturnBtn, Enum.Font.FredokaOne)
	homeReturnBtn.Parent = topCenterBar
	addCorner(homeReturnBtn, 11)
	addStroke(homeReturnBtn, 2.4)
	attachButtonBounce(homeReturnBtn)

	local musicMuteBtn = Instance.new("TextButton")
	musicMuteBtn.Name = "MusicMuteButton"
	musicMuteBtn.Size = UDim2.fromOffset(34, 34)
	musicMuteBtn.BackgroundColor3 = MUSIC_ACTIVE_COLOR
	musicMuteBtn.BorderSizePixel = 0
	musicMuteBtn.AutoButtonColor = true
	musicMuteBtn.Text = "♪"
	musicMuteBtn.TextSize = 19
	musicMuteBtn.LayoutOrder = 4
	styleBoldText(musicMuteBtn, Enum.Font.FredokaOne)
	musicMuteBtn.Parent = topCenterBar
	do
		local musicCorner = Instance.new("UICorner")
		musicCorner.CornerRadius = UDim.new(0.5, 0)
		musicCorner.Parent = musicMuteBtn
	end
	addStroke(musicMuteBtn, 2.4)
	attachButtonBounce(musicMuteBtn)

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
	muteSlash.Parent = musicMuteBtn
	addCorner(muteSlash, 2)
	addStroke(muteSlash, 1, C.White)

	local function updateMusicButtonVisual(muted: boolean)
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

	-- Compact top-right Bahay active perk pill (tucked cleanly below top-right nav bar)
	local initialStageDef = GameConfig.BahayStages[1]
	local bahayPerkPill = Instance.new("TextButton")
	bahayPerkPill.Name = "BahayPerkPill"
	bahayPerkPill.AnchorPoint = Vector2.new(1, 0)
	bahayPerkPill.Position = UDim2.new(1, -12, 0, 44)
	bahayPerkPill.Size = UDim2.fromOffset(0, 24)
	bahayPerkPill.AutomaticSize = Enum.AutomaticSize.X
	bahayPerkPill.BackgroundColor3 = Color3.fromRGB(22, 26, 36)
	bahayPerkPill.BackgroundTransparency = 0.1
	bahayPerkPill.BorderSizePixel = 0
	bahayPerkPill.AutoButtonColor = true
	bahayPerkPill.Font = Enum.Font.SourceSansBold
	bahayPerkPill.Text = string.format("LV.%d BAHAY · %s", initialStageDef.stage, initialStageDef.perkLabel)
	bahayPerkPill.TextColor3 = C.SunYellow
	bahayPerkPill.TextStrokeColor3 = C.DarkOutline
	bahayPerkPill.TextStrokeTransparency = 0.25
	bahayPerkPill.TextSize = 12
	bahayPerkPill.Parent = screenGui
	addCorner(bahayPerkPill, 8)

	local bahayPerkStroke = Instance.new("UIStroke")
	bahayPerkStroke.Color = initialStageDef.accentColor
	bahayPerkStroke.Thickness = 2
	bahayPerkStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	bahayPerkStroke.Parent = bahayPerkPill

	local bahayPerkPad = Instance.new("UIPadding")
	bahayPerkPad.PaddingLeft = UDim.new(0, 10)
	bahayPerkPad.PaddingRight = UDim.new(0, 10)
	bahayPerkPad.Parent = bahayPerkPill

	-- Compact bottom-right floating EQUIP BEST quick-button (shown at Bahay or with unequipped trophies)
	local equipBestQuickBtn = Instance.new("TextButton")
	equipBestQuickBtn.Name = "EquipBestQuickButton"
	equipBestQuickBtn.AnchorPoint = Vector2.new(1, 1)
	equipBestQuickBtn.Position = UDim2.new(1, -14, 1, -14)
	equipBestQuickBtn.Size = UDim2.fromOffset(148, 46)
	equipBestQuickBtn.BackgroundColor3 = C.LeafGreen
	equipBestQuickBtn.BorderSizePixel = 0
	equipBestQuickBtn.AutoButtonColor = true
	equipBestQuickBtn.Text = "EQUIP BEST"
	equipBestQuickBtn.TextSize = 18
	equipBestQuickBtn.Visible = false
	equipBestQuickBtn.ZIndex = 35
	styleBoldText(equipBestQuickBtn, Enum.Font.FredokaOne)
	equipBestQuickBtn.Parent = screenGui
	addCorner(equipBestQuickBtn, 14)
	addStroke(equipBestQuickBtn, 3)
	attachButtonBounce(equipBestQuickBtn)

	equipBestQuickBtn.MouseButton1Click:Connect(function()
		if equipBestHandler then
			equipBestHandler()
		end
	end)

	-- =========================================================================
	-- 1B. BOTTOM-LEFT: COMPACT Php BALANCE PILL (~240x64 EQUIVALENT)
	-- =========================================================================
	local phpPill = Instance.new("Frame")
	phpPill.Name = "PhpCounterPill"
	phpPill.AnchorPoint = Vector2.new(0, 1)
	phpPill.Position = UDim2.new(0, 14, 1, -14)
	phpPill.Size = UDim2.fromOffset(0, 46)
	phpPill.AutomaticSize = Enum.AutomaticSize.X
	phpPill.BackgroundColor3 = C.SunYellow
	phpPill.BorderSizePixel = 0
	phpPill.Parent = screenGui
	addCorner(phpPill, 14)
	addStroke(phpPill, 3)

	local phpPadding = Instance.new("UIPadding")
	phpPadding.PaddingLeft = UDim.new(0, 8)
	phpPadding.PaddingRight = UDim.new(0, 14)
	phpPadding.Parent = phpPill

	local phpLayout = Instance.new("UIListLayout")
	phpLayout.FillDirection = Enum.FillDirection.Horizontal
	phpLayout.HorizontalAlignment = Enum.HorizontalAlignment.Left
	phpLayout.VerticalAlignment = Enum.VerticalAlignment.Center
	phpLayout.Padding = UDim.new(0, 8)
	phpLayout.SortOrder = Enum.SortOrder.LayoutOrder
	phpLayout.Parent = phpPill

	local phpBadge = Instance.new("TextLabel")
	phpBadge.Size = UDim2.fromOffset(46, 30)
	phpBadge.BackgroundColor3 = C.FiestaRed
	phpBadge.BorderSizePixel = 0
	phpBadge.Text = "Php"
	phpBadge.TextSize = 17
	phpBadge.LayoutOrder = 1
	styleBoldText(phpBadge, Enum.Font.FredokaOne)
	phpBadge.Parent = phpPill
	addCorner(phpBadge, 10)
	addStroke(phpBadge, 2.2)

	local baryaValueLabel = Instance.new("TextLabel")
	baryaValueLabel.BackgroundTransparency = 1
	baryaValueLabel.Size = UDim2.fromOffset(0, 32)
	baryaValueLabel.AutomaticSize = Enum.AutomaticSize.X
	baryaValueLabel.Text = "50"
	baryaValueLabel.TextSize = 23
	baryaValueLabel.TextXAlignment = Enum.TextXAlignment.Left
	baryaValueLabel.LayoutOrder = 2
	styleBoldText(baryaValueLabel, Enum.Font.FredokaOne)
	baryaValueLabel.Parent = phpPill

	-- =========================================================================
	-- 1C. LEFT-EDGE STACK: COMPACT SHOP & INDEX (BELOW TOP-LEFT COREGUI Y >= 64)
	-- =========================================================================
	local leftEdgeStack = Instance.new("Frame")
	leftEdgeStack.Name = "LeftEdgeStack"
	leftEdgeStack.AnchorPoint = Vector2.new(0, 0)
	leftEdgeStack.Position = UDim2.new(0, 14, 0, 76)
	leftEdgeStack.Size = UDim2.fromOffset(88, 122)
	leftEdgeStack.BackgroundTransparency = 1
	leftEdgeStack.Parent = screenGui

	local leftLayout = Instance.new("UIListLayout")
	leftLayout.FillDirection = Enum.FillDirection.Vertical
	leftLayout.HorizontalAlignment = Enum.HorizontalAlignment.Left
	leftLayout.VerticalAlignment = Enum.VerticalAlignment.Center
	leftLayout.Padding = UDim.new(0, 10)
	leftLayout.SortOrder = Enum.SortOrder.LayoutOrder
	leftLayout.Parent = leftEdgeStack

	local shopBtn = Instance.new("TextButton")
	shopBtn.Name = "ShopToggleButton"
	shopBtn.Size = UDim2.fromOffset(86, 54)
	shopBtn.BackgroundColor3 = C.LeafGreen
	shopBtn.BorderSizePixel = 0
	shopBtn.AutoButtonColor = true
	shopBtn.Text = "SHOP"
	shopBtn.TextSize = 20
	shopBtn.LayoutOrder = 1
	styleBoldText(shopBtn, Enum.Font.FredokaOne)
	shopBtn.Parent = leftEdgeStack
	addCorner(shopBtn, 14)
	addStroke(shopBtn, 3)
	attachButtonBounce(shopBtn)

	local indexBtn = Instance.new("TextButton")
	indexBtn.Name = "IndexToggleButton"
	indexBtn.Size = UDim2.fromOffset(86, 54)
	indexBtn.BackgroundColor3 = GameConfig.Rarities.Epic.color
	indexBtn.BorderSizePixel = 0
	indexBtn.AutoButtonColor = true
	indexBtn.Text = "INDEX"
	indexBtn.TextSize = 19
	indexBtn.LayoutOrder = 2
	styleBoldText(indexBtn, Enum.Font.FredokaOne)
	indexBtn.Parent = leftEdgeStack
	addCorner(indexBtn, 14)
	addStroke(indexBtn, 3)
	attachButtonBounce(indexBtn)

	-- =========================================================================
	-- 1D. BOTTOM-LEFT COMPACT OPEN FIESTA RANGE HUD PILL (ZERO MODAL LOCKOUTS)
	-- =========================================================================
	local rangeHudPill = Instance.new("Frame")
	rangeHudPill.Name = "OpenRangeHUDPill"
	rangeHudPill.AnchorPoint = Vector2.new(0, 1)
	rangeHudPill.Position = UDim2.new(0, 14, 1, -68)
	rangeHudPill.Size = UDim2.fromOffset(0, 44)
	rangeHudPill.AutomaticSize = Enum.AutomaticSize.X
	rangeHudPill.BackgroundColor3 = Color3.fromRGB(22, 26, 36)
	rangeHudPill.BackgroundTransparency = 0.08
	rangeHudPill.BorderSizePixel = 0
	rangeHudPill.Visible = false
	rangeHudPill.ZIndex = 35
	rangeHudPill.Parent = screenGui
	addCorner(rangeHudPill, 12)
	addStroke(rangeHudPill, 2.6, C.SkyBlue)

	local rangePad = Instance.new("UIPadding")
	rangePad.PaddingLeft = UDim.new(0, 12)
	rangePad.PaddingRight = UDim.new(0, 12)
	rangePad.PaddingTop = UDim.new(0, 4)
	rangePad.PaddingBottom = UDim.new(0, 4)
	rangePad.Parent = rangeHudPill

	local rangeStack = Instance.new("UIListLayout")
	rangeStack.FillDirection = Enum.FillDirection.Vertical
	rangeStack.HorizontalAlignment = Enum.HorizontalAlignment.Left
	rangeStack.VerticalAlignment = Enum.VerticalAlignment.Center
	rangeStack.Padding = UDim.new(0, 1)
	rangeStack.SortOrder = Enum.SortOrder.LayoutOrder
	rangeStack.Parent = rangeHudPill

	local rangeTitleLbl = Instance.new("TextLabel")
	rangeTitleLbl.Name = "RangeTitleLabel"
	rangeTitleLbl.BackgroundTransparency = 1
	rangeTitleLbl.Size = UDim2.fromOffset(0, 19)
	rangeTitleLbl.AutomaticSize = Enum.AutomaticSize.X
	rangeTitleLbl.Font = Enum.Font.FredokaOne
	rangeTitleLbl.Text = "OPEN RANGE · MAX 45m"
	rangeTitleLbl.TextColor3 = C.SunYellow
	rangeTitleLbl.TextStrokeColor3 = C.DarkOutline
	rangeTitleLbl.TextStrokeTransparency = 0.15
	rangeTitleLbl.TextSize = 15
	rangeTitleLbl.TextXAlignment = Enum.TextXAlignment.Left
	rangeTitleLbl.LayoutOrder = 1
	rangeTitleLbl.Parent = rangeHudPill

	local rangeHintLbl = Instance.new("TextLabel")
	rangeHintLbl.Name = "RangeHintLabel"
	rangeHintLbl.BackgroundTransparency = 1
	rangeHintLbl.Size = UDim2.fromOffset(0, 15)
	rangeHintLbl.AutomaticSize = Enum.AutomaticSize.X
	rangeHintLbl.Font = Enum.Font.SourceSansBold
	rangeHintLbl.Text = "CLICK / SPACE TO THROW"
	rangeHintLbl.TextColor3 = C.White
	rangeHintLbl.TextStrokeColor3 = C.DarkOutline
	rangeHintLbl.TextStrokeTransparency = 0.25
	rangeHintLbl.TextSize = 12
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
	plazaBar.Size = UDim2.new(0.52, 0, 0, 56)
	plazaBar.BackgroundTransparency = 1
	plazaBar.Parent = screenGui

	local plazaSizeLimit = Instance.new("UISizeConstraint")
	plazaSizeLimit.MaxSize = Vector2.new(440, 56)
	plazaSizeLimit.MinSize = Vector2.new(200, 44)
	plazaSizeLimit.Parent = plazaBar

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

	local qpPad = Instance.new("UIPadding")
	qpPad.PaddingLeft = UDim.new(0, 12)
	qpPad.PaddingRight = UDim.new(0, 12)
	qpPad.PaddingTop = UDim.new(0, 6)
	qpPad.PaddingBottom = UDim.new(0, 6)
	qpPad.Parent = quickPlayBtn

	local onboardingPill = Instance.new("TextButton")
	onboardingPill.Name = "OnboardingHintPill"
	onboardingPill.AnchorPoint = Vector2.new(0.5, 1)
	onboardingPill.Position = UDim2.new(0.5, 0, 1, -2)
	onboardingPill.Size = UDim2.new(1, 0, 0, 34)
	onboardingPill.BackgroundColor3 = C.Cream
	onboardingPill.BorderSizePixel = 0
	onboardingPill.AutoButtonColor = true
	onboardingPill.Font = Enum.Font.SourceSansBold
	onboardingPill.Text = "Walk down Fiesta Boulevard to the Covered Court or click GAMES! [E]"
	onboardingPill.TextColor3 = C.DarkOutline
	onboardingPill.TextScaled = true
	onboardingPill.Visible = true
	onboardingPill.Parent = plazaBar
	addCorner(onboardingPill, 12)
	addStroke(onboardingPill, 2.5)
	popWidget(onboardingPill, 0.84)

	local obPad = Instance.new("UIPadding")
	obPad.PaddingLeft = UDim.new(0, 10)
	obPad.PaddingRight = UDim.new(0, 10)
	obPad.PaddingTop = UDim.new(0, 5)
	obPad.PaddingBottom = UDim.new(0, 5)
	obPad.Parent = onboardingPill

	-- =========================================================================
	-- 3. ACTIVE MINIGAME OVERLAY (KEEPS CENTRAL 60%x60% COMPLETELY CLEAR)
	-- =========================================================================
	local minigameLayer = Instance.new("Frame")
	minigameLayer.Name = "ActiveMinigameOverlay"
	minigameLayer.Size = UDim2.fromScale(1, 1)
	minigameLayer.BackgroundTransparency = 1
	minigameLayer.Visible = false
	minigameLayer.Parent = screenGui

	local mgHeader = Instance.new("Frame")
	mgHeader.AnchorPoint = Vector2.new(0.5, 0)
	mgHeader.Position = UDim2.new(0.5, 0, 0, 10)
	mgHeader.Size = UDim2.fromOffset(300, 46)
	mgHeader.BackgroundColor3 = C.FiestaRed
	mgHeader.BorderSizePixel = 0
	mgHeader.Parent = minigameLayer
	addCorner(mgHeader, 14)
	addStroke(mgHeader, 2.8)

	local mgTitle = Instance.new("TextLabel")
	mgTitle.BackgroundTransparency = 1
	mgTitle.Position = UDim2.fromOffset(8, 2)
	mgTitle.Size = UDim2.new(1, -16, 0, 24)
	mgTitle.Text = "PALO SEBO"
	mgTitle.TextSize = 21
	styleBoldText(mgTitle, Enum.Font.FredokaOne)
	mgTitle.Parent = mgHeader

	local mgSubtitle = Instance.new("TextLabel")
	mgSubtitle.BackgroundTransparency = 1
	mgSubtitle.Position = UDim2.fromOffset(8, 26)
	mgSubtitle.Size = UDim2.new(1, -16, 0, 16)
	mgSubtitle.Font = Enum.Font.Cartoon
	mgSubtitle.Text = "Tap SPACE or CLIMB to beat the grease!"
	mgSubtitle.TextColor3 = C.Cream
	mgSubtitle.TextStrokeColor3 = C.DarkOutline
	mgSubtitle.TextStrokeTransparency = 0.2
	mgSubtitle.TextSize = 12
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
	meterLabel.TextSize = 15
	meterLabel.TextXAlignment = Enum.TextXAlignment.Left
	meterLabel.Parent = meterCard

	local meterScoreLabel = Instance.new("TextLabel")
	meterScoreLabel.BackgroundTransparency = 1
	meterScoreLabel.Position = UDim2.new(0.6, 0, 0, 4)
	meterScoreLabel.Size = UDim2.new(0.4, -12, 0, 20)
	meterScoreLabel.Font = Enum.Font.SourceSansBold
	meterScoreLabel.Text = "Streak: 0"
	meterScoreLabel.TextColor3 = C.FiestaRed
	meterScoreLabel.TextSize = 15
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
	exitBtn.Size = UDim2.fromOffset(104, 44)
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

	-- Tiny Shift Lock Hint Badge placed cleanly above the bottom-left Php pill
	local shiftLockHint = Instance.new("TextLabel")
	shiftLockHint.Name = "ShiftLockHintBadge"
	shiftLockHint.AnchorPoint = Vector2.new(0, 1)
	shiftLockHint.Position = UDim2.new(0, 14, 1, -68)
	shiftLockHint.Size = UDim2.fromOffset(138, 28)
	shiftLockHint.BackgroundColor3 = C.DarkOutline
	shiftLockHint.BackgroundTransparency = 0.12
	shiftLockHint.BorderSizePixel = 0
	shiftLockHint.Font = Enum.Font.SourceSansBold
	shiftLockHint.Text = "SHIFT = LOCK AIM"
	shiftLockHint.TextColor3 = C.SunYellow
	shiftLockHint.TextStrokeColor3 = C.DarkOutline
	shiftLockHint.TextStrokeTransparency = 0.25
	shiftLockHint.TextSize = 13
	shiftLockHint.Visible = false
	shiftLockHint.Parent = minigameLayer
	addCorner(shiftLockHint, 9)
	addStroke(shiftLockHint, 2.2, C.SunYellow)

	-- =========================================================================
	-- 4. COALESCED SINGLE TOAST PILL (NEVER STACKS)
	-- =========================================================================
	local toastLabel = Instance.new("TextLabel")
	toastLabel.Name = "RewardToast"
	toastLabel.AnchorPoint = Vector2.new(0.5, 0)
	toastLabel.Position = UDim2.new(0.5, 0, 0, 50)
	toastLabel.Size = UDim2.fromOffset(0, 40)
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

	local toastConstraint = Instance.new("UISizeConstraint")
	toastConstraint.MinSize = Vector2.new(240, 40)
	toastConstraint.MaxSize = Vector2.new(560, 44)
	toastConstraint.Parent = toastLabel

	local toastTextConstraint = Instance.new("UITextSizeConstraint")
	toastTextConstraint.MaxTextSize = 21
	toastTextConstraint.MinTextSize = 12
	toastTextConstraint.Parent = toastLabel

	local toastPad = Instance.new("UIPadding")
	toastPad.PaddingLeft = UDim.new(0, 14)
	toastPad.PaddingRight = UDim.new(0, 14)
	toastPad.PaddingTop = UDim.new(0, 4)
	toastPad.PaddingBottom = UDim.new(0, 4)
	toastPad.Parent = toastLabel

	-- =========================================================================
	-- 5. GAME SELECTOR MODAL (RESPONSIVE <= 82% VIEWPORT HEIGHT + SCROLLING)
	-- =========================================================================
	local gamesModal = Instance.new("Frame")
	gamesModal.Name = "GameSelectorModal"
	gamesModal.AnchorPoint = Vector2.new(0.5, 0.5)
	gamesModal.Position = UDim2.fromScale(0.5, 0.5)
	gamesModal.Size = UDim2.fromScale(0.76, 0.82)
	gamesModal.BackgroundColor3 = C.Cream
	gamesModal.BorderSizePixel = 0
	gamesModal.Visible = false
	gamesModal.ZIndex = 50
	gamesModal.Parent = screenGui
	addCorner(gamesModal, 20)
	addStroke(gamesModal, 3.2)

	local gamesConstraint = Instance.new("UISizeConstraint")
	gamesConstraint.MaxSize = Vector2.new(490, 436)
	gamesConstraint.MinSize = Vector2.new(300, 220)
	gamesConstraint.Parent = gamesModal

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
	gamesTitle.Text = "FIESTA GAMES!"
	gamesTitle.TextSize = 26
	gamesTitle.TextXAlignment = Enum.TextXAlignment.Left
	styleBoldText(gamesTitle, Enum.Font.FredokaOne)
	gamesTitle.Parent = gamesBanner

	local closeGamesBtn = Instance.new("TextButton")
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
	gamesList.Position = UDim2.fromOffset(12, 64)
	gamesList.Size = UDim2.new(1, -24, 1, -74)
	gamesList.CanvasSize = UDim2.fromOffset(0, 0)
	gamesList.AutomaticCanvasSize = Enum.AutomaticSize.Y
	gamesList.ScrollingDirection = Enum.ScrollingDirection.Y
	gamesList.ScrollBarThickness = 8
	gamesList.BorderSizePixel = 0
	gamesList.Parent = gamesModal

	local gamesPad = Instance.new("UIPadding")
	gamesPad.PaddingRight = UDim.new(0, 10)
	gamesPad.PaddingBottom = UDim.new(0, 8)
	gamesPad.Parent = gamesList

	local gamesLayout = Instance.new("UIListLayout")
	gamesLayout.Padding = UDim.new(0, 10)
	gamesLayout.SortOrder = Enum.SortOrder.LayoutOrder
	gamesLayout.Parent = gamesList

	local gameSelectedCallback: ((MinigameId) -> ())? = nil

	for i, id in ipairs(GameConfig.MinigameOrder) do
		local def = GameConfig.Minigames[id]

		local card = Instance.new("Frame")
		card.Size = UDim2.new(1, -4, 0, 80)
		card.BackgroundColor3 = C.White
		card.BorderSizePixel = 0
		card.LayoutOrder = i
		card.Parent = gamesList
		addCorner(card, 14)
		addStroke(card, 2.6)

		local tagBadge = Instance.new("TextLabel")
		tagBadge.AnchorPoint = Vector2.new(0, 0.5)
		tagBadge.Position = UDim2.new(0, 10, 0.5, 0)
		tagBadge.Size = UDim2.fromOffset(76, 54)
		tagBadge.BackgroundColor3 = def.accentColor
		tagBadge.BorderSizePixel = 0
		tagBadge.Text = def.tag
		tagBadge.TextSize = 18
		styleBoldText(tagBadge, Enum.Font.FredokaOne)
		tagBadge.Parent = card
		addCorner(tagBadge, 12)
		addStroke(tagBadge, 2.4)

		local nameLbl = Instance.new("TextLabel")
		nameLbl.BackgroundTransparency = 1
		nameLbl.Position = UDim2.fromOffset(96, 8)
		nameLbl.Size = UDim2.new(1, -214, 0, 26)
		nameLbl.Font = Enum.Font.FredokaOne
		nameLbl.Text = def.title
		nameLbl.TextColor3 = C.DarkOutline
		nameLbl.TextSize = 20
		nameLbl.TextXAlignment = Enum.TextXAlignment.Left
		nameLbl.Parent = card

		local rewardLbl = Instance.new("TextLabel")
		rewardLbl.BackgroundTransparency = 1
		rewardLbl.Position = UDim2.fromOffset(96, 34)
		rewardLbl.Size = UDim2.new(1, -214, 0, 20)
		rewardLbl.Font = Enum.Font.SourceSansBold
		rewardLbl.Text = "REWARD: " .. def.rewardRangeText
		rewardLbl.TextColor3 = C.FiestaRed
		rewardLbl.TextSize = 15
		rewardLbl.TextXAlignment = Enum.TextXAlignment.Left
		rewardLbl.Parent = card

		local subLbl = Instance.new("TextLabel")
		subLbl.BackgroundTransparency = 1
		subLbl.Position = UDim2.fromOffset(96, 54)
		subLbl.Size = UDim2.new(1, -214, 0, 20)
		subLbl.Font = Enum.Font.Cartoon
		subLbl.Text = def.subtitle
		subLbl.TextColor3 = Color3.fromRGB(92, 82, 74)
		subLbl.TextSize = 13
		subLbl.TextTruncate = Enum.TextTruncate.AtEnd
		subLbl.TextXAlignment = Enum.TextXAlignment.Left
		subLbl.Parent = card

		local playBtn = Instance.new("TextButton")
		playBtn.Name = "Play_" .. id
		playBtn.AnchorPoint = Vector2.new(1, 0.5)
		playBtn.Position = UDim2.new(1, -10, 0.5, 0)
		playBtn.Size = UDim2.fromOffset(98, 50)
		playBtn.BackgroundColor3 = C.LeafGreen
		playBtn.BorderSizePixel = 0
		playBtn.AutoButtonColor = true
		playBtn.Text = "PLAY"
		playBtn.TextSize = 22
		styleBoldText(playBtn, Enum.Font.FredokaOne)
		playBtn.Parent = card
		addCorner(playBtn, 14)
		addStroke(playBtn, 2.8)
		attachButtonBounce(playBtn)

		playBtn.MouseButton1Click:Connect(function()
			gamesModal.Visible = false
			if gameSelectedCallback then
				gameSelectedCallback(id)
			end
		end)
	end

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

	local shopConstraint = Instance.new("UISizeConstraint")
	shopConstraint.MaxSize = Vector2.new(486, 440)
	shopConstraint.MinSize = Vector2.new(300, 220)
	shopConstraint.Parent = shopModal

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

	local closeShopBtn = Instance.new("TextButton")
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

	local shopPad = Instance.new("UIPadding")
	shopPad.PaddingRight = UDim.new(0, 10)
	shopPad.PaddingBottom = UDim.new(0, 8)
	shopPad.Parent = shopList

	local shopLayout = Instance.new("UIListLayout")
	shopLayout.Padding = UDim.new(0, 10)
	shopLayout.SortOrder = Enum.SortOrder.LayoutOrder
	shopLayout.Parent = shopList

	local shopRows: { [string]: ShopRowWidgets } = {}
	local shopItemCallback: ((ShopItemId) -> ())? = nil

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
		buyBtn.Text = "Php " .. tostring(item.price)
		buyBtn.TextSize = 18
		styleBoldText(buyBtn, Enum.Font.FredokaOne)
		buyBtn.Parent = card
		addCorner(buyBtn, 12)
		addStroke(buyBtn, 2.6)
		attachButtonBounce(buyBtn)

		buyBtn.MouseButton1Click:Connect(function()
			if shopItemCallback then
				shopItemCallback(item.id)
			end
		end)

		shopRows[item.id] = { button = buyBtn }
	end

	-- =========================================================================
	-- 7. ZERO-PARAGRAPH SILHOUETTE CARD-GRID INDEX MODAL (3 CARDS PER ROW)
	-- =========================================================================
	local indexModal = Instance.new("Frame")
	indexModal.Name = "RarityIndexModal"
	indexModal.AnchorPoint = Vector2.new(0.5, 0.5)
	indexModal.Position = UDim2.fromScale(0.5, 0.5)
	indexModal.Size = UDim2.fromScale(0.84, 0.82)
	indexModal.BackgroundColor3 = C.Cream
	indexModal.BorderSizePixel = 0
	indexModal.Visible = false
	indexModal.ZIndex = 50
	indexModal.Parent = screenGui
	addCorner(indexModal, 20)
	addStroke(indexModal, 3.2)

	local indexConstraint = Instance.new("UISizeConstraint")
	indexConstraint.MaxSize = Vector2.new(560, 480)
	indexConstraint.MinSize = Vector2.new(330, 260)
	indexConstraint.Parent = indexModal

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

	local indexFoundPill = Instance.new("TextLabel")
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

	local foundPillPad = Instance.new("UIPadding")
	foundPillPad.PaddingLeft = UDim.new(0, 9)
	foundPillPad.PaddingRight = UDim.new(0, 9)
	foundPillPad.Parent = indexFoundPill

	local indexBonusPill = Instance.new("TextLabel")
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

	local bonusPillPad = Instance.new("UIPadding")
	bonusPillPad.PaddingLeft = UDim.new(0, 9)
	bonusPillPad.PaddingRight = UDim.new(0, 9)
	bonusPillPad.Parent = indexBonusPill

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

	local closeIndexBtn = Instance.new("TextButton")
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

	local indexPad = Instance.new("UIPadding")
	indexPad.PaddingLeft = UDim.new(0, 4)
	indexPad.PaddingRight = UDim.new(0, 12)
	indexPad.PaddingTop = UDim.new(0, 4)
	indexPad.PaddingBottom = UDim.new(0, 10)
	indexPad.Parent = indexList

	local indexGridLayout = Instance.new("UIGridLayout")
	indexGridLayout.CellSize = UDim2.new(0.333, -6, 0, 166)
	indexGridLayout.CellPadding = UDim2.fromOffset(8, 8)
	indexGridLayout.FillDirection = Enum.FillDirection.Horizontal
	indexGridLayout.FillDirectionMaxCells = 3
	indexGridLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	indexGridLayout.SortOrder = Enum.SortOrder.LayoutOrder
	indexGridLayout.Parent = indexList

	local trophyCarryCallback: ((TrophyId) -> ())? = nil
	local trophyPlaceCallback: ((TrophyId) -> ())? = nil
	local indexCards: { [string]: IndexCardWidgets } = {}
	local indexSpinConn: RBXScriptConnection? = nil
	local indexSpinAngle = 0

	local function stopIndexSpin()
		if indexSpinConn then
			indexSpinConn:Disconnect()
			indexSpinConn = nil
		end
	end

	local function updateCardViewportCamera(widgets: IndexCardWidgets, baseAngle: number)
		local angle = baseAngle + widgets.phaseOffset
		local dist = widgets.orbitDistance
		local center = widgets.orbitCenter
		local camPos = center + Vector3.new(math.cos(angle) * dist, widgets.orbitHeight, math.sin(angle) * dist)
		widgets.camera.CFrame = CFrame.lookAt(camPos, center)
	end

	local function startIndexSpin()
		if indexSpinConn or not indexModal.Visible then
			return
		end
		indexSpinConn = RunService.RenderStepped:Connect(function(dt: number)
			if not indexModal.Visible then
				stopIndexSpin()
				return
			end
			indexSpinAngle = (indexSpinAngle + dt * 0.85) % (math.pi * 2)
			for _, tid in ipairs(GameConfig.TrophyOrder) do
				local widgets = indexCards[tid]
				if widgets then
					updateCardViewportCamera(widgets, indexSpinAngle)
				end
			end
		end)
	end

	local function populateCardViewport(tid: TrophyId, widgets: IndexCardWidgets, variantId: string, unlocked: boolean)
		if widgets.renderedVariant ~= variantId then
			widgets.worldModel:ClearAllChildren()
			local model = GameConfig.buildTrophyModel(tid, variantId, 1)
			model.Parent = widgets.worldModel
			local bboxCF, bboxSize = model:GetBoundingBox()
			local maxDim = math.max(bboxSize.X, bboxSize.Y, bboxSize.Z, 1.4)
			widgets.orbitCenter = bboxCF.Position
			widgets.orbitDistance = maxDim * 1.65
			widgets.orbitHeight = maxDim * 0.34
			widgets.renderedVariant = variantId
			updateCardViewportCamera(widgets, indexSpinAngle)
		end

		if unlocked then
			widgets.viewport.ImageColor3 = Color3.new(1, 1, 1)
			widgets.viewport.Ambient = UNLOCKED_AMBIENT
			widgets.viewport.LightColor = UNLOCKED_LIGHT
		else
			widgets.viewport.ImageColor3 = Color3.new(0, 0, 0)
			widgets.viewport.Ambient = Color3.new(0, 0, 0)
			widgets.viewport.LightColor = Color3.new(0, 0, 0)
		end
	end

	for orderIdx, tid in ipairs(GameConfig.TrophyOrder) do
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

		local cardStroke = Instance.new("UIStroke")
		cardStroke.Color = rarityColor
		cardStroke.Thickness = 3.2
		cardStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		cardStroke.Parent = card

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

		local iconBadge = Instance.new("Frame")
		iconBadge.Name = "SilhouetteBadge"
		iconBadge.AnchorPoint = Vector2.new(0.5, 0)
		iconBadge.Position = UDim2.new(0.5, 0, 0, 26)
		iconBadge.Size = UDim2.new(1, -24, 0, 64)
		iconBadge.BackgroundColor3 = SILHOUETTE_WELL_BG
		iconBadge.BorderSizePixel = 0
		iconBadge.ClipsDescendants = true
		iconBadge.Parent = card
		addCorner(iconBadge, 12)

		local iconStroke = Instance.new("UIStroke")
		iconStroke.Color = rarityColor
		iconStroke.Thickness = 2.2
		iconStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		iconStroke.Parent = iconBadge

		local viewport = Instance.new("ViewportFrame")
		viewport.Name = "TrophyViewport"
		viewport.Size = UDim2.fromScale(1, 1)
		viewport.BackgroundTransparency = 1
		viewport.BorderSizePixel = 0
		viewport.LightDirection = Vector3.new(-1, -1.2, -1).Unit
		viewport.ImageColor3 = Color3.new(0, 0, 0)
		viewport.Ambient = Color3.new(0, 0, 0)
		viewport.LightColor = Color3.new(0, 0, 0)
		viewport.Parent = iconBadge
		addCorner(viewport, 12)

		local worldModel = Instance.new("WorldModel")
		worldModel.Name = "TrophyWorld"
		worldModel.Parent = viewport

		local camera = Instance.new("Camera")
		camera.Name = "TrophyCamera"
		camera.FieldOfView = 38
		camera.Parent = viewport
		viewport.CurrentCamera = camera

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
		ratePill.Size = UDim2.new(1, -14, 0, 17)
		ratePill.BackgroundColor3 = C.Cream
		ratePill.BorderSizePixel = 0
		ratePill.Font = Enum.Font.SourceSansBold
		ratePill.Text = "+Php 0/min"
		ratePill.TextColor3 = C.DarkOutline
		ratePill.TextSize = 11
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
		carryBtn.TextSize = 11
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
		placeBtn.TextSize = 11
		placeBtn.Visible = false
		styleBoldText(placeBtn, Enum.Font.FredokaOne)
		placeBtn.Parent = card
		addCorner(placeBtn, 8)
		addStroke(placeBtn, 1.8)
		attachButtonBounce(placeBtn)

		carryBtn.MouseButton1Click:Connect(function()
			if trophyCarryCallback then
				trophyCarryCallback(tid)
			end
		end)
		placeBtn.MouseButton1Click:Connect(function()
			if trophyPlaceCallback then
				trophyPlaceCallback(tid)
			end
		end)

		local cardWidgets: IndexCardWidgets = {
			card = card,
			cardStroke = cardStroke,
			iconBadge = iconBadge,
			iconStroke = iconStroke,
			viewport = viewport,
			worldModel = worldModel,
			camera = camera,
			orbitCenter = Vector3.zero,
			orbitDistance = 4.5,
			orbitHeight = 1.2,
			phaseOffset = (orderIdx - 1) * 0.55,
			renderedVariant = nil,
			starBadge = starBadge,
			nameLbl = nameLbl,
			ratePill = ratePill,
			lockedBadge = lockedBadge,
			carryBtn = carryBtn,
			placeBtn = placeBtn,
		}
		indexCards[tid] = cardWidgets
		populateCardViewport(tid, cardWidgets, "Normal", false)
	end

	-- =========================================================================
	-- 7B. GACHA PALAYOK MODAL (3 TIERS + ODDS + SMASH BUTTONS)
	-- =========================================================================
	local gachaModal = Instance.new("Frame")
	gachaModal.Name = "GachaPalayokModal"
	gachaModal.AnchorPoint = Vector2.new(0.5, 0.5)
	gachaModal.Position = UDim2.fromScale(0.5, 0.5)
	gachaModal.Size = UDim2.fromScale(0.78, 0.82)
	gachaModal.BackgroundColor3 = C.Cream
	gachaModal.BorderSizePixel = 0
	gachaModal.Visible = false
	gachaModal.ZIndex = 50
	gachaModal.Parent = screenGui
	addCorner(gachaModal, 20)
	addStroke(gachaModal, 3.2)

	local gachaConstraint = Instance.new("UISizeConstraint")
	gachaConstraint.MaxSize = Vector2.new(500, 390)
	gachaConstraint.MinSize = Vector2.new(300, 220)
	gachaConstraint.Parent = gachaModal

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

	local closeGachaBtn = Instance.new("TextButton")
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

	local gachaPad = Instance.new("UIPadding")
	gachaPad.PaddingRight = UDim.new(0, 10)
	gachaPad.PaddingBottom = UDim.new(0, 8)
	gachaPad.Parent = gachaList

	local gachaLayout = Instance.new("UIListLayout")
	gachaLayout.Padding = UDim.new(0, 10)
	gachaLayout.SortOrder = Enum.SortOrder.LayoutOrder
	gachaLayout.Parent = gachaList

	local gachaCrateCallback: ((GachaCrateId) -> ())? = nil
	for i, crateId in ipairs(GameConfig.GachaCrateOrder) do
		local crate = GameConfig.GachaCrates[crateId]
		local card = Instance.new("Frame")
		card.Size = UDim2.new(1, -4, 0, 86)
		card.BackgroundColor3 = C.White
		card.BorderSizePixel = 0
		card.LayoutOrder = i
		card.Parent = gachaList
		addCorner(card, 14)
		addStroke(card, 2.8)

		local potBadge = Instance.new("TextLabel")
		potBadge.AnchorPoint = Vector2.new(0, 0.5)
		potBadge.Position = UDim2.new(0, 10, 0.5, 0)
		potBadge.Size = UDim2.fromOffset(58, 58)
		potBadge.BackgroundColor3 = crate.accentColor
		potBadge.BorderSizePixel = 0
		potBadge.Text = "POT"
		potBadge.TextSize = 18
		styleBoldText(potBadge, Enum.Font.FredokaOne)
		potBadge.Parent = card
		addCorner(potBadge, 29)
		addStroke(potBadge, 2.4)

		local cTitle = Instance.new("TextLabel")
		cTitle.BackgroundTransparency = 1
		cTitle.Position = UDim2.fromOffset(78, 10)
		cTitle.Size = UDim2.new(1, -206, 0, 26)
		cTitle.Font = Enum.Font.FredokaOne
		cTitle.Text = crate.name
		cTitle.TextColor3 = C.DarkOutline
		cTitle.TextSize = 20
		cTitle.TextXAlignment = Enum.TextXAlignment.Left
		cTitle.Parent = card

		local cOdds = Instance.new("TextLabel")
		cOdds.BackgroundTransparency = 1
		cOdds.Position = UDim2.fromOffset(78, 38)
		cOdds.Size = UDim2.new(1, -206, 0, 36)
		cOdds.Font = Enum.Font.Cartoon
		cOdds.Text = crate.oddsSummary
		cOdds.TextColor3 = Color3.fromRGB(92, 82, 74)
		cOdds.TextSize = 12
		cOdds.TextWrapped = true
		cOdds.TextXAlignment = Enum.TextXAlignment.Left
		cOdds.Parent = card

		local smashBtn = Instance.new("TextButton")
		smashBtn.AnchorPoint = Vector2.new(1, 0.5)
		smashBtn.Position = UDim2.new(1, -10, 0.5, 0)
		smashBtn.Size = UDim2.fromOffset(112, 50)
		smashBtn.BackgroundColor3 = C.LeafGreen
		smashBtn.BorderSizePixel = 0
		smashBtn.AutoButtonColor = true
		smashBtn.Text = "Php " .. formatNumber(crate.price)
		smashBtn.TextSize = 18
		styleBoldText(smashBtn, Enum.Font.FredokaOne)
		smashBtn.Parent = card
		addCorner(smashBtn, 14)
		addStroke(smashBtn, 2.8)
		attachButtonBounce(smashBtn)

		smashBtn.MouseButton1Click:Connect(function()
			if gachaCrateCallback then
				gachaCrateCallback(crateId)
			end
		end)
	end

	-- =========================================================================
	-- 7C. 3-BEAT CINEMATIC GACHA REVEAL OVERLAY (SKIPPABLE AFTER BEAT 1)
	-- =========================================================================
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

	local revealConstraint = Instance.new("UISizeConstraint")
	revealConstraint.MaxSize = Vector2.new(430, 310)
	revealConstraint.MinSize = Vector2.new(280, 230)
	revealConstraint.Parent = revealCard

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

	-- =========================================================================
	-- 7D. SERVER-WIDE MYTHIC / CELESTIAL ANNOUNCEMENT BANNER
	-- =========================================================================
	local serverBanner = Instance.new("TextLabel")
	serverBanner.Name = "ServerAnnouncementBanner"
	serverBanner.AnchorPoint = Vector2.new(0.5, 0)
	serverBanner.Position = UDim2.new(0.5, 0, 0, 50)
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

	local sbLimit = Instance.new("UISizeConstraint")
	sbLimit.MaxSize = Vector2.new(540, 46)
	sbLimit.MinSize = Vector2.new(260, 36)
	sbLimit.Parent = serverBanner

	local sbPad = Instance.new("UIPadding")
	sbPad.PaddingLeft = UDim.new(0, 14)
	sbPad.PaddingRight = UDim.new(0, 14)
	sbPad.PaddingTop = UDim.new(0, 6)
	sbPad.PaddingBottom = UDim.new(0, 6)
	sbPad.Parent = serverBanner

	-- =========================================================================
	-- 7E. BAHAY UPGRADE CELEBRATION BANNER (STAGE NAME + UNLOCKED PERK LABEL)
	-- =========================================================================
	local upgradeBanner = Instance.new("Frame")
	upgradeBanner.Name = "BahayUpgradeBanner"
	upgradeBanner.AnchorPoint = Vector2.new(0.5, 0)
	upgradeBanner.Position = UDim2.new(0.5, 0, 0, 50)
	upgradeBanner.Size = UDim2.new(0.72, 0, 0, 64)
	upgradeBanner.BackgroundColor3 = C.LeafGreen
	upgradeBanner.BorderSizePixel = 0
	upgradeBanner.Visible = false
	upgradeBanner.ZIndex = 66
	upgradeBanner.Parent = screenGui
	addCorner(upgradeBanner, 16)
	addStroke(upgradeBanner, 3.2)

	local ubLimit = Instance.new("UISizeConstraint")
	ubLimit.MaxSize = Vector2.new(520, 68)
	ubLimit.MinSize = Vector2.new(280, 56)
	ubLimit.Parent = upgradeBanner

	local ubPad = Instance.new("UIPadding")
	ubPad.PaddingLeft = UDim.new(0, 14)
	ubPad.PaddingRight = UDim.new(0, 14)
	ubPad.PaddingTop = UDim.new(0, 5)
	ubPad.PaddingBottom = UDim.new(0, 5)
	ubPad.Parent = upgradeBanner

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

	-- =========================================================================
	-- CALLBACKS & CONTROLLER
	-- =========================================================================
	local actionCallback: (() -> ())? = nil
	local exitCallback: (() -> ())? = nil
	local leaveTrainingCallback: (() -> ())? = nil
	local trainingBonusCallback: (() -> ())? = nil
	local plazaCallback: (() -> ())? = nil
	local homeCallback: (() -> ())? = nil
	local quickPlayCallback: (() -> ())? = nil
	local toastSerial = 0
	local lastToastMsg: string? = nil
	local lastQuickPlayLabel: string? = nil
	local onboardingDismissed = false
	local onboardingSerial = 0

	local CONTROL_REMINDERS: { [MinigameId]: string } = {
		PaloSebo = "Tap SPACE or CLIMB to beat the grease!",
		TumbangPreso = "Press SPACE to lock aim & throw! (SHIFT = Lock Aim)",
		LuksongTinik = "Press SPACE or JUMP right before the hurdle!",
		HampasPalayok = "Press SPACE or SWING when the pot hits the star!",
	}

	local function dismissOnboarding(fade: boolean)
		if onboardingDismissed then
			return
		end
		onboardingDismissed = true
		onboardingSerial += 1
		local mySerial = onboardingSerial
		if fade and onboardingPill.Visible then
			local fadeInfo = TweenInfo.new(0.6, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
			TweenService:Create(onboardingPill, fadeInfo, { BackgroundTransparency = 1, TextTransparency = 1 }):Play()
			local pillStroke = onboardingPill:FindFirstChildOfClass("UIStroke")
			if pillStroke then
				TweenService:Create(pillStroke, fadeInfo, { Transparency = 1 }):Play()
			end
			task.delay(0.62, function()
				if onboardingSerial == mySerial then
					onboardingPill.Visible = false
				end
			end)
		else
			onboardingPill.Visible = false
		end
	end

	local function showOnboardingHint(text: string)
		onboardingSerial += 1
		local mySerial = onboardingSerial
		onboardingDismissed = false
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
			if onboardingSerial == mySerial then
				dismissOnboarding(true)
			end
		end)
	end

	onboardingPill.MouseButton1Click:Connect(function()
		dismissOnboarding(false)
	end)

	do
		local initialSerial = onboardingSerial
		task.delay(9.0, function()
			if onboardingSerial == initialSerial then
				dismissOnboarding(true)
			end
		end)
	end

	local function closeAllModals()
		shopModal.Visible = false
		gamesModal.Visible = false
		indexModal.Visible = false
		gachaModal.Visible = false
		stopIndexSpin()
	end

	local function openGacha(isOpen: boolean)
		if isOpen then
			dismissOnboarding(false)
			closeAllModals()
			gachaModal.Visible = true
			popWidget(gachaModal, 0.78)
		else
			gachaModal.Visible = false
		end
	end

	closeGachaBtn.MouseButton1Click:Connect(function()
		openGacha(false)
	end)

	local revealSerial = 0
	local revealSkipRequested = false
	local revealCurrentTrophyId: TrophyId? = nil
	local bannerSerial = 0
	local upgradeBannerSerial = 0
	local currentHouseStage = 1
	local lastKnownHouseStage: number? = nil
	local equipBestDesiredVisible = false
	local inActivityMode = false

	local function syncEquipBestQuickVisibility(animatePop: boolean)
		local shouldShow = equipBestDesiredVisible and not inActivityMode
		local wasVisible = equipBestQuickBtn.Visible
		equipBestQuickBtn.Visible = shouldShow
		if animatePop and shouldShow and not wasVisible then
			popWidget(equipBestQuickBtn, 0.8)
		end
	end

	local function triggerUpgradeCelebration(stageDef: GameConfig.BahayStageDef)
		upgradeBannerSerial += 1
		local serial = upgradeBannerSerial
		toastLabel.Visible = false
		upgradeBanner.BackgroundColor3 = stageDef.accentColor
		upgradeBannerTitle.Text = "BAHAY UPGRADED: " .. string.upper(stageDef.name) .. "!"
		upgradeBannerPerk.Text = stageDef.perkLabel
		upgradeBanner.Visible = true
		popWidget(upgradeBanner, 0.72)

		task.delay(4.2, function()
			if upgradeBannerSerial == serial then
				upgradeBanner.Visible = false
			end
		end)
	end

	local function showRevealBeat3(result: GachaRevealPayload)
		revealPot.Visible = false
		revealRollLbl.Visible = false
		revealSkipBtn.Visible = false

		local rarityDef = GameConfig.getRarity(result.rarity)
		local rarityColor = if rarityDef then rarityDef.color else C.SunYellow
		local variantDef = GameConfig.getTrophyVariant(result.variantId)

		revealCurrentTrophyId = result.trophyId :: TrophyId
		revealCard.Visible = true
		revealRarityBadge.Text = if rarityDef then rarityDef.label else string.upper(result.rarity)
		revealRarityBadge.BackgroundColor3 = rarityColor
		revealRays.BackgroundColor3 = rarityColor
		revealTrophyName.Text = result.trophyName
		revealVariantLbl.Text = string.format("%s VARIANT (%.1fx)", result.variantLabel, result.variantMultiplier)
		revealVariantLbl.TextColor3 = if result.variantId == "Normal" then C.DarkOutline else variantDef.color

		if result.isDuplicate then
			revealRateLbl.Text = string.format(
				"+Php %d/min  •  DUPLICATE ★%d (+Php %d BONUS!)",
				result.phpPerMin,
				result.newLevel,
				result.bonusPhp
			)
		else
			revealRateLbl.Text = string.format("+Php %d/min  •  NEW DISCOVERY!", result.phpPerMin)
		end

		local cardStroke = revealCard:FindFirstChildOfClass("UIStroke")
		if cardStroke then
			cardStroke.Color = rarityColor
		end

		popWidget(revealCard, 0.65)
		-- Gentle spinning radial rays behind the revealed trophy card
		local mySerial = revealSerial
		task.spawn(function()
			while revealSerial == mySerial and revealCard.Visible do
				revealRays.Rotation = (revealRays.Rotation + 2.2) % 360
				task.wait(0.03)
			end
		end)
	end

	revealSkipBtn.MouseButton1Click:Connect(function()
		revealSkipRequested = true
	end)

	revealContinueBtn.MouseButton1Click:Connect(function()
		revealSerial += 1
		revealOverlay.Visible = false
		revealCard.Visible = false
	end)

	revealEquipBtn.MouseButton1Click:Connect(function()
		local tid = revealCurrentTrophyId
		revealSerial += 1
		revealOverlay.Visible = false
		revealCard.Visible = false
		if tid and trophyCarryCallback then
			trophyCarryCallback(tid)
		end
	end)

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
			gamesModal.Visible = true
			popWidget(gamesModal, 0.78)
		else
			gamesModal.Visible = false
		end
	end

	local function openIndex(isOpen: boolean)
		if isOpen then
			dismissOnboarding(false)
			closeAllModals()
			indexModal.Visible = true
			popWidget(indexModal, 0.78)
			startIndexSpin()
		else
			indexModal.Visible = false
			stopIndexSpin()
		end
	end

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

	plazaReturnBtn.MouseButton1Click:Connect(function()
		closeAllModals()
		if plazaCallback then
			plazaCallback()
		end
	end)

	homeReturnBtn.MouseButton1Click:Connect(function()
		closeAllModals()
		if homeCallback then
			homeCallback()
		end
	end)

	actionBtn.MouseButton1Click:Connect(function()
		if actionCallback then
			actionCallback()
		end
	end)

	exitBtn.MouseButton1Click:Connect(function()
		if exitCallback then
			exitCallback()
		end
	end)

	leaveTrainBtn.MouseButton1Click:Connect(function()
		if leaveTrainingCallback then
			leaveTrainingCallback()
		end
	end)

	trainBonusBtn.MouseButton1Click:Connect(function()
		trainBonusBtn.Visible = false
		if trainingBonusCallback then
			trainingBonusCallback()
		end
	end)

	local function refreshTrainingLabels(throwPower: number)
		local rounded = math.floor(throwPower + 0.5)
		trainPowerLbl.Text = "THROW POWER: " .. formatNumber(rounded)
		local nextLine = GameConfig.getNextThrowLine(rounded)
		if nextLine then
			local curLine = GameConfig.getUnlockedThrowLine(rounded)
			local span = math.max(1, nextLine.requiredPower - curLine.requiredPower)
			local frac = math.clamp((rounded - curLine.requiredPower) / span, 0, 1)
			trainNextLbl.Text = string.format("NEXT: %s (%d)", nextLine.name, nextLine.requiredPower)
			trainFill.Size = UDim2.fromScale(frac, 1)
			trainFill.BackgroundColor3 = nextLine.color
		else
			trainNextLbl.Text = "MAX LINE UNLOCKED: Fiesta Legend (2.0x Php!)"
			trainFill.Size = UDim2.fromScale(1, 1)
			trainFill.BackgroundColor3 = C.LeafGreen
		end
	end

	quickPlayBtn.MouseButton1Click:Connect(function()
		if quickPlayCallback then
			quickPlayCallback()
		end
	end)

	bahayPerkPill.MouseButton1Click:Connect(function()
		local nextStage = GameConfig.getBahayStage(currentHouseStage + 1)
		local curStage = GameConfig.getBahayStage(currentHouseStage) or GameConfig.BahayStages[1]
		toastSerial += 1
		local serial = toastSerial
		if nextStage then
			local msg = string.format(
				"NEXT: %s (Php %s) · %s",
				nextStage.name,
				formatNumber(nextStage.cost),
				nextStage.perkLabel
			)
			lastToastMsg = msg
			toastLabel.Text = msg
			toastLabel.BackgroundColor3 = nextStage.accentColor
		else
			local msg = string.format("MAX BAHAY: %s · %s", curStage.name, curStage.perkLabel)
			lastToastMsg = msg
			toastLabel.Text = msg
			toastLabel.BackgroundColor3 = curStage.accentColor
		end
		toastLabel.Visible = true
		popWidget(toastLabel, 0.82)
		task.delay(3.0, function()
			if toastSerial == serial then
				toastLabel.Visible = false
				lastToastMsg = nil
			end
		end)
	end)

	local controller: FiestaHUDController = {
		screenGui = screenGui,

		updateShopState = function(_self: FiestaHUDController, state: ShopState)
			baryaValueLabel.Text = formatNumber(state.barya)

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
						row.button.Text = "Php " .. formatNumber(item.price)
						row.button.BackgroundColor3 = if state.barya >= item.price
							then C.LeafGreen
							else Color3.fromRGB(160, 152, 144)
					end
				end
			end

			-- Update Zero-Paragraph Silhouette Card-Grid INDEX
			local trophies = state.trophies or {}
			local discoveredTotal = 0
			for _, tid in ipairs(GameConfig.TrophyOrder) do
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
						widgets.iconBadge.BackgroundColor3 = trophyDef.primaryColor:Lerp(Color3.fromRGB(246, 242, 234), 0.72)
						widgets.iconStroke.Color = trophyDef.accentColor
						populateCardViewport(tid, widgets, bestVariant, true)
						widgets.starBadge.Text = "★" .. tostring(clampedStars)
						widgets.starBadge.Visible = true
						widgets.nameLbl.Text = trophyDef.name
						widgets.nameLbl.TextColor3 = C.DarkOutline
						widgets.ratePill.Text = string.format("+Php %s/min", formatNumber(rate))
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
					widgets.iconBadge.BackgroundColor3 = SILHOUETTE_WELL_BG
					widgets.iconStroke.Color = rarityColor
					populateCardViewport(tid, widgets, "Normal", false)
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

			-- Update active Bahay stage perk pill & celebrate stage upgrades automatically
			local stageNum = state.houseStage or 1
			local stageDef = GameConfig.getBahayStage(stageNum) or GameConfig.BahayStages[1]
			currentHouseStage = stageDef.stage
			bahayPerkPill.Text = string.format("LV.%d BAHAY · %s", stageDef.stage, stageDef.perkLabel)
			bahayPerkStroke.Color = stageDef.accentColor
			if lastKnownHouseStage ~= nil and stageDef.stage > lastKnownHouseStage then
				triggerUpgradeCelebration(stageDef)
			end
			lastKnownHouseStage = stageDef.stage
		end,

		pulsePhpCounter = function(_self: FiestaHUDController)
			local uiScale = ensureUIScale(phpPill)
			uiScale.Scale = 1.22
			TweenService:Create(uiScale, TWEEN_PULSE, { Scale = 1 }):Play()
		end,

		setPlazaPrompt = function(_self: FiestaHUDController, _promptText: string?, quickPlayLabel: string?)
			if quickPlayLabel then
				dismissOnboarding(false)
				quickPlayBtn.Text = quickPlayLabel
				if not quickPlayBtn.Visible or lastQuickPlayLabel ~= quickPlayLabel then
					quickPlayBtn.Visible = true
					popWidget(quickPlayBtn, 0.78)
				end
				lastQuickPlayLabel = quickPlayLabel
			else
				quickPlayBtn.Visible = false
				lastQuickPlayLabel = nil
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
			inActivityMode = true
			syncEquipBestQuickVisibility(false)
			rangeHudPill.Visible = false
			topCenterBar.Visible = false
			bahayPerkPill.Visible = false
			plazaBar.Visible = false
			minigameLayer.Visible = true
			shiftLockHint.Visible = (def.id == "TumbangPreso" or def.id == "HampasPalayok")
			mgHeader.BackgroundColor3 = def.accentColor
			mgTitle.Text = def.title
			mgSubtitle.Text = CONTROL_REMINDERS[def.id] or def.subtitle
			actionBtn.BackgroundColor3 = def.accentColor
			actionBtn.Text = def.actionVerb .. " [SPACE]"
			popWidget(mgHeader, 0.8)
			popWidget(actionBtn, 0.8)
		end,

		updateMinigameMeter = function(_self: FiestaHUDController, meter: MinigameMeterState)
			meterLabel.Text = meter.label
			meterScoreLabel.Text = meter.scoreText
			actionBtn.Text = meter.actionText

			local v = math.clamp(meter.value01, 0, 1)
			if meter.showNeedle then
				meterFill.Visible = false
				meterNeedle.Visible = true
				meterNeedle.Position = UDim2.fromScale(v, 0.5)
			else
				meterFill.Visible = true
				meterNeedle.Visible = false
				meterFill.Size = UDim2.fromScale(v, 1)
			end

			if meter.sweetSpotStart and meter.sweetSpotEnd then
				local s0 = math.clamp(meter.sweetSpotStart, 0, 1)
				local s1 = math.clamp(meter.sweetSpotEnd, s0, 1)
				sweetSpot.Visible = true
				sweetSpot.Position = UDim2.fromScale(s0, 0)
				sweetSpot.Size = UDim2.fromScale(s1 - s0, 1)
			else
				sweetSpot.Visible = false
			end
		end,

		exitMinigameUI = function(_self: FiestaHUDController)
			minigameLayer.Visible = false
			shiftLockHint.Visible = false
			inActivityMode = false
			topCenterBar.Visible = true
			bahayPerkPill.Visible = true
			plazaBar.Visible = true
			syncEquipBestQuickVisibility(false)
		end,

		enterTrainingUI = function(_self: FiestaHUDController, throwPower: number)
			dismissOnboarding(false)
			closeAllModals()
			inActivityMode = true
			syncEquipBestQuickVisibility(false)
			rangeHudPill.Visible = false
			topCenterBar.Visible = false
			bahayPerkPill.Visible = false
			plazaBar.Visible = false
			minigameLayer.Visible = false
			trainingLayer.Visible = true
			trainBonusBtn.Visible = false
			refreshTrainingLabels(throwPower)
			popWidget(trainCard, 0.8)
		end,

		updateTrainingUI = function(_self: FiestaHUDController, throwPower: number)
			refreshTrainingLabels(throwPower)
		end,

		exitTrainingUI = function(_self: FiestaHUDController)
			trainingLayer.Visible = false
			trainBonusBtn.Visible = false
			inActivityMode = false
			topCenterBar.Visible = true
			bahayPerkPill.Visible = true
			plazaBar.Visible = true
			syncEquipBestQuickVisibility(false)
		end,

		setTrainingBonusVisible = function(_self: FiestaHUDController, visible: boolean, xScale: number?, yScale: number?)
			if visible then
				trainBonusBtn.Position = UDim2.fromScale(xScale or 0.62, yScale or 0.42)
				trainBonusBtn.Visible = true
				popWidget(trainBonusBtn, 0.65)
			else
				trainBonusBtn.Visible = false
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

		playGachaReveal = function(_self: FiestaHUDController, result: GachaRevealPayload)
			closeAllModals()
			revealSerial += 1
			local mySerial = revealSerial
			revealSkipRequested = false

			revealOverlay.Visible = true
			revealCard.Visible = false
			revealRollLbl.Visible = false
			revealSkipBtn.Visible = false
			revealPot.Visible = true
			revealPot.Position = UDim2.fromScale(0.5, 0.46)
			revealPot.Rotation = 0
			popWidget(revealPot, 0.6)

			task.spawn(function()
				-- Beat 1 (~0.45s): Shaking clay Palayok smash
				local b1 = 0
				while b1 < 0.45 and revealSerial == mySerial do
					b1 += 0.03
					revealPot.Rotation = math.sin(b1 * 55) * 18
					task.wait(0.03)
				end
				if revealSerial ~= mySerial then
					return
				end

				-- Skippable after Beat 1!
				revealSkipBtn.Visible = true
				revealPot.Visible = false
				revealRollLbl.Visible = true
				revealRollLbl.Text = "ROLLING LUCK..."
				revealRollLbl.BackgroundColor3 = C.DarkOutline
				popWidget(revealRollLbl, 0.72)

				-- Beat 2 (~0.85s): Luck / Variant escalation roll (held slightly longer for clear readability)
				local b2 = 0
				while b2 < 0.33 and revealSerial == mySerial and not revealSkipRequested do
					b2 += 0.03
					task.wait(0.03)
				end
				if revealSerial ~= mySerial then
					return
				end
				if not revealSkipRequested then
					local variantDef = GameConfig.getTrophyVariant(result.variantId)
					revealRollLbl.Text = string.format("%s VARIANT! %.1fx", result.variantLabel, result.variantMultiplier)
					revealRollLbl.BackgroundColor3 = if result.variantId == "Normal" then C.CourtBlue else variantDef.color
					popWidget(revealRollLbl, 0.75)

					local b2b = 0
					while b2b < 0.52 and revealSerial == mySerial and not revealSkipRequested do
						b2b += 0.03
						task.wait(0.03)
					end
				end
				if revealSerial ~= mySerial then
					return
				end

				-- Beat 3 (explicit pause until player clicks EQUIP / CARRY or CONTINUE)
				showRevealBeat3(result)
			end)
		end,

		showServerBanner = function(_self: FiestaHUDController, text: string, accentColor: Color3?)
			bannerSerial += 1
			local serial = bannerSerial
			serverBanner.Text = text
			serverBanner.BackgroundColor3 = accentColor or GameConfig.Rarities.Celestial.color
			serverBanner.Visible = true
			popWidget(serverBanner, 0.7)

			task.delay(4.5, function()
				if bannerSerial == serial then
					serverBanner.Visible = false
				end
			end)
		end,

		showUpgradeCelebration = function(_self: FiestaHUDController, stageDef: GameConfig.BahayStageDef)
			triggerUpgradeCelebration(stageDef)
		end,

		showToast = function(_self: FiestaHUDController, message: string, bgColor: Color3?)
			-- Coalesce repeated identical messages cleanly into one pill without stacking
			local isRepeated = (toastLabel.Visible and lastToastMsg == message)
			toastSerial += 1
			local serial = toastSerial
			lastToastMsg = message
			toastLabel.Text = message
			toastLabel.BackgroundColor3 = bgColor or C.SunYellow
			toastLabel.Visible = true
			popWidget(toastLabel, if isRepeated then 0.9 else 0.72)

			task.delay(1.8, function()
				if toastSerial == serial then
					toastLabel.Visible = false
					lastToastMsg = nil
				end
			end)
		end,

		clearToast = function(_self: FiestaHUDController)
			toastSerial += 1
			lastToastMsg = nil
			toastLabel.Visible = false
		end,

		onActionPressed = function(_self: FiestaHUDController, callback: () -> ())
			actionCallback = callback
		end,

		onExitPressed = function(_self: FiestaHUDController, callback: () -> ())
			exitCallback = callback
		end,

		onLeaveTrainingPressed = function(_self: FiestaHUDController, callback: () -> ())
			leaveTrainingCallback = callback
		end,

		onTrainingBonusClicked = function(_self: FiestaHUDController, callback: () -> ())
			trainingBonusCallback = callback
		end,

		onPlazaPressed = function(_self: FiestaHUDController, callback: () -> ())
			plazaCallback = callback
		end,

		onHomePressed = function(_self: FiestaHUDController, callback: () -> ())
			homeCallback = callback
		end,

		onQuickPlayPressed = function(_self: FiestaHUDController, callback: () -> ())
			quickPlayCallback = callback
		end,

		onGameSelected = function(_self: FiestaHUDController, callback: (MinigameId) -> ())
			gameSelectedCallback = callback
		end,

		onShopItemClicked = function(_self: FiestaHUDController, callback: (ShopItemId) -> ())
			shopItemCallback = callback
		end,

		onGachaCrateClicked = function(_self: FiestaHUDController, callback: (GachaCrateId) -> ())
			gachaCrateCallback = callback
		end,

		onTrophyCarryClicked = function(_self: FiestaHUDController, callback: (TrophyId) -> ())
			trophyCarryCallback = callback
		end,

		onTrophyPlaceClicked = function(_self: FiestaHUDController, callback: (TrophyId) -> ())
			trophyPlaceCallback = callback
		end,

		setEquipBestHandler = function(_self: FiestaHUDController, callback: () -> ())
			FiestaHUD.setEquipBestHandler(callback)
		end,

		setEquipBestVisible = function(_self: FiestaHUDController, visible: boolean)
			equipBestDesiredVisible = visible
			syncEquipBestQuickVisibility(true)
		end,

		setMusicToggleHandler = function(_self: FiestaHUDController, callback: (muted: boolean) -> ())
			FiestaHUD.setMusicToggleHandler(callback)
		end,

		setMusicMuted = function(_self: FiestaHUDController, muted: boolean)
			FiestaHUD.setMusicMuted(muted)
		end,

		destroy = function(_self: FiestaHUDController)
			stopIndexSpin()
			if activeMusicVisualUpdater == updateMusicButtonVisual then
				activeMusicVisualUpdater = nil
			end
			screenGui:Destroy()
		end,
	}

	return controller
end

return FiestaHUD
