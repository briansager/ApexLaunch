--!strict
--[=[
	FiestaClientInit.client.luau
	Single unambiguous client entrypoint under StarterPlayerScripts.
	Guards against duplicate execution using both ancestry and a LocalPlayer attribute
	before invoking FiestaController.start().
]=]

local Players = game:GetService("Players")

local localPlayer = Players.LocalPlayer
if not localPlayer or not script:IsDescendantOf(localPlayer) then
	return
end

if localPlayer:GetAttribute("FiestaClientBootInitialized") then
	return
end
localPlayer:SetAttribute("FiestaClientBootInitialized", true)

local function showBootErrorBanner(errorMessage: string)
	local playerGui = localPlayer:WaitForChild("PlayerGui")
	local existing = playerGui:FindFirstChild("FiestaClientBootErrorGui")
	if existing then
		existing:Destroy()
	end

	local errorGui = Instance.new("ScreenGui")
	errorGui.Name = "FiestaClientBootErrorGui"
	errorGui.ResetOnSpawn = false
	errorGui.IgnoreGuiInset = true
	errorGui.DisplayOrder = 1000
	errorGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling

	local banner = Instance.new("Frame")
	banner.Name = "ErrorBanner"
	banner.AnchorPoint = Vector2.new(0.5, 0)
	banner.Position = UDim2.new(0.5, 0, 0, 20)
	banner.Size = UDim2.new(0.9, 0, 0, 0)
	banner.AutomaticSize = Enum.AutomaticSize.Y
	banner.BackgroundColor3 = Color3.fromRGB(28, 16, 18)
	banner.BackgroundTransparency = 0.04
	banner.BorderSizePixel = 0
	banner.Parent = errorGui

	local sizeConstraint = Instance.new("UISizeConstraint")
	sizeConstraint.MaxSize = Vector2.new(760, 420)
	sizeConstraint.Parent = banner

	local bannerCorner = Instance.new("UICorner")
	bannerCorner.CornerRadius = UDim.new(0, 12)
	bannerCorner.Parent = banner

	local bannerStroke = Instance.new("UIStroke")
	bannerStroke.Color = Color3.fromRGB(239, 68, 68)
	bannerStroke.Thickness = 2
	bannerStroke.Parent = banner

	local bannerPadding = Instance.new("UIPadding")
	bannerPadding.PaddingTop = UDim.new(0, 14)
	bannerPadding.PaddingBottom = UDim.new(0, 14)
	bannerPadding.PaddingLeft = UDim.new(0, 16)
	bannerPadding.PaddingRight = UDim.new(0, 16)
	bannerPadding.Parent = banner

	local bannerLayout = Instance.new("UIListLayout")
	bannerLayout.SortOrder = Enum.SortOrder.LayoutOrder
	bannerLayout.Padding = UDim.new(0, 10)
	bannerLayout.Parent = banner

	local headerRow = Instance.new("Frame")
	headerRow.Name = "HeaderRow"
	headerRow.LayoutOrder = 1
	headerRow.Size = UDim2.new(1, 0, 0, 32)
	headerRow.BackgroundTransparency = 1
	headerRow.Parent = banner

	local headerLabel = Instance.new("TextLabel")
	headerLabel.Name = "HeaderLabel"
	headerLabel.Size = UDim2.new(1, -108, 1, 0)
	headerLabel.BackgroundTransparency = 1
	headerLabel.Font = Enum.Font.FredokaOne
	headerLabel.Text = "CLIENT STARTUP ERROR"
	headerLabel.TextColor3 = Color3.fromRGB(255, 110, 110)
	headerLabel.TextSize = 22
	headerLabel.TextXAlignment = Enum.TextXAlignment.Left
	headerLabel.TextYAlignment = Enum.TextYAlignment.Center
	headerLabel.Parent = headerRow

	local dismissButton = Instance.new("TextButton")
	dismissButton.Name = "DismissButton"
	dismissButton.AnchorPoint = Vector2.new(1, 0.5)
	dismissButton.Position = UDim2.new(1, 0, 0.5, 0)
	dismissButton.Size = UDim2.new(0, 96, 0, 28)
	dismissButton.BackgroundColor3 = Color3.fromRGB(185, 28, 28)
	dismissButton.AutoButtonColor = true
	dismissButton.BorderSizePixel = 0
	dismissButton.Font = Enum.Font.FredokaOne
	dismissButton.Text = "DISMISS"
	dismissButton.TextColor3 = Color3.fromRGB(255, 255, 255)
	dismissButton.TextSize = 15
	dismissButton.Parent = headerRow

	local dismissCorner = Instance.new("UICorner")
	dismissCorner.CornerRadius = UDim.new(0, 8)
	dismissCorner.Parent = dismissButton

	dismissButton.Activated:Connect(function()
		errorGui:Destroy()
	end)

	local messageScroll = Instance.new("ScrollingFrame")
	messageScroll.Name = "MessageScroll"
	messageScroll.LayoutOrder = 2
	messageScroll.Size = UDim2.new(1, 0, 0, 180)
	messageScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
	messageScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
	messageScroll.ScrollBarThickness = 6
	messageScroll.ScrollBarImageColor3 = Color3.fromRGB(239, 68, 68)
	messageScroll.BackgroundColor3 = Color3.fromRGB(17, 10, 12)
	messageScroll.BorderSizePixel = 0
	messageScroll.Parent = banner

	local scrollCorner = Instance.new("UICorner")
	scrollCorner.CornerRadius = UDim.new(0, 8)
	scrollCorner.Parent = messageScroll

	local scrollPadding = Instance.new("UIPadding")
	scrollPadding.PaddingTop = UDim.new(0, 10)
	scrollPadding.PaddingBottom = UDim.new(0, 10)
	scrollPadding.PaddingLeft = UDim.new(0, 10)
	scrollPadding.PaddingRight = UDim.new(0, 14)
	scrollPadding.Parent = messageScroll

	local messageLabel = Instance.new("TextLabel")
	messageLabel.Name = "ErrorMessage"
	messageLabel.Size = UDim2.new(1, 0, 0, 0)
	messageLabel.AutomaticSize = Enum.AutomaticSize.Y
	messageLabel.BackgroundTransparency = 1
	messageLabel.Font = Enum.Font.SourceSansBold
	messageLabel.RichText = false
	messageLabel.Text = errorMessage
	messageLabel.TextColor3 = Color3.fromRGB(248, 250, 252)
	messageLabel.TextSize = 15
	messageLabel.TextWrapped = true
	messageLabel.TextXAlignment = Enum.TextXAlignment.Left
	messageLabel.TextYAlignment = Enum.TextYAlignment.Top
	messageLabel.Parent = messageScroll

	errorGui.Parent = playerGui
end

local ok, err = xpcall(function()
	local FiestaController = require(script.Parent:WaitForChild("Controllers"):WaitForChild("FiestaController"))
	FiestaController.start()
end, debug.traceback)

if not ok then
	localPlayer:SetAttribute("FiestaClientBootInitialized", nil)
	local errorText = tostring(err)
	warn("[FiestaClientInit] Client startup failed:\n" .. errorText)
	showBootErrorBanner(errorText)
end
