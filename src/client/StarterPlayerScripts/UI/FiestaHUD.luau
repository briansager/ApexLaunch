--!strict
--[=[
	FiestaHUD.luau
	Clean, exaggerated, bouncy classic Roblox HUD ("Grow a Garden" / "Steal a Brainrot" / Barangay Fiesta style).
	Uses ONLY Enum.Font.FredokaOne (titles/buttons/counters) and Enum.Font.Cartoon / Enum.Font.SourceSansBold (captions).
	Displays Php currency, uncluttered top-right bar (Php pill, GAMES, SHOP!),
	Game Selector modal, Rarity-tiered Sari-Sari Store modal, and TweenService UIScale pops.
]=]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local GameConfig = require(ReplicatedStorage:WaitForChild("Config"):WaitForChild("GameConfig"))

export type MinigameId = GameConfig.MinigameId
export type ShopItemId = GameConfig.ShopItemId

export type ShopState = {
	barya: number,
	owned: { [string]: boolean },
	equipped: { [string]: boolean },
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
	setPlazaPrompt: (self: FiestaHUDController, promptText: string?, quickPlayLabel: string?) -> (),
	enterMinigameUI: (self: FiestaHUDController, def: GameConfig.MinigameDef) -> (),
	updateMinigameMeter: (self: FiestaHUDController, meter: MinigameMeterState) -> (),
	exitMinigameUI: (self: FiestaHUDController) -> (),
	setShopOpen: (self: FiestaHUDController, isOpen: boolean) -> (),
	isShopOpen: (self: FiestaHUDController) -> boolean,
	setGamesOpen: (self: FiestaHUDController, isOpen: boolean) -> (),
	isGamesOpen: (self: FiestaHUDController) -> boolean,
	showToast: (self: FiestaHUDController, message: string, bgColor: Color3?) -> (),
	onActionPressed: (self: FiestaHUDController, callback: () -> ()) -> (),
	onExitPressed: (self: FiestaHUDController, callback: () -> ()) -> (),
	onQuickPlayPressed: (self: FiestaHUDController, callback: () -> ()) -> (),
	onGameSelected: (self: FiestaHUDController, callback: (MinigameId) -> ()) -> (),
	onShopItemClicked: (self: FiestaHUDController, callback: (ShopItemId) -> ()) -> (),
	destroy: (self: FiestaHUDController) -> (),
}

local FiestaHUD = {}

local C = GameConfig.Colors

