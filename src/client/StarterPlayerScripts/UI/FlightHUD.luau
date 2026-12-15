--!strict
--[=[
	FlightHUD.luau
	Sleek, minimal corner/bottom HUD overlay over the 3D viewport for "LIPAD NA!".
	Properly offset below Roblox's top-left CoreGui icons (IgnoreGuiInset = false).
	Features:
	- Barya coin counter, Zone multiplier & Combo badges
	- Live Speed, Altitude, Distance, Fuel bar, and Thermal indicator
	- Oscillating Launch Ignition gauge (Angle + Power)
	- Toggleable Upgrade / Tune drawer for Ramp, Booster, Glider, and Payload
	- Event toast banner & Flight Results summary overlay
]=]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UpgradeConfig = require(ReplicatedStorage:WaitForChild("Config"):WaitForChild("UpgradeConfig"))
local FlightSim = require(ReplicatedStorage:WaitForChild("Physics"):WaitForChild("FlightSim"))

export type FlightState = FlightSim.FlightState
export type UpgradeCategory = UpgradeConfig.UpgradeCategory
export type LoadoutLevels = UpgradeConfig.LoadoutLevels

export type GamePhase = "Lobby" | "Aiming" | "Flying" | "Results"
export type AimStage = "Angle" | "Power"

export type FlightHUDController = {
	screenGui: ScreenGui,
	setPhase: (self: FlightHUDController, phase: GamePhase) -> (),
	updateEconomy: (self: FlightHUDController, barya: number, loadout: LoadoutLevels) -> (),
	updateAim: (
		self: FlightHUDController,
		angleDeg: number,
		minAngleDeg: number,
		maxAngleDeg: number,
		power01: number,
		aimStage: AimStage
	) -> (),
	updateFlight: (self: FlightHUDController, state: FlightState) -> (),
	showToast: (self: FlightHUDController, message: string, accentColor: Color3?) -> (),
	showResults: (self: FlightHUDController, state: FlightState, totalBaryaAfterRun: number) -> (),
	setDrawerOpen: (self: FlightHUDController, isOpen: boolean) -> (),
	onPrimaryAction: (self: FlightHUDController, callback: () -> ()) -> (),
	onRetry: (self: FlightHUDController, callback: () -> ()) -> (),
	onThrusterHoldChanged: (self: FlightHUDController, callback: (boolean) -> ()) -> (),
	onUpgradeRequested: (self: FlightHUDController, callback: (UpgradeCategory) -> ()) -> (),
	destroy: (self: FlightHUDController) -> (),
}

local FlightHUD = {}

local PALETTE = {
	BG_PANEL = Color3.fromRGB(14, 18, 26),
	BG_CARD = Color3.fromRGB(22, 28, 40),
	BG_TRACK = Color3.fromRGB(8, 10, 15),
	BORDER = Color3.fromRGB(48, 58, 78),
	BORDER_BRIGHT = Color3.fromRGB(232, 237, 245),
	INK_PRIMARY = Color3.fromRGB(244, 246, 250),
	INK_MUTED = Color3.fromRGB(148, 163, 184),
	CRIMSON = Color3.fromRGB(225, 29, 72),
	CRIMSON_BRIGHT = Color3.fromRGB(255, 46, 92),
	COBALT = Color3.fromRGB(37, 99, 235),
	COBALT_BRIGHT = Color3.fromRGB(56, 189, 248),
	GOLD = Color3.fromRGB(250, 204, 21),
}

local function addCorner(parent: GuiObject, radiusPx: number): UICorner
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, radiusPx)
	c.Parent = parent
	return c
end

local function addStroke(parent: GuiObject, color: Color3, thickness: number, transparency: number?): UIStroke
	local s = Instance.new("UIStroke")
	s.Color = color
	s.Thickness = thickness
	s.Transparency = transparency or 0
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Parent = parent
	return s
end

local function formatNumber(value: number): string
	local rounded = math.floor(value + 0.5)
	local str = tostring(rounded)
	local formatted = str:reverse():gsub("(%d%d%d)", "%1,"):reverse():gsub("^,", "")
	return formatted
end

type UpgradeRowWidgets = {
	tierLabel: TextLabel,
	buyButton: TextButton,
}

