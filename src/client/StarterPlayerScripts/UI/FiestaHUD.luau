--!strict
--[=[
	FiestaHUD.luau
	Classic, chunky, kid-friendly Roblox HUD ("Grow a Garden" / Barangay Fiesta style).
	Uses ONLY Enum.Font.FredokaOne (titles/buttons/counters) and Enum.Font.Cartoon / Enum.Font.SourceSansBold (captions).
	Zero overlap with Roblox top-left CoreGui icons (IgnoreGuiInset = false).
]=]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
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
	value01: number, -- [0..1] progress or needle position
	showNeedle: boolean?, -- true for timing/aim gauge, false for fill bar
	sweetSpotStart: number?, -- optional [0..1] highlight zone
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
	showToast: (self: FiestaHUDController, message: string, bgColor: Color3?) -> (),
	onActionPressed: (self: FiestaHUDController, callback: () -> ()) -> (),
	onExitPressed: (self: FiestaHUDController, callback: () -> ()) -> (),
	onQuickPlayPressed: (self: FiestaHUDController, callback: () -> ()) -> (),
	onShopItemClicked: (self: FiestaHUDController, callback: (ShopItemId) -> ()) -> (),
	destroy: (self: FiestaHUDController) -> (),
}

local FiestaHUD = {}

local C = GameConfig.Colors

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