local TWEEN_POP = TweenInfo.new(0.24, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
local TWEEN_PRESS = TweenInfo.new(0.08, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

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
	uiScale.Scale = startScale or 0.72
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

function FiestaHUD.new(parent: Instance): FiestaHUDController
	local screenGui = Instance.new("ScreenGui")
	screenGui.Name = "BarangayFiestaHUD"
	screenGui.ResetOnSpawn = false
	screenGui.IgnoreGuiInset = false -- Cleanly below Roblox top-left menu icons
	screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	screenGui.Parent = parent

	-- =========================================================================
	-- 1. UNCLUTTERED TOP-RIGHT BAR: Php PILL, GAMES BUTTON, SHOP! BUTTON
	-- =========================================================================
	local topRight = Instance.new("Frame")
	topRight.Name = "TopRightBar"
	topRight.AnchorPoint = Vector2.new(1, 0)
	topRight.Position = UDim2.new(1, -14, 0, 10)
	topRight.Size = UDim2.fromOffset(0, 48)
	topRight.AutomaticSize = Enum.AutomaticSize.X
	topRight.BackgroundTransparency = 1
	topRight.Parent = screenGui

	local trLayout = Instance.new("UIListLayout")
	trLayout.FillDirection = Enum.FillDirection.Horizontal
	trLayout.HorizontalAlignment = Enum.HorizontalAlignment.Right
	trLayout.VerticalAlignment = Enum.VerticalAlignment.Center
	trLayout.Padding = UDim.new(0, 10)
	trLayout.SortOrder = Enum.SortOrder.LayoutOrder
	trLayout.Parent = topRight

	-- Chunky Php Currency Pill (AutomaticSize so wide balances never clip or overlap)
	local phpPill = Instance.new("Frame")
	phpPill.Name = "PhpCounterPill"
	phpPill.Size = UDim2.fromOffset(0, 44)
	phpPill.AutomaticSize = Enum.AutomaticSize.X
	phpPill.BackgroundColor3 = C.SunYellow
	phpPill.BorderSizePixel = 0
	phpPill.LayoutOrder = 1
	phpPill.Parent = topRight
	addCorner(phpPill, 14)
	addStroke(phpPill, 3)

	local phpPadding = Instance.new("UIPadding")
	phpPadding.PaddingLeft = UDim.new(0, 7)
	phpPadding.PaddingRight = UDim.new(0, 12)
	phpPadding.Parent = phpPill

	local phpLayout = Instance.new("UIListLayout")
	phpLayout.FillDirection = Enum.FillDirection.Horizontal
	phpLayout.HorizontalAlignment = Enum.HorizontalAlignment.Left
	phpLayout.VerticalAlignment = Enum.VerticalAlignment.Center
	phpLayout.Padding = UDim.new(0, 7)
	phpLayout.SortOrder = Enum.SortOrder.LayoutOrder
	phpLayout.Parent = phpPill

	local phpBadge = Instance.new("TextLabel")
	phpBadge.Size = UDim2.fromOffset(44, 30)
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
	baryaValueLabel.TextSize = 22
	baryaValueLabel.TextXAlignment = Enum.TextXAlignment.Left
	baryaValueLabel.LayoutOrder = 2
	styleBoldText(baryaValueLabel, Enum.Font.FredokaOne)
	baryaValueLabel.Parent = phpPill

	-- GAMES Selector Button
	local gamesBtn = Instance.new("TextButton")
	gamesBtn.Name = "GamesSelectorButton"
	gamesBtn.Size = UDim2.fromOffset(114, 44)
	gamesBtn.BackgroundColor3 = C.SkyBlue
	gamesBtn.BorderSizePixel = 0
	gamesBtn.AutoButtonColor = true
	gamesBtn.Text = "GAMES"
	gamesBtn.TextSize = 20
	gamesBtn.LayoutOrder = 2
	styleBoldText(gamesBtn, Enum.Font.FredokaOne)
	gamesBtn.Parent = topRight
	addCorner(gamesBtn, 14)
	addStroke(gamesBtn, 3)
	attachButtonBounce(gamesBtn)

	-- Sari-Sari SHOP! Button
	local shopBtn = Instance.new("TextButton")
	shopBtn.Name = "ShopToggleButton"
	shopBtn.Size = UDim2.fromOffset(108, 44)
	shopBtn.BackgroundColor3 = C.LeafGreen
	shopBtn.BorderSizePixel = 0
	shopBtn.AutoButtonColor = true
	shopBtn.Text = "SHOP!"
	shopBtn.TextSize = 20
	shopBtn.LayoutOrder = 3
	styleBoldText(shopBtn, Enum.Font.FredokaOne)
	shopBtn.Parent = topRight
	addCorner(shopBtn, 14)
	addStroke(shopBtn, 3)
	attachButtonBounce(shopBtn)

	-- =========================================================================
	-- 2. FLOATING PAD PROMPT (CLEAN IDLE: ONLY SHOWN WHEN NEAR AN ENTRY PAD)
	-- =========================================================================
	local plazaBar = Instance.new("Frame")
	plazaBar.Name = "PlazaPromptBar"
	plazaBar.AnchorPoint = Vector2.new(0.5, 1)
	plazaBar.Position = UDim2.new(0.5, 0, 1, -18)
	plazaBar.Size = UDim2.fromOffset(300, 56)
	plazaBar.BackgroundTransparency = 1
	plazaBar.Parent = screenGui

	local quickPlayBtn = Instance.new("TextButton")
	quickPlayBtn.Name = "QuickPlayPadButton"
	quickPlayBtn.AnchorPoint = Vector2.new(0.5, 1)
	quickPlayBtn.Position = UDim2.new(0.5, 0, 1, 0)
	quickPlayBtn.Size = UDim2.fromOffset(276, 52)
	quickPlayBtn.BackgroundColor3 = C.LeafGreen
	quickPlayBtn.BorderSizePixel = 0
	quickPlayBtn.AutoButtonColor = true
	quickPlayBtn.Text = "PLAY! [E]"
	quickPlayBtn.TextSize = 22
	quickPlayBtn.Visible = false
	styleBoldText(quickPlayBtn, Enum.Font.FredokaOne)
	quickPlayBtn.Parent = plazaBar
	addCorner(quickPlayBtn, 16)
	addStroke(quickPlayBtn, 3)
	attachButtonBounce(quickPlayBtn)

	-- Compact, dismissible & auto-fading bottom-center onboarding pill on spawn
	local onboardingPill = Instance.new("TextButton")
	onboardingPill.Name = "OnboardingHintPill"
	onboardingPill.AnchorPoint = Vector2.new(0.5, 1)
	onboardingPill.Position = UDim2.new(0.5, 0, 1, -2)
	onboardingPill.Size = UDim2.fromOffset(396, 34)
	onboardingPill.BackgroundColor3 = C.Cream
	onboardingPill.BorderSizePixel = 0
	onboardingPill.AutoButtonColor = true
	onboardingPill.Font = Enum.Font.SourceSansBold
	onboardingPill.Text = "Step on a glowing pad or click GAMES to play! [E]"
	onboardingPill.TextColor3 = C.DarkOutline
	onboardingPill.TextSize = 15
	onboardingPill.Visible = true
	onboardingPill.Parent = plazaBar
	addCorner(onboardingPill, 12)
	addStroke(onboardingPill, 2.5)
	popWidget(onboardingPill, 0.82)

	-- =========================================================================
	-- 3. ACTIVE MINIGAME OVERLAY (COMPACT HEADER & TIDY 16:9 BOTTOM CONTROLS)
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
	mgSubtitle.Text = "Tap Space to climb!"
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

	-- Crisp, tiny Shift Lock Hint Badge (Bottom-Left, Tumbang Preso & Hampas Palayok only)
	local shiftLockHint = Instance.new("TextLabel")
	shiftLockHint.Name = "ShiftLockHintBadge"
	shiftLockHint.AnchorPoint = Vector2.new(0, 1)
	shiftLockHint.Position = UDim2.new(0, 14, 1, -14)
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
	-- 4. BOUNCY EXAGGERATED TOAST POPUP ("+55 Php!", "MYTHIC BONUS! +140 Php!")
	-- =========================================================================
	local toastLabel = Instance.new("TextLabel")
	toastLabel.Name = "RewardToast"
	toastLabel.AnchorPoint = Vector2.new(0.5, 0)
	toastLabel.Position = UDim2.new(0.5, 0, 0, 64)
	toastLabel.Size = UDim2.fromOffset(350, 44)
	toastLabel.BackgroundColor3 = C.SunYellow
	toastLabel.BorderSizePixel = 0
	toastLabel.Text = "+55 Php!"
	toastLabel.TextSize = 22
	toastLabel.Visible = false
	toastLabel.ZIndex = 60
	styleBoldText(toastLabel, Enum.Font.FredokaOne)
	toastLabel.Parent = screenGui
	addCorner(toastLabel, 14)
	addStroke(toastLabel, 3)

	-- =========================================================================
	-- 5. BRIGHT EXAGGERATED GAME SELECTOR MODAL
	-- =========================================================================
	local gamesModal = Instance.new("Frame")
	gamesModal.Name = "GameSelectorModal"
	gamesModal.AnchorPoint = Vector2.new(0.5, 0.5)
	gamesModal.Position = UDim2.fromScale(0.5, 0.5)
	gamesModal.Size = UDim2.fromOffset(500, 444)
	gamesModal.BackgroundColor3 = C.Cream
	gamesModal.BorderSizePixel = 0
	gamesModal.Visible = false
	gamesModal.ZIndex = 50
	gamesModal.Parent = screenGui
	addCorner(gamesModal, 22)
	addStroke(gamesModal, 3.5)

	local gamesBanner = Instance.new("Frame")
	gamesBanner.Size = UDim2.new(1, 0, 0, 62)
	gamesBanner.BackgroundColor3 = C.SkyBlue
	gamesBanner.BorderSizePixel = 0
	gamesBanner.Parent = gamesModal
	addCorner(gamesBanner, 18)
	addStroke(gamesBanner, 3.2)

	local gamesTitle = Instance.new("TextLabel")
	gamesTitle.BackgroundTransparency = 1
	gamesTitle.Position = UDim2.fromOffset(18, 0)
	gamesTitle.Size = UDim2.new(1, -80, 1, 0)
	gamesTitle.Text = "FIESTA GAMES!"
	gamesTitle.TextSize = 30
	gamesTitle.TextXAlignment = Enum.TextXAlignment.Left
	styleBoldText(gamesTitle, Enum.Font.FredokaOne)
	gamesTitle.Parent = gamesBanner

	local closeGamesBtn = Instance.new("TextButton")
	closeGamesBtn.AnchorPoint = Vector2.new(1, 0.5)
	closeGamesBtn.Position = UDim2.new(1, -12, 0.5, 0)
	closeGamesBtn.Size = UDim2.fromOffset(42, 42)
	closeGamesBtn.BackgroundColor3 = C.FiestaRed
	closeGamesBtn.BorderSizePixel = 0
	closeGamesBtn.Text = "X"
	closeGamesBtn.TextSize = 23
	styleBoldText(closeGamesBtn, Enum.Font.FredokaOne)
	closeGamesBtn.Parent = gamesBanner
	addCorner(closeGamesBtn, 12)
	addStroke(closeGamesBtn, 2.8)
	attachButtonBounce(closeGamesBtn)

	local gamesList = Instance.new("Frame")
	gamesList.BackgroundTransparency = 1
	gamesList.Position = UDim2.fromOffset(16, 74)
	gamesList.Size = UDim2.new(1, -32, 1, -88)
	gamesList.Parent = gamesModal

	local gamesLayout = Instance.new("UIListLayout")
	gamesLayout.Padding = UDim.new(0, 10)
	gamesLayout.SortOrder = Enum.SortOrder.LayoutOrder
	gamesLayout.Parent = gamesList

	local gameSelectedCallback: ((MinigameId) -> ())? = nil

	for i, id in ipairs(GameConfig.MinigameOrder) do
		local def = GameConfig.Minigames[id]

		local card = Instance.new("Frame")
		card.Size = UDim2.new(1, 0, 0, 82)
		card.BackgroundColor3 = C.White
		card.BorderSizePixel = 0
		card.LayoutOrder = i
		card.Parent = gamesList
		addCorner(card, 14)
		addStroke(card, 2.8)

		local tagBadge = Instance.new("TextLabel")
		tagBadge.AnchorPoint = Vector2.new(0, 0.5)
		tagBadge.Position = UDim2.new(0, 10, 0.5, 0)
		tagBadge.Size = UDim2.fromOffset(78, 56)
		tagBadge.BackgroundColor3 = def.accentColor
		tagBadge.BorderSizePixel = 0
		tagBadge.Text = def.tag
		tagBadge.TextSize = 18
		styleBoldText(tagBadge, Enum.Font.FredokaOne)
		tagBadge.Parent = card
		addCorner(tagBadge, 12)
		addStroke(tagBadge, 2.5)

		local nameLbl = Instance.new("TextLabel")
		nameLbl.BackgroundTransparency = 1
		nameLbl.Position = UDim2.fromOffset(98, 8)
		nameLbl.Size = UDim2.new(1, -220, 0, 28)
		nameLbl.Font = Enum.Font.FredokaOne
		nameLbl.Text = def.title
		nameLbl.TextColor3 = C.DarkOutline
		nameLbl.TextSize = 21
		nameLbl.TextXAlignment = Enum.TextXAlignment.Left
		nameLbl.Parent = card

		local rewardLbl = Instance.new("TextLabel")
		rewardLbl.BackgroundTransparency = 1
		rewardLbl.Position = UDim2.fromOffset(98, 36)
		rewardLbl.Size = UDim2.new(1, -220, 0, 20)
		rewardLbl.Font = Enum.Font.SourceSansBold
		rewardLbl.Text = "REWARD: " .. def.rewardRangeText
		rewardLbl.TextColor3 = C.FiestaRed
		rewardLbl.TextSize = 16
		rewardLbl.TextXAlignment = Enum.TextXAlignment.Left
		rewardLbl.Parent = card

		local subLbl = Instance.new("TextLabel")
		subLbl.BackgroundTransparency = 1
		subLbl.Position = UDim2.fromOffset(98, 56)
		subLbl.Size = UDim2.new(1, -220, 0, 20)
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
		playBtn.Position = UDim2.new(1, -12, 0.5, 0)
		playBtn.Size = UDim2.fromOffset(102, 52)
		playBtn.BackgroundColor3 = C.LeafGreen
		playBtn.BorderSizePixel = 0
		playBtn.AutoButtonColor = true
		playBtn.Text = "PLAY"
		playBtn.TextSize = 23
		styleBoldText(playBtn, Enum.Font.FredokaOne)
		playBtn.Parent = card
		addCorner(playBtn, 14)
		addStroke(playBtn, 3)
		attachButtonBounce(playBtn)

		playBtn.MouseButton1Click:Connect(function()
			gamesModal.Visible = false
			if gameSelectedCallback then
				gameSelectedCallback(id)
			end
		end)
	end

	-- =========================================================================
	-- 6. RARITY-TIERED SARI-SARI STORE MODAL (SCROLLABLE)
	-- =========================================================================
	local shopModal = Instance.new("Frame")
	shopModal.Name = "SariSariShopModal"
	shopModal.AnchorPoint = Vector2.new(0.5, 0.5)
	shopModal.Position = UDim2.fromScale(0.5, 0.5)
	shopModal.Size = UDim2.fromOffset(486, 446)
	shopModal.BackgroundColor3 = C.Cream
	shopModal.BorderSizePixel = 0
	shopModal.Visible = false
	shopModal.ZIndex = 50
	shopModal.Parent = screenGui
	addCorner(shopModal, 22)
	addStroke(shopModal, 3.5)

	local shopBanner = Instance.new("Frame")
	shopBanner.Size = UDim2.new(1, 0, 0, 62)
	shopBanner.BackgroundColor3 = C.FiestaRed
	shopBanner.BorderSizePixel = 0
	shopBanner.Parent = shopModal
	addCorner(shopBanner, 18)
	addStroke(shopBanner, 3.2)

	local shopTitle = Instance.new("TextLabel")
	shopTitle.BackgroundTransparency = 1
	shopTitle.Position = UDim2.fromOffset(18, 0)
	shopTitle.Size = UDim2.new(1, -80, 1, 0)
	shopTitle.Text = "SARI-SARI STORE"
	shopTitle.TextSize = 29
	shopTitle.TextXAlignment = Enum.TextXAlignment.Left
	styleBoldText(shopTitle, Enum.Font.FredokaOne)
	shopTitle.Parent = shopBanner

	local closeShopBtn = Instance.new("TextButton")
	closeShopBtn.AnchorPoint = Vector2.new(1, 0.5)
	closeShopBtn.Position = UDim2.new(1, -12, 0.5, 0)
	closeShopBtn.Size = UDim2.fromOffset(42, 42)
	closeShopBtn.BackgroundColor3 = C.SunYellow
	closeShopBtn.BorderSizePixel = 0
	closeShopBtn.Text = "X"
	closeShopBtn.TextSize = 23
	styleBoldText(closeShopBtn, Enum.Font.FredokaOne)
	closeShopBtn.Parent = shopBanner
	addCorner(closeShopBtn, 12)
	addStroke(closeShopBtn, 2.8)
	attachButtonBounce(closeShopBtn)

	local shopList = Instance.new("ScrollingFrame")
	shopList.BackgroundTransparency = 1
	shopList.Position = UDim2.fromOffset(14, 74)
	shopList.Size = UDim2.new(1, -28, 1, -88)
	shopList.CanvasSize = UDim2.new(0, 0, 0, #GameConfig.ShopItems * 92)
	shopList.ScrollBarThickness = 6
	shopList.BorderSizePixel = 0
	shopList.Parent = shopModal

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
		addStroke(card, 2.8)

		local swatch = Instance.new("Frame")
		swatch.AnchorPoint = Vector2.new(0, 0.5)
		swatch.Position = UDim2.new(0, 10, 0.5, 0)
		swatch.Size = UDim2.fromOffset(14, 58)
		swatch.BackgroundColor3 = rarityColor
		swatch.BorderSizePixel = 0
		swatch.Parent = card
		addCorner(swatch, 6)
		addStroke(swatch, 2.2)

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
		nameLbl.TextSize = 19
		nameLbl.TextXAlignment = Enum.TextXAlignment.Left
		nameLbl.Parent = card

		local descLbl = Instance.new("TextLabel")
		descLbl.BackgroundTransparency = 1
		descLbl.Position = UDim2.fromOffset(32, 53)
		descLbl.Size = UDim2.new(1, -162, 0, 24)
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
		buyBtn.Size = UDim2.fromOffset(118, 48)
		buyBtn.BackgroundColor3 = C.LeafGreen
		buyBtn.BorderSizePixel = 0
		buyBtn.AutoButtonColor = true
		buyBtn.Text = "Php " .. tostring(item.price)
		buyBtn.TextSize = 19
		styleBoldText(buyBtn, Enum.Font.FredokaOne)
		buyBtn.Parent = card
		addCorner(buyBtn, 14)
		addStroke(buyBtn, 2.8)
		attachButtonBounce(buyBtn)

		buyBtn.MouseButton1Click:Connect(function()
			if shopItemCallback then
				shopItemCallback(item.id)
			end
		end)

		shopRows[item.id] = { button = buyBtn }
	end

	-- =========================================================================
	-- CALLBACKS & CONTROLLER
	-- =========================================================================
	local actionCallback: (() -> ())? = nil
	local exitCallback: (() -> ())? = nil
	local quickPlayCallback: (() -> ())? = nil
	local toastSerial = 0
	local lastQuickPlayLabel: string? = nil
	local onboardingDismissed = false

	local CONTROL_REMINDERS: { [MinigameId]: string } = {
		PaloSebo = "Tap SPACE or CLIMB to beat the grease!",
		TumbangPreso = "Press SPACE to lock aim & throw! (SHIFT = Lock Aim)",
		LuksongTinik = "Press SPACE or JUMP right before the bar!",
		HampasPalayok = "Press SPACE or SWING when the pot hits the star!",
	}

	local function dismissOnboarding(fade: boolean)
		if onboardingDismissed then
			return
		end
		onboardingDismissed = true
		if fade and onboardingPill.Visible then
			local fadeInfo = TweenInfo.new(0.6, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
			TweenService:Create(onboardingPill, fadeInfo, { BackgroundTransparency = 1, TextTransparency = 1 }):Play()
			local pillStroke = onboardingPill:FindFirstChildOfClass("UIStroke")
			if pillStroke then
				TweenService:Create(pillStroke, fadeInfo, { Transparency = 1 }):Play()
			end
			task.delay(0.62, function()
				onboardingPill.Visible = false
			end)
		else
			onboardingPill.Visible = false
		end
	end

	onboardingPill.MouseButton1Click:Connect(function()
		dismissOnboarding(false)
	end)

	task.delay(9.0, function()
		dismissOnboarding(true)
	end)

	local function openShop(isOpen: boolean)
		if isOpen then
			dismissOnboarding(false)
			gamesModal.Visible = false
			shopModal.Visible = true
			popWidget(shopModal, 0.78)
		else
			shopModal.Visible = false
		end
	end

	local function openGames(isOpen: boolean)
		if isOpen then
			dismissOnboarding(false)
			shopModal.Visible = false
			gamesModal.Visible = true
			popWidget(gamesModal, 0.78)
		else
			gamesModal.Visible = false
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

	quickPlayBtn.MouseButton1Click:Connect(function()
		if quickPlayCallback then
			quickPlayCallback()
		end
	end)

	local controller: FiestaHUDController = {
		screenGui = screenGui,

		updateShopState = function(_self: FiestaHUDController, state: ShopState)
			baryaValueLabel.Text = formatNumber(state.barya)

			for _, item in ipairs(GameConfig.ShopItems) do
				local row = shopRows[item.id]
				if row then
					if state.owned[item.id] then
						if state.equipped[item.id] then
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

		enterMinigameUI = function(_self: FiestaHUDController, def: GameConfig.MinigameDef)
			dismissOnboarding(false)
			shopModal.Visible = false
			gamesModal.Visible = false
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
			plazaBar.Visible = true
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

		showToast = function(_self: FiestaHUDController, message: string, bgColor: Color3?)
			toastSerial += 1
			local serial = toastSerial
			toastLabel.Text = message
			toastLabel.BackgroundColor3 = bgColor or C.SunYellow
			toastLabel.Visible = true
			popWidget(toastLabel, 0.62)

			task.delay(2.2, function()
				if toastSerial == serial then
					toastLabel.Visible = false
				end
			end)
		end,

		onActionPressed = function(_self: FiestaHUDController, callback: () -> ())
			actionCallback = callback
		end,

		onExitPressed = function(_self: FiestaHUDController, callback: () -> ())
			exitCallback = callback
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

		destroy = function(_self: FiestaHUDController)
			screenGui:Destroy()
		end,
	}

	return controller
end

return FiestaHUD