function FlightHUD.new(parent: Instance): FlightHUDController
	local screenGui = Instance.new("ScreenGui")
	screenGui.Name = "ApexLaunchHUD"
	screenGui.ResetOnSpawn = false
	screenGui.IgnoreGuiInset = false -- Stays cleanly below Roblox's top-left menu icons
	screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	screenGui.Parent = parent

	-- =========================================================================
	-- 1. TOP-LEFT CORNER: BARYA, ZONE & COMBO (below Roblox TopBar)
	-- =========================================================================
	local topLeftStack = Instance.new("Frame")
	topLeftStack.Name = "TopLeftStatus"
	topLeftStack.Position = UDim2.fromOffset(16, 12)
	topLeftStack.Size = UDim2.fromOffset(270, 120)
	topLeftStack.BackgroundTransparency = 1
	topLeftStack.Parent = screenGui

	local tlLayout = Instance.new("UIListLayout")
	tlLayout.FillDirection = Enum.FillDirection.Vertical
	tlLayout.Padding = UDim.new(0, 8)
	tlLayout.SortOrder = Enum.SortOrder.LayoutOrder
	tlLayout.Parent = topLeftStack

	-- Barya Pill
	local baryaPill = Instance.new("Frame")
	baryaPill.Size = UDim2.fromOffset(220, 42)
	baryaPill.BackgroundColor3 = PALETTE.BG_PANEL
	baryaPill.BackgroundTransparency = 0.12
	baryaPill.BorderSizePixel = 0
	baryaPill.LayoutOrder = 1
	baryaPill.Parent = topLeftStack
	addCorner(baryaPill, 8)
	addStroke(baryaPill, PALETTE.GOLD, 1.5, 0.25)

	local baryaTitle = Instance.new("TextLabel")
	baryaTitle.BackgroundTransparency = 1
	baryaTitle.Position = UDim2.fromOffset(12, 4)
	baryaTitle.Size = UDim2.new(1, -24, 0, 13)
	baryaTitle.Font = Enum.Font.GothamBold
	baryaTitle.Text = "LIPAD NA!  •  BARYA"
	baryaTitle.TextColor3 = PALETTE.GOLD
	baryaTitle.TextSize = 10
	baryaTitle.TextXAlignment = Enum.TextXAlignment.Left
	baryaTitle.Parent = baryaPill

	local baryaValueLabel = Instance.new("TextLabel")
	baryaValueLabel.BackgroundTransparency = 1
	baryaValueLabel.Position = UDim2.fromOffset(12, 16)
	baryaValueLabel.Size = UDim2.new(1, -24, 0, 22)
	baryaValueLabel.Font = Enum.Font.RobotoMono
	baryaValueLabel.Text = "₱ 150"
	baryaValueLabel.TextColor3 = PALETTE.INK_PRIMARY
	baryaValueLabel.TextSize = 18
	baryaValueLabel.TextXAlignment = Enum.TextXAlignment.Left
	baryaValueLabel.Parent = baryaPill

	-- Zone Pill
	local zonePill = Instance.new("Frame")
	zonePill.Size = UDim2.fromOffset(250, 34)
	zonePill.BackgroundColor3 = PALETTE.BG_PANEL
	zonePill.BackgroundTransparency = 0.14
	zonePill.BorderSizePixel = 0
	zonePill.LayoutOrder = 2
	zonePill.Parent = topLeftStack
	addCorner(zonePill, 6)
	local zoneStroke = addStroke(zonePill, PALETTE.COBALT_BRIGHT, 1, 0.2)

	local zoneLabel = Instance.new("TextLabel")
	zoneLabel.BackgroundTransparency = 1
	zoneLabel.Position = UDim2.fromOffset(12, 0)
	zoneLabel.Size = UDim2.new(1, -24, 1, 0)
	zoneLabel.Font = Enum.Font.GothamBold
	zoneLabel.Text = "BARANGAY SKIES  •  1.0x"
	zoneLabel.TextColor3 = PALETTE.COBALT_BRIGHT
	zoneLabel.TextSize = 12
	zoneLabel.TextXAlignment = Enum.TextXAlignment.Left
	zoneLabel.Parent = zonePill

	-- Combo Pill (visible during combos)
	local comboPill = Instance.new("Frame")
	comboPill.Size = UDim2.fromOffset(170, 30)
	comboPill.BackgroundColor3 = PALETTE.CRIMSON
	comboPill.BackgroundTransparency = 0.08
	comboPill.BorderSizePixel = 0
	comboPill.Visible = false
	comboPill.LayoutOrder = 3
	comboPill.Parent = topLeftStack
	addCorner(comboPill, 6)

	local comboLabel = Instance.new("TextLabel")
	comboLabel.BackgroundTransparency = 1
	comboLabel.Size = UDim2.fromScale(1, 1)
	comboLabel.Font = Enum.Font.GothamBold
	comboLabel.Text = "FIESTA COMBO x1"
	comboLabel.TextColor3 = PALETTE.INK_PRIMARY
	comboLabel.TextSize = 12
	comboLabel.Parent = comboPill

	-- =========================================================================
	-- 2. TOP-RIGHT CORNER: UPGRADES / TUNE DRAWER TOGGLE & DRAWER
	-- =========================================================================
	local drawerToggleBtn = Instance.new("TextButton")
	drawerToggleBtn.Name = "UpgradeDrawerToggle"
	drawerToggleBtn.AnchorPoint = Vector2.new(1, 0)
	drawerToggleBtn.Position = UDim2.new(1, -16, 0, 12)
	drawerToggleBtn.Size = UDim2.fromOffset(156, 38)
	drawerToggleBtn.BackgroundColor3 = PALETTE.BG_PANEL
	drawerToggleBtn.BackgroundTransparency = 0.08
	drawerToggleBtn.BorderSizePixel = 0
	drawerToggleBtn.Font = Enum.Font.GothamBold
	drawerToggleBtn.Text = "UPGRADES [U]"
	drawerToggleBtn.TextColor3 = PALETTE.GOLD
	drawerToggleBtn.TextSize = 13
	drawerToggleBtn.Parent = screenGui
	addCorner(drawerToggleBtn, 8)
	addStroke(drawerToggleBtn, PALETTE.GOLD, 1.2, 0.25)

	local upgradeDrawer = Instance.new("Frame")
	upgradeDrawer.Name = "UpgradeDrawer"
	upgradeDrawer.AnchorPoint = Vector2.new(1, 0)
	upgradeDrawer.Position = UDim2.new(1, -16, 0, 58)
	upgradeDrawer.Size = UDim2.fromOffset(312, 324)
	upgradeDrawer.BackgroundColor3 = PALETTE.BG_PANEL
	upgradeDrawer.BackgroundTransparency = 0.06
	upgradeDrawer.BorderSizePixel = 0
	upgradeDrawer.Visible = false
	upgradeDrawer.ZIndex = 30
	upgradeDrawer.Parent = screenGui
	addCorner(upgradeDrawer, 10)
	addStroke(upgradeDrawer, PALETTE.BORDER_BRIGHT, 1, 0.55)

	local drawerHeader = Instance.new("TextLabel")
	drawerHeader.BackgroundTransparency = 1
	drawerHeader.Position = UDim2.fromOffset(16, 12)
	drawerHeader.Size = UDim2.new(1, -32, 0, 20)
	drawerHeader.Font = Enum.Font.GothamBold
	drawerHeader.Text = "FIESTA WORKSHOP  •  TUNE & UPGRADE"
	drawerHeader.TextColor3 = PALETTE.INK_PRIMARY
	drawerHeader.TextSize = 12
	drawerHeader.TextXAlignment = Enum.TextXAlignment.Left
	drawerHeader.Parent = upgradeDrawer

	local drawerList = Instance.new("Frame")
	drawerList.BackgroundTransparency = 1
	drawerList.Position = UDim2.fromOffset(12, 40)
	drawerList.Size = UDim2.new(1, -24, 1, -52)
	drawerList.Parent = upgradeDrawer

	local drawerLayout = Instance.new("UIListLayout")
	drawerLayout.Padding = UDim.new(0, 8)
	drawerLayout.SortOrder = Enum.SortOrder.LayoutOrder
	drawerLayout.Parent = drawerList

	local upgradeRows: { [UpgradeCategory]: UpgradeRowWidgets } = {}
	local upgradeCallback: ((UpgradeCategory) -> ())? = nil
	local categoriesOrder: { UpgradeCategory } = { "Ramp", "Booster", "Glider", "Payload" }

	for orderIdx, category in ipairs(categoriesOrder) do
		local meta = UpgradeConfig.CategoryMeta[category]
		local row = Instance.new("Frame")
		row.Size = UDim2.new(1, 0, 0, 62)
		row.BackgroundColor3 = PALETTE.BG_CARD
		row.BorderSizePixel = 0
		row.LayoutOrder = orderIdx
		row.Parent = drawerList
		addCorner(row, 6)
		addStroke(row, PALETTE.BORDER, 1)

		local title = Instance.new("TextLabel")
		title.BackgroundTransparency = 1
		title.Position = UDim2.fromOffset(10, 6)
		title.Size = UDim2.new(0.62, -10, 0, 16)
		title.Font = Enum.Font.GothamBold
		title.Text = meta.displayName
		title.TextColor3 = meta.accentColor
		title.TextSize = 11
		title.TextXAlignment = Enum.TextXAlignment.Left
		title.TextTruncate = Enum.TextTruncate.AtEnd
		title.Parent = row

		local tierLabel = Instance.new("TextLabel")
		tierLabel.BackgroundTransparency = 1
		tierLabel.Position = UDim2.fromOffset(10, 26)
		tierLabel.Size = UDim2.new(0.62, -10, 0, 28)
		tierLabel.Font = Enum.Font.RobotoMono
		tierLabel.Text = "Lv.1 • Starter"
		tierLabel.TextColor3 = PALETTE.INK_PRIMARY
		tierLabel.TextSize = 11
		tierLabel.TextXAlignment = Enum.TextXAlignment.Left
		tierLabel.TextWrapped = true
		tierLabel.Parent = row

		local buyBtn = Instance.new("TextButton")
		buyBtn.AnchorPoint = Vector2.new(1, 0.5)
		buyBtn.Position = UDim2.new(1, -10, 0.5, 0)
		buyBtn.Size = UDim2.fromOffset(96, 36)
		buyBtn.BackgroundColor3 = PALETTE.CRIMSON
		buyBtn.BorderSizePixel = 0
		buyBtn.Font = Enum.Font.GothamBold
		buyBtn.Text = "₱ 200"
		buyBtn.TextColor3 = PALETTE.INK_PRIMARY
		buyBtn.TextSize = 12
		buyBtn.Parent = row
		addCorner(buyBtn, 6)

		buyBtn.MouseButton1Click:Connect(function()
			if upgradeCallback then
				upgradeCallback(category)
			end
		end)

		upgradeRows[category] = {
			tierLabel = tierLabel,
			buyButton = buyBtn,
		}
	end

	-- =========================================================================
	-- 3. CENTER-TOP TOAST BANNER
	-- =========================================================================
	local toastLabel = Instance.new("TextLabel")
	toastLabel.Name = "EventToast"
	toastLabel.AnchorPoint = Vector2.new(0.5, 0)
	toastLabel.Position = UDim2.new(0.5, 0, 0, 16)
	toastLabel.Size = UDim2.fromOffset(380, 36)
	toastLabel.BackgroundColor3 = PALETTE.BG_PANEL
	toastLabel.BackgroundTransparency = 0.1
	toastLabel.BorderSizePixel = 0
	toastLabel.Font = Enum.Font.GothamBold
	toastLabel.Text = ""
	toastLabel.TextColor3 = PALETTE.GOLD
	toastLabel.TextSize = 14
	toastLabel.Visible = false
	toastLabel.ZIndex = 35
	toastLabel.Parent = screenGui
	addCorner(toastLabel, 8)
	local toastStroke = addStroke(toastLabel, PALETTE.GOLD, 1.5)

	-- =========================================================================
	-- 4. BOTTOM-LEFT: COMPACT FLIGHT TELEMETRY (SPEED / ALT / DIST / FUEL)
	-- =========================================================================
	local telemetryPanel = Instance.new("Frame")
	telemetryPanel.Name = "FlightTelemetry"
	telemetryPanel.AnchorPoint = Vector2.new(0, 1)
	telemetryPanel.Position = UDim2.new(0, 16, 1, -16)
	telemetryPanel.Size = UDim2.fromOffset(264, 128)
	telemetryPanel.BackgroundColor3 = PALETTE.BG_PANEL
	telemetryPanel.BackgroundTransparency = 0.12
	telemetryPanel.BorderSizePixel = 0
	telemetryPanel.Parent = screenGui
	addCorner(telemetryPanel, 8)
	addStroke(telemetryPanel, PALETTE.BORDER, 1)

	local function makeStatCell(titleText: string, pos: UDim2, size: UDim2): TextLabel
		local t = Instance.new("TextLabel")
		t.BackgroundTransparency = 1
		t.Position = pos
		t.Size = UDim2.new(size.X.Scale, size.X.Offset, 0, 12)
		t.Font = Enum.Font.GothamBold
		t.Text = titleText
		t.TextColor3 = PALETTE.INK_MUTED
		t.TextSize = 9
		t.TextXAlignment = Enum.TextXAlignment.Left
		t.Parent = telemetryPanel

		local v = Instance.new("TextLabel")
		v.BackgroundTransparency = 1
		v.Position = UDim2.new(pos.X.Scale, pos.X.Offset, pos.Y.Scale, pos.Y.Offset + 13)
		v.Size = UDim2.new(size.X.Scale, size.X.Offset, 0, 22)
		v.Font = Enum.Font.RobotoMono
		v.Text = "0"
		v.TextColor3 = PALETTE.INK_PRIMARY
		v.TextSize = 17
		v.TextXAlignment = Enum.TextXAlignment.Left
		v.Parent = telemetryPanel
		return v
	end

	local speedVal = makeStatCell("SPEED", UDim2.fromOffset(12, 10), UDim2.fromOffset(80, 36))
	local altVal = makeStatCell("ALTITUDE", UDim2.fromOffset(96, 10), UDim2.fromOffset(80, 36))
	local distVal = makeStatCell("DISTANCE", UDim2.fromOffset(178, 10), UDim2.fromOffset(80, 36))

	-- Fuel bar
	local fuelHeader = Instance.new("TextLabel")
	fuelHeader.BackgroundTransparency = 1
	fuelHeader.Position = UDim2.fromOffset(12, 56)
	fuelHeader.Size = UDim2.fromOffset(130, 14)
	fuelHeader.Font = Enum.Font.GothamBold
	fuelHeader.Text = "KWITIS FUEL"
	fuelHeader.TextColor3 = PALETTE.INK_MUTED
	fuelHeader.TextSize = 10
	fuelHeader.TextXAlignment = Enum.TextXAlignment.Left
	fuelHeader.Parent = telemetryPanel

	local fuelPctVal = Instance.new("TextLabel")
	fuelPctVal.BackgroundTransparency = 1
	fuelPctVal.Position = UDim2.fromOffset(160, 56)
	fuelPctVal.Size = UDim2.fromOffset(92, 14)
	fuelPctVal.Font = Enum.Font.RobotoMono
	fuelPctVal.Text = "100%"
	fuelPctVal.TextColor3 = PALETTE.INK_PRIMARY
	fuelPctVal.TextSize = 11
	fuelPctVal.TextXAlignment = Enum.TextXAlignment.Right
	fuelPctVal.Parent = telemetryPanel

	local fuelTrack = Instance.new("Frame")
	fuelTrack.Position = UDim2.fromOffset(12, 74)
	fuelTrack.Size = UDim2.new(1, -24, 0, 14)
	fuelTrack.BackgroundColor3 = PALETTE.BG_TRACK
	fuelTrack.BorderSizePixel = 0
	fuelTrack.Parent = telemetryPanel
	addCorner(fuelTrack, 3)
	addStroke(fuelTrack, PALETTE.BORDER, 1)

	local fuelFill = Instance.new("Frame")
	fuelFill.Size = UDim2.fromScale(1, 1)
	fuelFill.BackgroundColor3 = PALETTE.COBALT_BRIGHT
	fuelFill.BorderSizePixel = 0
	fuelFill.Parent = fuelTrack
	addCorner(fuelFill, 3)

	local thermalBadge = Instance.new("TextLabel")
	thermalBadge.BackgroundTransparency = 1
	thermalBadge.Position = UDim2.fromOffset(12, 96)
	thermalBadge.Size = UDim2.new(1, -24, 0, 22)
	thermalBadge.Font = Enum.Font.GothamBold
	thermalBadge.Text = "WALK ON PADS OR LAUNCH!"
	thermalBadge.TextColor3 = PALETTE.INK_MUTED
	thermalBadge.TextSize = 10
	thermalBadge.TextXAlignment = Enum.TextXAlignment.Left
	thermalBadge.Parent = telemetryPanel

	-- =========================================================================
	-- 5. BOTTOM-CENTER: OSCILLATING LAUNCH IGNITION GAUGE & ACTION BUTTON
	-- =========================================================================
	local gaugePanel = Instance.new("Frame")
	gaugePanel.Name = "IgnitionGauge"
	gaugePanel.AnchorPoint = Vector2.new(0.5, 1)
	gaugePanel.Position = UDim2.new(0.5, 0, 1, -86)
	gaugePanel.Size = UDim2.fromOffset(360, 114)
	gaugePanel.BackgroundColor3 = PALETTE.BG_PANEL
	gaugePanel.BackgroundTransparency = 0.08
	gaugePanel.BorderSizePixel = 0
	gaugePanel.Visible = false
	gaugePanel.Parent = screenGui
	addCorner(gaugePanel, 8)
	addStroke(gaugePanel, PALETTE.BORDER, 1)

	local gaugeStatus = Instance.new("TextLabel")
	gaugeStatus.BackgroundTransparency = 1
	gaugeStatus.Position = UDim2.fromOffset(14, 8)
	gaugeStatus.Size = UDim2.new(1, -28, 0, 16)
	gaugeStatus.Font = Enum.Font.GothamBold
	gaugeStatus.Text = "STAGE 1/2  •  LOCK LAUNCH ANGLE"
	gaugeStatus.TextColor3 = PALETTE.GOLD
	gaugeStatus.TextSize = 11
	gaugeStatus.TextXAlignment = Enum.TextXAlignment.Left
	gaugeStatus.Parent = gaugePanel

	-- Angle track
	local angleLbl = Instance.new("TextLabel")
	angleLbl.BackgroundTransparency = 1
	angleLbl.Position = UDim2.fromOffset(14, 28)
	angleLbl.Size = UDim2.fromOffset(160, 14)
	angleLbl.Font = Enum.Font.GothamBold
	angleLbl.Text = "LAUNCH ANGLE"
	angleLbl.TextColor3 = PALETTE.COBALT_BRIGHT
	angleLbl.TextSize = 10
	angleLbl.TextXAlignment = Enum.TextXAlignment.Left
	angleLbl.Parent = gaugePanel

	local angleVal = Instance.new("TextLabel")
	angleVal.BackgroundTransparency = 1
	angleVal.Position = UDim2.new(1, -94, 0, 26)
	angleVal.Size = UDim2.fromOffset(80, 16)
	angleVal.Font = Enum.Font.RobotoMono
	angleVal.Text = "45°"
	angleVal.TextColor3 = PALETTE.INK_PRIMARY
	angleVal.TextSize = 12
	angleVal.TextXAlignment = Enum.TextXAlignment.Right
	angleVal.Parent = gaugePanel

	local angleTrack = Instance.new("Frame")
	angleTrack.Position = UDim2.fromOffset(14, 44)
	angleTrack.Size = UDim2.new(1, -28, 0, 12)
	angleTrack.BackgroundColor3 = PALETTE.BG_TRACK
	angleTrack.BorderSizePixel = 0
	angleTrack.Parent = gaugePanel
	addCorner(angleTrack, 3)

	local angleFill = Instance.new("Frame")
	angleFill.Size = UDim2.fromScale(0.5, 1)
	angleFill.BackgroundColor3 = PALETTE.COBALT
	angleFill.BorderSizePixel = 0
	angleFill.Parent = angleTrack
	addCorner(angleFill, 3)

	local angleNeedle = Instance.new("Frame")
	angleNeedle.AnchorPoint = Vector2.new(0.5, 0.5)
	angleNeedle.Position = UDim2.fromScale(0.5, 0.5)
	angleNeedle.Size = UDim2.fromOffset(4, 18)
	angleNeedle.BackgroundColor3 = PALETTE.INK_PRIMARY
	angleNeedle.BorderSizePixel = 0
	angleNeedle.Parent = angleTrack

	-- Power track
	local powerLbl = Instance.new("TextLabel")
	powerLbl.BackgroundTransparency = 1
	powerLbl.Position = UDim2.fromOffset(14, 64)
	powerLbl.Size = UDim2.fromOffset(160, 14)
	powerLbl.Font = Enum.Font.GothamBold
	powerLbl.Text = "IGNITION POWER"
	powerLbl.TextColor3 = PALETTE.CRIMSON_BRIGHT
	powerLbl.TextSize = 10
	powerLbl.TextXAlignment = Enum.TextXAlignment.Left
	powerLbl.Parent = gaugePanel

	local powerVal = Instance.new("TextLabel")
	powerVal.BackgroundTransparency = 1
	powerVal.Position = UDim2.new(1, -94, 0, 62)
	powerVal.Size = UDim2.fromOffset(80, 16)
	powerVal.Font = Enum.Font.RobotoMono
	powerVal.Text = "100%"
	powerVal.TextColor3 = PALETTE.INK_PRIMARY
	powerVal.TextSize = 12
	powerVal.TextXAlignment = Enum.TextXAlignment.Right
	powerVal.Parent = gaugePanel

	local powerTrack = Instance.new("Frame")
	powerTrack.Position = UDim2.fromOffset(14, 80)
	powerTrack.Size = UDim2.new(1, -28, 0, 12)
	powerTrack.BackgroundColor3 = PALETTE.BG_TRACK
	powerTrack.BorderSizePixel = 0
	powerTrack.Parent = gaugePanel
	addCorner(powerTrack, 3)

	local sweetSpot = Instance.new("Frame")
	sweetSpot.Position = UDim2.fromScale(0.88, 0)
	sweetSpot.Size = UDim2.fromScale(0.12, 1)
	sweetSpot.BackgroundColor3 = PALETTE.GOLD
	sweetSpot.BackgroundTransparency = 0.45
	sweetSpot.BorderSizePixel = 0
	sweetSpot.Parent = powerTrack

	local powerFill = Instance.new("Frame")
	powerFill.Size = UDim2.fromScale(0.5, 1)
	powerFill.BackgroundColor3 = PALETTE.CRIMSON_BRIGHT
	powerFill.BorderSizePixel = 0
	powerFill.Parent = powerTrack
	addCorner(powerFill, 3)

	local powerNeedle = Instance.new("Frame")
	powerNeedle.AnchorPoint = Vector2.new(0.5, 0.5)
	powerNeedle.Position = UDim2.fromScale(0.5, 0.5)
	powerNeedle.Size = UDim2.fromOffset(4, 18)
	powerNeedle.BackgroundColor3 = PALETTE.INK_PRIMARY
	powerNeedle.BorderSizePixel = 0
	powerNeedle.Parent = powerTrack

	-- Bottom action button + control hint
	local bottomControls = Instance.new("Frame")
	bottomControls.Name = "BottomControls"
	bottomControls.AnchorPoint = Vector2.new(0.5, 1)
	bottomControls.Position = UDim2.new(0.5, 0, 1, -14)
	bottomControls.Size = UDim2.fromOffset(360, 64)
	bottomControls.BackgroundTransparency = 1
	bottomControls.Parent = screenGui

	local primaryBtn = Instance.new("TextButton")
	primaryBtn.AnchorPoint = Vector2.new(0.5, 0)
	primaryBtn.Position = UDim2.new(0.5, 0, 0, 0)
	primaryBtn.Size = UDim2.fromOffset(220, 42)
	primaryBtn.BackgroundColor3 = PALETTE.CRIMSON
	primaryBtn.BorderSizePixel = 0
	primaryBtn.Font = Enum.Font.GothamBold
	primaryBtn.Text = "LIPAD NA!"
	primaryBtn.TextColor3 = PALETTE.INK_PRIMARY
	primaryBtn.TextSize = 15
	primaryBtn.Parent = bottomControls
	addCorner(primaryBtn, 8)
	addStroke(primaryBtn, PALETTE.GOLD, 1.2, 0.3)

	local hintLabel = Instance.new("TextLabel")
	hintLabel.AnchorPoint = Vector2.new(0.5, 1)
	hintLabel.Position = UDim2.new(0.5, 0, 1, 0)
	hintLabel.Size = UDim2.new(1, 0, 0, 16)
	hintLabel.BackgroundTransparency = 1
	hintLabel.Font = Enum.Font.RobotoMono
	hintLabel.Text = "STEP ON LAUNCH PAD OR PRESS [E / CLICK]"
	hintLabel.TextColor3 = PALETTE.INK_PRIMARY
	hintLabel.TextStrokeTransparency = 0.4
	hintLabel.TextSize = 11
	hintLabel.Parent = bottomControls

	-- =========================================================================
	-- 6. RESULTS OVERLAY
	-- =========================================================================
	local resultsOverlay = Instance.new("Frame")
	resultsOverlay.Name = "ResultsOverlay"
	resultsOverlay.AnchorPoint = Vector2.new(0.5, 0.5)
	resultsOverlay.Position = UDim2.fromScale(0.5, 0.5)
	resultsOverlay.Size = UDim2.fromOffset(420, 300)
	resultsOverlay.BackgroundColor3 = PALETTE.BG_PANEL
	resultsOverlay.BackgroundTransparency = 0.04
	resultsOverlay.BorderSizePixel = 0
	resultsOverlay.Visible = false
	resultsOverlay.ZIndex = 40
	resultsOverlay.Parent = screenGui
	addCorner(resultsOverlay, 10)
	addStroke(resultsOverlay, PALETTE.GOLD, 1.5, 0.25)

	local resHeader = Instance.new("TextLabel")
	resHeader.BackgroundTransparency = 1
	resHeader.Position = UDim2.fromOffset(22, 16)
	resHeader.Size = UDim2.new(1, -44, 0, 24)
	resHeader.Font = Enum.Font.GothamBold
	resHeader.Text = "FLIGHT COMPLETE  •  LIPAD NA!"
	resHeader.TextColor3 = PALETTE.INK_PRIMARY
	resHeader.TextSize = 16
	resHeader.TextXAlignment = Enum.TextXAlignment.Left
	resHeader.Parent = resultsOverlay

	local resSub = Instance.new("TextLabel")
	resSub.BackgroundTransparency = 1
	resSub.Position = UDim2.fromOffset(22, 42)
	resSub.Size = UDim2.new(1, -44, 0, 16)
	resSub.Font = Enum.Font.RobotoMono
	resSub.Text = "PEAK ZONE: BARANGAY SKIES (1.0x)"
	resSub.TextColor3 = PALETTE.COBALT_BRIGHT
	resSub.TextSize = 12
	resSub.TextXAlignment = Enum.TextXAlignment.Left
	resSub.Parent = resultsOverlay

	local resGrid = Instance.new("Frame")
	resGrid.BackgroundTransparency = 1
	resGrid.Position = UDim2.fromOffset(22, 68)
	resGrid.Size = UDim2.new(1, -44, 0, 148)
	resGrid.Parent = resultsOverlay

	local gridLayout = Instance.new("UIGridLayout")
	gridLayout.CellSize = UDim2.new(0.5, -6, 0, 66)
	gridLayout.CellPadding = UDim2.fromOffset(12, 12)
	gridLayout.SortOrder = Enum.SortOrder.LayoutOrder
	gridLayout.Parent = resGrid

	local function makeResultBox(titleText: string, order: number, valColor: Color3): TextLabel
		local box = Instance.new("Frame")
		box.BackgroundColor3 = PALETTE.BG_CARD
		box.BorderSizePixel = 0
		box.LayoutOrder = order
		box.Parent = resGrid
		addCorner(box, 6)
		addStroke(box, PALETTE.BORDER, 1)

		local lbl = Instance.new("TextLabel")
		lbl.BackgroundTransparency = 1
		lbl.Position = UDim2.fromOffset(10, 6)
		lbl.Size = UDim2.new(1, -20, 0, 14)
		lbl.Font = Enum.Font.GothamBold
		lbl.Text = titleText
		lbl.TextColor3 = PALETTE.INK_MUTED
		lbl.TextSize = 10
		lbl.TextXAlignment = Enum.TextXAlignment.Left
		lbl.Parent = box

		local val = Instance.new("TextLabel")
		val.BackgroundTransparency = 1
		val.Position = UDim2.fromOffset(10, 26)
		val.Size = UDim2.new(1, -20, 0, 30)
		val.Font = Enum.Font.RobotoMono
		val.Text = "0"
		val.TextColor3 = valColor
		val.TextSize = 20
		val.TextXAlignment = Enum.TextXAlignment.Left
		val.Parent = box
		return val
	end

	local resDistVal = makeResultBox("DISTANCE", 1, PALETTE.INK_PRIMARY)
	local resAltVal = makeResultBox("PEAK ALTITUDE", 2, PALETTE.COBALT_BRIGHT)
	local resComboVal = makeResultBox("MAX COMBO / HITS", 3, PALETTE.CRIMSON_BRIGHT)
	local resBaryaVal = makeResultBox("BARYA EARNED", 4, PALETTE.GOLD)

	local retryBtn = Instance.new("TextButton")
	retryBtn.AnchorPoint = Vector2.new(0.5, 1)
	retryBtn.Position = UDim2.new(0.5, 0, 1, -18)
	retryBtn.Size = UDim2.new(1, -44, 0, 44)
	retryBtn.BackgroundColor3 = PALETTE.CRIMSON
	retryBtn.BorderSizePixel = 0
	retryBtn.Font = Enum.Font.GothamBold
	retryBtn.Text = "RETURN TO PLAZA  [R / SPACE]"
	retryBtn.TextColor3 = PALETTE.INK_PRIMARY
	retryBtn.TextSize = 14
	retryBtn.Parent = resultsOverlay
	addCorner(retryBtn, 8)

	-- =========================================================================
	-- WIRING & CONTROLLER METHODS
	-- =========================================================================
	local currentPhase: GamePhase = "Lobby"
	local primaryCallback: (() -> ())? = nil
	local retryCallback: (() -> ())? = nil
	local thrusterHoldCallback: ((boolean) -> ())? = nil
	local toastSerial = 0

	drawerToggleBtn.MouseButton1Click:Connect(function()
		upgradeDrawer.Visible = not upgradeDrawer.Visible
	end)

	primaryBtn.MouseButton1Click:Connect(function()
		if currentPhase ~= "Flying" and primaryCallback then
			primaryCallback()
		end
	end)

	primaryBtn.MouseButton1Down:Connect(function()
		if currentPhase == "Flying" and thrusterHoldCallback then
			thrusterHoldCallback(true)
		end
	end)

	primaryBtn.MouseButton1Up:Connect(function()
		if thrusterHoldCallback then
			thrusterHoldCallback(false)
		end
	end)

	primaryBtn.MouseLeave:Connect(function()
		if thrusterHoldCallback then
			thrusterHoldCallback(false)
		end
	end)

	retryBtn.MouseButton1Click:Connect(function()
		if retryCallback then
			retryCallback()
		end
	end)

	local controller: FlightHUDController = {
		screenGui = screenGui,

		setPhase = function(_self: FlightHUDController, phase: GamePhase)
			currentPhase = phase
			if phase == "Lobby" then
				gaugePanel.Visible = false
				bottomControls.Visible = true
				resultsOverlay.Visible = false
				comboPill.Visible = false
				primaryBtn.Text = "LIPAD NA!"
				primaryBtn.BackgroundColor3 = PALETTE.CRIMSON
				hintLabel.Text = "WALK ON UPGRADE PADS  •  PRESS [E] OR CLICK TO LAUNCH"
				thermalBadge.Text = "READY ON FIESTA PLAZA"
				thermalBadge.TextColor3 = PALETTE.INK_MUTED
				speedVal.Text = "0"
				altVal.Text = "4m"
				distVal.Text = "0m"
				fuelPctVal.Text = "100%"
				fuelFill.Size = UDim2.fromScale(1, 1)
				fuelFill.BackgroundColor3 = PALETTE.COBALT_BRIGHT
			elseif phase == "Aiming" then
				upgradeDrawer.Visible = false
				gaugePanel.Visible = true
				bottomControls.Visible = true
				resultsOverlay.Visible = false
				hintLabel.Text = "SPACE / CLICK: LOCK GAUGE"
			elseif phase == "Flying" then
				upgradeDrawer.Visible = false
				gaugePanel.Visible = false
				bottomControls.Visible = true
				resultsOverlay.Visible = false
				primaryBtn.Text = "HOLD KWITIS BOOSTER"
				primaryBtn.BackgroundColor3 = PALETTE.CRIMSON_BRIGHT
				hintLabel.Text = "W / S or ↑ / ↓ : PITCH   •   HOLD SPACE : BOOSTER"
			elseif phase == "Results" then
				gaugePanel.Visible = false
				bottomControls.Visible = false
				resultsOverlay.Visible = true
			end
		end,

		updateEconomy = function(_self: FlightHUDController, barya: number, loadout: LoadoutLevels)
			baryaValueLabel.Text = "₱ " .. formatNumber(barya)

			for _, category in ipairs(categoriesOrder) do
				local row = upgradeRows[category]
				local level = loadout[category]
				local maxLvl = UpgradeConfig.getMaxLevel(category)
				local curName = UpgradeConfig.getTierInfo(category, level)
				local nextCost, nextName = UpgradeConfig.getNextUpgradeCost(category, level)

				row.tierLabel.Text = string.format("Lv.%d/%d • %s", level, maxLvl, curName)
				if nextCost and nextName then
					row.buyButton.Text = "₱ " .. formatNumber(nextCost)
					if barya >= nextCost then
						row.buyButton.BackgroundColor3 = PALETTE.CRIMSON
						row.buyButton.TextColor3 = PALETTE.INK_PRIMARY
					else
						row.buyButton.BackgroundColor3 = PALETTE.BG_TRACK
						row.buyButton.TextColor3 = PALETTE.INK_MUTED
					end
				else
					row.buyButton.Text = "MAXED"
					row.buyButton.BackgroundColor3 = PALETTE.COBALT
					row.buyButton.TextColor3 = PALETTE.INK_PRIMARY
				end
			end
		end,

		updateAim = function(
			_self: FlightHUDController,
			angleDeg: number,
			minAngleDeg: number,
			maxAngleDeg: number,
			power01: number,
			aimStage: AimStage
		)
			local angleNorm = math.clamp((angleDeg - minAngleDeg) / math.max(maxAngleDeg - minAngleDeg, 1), 0, 1)
			angleFill.Size = UDim2.fromScale(angleNorm, 1)
			angleNeedle.Position = UDim2.fromScale(angleNorm, 0.5)
			angleVal.Text = string.format("%d°", math.floor(angleDeg + 0.5))

			local powerNorm = math.clamp(power01, 0, 1)
			powerFill.Size = UDim2.fromScale(powerNorm, 1)
			powerNeedle.Position = UDim2.fromScale(powerNorm, 0.5)
			powerVal.Text = string.format("%d%%", math.floor(powerNorm * 100 + 0.5))

			if aimStage == "Angle" then
				gaugeStatus.Text = "STAGE 1/2  •  LOCK LAUNCH ANGLE"
				primaryBtn.Text = "LOCK ANGLE"
				primaryBtn.BackgroundColor3 = PALETTE.COBALT
			else
				gaugeStatus.Text = "STAGE 2/2  •  LOCK IGNITION POWER!"
				primaryBtn.Text = "IGNITE & LIPAD!"
				primaryBtn.BackgroundColor3 = PALETTE.CRIMSON_BRIGHT
			end
		end,

		updateFlight = function(_self: FlightHUDController, state: FlightState)
			speedVal.Text = formatNumber(state.speed)
			altVal.Text = formatNumber(state.y) .. "m"
			distVal.Text = formatNumber(state.distance) .. "m"

			local fuelFrac = if state.maxFuel > 0 then math.clamp(state.fuel / state.maxFuel, 0, 1) else 0
			fuelPctVal.Text = string.format("%d%%", math.floor(fuelFrac * 100 + 0.5))
			fuelFill.Size = UDim2.fromScale(fuelFrac, 1)
			if state.thrusterFiring then
				fuelFill.BackgroundColor3 = PALETTE.CRIMSON_BRIGHT
			elseif fuelFrac < 0.25 then
				fuelFill.BackgroundColor3 = PALETTE.CRIMSON
			else
				fuelFill.BackgroundColor3 = PALETTE.COBALT_BRIGHT
			end

			zoneLabel.Text = string.format("%s  •  %.1fx", string.upper(state.currentZoneName), state.zoneMultiplier)
			zoneLabel.TextColor3 = state.currentZoneColor
			zoneStroke.Color = state.currentZoneColor

			if state.combo > 0 then
				comboPill.Visible = true
				comboLabel.Text = string.format("FIESTA COMBO x%d  (+₱%s)", state.combo, formatNumber(state.collectedBarya))
			else
				comboPill.Visible = false
			end

			if state.inThermal then
				thermalBadge.Text = "▲ THERMAL UPDRAFT BOOST!"
				thermalBadge.TextColor3 = PALETTE.COBALT_BRIGHT
			elseif state.thrusterFiring then
				thermalBadge.Text = "🔥 KWITIS AFTERBURNER ACTIVE"
				thermalBadge.TextColor3 = PALETTE.CRIMSON_BRIGHT
			else
				thermalBadge.Text = string.format("GLIDING  •  EST. ₱%s", formatNumber(state.estimatedBarya))
				thermalBadge.TextColor3 = PALETTE.INK_MUTED
			end
		end,

		showToast = function(_self: FlightHUDController, message: string, accentColor: Color3?)
			toastSerial += 1
			local thisSerial = toastSerial
			local color = accentColor or PALETTE.GOLD
			toastLabel.Text = message
			toastLabel.TextColor3 = color
			toastStroke.Color = color
			toastLabel.Visible = true

			task.delay(2.2, function()
				if toastSerial == thisSerial then
					toastLabel.Visible = false
				end
			end)
		end,

		showResults = function(_self: FlightHUDController, state: FlightState, totalBaryaAfterRun: number)
			resSub.Text = string.format("PEAK ZONE: %s (%.1fx)", string.upper(state.bestZoneName), state.bestZoneMultiplier)
			resDistVal.Text = formatNumber(state.distance) .. "m"
			resAltVal.Text = formatNumber(state.maxAltitude) .. "m"
			resComboVal.Text = string.format("x%d (%d)", state.maxCombo, state.targetsHitCount)
			resBaryaVal.Text = "+₱" .. formatNumber(state.estimatedBarya)
			baryaValueLabel.Text = "₱ " .. formatNumber(totalBaryaAfterRun)
		end,

		setDrawerOpen = function(_self: FlightHUDController, isOpen: boolean)
			upgradeDrawer.Visible = isOpen
		end,

		onPrimaryAction = function(_self: FlightHUDController, callback: () -> ())
			primaryCallback = callback
		end,

		onRetry = function(_self: FlightHUDController, callback: () -> ())
			retryCallback = callback
		end,

		onThrusterHoldChanged = function(_self: FlightHUDController, callback: (boolean) -> ())
			thrusterHoldCallback = callback
		end,

		onUpgradeRequested = function(_self: FlightHUDController, callback: (UpgradeCategory) -> ())
			upgradeCallback = callback
		end,

		destroy = function(_self: FlightHUDController)
			screenGui:Destroy()
		end,
	}

	return controller
end

return FlightHUD