local function styleBoldText(label: TextLabel | TextButton, font: Enum.Font)
	label.Font = font
	label.TextColor3 = C.White
	label.TextStrokeColor3 = C.DarkOutline
	label.TextStrokeTransparency = 0.08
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
	-- 1. TOP-RIGHT: CHUNKY BARYA COUNTER PILL & SARI-SARI SHOP BUTTON
	-- =========================================================================
	local topRight = Instance.new("Frame")
	topRight.Name = "TopRightBar"
	topRight.AnchorPoint = Vector2.new(1, 0)
	topRight.Position = UDim2.new(1, -16, 0, 12)
	topRight.Size = UDim2.fromOffset(320, 52)
	topRight.BackgroundTransparency = 1
	topRight.Parent = screenGui

	local trLayout = Instance.new("UIListLayout")
	trLayout.FillDirection = Enum.FillDirection.Horizontal
	trLayout.HorizontalAlignment = Enum.HorizontalAlignment.Right
	trLayout.VerticalAlignment = Enum.VerticalAlignment.Center
	trLayout.Padding = UDim.new(0, 10)
	trLayout.SortOrder = Enum.SortOrder.LayoutOrder
	trLayout.Parent = topRight

	-- Barya Pill
	local baryaPill = Instance.new("Frame")
	baryaPill.Size = UDim2.fromOffset(162, 48)
	baryaPill.BackgroundColor3 = C.SunYellow
	baryaPill.BorderSizePixel = 0
	baryaPill.LayoutOrder = 1
	baryaPill.Parent = topRight
	addCorner(baryaPill, 14)
	addStroke(baryaPill, 3)

	local coinBadge = Instance.new("TextLabel")
	coinBadge.AnchorPoint = Vector2.new(0, 0.5)
	coinBadge.Position = UDim2.new(0, 8, 0.5, 0)
	coinBadge.Size = UDim2.fromOffset(34, 34)
	coinBadge.BackgroundColor3 = C.FiestaRed
	coinBadge.BorderSizePixel = 0
	coinBadge.Text = "₱"
	coinBadge.TextSize = 22
	styleBoldText(coinBadge, Enum.Font.FredokaOne)
	coinBadge.Parent = baryaPill
	addCorner(coinBadge, 17)
	addStroke(coinBadge, 2)

	local baryaValueLabel = Instance.new("TextLabel")
	baryaValueLabel.BackgroundTransparency = 1
	baryaValueLabel.Position = UDim2.fromOffset(48, 0)
	baryaValueLabel.Size = UDim2.new(1, -56, 1, 0)
	baryaValueLabel.Text = "50"
	baryaValueLabel.TextSize = 24
	baryaValueLabel.TextXAlignment = Enum.TextXAlignment.Left
	styleBoldText(baryaValueLabel, Enum.Font.FredokaOne)
	baryaValueLabel.Parent = baryaPill

	-- Sari-Sari Shop Button
	local shopBtn = Instance.new("TextButton")
	shopBtn.Name = "ShopToggleButton"
	shopBtn.Size = UDim2.fromOffset(136, 48)
	shopBtn.BackgroundColor3 = C.LeafGreen
	shopBtn.BorderSizePixel = 0
	shopBtn.AutoButtonColor = true
	shopBtn.Text = "SHOP!"
	shopBtn.TextSize = 22
	shopBtn.LayoutOrder = 2
	styleBoldText(shopBtn, Enum.Font.FredokaOne)
	shopBtn.Parent = topRight
	addCorner(shopBtn, 14)
	addStroke(shopBtn, 3)

	-- =========================================================================
	-- 2. PLAZA BOTTOM PROMPT (SHOWN WHEN WALKING AROUND THE PLAZA)
	-- =========================================================================
	local plazaBar = Instance.new("Frame")
	plazaBar.Name = "PlazaPromptBar"
	plazaBar.AnchorPoint = Vector2.new(0.5, 1)
	plazaBar.Position = UDim2.new(0.5, 0, 1, -18)
	plazaBar.Size = UDim2.fromOffset(410, 62)
	plazaBar.BackgroundTransparency = 1
	plazaBar.Parent = screenGui

	local plazaCaption = Instance.new("TextLabel")
	plazaCaption.AnchorPoint = Vector2.new(0.5, 1)
	plazaCaption.Position = UDim2.new(0.5, 0, 1, 0)
	plazaCaption.Size = UDim2.fromOffset(390, 38)
	plazaCaption.BackgroundColor3 = C.Cream
	plazaCaption.BorderSizePixel = 0
	plazaCaption.Font = Enum.Font.Cartoon
	plazaCaption.Text = "Walk onto a glowing Fiesta Pad to play!"
	plazaCaption.TextColor3 = C.DarkOutline
	plazaCaption.TextSize = 18
	plazaCaption.Parent = plazaBar
	addCorner(plazaCaption, 12)
	addStroke(plazaCaption, 3)

	local quickPlayBtn = Instance.new("TextButton")
	quickPlayBtn.AnchorPoint = Vector2.new(0.5, 1)
	quickPlayBtn.Position = UDim2.new(0.5, 0, 1, 0)
	quickPlayBtn.Size = UDim2.fromOffset(280, 56)
	quickPlayBtn.BackgroundColor3 = C.LeafGreen
	quickPlayBtn.BorderSizePixel = 0
	quickPlayBtn.Text = "PLAY!"
	quickPlayBtn.TextSize = 26
	quickPlayBtn.Visible = false
	styleBoldText(quickPlayBtn, Enum.Font.FredokaOne)
	quickPlayBtn.Parent = plazaBar
	addCorner(quickPlayBtn, 16)
	addStroke(quickPlayBtn, 3)

	-- =========================================================================
	-- 3. ACTIVE MINIGAME OVERLAY
	-- =========================================================================
	local minigameLayer = Instance.new("Frame")
	minigameLayer.Name = "ActiveMinigameOverlay"
	minigameLayer.Size = UDim2.fromScale(1, 1)
	minigameLayer.BackgroundTransparency = 1
	minigameLayer.Visible = false
	minigameLayer.Parent = screenGui

	-- Top-Center Title & Subtitle Card
	local mgHeader = Instance.new("Frame")
	mgHeader.AnchorPoint = Vector2.new(0.5, 0)
	mgHeader.Position = UDim2.new(0.5, 0, 0, 12)
	mgHeader.Size = UDim2.fromOffset(360, 74)
	mgHeader.BackgroundColor3 = C.FiestaRed
	mgHeader.BorderSizePixel = 0
	mgHeader.Parent = minigameLayer
	addCorner(mgHeader, 16)
	addStroke(mgHeader, 3)

	local mgTitle = Instance.new("TextLabel")
	mgTitle.BackgroundTransparency = 1
	mgTitle.Position = UDim2.fromOffset(10, 4)
	mgTitle.Size = UDim2.new(1, -20, 0, 38)
	mgTitle.Text = "PALO SEBO"
	mgTitle.TextSize = 30
	styleBoldText(mgTitle, Enum.Font.FredokaOne)
	mgTitle.Parent = mgHeader

	local mgSubtitle = Instance.new("TextLabel")
	mgSubtitle.BackgroundTransparency = 1
	mgSubtitle.Position = UDim2.fromOffset(10, 42)
	mgSubtitle.Size = UDim2.new(1, -20, 0, 26)
	mgSubtitle.Font = Enum.Font.Cartoon
	mgSubtitle.Text = "Tap Space to climb!"
	mgSubtitle.TextColor3 = C.Cream
	mgSubtitle.TextStrokeColor3 = C.DarkOutline
	mgSubtitle.TextStrokeTransparency = 0.25
	mgSubtitle.TextSize = 16
	mgSubtitle.Parent = mgHeader

	-- Bottom-Center Meter & Chunky Action Button
	local mgBottom = Instance.new("Frame")
	mgBottom.AnchorPoint = Vector2.new(0.5, 1)
	mgBottom.Position = UDim2.new(0.5, 0, 1, -18)
	mgBottom.Size = UDim2.fromOffset(380, 142)
	mgBottom.BackgroundTransparency = 1
	mgBottom.Parent = minigameLayer

	local meterCard = Instance.new("Frame")
	meterCard.Size = UDim2.new(1, 0, 0, 68)
	meterCard.BackgroundColor3 = C.Cream
	meterCard.BorderSizePixel = 0
	meterCard.Parent = mgBottom
	addCorner(meterCard, 14)
	addStroke(meterCard, 3)

	local meterLabel = Instance.new("TextLabel")
	meterLabel.BackgroundTransparency = 1
	meterLabel.Position = UDim2.fromOffset(14, 6)
	meterLabel.Size = UDim2.new(0.55, -14, 0, 22)
	meterLabel.Font = Enum.Font.FredokaOne
	meterLabel.Text = "HEIGHT"
	meterLabel.TextColor3 = C.DarkOutline
	meterLabel.TextSize = 17
	meterLabel.TextXAlignment = Enum.TextXAlignment.Left
	meterLabel.Parent = meterCard

	local meterScoreLabel = Instance.new("TextLabel")
	meterScoreLabel.BackgroundTransparency = 1
	meterScoreLabel.Position = UDim2.new(0.55, 0, 0, 6)
	meterScoreLabel.Size = UDim2.new(0.45, -14, 0, 22)
	meterScoreLabel.Font = Enum.Font.SourceSansBold
	meterScoreLabel.Text = "Streak: 0"
	meterScoreLabel.TextColor3 = C.FiestaRed
	meterScoreLabel.TextSize = 18
	meterScoreLabel.TextXAlignment = Enum.TextXAlignment.Right
	meterScoreLabel.Parent = meterCard

	local meterTrack = Instance.new("Frame")
	meterTrack.Position = UDim2.fromOffset(14, 34)
	meterTrack.Size = UDim2.new(1, -28, 0, 22)
	meterTrack.BackgroundColor3 = C.DarkOutline
	meterTrack.BorderSizePixel = 0
	meterTrack.Parent = meterCard
	addCorner(meterTrack, 10)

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
	addCorner(meterFill, 10)

	local meterNeedle = Instance.new("Frame")
	meterNeedle.AnchorPoint = Vector2.new(0.5, 0.5)
	meterNeedle.Position = UDim2.fromScale(0.5, 0.5)
	meterNeedle.Size = UDim2.fromOffset(10, 30)
	meterNeedle.BackgroundColor3 = C.White
	meterNeedle.BorderSizePixel = 0
	meterNeedle.Visible = false
	meterNeedle.Parent = meterTrack
	addCorner(meterNeedle, 4)
	addStroke(meterNeedle, 2)

	-- Big Chunky Action Button
	local actionBtn = Instance.new("TextButton")
	actionBtn.Name = "MinigameActionButton"
	actionBtn.AnchorPoint = Vector2.new(0.5, 1)
	actionBtn.Position = UDim2.new(0.5, 0, 1, 0)
	actionBtn.Size = UDim2.fromOffset(290, 62)
	actionBtn.BackgroundColor3 = C.LeafGreen
	actionBtn.BorderSizePixel = 0
	actionBtn.AutoButtonColor = true
	actionBtn.Text = "CLIMB! [SPACE]"
	actionBtn.TextSize = 26
	styleBoldText(actionBtn, Enum.Font.FredokaOne)
	actionBtn.Parent = mgBottom
	addCorner(actionBtn, 16)
	addStroke(actionBtn, 3)

	-- Bright Red EXIT Button (Bottom-Right)
	local exitBtn = Instance.new("TextButton")
	exitBtn.Name = "ExitMinigameButton"
	exitBtn.AnchorPoint = Vector2.new(1, 1)
	exitBtn.Position = UDim2.new(1, -18, 1, -22)
	exitBtn.Size = UDim2.fromOffset(124, 52)
	exitBtn.BackgroundColor3 = C.FiestaRed
	exitBtn.BorderSizePixel = 0
	exitBtn.AutoButtonColor = true
	exitBtn.Text = "EXIT"
	exitBtn.TextSize = 24
	styleBoldText(exitBtn, Enum.Font.FredokaOne)
	exitBtn.Parent = minigameLayer
	addCorner(exitBtn, 14)
	addStroke(exitBtn, 3)

	-- Crisp, tiny Shift Lock Hint Badge (Bottom-Left, Tumbang Preso & Hampas Palayok only)
	local shiftLockHint = Instance.new("TextLabel")
	shiftLockHint.Name = "ShiftLockHintBadge"
	shiftLockHint.AnchorPoint = Vector2.new(0, 1)
	shiftLockHint.Position = UDim2.new(0, 18, 1, -22)
	shiftLockHint.Size = UDim2.fromOffset(146, 30)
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
	addCorner(shiftLockHint, 10)
	addStroke(shiftLockHint, 2, C.SunYellow)

	-- =========================================================================
	-- 4. BOUNCY TOAST POPUP ("+45 BARYA!")
	-- =========================================================================
	local toastLabel = Instance.new("TextLabel")
	toastLabel.Name = "RewardToast"
	toastLabel.AnchorPoint = Vector2.new(0.5, 0)
	toastLabel.Position = UDim2.new(0.5, 0, 0, 98)
	toastLabel.Size = UDim2.fromOffset(320, 48)
	toastLabel.BackgroundColor3 = C.SunYellow
	toastLabel.BorderSizePixel = 0
	toastLabel.Text = "+45 BARYA!"
	toastLabel.TextSize = 26
	toastLabel.Visible = false
	toastLabel.ZIndex = 40
	styleBoldText(toastLabel, Enum.Font.FredokaOne)
	toastLabel.Parent = screenGui
	addCorner(toastLabel, 14)
	addStroke(toastLabel, 3)

	-- =========================================================================
	-- 5. SARI-SARI STORE MODAL
	-- =========================================================================
	local shopModal = Instance.new("Frame")
	shopModal.Name = "SariSariShopModal"
	shopModal.AnchorPoint = Vector2.new(0.5, 0.5)
	shopModal.Position = UDim2.fromScale(0.5, 0.5)
	shopModal.Size = UDim2.fromOffset(440, 410)
	shopModal.BackgroundColor3 = C.Cream
	shopModal.BorderSizePixel = 0
	shopModal.Visible = false
	shopModal.ZIndex = 50
	shopModal.Parent = screenGui
	addCorner(shopModal, 18)
	addStroke(shopModal, 3)

	local shopBanner = Instance.new("Frame")
	shopBanner.Size = UDim2.new(1, 0, 0, 58)
	shopBanner.BackgroundColor3 = C.FiestaRed
	shopBanner.BorderSizePixel = 0
	shopBanner.Parent = shopModal
	addCorner(shopBanner, 16)
	addStroke(shopBanner, 3)

	local shopTitle = Instance.new("TextLabel")
	shopTitle.BackgroundTransparency = 1
	shopTitle.Position = UDim2.fromOffset(16, 0)
	shopTitle.Size = UDim2.new(1, -80, 1, 0)
	shopTitle.Text = "SARI-SARI STORE"
	shopTitle.TextSize = 28
	shopTitle.TextXAlignment = Enum.TextXAlignment.Left
	styleBoldText(shopTitle, Enum.Font.FredokaOne)
	shopTitle.Parent = shopBanner

	local closeShopBtn = Instance.new("TextButton")
	closeShopBtn.AnchorPoint = Vector2.new(1, 0.5)
	closeShopBtn.Position = UDim2.new(1, -12, 0.5, 0)
	closeShopBtn.Size = UDim2.fromOffset(40, 40)
	closeShopBtn.BackgroundColor3 = C.SunYellow
	closeShopBtn.BorderSizePixel = 0
	closeShopBtn.Text = "X"
	closeShopBtn.TextSize = 22
	styleBoldText(closeShopBtn, Enum.Font.FredokaOne)
	closeShopBtn.Parent = shopBanner
	addCorner(closeShopBtn, 10)
	addStroke(closeShopBtn, 2)

	local shopList = Instance.new("Frame")
	shopList.BackgroundTransparency = 1
	shopList.Position = UDim2.fromOffset(16, 70)
	shopList.Size = UDim2.new(1, -32, 1, -86)
	shopList.Parent = shopModal

	local shopLayout = Instance.new("UIListLayout")
	shopLayout.Padding = UDim.new(0, 10)
	shopLayout.SortOrder = Enum.SortOrder.LayoutOrder
	shopLayout.Parent = shopList

	local shopRows: { [string]: ShopRowWidgets } = {}
	local shopItemCallback: ((ShopItemId) -> ())? = nil

	for i, item in ipairs(GameConfig.ShopItems) do
		local card = Instance.new("Frame")
		card.Size = UDim2.new(1, 0, 0, 74)
		card.BackgroundColor3 = C.White
		card.BorderSizePixel = 0
		card.LayoutOrder = i
		card.Parent = shopList
		addCorner(card, 12)
		addStroke(card, 2)

		local swatch = Instance.new("Frame")
		swatch.AnchorPoint = Vector2.new(0, 0.5)
		swatch.Position = UDim2.new(0, 10, 0.5, 0)
		swatch.Size = UDim2.fromOffset(14, 52)
		swatch.BackgroundColor3 = item.accentColor
		swatch.BorderSizePixel = 0
		swatch.Parent = card
		addCorner(swatch, 6)
		addStroke(swatch, 2)

		local nameLbl = Instance.new("TextLabel")
		nameLbl.BackgroundTransparency = 1
		nameLbl.Position = UDim2.fromOffset(34, 8)
		nameLbl.Size = UDim2.new(1, -156, 0, 26)
		nameLbl.Font = Enum.Font.FredokaOne
		nameLbl.Text = item.name
		nameLbl.TextColor3 = C.DarkOutline
		nameLbl.TextSize = 19
		nameLbl.TextXAlignment = Enum.TextXAlignment.Left
		nameLbl.Parent = card

		local descLbl = Instance.new("TextLabel")
		descLbl.BackgroundTransparency = 1
		descLbl.Position = UDim2.fromOffset(34, 34)
		descLbl.Size = UDim2.new(1, -156, 0, 32)
		descLbl.Font = Enum.Font.Cartoon
		descLbl.Text = item.description
		descLbl.TextColor3 = Color3.fromRGB(90, 78, 72)
		descLbl.TextSize = 14
		descLbl.TextWrapped = true
		descLbl.TextXAlignment = Enum.TextXAlignment.Left
		descLbl.Parent = card

		local buyBtn = Instance.new("TextButton")
		buyBtn.AnchorPoint = Vector2.new(1, 0.5)
		buyBtn.Position = UDim2.new(1, -10, 0.5, 0)
		buyBtn.Size = UDim2.fromOffset(108, 46)
		buyBtn.BackgroundColor3 = C.LeafGreen
		buyBtn.BorderSizePixel = 0
		buyBtn.Text = "₱" .. tostring(item.price)
		buyBtn.TextSize = 20
		styleBoldText(buyBtn, Enum.Font.FredokaOne)
		buyBtn.Parent = card
		addCorner(buyBtn, 12)
		addStroke(buyBtn, 2)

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

	shopBtn.MouseButton1Click:Connect(function()
		shopModal.Visible = not shopModal.Visible
	end)

	closeShopBtn.MouseButton1Click:Connect(function()
		shopModal.Visible = false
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
						row.button.Text = "₱" .. formatNumber(item.price)
						row.button.BackgroundColor3 = if state.barya >= item.price
							then C.LeafGreen
							else Color3.fromRGB(160, 152, 144)
					end
				end
			end
		end,

		setPlazaPrompt = function(_self: FiestaHUDController, promptText: string?, quickPlayLabel: string?)
			if quickPlayLabel then
				quickPlayBtn.Text = quickPlayLabel
				quickPlayBtn.Visible = true
				plazaCaption.Visible = false
			else
				quickPlayBtn.Visible = false
				plazaCaption.Visible = true
				plazaCaption.Text = promptText or "Walk onto a glowing Fiesta Pad to play!"
			end
		end,

		enterMinigameUI = function(_self: FiestaHUDController, def: GameConfig.MinigameDef)
			shopModal.Visible = false
			plazaBar.Visible = false
			minigameLayer.Visible = true
			shiftLockHint.Visible = (def.id == "TumbangPreso" or def.id == "HampasPalayok")
			mgHeader.BackgroundColor3 = def.accentColor
			mgTitle.Text = def.title
			mgSubtitle.Text = def.subtitle
			actionBtn.BackgroundColor3 = def.accentColor
			actionBtn.Text = def.actionVerb .. " [SPACE]"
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
			shopModal.Visible = isOpen
		end,

		isShopOpen = function(_self: FiestaHUDController): boolean
			return shopModal.Visible
		end,

		showToast = function(_self: FiestaHUDController, message: string, bgColor: Color3?)
			toastSerial += 1
			local serial = toastSerial
			toastLabel.Text = message
			toastLabel.BackgroundColor3 = bgColor or C.SunYellow
			toastLabel.Visible = true

			task.delay(2.0, function()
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
