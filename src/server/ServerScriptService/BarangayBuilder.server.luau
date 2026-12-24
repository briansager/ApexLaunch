--!strict
--[=[
	BarangayBuilder.server.luau
	Procedurally builds the Bigger, Bustling Living Barangay Fiesta Hub in Workspace.BarangayWorld:
	- Spacious Central Covered Basketball Court (92x92 apron, 68x48 painted court,
	  twin hoops, 8 steel truss pillars, open-air striped canopy, glowing string lanterns, bleachers)
	- Wide running river with animated current foam, sloped concrete dyke,
	  arched Barangay Footbridge with string lanterns, and opposite-bank scenic lookout
	- Classic Filipino houses & bahay na bato homes with festive front bunting,
	  colorful fiesta food market stalls/tables, electric posts with drooping wires,
	  parked tricycles, and Fiesta Stage ("MALIGAYANG FIESTA!")
	- Dense crisscrossing banderitas & 18 animated celebrating blocky NPCs
	- Sari-Sari Store booth + 4 physical 3D minigame booths with glowing Entry Pads
	- Creates ReplicatedStorage.Remotes (AwardBarya, BuyItem, SyncData)
]=]

local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerStorage = game:GetService("ServerStorage")
local Workspace = game:GetService("Workspace")

local GameConfig = require(ReplicatedStorage:WaitForChild("Config"):WaitForChild("GameConfig"))

-- Optional Studio Toolbox / Blender mesh template hook (ServerStorage.Templates)
local function tryCloneTemplate(templateName: string, targetCF: CFrame, parent: Instance): Instance?
	local templatesFolder = ServerStorage:FindFirstChild("Templates")
	if not templatesFolder then
		return nil
	end
	local template = templatesFolder:FindFirstChild(templateName)
	if not template then
		return nil
	end
	local clone = template:Clone()
	if clone:IsA("Model") then
		clone:PivotTo(targetCF)
		for _, desc in ipairs(clone:GetDescendants()) do
			if desc:IsA("BasePart") then
				desc.Anchored = true
			end
		end
	elseif clone:IsA("BasePart") then
		clone.CFrame = targetCF
		clone.Anchored = true
	end
	clone.Parent = parent
	return clone
end

local C = GameConfig.Colors

local BANDERITAS_COLORS = {
	C.FiestaRed,
	C.SunYellow,
	C.SkyBlue,
	C.LeafGreen,
	C.White,
}

type AnimatedNPC = {
	baseCF: CFrame,
	phase: number,
	hopHeight: number,
	waveSpeed: number,
	torso: Part,
	head: Part,
	leftArm: Part,
	rightArm: Part,
	leftLeg: Part,
	rightLeg: Part,
	hat: Part?,
}

type AnimatedFoam = {
	part: Part,
	baseX: number,
	z: number,
	y: number,
	speed: number,
	span: number,
}

type AnimatedRangeTarget = {
	model: Model,
	baseX: number,
	baseY: number,
	baseZ: number,
	bobPhase: number,
	moveSpeed: number,
	moveAmp: number,
	spinSpeed: number,
}

local animatedNPCs: { AnimatedNPC } = {}
local animatedFoamStrips: { AnimatedFoam } = {}
local animatedRangeTargets: { AnimatedRangeTarget } = {}
local heroPulseRing: Part? = nil
local showcaseMythicSipa: Part? = nil
local showcaseMythicRibbonA: Part? = nil
local showcaseMythicRibbonB: Part? = nil
local showcaseCelestialHalo: Part? = nil
local showcaseParolStar: Part? = nil
local showcaseMythicBaseCF = CFrame.identity
local showcaseCelestialBaseCF = CFrame.identity
local trainingTargetRing: Part? = nil
local animatedSummitRibbons: { { part: Part, baseCF: CFrame, phase: number } } = {}
local animatedPlanterFronds: { { part: Part, baseCF: CFrame, phase: number } } = {}

local function makePart(props: {
	name: string,
	size: Vector3,
	cframe: CFrame,
	color: Color3,
	material: Enum.Material?,
	topStuds: boolean?,
	transparency: number?,
	reflectance: number?,
	canCollide: boolean?,
	shape: Enum.PartType?,
	parent: Instance,
}): Part
	local part = Instance.new("Part")
	part.Name = props.name
	part.Size = props.size
	part.CFrame = props.cframe
	part.Color = props.color
	part.Material = props.material or Enum.Material.Plastic
	part.Transparency = props.transparency or 0
	if props.reflectance then
		part.Reflectance = props.reflectance
	end
	part.Anchored = true
	part.CanCollide = if props.canCollide ~= nil then props.canCollide else true
	part.TopSurface = if props.topStuds then Enum.SurfaceType.Studs else Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	if props.shape then
		part.Shape = props.shape
	end
	part.Parent = props.parent
	return part
end

local function createSignBillboard(
	parent: BasePart,
	titleText: string,
	subText: string,
	accentColor: Color3,
	offsetY: number,
	widthPx: number?,
	heightPx: number?,
	maxDistance: number?
)
	local billboard = Instance.new("BillboardGui")
	billboard.Name = "BoothSign"
	billboard.Size = UDim2.fromOffset(widthPx or 180, heightPx or 46)
	billboard.StudsOffset = Vector3.new(0, offsetY, 0)
	billboard.AlwaysOnTop = false
	billboard.MaxDistance = math.min(maxDistance or 42, 42)
	billboard.Parent = parent

	local card = Instance.new("Frame")
	card.Size = UDim2.fromScale(1, 1)
	card.BackgroundColor3 = accentColor
	card.BorderSizePixel = 0
	card.Parent = billboard

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 10)
	corner.Parent = card

	local stroke = Instance.new("UIStroke")
	stroke.Color = C.DarkOutline
	stroke.Thickness = 2.5
	stroke.Parent = card

	local title = Instance.new("TextLabel")
	title.BackgroundTransparency = 1
	title.Position = UDim2.new(0, 6, 0, 3)
	title.Size = UDim2.new(1, -12, 0, 22)
	title.Font = Enum.Font.FredokaOne
	title.Text = titleText
	title.TextColor3 = C.White
	title.TextStrokeColor3 = C.DarkOutline
	title.TextStrokeTransparency = 0
	title.TextScaled = true
	title.Parent = card

	local sub = Instance.new("TextLabel")
	sub.BackgroundTransparency = 1
	sub.Position = UDim2.new(0, 6, 0, 25)
	sub.Size = UDim2.new(1, -12, 0, 16)
	sub.Font = Enum.Font.Cartoon
	sub.Text = subText
	sub.TextColor3 = C.Cream
	sub.TextStrokeColor3 = C.DarkOutline
	sub.TextStrokeTransparency = 0.2
	sub.TextScaled = true
	sub.Parent = card
end

local function createFasciaSurfaceGui(
	parent: BasePart,
	face: Enum.NormalId,
	titleText: string,
	subText: string?,
	bgColor: Color3
)
	local surfaceGui = Instance.new("SurfaceGui")
	surfaceGui.Name = "FasciaSign"
	surfaceGui.Face = face
	surfaceGui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	surfaceGui.PixelsPerStud = 42
	surfaceGui.Parent = parent

	local bg = Instance.new("Frame")
	bg.Size = UDim2.fromScale(1, 1)
	bg.BackgroundColor3 = bgColor
	bg.BorderSizePixel = 0
	bg.Parent = surfaceGui

	local stroke = Instance.new("UIStroke")
	stroke.Color = C.DarkOutline
	stroke.Thickness = 6
	stroke.Parent = bg

	local title = Instance.new("TextLabel")
	title.BackgroundTransparency = 1
	title.Position = UDim2.fromScale(0.04, if subText then 0.08 else 0.14)
	title.Size = UDim2.fromScale(0.92, if subText then 0.56 else 0.72)
	title.Font = Enum.Font.FredokaOne
	title.Text = titleText
	title.TextColor3 = C.White
	title.TextStrokeColor3 = C.DarkOutline
	title.TextStrokeTransparency = 0
	title.TextScaled = true
	title.Parent = bg

	if subText then
		local sub = Instance.new("TextLabel")
		sub.BackgroundTransparency = 1
		sub.Position = UDim2.fromScale(0.06, 0.64)
		sub.Size = UDim2.fromScale(0.88, 0.28)
		sub.Font = Enum.Font.Cartoon
		sub.Text = subText
		sub.TextColor3 = C.Cream
		sub.TextStrokeColor3 = C.DarkOutline
		sub.TextStrokeTransparency = 0.18
		sub.TextScaled = true
		sub.Parent = bg
	end
end

local function buildBanderitasString(parent: Instance, startPos: Vector3, endPos: Vector3, flagCount: number, sagAmount: number?)
	local dir = endPos - startPos
	local length = dir.Magnitude
	if length < 2 then
		return
	end

	local sagMax = sagAmount or 2.2
	local ropeSegments = math.max(3, math.floor(length / 12))
	for s = 0, ropeSegments - 1 do
		local t0 = s / ropeSegments
		local t1 = (s + 1) / ropeSegments
		local p0 = startPos:Lerp(endPos, t0) - Vector3.new(0, math.sin(t0 * math.pi) * sagMax, 0)
		local p1 = startPos:Lerp(endPos, t1) - Vector3.new(0, math.sin(t1 * math.pi) * sagMax, 0)
		local segLen = (p1 - p0).Magnitude
		if segLen > 0.1 then
			makePart({
				name = "RopeSeg",
				size = Vector3.new(0.14, 0.14, segLen),
				cframe = CFrame.lookAt((p0 + p1) * 0.5, p1),
				color = C.Cream,
				material = Enum.Material.SmoothPlastic,
				canCollide = false,
				parent = parent,
			})
		end
	end

	for i = 1, flagCount do
		local t = i / (flagCount + 1)
		local sag = math.sin(t * math.pi) * sagMax
		local pos = startPos:Lerp(endPos, t) - Vector3.new(0, sag + 0.95, 0)
		local color = BANDERITAS_COLORS[((i - 1) % #BANDERITAS_COLORS) + 1]

		local flag = Instance.new("WedgePart")
		flag.Name = "Flag_" .. tostring(i)
		flag.Size = Vector3.new(0.2, 2.1, 1.9)
		flag.Color = color
		flag.Material = Enum.Material.SmoothPlastic
		flag.Anchored = true
		flag.CanCollide = false
		flag.CFrame = CFrame.lookAt(pos, pos + dir.Unit) * CFrame.Angles(math.pi, 0, 0)
		flag.Parent = parent
	end
end

local function buildStringLanterns(parent: Instance, startPos: Vector3, endPos: Vector3, lanternCount: number, sagAmount: number?)
	local sagMax = sagAmount or 1.4
	for i = 1, lanternCount do
		local t = i / (lanternCount + 1)
		local sag = math.sin(t * math.pi) * sagMax
		local pos = startPos:Lerp(endPos, t) - Vector3.new(0, sag, 0)
		local color = if i % 3 == 0 then C.FiestaRed elseif i % 3 == 1 then Color3.fromRGB(255, 224, 168) else C.SkyBlue
		makePart({
			name = "StringLantern_" .. tostring(i),
			size = Vector3.new(1.35, 1.35, 1.35),
			cframe = CFrame.new(pos),
			color = color,
			material = Enum.Material.SmoothPlastic,
			shape = Enum.PartType.Ball,
			canCollide = false,
			parent = parent,
		})
	end
end

local function buildDroopingWire(parent: Instance, startPos: Vector3, endPos: Vector3, sagAmount: number)
	local segments = 6
	for s = 0, segments - 1 do
		local t0 = s / segments
		local t1 = (s + 1) / segments
		local p0 = startPos:Lerp(endPos, t0) - Vector3.new(0, math.sin(t0 * math.pi) * sagAmount, 0)
		local p1 = startPos:Lerp(endPos, t1) - Vector3.new(0, math.sin(t1 * math.pi) * sagAmount, 0)
		local segLen = (p1 - p0).Magnitude
		if segLen > 0.1 then
			makePart({
				name = "WireSeg",
				size = Vector3.new(0.14, 0.14, segLen),
				cframe = CFrame.lookAt((p0 + p1) * 0.5, p1),
				color = C.DarkOutline,
				material = Enum.Material.SmoothPlastic,
				canCollide = false,
				parent = parent,
			})
		end
	end
end

local function buildPathChevrons(parent: Instance, startPos: Vector3, endPos: Vector3, color: Color3, chevronCount: number)
	local flatStart = Vector3.new(startPos.X, 2.34, startPos.Z)
	local flatEnd = Vector3.new(endPos.X, 2.34, endPos.Z)
	local delta = flatEnd - flatStart
	local dist = delta.Magnitude
	if dist < 8 then
		return
	end
	local dir = delta.Unit

	-- Subtle thin glowing guide strip along the floor
	makePart({
		name = "BreadcrumbStrip",
		size = Vector3.new(0.45, 0.05, dist - 10),
		cframe = CFrame.lookAt((flatStart + flatEnd) * 0.5, flatEnd),
		color = color,
		material = Enum.Material.Neon,
		transparency = 0.62,
		canCollide = false,
		parent = parent,
	})

	-- Crisp glowing floor chevrons pointing toward the target pad
	for i = 1, chevronCount do
		local t = (i / (chevronCount + 1)) * 0.72 + 0.14
		local pos = flatStart:Lerp(flatEnd, t)
		local baseCF = CFrame.lookAt(pos, pos + dir)
		makePart({
			name = "BreadcrumbChevronL_" .. tostring(i),
			size = Vector3.new(0.32, 0.06, 2.0),
			cframe = baseCF * CFrame.new(-0.62, 0.02, 0) * CFrame.Angles(0, math.rad(-38), 0),
			color = color,
			material = Enum.Material.Neon,
			transparency = 0.28,
			canCollide = false,
			parent = parent,
		})
		makePart({
			name = "BreadcrumbChevronR_" .. tostring(i),
			size = Vector3.new(0.32, 0.06, 2.0),
			cframe = baseCF * CFrame.new(0.62, 0.02, 0) * CFrame.Angles(0, math.rad(38), 0),
			color = color,
			material = Enum.Material.Neon,
			transparency = 0.28,
			canCollide = false,
			parent = parent,
		})
	end
end

local function buildBoothBeacon(parent: Instance, basePos: Vector3, color: Color3, startY: number?)
	local y0 = startY or 6
	local beamH = 68
	-- Soft translucent outer vertical light pillar
	makePart({
		name = "BoothBeaconOuter",
		size = Vector3.new(beamH, 3.6, 3.6),
		cframe = CFrame.new(basePos.X, y0 + beamH * 0.5, basePos.Z) * CFrame.Angles(0, 0, math.pi / 2),
		color = color,
		material = Enum.Material.Neon,
		transparency = 0.84,
		shape = Enum.PartType.Cylinder,
		canCollide = false,
		parent = parent,
	})
	-- Subtle bright inner core beam
	makePart({
		name = "BoothBeaconCore",
		size = Vector3.new(beamH, 1.1, 1.1),
		cframe = CFrame.new(basePos.X, y0 + beamH * 0.5, basePos.Z) * CFrame.Angles(0, 0, math.pi / 2),
		color = color,
		material = Enum.Material.Neon,
		transparency = 0.68,
		shape = Enum.PartType.Cylinder,
		canCollide = false,
		parent = parent,
	})
end

local function createEntryPad(
	parent: Instance,
	name: string,
	pos: Vector3,
	color: Color3,
	labelTitle: string,
	labelSub: string,
	padCFrame: CFrame?,
	skipBillboard: boolean?
): Part
	local baseCF = padCFrame or CFrame.new(pos)
	local pad = makePart({
		name = name,
		size = Vector3.new(9.5, 0.7, 9.5),
		cframe = baseCF,
		color = color,
		material = Enum.Material.Neon,
		parent = parent,
	})

	makePart({
		name = name .. "_Inner",
		size = Vector3.new(7.8, 0.2, 7.8),
		cframe = baseCF * CFrame.new(0, 0.36, 0),
		color = C.Cream,
		material = Enum.Material.Plastic,
		topStuds = true,
		canCollide = false,
		parent = parent,
	})

	if not skipBillboard then
		createSignBillboard(pad, labelTitle, labelSub, color, 4.6, 180, 46, 42)
	end
	return pad
end

local function buildOverheadSignArch(
	parent: Instance,
	archName: string,
	archCF: CFrame,
	spanWidth: number,
	signHeightAboveFloor: number,
	titleText: string,
	subText: string,
	accentColor: Color3
): Part
	local halfSpan = spanWidth * 0.5
	local postHeight = signHeightAboveFloor + 0.6
	for _, side in ipairs({ -1, 1 }) do
		makePart({
			name = archName .. (if side < 0 then "_PostL" else "_PostR"),
			size = Vector3.new(1.1, postHeight, 1.1),
			cframe = archCF * CFrame.new(side * halfSpan, postHeight * 0.5, 0),
			color = C.WarmWood,
			material = Enum.Material.Wood,
			parent = parent,
		})
		makePart({
			name = archName .. (if side < 0 then "_LanternL" else "_LanternR"),
			size = Vector3.new(1.6, 1.6, 1.6),
			cframe = archCF * CFrame.new(side * halfSpan, postHeight + 0.8, 0),
			color = Color3.fromRGB(255, 224, 168),
			material = Enum.Material.SmoothPlastic,
			shape = Enum.PartType.Ball,
			canCollide = false,
			parent = parent,
		})
		makePart({
			name = archName .. (if side < 0 then "_LanternCapL" else "_LanternCapR"),
			size = Vector3.new(0.28, 1.85, 1.85),
			cframe = archCF * CFrame.new(side * halfSpan, postHeight + 1.55, 0) * CFrame.Angles(0, 0, math.pi / 2),
			color = C.DarkOutline,
			material = Enum.Material.Metal,
			shape = Enum.PartType.Cylinder,
			canCollide = false,
			parent = parent,
		})
	end
	makePart({
		name = archName .. "_Crossbeam",
		size = Vector3.new(spanWidth + 1.8, 1.1, 1.1),
		cframe = archCF * CFrame.new(0, signHeightAboveFloor - 1.5, 0),
		color = C.WarmWood,
		material = Enum.Material.Wood,
		canCollide = false,
		parent = parent,
	})
	local signBoard = makePart({
		name = archName .. "_SignBoard",
		size = Vector3.new(math.min(spanWidth - 0.8, 16.0), 2.8, 0.5),
		cframe = archCF * CFrame.new(0, signHeightAboveFloor, 0),
		color = accentColor,
		material = Enum.Material.SmoothPlastic,
		canCollide = false,
		parent = parent,
	})
	createFasciaSurfaceGui(signBoard, Enum.NormalId.Front, titleText, subText, accentColor)
	createFasciaSurfaceGui(signBoard, Enum.NormalId.Back, titleText, subText, accentColor)
	return signBoard
end

local function buildLayeredCurbTrim(
	parent: Instance,
	namePrefix: string,
	startPos: Vector3,
	endPos: Vector3,
	stoneColor: Color3?,
	woodColor: Color3?
)
	local delta = endPos - startPos
	local span = delta.Magnitude
	if span < 1.5 then
		return
	end
	local mid = (startPos + endPos) * 0.5
	local lookCF = CFrame.lookAt(mid, endPos)
	local baseStone = stoneColor or Color3.fromRGB(186, 180, 168)
	local capWood = woodColor or C.WarmWood

	-- Lower cobblestone plinth curb
	makePart({
		name = namePrefix .. "_StoneBase",
		size = Vector3.new(1.15, 0.56, span),
		cframe = lookCF * CFrame.new(0, 0.28, 0),
		color = baseStone,
		material = Enum.Material.Cobblestone,
		parent = parent,
	})
	-- Upper inset warm wood architectural cap
	makePart({
		name = namePrefix .. "_WoodCap",
		size = Vector3.new(0.76, 0.24, span + 0.12),
		cframe = lookCF * CFrame.new(0, 0.66, 0),
		color = capWood,
		material = Enum.Material.Wood,
		parent = parent,
	})
	-- Crisp end-cap stone bollards framing each curb run
	for idx, endPt in ipairs({ startPos, endPos }) do
		makePart({
			name = namePrefix .. "_EndCap_" .. tostring(idx),
			size = Vector3.new(1.38, 0.96, 1.38),
			cframe = CFrame.new(endPt.X, endPt.Y + 0.48, endPt.Z),
			color = Color3.fromRGB(214, 208, 196),
			material = Enum.Material.Cobblestone,
			parent = parent,
		})
	end
end

local function buildBambooPlanterBox(parent: Instance, name: string, originCF: CFrame, phaseOffset: number)
	local planter = Instance.new("Model")
	planter.Name = name
	planter.Parent = parent

	-- Layered stone plinth + warm bamboo slat box + rich soil bed
	local base = makePart({
		name = "PlanterStonePlinth",
		size = Vector3.new(4.6, 0.55, 4.6),
		cframe = originCF * CFrame.new(0, 0.28, 0),
		color = Color3.fromRGB(192, 186, 174),
		material = Enum.Material.Cobblestone,
		parent = planter,
	})
	planter.PrimaryPart = base

	makePart({
		name = "PlanterBoxBody",
		size = Vector3.new(4.0, 1.45, 4.0),
		cframe = originCF * CFrame.new(0, 1.25, 0),
		color = C.Bamboo,
		material = Enum.Material.Wood,
		parent = planter,
	})
	makePart({
		name = "PlanterRimTrim",
		size = Vector3.new(4.35, 0.28, 4.35),
		cframe = originCF * CFrame.new(0, 2.04, 0),
		color = C.WarmWood,
		material = Enum.Material.Wood,
		parent = planter,
	})
	makePart({
		name = "PlanterSoil",
		size = Vector3.new(3.55, 0.26, 3.55),
		cframe = originCF * CFrame.new(0, 2.02, 0),
		color = Color3.fromRGB(92, 66, 44),
		material = Enum.Material.Slate,
		canCollide = false,
		parent = planter,
	})

	-- 4 vertical bamboo corner posts
	for _, cx in ipairs({ -1.98, 1.98 }) do
		for _, cz in ipairs({ -1.98, 1.98 }) do
			makePart({
				name = "BambooCornerPost",
				size = Vector3.new(2.15, 0.42, 0.42),
				cframe = originCF * CFrame.new(cx, 1.35, cz) * CFrame.Angles(0, 0, math.pi / 2),
				color = Color3.fromRGB(162, 126, 68),
				material = Enum.Material.Wood,
				shape = Enum.PartType.Cylinder,
				canCollide = false,
				parent = planter,
			})
		end
	end

	-- 3 slender bamboo culm stalks rising from the planter
	local stalkSpecs = {
		{ x = -0.55, z = -0.35, h = 4.6, tiltX = -5, tiltZ = 4 },
		{ x = 0.52, z = -0.25, h = 5.4, tiltX = 4, tiltZ = -5 },
		{ x = 0.0, z = 0.55, h = 4.2, tiltX = 6, tiltZ = 3 },
	}
	for sIdx, stalk in ipairs(stalkSpecs) do
		makePart({
			name = "BambooStalk_" .. tostring(sIdx),
			size = Vector3.new(stalk.h, 0.34, 0.34),
			cframe = originCF
				* CFrame.new(stalk.x, 2.0 + stalk.h * 0.5, stalk.z)
				* CFrame.Angles(math.rad(stalk.tiltX), 0, math.pi / 2 + math.rad(stalk.tiltZ)),
			color = Color3.fromRGB(116, 178, 72),
			material = Enum.Material.SmoothPlastic,
			shape = Enum.PartType.Cylinder,
			canCollide = false,
			parent = planter,
		})
	end

	-- Stylized tropical swaying frond cluster
	local frondColors = {
		Color3.fromRGB(62, 168, 74),
		Color3.fromRGB(84, 194, 82),
		Color3.fromRGB(48, 148, 68),
	}
	for fIdx = 1, 5 do
		local yaw = math.rad((fIdx - 1) * 72 + 18)
		local pitch = math.rad(34 + (fIdx % 2) * 10)
		local frondCF = originCF
			* CFrame.new(0, 5.45 + (fIdx % 2) * 0.45, 0)
			* CFrame.Angles(0, yaw, 0)
			* CFrame.Angles(pitch, 0, 0)
			* CFrame.new(0, 0, 1.35)
		local frond = makePart({
			name = "PlanterFrond_" .. tostring(fIdx),
			size = Vector3.new(0.95, 0.14, 2.75),
			cframe = frondCF,
			color = frondColors[((fIdx - 1) % #frondColors) + 1],
			material = Enum.Material.SmoothPlastic,
			canCollide = false,
			parent = planter,
		})
		frond:SetAttribute("SwayingFrond", true)
		table.insert(animatedPlanterFronds, {
			part = frond,
			baseCF = frondCF,
			phase = phaseOffset + fIdx * 0.85,
		})
	end
end

local function buildEaveParolLantern(
	parent: Instance,
	name: string,
	centerPos: Vector3,
	accentColor: Color3,
	scale: number?,
	facingYaw: number?
)
	local s = scale or 1.0
	local yaw = facingYaw or 0
	local pCF = CFrame.new(centerPos) * CFrame.Angles(0, yaw, 0)
	local starSize = 2.05 * s

	-- Short suspension cord connecting to the eave beam above
	makePart({
		name = name .. "_Cord",
		size = Vector3.new(0.14, 1.85, 0.14),
		cframe = pCF * CFrame.new(0, starSize * 0.72 + 0.8, 0),
		color = C.Cream,
		material = Enum.Material.SmoothPlastic,
		canCollide = false,
		parent = parent,
	})
	-- Bamboo outer ring hoop
	makePart({
		name = name .. "_BambooRim",
		size = Vector3.new(0.22, starSize * 1.44, starSize * 1.44),
		cframe = pCF * CFrame.Angles(0, math.pi / 2, 0),
		color = C.WarmWood,
		material = Enum.Material.Wood,
		shape = Enum.PartType.Cylinder,
		canCollide = false,
		parent = parent,
	})
	-- Warm cream lantern backing disc
	makePart({
		name = name .. "_Halo",
		size = Vector3.new(0.26, starSize * 1.24, starSize * 1.24),
		cframe = pCF * CFrame.Angles(0, math.pi / 2, 0),
		color = Color3.fromRGB(255, 226, 172),
		material = Enum.Material.SmoothPlastic,
		shape = Enum.PartType.Cylinder,
		canCollide = false,
		parent = parent,
	})
	-- 8-point Filipino Parol star (two overlapping rotated squares)
	makePart({
		name = name .. "_StarA",
		size = Vector3.new(starSize, starSize, 0.36),
		cframe = pCF * CFrame.Angles(0, 0, math.rad(45)),
		color = accentColor,
		material = Enum.Material.SmoothPlastic,
		canCollide = false,
		parent = parent,
	})
	makePart({
		name = name .. "_StarB",
		size = Vector3.new(starSize * 0.86, starSize * 0.86, 0.42),
		cframe = pCF,
		color = Color3.fromRGB(255, 238, 198),
		material = Enum.Material.SmoothPlastic,
		canCollide = false,
		parent = parent,
	})
	-- Soft warm glowing core + gentle PointLight
	local core = makePart({
		name = name .. "_GlowCore",
		size = Vector3.new(0.50, starSize * 0.44, starSize * 0.44),
		cframe = pCF * CFrame.Angles(0, math.pi / 2, 0),
		color = Color3.fromRGB(255, 222, 146),
		material = Enum.Material.Neon,
		shape = Enum.PartType.Cylinder,
		canCollide = false,
		parent = parent,
	})
	local light = Instance.new("PointLight")
	light.Name = "ParolWarmGlow"
	light.Color = Color3.fromRGB(255, 214, 148)
	light.Brightness = 0.55
	light.Range = 16
	light.Parent = core

	-- Twin festive hanging tassels beneath the Parol
	for tIdx, tx in ipairs({ -0.44 * s, 0.44 * s }) do
		makePart({
			name = name .. "_Tassel_" .. tostring(tIdx),
			size = Vector3.new(0.16, 1.25 * s, 0.16),
			cframe = pCF * CFrame.new(tx, -starSize * 0.88, 0),
			color = accentColor,
			material = Enum.Material.SmoothPlastic,
			canCollide = false,
			parent = parent,
		})
	end
end

local function buildCourtApronTrimsAndPlanters(plazaFolder: Folder)
	local trimFolder = Instance.new("Folder")
	trimFolder.Name = "CourtApronTrimAndPlanters"
	trimFolder.Parent = plazaFolder

	-- Layered stone/wood curb trims framing all 4 corner wings of the 92x92 Covered Court apron (open 28-stud cardinal entries)
	local curbEdges = {
		{ name = "CourtCurbNW", a = Vector3.new(-46.2, 2.0, -46.2), b = Vector3.new(-15.0, 2.0, -46.2) },
		{ name = "CourtCurbNE", a = Vector3.new(15.0, 2.0, -46.2), b = Vector3.new(46.2, 2.0, -46.2) },
		{ name = "CourtCurbSW", a = Vector3.new(-46.2, 2.0, 46.2), b = Vector3.new(-15.0, 2.0, 46.2) },
		{ name = "CourtCurbSE", a = Vector3.new(15.0, 2.0, 46.2), b = Vector3.new(46.2, 2.0, 46.2) },
		{ name = "CourtCurbWN", a = Vector3.new(-46.2, 2.0, -46.2), b = Vector3.new(-46.2, 2.0, -15.0) },
		{ name = "CourtCurbWS", a = Vector3.new(-46.2, 2.0, 15.0), b = Vector3.new(-46.2, 2.0, 46.2) },
		{ name = "CourtCurbEN", a = Vector3.new(46.2, 2.0, -46.2), b = Vector3.new(46.2, 2.0, -15.0) },
		{ name = "CourtCurbES", a = Vector3.new(46.2, 2.0, 15.0), b = Vector3.new(46.2, 2.0, 46.2) },
	}
	for _, edge in ipairs(curbEdges) do
		buildLayeredCurbTrim(trimFolder, edge.name, edge.a, edge.b)
	end

	-- Bamboo planter boxes with swaying frond clusters at the 4 court corners & flanking N/S entries
	local planterPositions = {
		{ name = "CourtPlanter_NW", pos = Vector3.new(-43.2, 2.0, -43.2), phase = 0.0 },
		{ name = "CourtPlanter_NE", pos = Vector3.new(43.2, 2.0, -43.2), phase = 1.1 },
		{ name = "CourtPlanter_SW", pos = Vector3.new(-43.2, 2.0, 43.2), phase = 2.2 },
		{ name = "CourtPlanter_SE", pos = Vector3.new(43.2, 2.0, 43.2), phase = 3.3 },
		{ name = "CourtEntryPlanter_NW", pos = Vector3.new(-18.5, 2.0, -43.2), phase = 0.7 },
		{ name = "CourtEntryPlanter_NE", pos = Vector3.new(18.5, 2.0, -43.2), phase = 1.8 },
		{ name = "CourtEntryPlanter_SW", pos = Vector3.new(-18.5, 2.0, 43.2), phase = 2.9 },
		{ name = "CourtEntryPlanter_SE", pos = Vector3.new(18.5, 2.0, 43.2), phase = 4.0 },
	}
	for _, p in ipairs(planterPositions) do
		buildBambooPlanterBox(trimFolder, p.name, CFrame.new(p.pos), p.phase)
	end
end

-- ============================================================================
-- 1. SPACIOUS CENTRAL COVERED BASKETBALL COURT (MAIN ARENA) & STREETS
-- ============================================================================
local function buildBasketballHoop(parent: Instance, basePos: Vector3, facingDirX: number)
	local postX = basePos.X - facingDirX * 2.4
	makePart({
		name = "HoopPost",
		size = Vector3.new(1.2, 14.5, 1.2),
		cframe = CFrame.new(postX, 9.25, basePos.Z),
		color = C.CourtBlue,
		material = Enum.Material.Metal,
		parent = parent,
	})
	makePart({
		name = "HoopArm",
		size = Vector3.new(3.0, 0.9, 0.9),
		cframe = CFrame.new(postX + facingDirX * 1.3, 14.4, basePos.Z),
		color = C.CourtBlue,
		material = Enum.Material.Metal,
		parent = parent,
	})
	local boardX = basePos.X + facingDirX * 0.2
	makePart({
		name = "BackboardFrame",
		size = Vector3.new(0.35, 5.4, 8.2),
		cframe = CFrame.new(boardX, 14.8, basePos.Z),
		color = C.White,
		material = Enum.Material.SmoothPlastic,
		transparency = 0.2,
		parent = parent,
	})
	makePart({
		name = "BackboardShooterBox",
		size = Vector3.new(0.42, 2.1, 2.9),
		cframe = CFrame.new(boardX + facingDirX * 0.04, 14.0, basePos.Z),
		color = C.FiestaRed,
		material = Enum.Material.SmoothPlastic,
		canCollide = false,
		parent = parent,
	})
	local rimX = boardX + facingDirX * 1.55
	makePart({
		name = "HoopRim",
		size = Vector3.new(0.28, 2.6, 2.6),
		cframe = CFrame.new(rimX, 12.8, basePos.Z) * CFrame.Angles(0, 0, math.pi / 2),
		color = Color3.fromRGB(249, 115, 22),
		material = Enum.Material.Metal,
		shape = Enum.PartType.Cylinder,
		canCollide = false,
		parent = parent,
	})
	makePart({
		name = "HoopNet",
		size = Vector3.new(1.6, 2.0, 2.0),
		cframe = CFrame.new(rimX, 11.9, basePos.Z) * CFrame.Angles(0, 0, math.pi / 2),
		color = C.White,
		material = Enum.Material.SmoothPlastic,
		transparency = 0.35,
		shape = Enum.PartType.Cylinder,
		canCollide = false,
		parent = parent,
	})
end

local function buildWoodenBleachers(parent: Instance, centerPos: Vector3, lengthX: number, facingDirZ: number)
	local tiers = 3
	for t = 1, tiers do
		local y = 2.0 + t * 1.45
		local z = centerPos.Z - facingDirZ * ((t - 1) * 2.2)
		makePart({
			name = "BleacherPlank_" .. tostring(t),
			size = Vector3.new(lengthX, 0.55, 2.0),
			cframe = CFrame.new(centerPos.X, y, z),
			color = if t % 2 == 1 then C.WarmWood else Color3.fromRGB(204, 146, 82),
			material = Enum.Material.WoodPlanks,
			parent = parent,
		})
		for _, xOff in ipairs({ -lengthX * 0.42, 0, lengthX * 0.42 }) do
			makePart({
				name = "BleacherSupport",
				size = Vector3.new(0.6, y - 2.0, 0.6),
				cframe = CFrame.new(centerPos.X + xOff, 2.0 + (y - 2.0) * 0.5, z),
				color = C.CourtBlue,
				material = Enum.Material.Metal,
				parent = parent,
			})
		end
	end
end

local function buildCoveredCourtAndGround(root: Folder)
	local plazaFolder = Instance.new("Folder")
	plazaFolder.Name = "Plaza"
	plazaFolder.Parent = root

	-- Expanded 1,000x1,000 world grass plane (South of river dyke Z = -102 down to Z = +500, X = -500..+500)
	makePart({
		name = "BarangayGrassBase",
		size = Vector3.new(GameConfig.Environment.WorldSize.X, 4, 602),
		cframe = CFrame.new(0, 0, 199),
		color = Color3.fromRGB(91, 189, 76),
		material = Enum.Material.Plastic,
		topStuds = true,
		parent = plazaFolder,
	})

	-- Wide perimeter barangay concrete roads framing the expanded plaza cleanly (clear of 76x84 lots at Z=84..384)
	local roadColor = Color3.fromRGB(168, 168, 164)
	makePart({
		name = "BarangayRoadNorth",
		size = Vector3.new(330, 0.25, 10),
		cframe = CFrame.new(0, 2.02, -94),
		color = roadColor,
		material = Enum.Material.Concrete,
		parent = plazaFolder,
	})
	makePart({
		name = "BarangayRoadSouth",
		size = Vector3.new(330, 0.25, 12),
		cframe = CFrame.new(0, 2.02, 72),
		color = roadColor,
		material = Enum.Material.Concrete,
		parent = plazaFolder,
	})
	for _, xRoad in ipairs({ -160, 160 }) do
		makePart({
			name = "BarangayRoadSide",
			size = Vector3.new(12, 0.25, 176),
			cframe = CFrame.new(xRoad, 2.02, -11),
			color = roadColor,
			material = Enum.Material.Concrete,
			parent = plazaFolder,
		})
	end

	-- Outer concrete apron of the Covered Court (92 x 92)
	makePart({
		name = "CoveredCourtFloor",
		size = GameConfig.Environment.CourtOuterSize,
		cframe = CFrame.new(0, 2.0, 0),
		color = Color3.fromRGB(52, 134, 122),
		material = Enum.Material.Concrete,
		parent = plazaFolder,
	})

	-- Inner basketball playing floor (68 x 48 painted concrete)
	local playW = GameConfig.Environment.CourtPlaySize.X -- 68
	local playD = GameConfig.Environment.CourtPlaySize.Z -- 48
	makePart({
		name = "BasketballPlaySurface",
		size = Vector3.new(playW, 0.56, playD),
		cframe = CFrame.new(0, 2.03, 0),
		color = C.CourtConcrete,
		material = Enum.Material.Concrete,
		parent = plazaFolder,
	})

	-- Crisp white court lines
	local lineY = 2.32
	local lineThick = 0.5
	makePart({
		name = "CourtLineN",
		size = Vector3.new(playW + lineThick, 0.06, lineThick),
		cframe = CFrame.new(0, lineY, -playD * 0.5),
		color = C.White,
		material = Enum.Material.SmoothPlastic,
		canCollide = false,
		parent = plazaFolder,
	})
	makePart({
		name = "CourtLineS",
		size = Vector3.new(playW + lineThick, 0.06, lineThick),
		cframe = CFrame.new(0, lineY, playD * 0.5),
		color = C.White,
		material = Enum.Material.SmoothPlastic,
		canCollide = false,
		parent = plazaFolder,
	})
	makePart({
		name = "CourtLineE",
		size = Vector3.new(lineThick, 0.06, playD),
		cframe = CFrame.new(playW * 0.5, lineY, 0),
		color = C.White,
		material = Enum.Material.SmoothPlastic,
		canCollide = false,
		parent = plazaFolder,
	})
	makePart({
		name = "CourtLineW",
		size = Vector3.new(lineThick, 0.06, playD),
		cframe = CFrame.new(-playW * 0.5, lineY, 0),
		color = C.White,
		material = Enum.Material.SmoothPlastic,
		canCollide = false,
		parent = plazaFolder,
	})
	makePart({
		name = "HalfCourtLine",
		size = Vector3.new(lineThick, 0.06, playD),
		cframe = CFrame.new(0, lineY, 0),
		color = C.White,
		material = Enum.Material.SmoothPlastic,
		canCollide = false,
		parent = plazaFolder,
	})

	-- Center circle
	makePart({
		name = "CenterCircleOuter",
		size = Vector3.new(0.08, 17.0, 17.0),
		cframe = CFrame.new(0, 2.31, 0) * CFrame.Angles(0, 0, math.pi / 2),
		color = C.White,
		material = Enum.Material.SmoothPlastic,
		shape = Enum.PartType.Cylinder,
		canCollide = false,
		parent = plazaFolder,
	})
	makePart({
		name = "CenterCircleBlue",
		size = Vector3.new(0.10, 15.8, 15.8),
		cframe = CFrame.new(0, 2.315, 0) * CFrame.Angles(0, 0, math.pi / 2),
		color = C.CourtBlue,
		material = Enum.Material.SmoothPlastic,
		shape = Enum.PartType.Cylinder,
		canCollide = false,
		parent = plazaFolder,
	})
	makePart({
		name = "SunMedallion",
		size = Vector3.new(0.12, 9.2, 9.2),
		cframe = CFrame.new(0, 2.32, 0) * CFrame.Angles(0, 0, math.pi / 2),
		color = C.SunYellow,
		material = Enum.Material.SmoothPlastic,
		shape = Enum.PartType.Cylinder,
		canCollide = false,
		parent = plazaFolder,
	})

	-- Painted Keys + Free-throw circles + 3-point arcs
	for _, side in ipairs({ -1, 1 }) do
		local keyColor = if side == -1 then C.FiestaRed else C.CourtBlue
		local keyCenterX = side * (playW * 0.5 - 6.5)
		makePart({
			name = "PaintedKey_" .. tostring(side),
			size = Vector3.new(13, 0.08, 14),
			cframe = CFrame.new(keyCenterX, 2.31, 0),
			color = keyColor,
			material = Enum.Material.SmoothPlastic,
			canCollide = false,
			parent = plazaFolder,
		})
		local ftX = side * (playW * 0.5 - 13)
		makePart({
			name = "FreeThrowCircle_" .. tostring(side),
			size = Vector3.new(0.08, 11.5, 11.5),
			cframe = CFrame.new(ftX, 2.305, 0) * CFrame.Angles(0, 0, math.pi / 2),
			color = C.White,
			material = Enum.Material.SmoothPlastic,
			shape = Enum.PartType.Cylinder,
			canCollide = false,
			parent = plazaFolder,
		})
		makePart({
			name = "FreeThrowInner_" .. tostring(side),
			size = Vector3.new(0.09, 10.4, 10.4),
			cframe = CFrame.new(ftX, 2.308, 0) * CFrame.Angles(0, 0, math.pi / 2),
			color = C.CourtConcrete,
			material = Enum.Material.Concrete,
			shape = Enum.PartType.Cylinder,
			canCollide = false,
			parent = plazaFolder,
		})

		local arcCenterX = side * (playW * 0.5 - 3.0)
		local arcRadius = 18.5
		local segs = 12
		for i = 0, segs - 1 do
			local a0 = math.rad(-75 + (150 * i / segs))
			local a1 = math.rad(-75 + (150 * (i + 1) / segs))
			local p0 = Vector3.new(arcCenterX - side * math.cos(a0) * arcRadius, lineY, math.sin(a0) * arcRadius)
			local p1 = Vector3.new(arcCenterX - side * math.cos(a1) * arcRadius, lineY, math.sin(a1) * arcRadius)
			local segLen = (p1 - p0).Magnitude
			makePart({
				name = "ThreePtArc",
				size = Vector3.new(0.45, 0.06, segLen + 0.15),
				cframe = CFrame.lookAt((p0 + p1) * 0.5, p1),
				color = C.White,
				material = Enum.Material.SmoothPlastic,
				canCollide = false,
				parent = plazaFolder,
			})
		end
	end

	-- Twin Basketball Hoops
	buildBasketballHoop(plazaFolder, Vector3.new(-31.5, 2, 0), 1)
	buildBasketballHoop(plazaFolder, Vector3.new(31.5, 2, 0), -1)

	-- Wooden Bleachers along sidelines
	buildWoodenBleachers(plazaFolder, Vector3.new(-22, 2, 28.5), 22, -1)
	buildWoodenBleachers(plazaFolder, Vector3.new(22, 2, 28.5), 22, -1)
	buildWoodenBleachers(plazaFolder, Vector3.new(-22, 2, -28.5), 22, 1)

	-- Hidden underground SpawnLocation (zero red block on the covered basketball court)
	local spawnLoc = Instance.new("SpawnLocation")
	spawnLoc.Name = "PlazaSpawn"
	spawnLoc.Size = Vector3.new(1, 1, 1)
	spawnLoc.CFrame = CFrame.new(0, -10, 50)
	spawnLoc.Transparency = 1
	spawnLoc.CanCollide = false
	spawnLoc.Enabled = true
	spawnLoc.Anchored = true
	spawnLoc.Neutral = true
	spawnLoc.Duration = 0
	spawnLoc.Parent = plazaFolder

	-- One pulsing ground marker & local "Walk here to play" cue at the hero Tumbang Preso EntryPad
	local heroPadPos = GameConfig.Minigames.TumbangPreso.entryPadPos
	local pulseRing = makePart({
		name = "HeroPulseRing",
		size = Vector3.new(0.22, 11.5, 11.5),
		cframe = CFrame.new(heroPadPos.X, 2.38, heroPadPos.Z) * CFrame.Angles(0, 0, math.pi / 2),
		color = C.SunYellow,
		material = Enum.Material.Neon,
		transparency = 0.25,
		shape = Enum.PartType.Cylinder,
		canCollide = false,
		parent = plazaFolder,
	})
	heroPulseRing = pulseRing

	-- 8 Steel Truss Roof Pillars & High Open-Air Striped Canopy Roof
	local pillarXs = { -38, -14, 14, 38 }
	local pillarZs = { -36, 36 }
	local pillarHeight = 24

	for _, px in ipairs(pillarXs) do
		for _, pz in ipairs(pillarZs) do
			makePart({
				name = "TrussPedestal",
				size = Vector3.new(2.8, 2.4, 2.8),
				cframe = CFrame.new(px, 3.2, pz),
				color = C.DykeConcrete,
				material = Enum.Material.Concrete,
				parent = plazaFolder,
			})
			makePart({
				name = "SteelTrussPillar",
				size = Vector3.new(1.5, pillarHeight, 1.5),
				cframe = CFrame.new(px, 2.0 + pillarHeight * 0.5, pz),
				color = C.CourtBlue,
				material = Enum.Material.Metal,
				parent = plazaFolder,
			})
		end
		makePart({
			name = "CrossTrussLower",
			size = Vector3.new(1.0, 1.0, 73),
			cframe = CFrame.new(px, 25.2, 0),
			color = C.CourtBlue,
			material = Enum.Material.Metal,
			canCollide = false,
			parent = plazaFolder,
		})
		makePart({
			name = "TrussRafterN",
			size = Vector3.new(0.9, 0.9, 38.5),
			cframe = CFrame.new(px, 27.9, -18.2) * CFrame.Angles(math.rad(-14), 0, 0),
			color = C.FiestaRed,
			material = Enum.Material.Metal,
			canCollide = false,
			parent = plazaFolder,
		})
		makePart({
			name = "TrussRafterS",
			size = Vector3.new(0.9, 0.9, 38.5),
			cframe = CFrame.new(px, 27.9, 18.2) * CFrame.Angles(math.rad(14), 0, 0),
			color = C.FiestaRed,
			material = Enum.Material.Metal,
			canCollide = false,
			parent = plazaFolder,
		})
	end

	for _, pz in ipairs(pillarZs) do
		makePart({
			name = "EaveBeam",
			size = Vector3.new(80, 1.1, 1.1),
			cframe = CFrame.new(0, 25.4, pz),
			color = C.CourtBlue,
			material = Enum.Material.Metal,
			canCollide = false,
			parent = plazaFolder,
		})
		-- Glowing string lanterns along both court eaves!
		buildStringLanterns(plazaFolder, Vector3.new(-38, 24.4, pz), Vector3.new(38, 24.4, pz), 12, 1.2)

		-- Decorative Filipino Parol star lanterns with soft warm glows along both court eaves
		local parolColors = { C.FiestaRed, C.SunYellow, C.SkyBlue, C.SunYellow, C.FiestaRed }
		local parolXs = { -32, -16, 0, 16, 32 }
		local eaveTag = if pz < 0 then "N" else "S"
		local eaveOutZ = pz + (if pz < 0 then -0.85 else 0.85)
		for idx, px in ipairs(parolXs) do
			local scale = if px == 0 then 1.22 else 0.96
			buildEaveParolLantern(
				plazaFolder,
				string.format("CourtEaveParol_%s_%d", eaveTag, idx),
				Vector3.new(px, 22.85, eaveOutZ),
				parolColors[idx],
				scale,
				0
			)
		end
	end
	-- Twin gable-end Parol star lanterns on East & West court eaves
	buildEaveParolLantern(plazaFolder, "CourtEaveParol_W", Vector3.new(-38.9, 23.1, 0), C.SunYellow, 1.15, math.pi / 2)
	buildEaveParolLantern(plazaFolder, "CourtEaveParol_E", Vector3.new(38.9, 23.1, 0), C.SunYellow, 1.15, math.pi / 2)
	makePart({
		name = "RoofRidgeBeam",
		size = Vector3.new(82, 1.2, 1.2),
		cframe = CFrame.new(0, 32.0, 0),
		color = C.SunYellow,
		material = Enum.Material.Metal,
		canCollide = false,
		parent = plazaFolder,
	})

	-- High open-air translucent / striped fiesta canopy roof panels
	local panelCount = 10
	local panelWidth = 80 / panelCount
	for i = 1, panelCount do
		local x = -40 + (i - 0.5) * panelWidth
		local isTranslucent = (i % 2 == 0)
		local panelColor = if isTranslucent
			then C.White
			elseif i % 4 == 1 then C.SkyBlue
			else C.SunYellow
		local panelTrans = if isTranslucent then 0.52 else 0.14

		makePart({
			name = "CanopyPanelN_" .. tostring(i),
			size = Vector3.new(panelWidth - 0.35, 0.35, 38.2),
			cframe = CFrame.new(x, 28.8, -18.2) * CFrame.Angles(math.rad(-14), 0, 0),
			color = panelColor,
			material = Enum.Material.SmoothPlastic,
			transparency = panelTrans,
			canCollide = false,
			parent = plazaFolder,
		})
		makePart({
			name = "CanopyPanelS_" .. tostring(i),
			size = Vector3.new(panelWidth - 0.35, 0.35, 38.2),
			cframe = CFrame.new(x, 28.8, 18.2) * CFrame.Angles(math.rad(14), 0, 0),
			color = panelColor,
			material = Enum.Material.SmoothPlastic,
			transparency = panelTrans,
			canCollide = false,
			parent = plazaFolder,
		})
	end

	-- Extra dense crisscrossing fiesta banderitas across the covered court trusses
	local trussY = 24.4
	buildBanderitasString(plazaFolder, Vector3.new(-38, trussY, -36), Vector3.new(38, trussY, 36), 22, 2.8)
	buildBanderitasString(plazaFolder, Vector3.new(38, trussY, -36), Vector3.new(-38, trussY, 36), 22, 2.8)
	buildBanderitasString(plazaFolder, Vector3.new(-38, trussY, -36), Vector3.new(38, trussY, -36), 18, 2.0)
	buildBanderitasString(plazaFolder, Vector3.new(-38, trussY, 36), Vector3.new(38, trussY, 36), 18, 2.0)
	buildBanderitasString(plazaFolder, Vector3.new(-14, trussY, -36), Vector3.new(-14, trussY, 36), 16, 2.2)
	buildBanderitasString(plazaFolder, Vector3.new(14, trussY, -36), Vector3.new(14, trussY, 36), 16, 2.2)
	buildBanderitasString(plazaFolder, Vector3.new(-38, trussY, 0), Vector3.new(38, trussY, 0), 18, 2.2)
	buildBanderitasString(plazaFolder, Vector3.new(-38, trussY, -18), Vector3.new(38, trussY, 18), 18, 2.4)
	buildBanderitasString(plazaFolder, Vector3.new(-38, trussY, 18), Vector3.new(38, trussY, -18), 18, 2.4)

	-- Layered stone/wood apron curbs & bamboo planter boxes framing the Covered Court edges
	buildCourtApronTrimsAndPlanters(plazaFolder)

	-- Keep the Covered Basketball Court 100% unobstructed (no floor chevrons crossing the playing surface)
end

-- ============================================================================
-- 2. WIDE RIVER, SLOPED CONCRETE DYKE, FOOTBRIDGE & SCENIC LOOKOUT
-- ============================================================================
local function buildMarketStall(parent: Instance, originCF: CFrame, stallTitle: string, canopyColor: Color3)
	local stall = Instance.new("Folder")
	stall.Name = "MarketStall"
	stall.Parent = parent

	-- Counter table with contrasting base plinth & painted front apron trim
	makePart({
		name = "StallBasePlinth",
		size = Vector3.new(9.3, 0.45, 4.8),
		cframe = originCF * CFrame.new(0, 0.225, 0),
		color = Color3.fromRGB(112, 74, 42),
		material = Enum.Material.Wood,
		parent = stall,
	})
	makePart({
		name = "StallTable",
		size = Vector3.new(9, 3.2, 4.5),
		cframe = originCF * CFrame.new(0, 1.6, 0),
		color = C.WarmWood,
		material = Enum.Material.WoodPlanks,
		parent = stall,
	})
	makePart({
		name = "StallFrontAccent",
		size = Vector3.new(8.2, 1.2, 0.18),
		cframe = originCF * CFrame.new(0, 1.75, -2.3),
		color = canopyColor,
		material = Enum.Material.SmoothPlastic,
		canCollide = false,
		parent = stall,
	})
	makePart({
		name = "TableCloth",
		size = Vector3.new(9.2, 0.35, 4.7),
		cframe = originCF * CFrame.new(0, 3.25, 0),
		color = C.Cream,
		material = Enum.Material.SmoothPlastic,
		parent = stall,
	})
	-- Corner poles, layered roof crossbeams & striped fiesta canopy
	for _, px in ipairs({ -4.2, 4.2 }) do
		for _, pz in ipairs({ -2.0, 2.0 }) do
			makePart({
				name = "StallPole",
				size = Vector3.new(0.45, 7.6, 0.45),
				cframe = originCF * CFrame.new(px, 3.8, pz),
				color = C.Bamboo,
				material = Enum.Material.Wood,
				parent = stall,
			})
		end
	end
	makePart({
		name = "StallRoofBeam",
		size = Vector3.new(9.4, 0.42, 0.42),
		cframe = originCF * CFrame.new(0, 7.35, -2.05),
		color = Color3.fromRGB(112, 74, 42),
		material = Enum.Material.Wood,
		canCollide = false,
		parent = stall,
	})
	makePart({
		name = "StallCanopy",
		size = Vector3.new(10.2, 0.55, 6.2),
		cframe = originCF * CFrame.new(0, 7.8, 0) * CFrame.Angles(math.rad(10), 0, 0),
		color = canopyColor,
		material = Enum.Material.SmoothPlastic,
		parent = stall,
	})
	makePart({
		name = "StallCanopyTrim",
		size = Vector3.new(10.4, 0.32, 0.32),
		cframe = originCF * CFrame.new(0, 7.22, -3.05),
		color = C.Cream,
		material = Enum.Material.SmoothPlastic,
		canCollide = false,
		parent = stall,
	})
	-- Colorful food bowls / fiesta treats on table
	for i, bowlColor in ipairs({ C.SunYellow, C.FiestaRed, C.LeafGreen, C.SkyBlue }) do
		makePart({
			name = "FoodBowl_" .. tostring(i),
			size = Vector3.new(1.1, 0.9, 1.1),
			cframe = originCF * CFrame.new(-3.0 + (i - 1) * 2.0, 3.8, -0.5),
			color = bowlColor,
			material = Enum.Material.SmoothPlastic,
			canCollide = false,
			parent = stall,
		})
	end
	-- Crisp SurfaceGui fascia mounted directly on the front of the stall canopy
	local fascia = makePart({
		name = "StallFasciaSign",
		size = Vector3.new(9.6, 1.85, 0.3),
		cframe = originCF * CFrame.new(0, 7.6, -2.95),
		color = canopyColor,
		material = Enum.Material.SmoothPlastic,
		canCollide = false,
		parent = stall,
	})
	createFasciaSurfaceGui(fascia, Enum.NormalId.Front, stallTitle, "FIESTA TREATS!", canopyColor)
end

local function buildRiverDykeAndFootbridge(root: Folder)
	local riverFolder = Instance.new("Folder")
	riverFolder.Name = "RiverAndBridge"
	riverFolder.Parent = root

	local dykeZ = GameConfig.Environment.DykeZ -- -102
	local riverZ = GameConfig.Environment.RiverCenterZ -- -124
	local riverW = GameConfig.Environment.RiverWidth -- 34
	local spanX = GameConfig.Environment.WorldSize.X -- 1000

	-- Sloped concrete dyke embankment
	makePart({
		name = "ConcreteDykeSlope",
		size = Vector3.new(spanX, 1.6, 11.5),
		cframe = CFrame.new(0, -0.3, dykeZ - 4.0) * CFrame.Angles(math.rad(-28), 0, 0),
		color = C.DykeConcrete,
		material = Enum.Material.Concrete,
		parent = riverFolder,
	})
	makePart({
		name = "DykeParapetWest",
		size = Vector3.new(493, 2.2, 1.6),
		cframe = CFrame.new(-253.5, 3.1, dykeZ),
		color = Color3.fromRGB(194, 190, 180),
		material = Enum.Material.Concrete,
		parent = riverFolder,
	})
	makePart({
		name = "DykeParapetEast",
		size = Vector3.new(493, 2.2, 1.6),
		cframe = CFrame.new(253.5, 3.1, dykeZ),
		color = Color3.fromRGB(194, 190, 180),
		material = Enum.Material.Concrete,
		parent = riverFolder,
	})
	for _, xCenter in ipairs({ -253.5, 253.5 }) do
		makePart({
			name = "DykeParapetCap",
			size = Vector3.new(493, 0.35, 1.8),
			cframe = CFrame.new(xCenter, 4.3, dykeZ),
			color = C.SkyBlue,
			material = Enum.Material.SmoothPlastic,
			parent = riverFolder,
		})
	end

	-- Shallow river bed & translucent water
	makePart({
		name = "RiverBed",
		size = Vector3.new(spanX + 10, 1.2, riverW + 12),
		cframe = CFrame.new(0, -4.4, riverZ),
		color = Color3.fromRGB(76, 98, 92),
		material = Enum.Material.Slate,
		parent = riverFolder,
	})
	makePart({
		name = "RiverWaterSurface",
		size = Vector3.new(spanX + 10, 0.9, riverW + 8),
		cframe = CFrame.new(0, -1.9, riverZ),
		color = C.RiverBlue,
		material = Enum.Material.Glass,
		transparency = 0.28,
		canCollide = false,
		parent = riverFolder,
	})
	makePart({
		name = "RiverWaterSheen",
		size = Vector3.new(spanX + 10, 0.2, riverW),
		cframe = CFrame.new(0, -2.55, riverZ),
		color = C.SkyBlue,
		material = Enum.Material.SmoothPlastic,
		transparency = 0.45,
		canCollide = false,
		parent = riverFolder,
	})

	-- Animated current foam strips
	for i = 1, 18 do
		local fx = -140 + (i - 1) * 16.0
		local fz = riverZ + ((i % 5) - 2) * 5.6
		local foam = makePart({
			name = "RiverFoam_" .. tostring(i),
			size = Vector3.new(8.0 + (i % 3) * 2.5, 0.12, 0.9),
			cframe = CFrame.new(fx, -1.42, fz),
			color = C.White,
			material = Enum.Material.Neon,
			transparency = 0.52,
			canCollide = false,
			parent = riverFolder,
		})
		table.insert(animatedFoamStrips, {
			part = foam,
			baseX = fx,
			z = fz,
			y = -1.42,
			speed = 5.5 + (i % 3) * 1.4,
			span = 280,
		})
	end

	-- Rocky banks
	local rockColor = Color3.fromRGB(132, 130, 124)
	for i = -12, 12 do
		local rx = i * 11.5
		if math.abs(rx) > 10 then
			makePart({
				name = "BankRockSouth",
				size = Vector3.new(4.0 + (math.abs(i) % 3), 2.5, 3.4),
				cframe = CFrame.new(rx, -1.7, dykeZ - 8.2) * CFrame.Angles(0, i * 0.6, 0),
				color = rockColor,
				material = Enum.Material.Slate,
				parent = riverFolder,
			})
			makePart({
				name = "BankRockNorth",
				size = Vector3.new(4.4 + (math.abs(i) % 2), 2.9, 3.6),
				cframe = CFrame.new(rx + 2, -1.5, riverZ - riverW * 0.5 - 1.5) * CFrame.Angles(0, i * 0.9, 0),
				color = rockColor,
				material = Enum.Material.Slate,
				parent = riverFolder,
			})
		end
	end

	-- Opposite Bank & Spacious Lookout Plaza (spans full Z = -142..-500, X = -500..+500)
	makePart({
		name = "OppositeBankSlope",
		size = Vector3.new(spanX, 1.6, 10.5),
		cframe = CFrame.new(0, -0.3, -141.5) * CFrame.Angles(math.rad(28), 0, 0),
		color = Color3.fromRGB(116, 152, 86),
		material = Enum.Material.Plastic,
		topStuds = true,
		parent = riverFolder,
	})
	makePart({
		name = "OppositeBankGrass",
		size = Vector3.new(spanX, 4, 638),
		cframe = CFrame.new(0, 0, -461),
		color = Color3.fromRGB(91, 189, 76),
		material = Enum.Material.Plastic,
		topStuds = true,
		parent = riverFolder,
	})

	local lookout = GameConfig.Environment.LookoutPos -- (0, 2, -156)
	makePart({
		name = "LookoutPlazaDeck",
		size = Vector3.new(56, 0.5, 22),
		cframe = CFrame.new(lookout.X, 2.05, lookout.Z),
		color = C.Cream,
		material = Enum.Material.Plastic,
		topStuds = true,
		parent = riverFolder,
	})
	-- Lookout benches flanking the wide walkway into the Open Fiesta Range
	for _, xOff in ipairs({ -22, 22 }) do
		makePart({
			name = "LookoutBenchSeat",
			size = Vector3.new(2.2, 0.5, 8),
			cframe = CFrame.new(lookout.X + xOff, 3.6, lookout.Z + 1.5),
			color = C.WarmWood,
			material = Enum.Material.WoodPlanks,
			parent = riverFolder,
		})
		makePart({
			name = "LookoutBenchBack",
			size = Vector3.new(0.45, 1.8, 8),
			cframe = CFrame.new(lookout.X + xOff + (if xOff < 0 then -1.0 else 1.0), 4.6, lookout.Z + 1.5),
			color = C.WarmWood,
			material = Enum.Material.WoodPlanks,
			parent = riverFolder,
		})
	end
	buildMarketStall(riverFolder, CFrame.new(lookout.X + 42, 2, lookout.Z + 2) * CFrame.Angles(0, math.rad(165), 0), "HALO-HALO!", C.SkyBlue)
	buildMarketStall(riverFolder, CFrame.new(lookout.X - 42, 2, lookout.Z + 2) * CFrame.Angles(0, math.rad(-165), 0), "KWEK-KWEK!", C.FiestaRed)

	-- Layered stone/wood curb trims & bamboo planter boxes framing LookoutPlazaDeck (clear of bridge entry & range ramp)
	buildLayeredCurbTrim(riverFolder, "LookoutCurbW", Vector3.new(lookout.X - 28.4, 2.0, lookout.Z - 10.5), Vector3.new(lookout.X - 28.4, 2.0, lookout.Z + 10.5))
	buildLayeredCurbTrim(riverFolder, "LookoutCurbE", Vector3.new(lookout.X + 28.4, 2.0, lookout.Z - 10.5), Vector3.new(lookout.X + 28.4, 2.0, lookout.Z + 10.5))
	buildLayeredCurbTrim(riverFolder, "LookoutCurbSW", Vector3.new(lookout.X - 28.4, 2.0, lookout.Z + 11.2), Vector3.new(lookout.X - 8.5, 2.0, lookout.Z + 11.2))
	buildLayeredCurbTrim(riverFolder, "LookoutCurbSE", Vector3.new(lookout.X + 8.5, 2.0, lookout.Z + 11.2), Vector3.new(lookout.X + 28.4, 2.0, lookout.Z + 11.2))
	buildBambooPlanterBox(riverFolder, "LookoutPlanterW", CFrame.new(lookout.X - 25.0, 2.0, lookout.Z + 8.2), 0.5)
	buildBambooPlanterBox(riverFolder, "LookoutPlanterE", CFrame.new(lookout.X + 25.0, 2.0, lookout.Z + 8.2), 2.1)

	-- Arched / Raised Barangay Footbridge (X = 0, Z = -100 to -146)
	local bx = GameConfig.Environment.BridgeCenterX
	local deckWidth = 12
	local deckTopY = 6.2

	makePart({
		name = "BridgeRampSouth",
		size = Vector3.new(deckWidth, 0.8, 13.5),
		cframe = CFrame.new(bx, 4.1, -106.5) * CFrame.Angles(math.rad(18), 0, 0),
		color = C.DykeConcrete,
		material = Enum.Material.Concrete,
		parent = riverFolder,
	})
	makePart({
		name = "BridgeCenterDeck",
		size = Vector3.new(deckWidth, 0.9, 22.0),
		cframe = CFrame.new(bx, deckTopY, -123.5),
		color = C.DykeConcrete,
		material = Enum.Material.Concrete,
		parent = riverFolder,
	})
	makePart({
		name = "BridgeRampNorth",
		size = Vector3.new(deckWidth, 0.8, 13.5),
		cframe = CFrame.new(bx, 4.1, -140.5) * CFrame.Angles(math.rad(-18), 0, 0),
		color = C.DykeConcrete,
		material = Enum.Material.Concrete,
		parent = riverFolder,
	})

	for _, pz in ipairs({ -114, -133 }) do
		for _, px in ipairs({ bx - 4.8, bx + 4.8 }) do
			makePart({
				name = "BridgePier",
				size = Vector3.new(1.9, 11.5, 1.9),
				cframe = CFrame.new(px, 0.8, pz),
				color = C.DykeConcrete,
				material = Enum.Material.Concrete,
				parent = riverFolder,
			})
		end
	end

	for _, side in ipairs({ -1, 1 }) do
		local rx = bx + side * (deckWidth * 0.5 - 0.35)
		makePart({
			name = "BridgeRailCenter",
			size = Vector3.new(0.4, 0.4, 22.0),
			cframe = CFrame.new(rx, deckTopY + 3.1, -123.5),
			color = C.FiestaRed,
			material = Enum.Material.Metal,
			parent = riverFolder,
		})
		makePart({
			name = "BridgeMidRailCenter",
			size = Vector3.new(0.28, 0.28, 22.0),
			cframe = CFrame.new(rx, deckTopY + 1.6, -123.5),
			color = C.CourtBlue,
			material = Enum.Material.Metal,
			parent = riverFolder,
		})
		makePart({
			name = "BridgeRailSouth",
			size = Vector3.new(0.4, 0.4, 13.5),
			cframe = CFrame.new(rx, 7.1, -106.5) * CFrame.Angles(math.rad(18), 0, 0),
			color = C.FiestaRed,
			material = Enum.Material.Metal,
			parent = riverFolder,
		})
		makePart({
			name = "BridgeRailNorth",
			size = Vector3.new(0.4, 0.4, 13.5),
			cframe = CFrame.new(rx, 7.1, -140.5) * CFrame.Angles(math.rad(-18), 0, 0),
			color = C.FiestaRed,
			material = Enum.Material.Metal,
			parent = riverFolder,
		})

		-- Glowing string lanterns along both bridge sides
		buildStringLanterns(riverFolder, Vector3.new(rx, 15.8, -113), Vector3.new(rx, 15.8, -134), 6, 1.0)

		for _, pz in ipairs({ -101, -113, -123.5, -134, -146 }) do
			local postBaseY = if math.abs(pz + 123.5) <= 11 then deckTopY else 2.2
			local postH = if math.abs(pz + 123.5) <= 11 then 10.5 else 11.5
			makePart({
				name = "BridgeArchPost",
				size = Vector3.new(0.6, postH, 0.6),
				cframe = CFrame.new(rx, postBaseY + postH * 0.5, pz),
				color = C.CourtBlue,
				material = Enum.Material.Metal,
				parent = riverFolder,
			})
			makePart({
				name = "BridgeLantern",
				size = Vector3.new(1.55, 1.55, 1.55),
				cframe = CFrame.new(rx, postBaseY + postH + 0.8, pz),
				color = Color3.fromRGB(255, 224, 168),
				material = Enum.Material.SmoothPlastic,
				shape = Enum.PartType.Ball,
				canCollide = false,
				parent = riverFolder,
			})
		end
	end

	for _, pz in ipairs({ -113, -123.5, -134 }) do
		makePart({
			name = "BridgeOverheadArch",
			size = Vector3.new(deckWidth, 0.65, 0.65),
			cframe = CFrame.new(bx, deckTopY + 10.2, pz),
			color = C.FiestaRed,
			material = Enum.Material.Metal,
			canCollide = false,
			parent = riverFolder,
		})
	end
	buildBanderitasString(riverFolder, Vector3.new(bx - 5.5, 13.5, -101), Vector3.new(bx + 5.5, 16.2, -113), 8, 1.2)
	buildBanderitasString(riverFolder, Vector3.new(bx + 5.5, 13.5, -101), Vector3.new(bx - 5.5, 16.2, -113), 8, 1.2)
	buildBanderitasString(riverFolder, Vector3.new(bx - 5.5, 16.2, -113), Vector3.new(bx + 5.5, 16.2, -134), 10, 1.4)
	buildBanderitasString(riverFolder, Vector3.new(bx + 5.5, 16.2, -113), Vector3.new(bx - 5.5, 16.2, -134), 10, 1.4)
	buildBanderitasString(riverFolder, Vector3.new(bx - 5.5, 16.2, -134), Vector3.new(bx + 5.5, 13.5, -146), 8, 1.2)
	buildBanderitasString(riverFolder, Vector3.new(bx + 5.5, 16.2, -134), Vector3.new(bx - 5.5, 13.5, -146), 8, 1.2)
end

-- ============================================================================
-- 3. FILIPINO HOUSES WITH BUNTING, FIESTA STAGE, MARKET STALLS & STREETS
-- ============================================================================
local function buildFilipinoHouse(
	parent: Instance,
	originCF: CFrame,
	wallColor: Color3,
	roofColor: Color3,
	isBahayNaBato: boolean
)
	local houseFolder = Instance.new("Folder")
	houseFolder.Name = if isBahayNaBato then "BahayNaBato" else "BarangayHouse"
	houseFolder.Parent = parent

	local width = if isBahayNaBato then 19 else 15
	local depth = if isBahayNaBato then 14 else 11
	local groundH = 8.5

	makePart({
		name = "GroundFloor",
		size = Vector3.new(width, groundH, depth),
		cframe = originCF * CFrame.new(0, groundH * 0.5, 0),
		color = if isBahayNaBato then Color3.fromRGB(210, 200, 184) else wallColor,
		material = if isBahayNaBato then Enum.Material.Cobblestone else Enum.Material.Plastic,
		topStuds = not isBahayNaBato,
		parent = houseFolder,
	})

	makePart({
		name = "FrontDoor",
		size = Vector3.new(3.4, 6.2, 0.5),
		cframe = originCF * CFrame.new(0, 3.1, -depth * 0.5 - 0.15),
		color = C.WarmWood,
		material = Enum.Material.WoodPlanks,
		parent = houseFolder,
	})

	makePart({
		name = "FrontPorch",
		size = Vector3.new(width * 0.72, 0.8, 3.8),
		cframe = originCF * CFrame.new(0, 0.4, -depth * 0.5 - 1.9),
		color = C.DykeConcrete,
		material = Enum.Material.Concrete,
		parent = houseFolder,
	})
	for _, px in ipairs({ -width * 0.3, width * 0.3 }) do
		makePart({
			name = "PlantPot",
			size = Vector3.new(1.3, 1.5, 1.5),
			cframe = originCF * CFrame.new(px, 1.45, -depth * 0.5 - 2.6) * CFrame.Angles(0, 0, math.pi / 2),
			color = Color3.fromRGB(194, 96, 46),
			material = Enum.Material.SmoothPlastic,
			shape = Enum.PartType.Cylinder,
			parent = houseFolder,
		})
		makePart({
			name = "PlantLeaf",
			size = Vector3.new(2.2, 2.2, 2.2),
			cframe = originCF * CFrame.new(px, 2.9, -depth * 0.5 - 2.6),
			color = C.LeafGreen,
			material = Enum.Material.Plastic,
			shape = Enum.PartType.Ball,
			canCollide = false,
			parent = houseFolder,
		})
	end

	for _, wx in ipairs({ -width * 0.3, width * 0.3 }) do
		makePart({
			name = "WindowFrame",
			size = Vector3.new(3.2, 3.2, 0.4),
			cframe = originCF * CFrame.new(wx, 4.8, -depth * 0.5 - 0.12),
			color = C.WarmWood,
			material = Enum.Material.Wood,
			parent = houseFolder,
		})
		makePart({
			name = "CapizPane",
			size = Vector3.new(2.6, 2.6, 0.46),
			cframe = originCF * CFrame.new(wx, 4.8, -depth * 0.5 - 0.14),
			color = C.Cream,
			material = Enum.Material.SmoothPlastic,
			canCollide = false,
			parent = houseFolder,
		})
	end

	local roofBaseY = groundH
	if isBahayNaBato then
		local upperH = 7.8
		local upperW = width + 2.4
		local upperD = depth + 2.4
		makePart({
			name = "UpperWoodStory",
			size = Vector3.new(upperW, upperH, upperD),
			cframe = originCF * CFrame.new(0, groundH + upperH * 0.5, 0),
			color = wallColor,
			material = Enum.Material.WoodPlanks,
			parent = houseFolder,
		})
		for _, wx in ipairs({ -6.4, -2.1, 2.1, 6.4 }) do
			makePart({
				name = "UpperCapizWindow",
				size = Vector3.new(3.1, 3.6, 0.45),
				cframe = originCF * CFrame.new(wx, groundH + 4.3, -upperD * 0.5 - 0.12),
				color = C.Cream,
				material = Enum.Material.SmoothPlastic,
				canCollide = false,
				parent = houseFolder,
			})
			makePart({
				name = "CapizMullion",
				size = Vector3.new(0.24, 3.6, 0.5),
				cframe = originCF * CFrame.new(wx, groundH + 4.3, -upperD * 0.5 - 0.14),
				color = C.WarmWood,
				material = Enum.Material.Wood,
				canCollide = false,
				parent = houseFolder,
			})
		end
		makePart({
			name = "BalconyRail",
			size = Vector3.new(10.5, 1.4, 0.4),
			cframe = originCF * CFrame.new(0, groundH + 1.2, -upperD * 0.5 - 1.2),
			color = C.WarmWood,
			material = Enum.Material.Wood,
			parent = houseFolder,
		})
		roofBaseY = groundH + upperH
	end

	local roofW = (if isBahayNaBato then width + 4.4 else width + 2.8)
	local roofSlopeD = (if isBahayNaBato then depth * 0.68 else depth * 0.66)
	makePart({
		name = "RoofFront",
		size = Vector3.new(roofW, 0.65, roofSlopeD),
		cframe = originCF * CFrame.new(0, roofBaseY + 2.1, -roofSlopeD * 0.42) * CFrame.Angles(math.rad(24), 0, 0),
		color = roofColor,
		material = Enum.Material.Metal,
		parent = houseFolder,
	})
	makePart({
		name = "RoofBack",
		size = Vector3.new(roofW, 0.65, roofSlopeD),
		cframe = originCF * CFrame.new(0, roofBaseY + 2.1, roofSlopeD * 0.42) * CFrame.Angles(math.rad(-24), 0, 0),
		color = roofColor,
		material = Enum.Material.Metal,
		parent = houseFolder,
	})
	makePart({
		name = "RoofRidge",
		size = Vector3.new(roofW + 0.4, 0.75, 0.9),
		cframe = originCF * CFrame.new(0, roofBaseY + 3.9, 0),
		color = C.Cream,
		material = Enum.Material.SmoothPlastic,
		parent = houseFolder,
	})

	-- Festive colorful fiesta bunting strung across the house front eaves!
	local frontEaveZ = -roofSlopeD * 0.85
	buildBanderitasString(
		houseFolder,
		(originCF * CFrame.new(-roofW * 0.45, roofBaseY + 0.7, frontEaveZ)).Position,
		(originCF * CFrame.new(roofW * 0.45, roofBaseY + 0.7, frontEaveZ)).Position,
		7,
		1.0
	)
end

local function buildTricycle(parent: Instance, originCF: CFrame, paintColor: Color3)
	local trike = Instance.new("Folder")
	trike.Name = "BarangayTricycle"
	trike.Parent = parent

	makePart({
		name = "MotoBody",
		size = Vector3.new(1.4, 1.5, 5.4),
		cframe = originCF * CFrame.new(-1.8, 1.8, 0),
		color = C.DarkOutline,
		material = Enum.Material.SmoothPlastic,
		parent = trike,
	})
	makePart({
		name = "MotoHandlebar",
		size = Vector3.new(2.2, 0.35, 0.35),
		cframe = originCF * CFrame.new(-1.8, 3.2, -1.7),
		color = Color3.fromRGB(200, 206, 214),
		material = Enum.Material.Metal,
		parent = trike,
	})
	makePart({
		name = "MotoHeadlight",
		size = Vector3.new(0.8, 0.8, 0.5),
		cframe = originCF * CFrame.new(-1.8, 2.5, -2.75),
		color = Color3.fromRGB(255, 228, 160),
		material = Enum.Material.SmoothPlastic,
		canCollide = false,
		parent = trike,
	})
	makePart({
		name = "MotoFender",
		size = Vector3.new(1.1, 0.35, 1.6),
		cframe = originCF * CFrame.new(-1.8, 1.75, -2.1),
		color = paintColor,
		material = Enum.Material.SmoothPlastic,
		canCollide = false,
		parent = trike,
	})
	makePart({
		name = "SidecarBase",
		size = Vector3.new(3.4, 2.2, 5.2),
		cframe = originCF * CFrame.new(0.8, 1.9, 0.2),
		color = paintColor,
		material = Enum.Material.SmoothPlastic,
		parent = trike,
	})
	makePart({
		name = "SidecarTrimStripe",
		size = Vector3.new(3.52, 0.38, 5.32),
		cframe = originCF * CFrame.new(0.8, 2.35, 0.2),
		color = C.Cream,
		material = Enum.Material.SmoothPlastic,
		canCollide = false,
		parent = trike,
	})
	makePart({
		name = "SidecarSeat",
		size = Vector3.new(2.7, 0.65, 1.9),
		cframe = originCF * CFrame.new(0.8, 2.75, 1.25),
		color = Color3.fromRGB(132, 68, 42),
		material = Enum.Material.SmoothPlastic,
		canCollide = false,
		parent = trike,
	})
	makePart({
		name = "SidecarWindshield",
		size = Vector3.new(3.0, 1.6, 0.3),
		cframe = originCF * CFrame.new(0.8, 3.7, -1.9) * CFrame.Angles(math.rad(-14), 0, 0),
		color = C.SkyBlue,
		material = Enum.Material.Glass,
		transparency = 0.35,
		parent = trike,
	})
	makePart({
		name = "SidecarRoof",
		size = Vector3.new(5.6, 0.45, 5.8),
		cframe = originCF * CFrame.new(-0.3, 4.9, 0.1),
		color = C.SunYellow,
		material = Enum.Material.SmoothPlastic,
		parent = trike,
	})
	makePart({
		name = "SidecarRoofFascia",
		size = Vector3.new(5.78, 0.26, 5.96),
		cframe = originCF * CFrame.new(-0.3, 4.72, 0.1),
		color = paintColor,
		material = Enum.Material.SmoothPlastic,
		canCollide = false,
		parent = trike,
	})
	for _, rx in ipairs({ -2.4, 2.2 }) do
		makePart({
			name = "RoofRod",
			size = Vector3.new(0.28, 2.6, 0.28),
			cframe = originCF * CFrame.new(rx, 3.6, 2.4),
			color = Color3.fromRGB(200, 206, 214),
			material = Enum.Material.Metal,
			parent = trike,
		})
	end
	for _, wOffset in ipairs({
		Vector3.new(-1.8, 0.9, -2.0),
		Vector3.new(-1.8, 0.9, 2.0),
		Vector3.new(2.5, 0.9, 0.5),
	}) do
		makePart({
			name = "Wheel",
			size = Vector3.new(0.7, 1.8, 1.8),
			cframe = originCF * CFrame.new(wOffset),
			color = C.DarkOutline,
			material = Enum.Material.SmoothPlastic,
			shape = Enum.PartType.Cylinder,
			parent = trike,
		})
		makePart({
			name = "WheelHub",
			size = Vector3.new(0.78, 0.78, 0.78),
			cframe = originCF * CFrame.new(wOffset),
			color = Color3.fromRGB(218, 224, 232),
			material = Enum.Material.Metal,
			shape = Enum.PartType.Cylinder,
			canCollide = false,
			parent = trike,
		})
	end
end

local function buildFiestaStage(root: Folder)
	local stageFolder = Instance.new("Folder")
	stageFolder.Name = "FiestaStage"
	stageFolder.Parent = root

	local pos = GameConfig.Environment.StagePos -- (-62, 2, -62)
	local stageCF = CFrame.lookAt(pos, Vector3.new(0, pos.Y, 0))

	makePart({
		name = "StageDeck",
		size = Vector3.new(26, 3.2, 14),
		cframe = stageCF * CFrame.new(0, 1.6, 0),
		color = C.WarmWood,
		material = Enum.Material.WoodPlanks,
		parent = stageFolder,
	})
	-- Proper raised front stage apron extending cleanly toward the audience
	makePart({
		name = "StageFrontApron",
		size = Vector3.new(28, 2.2, 4.4),
		cframe = stageCF * CFrame.new(0, 1.1, -8.8),
		color = C.DykeConcrete,
		material = Enum.Material.Concrete,
		parent = stageFolder,
	})
	makePart({
		name = "StageApronTrim",
		size = Vector3.new(28.4, 0.35, 0.5),
		cframe = stageCF * CFrame.new(0, 2.25, -10.9),
		color = C.SunYellow,
		material = Enum.Material.SmoothPlastic,
		parent = stageFolder,
	})
	makePart({
		name = "StageSkirt",
		size = Vector3.new(26.2, 2.8, 0.4),
		cframe = stageCF * CFrame.new(0, 1.4, -7.05),
		color = C.FiestaRed,
		material = Enum.Material.SmoothPlastic,
		parent = stageFolder,
	})
	makePart({
		name = "StageStep1",
		size = Vector3.new(12, 0.9, 2.4),
		cframe = stageCF * CFrame.new(0, 0.45, -12.1),
		color = C.DykeConcrete,
		material = Enum.Material.Concrete,
		parent = stageFolder,
	})
	makePart({
		name = "StageStep2",
		size = Vector3.new(12, 1.6, 1.8),
		cframe = stageCF * CFrame.new(0, 0.8, -11.0),
		color = C.DykeConcrete,
		material = Enum.Material.Concrete,
		parent = stageFolder,
	})

	local backdrop = makePart({
		name = "StageBackdrop",
		size = Vector3.new(24, 11.5, 1.2),
		cframe = stageCF * CFrame.new(0, 8.9, 5.8),
		color = C.CourtBlue,
		material = Enum.Material.SmoothPlastic,
		parent = stageFolder,
	})

	local surfaceGui = Instance.new("SurfaceGui")
	surfaceGui.Name = "FiestaStageBanner"
	surfaceGui.Face = Enum.NormalId.Front
	surfaceGui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	surfaceGui.PixelsPerStud = 36
	surfaceGui.Parent = backdrop

	local bannerBg = Instance.new("Frame")
	bannerBg.Size = UDim2.fromScale(1, 1)
	bannerBg.BackgroundColor3 = C.FiestaRed
	bannerBg.BorderSizePixel = 0
	bannerBg.Parent = surfaceGui

	local bannerStroke = Instance.new("UIStroke")
	bannerStroke.Color = C.SunYellow
	bannerStroke.Thickness = 8
	bannerStroke.Parent = bannerBg

	local bannerTitle = Instance.new("TextLabel")
	bannerTitle.BackgroundTransparency = 1
	bannerTitle.Position = UDim2.fromScale(0.04, 0.14)
	bannerTitle.Size = UDim2.fromScale(0.92, 0.48)
	bannerTitle.Font = Enum.Font.FredokaOne
	bannerTitle.Text = "MALIGAYANG FIESTA!"
	bannerTitle.TextColor3 = C.SunYellow
	bannerTitle.TextStrokeColor3 = C.DarkOutline
	bannerTitle.TextStrokeTransparency = 0
	bannerTitle.TextScaled = true
	bannerTitle.Parent = bannerBg

	local bannerSub = Instance.new("TextLabel")
	bannerSub.BackgroundTransparency = 1
	bannerSub.Position = UDim2.fromScale(0.08, 0.64)
	bannerSub.Size = UDim2.fromScale(0.84, 0.24)
	bannerSub.Font = Enum.Font.Cartoon
	bannerSub.Text = "LARO NG LAHI  •  BARANGAY HUB"
	bannerSub.TextColor3 = C.White
	bannerSub.TextStrokeColor3 = C.DarkOutline
	bannerSub.TextStrokeTransparency = 0.15
	bannerSub.TextScaled = true
	bannerSub.Parent = bannerBg

	createSignBillboard(backdrop, "MALIGAYANG FIESTA!", "LIVE BARANGAY STAGE!", C.FiestaRed, 7.2, 196, 48, 42)

	for _, sx in ipairs({ -11.5, 11.5 }) do
		makePart({
			name = "StagePost",
			size = Vector3.new(1.0, 12.8, 1.0),
			cframe = stageCF * CFrame.new(sx, 9.6, -5.6),
			color = C.SunYellow,
			material = Enum.Material.Metal,
			parent = stageFolder,
		})
	end
	makePart({
		name = "StageCanopy",
		size = Vector3.new(26, 0.6, 14.5),
		cframe = stageCF * CFrame.new(0, 16.0, 0.2) * CFrame.Angles(math.rad(-6), 0, 0),
		color = C.SunYellow,
		material = Enum.Material.SmoothPlastic,
		parent = stageFolder,
	})
	-- Crisp SurfaceGui mounted directly on the Stage front canopy fascia
	local stageFascia = makePart({
		name = "StageFasciaSign",
		size = Vector3.new(22, 2.4, 0.4),
		cframe = stageCF * CFrame.new(0, 16.4, -6.4),
		color = C.FiestaRed,
		material = Enum.Material.SmoothPlastic,
		canCollide = false,
		parent = stageFolder,
	})
	createFasciaSurfaceGui(stageFascia, Enum.NormalId.Front, "MALIGAYANG FIESTA!", "BARANGAY STAGE", C.FiestaRed)

	for _, sx in ipairs({ -10.0, 10.0 }) do
		makePart({
			name = "SpeakerBox",
			size = Vector3.new(3.6, 5.8, 3.0),
			cframe = stageCF * CFrame.new(sx, 6.1, -2.5),
			color = C.DarkOutline,
			material = Enum.Material.SmoothPlastic,
			parent = stageFolder,
		})
		for _, coneY in ipairs({ 4.8, 7.4 }) do
			makePart({
				name = "SpeakerCone",
				size = Vector3.new(0.4, 2.2, 2.2),
				cframe = stageCF * CFrame.new(sx, coneY, -3.95) * CFrame.Angles(0, math.pi / 2, 0),
				color = C.SunYellow,
				material = Enum.Material.SmoothPlastic,
				shape = Enum.PartType.Cylinder,
				canCollide = false,
				parent = stageFolder,
			})
		end
	end

	for _, lx in ipairs({ -8, 0, 8 }) do
		makePart({
			name = "StageLight",
			size = Vector3.new(1.5, 1.5, 1.5),
			cframe = stageCF * CFrame.new(lx, 15.2, -5.4),
			color = Color3.fromRGB(255, 224, 168),
			material = Enum.Material.SmoothPlastic,
			shape = Enum.PartType.Ball,
			canCollide = false,
			parent = stageFolder,
		})
	end

	buildBanderitasString(
		stageFolder,
		(stageCF * CFrame.new(-11.5, 15.0, -5.6)).Position,
		(stageCF * CFrame.new(11.5, 15.0, -5.6)).Position,
		12,
		1.5
	)
end

local function buildNeighborhoodAndStreets(root: Folder)
	local streetFolder = Instance.new("Folder")
	streetFolder.Name = "BarangayStreets"
	streetFolder.Parent = root

	-- 10 Classic Filipino Houses & Bahay na Bato homes framing the outer expanded plaza perimeter (zero station overlap)
	local houseSpecs: { { pos: Vector3, lookAt: Vector3, wall: Color3, roof: Color3, bahay: boolean } } = {
		-- Outer East perimeter beyond Sari-Sari Store (74,-30), Tumbang Preso (138,0) & Hampas Palayok (76,32)
		{ pos = Vector3.new(184, 2, -62), lookAt = Vector3.new(110, 2, -45), wall = Color3.fromRGB(255, 224, 150), roof = C.FiestaRed, bahay = true },
		{ pos = Vector3.new(186, 2, -24), lookAt = Vector3.new(120, 2, -24), wall = Color3.fromRGB(165, 224, 245), roof = C.CourtBlue, bahay = false },
		{ pos = Vector3.new(186, 2, 26), lookAt = Vector3.new(120, 2, 26), wall = Color3.fromRGB(186, 236, 186), roof = C.CourtBlue, bahay = true },
		{ pos = Vector3.new(184, 2, 66), lookAt = Vector3.new(120, 2, 50), wall = Color3.fromRGB(255, 202, 186), roof = C.FiestaRed, bahay = false },
		-- Outer West perimeter beyond Gacha (-74,-30), TrainingCorner (-136,0) & Showcase (-74,28)
		{ pos = Vector3.new(-184, 2, -62), lookAt = Vector3.new(-110, 2, -45), wall = Color3.fromRGB(248, 214, 158), roof = C.FiestaRed, bahay = true },
		{ pos = Vector3.new(-186, 2, -24), lookAt = Vector3.new(-120, 2, -24), wall = Color3.fromRGB(178, 220, 250), roof = Color3.fromRGB(164, 68, 56), bahay = false },
		{ pos = Vector3.new(-186, 2, 26), lookAt = Vector3.new(-120, 2, 26), wall = Color3.fromRGB(255, 234, 166), roof = C.FiestaRed, bahay = true },
		{ pos = Vector3.new(-184, 2, 66), lookAt = Vector3.new(-120, 2, 50), wall = Color3.fromRGB(184, 234, 200), roof = C.CourtBlue, bahay = false },
		-- North-East outer corner past Luksong Tinik (64,-76)
		{ pos = Vector3.new(124, 2, -74), lookAt = Vector3.new(80, 2, -50), wall = Color3.fromRGB(255, 220, 170), roof = C.FiestaRed, bahay = false },
		{ pos = Vector3.new(152, 2, -76), lookAt = Vector3.new(110, 2, -50), wall = Color3.fromRGB(182, 234, 248), roof = C.CourtBlue, bahay = true },
	}

	for _, spec in ipairs(houseSpecs) do
		local cf = CFrame.lookAt(spec.pos, spec.lookAt)
		buildFilipinoHouse(streetFolder, cf, spec.wall, spec.roof, spec.bahay)
	end

	-- Colorful Fiesta Market Stalls & Food Tables placed cleanly along the court apron edges (zero station overlap)
	buildMarketStall(streetFolder, CFrame.lookAt(Vector3.new(-36, 2, 56), Vector3.new(-24, 2, 36)), "FISHBALL!", C.FiestaRed)
	buildMarketStall(streetFolder, CFrame.lookAt(Vector3.new(36, 2, 56), Vector3.new(24, 2, 36)), "PUTO BUMBONG!", C.LeafGreen)
	buildMarketStall(streetFolder, CFrame.lookAt(Vector3.new(-24, 2, -74), Vector3.new(-18, 2, -46)), "SAMALAMIG!", C.SkyBlue)
	buildMarketStall(streetFolder, CFrame.lookAt(Vector3.new(24, 2, -74), Vector3.new(18, 2, -46)), "BIBINGKA!", C.SunYellow)

	-- 4 Parked Stylized Barangay Tricycles along the outer plaza avenues
	buildTricycle(streetFolder, CFrame.new(150, 2, -42) * CFrame.Angles(0, math.rad(-25), 0), C.FiestaRed)
	buildTricycle(streetFolder, CFrame.new(-150, 2, 42) * CFrame.Angles(0, math.rad(42), 0), C.SkyBlue)
	buildTricycle(streetFolder, CFrame.new(150, 2, 42) * CFrame.Angles(0, math.rad(-48), 0), C.LeafGreen)
	buildTricycle(streetFolder, CFrame.new(22, 2, -88) * CFrame.Angles(0, math.rad(88), 0), C.SunYellow)

	-- Street Electric Posts with Warm Lanterns, Drooping Wires & Street Banderitas framing the expanded plaza
	local polePositions = {
		Vector3.new(-152, 2, -88),
		Vector3.new(-42, 2, -88),
		Vector3.new(42, 2, -88),
		Vector3.new(152, 2, -88),
		Vector3.new(152, 2, 64),
		Vector3.new(42, 2, 64),
		Vector3.new(-42, 2, 64),
		Vector3.new(-152, 2, 64),
	}

	local poleHeight = 26
	for i, basePos in ipairs(polePositions) do
		makePart({
			name = "ElectricPost_" .. tostring(i),
			size = Vector3.new(poleHeight, 1.25, 1.25),
			cframe = CFrame.new(basePos + Vector3.new(0, poleHeight * 0.5, 0)) * CFrame.Angles(0, 0, math.pi / 2),
			color = C.WarmWood,
			material = Enum.Material.Wood,
			shape = Enum.PartType.Cylinder,
			parent = streetFolder,
		})
		makePart({
			name = "PostCrossArm_" .. tostring(i),
			size = Vector3.new(4.4, 0.5, 0.5),
			cframe = CFrame.new(basePos + Vector3.new(0, poleHeight - 1.2, 0)),
			color = C.DarkOutline,
			material = Enum.Material.Metal,
			canCollide = false,
			parent = streetFolder,
		})
		local lamp = makePart({
			name = "StreetLantern_" .. tostring(i),
			size = Vector3.new(2.2, 2.2, 2.2),
			cframe = CFrame.new(basePos + Vector3.new(0, poleHeight + 1.0, 0)),
			color = Color3.fromRGB(255, 224, 168),
			material = Enum.Material.SmoothPlastic,
			shape = Enum.PartType.Ball,
			canCollide = false,
			parent = streetFolder,
		})
		makePart({
			name = "StreetLanternCap_" .. tostring(i),
			size = Vector3.new(0.32, 2.6, 2.6),
			cframe = CFrame.new(basePos + Vector3.new(0, poleHeight + 2.05, 0)) * CFrame.Angles(0, 0, math.pi / 2),
			color = C.DarkOutline,
			material = Enum.Material.Metal,
			shape = Enum.PartType.Cylinder,
			canCollide = false,
			parent = streetFolder,
		})
		local light = Instance.new("PointLight")
		light.Color = Color3.fromRGB(255, 214, 150)
		light.Brightness = 0.72
		light.Range = 18
		light.Parent = lamp
	end

	for i = 1, #polePositions do
		local nextIdx = (i % #polePositions) + 1
		local pA = polePositions[i] + Vector3.new(0, poleHeight - 1.2, 0)
		local pB = polePositions[nextIdx] + Vector3.new(0, poleHeight - 1.2, 0)
		buildDroopingWire(streetFolder, pA, pB, 3.4)
		buildDroopingWire(streetFolder, pA - Vector3.new(0, 0.85, 0), pB - Vector3.new(0, 0.85, 0), 4.0)

		if i == 1 or i == 2 or i == 3 or i == 5 or i == 6 or i == 7 then
			buildBanderitasString(streetFolder, pA - Vector3.new(0, 1.2, 0), pB - Vector3.new(0, 1.2, 0), 14, 2.0)
		end
	end

	-- Extra festive banderitas connecting court roof corners to street poles (kept high above FloorTopY + 18)
	buildBanderitasString(streetFolder, Vector3.new(-38, 24.4, -36), Vector3.new(-42, 25.0, -88), 12, 1.8)
	buildBanderitasString(streetFolder, Vector3.new(38, 24.4, -36), Vector3.new(42, 25.0, -88), 12, 1.8)
	buildBanderitasString(streetFolder, Vector3.new(-38, 24.4, 36), Vector3.new(-42, 25.0, 64), 12, 1.8)
	buildBanderitasString(streetFolder, Vector3.new(38, 24.4, 36), Vector3.new(42, 25.0, 64), 12, 1.8)
end

-- ============================================================================
-- 4. 18 ANIMATED CELEBRATING CLASSIC ROBLOX FIESTA NPCs
-- ============================================================================
local function createCelebratingNPC(
	parent: Instance,
	name: string,
	standPos: Vector3,
	lookTarget: Vector3,
	shirtColor: Color3,
	pantsColor: Color3,
	skinColor: Color3,
	hatColor: Color3?,
	phase: number
)
	local npcModel = Instance.new("Model")
	npcModel.Name = name
	npcModel.Parent = parent

	local flatLook = Vector3.new(lookTarget.X, standPos.Y, lookTarget.Z)
	local baseCF = CFrame.lookAt(standPos, flatLook)

	local torso = makePart({
		name = "Torso",
		size = Vector3.new(2.0, 2.0, 1.0),
		cframe = baseCF * CFrame.new(0, 3.0, 0),
		color = shirtColor,
		material = Enum.Material.SmoothPlastic,
		canCollide = false,
		parent = npcModel,
	})
	local head = makePart({
		name = "Head",
		size = Vector3.new(1.3, 1.3, 1.3),
		cframe = baseCF * CFrame.new(0, 4.65, 0),
		color = skinColor,
		material = Enum.Material.SmoothPlastic,
		canCollide = false,
		parent = npcModel,
	})

	-- Classic blocky smiling face on the front of the NPC Head
	local faceGui = Instance.new("SurfaceGui")
	faceGui.Name = "ClassicFace"
	faceGui.Face = Enum.NormalId.Front
	faceGui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	faceGui.PixelsPerStud = 40
	faceGui.Parent = head

	for _, ex in ipairs({ 0.24, 0.64 }) do
		local eye = Instance.new("Frame")
		eye.Position = UDim2.fromScale(ex, 0.28)
		eye.Size = UDim2.fromScale(0.13, 0.16)
		eye.BackgroundColor3 = C.DarkOutline
		eye.BorderSizePixel = 0
		eye.Parent = faceGui
		local ec = Instance.new("UICorner")
		ec.CornerRadius = UDim.new(1, 0)
		ec.Parent = eye
	end
	local smile = Instance.new("Frame")
	smile.Position = UDim2.fromScale(0.28, 0.62)
	smile.Size = UDim2.fromScale(0.44, 0.14)
	smile.BackgroundColor3 = C.DarkOutline
	smile.BorderSizePixel = 0
	smile.Parent = faceGui
	local sc = Instance.new("UICorner")
	sc.CornerRadius = UDim.new(1, 0)
	sc.Parent = smile
	local leftArm = makePart({
		name = "LeftArm",
		size = Vector3.new(0.9, 2.0, 0.9),
		cframe = baseCF * CFrame.new(-1.5, 3.0, 0),
		color = skinColor,
		material = Enum.Material.SmoothPlastic,
		canCollide = false,
		parent = npcModel,
	})
	local rightArm = makePart({
		name = "RightArm",
		size = Vector3.new(0.9, 2.0, 0.9),
		cframe = baseCF * CFrame.new(1.5, 3.0, 0),
		color = skinColor,
		material = Enum.Material.SmoothPlastic,
		canCollide = false,
		parent = npcModel,
	})
	local leftLeg = makePart({
		name = "LeftLeg",
		size = Vector3.new(0.9, 2.0, 0.9),
		cframe = baseCF * CFrame.new(-0.5, 1.0, 0),
		color = pantsColor,
		material = Enum.Material.SmoothPlastic,
		canCollide = false,
		parent = npcModel,
	})
	local rightLeg = makePart({
		name = "RightLeg",
		size = Vector3.new(0.9, 2.0, 0.9),
		cframe = baseCF * CFrame.new(0.5, 1.0, 0),
		color = pantsColor,
		material = Enum.Material.SmoothPlastic,
		canCollide = false,
		parent = npcModel,
	})

	local hat: Part? = nil
	if hatColor then
		hat = makePart({
			name = "FiestaHat",
			size = Vector3.new(0.45, 2.4, 2.4),
			cframe = baseCF * CFrame.new(0, 5.45, 0) * CFrame.Angles(0, 0, math.pi / 2),
			color = hatColor,
			material = Enum.Material.SmoothPlastic,
			shape = Enum.PartType.Cylinder,
			canCollide = false,
			parent = npcModel,
		})
	end

	npcModel.PrimaryPart = torso

	table.insert(animatedNPCs, {
		baseCF = baseCF,
		phase = phase,
		hopHeight = 0.55 + (phase % 0.5),
		waveSpeed = 5.2 + (phase % 1.9),
		torso = torso,
		head = head,
		leftArm = leftArm,
		rightArm = rightArm,
		leftLeg = leftLeg,
		rightLeg = rightLeg,
		hat = hat,
	})
end

local function buildCelebratingNPCs(root: Folder)
	local npcFolder = Instance.new("Folder")
	npcFolder.Name = "NPCs"
	npcFolder.Parent = root

	local skinWarm = Color3.fromRGB(232, 184, 142)
	local skinTan = Color3.fromRGB(205, 152, 112)
	local jeansBlue = Color3.fromRGB(52, 92, 156)
	local darkShorts = Color3.fromRGB(60, 58, 66)

	local stagePos = GameConfig.Environment.StagePos
	local stageCF = CFrame.lookAt(stagePos, Vector3.new(0, stagePos.Y, 0))
	local tumbangPad = GameConfig.Minigames.TumbangPreso.entryPadPos
	local luksongPad = GameConfig.Minigames.LuksongTinik.entryPadPos

	local specs = {
		-- 5 cheering on the visible court bleachers
		{ name = "BleacherFan_1", pos = Vector3.new(-28, 3.7, 28.5), look = Vector3.new(0, 3.7, 0), shirt = C.FiestaRed, pants = jeansBlue, skin = skinWarm, hat = C.SunYellow },
		{ name = "BleacherFan_2", pos = Vector3.new(-18, 5.15, 30.7), look = Vector3.new(0, 5.15, 0), shirt = C.SkyBlue, pants = darkShorts, skin = skinTan, hat = nil },
		{ name = "BleacherFan_3", pos = Vector3.new(17, 3.7, 28.5), look = Vector3.new(0, 3.7, 0), shirt = C.SunYellow, pants = jeansBlue, skin = skinWarm, hat = C.FiestaRed },
		{ name = "BleacherFan_4", pos = Vector3.new(27, 5.15, 30.7), look = Vector3.new(0, 5.15, 0), shirt = C.LeafGreen, pants = darkShorts, skin = skinTan, hat = C.SunYellow },
		{ name = "BleacherFan_5", pos = Vector3.new(-22, 3.7, -28.5), look = Vector3.new(0, 3.7, 0), shirt = C.FiestaRed, pants = jeansBlue, skin = skinWarm, hat = nil },
		-- 3 cheering beside Tumbang Preso & Luksong Tinik pads
		{ name = "TumbangCheer_1", pos = Vector3.new(tumbangPad.X - 6, 2.0, tumbangPad.Z + 11), look = GameConfig.ZoneGeometry.TumbangPreso.CanBasePos, shirt = C.FiestaRed, pants = jeansBlue, skin = skinWarm, hat = C.SunYellow },
		{ name = "TumbangCheer_2", pos = Vector3.new(tumbangPad.X - 6, 2.0, tumbangPad.Z - 11), look = GameConfig.ZoneGeometry.TumbangPreso.CanBasePos, shirt = C.SunYellow, pants = darkShorts, skin = skinTan, hat = C.SkyBlue },
		{ name = "LuksongCheer_1", pos = Vector3.new(luksongPad.X - 8, 2.0, luksongPad.Z + 6), look = GameConfig.Minigames.LuksongTinik.centerPos, shirt = C.LeafGreen, pants = jeansBlue, skin = skinWarm, hat = C.FiestaRed },
		-- 2 at the Sari-Sari Store (derived cleanly from ShopOriginCFrame, zero counter clipping)
		{
			name = "StoreTindera",
			pos = (GameConfig.Plaza.ShopOriginCFrame * CFrame.new(0, 2.5, 1.6)).Position,
			look = (GameConfig.Plaza.ShopOriginCFrame * CFrame.new(0, 2.5, -10)).Position,
			shirt = C.LeafGreen,
			pants = darkShorts,
			skin = skinTan,
			hat = C.SunYellow,
		},
		{
			name = "StoreTambay",
			pos = (GameConfig.Plaza.ShopOriginCFrame * CFrame.new(-9.6, 0, -5.5)).Position,
			look = GameConfig.Plaza.ShopBoothPos,
			shirt = C.SkyBlue,
			pants = jeansBlue,
			skin = skinWarm,
			hat = nil,
		},
		-- 4 celebrating on/by the Fiesta Stage & raised apron (derived from StagePos)
		{ name = "StageHost", pos = (stageCF * CFrame.new(0, 3.2, 0)).Position, look = Vector3.new(0, 5.2, 0), shirt = C.SunYellow, pants = darkShorts, skin = skinWarm, hat = C.FiestaRed },
		{ name = "StageApronCheer", pos = (stageCF * CFrame.new(6, 2.2, -8.5)).Position, look = Vector3.new(0, 4.2, 0), shirt = C.FiestaRed, pants = jeansBlue, skin = skinTan, hat = C.SunYellow },
		{ name = "StageCheer_1", pos = (stageCF * CFrame.new(-7, 0, -16)).Position, look = stagePos, shirt = C.SkyBlue, pants = jeansBlue, skin = skinTan, hat = nil },
		{ name = "StageCheer_2", pos = (stageCF * CFrame.new(7, 0, -16)).Position, look = stagePos, shirt = C.LeafGreen, pants = darkShorts, skin = skinWarm, hat = C.SkyBlue },
		-- 4 running & enjoying the Market Food Stalls
		{ name = "VendorBibingka", pos = Vector3.new(28, 2.0, -78), look = Vector3.new(18, 2.0, -46), shirt = C.SunYellow, pants = darkShorts, skin = skinTan, hat = C.FiestaRed },
		{ name = "VendorFishball", pos = Vector3.new(-40, 2.0, 60), look = Vector3.new(-20, 2.0, 30), shirt = C.FiestaRed, pants = jeansBlue, skin = skinWarm, hat = C.SunYellow },
		{ name = "VendorPuto", pos = Vector3.new(40, 2.0, 60), look = Vector3.new(20, 2.0, 30), shirt = C.LeafGreen, pants = darkShorts, skin = skinTan, hat = nil },
		{ name = "VendorSamalamig", pos = Vector3.new(-28, 2.0, -78), look = Vector3.new(-18, 2.0, -46), shirt = C.SkyBlue, pants = jeansBlue, skin = skinWarm, hat = C.SunYellow },
		-- 3 sightseeing & cheering on the Footbridge & Lookout Plaza
		{ name = "BridgeSightseer_1", pos = Vector3.new(4.2, 6.65, -121), look = Vector3.new(-20, 6.65, -121), shirt = C.SkyBlue, pants = jeansBlue, skin = skinTan, hat = C.SunYellow },
		{ name = "BridgeSightseer_2", pos = Vector3.new(-4.2, 6.65, -126), look = Vector3.new(20, 6.65, -126), shirt = C.FiestaRed, pants = darkShorts, skin = skinWarm, hat = nil },
		{ name = "LookoutGreeter", pos = Vector3.new(12, 2.3, -154), look = Vector3.new(0, 2.3, -140), shirt = C.SunYellow, pants = jeansBlue, skin = skinWarm, hat = C.FiestaRed },
	}

	for i, s in ipairs(specs) do
		createCelebratingNPC(npcFolder, s.name, s.pos, s.look, s.shirt, s.pants, s.skin, s.hat, i * 0.75)
	end
end

-- ============================================================================
-- 5. SARI-SARI STORE & 4 MINIGAME BOOTHS (EXACT CONTROLLER ALIGNMENT)
-- ============================================================================
local function buildSariSariStore(root: Folder)
	local shopFolder = Instance.new("Folder")
	shopFolder.Name = "SariSariStore"
	shopFolder.Parent = root

	-- Single shared origin CFrame from GameConfig so building, awning, sign, & pad stay 100% aligned
	local shopCF = GameConfig.Plaza.ShopOriginCFrame
	local padCF = GameConfig.Plaza.ShopPadCFrame

	local darkWood = Color3.fromRGB(108, 68, 38)
	makePart({
		name = "StoreBasePlinth",
		size = Vector3.new(15.6, 0.5, 9.1),
		cframe = shopCF * CFrame.new(0, 0.25, 0),
		color = darkWood,
		material = Enum.Material.Wood,
		parent = shopFolder,
	})
	makePart({
		name = "StoreBase",
		size = Vector3.new(15, 4.5, 8.5),
		cframe = shopCF * CFrame.new(0, 2.25, 0),
		color = C.Cream,
		material = Enum.Material.SmoothPlastic,
		parent = shopFolder,
	})
	makePart({
		name = "StoreFrontWainscot",
		size = Vector3.new(13.6, 2.6, 0.22),
		cframe = shopCF * CFrame.new(0, 2.0, -4.3),
		color = C.FiestaRed,
		material = Enum.Material.SmoothPlastic,
		canCollide = false,
		parent = shopFolder,
	})
	makePart({
		name = "StoreFrontMolding",
		size = Vector3.new(14.2, 0.28, 0.3),
		cframe = shopCF * CFrame.new(0, 3.45, -4.32),
		color = C.SunYellow,
		material = Enum.Material.SmoothPlastic,
		canCollide = false,
		parent = shopFolder,
	})
	makePart({
		name = "StoreCounterTrim",
		size = Vector3.new(15.8, 0.48, 9.3),
		cframe = shopCF * CFrame.new(0, 4.65, 0),
		color = C.WarmWood,
		material = Enum.Material.WoodPlanks,
		parent = shopFolder,
	})
	makePart({
		name = "StoreBackWall",
		size = Vector3.new(15, 10.5, 1.2),
		cframe = shopCF * CFrame.new(0, 5.25, 3.8),
		color = C.WarmWood,
		material = Enum.Material.WoodPlanks,
		parent = shopFolder,
	})
	makePart({
		name = "StoreBackShelf",
		size = Vector3.new(12.6, 0.32, 1.4),
		cframe = shopCF * CFrame.new(0, 6.8, 2.6),
		color = darkWood,
		material = Enum.Material.Wood,
		canCollide = false,
		parent = shopFolder,
	})
	for _, xOff in ipairs({ -6.8, 6.8 }) do
		makePart({
			name = "StorePost",
			size = Vector3.new(1.05, 10.5, 1.05),
			cframe = shopCF * CFrame.new(xOff, 5.25, -3.6),
			color = C.WarmWood,
			material = Enum.Material.Wood,
			parent = shopFolder,
		})
		makePart({
			name = "StorePostCollar",
			size = Vector3.new(1.3, 0.55, 1.3),
			cframe = shopCF * CFrame.new(xOff, 9.75, -3.6),
			color = darkWood,
			material = Enum.Material.Wood,
			canCollide = false,
			parent = shopFolder,
		})
		-- Warm amber SmoothPlastic hanging stall lantern (no white-out glare)
		local lantern = makePart({
			name = "StoreLantern",
			size = Vector3.new(1.15, 1.15, 1.15),
			cframe = shopCF * CFrame.new(xOff * 0.72, 8.9, -4.4),
			color = Color3.fromRGB(255, 224, 168),
			material = Enum.Material.SmoothPlastic,
			shape = Enum.PartType.Ball,
			canCollide = false,
			parent = shopFolder,
		})
		if xOff < 0 then
			local light = Instance.new("PointLight")
			light.Color = Color3.fromRGB(255, 214, 150)
			light.Brightness = 0.65
			light.Range = 16
			light.Parent = lantern
		end
	end
	makePart({
		name = "StoreAwningBeam",
		size = Vector3.new(15.6, 0.65, 0.65),
		cframe = shopCF * CFrame.new(0, 10.05, -3.6),
		color = darkWood,
		material = Enum.Material.Wood,
		canCollide = false,
		parent = shopFolder,
	})
	for i = 1, 5 do
		local xOff = -6.0 + (i - 1) * 3.0
		local stripeColor = if i % 2 == 1 then C.FiestaRed else C.SunYellow
		makePart({
			name = "AwningStripe_" .. tostring(i),
			size = Vector3.new(3.0, 0.7, 10.4),
			cframe = shopCF * CFrame.new(xOff, 10.6, -0.4) * CFrame.Angles(math.rad(10), 0, 0),
			color = stripeColor,
			material = Enum.Material.SmoothPlastic,
			parent = shopFolder,
		})
	end
	makePart({
		name = "AwningFasciaTrim",
		size = Vector3.new(15.4, 0.45, 0.35),
		cframe = shopCF * CFrame.new(0, 9.7, -5.5),
		color = C.Cream,
		material = Enum.Material.SmoothPlastic,
		canCollide = false,
		parent = shopFolder,
	})
	-- High overhead SurfaceGui sign mounted on twin roof-post extensions (Y = FloorTopY + 16.0 = 18.0)
	for _, xOff in ipairs({ -6.8, 6.8 }) do
		makePart({
			name = "StoreSignPost",
			size = Vector3.new(0.85, 6.2, 0.85),
			cframe = shopCF * CFrame.new(xOff, 13.4, -5.2),
			color = darkWood,
			material = Enum.Material.Wood,
			canCollide = false,
			parent = shopFolder,
		})
	end
	makePart({
		name = "StoreSignFrame",
		size = Vector3.new(15.8, 3.3, 0.35),
		cframe = shopCF * CFrame.new(0, 16.0, -5.3),
		color = darkWood,
		material = Enum.Material.Wood,
		canCollide = false,
		parent = shopFolder,
	})
	local storeSign = makePart({
		name = "StoreAwningSign",
		size = Vector3.new(15.2, 2.8, 0.5),
		cframe = shopCF * CFrame.new(0, 16.0, -5.35),
		color = C.FiestaRed,
		material = Enum.Material.SmoothPlastic,
		canCollide = false,
		parent = shopFolder,
	})
	createFasciaSurfaceGui(storeSign, Enum.NormalId.Front, "SARI-SARI STORE", "AURAS, HATS & BOOSTS!", C.FiestaRed)
	createFasciaSurfaceGui(storeSign, Enum.NormalId.Back, "SARI-SARI STORE", "AURAS, HATS & BOOSTS!", C.FiestaRed)
	for i, jarColor in ipairs({ C.FiestaRed, C.SkyBlue, C.LeafGreen, C.SunYellow }) do
		local jx = -3.6 + (i - 1) * 2.4
		makePart({
			name = "Garapon_" .. tostring(i),
			size = Vector3.new(1.75, 1.3, 1.3),
			cframe = shopCF * CFrame.new(jx, 5.75, -2.8) * CFrame.Angles(0, 0, math.pi / 2),
			color = jarColor,
			material = Enum.Material.Glass,
			transparency = 0.14,
			shape = Enum.PartType.Cylinder,
			canCollide = false,
			parent = shopFolder,
		})
		makePart({
			name = "GaraponLid_" .. tostring(i),
			size = Vector3.new(0.24, 1.38, 1.38),
			cframe = shopCF * CFrame.new(jx, 6.72, -2.8) * CFrame.Angles(0, 0, math.pi / 2),
			color = C.Cream,
			material = Enum.Material.SmoothPlastic,
			shape = Enum.PartType.Cylinder,
			canCollide = false,
			parent = shopFolder,
		})
	end

	buildBanderitasString(
		shopFolder,
		(shopCF * CFrame.new(-7.2, 9.2, -5.4)).Position,
		(shopCF * CFrame.new(7.2, 9.2, -5.4)).Position,
		8,
		0.8
	)

	-- Glowing Shop Pad aligned directly with ShopOriginCFrame right in front of the counter (overhead sign only)
	local pad = createEntryPad(
		shopFolder,
		"ShopPad",
		padCF.Position,
		C.SunYellow,
		"SARI-SARI STORE",
		"RARITY AURAS, HATS & BOOSTS!",
		padCF,
		true
	)
	pad:SetAttribute("PadType", "Shop")
end

local function buildPaloSeboBooth(root: Folder)
	local folder = Instance.new("Folder")
	folder.Name = "PaloSebo"
	folder.Parent = root

	local def = GameConfig.Minigames.PaloSebo
	local geo = GameConfig.ZoneGeometry.PaloSebo
	local floorY = GameConfig.Plaza.FloorTopY
	local base = Vector3.new(geo.PoleBasePos.X, floorY, geo.PoleBasePos.Z)
	local poleHeight = math.max(geo.PoleHeight or 46, 46)

	makePart({
		name = "LandingMat",
		size = Vector3.new(1.0, geo.MatRadius * 2, geo.MatRadius * 2),
		cframe = CFrame.new(base + Vector3.new(0, 0.5, 0)) * CFrame.Angles(0, 0, math.pi / 2),
		color = C.FiestaRed,
		material = Enum.Material.SmoothPlastic,
		shape = Enum.PartType.Cylinder,
		parent = folder,
	})
	makePart({
		name = "LandingMatInner",
		size = Vector3.new(1.06, geo.MatRadius * 1.4, geo.MatRadius * 1.4),
		cframe = CFrame.new(base + Vector3.new(0, 0.52, 0)) * CFrame.Angles(0, 0, math.pi / 2),
		color = C.SunYellow,
		material = Enum.Material.SmoothPlastic,
		shape = Enum.PartType.Cylinder,
		canCollide = false,
		parent = folder,
	})

	-- Sturdy wooden base brace & 4 angled timber buttresses anchoring the 46-stud pole
	local braceWood = Color3.fromRGB(118, 76, 42)
	makePart({
		name = "PoleBasePlinth",
		size = Vector3.new(1.4, geo.PoleRadius * 5.2, geo.PoleRadius * 5.2),
		cframe = CFrame.new(base + Vector3.new(0, 1.3, 0)) * CFrame.Angles(0, 0, math.pi / 2),
		color = braceWood,
		material = Enum.Material.WoodPlanks,
		shape = Enum.PartType.Cylinder,
		parent = folder,
	})
	makePart({
		name = "PoleBaseCollar",
		size = Vector3.new(2.2, geo.PoleRadius * 3.1, geo.PoleRadius * 3.1),
		cframe = CFrame.new(base + Vector3.new(0, 2.4, 0)) * CFrame.Angles(0, 0, math.pi / 2),
		color = C.WarmWood,
		material = Enum.Material.Wood,
		shape = Enum.PartType.Cylinder,
		parent = folder,
	})
	for i = 0, 3 do
		local ang = math.rad(i * 90 + 45)
		makePart({
			name = "PoleBaseBrace_" .. tostring(i + 1),
			size = Vector3.new(0.65, 3.8, 0.65),
			cframe = CFrame.new(base + Vector3.new(0, 2.1, 0))
				* CFrame.Angles(0, ang, 0)
				* CFrame.new(0, 0, -1.75)
				* CFrame.Angles(math.rad(-32), 0, 0),
			color = braceWood,
			material = Enum.Material.Wood,
			parent = folder,
		})
	end

	-- 46-stud glossy greased bamboo pole (Reflectance = 0.25)
	makePart({
		name = "BambooPole",
		size = Vector3.new(poleHeight, geo.PoleRadius * 2.2, geo.PoleRadius * 2.2),
		cframe = CFrame.new(base + Vector3.new(0, poleHeight * 0.5, 0)) * CFrame.Angles(0, 0, math.pi / 2),
		color = C.Bamboo,
		material = Enum.Material.SmoothPlastic,
		reflectance = 0.25,
		shape = Enum.PartType.Cylinder,
		parent = folder,
	})

	-- Segmented bamboo nodes every ~4 studs up the full 46-stud pole
	for h = 4, poleHeight - 2, 4 do
		local isMilestone = (h % 12 == 0)
		makePart({
			name = "BambooRing_" .. tostring(h),
			size = Vector3.new(0.42, geo.PoleRadius * 2.52, geo.PoleRadius * 2.52),
			cframe = CFrame.new(base + Vector3.new(0, h, 0)) * CFrame.Angles(0, 0, math.pi / 2),
			color = if isMilestone then C.SunYellow else Color3.fromRGB(112, 138, 46),
			material = Enum.Material.SmoothPlastic,
			reflectance = 0.2,
			shape = Enum.PartType.Cylinder,
			canCollide = false,
			parent = folder,
		})
	end

	-- Festive summit prize hoop, gold finial & fluttering multi-color ribbons at Y = FloorTopY + 46
	local topPos = Vector3.new(base.X, floorY + poleHeight, base.Z)
	local hoopRadius = 2.6
	makePart({
		name = "PoleSummitCap",
		size = Vector3.new(0.9, geo.PoleRadius * 2.8, geo.PoleRadius * 2.8),
		cframe = CFrame.new(topPos) * CFrame.Angles(0, 0, math.pi / 2),
		color = C.WarmWood,
		material = Enum.Material.Wood,
		shape = Enum.PartType.Cylinder,
		canCollide = false,
		parent = folder,
	})
	for s = 0, 3 do
		local spokeAng = math.rad(s * 90)
		makePart({
			name = "PrizeHoopSpoke_" .. tostring(s + 1),
			size = Vector3.new(0.24, 0.24, hoopRadius * 2),
			cframe = CFrame.new(topPos + Vector3.new(0, 0.1, 0)) * CFrame.Angles(0, spokeAng, 0),
			color = C.WarmWood,
			material = Enum.Material.Wood,
			canCollide = false,
			parent = folder,
		})
	end
	for s = 0, 7 do
		local segAng = math.rad(s * 45)
		local segPos = topPos + Vector3.new(math.cos(segAng) * hoopRadius, 0.1, math.sin(segAng) * hoopRadius)
		makePart({
			name = "PrizeHoopSeg_" .. tostring(s + 1),
			size = Vector3.new(0.32, 0.36, 2.2),
			cframe = CFrame.new(segPos) * CFrame.Angles(0, -segAng, 0),
			color = if s % 2 == 0 then C.SunYellow else C.FiestaRed,
			material = Enum.Material.SmoothPlastic,
			canCollide = false,
			parent = folder,
		})
		local ribColor = BANDERITAS_COLORS[(s % #BANDERITAS_COLORS) + 1]
		local ribBaseCF = CFrame.new(segPos + Vector3.new(0, -2.0, 0))
			* CFrame.Angles(0, -segAng, math.rad(12))
		local ribbon = makePart({
			name = "SummitRibbon_" .. tostring(s + 1),
			size = Vector3.new(0.14, 3.8, 0.58),
			cframe = ribBaseCF,
			color = ribColor,
			material = Enum.Material.SmoothPlastic,
			canCollide = false,
			parent = folder,
		})
		table.insert(animatedSummitRibbons, {
			part = ribbon,
			baseCF = ribBaseCF,
			phase = s * 0.85,
		})
	end
	makePart({
		name = "PrizeStar",
		size = Vector3.new(2.8, 2.8, 2.8),
		cframe = CFrame.new(topPos + Vector3.new(0, 1.9, 0)),
		color = C.SunYellow,
		material = Enum.Material.SmoothPlastic,
		reflectance = 0.2,
		shape = Enum.PartType.Ball,
		canCollide = false,
		parent = folder,
	})
	makePart({
		name = "SummitFlag",
		size = Vector3.new(5.8, 3.0, 0.32),
		cframe = CFrame.new(topPos + Vector3.new(3.1, 1.5, 0)),
		color = C.FiestaRed,
		material = Enum.Material.SmoothPlastic,
		canCollide = false,
		parent = folder,
	})

	buildBoothBeacon(folder, base, def.accentColor, poleHeight + 5)

	-- Overhead entrance arch sign at Y = FloorTopY + 16.0 = 18.0 (unobstructed ground sightlines)
	local paloArchCF = CFrame.lookAt(
		Vector3.new(def.entryPadPos.X, floorY, def.entryPadPos.Z),
		Vector3.new(0, floorY, 0)
	)
	buildOverheadSignArch(folder, "PaloSeboArch", paloArchCF, 14.5, 16.0, def.title, "PRESS [E] TO CLIMB!", def.accentColor)

	local pad = createEntryPad(folder, "EntryPad", def.entryPadPos, def.accentColor, def.title, "PRESS [E] TO PLAY!", nil, true)
	pad:SetAttribute("MinigameId", def.id)
end

local function buildTumbangPresoBooth(root: Folder)
	local folder = Instance.new("Folder")
	folder.Name = "TumbangPreso"
	folder.Parent = root

	local def = GameConfig.Minigames.TumbangPreso
	local geo = GameConfig.ZoneGeometry.TumbangPreso
	local laneZ = geo.LaneZ

	makePart({
		name = "LaneDeck",
		size = Vector3.new(48, 0.4, 24),
		cframe = CFrame.new(geo.ThrowLineX + 9, 2.05, laneZ),
		color = Color3.fromRGB(230, 222, 200),
		material = Enum.Material.Plastic,
		topStuds = true,
		parent = folder,
	})

	-- Primary ThrowLine (Line 1) plus unlockable Line 2 (Champion) & Line 3 (Legend)
	makePart({
		name = "ThrowLine",
		size = Vector3.new(0.9, 0.48, 19),
		cframe = CFrame.new(geo.ThrowLineX, 2.08, laneZ),
		color = C.White,
		material = Enum.Material.Neon,
		canCollide = false,
		parent = folder,
	})
	for _, lineDef in ipairs(GameConfig.ThrowLines) do
		local isStarter = (lineDef.id == 1)
		makePart({
			name = "ThrowLine_" .. tostring(lineDef.id),
			size = Vector3.new(0.85, 0.5, 19),
			cframe = CFrame.new(lineDef.throwLineX, 2.09, laneZ),
			color = if isStarter then lineDef.color else Color3.fromRGB(142, 138, 130),
			material = if isStarter then Enum.Material.Neon else Enum.Material.SmoothPlastic,
			transparency = if isStarter then 0 else 0.35,
			canCollide = false,
			parent = folder,
		})
	end

	makePart({
		name = "TargetCircle",
		size = Vector3.new(0.5, 9.5, 9.5),
		cframe = CFrame.new(geo.CanBasePos + Vector3.new(0, 0.08, 0)) * CFrame.Angles(0, 0, math.pi / 2),
		color = C.SkyBlue,
		material = Enum.Material.Neon,
		shape = Enum.PartType.Cylinder,
		canCollide = false,
		parent = folder,
	})

	local can = makePart({
		name = "TinCan",
		size = Vector3.new(geo.CanHeight, geo.CanRadius * 2, geo.CanRadius * 2),
		cframe = CFrame.new(geo.CanBasePos + Vector3.new(0, geo.CanHeight * 0.5 + 0.3, 0)) * CFrame.Angles(0, 0, math.pi / 2),
		color = Color3.fromRGB(210, 218, 226),
		material = Enum.Material.Metal,
		shape = Enum.PartType.Cylinder,
		canCollide = false,
		parent = folder,
	})
	local stripe = makePart({
		name = "CanStripe",
		size = Vector3.new(geo.CanHeight * 0.48, geo.CanRadius * 2.06, geo.CanRadius * 2.06),
		cframe = can.CFrame,
		color = C.FiestaRed,
		material = Enum.Material.SmoothPlastic,
		shape = Enum.PartType.Cylinder,
		canCollide = false,
		parent = can,
	})
	local weld = Instance.new("WeldConstraint")
	weld.Part0 = can
	weld.Part1 = stripe
	weld.Parent = can

	makePart({
		name = "BackstopFence",
		size = Vector3.new(1.5, 8.5, 24),
		cframe = CFrame.new(geo.CanBasePos.X + 9, 6.25, laneZ),
		color = C.WarmWood,
		material = Enum.Material.WoodPlanks,
		parent = folder,
	})

	buildBoothBeacon(folder, geo.CanBasePos, def.accentColor, 6)

	-- Overhead lane entrance arch sign at Y = FloorTopY + 16.0 = 18.0 (posts outside the 19-stud throw line)
	local floorY = GameConfig.Plaza.FloorTopY
	local tumbangArchCF = CFrame.lookAt(
		Vector3.new(def.entryPadPos.X, floorY, laneZ),
		Vector3.new(0, floorY, 0)
	)
	buildOverheadSignArch(folder, "TumbangPresoArch", tumbangArchCF, 22.0, 16.0, def.title, "PRESS [E] TO THROW!", def.accentColor)

	local pad = createEntryPad(folder, "EntryPad", def.entryPadPos, def.accentColor, def.title, "PRESS [E] TO PLAY!", nil, true)
	pad:SetAttribute("MinigameId", def.id)
end

local function buildLuksongTinikBooth(root: Folder)
	local folder = Instance.new("Folder")
	folder.Name = "LuksongTinik"
	folder.Parent = root

	local def = GameConfig.Minigames.LuksongTinik
	local geo = GameConfig.ZoneGeometry.LuksongTinik
	local lz = geo.LaneZ
	-- Expanded runway: LaneStartX = 44, BarX = 64 (20-stud approach), LaneEndX = 80 (16-stud landing zone)
	local laneStartX = math.min(geo.LaneStartX or 44, 44)
	local barX = geo.BarX or 64
	local laneEndX = math.max(geo.LaneEndX or 80, 80)
	local laneCenterX = (laneStartX + laneEndX) * 0.5
	local laneLen = math.abs(laneEndX - laneStartX) + 8
	local runDir = if laneEndX >= laneStartX then 1 else -1

	-- Painted running lane deck (wide windup + padded landing runway)
	makePart({
		name = "JumpLane",
		size = Vector3.new(laneLen, 0.4, 18.5),
		cframe = CFrame.new(laneCenterX, 2.05, lz),
		color = Color3.fromRGB(220, 245, 224),
		material = Enum.Material.SmoothPlastic,
		parent = folder,
	})

	-- Crisp painted lane borders (LeafGreen outer + White inner stripes)
	for _, zSide in ipairs({ -1, 1 }) do
		makePart({
			name = "LaneBorderOuter",
			size = Vector3.new(laneLen, 0.46, 0.9),
			cframe = CFrame.new(laneCenterX, 2.08, lz + zSide * 8.8),
			color = C.LeafGreen,
			material = Enum.Material.SmoothPlastic,
			canCollide = false,
			parent = folder,
		})
		makePart({
			name = "LaneBorderWhite",
			size = Vector3.new(laneLen, 0.48, 0.35),
			cframe = CFrame.new(laneCenterX, 2.09, lz + zSide * 8.0),
			color = C.White,
			material = Enum.Material.SmoothPlastic,
			canCollide = false,
			parent = folder,
		})

		-- Colorful sideline fiesta flags along both sides of the expanded runway
		for i, xFlag in ipairs({
			laneStartX + runDir * 1,
			laneStartX + runDir * 10,
			barX - runDir * 4,
			barX + runDir * 6,
			laneEndX - runDir * 1,
		}) do
			local fColor = BANDERITAS_COLORS[((i - 1) % #BANDERITAS_COLORS) + 1]
			makePart({
				name = "SidelineFlagPost",
				size = Vector3.new(0.28, 4.6, 0.28),
				cframe = CFrame.new(xFlag, 4.3, lz + zSide * 9.6),
				color = C.WarmWood,
				material = Enum.Material.Wood,
				canCollide = false,
				parent = folder,
			})
			makePart({
				name = "SidelineFlag",
				size = Vector3.new(1.8, 1.1, 0.16),
				cframe = CFrame.new(xFlag + runDir * 0.9, 6.0, lz + zSide * 9.6),
				color = fColor,
				material = Enum.Material.SmoothPlastic,
				canCollide = false,
				parent = folder,
			})
		end
	end

	-- Start line & dashed approach runway stripes (20-stud windup from LaneStartX=44 to BarX=64)
	makePart({
		name = "StartLine",
		size = Vector3.new(0.8, 0.5, 15.2),
		cframe = CFrame.new(laneStartX, 2.1, lz),
		color = C.LeafGreen,
		material = Enum.Material.SmoothPlastic,
		canCollide = false,
		parent = folder,
	})
	for s = 1, 3 do
		local stripeX = laneStartX + runDir * (s * 3.8)
		makePart({
			name = "ApproachStripe_" .. tostring(s),
			size = Vector3.new(2.2, 0.48, 0.42),
			cframe = CFrame.new(stripeX, 2.09, lz),
			color = C.White,
			material = Enum.Material.SmoothPlastic,
			canCollide = false,
			parent = folder,
		})
	end

	-- Crisp chalk takeoff foul line & golden takeoff zone (well ahead of BarX so players never clip)
	makePart({
		name = "ChalkFoulLine",
		size = Vector3.new(0.85, 0.52, 15.4),
		cframe = CFrame.new(barX - runDir * 3.0, 2.1, lz),
		color = C.White,
		material = Enum.Material.SmoothPlastic,
		canCollide = false,
		parent = folder,
	})
	makePart({
		name = "TakeoffZone",
		size = Vector3.new(6.8, 0.48, 14.4),
		cframe = CFrame.new(barX - runDir * 6.8, 2.08, lz),
		color = C.SunYellow,
		material = Enum.Material.SmoothPlastic,
		transparency = 0.15,
		canCollide = false,
		parent = folder,
	})

	-- Cushioned padded landing mat across the 16-stud landing zone beyond the hurdle (BarX+3 .. LaneEndX)
	local matCenterX = barX + runDir * 9.6
	makePart({
		name = "LandingMatPad",
		size = Vector3.new(12.8, 0.58, 14.6),
		cframe = CFrame.new(matCenterX, 2.18, lz),
		color = C.CourtBlue,
		material = Enum.Material.SmoothPlastic,
		parent = folder,
	})
	makePart({
		name = "LandingMatCushion",
		size = Vector3.new(11.2, 0.64, 12.8),
		cframe = CFrame.new(matCenterX, 2.21, lz),
		color = C.SkyBlue,
		material = Enum.Material.Fabric,
		canCollide = false,
		parent = folder,
	})
	makePart({
		name = "LandingMatStripe",
		size = Vector3.new(0.7, 0.66, 12.8),
		cframe = CFrame.new(laneEndX - runDir * 1.4, 2.22, lz),
		color = C.SunYellow,
		material = Enum.Material.SmoothPlastic,
		canCollide = false,
		parent = folder,
	})

	-- Twin bamboo hurdle posts with sturdy wood base collars
	for _, zOff in ipairs({ -7.2, 7.2 }) do
		makePart({
			name = "HurdlePostBase",
			size = Vector3.new(1.9, 0.75, 1.9),
			cframe = CFrame.new(barX, 2.55, lz + zOff),
			color = Color3.fromRGB(112, 74, 42),
			material = Enum.Material.Wood,
			parent = folder,
		})
		makePart({
			name = "HurdlePost",
			size = Vector3.new(14, 1.1, 1.1),
			cframe = CFrame.new(barX, 9, lz + zOff) * CFrame.Angles(0, 0, math.pi / 2),
			color = C.WarmWood,
			material = Enum.Material.Wood,
			shape = Enum.PartType.Cylinder,
			parent = folder,
		})
	end

	-- 6 Stacked solid 3D bamboo/foam "Tinik" hurdle segments (dynamically stacked per round)
	for i = 1, 6 do
		local segVisible = (i <= 2)
		makePart({
			name = "TinikSegment_" .. tostring(i),
			size = Vector3.new(0.9, 0.76, 13.8),
			cframe = CFrame.new(barX, 2 + (i - 0.5) * 0.95, lz),
			color = if i % 2 == 1 then C.Bamboo else C.SunYellow,
			material = Enum.Material.SmoothPlastic,
			transparency = if segVisible then 0 else 1,
			canCollide = false,
			parent = folder,
		})
	end

	makePart({
		name = "JumpBar",
		size = Vector3.new(1.0, 1.0, 14.0),
		cframe = CFrame.new(barX, 2 + geo.BaseBarHeight, lz),
		color = C.LeafGreen,
		material = Enum.Material.Neon,
		canCollide = false,
		parent = folder,
	})

	buildBoothBeacon(folder, Vector3.new(barX, 2, lz), def.accentColor, 14)

	-- Overhead entrance arch sign at Y = FloorTopY + 16.0 = 18.0 (clear of jump lane & hurdle bar)
	local floorY = GameConfig.Plaza.FloorTopY
	local luksongArchCF = CFrame.lookAt(
		Vector3.new(def.entryPadPos.X, floorY, def.entryPadPos.Z),
		Vector3.new(0, floorY, 0)
	)
	buildOverheadSignArch(folder, "LuksongTinikArch", luksongArchCF, 14.5, 16.0, def.title, "PRESS [E] TO JUMP!", def.accentColor)

	local pad = createEntryPad(folder, "EntryPad", def.entryPadPos, def.accentColor, def.title, "PRESS [E] TO PLAY!", nil, true)
	pad:SetAttribute("MinigameId", def.id)
end

local function buildHampasPalayokBooth(root: Folder)
	local folder = Instance.new("Folder")
	folder.Name = "HampasPalayok"
	folder.Parent = root

	local def = GameConfig.Minigames.HampasPalayok
	local geo = GameConfig.ZoneGeometry.HampasPalayok
	local center = geo.ArchCenterPos
	local archCF = CFrame.lookAt(center, Vector3.new(geo.PlayerPos.X, center.Y, geo.PlayerPos.Z))

	makePart({
		name = "PalayokMat",
		size = Vector3.new(0.5, 26, 26),
		cframe = CFrame.new(center + Vector3.new(0, 0.2, 0)) * CFrame.Angles(0, 0, math.pi / 2),
		color = C.Cream,
		material = Enum.Material.Plastic,
		shape = Enum.PartType.Cylinder,
		parent = folder,
	})

	for _, xOff in ipairs({ -9.5, 9.5 }) do
		makePart({
			name = "ArchPost",
			size = Vector3.new(geo.ArchHeight, 1.4, 1.4),
			cframe = archCF * CFrame.new(xOff, geo.ArchHeight * 0.5, 0) * CFrame.Angles(0, 0, math.pi / 2),
			color = C.WarmWood,
			material = Enum.Material.Wood,
			shape = Enum.PartType.Cylinder,
			parent = folder,
		})
	end
	makePart({
		name = "ArchCrossbar",
		size = Vector3.new(21, 1.5, 1.5),
		cframe = archCF * CFrame.new(0, geo.ArchHeight, 0),
		color = C.WarmWood,
		material = Enum.Material.Wood,
		parent = folder,
	})
	-- High overhead SurfaceGui sign mounted on ArchCrossbar (Y = FloorTopY + 17.8 = 19.8)
	local palayokSign = makePart({
		name = "HampasPalayokOverheadSign",
		size = Vector3.new(16.0, 2.8, 0.5),
		cframe = archCF * CFrame.new(0, geo.ArchHeight - 0.2, -0.85),
		color = def.accentColor,
		material = Enum.Material.SmoothPlastic,
		canCollide = false,
		parent = folder,
	})
	createFasciaSurfaceGui(palayokSign, Enum.NormalId.Front, def.title, "PRESS [E] TO SWING!", def.accentColor)
	createFasciaSurfaceGui(palayokSign, Enum.NormalId.Back, def.title, "PRESS [E] TO SWING!", def.accentColor)

	-- Clear glowing target zone behind the swinging clay pot
	makePart({
		name = "TargetZoneGlow",
		size = Vector3.new(0.35, 6.2, 6.2),
		cframe = archCF * CFrame.new(0, geo.ArchHeight - geo.RopeLength, 2.8) * CFrame.Angles(0, math.pi / 2, 0),
		color = C.SunYellow,
		material = Enum.Material.Neon,
		transparency = 0.55,
		shape = Enum.PartType.Cylinder,
		canCollide = false,
		parent = folder,
	})
	makePart({
		name = "CenterMarker",
		size = Vector3.new(1.8, 1.8, 1.8),
		cframe = archCF * CFrame.new(0, geo.ArchHeight - geo.RopeLength, -2.6),
		color = C.SunYellow,
		material = Enum.Material.Neon,
		shape = Enum.PartType.Ball,
		canCollide = false,
		parent = folder,
	})

	makePart({
		name = "PalayokRope",
		size = Vector3.new(0.3, geo.RopeLength, 0.3),
		cframe = archCF * CFrame.new(0, geo.ArchHeight - geo.RopeLength * 0.5, 0),
		color = C.Cream,
		material = Enum.Material.SmoothPlastic,
		canCollide = false,
		parent = folder,
	})
	makePart({
		name = "PalayokPot",
		size = Vector3.new(geo.PotRadius * 2, geo.PotRadius * 2, geo.PotRadius * 2),
		cframe = archCF * CFrame.new(0, geo.ArchHeight - geo.RopeLength, 0),
		color = Color3.fromRGB(194, 96, 46),
		material = Enum.Material.SmoothPlastic,
		shape = Enum.PartType.Ball,
		canCollide = false,
		parent = folder,
	})

	buildBoothBeacon(folder, center, def.accentColor, geo.ArchHeight + 2)

	local pad = createEntryPad(folder, "EntryPad", def.entryPadPos, def.accentColor, def.title, "PRESS [E] TO PLAY!", nil, true)
	pad:SetAttribute("MinigameId", def.id)
end

-- ============================================================================
-- 5B. RICH LAYERED BARANGAY PROPS & SILHOUETTES (WITH ServerStorage.Templates)
-- ============================================================================
local function buildTropicalTree(parent: Instance, pos: Vector3, isBanana: boolean)
	local templateName = if isBanana then "BananaTree" else "TropicalPalm"
	if tryCloneTemplate(templateName, CFrame.new(pos), parent) then
		return
	end

	local trunkH = if isBanana then 9.5 else 14.5
	-- Terracotta planter base for palms near court/plaza
	if not isBanana then
		makePart({
			name = "PalmPot",
			size = Vector3.new(2.0, 3.6, 3.6),
			cframe = CFrame.new(pos + Vector3.new(0, 1.0, 0)) * CFrame.Angles(0, 0, math.pi / 2),
			color = Color3.fromRGB(194, 96, 46),
			material = Enum.Material.SmoothPlastic,
			shape = Enum.PartType.Cylinder,
			parent = parent,
		})
	end

	-- Curved/tapered trunk segments
	local trunkColor = if isBanana then Color3.fromRGB(110, 148, 64) else C.WarmWood
	makePart({
		name = "TreeTrunk",
		size = Vector3.new(trunkH, 1.35, 1.35),
		cframe = CFrame.new(pos + Vector3.new(0, trunkH * 0.5 + 0.5, 0)) * CFrame.Angles(0, 0, math.pi / 2),
		color = trunkColor,
		material = Enum.Material.Wood,
		shape = Enum.PartType.Cylinder,
		parent = parent,
	})

	-- Fanned tropical palm / banana frond canopy
	local crownPos = pos + Vector3.new(0, trunkH + 0.8, 0)
	local frondCount = if isBanana then 6 else 7
	local frondLen = if isBanana then 6.2 else 7.6
	local frondW = if isBanana then 2.3 else 1.5
	local frondColor = if isBanana then Color3.fromRGB(72, 178, 64) else C.LeafGreen
	for i = 1, frondCount do
		local yaw = (i / frondCount) * math.pi * 2
		makePart({
			name = "TropicalFrond_" .. tostring(i),
			size = Vector3.new(frondW, 0.35, frondLen),
			cframe = CFrame.new(crownPos) * CFrame.Angles(0, yaw, 0) * CFrame.new(0, 0.4, frondLen * 0.45) * CFrame.Angles(math.rad(-22), 0, 0),
			color = frondColor,
			material = Enum.Material.Plastic,
			canCollide = false,
			parent = parent,
		})
	end
end

local function buildWoodenCrateStack(parent: Instance, originCF: CFrame)
	if tryCloneTemplate("FiestaCrates", originCF, parent) then
		return
	end
	makePart({
		name = "FiestaCrate_1",
		size = Vector3.new(2.8, 2.8, 2.8),
		cframe = originCF * CFrame.new(-1.5, 1.4, 0),
		color = C.WarmWood,
		material = Enum.Material.WoodPlanks,
		parent = parent,
	})
	makePart({
		name = "FiestaCrate_2",
		size = Vector3.new(2.6, 2.6, 2.6),
		cframe = originCF * CFrame.new(1.5, 1.3, 0.3) * CFrame.Angles(0, math.rad(14), 0),
		color = Color3.fromRGB(196, 138, 76),
		material = Enum.Material.WoodPlanks,
		parent = parent,
	})
	makePart({
		name = "FiestaCrate_Top",
		size = Vector3.new(2.4, 2.4, 2.4),
		cframe = originCF * CFrame.new(0, 3.85, 0.1) * CFrame.Angles(0, math.rad(-18), 0),
		color = C.WarmWood,
		material = Enum.Material.WoodPlanks,
		parent = parent,
	})
end

local function buildMonoblocChair(parent: Instance, originCF: CFrame, chairColor: Color3)
	if tryCloneTemplate("MonoblocChair", originCF, parent) then
		return
	end
	makePart({
		name = "MonoblocSeat",
		size = Vector3.new(2.1, 0.3, 2.0),
		cframe = originCF * CFrame.new(0, 1.5, 0),
		color = chairColor,
		material = Enum.Material.SmoothPlastic,
		parent = parent,
	})
	makePart({
		name = "MonoblocBack",
		size = Vector3.new(2.1, 2.0, 0.28),
		cframe = originCF * CFrame.new(0, 2.55, 0.88) * CFrame.Angles(math.rad(-8), 0, 0),
		color = chairColor,
		material = Enum.Material.SmoothPlastic,
		parent = parent,
	})
	for _, lx in ipairs({ -0.85, 0.85 }) do
		for _, lz in ipairs({ -0.8, 0.8 }) do
			makePart({
				name = "MonoblocLeg",
				size = Vector3.new(0.24, 1.5, 0.24),
				cframe = originCF * CFrame.new(lx, 0.75, lz),
				color = chairColor,
				material = Enum.Material.SmoothPlastic,
				canCollide = false,
				parent = parent,
			})
		end
	end
end

local function buildBasketballRack(parent: Instance, originCF: CFrame)
	if tryCloneTemplate("BasketballRack", originCF, parent) then
		return
	end
	makePart({
		name = "RackFrame",
		size = Vector3.new(6.2, 0.35, 1.6),
		cframe = originCF * CFrame.new(0, 2.4, 0),
		color = C.CourtBlue,
		material = Enum.Material.Metal,
		parent = parent,
	})
	for _, lx in ipairs({ -2.8, 2.8 }) do
		makePart({
			name = "RackLeg",
			size = Vector3.new(0.35, 2.5, 1.6),
			cframe = originCF * CFrame.new(lx, 1.25, 0),
			color = C.CourtBlue,
			material = Enum.Material.Metal,
			parent = parent,
		})
	end
	for i = 1, 3 do
		makePart({
			name = "Basketball_" .. tostring(i),
			size = Vector3.new(1.5, 1.5, 1.5),
			cframe = originCF * CFrame.new(-1.8 + (i - 1) * 1.8, 3.25, 0),
			color = Color3.fromRGB(249, 115, 22),
			material = Enum.Material.SmoothPlastic,
			shape = Enum.PartType.Ball,
			canCollide = false,
			parent = parent,
		})
	end
end

local function buildLampPost(parent: Instance, originCF: CFrame)
	if tryCloneTemplate("LampPost", originCF, parent) then
		return
	end
	makePart({
		name = "LampBasePlinth",
		size = Vector3.new(1.1, 1.5, 1.5),
		cframe = originCF * CFrame.new(0, 0.55, 0) * CFrame.Angles(0, 0, math.pi / 2),
		color = C.DarkOutline,
		material = Enum.Material.Metal,
		shape = Enum.PartType.Cylinder,
		parent = parent,
	})
	makePart({
		name = "LampColumn",
		size = Vector3.new(13.5, 0.75, 0.75),
		cframe = originCF * CFrame.new(0, 6.75, 0) * CFrame.Angles(0, 0, math.pi / 2),
		color = C.DarkOutline,
		material = Enum.Material.Metal,
		shape = Enum.PartType.Cylinder,
		parent = parent,
	})
	makePart({
		name = "LampArm",
		size = Vector3.new(0.4, 0.4, 2.8),
		cframe = originCF * CFrame.new(0, 13.4, -1.2),
		color = C.DarkOutline,
		material = Enum.Material.Metal,
		canCollide = false,
		parent = parent,
	})
	local bulb = makePart({
		name = "LampGlobe",
		size = Vector3.new(1.65, 1.65, 1.65),
		cframe = originCF * CFrame.new(0, 12.9, -2.3),
		color = Color3.fromRGB(255, 224, 168),
		material = Enum.Material.SmoothPlastic,
		shape = Enum.PartType.Ball,
		canCollide = false,
		parent = parent,
	})
	makePart({
		name = "LampCap",
		size = Vector3.new(0.32, 2.1, 2.1),
		cframe = originCF * CFrame.new(0, 13.7, -2.3) * CFrame.Angles(0, 0, math.pi / 2),
		color = C.DarkOutline,
		material = Enum.Material.Metal,
		shape = Enum.PartType.Cylinder,
		canCollide = false,
		parent = parent,
	})
	local light = Instance.new("PointLight")
	light.Color = Color3.fromRGB(255, 214, 150)
	light.Brightness = 0.78
	light.Range = 18
	light.Parent = bulb
end

local function buildRichBarangayProps(root: Folder)
	local propsFolder = Instance.new("Folder")
	propsFolder.Name = "BarangayProps"
	propsFolder.Parent = root

	-- 1. Potted Palms & Tropical Banana Trees around the court corners & outer plaza (zero station overlap)
	local palmSpots = {
		{ pos = Vector3.new(-44, 2, -44), banana = false },
		{ pos = Vector3.new(-44, 2, 44), banana = false },
		{ pos = Vector3.new(44, 2, -44), banana = false },
		{ pos = Vector3.new(44, 2, 44), banana = false },
		{ pos = Vector3.new(-92, 2, -56), banana = true },
		{ pos = Vector3.new(-92, 2, 56), banana = true },
		{ pos = Vector3.new(96, 2, -56), banana = true },
		{ pos = Vector3.new(96, 2, 56), banana = true },
		{ pos = Vector3.new(-36, 2, -156), banana = false },
		{ pos = Vector3.new(36, 2, -156), banana = false },
	}
	for _, spot in ipairs(palmSpots) do
		buildTropicalTree(propsFolder, spot.pos, spot.banana)
	end

	-- 2. Stacked Wooden Fiesta Crates near outer stalls & stage
	buildWoodenCrateStack(propsFolder, CFrame.new(88, 2, -40) * CFrame.Angles(0, math.rad(22), 0))
	buildWoodenCrateStack(propsFolder, CFrame.new(-130, 2, -62) * CFrame.Angles(0, math.rad(-35), 0))
	buildWoodenCrateStack(propsFolder, CFrame.new(-52, 2, 60) * CFrame.Angles(0, math.rad(15), 0))
	buildWoodenCrateStack(propsFolder, CFrame.new(52, 2, 60) * CFrame.Angles(0, math.rad(-20), 0))

	-- 3. Colorful Plastic Monobloc Chairs grouped around court sidelines
	local monoblocSpecs = {
		{ cf = CFrame.new(-34, 2, 30) * CFrame.Angles(0, math.rad(165), 0), color = C.White },
		{ cf = CFrame.new(-37, 2, 29) * CFrame.Angles(0, math.rad(145), 0), color = C.SkyBlue },
		{ cf = CFrame.new(22, 2, 30) * CFrame.Angles(0, math.rad(-165), 0), color = C.FiestaRed },
		{ cf = CFrame.new(25, 2, 29) * CFrame.Angles(0, math.rad(-145), 0), color = C.White },
		{ cf = CFrame.new(-32, 2, 52) * CFrame.Angles(0, math.rad(-38), 0), color = C.FiestaRed },
		{ cf = CFrame.new(32, 2, 52) * CFrame.Angles(0, math.rad(38), 0), color = C.SunYellow },
	}
	for _, m in ipairs(monoblocSpecs) do
		buildMonoblocChair(propsFolder, m.cf, m.color)
	end

	-- 4. Basketball Racks with bright orange basketballs near both baselines
	buildBasketballRack(propsFolder, CFrame.new(-34, 2, -16) * CFrame.Angles(0, math.rad(90), 0))
	buildBasketballRack(propsFolder, CFrame.new(34, 2, 16) * CFrame.Angles(0, math.rad(-90), 0))

	-- 5. Raised Concrete Street Curbs bordering the barangay avenues (split around 40-stud Fiesta Boulevard X=-20..+20)
	local curbColor = Color3.fromRGB(204, 200, 192)
	makePart({
		name = "RoadCurbNorthInner",
		size = Vector3.new(310, 0.55, 0.8),
		cframe = CFrame.new(0, 2.28, -88.8),
		color = curbColor,
		material = Enum.Material.Concrete,
		parent = propsFolder,
	})
	makePart({
		name = "RoadCurbSouthInnerWest",
		size = Vector3.new(134, 0.55, 0.8),
		cframe = CFrame.new(-88, 2.28, 65.8),
		color = curbColor,
		material = Enum.Material.Concrete,
		parent = propsFolder,
	})
	makePart({
		name = "RoadCurbSouthInnerEast",
		size = Vector3.new(134, 0.55, 0.8),
		cframe = CFrame.new(88, 2.28, 65.8),
		color = curbColor,
		material = Enum.Material.Concrete,
		parent = propsFolder,
	})

	-- 6. Decorative Curved-Arm Lamp Posts with Warm PointLight Halos
	local lampSpecs = {
		CFrame.new(-46, 2, -18) * CFrame.Angles(0, math.rad(-90), 0),
		CFrame.new(46, 2, 18) * CFrame.Angles(0, math.rad(90), 0),
		CFrame.new(-24, 2, -96) * CFrame.Angles(0, math.rad(180), 0),
		CFrame.new(24, 2, -96) * CFrame.Angles(0, math.rad(180), 0),
		CFrame.new(-24, 2, 46) * CFrame.Angles(0, 0, 0),
		CFrame.new(24, 2, 46) * CFrame.Angles(0, 0, 0),
	}
	for _, lcf in ipairs(lampSpecs) do
		buildLampPost(propsFolder, lcf)
	end
end

-- ============================================================================
-- 5C. COMMUNAL FIESTA TROPHY & RARITY SHOWCASE STAND
-- ============================================================================
local function buildFiestaShowcase(root: Folder)
	local showcase = Instance.new("Folder")
	showcase.Name = "FiestaShowcase"
	showcase.Parent = root

	local pos = GameConfig.Plaza.ShowcasePos
	local standCF = CFrame.lookAt(pos, Vector3.new(0, pos.Y, 0))

	-- Tiered wooden & concrete showcase plinth
	makePart({
		name = "ShowcaseBase",
		size = Vector3.new(13, 1.4, 5.2),
		cframe = standCF * CFrame.new(0, 0.7, 0),
		color = C.DykeConcrete,
		material = Enum.Material.Concrete,
		parent = showcase,
	})
	-- Crisp front SurfaceGui fascia
	local fascia = makePart({
		name = "ShowcaseFascia",
		size = Vector3.new(12.2, 1.25, 0.25),
		cframe = standCF * CFrame.new(0, 0.75, -2.65),
		color = C.CourtBlue,
		material = Enum.Material.SmoothPlastic,
		canCollide = false,
		parent = showcase,
	})
	createFasciaSurfaceGui(fascia, Enum.NormalId.Front, "FIESTA SHOWCASE", "LEGENDARY • MYTHIC • CELESTIAL", C.CourtBlue)

	-- Left Pedestal: Legendary Salakot Trophy
	makePart({
		name = "PedestalLegendary",
		size = Vector3.new(3.0, 2.4, 3.0),
		cframe = standCF * CFrame.new(-4.2, 2.6, 0),
		color = GameConfig.Rarities.Legendary.color,
		material = Enum.Material.SmoothPlastic,
		parent = showcase,
	})
	makePart({
		name = "TrophySalakotBrim",
		size = Vector3.new(0.4, 2.8, 2.8),
		cframe = standCF * CFrame.new(-4.2, 4.4, 0) * CFrame.Angles(0, 0, math.pi / 2),
		color = C.SunYellow,
		material = Enum.Material.WoodPlanks,
		shape = Enum.PartType.Cylinder,
		canCollide = false,
		parent = showcase,
	})
	local salakotTop = makePart({
		name = "TrophySalakotCrown",
		size = Vector3.new(1.2, 1.0, 1.2),
		cframe = standCF * CFrame.new(-4.2, 4.85, 0),
		color = C.FiestaRed,
		material = Enum.Material.Neon,
		shape = Enum.PartType.Ball,
		canCollide = false,
		parent = showcase,
	})
	local legSparkles = Instance.new("Sparkles")
	legSparkles.SparkleColor = GameConfig.Rarities.Legendary.color
	legSparkles.Parent = salakotTop

	-- Right Pedestal: Mythic Sipa Trail Silhouette
	local mythicColor = GameConfig.Rarities.Mythic.color
	makePart({
		name = "PedestalMythic",
		size = Vector3.new(3.0, 3.0, 3.0),
		cframe = standCF * CFrame.new(4.2, 2.9, 0),
		color = mythicColor,
		material = Enum.Material.SmoothPlastic,
		parent = showcase,
	})
	showcaseMythicBaseCF = standCF * CFrame.new(4.2, 5.5, 0)
	local sipa = makePart({
		name = "MythicSipaTrophy",
		size = Vector3.new(1.4, 1.4, 1.4),
		cframe = showcaseMythicBaseCF,
		color = mythicColor,
		material = Enum.Material.Neon,
		shape = Enum.PartType.Ball,
		canCollide = false,
		parent = showcase,
	})
	-- Distinct Sipa washer + crimson-gold plume ribbons (animated with sipa)
	showcaseMythicRibbonA = makePart({
		name = "MythicSipaRibbonA",
		size = Vector3.new(0.22, 2.2, 0.7),
		cframe = showcaseMythicBaseCF * CFrame.new(0, 1.0, 0) * CFrame.Angles(0, 0, math.rad(16)),
		color = C.SunYellow,
		material = Enum.Material.Neon,
		canCollide = false,
		parent = showcase,
	})
	showcaseMythicRibbonB = makePart({
		name = "MythicSipaRibbonB",
		size = Vector3.new(0.22, 2.2, 0.7),
		cframe = showcaseMythicBaseCF * CFrame.new(0, 1.0, 0) * CFrame.Angles(0, math.pi / 2, math.rad(-16)),
		color = mythicColor,
		material = Enum.Material.Neon,
		canCollide = false,
		parent = showcase,
	})
	showcaseMythicSipa = sipa

	-- Center Tall Pedestal: Celestial Parol Halo + Slow Sparkle
	local celestialColor = GameConfig.Rarities.Celestial.color
	makePart({
		name = "PedestalCelestial",
		size = Vector3.new(3.4, 3.8, 3.4),
		cframe = standCF * CFrame.new(0, 3.3, 0),
		color = celestialColor,
		material = Enum.Material.SmoothPlastic,
		parent = showcase,
	})
	showcaseCelestialBaseCF = standCF * CFrame.new(0, 6.7, 0)
	local parol = makePart({
		name = "CelestialParolStar",
		size = Vector3.new(2.0, 2.0, 0.65),
		cframe = showcaseCelestialBaseCF * CFrame.Angles(0, 0, math.rad(45)),
		color = C.SunYellow,
		material = Enum.Material.Neon,
		canCollide = false,
		parent = showcase,
	})
	local halo = makePart({
		name = "CelestialParolHalo",
		size = Vector3.new(0.3, 3.6, 3.6),
		cframe = showcaseCelestialBaseCF * CFrame.Angles(0, 0, math.pi / 2),
		color = celestialColor,
		material = Enum.Material.Neon,
		transparency = 0.25,
		shape = Enum.PartType.Cylinder,
		canCollide = false,
		parent = showcase,
	})
	local celSparkles = Instance.new("Sparkles")
	celSparkles.SparkleColor = celestialColor
	celSparkles.Parent = halo
	showcaseParolStar = parol
	showcaseCelestialHalo = halo

	-- 6 Interactive Public Trophy Pedestals lined cleanly beside the showcase
	local pedestalCount = GameConfig.ZoneGeometry.GachaStation.PedestalCount
	for i = 1, pedestalCount do
		local pedFolder = Instance.new("Folder")
		pedFolder.Name = "Pedestal_" .. tostring(i)
		pedFolder:SetAttribute("PedestalIndex", i)
		pedFolder.Parent = showcase

		-- Arrange 6 pedestals in a gentle arc/row along the north court promenade
		local xOff = -15 + (i - 1) * 6.0
		local pedCF = standCF * CFrame.new(xOff, 0, -6.8)

		local pedBase = makePart({
			name = "PedestalBase",
			size = Vector3.new(4.2, 1.8, 4.2),
			cframe = pedCF * CFrame.new(0, 0.9, 0),
			color = C.Cream,
			material = Enum.Material.Plastic,
			topStuds = true,
			parent = pedFolder,
		})
		pedBase:SetAttribute("PedestalIndex", i)

		makePart({
			name = "PedestalRim",
			size = Vector3.new(4.5, 0.28, 4.5),
			cframe = pedCF * CFrame.new(0, 1.86, 0),
			color = C.SunYellow,
			material = Enum.Material.Neon,
			canCollide = false,
			parent = pedFolder,
		})

		-- Front nameplate SurfaceGui updated dynamically when a player places a trophy
		local plate = makePart({
			name = "PedestalNameplate",
			size = Vector3.new(3.8, 1.25, 0.18),
			cframe = pedCF * CFrame.new(0, 0.9, -2.15),
			color = C.DarkOutline,
			material = Enum.Material.SmoothPlastic,
			canCollide = false,
			parent = pedFolder,
		})
		local sgui = Instance.new("SurfaceGui")
		sgui.Name = "PedestalGui"
		sgui.Face = Enum.NormalId.Front
		sgui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		sgui.PixelsPerStud = 42
		sgui.Parent = plate

		local bg = Instance.new("Frame")
		bg.Size = UDim2.fromScale(1, 1)
		bg.BackgroundColor3 = C.DarkOutline
		bg.BorderSizePixel = 0
		bg.Parent = sgui

		local ownerLbl = Instance.new("TextLabel")
		ownerLbl.Name = "OwnerLabel"
		ownerLbl.BackgroundTransparency = 1
		ownerLbl.Position = UDim2.fromScale(0.04, 0.06)
		ownerLbl.Size = UDim2.fromScale(0.92, 0.48)
		ownerLbl.Font = Enum.Font.FredokaOne
		ownerLbl.Text = "PEDESTAL #" .. tostring(i)
		ownerLbl.TextColor3 = C.SunYellow
		ownerLbl.TextScaled = true
		ownerLbl.Parent = bg

		local rateLbl = Instance.new("TextLabel")
		rateLbl.Name = "RateLabel"
		rateLbl.BackgroundTransparency = 1
		rateLbl.Position = UDim2.fromScale(0.04, 0.54)
		rateLbl.Size = UDim2.fromScale(0.92, 0.40)
		rateLbl.Font = Enum.Font.Cartoon
		rateLbl.Text = "EMPTY • [E] PLACE"
		rateLbl.TextColor3 = C.Cream
		rateLbl.TextScaled = true
		rateLbl.Parent = bg
	end
end

-- ============================================================================
-- 5E. CENTRAL GACHA PALAYOK SMASH STATION
-- ============================================================================
local function buildGachaStation(root: Folder)
	local folder = Instance.new("Folder")
	folder.Name = "GachaStation"
	folder.Parent = root

	local geo = GameConfig.ZoneGeometry.GachaStation
	local pos = geo.StationPos
	local stationCF = CFrame.lookAt(pos, Vector3.new(geo.PadPos.X, pos.Y, geo.PadPos.Z))

	-- Festive stepped circular stone/wood smash deck
	local darkWood = Color3.fromRGB(112, 72, 40)
	makePart({
		name = "GachaDeckRim",
		size = Vector3.new(0.36, 17.2, 17.2),
		cframe = CFrame.new(pos + Vector3.new(0, 0.18, 0)) * CFrame.Angles(0, 0, math.pi / 2),
		color = darkWood,
		material = Enum.Material.Wood,
		shape = Enum.PartType.Cylinder,
		parent = folder,
	})
	makePart({
		name = "GachaDeck",
		size = Vector3.new(0.5, 16, 16),
		cframe = CFrame.new(pos + Vector3.new(0, 0.25, 0)) * CFrame.Angles(0, 0, math.pi / 2),
		color = C.Cream,
		material = Enum.Material.SmoothPlastic,
		shape = Enum.PartType.Cylinder,
		parent = folder,
	})

	-- Decorated shrine arch posts, stone plinths, knee braces & layered twin lintels
	for _, xOff in ipairs({ -6.8, 6.8 }) do
		local sideSign = if xOff < 0 then 1 else -1
		makePart({
			name = "GachaPostPlinth",
			size = Vector3.new(2.2, 1.4, 2.2),
			cframe = stationCF * CFrame.new(xOff, 0.9, 0),
			color = Color3.fromRGB(210, 202, 188),
			material = Enum.Material.Concrete,
			parent = folder,
		})
		makePart({
			name = "GachaArchPost",
			size = Vector3.new(15, 1.3, 1.3),
			cframe = stationCF * CFrame.new(xOff, 7.5, 0) * CFrame.Angles(0, 0, math.pi / 2),
			color = C.Bamboo,
			material = Enum.Material.Wood,
			shape = Enum.PartType.Cylinder,
			parent = folder,
		})
		makePart({
			name = "GachaKneeBrace",
			size = Vector3.new(0.55, 3.2, 0.55),
			cframe = stationCF * CFrame.new(xOff + sideSign * 1.15, 13.4, 0) * CFrame.Angles(0, 0, sideSign * math.rad(-40)),
			color = darkWood,
			material = Enum.Material.Wood,
			canCollide = false,
			parent = folder,
		})
		local sLantern = makePart({
			name = "GachaShrineLantern",
			size = Vector3.new(1.35, 1.35, 1.35),
			cframe = stationCF * CFrame.new(xOff + sideSign * 1.4, 13.3, -1.0),
			color = Color3.fromRGB(255, 224, 168),
			material = Enum.Material.SmoothPlastic,
			shape = Enum.PartType.Ball,
			canCollide = false,
			parent = folder,
		})
		if xOff < 0 then
			local light = Instance.new("PointLight")
			light.Color = Color3.fromRGB(255, 214, 150)
			light.Brightness = 0.65
			light.Range = 16
			light.Parent = sLantern
		end
	end
	makePart({
		name = "GachaArchBarLower",
		size = Vector3.new(15.2, 0.75, 0.9),
		cframe = stationCF * CFrame.new(0, 13.6, 0),
		color = darkWood,
		material = Enum.Material.Wood,
		canCollide = false,
		parent = folder,
	})
	makePart({
		name = "GachaArchBar",
		size = Vector3.new(16.6, 1.4, 1.5),
		cframe = stationCF * CFrame.new(0, 15.0, 0),
		color = C.WarmWood,
		material = Enum.Material.Wood,
		parent = folder,
	})
	-- Tilted Filipino shrine roof fascia & contrasting ridge cap above the arch
	makePart({
		name = "GachaRoofFront",
		size = Vector3.new(18.2, 0.45, 3.4),
		cframe = stationCF * CFrame.new(0, 18.4, -1.35) * CFrame.Angles(math.rad(22), 0, 0),
		color = GameConfig.Rarities.Epic.color,
		material = Enum.Material.SmoothPlastic,
		canCollide = false,
		parent = folder,
	})
	makePart({
		name = "GachaRoofBack",
		size = Vector3.new(18.2, 0.45, 3.4),
		cframe = stationCF * CFrame.new(0, 18.4, 1.35) * CFrame.Angles(math.rad(-22), 0, 0),
		color = GameConfig.Rarities.Epic.color,
		material = Enum.Material.SmoothPlastic,
		canCollide = false,
		parent = folder,
	})
	makePart({
		name = "GachaRoofRidge",
		size = Vector3.new(18.8, 0.55, 0.75),
		cframe = stationCF * CFrame.new(0, 19.2, 0),
		color = C.SunYellow,
		material = Enum.Material.SmoothPlastic,
		canCollide = false,
		parent = folder,
	})

	-- Crisp overhead SurfaceGui sign mounted on the arch crossbar facing EntryPad (-Z) at Y = FloorTopY + 16.6 = 18.6
	local signBoard = makePart({
		name = "GachaSignBoard",
		size = Vector3.new(13.2, 2.5, 0.45),
		cframe = stationCF * CFrame.new(0, 16.6, -0.4),
		color = GameConfig.Rarities.Epic.color,
		material = Enum.Material.SmoothPlastic,
		canCollide = false,
		parent = folder,
	})
	createFasciaSurfaceGui(signBoard, Enum.NormalId.Front, "GACHA PALAYOK", "SMASH FOR RARITY FOLKLORE!", GameConfig.Rarities.Epic.color)
	createFasciaSurfaceGui(signBoard, Enum.NormalId.Back, "GACHA PALAYOK", "SMASH FOR RARITY FOLKLORE!", GameConfig.Rarities.Epic.color)

	-- Hanging oversized colorful Gacha Palayok crate
	makePart({
		name = "GachaRope",
		size = Vector3.new(0.32, 5.2, 0.32),
		cframe = stationCF * CFrame.new(0, 12.2, 0),
		color = C.Cream,
		material = Enum.Material.SmoothPlastic,
		canCollide = false,
		parent = folder,
	})
	local pot = makePart({
		name = "GachaPalayokPot",
		size = Vector3.new(5.4, 5.4, 5.4),
		cframe = stationCF * CFrame.new(0, 8.6, 0),
		color = Color3.fromRGB(214, 108, 52),
		material = Enum.Material.SmoothPlastic,
		shape = Enum.PartType.Ball,
		canCollide = false,
		parent = folder,
	})
	makePart({
		name = "GachaPotRim",
		size = Vector3.new(0.85, 3.0, 3.0),
		cframe = stationCF * CFrame.new(0, 11.2, 0) * CFrame.Angles(0, 0, math.pi / 2),
		color = Color3.fromRGB(186, 86, 40),
		material = Enum.Material.SmoothPlastic,
		shape = Enum.PartType.Cylinder,
		canCollide = false,
		parent = folder,
	})
	makePart({
		name = "GachaPotBand",
		size = Vector3.new(0.9, 5.65, 5.65),
		cframe = pot.CFrame * CFrame.Angles(0, 0, math.pi / 2),
		color = C.SunYellow,
		material = Enum.Material.SmoothPlastic,
		reflectance = 0.18,
		shape = Enum.PartType.Cylinder,
		canCollide = false,
		parent = folder,
	})
	local potSparkles = Instance.new("Sparkles")
	potSparkles.SparkleColor = C.SunYellow
	potSparkles.Parent = pot

	buildBanderitasString(
		folder,
		(stationCF * CFrame.new(-6.8, 14.5, 0.5)).Position,
		(stationCF * CFrame.new(6.8, 14.5, 0.5)).Position,
		8,
		1.1
	)

	-- Decorative stone/gold circular teleporter landing pad flush on the floor at GachaWarpCFrame
	local warpPos = GameConfig.Plaza.GachaWarpCFrame.Position
	local warpCenter = Vector3.new(warpPos.X, GameConfig.Plaza.FloorTopY + 0.15, warpPos.Z)
	makePart({
		name = "GachaWarpPad",
		size = Vector3.new(0.3, 14.6, 14.6),
		cframe = CFrame.new(warpCenter) * CFrame.Angles(0, 0, math.pi / 2),
		color = Color3.fromRGB(210, 202, 188),
		material = Enum.Material.Concrete,
		shape = Enum.PartType.Cylinder,
		canCollide = false,
		parent = folder,
	})
	makePart({
		name = "GachaWarpGoldRing",
		size = Vector3.new(0.34, 13.4, 13.4),
		cframe = CFrame.new(warpCenter) * CFrame.Angles(0, 0, math.pi / 2),
		color = C.SunYellow,
		material = Enum.Material.SmoothPlastic,
		reflectance = 0.2,
		shape = Enum.PartType.Cylinder,
		canCollide = false,
		parent = folder,
	})
	makePart({
		name = "GachaWarpInnerStone",
		size = Vector3.new(0.36, 12.4, 12.4),
		cframe = CFrame.new(warpCenter) * CFrame.Angles(0, 0, math.pi / 2),
		color = Color3.fromRGB(224, 216, 200),
		material = Enum.Material.SmoothPlastic,
		shape = Enum.PartType.Cylinder,
		canCollide = false,
		parent = folder,
	})

	local pad = createEntryPad(
		folder,
		"EntryPad",
		geo.PadPos,
		GameConfig.Rarities.Epic.color,
		"GACHA PALAYOK",
		"PRESS [E] TO SMASH!",
		nil,
		true
	)
	pad:SetAttribute("PadType", "Gacha")
end

-- ============================================================================
-- 5D. FIESTA TRAINING CORNER ("TSINELAS TARGET BOARD")
-- ============================================================================
local function buildTrainingCorner(root: Folder)
	local folder = Instance.new("Folder")
	folder.Name = "TrainingCorner"
	folder.Parent = root

	local geo = GameConfig.ZoneGeometry.TrainingCorner
	local targetPos = geo.TargetPos
	local padFlat = Vector3.new(geo.PadPos.X, targetPos.Y, geo.PadPos.Z)
	-- Station CFrame positioned at TargetPos with Front (-Z) facing directly toward PadPos & court center
	local stationCF = CFrame.lookAt(targetPos, padFlat)
	local laneLen = (padFlat - targetPos).Magnitude

	-- Compact practice mat & wooden bench/throwing line aligned along the angled station
	makePart({
		name = "TrainingDeck",
		size = Vector3.new(12, 0.4, laneLen + 5),
		cframe = stationCF * CFrame.new(0, 0.05, -laneLen * 0.5),
		color = Color3.fromRGB(228, 222, 206),
		material = Enum.Material.Plastic,
		topStuds = true,
		parent = folder,
	})
	makePart({
		name = "ThrowBench",
		size = Vector3.new(7.6, 1.1, 1.4),
		cframe = stationCF * CFrame.new(0, 0.6, -(laneLen - 5.5)),
		color = C.WarmWood,
		material = Enum.Material.WoodPlanks,
		parent = folder,
	})

	-- Wooden frame & painted Bullseye Target Dummy facing court center (-Z in stationCF)
	for _, xOff in ipairs({ -3.2, 3.2 }) do
		makePart({
			name = "TargetPost",
			size = Vector3.new(0.9, 9.5, 0.9),
			cframe = stationCF * CFrame.new(xOff, 4.75, 0),
			color = C.WarmWood,
			material = Enum.Material.Wood,
			parent = folder,
		})
	end
	makePart({
		name = "TargetBoard",
		size = Vector3.new(6.4, 6.2, 0.7),
		cframe = stationCF * CFrame.new(0, 4.2, 0),
		color = C.Cream,
		material = Enum.Material.WoodPlanks,
		parent = folder,
	})
	-- Bullseye concentric rings facing -Z (rotated so cylinder X-axis points along local Z)
	local ringRot = CFrame.Angles(0, math.pi / 2, 0)
	makePart({
		name = "BullseyeOuter",
		size = Vector3.new(0.25, 5.2, 5.2),
		cframe = stationCF * CFrame.new(0, 4.2, -0.4) * ringRot,
		color = C.FiestaRed,
		material = Enum.Material.SmoothPlastic,
		shape = Enum.PartType.Cylinder,
		canCollide = false,
		parent = folder,
	})
	makePart({
		name = "BullseyeMid",
		size = Vector3.new(0.3, 3.4, 3.4),
		cframe = stationCF * CFrame.new(0, 4.2, -0.44) * ringRot,
		color = C.White,
		material = Enum.Material.SmoothPlastic,
		shape = Enum.PartType.Cylinder,
		canCollide = false,
		parent = folder,
	})
	makePart({
		name = "BullseyeCore",
		size = Vector3.new(0.35, 1.7, 1.7),
		cframe = stationCF * CFrame.new(0, 4.2, -0.48) * ringRot,
		color = C.SunYellow,
		material = Enum.Material.Neon,
		shape = Enum.PartType.Cylinder,
		canCollide = false,
		parent = folder,
	})
	trainingTargetRing = makePart({
		name = "AnimatedTargetRing",
		size = Vector3.new(0.18, 5.8, 5.8),
		cframe = stationCF * CFrame.new(0, 4.2, -0.52) * ringRot,
		color = C.SkyBlue,
		material = Enum.Material.Neon,
		transparency = 0.3,
		shape = Enum.PartType.Cylinder,
		canCollide = false,
		parent = folder,
	})

	-- Compact SurfaceGui sign mounted directly above the target board (no tall floating BillboardGui)
	local signBoard = makePart({
		name = "TrainingSignBoard",
		size = Vector3.new(8.2, 2.0, 0.4),
		cframe = stationCF * CFrame.new(0, 8.6, 0),
		color = C.SkyBlue,
		material = Enum.Material.SmoothPlastic,
		canCollide = false,
		parent = folder,
	})
	createFasciaSurfaceGui(signBoard, Enum.NormalId.Front, "TRAINING CORNER", "+THROW POWER! STEP ON PAD", C.SkyBlue)

	local padCF = stationCF * CFrame.new(0, 0.3, -laneLen)
	local pad = createEntryPad(
		folder,
		"EntryPad",
		geo.PadPos,
		C.SkyBlue,
		"TRAINING CORNER",
		"STEP TO TRAIN POWER!",
		padCF,
		true
	)
	pad:SetAttribute("PadType", "Training")
end

-- ============================================================================
-- 5E. FIESTA BOULEVARD, PERIMETER HORIZON & 46x54 RESIDENTIAL BAHAY LOTS
-- ============================================================================
local function addTextStroke(label: TextLabel, thickness: number?)
	label.TextStrokeColor3 = C.DarkOutline
	label.TextStrokeTransparency = 0
	local stroke = Instance.new("UIStroke")
	stroke.Color = C.DarkOutline
	stroke.Thickness = thickness or 2
	stroke.Parent = label
end

local function buildMiniJeepney(parent: Instance, originCF: CFrame, bodyColor: Color3, stripeColor: Color3)
	local jeep = Instance.new("Folder")
	jeep.Name = "FiestaJeepney"
	jeep.Parent = parent

	-- Lower chassis & iconic elongated Filipino jeepney cabin
	makePart({
		name = "JeepBody",
		size = Vector3.new(5.6, 3.0, 12.2),
		cframe = originCF * CFrame.new(0, 2.3, 0),
		color = bodyColor,
		material = Enum.Material.SmoothPlastic,
		parent = jeep,
	})
	makePart({
		name = "JeepStripe",
		size = Vector3.new(5.72, 0.75, 11.4),
		cframe = originCF * CFrame.new(0, 2.5, 0.1),
		color = stripeColor,
		material = Enum.Material.SmoothPlastic,
		canCollide = false,
		parent = jeep,
	})
	makePart({
		name = "JeepHood",
		size = Vector3.new(4.8, 2.1, 3.8),
		cframe = originCF * CFrame.new(0, 2.0, -7.2),
		color = bodyColor,
		material = Enum.Material.SmoothPlastic,
		parent = jeep,
	})
	makePart({
		name = "JeepGrille",
		size = Vector3.new(4.2, 1.5, 0.4),
		cframe = originCF * CFrame.new(0, 1.9, -9.15),
		color = Color3.fromRGB(216, 222, 228),
		material = Enum.Material.Metal,
		parent = jeep,
	})
	makePart({
		name = "JeepFrontBumper",
		size = Vector3.new(5.4, 0.55, 0.65),
		cframe = originCF * CFrame.new(0, 1.05, -9.35),
		color = Color3.fromRGB(224, 230, 238),
		material = Enum.Material.Metal,
		parent = jeep,
	})
	for _, hx in ipairs({ -1.7, 1.7 }) do
		makePart({
			name = "JeepHeadlight",
			size = Vector3.new(0.85, 0.85, 0.45),
			cframe = originCF * CFrame.new(hx, 2.2, -9.2),
			color = Color3.fromRGB(255, 228, 160),
			material = Enum.Material.SmoothPlastic,
			canCollide = false,
			parent = jeep,
		})
	end
	makePart({
		name = "JeepWindshield",
		size = Vector3.new(4.9, 2.0, 0.35),
		cframe = originCF * CFrame.new(0, 4.7, -5.6) * CFrame.Angles(math.rad(-10), 0, 0),
		color = C.SkyBlue,
		material = Enum.Material.Glass,
		transparency = 0.32,
		parent = jeep,
	})
	makePart({
		name = "JeepRoof",
		size = Vector3.new(5.8, 0.55, 12.6),
		cframe = originCF * CFrame.new(0, 5.85, 0.2),
		color = C.Cream,
		material = Enum.Material.Metal,
		parent = jeep,
	})
	makePart({
		name = "JeepRoofFascia",
		size = Vector3.new(6.0, 0.28, 12.8),
		cframe = originCF * CFrame.new(0, 5.62, 0.2),
		color = stripeColor,
		material = Enum.Material.SmoothPlastic,
		canCollide = false,
		parent = jeep,
	})
	for _, rx in ipairs({ -2.4, 2.4 }) do
		makePart({
			name = "JeepRoofRackRail",
			size = Vector3.new(0.18, 0.35, 10.6),
			cframe = originCF * CFrame.new(rx, 6.28, 0.6),
			color = Color3.fromRGB(220, 226, 234),
			material = Enum.Material.Metal,
			canCollide = false,
			parent = jeep,
		})
	end
	-- Side roof pillars
	for _, px in ipairs({ -2.6, 2.6 }) do
		for _, pz in ipairs({ -5.2, 0.2, 5.6 }) do
			makePart({
				name = "JeepPillar",
				size = Vector3.new(0.32, 2.3, 0.32),
				cframe = originCF * CFrame.new(px, 4.7, pz),
				color = C.Cream,
				material = Enum.Material.Metal,
				parent = jeep,
			})
		end
	end
	-- Roof sign board ("BARANGAY FIESTA")
	local signPart = makePart({
		name = "JeepRouteSign",
		size = Vector3.new(4.6, 1.1, 0.35),
		cframe = originCF * CFrame.new(0, 6.6, -5.6),
		color = C.SunYellow,
		material = Enum.Material.SmoothPlastic,
		canCollide = false,
		parent = jeep,
	})
	createFasciaSurfaceGui(signPart, Enum.NormalId.Front, "FIESTA EXPRESS", nil, C.SunYellow)

	for _, wx in ipairs({ -2.85, 2.85 }) do
		for _, wz in ipairs({ -6.0, 4.0 }) do
			makePart({
				name = "JeepWheel",
				size = Vector3.new(0.95, 2.2, 2.2),
				cframe = originCF * CFrame.new(wx, 1.1, wz),
				color = C.DarkOutline,
				material = Enum.Material.SmoothPlastic,
				shape = Enum.PartType.Cylinder,
				parent = jeep,
			})
			makePart({
				name = "JeepHubcap",
				size = Vector3.new(1.04, 1.0, 1.0),
				cframe = originCF * CFrame.new(wx, 1.1, wz),
				color = Color3.fromRGB(224, 230, 238),
				material = Enum.Material.Metal,
				shape = Enum.PartType.Cylinder,
				canCollide = false,
				parent = jeep,
			})
		end
	end
end

local function buildWaitingShed(parent: Instance, originCF: CFrame, accentColor: Color3, labelText: string)
	local shed = Instance.new("Folder")
	shed.Name = "JeepneyStopShed"
	shed.Parent = parent

	makePart({
		name = "ShedPad",
		size = Vector3.new(11, 0.35, 6.2),
		cframe = originCF * CFrame.new(0, 0.18, 0),
		color = C.DykeConcrete,
		material = Enum.Material.Concrete,
		parent = shed,
	})
	makePart({
		name = "ShedBench",
		size = Vector3.new(8.6, 0.5, 2.0),
		cframe = originCF * CFrame.new(0, 1.8, 1.2),
		color = C.WarmWood,
		material = Enum.Material.WoodPlanks,
		parent = shed,
	})
	makePart({
		name = "ShedBackWall",
		size = Vector3.new(9.6, 5.2, 0.5),
		cframe = originCF * CFrame.new(0, 2.8, 2.6),
		color = C.Cream,
		material = Enum.Material.Concrete,
		parent = shed,
	})
	for _, px in ipairs({ -4.6, 4.6 }) do
		for _, pz in ipairs({ -2.4, 2.4 }) do
			makePart({
				name = "ShedPost",
				size = Vector3.new(0.55, 8.2, 0.55),
				cframe = originCF * CFrame.new(px, 4.2, pz),
				color = accentColor,
				material = Enum.Material.Metal,
				parent = shed,
			})
		end
	end
	makePart({
		name = "ShedRoof",
		size = Vector3.new(11.6, 0.55, 7.2),
		cframe = originCF * CFrame.new(0, 8.4, 0) * CFrame.Angles(math.rad(8), 0, 0),
		color = accentColor,
		material = Enum.Material.Metal,
		parent = shed,
	})
	local fascia = makePart({
		name = "ShedSign",
		size = Vector3.new(9.6, 1.8, 0.35),
		cframe = originCF * CFrame.new(0, 8.1, -3.5),
		color = accentColor,
		material = Enum.Material.SmoothPlastic,
		canCollide = false,
		parent = shed,
	})
	createFasciaSurfaceGui(fascia, Enum.NormalId.Front, labelText, "JEEPNEY & TRICYCLE STOP", accentColor)
end

local function buildFiestaBoulevard(root: Folder)
	local blvdFolder = Instance.new("Folder")
	blvdFolder.Name = "FiestaBoulevard"
	blvdFolder.Parent = root

	local startZ = GameConfig.Environment.BoulevardStartZ + 6 -- 396
	local endZ = GameConfig.Environment.BoulevardEndZ -- 48
	local blvdLen = startZ - endZ -- 348 (Z = 48..396)
	local blvdCenterZ = (startZ + endZ) * 0.5 -- 222

	-- Wide 40-stud Fiesta Boulevard corridor (X = -20..+20: 30-stud asphalt X=-15..+15 + two 5-stud sidewalks X=+/-15..+/-20)
	makePart({
		name = "BoulevardAsphalt",
		size = Vector3.new(30, 0.28, blvdLen),
		cframe = CFrame.new(0, 2.04, blvdCenterZ),
		color = Color3.fromRGB(142, 144, 148),
		material = Enum.Material.Concrete,
		parent = blvdFolder,
	})

	-- South Boulevard turnabout apron (Z = 394..410)
	makePart({
		name = "BoulevardSouthApron",
		size = Vector3.new(54, 0.28, 16),
		cframe = CFrame.new(0, 2.04, 402),
		color = Color3.fromRGB(154, 156, 160),
		material = Enum.Material.Concrete,
		parent = blvdFolder,
	})

	-- Raised sidewalks along both sides of Fiesta Boulevard (X = +/-15.0..+/-20.0, meeting 76x84 lot gates cleanly)
	local sidewalkColor = Color3.fromRGB(210, 206, 196)
	local curbColor = Color3.fromRGB(224, 220, 212)
	for _, side in ipairs({ -1, 1 }) do
		makePart({
			name = if side < 0 then "SidewalkWest" else "SidewalkEast",
			size = Vector3.new(5.0, 0.36, blvdLen),
			cframe = CFrame.new(side * 17.5, 2.12, blvdCenterZ),
			color = sidewalkColor,
			material = Enum.Material.Concrete,
			parent = blvdFolder,
		})

		-- Segmented raised curbs with smooth open gaps at cross-street (Z=66..78) and all 3 lot gates (122, 234, 346)
		local curbSegments = {
			{ z0 = 48, z1 = 65 },
			{ z0 = 79, z1 = 112 },
			{ z0 = 132, z1 = 224 },
			{ z0 = 244, z1 = 336 },
			{ z0 = 356, z1 = 396 },
		}
		for segIdx, seg in ipairs(curbSegments) do
			local segLen = seg.z1 - seg.z0
			makePart({
				name = string.format("BoulevardCurb_%s_%d", if side < 0 then "W" else "E", segIdx),
				size = Vector3.new(0.75, 0.52, segLen),
				cframe = CFrame.new(side * 15.35, 2.26, (seg.z0 + seg.z1) * 0.5),
				color = curbColor,
				material = Enum.Material.Concrete,
				parent = blvdFolder,
			})
			-- Layered stone/wood garden edge trim along the outer Boulevard sidewalk edge
			buildLayeredCurbTrim(
				blvdFolder,
				string.format("BlvdOuterTrim_%s_%d", if side < 0 then "W" else "E", segIdx),
				Vector3.new(side * 20.15, 2.0, seg.z0 + 0.6),
				Vector3.new(side * 20.15, 2.0, seg.z1 - 0.6)
			)
		end
	end

	-- Bamboo planter boxes with swaying fronds in open Fiesta Boulevard sidewalk pockets
	local blvdPlanterCoords = {
		{ x = -22.8, z = 95, phase = 0.4 },
		{ x = 22.8, z = 95, phase = 1.6 },
		{ x = -22.8, z = 195, phase = 2.8 },
		{ x = 22.8, z = 195, phase = 4.1 },
	}
	for pIdx, bp in ipairs(blvdPlanterCoords) do
		buildBambooPlanterBox(blvdFolder, "BlvdPlanter_" .. tostring(pIdx), CFrame.new(bp.x, 2.0, bp.z), bp.phase)
	end

	-- Crisp yellow dashed center striping running linearly from Z = 56 to Z = 388
	local zCursor = 56
	local stripeIdx = 1
	while zCursor <= 388 do
		makePart({
			name = "CenterStripe_" .. tostring(stripeIdx),
			size = Vector3.new(0.6, 0.06, 5.6),
			cframe = CFrame.new(0, 2.21, zCursor),
			color = C.SunYellow,
			material = Enum.Material.SmoothPlastic,
			canCollide = false,
			parent = blvdFolder,
		})
		zCursor += 11.0
		stripeIdx += 1
	end

	-- White pedestrian crosswalks at Covered Court entrance (Z=50), 36-stud lot alleys (Z=178, Z=290), & south end (Z=392)
	for cwIdx, cwZ in ipairs({ 50, 178, 290, 392 }) do
		for bar = -4, 4 do
			makePart({
				name = string.format("Crosswalk_%d_%d", cwIdx, bar + 5),
				size = Vector3.new(1.8, 0.06, 5.4),
				cframe = CFrame.new(bar * 3.1, 2.21, cwZ),
				color = C.White,
				material = Enum.Material.SmoothPlastic,
				canCollide = false,
				parent = blvdFolder,
			})
		end
	end

	-- Fiesta Banderitas Poles + Overhead Crisscrossing Banderitas raised high (all flags >= FloorTopY + 22, clear of lot gate medallions)
	local blvdPoleZs = { 56, 80, 178, 290, 392 }
	local poleH = 27
	for idx, pz in ipairs(blvdPoleZs) do
		for _, side in ipairs({ -1, 1 }) do
			local px = side * 18.6
			makePart({
				name = string.format("BlvdBanderitasPost_%s_%d", if side < 0 then "W" else "E", idx),
				size = Vector3.new(poleH, 0.95, 0.95),
				cframe = CFrame.new(px, 2.0 + poleH * 0.5, pz) * CFrame.Angles(0, 0, math.pi / 2),
				color = C.WarmWood,
				material = Enum.Material.Wood,
				shape = Enum.PartType.Cylinder,
				parent = blvdFolder,
			})
			local globe = makePart({
				name = string.format("BlvdPostLantern_%s_%d", if side < 0 then "W" else "E", idx),
				size = Vector3.new(1.75, 1.75, 1.75),
				cframe = CFrame.new(px, 2.0 + poleH + 0.9, pz),
				color = Color3.fromRGB(255, 224, 168),
				material = Enum.Material.SmoothPlastic,
				shape = Enum.PartType.Ball,
				canCollide = false,
				parent = blvdFolder,
			})
			if idx % 2 == 1 then
				local light = Instance.new("PointLight")
				light.Color = Color3.fromRGB(255, 214, 150)
				light.Brightness = 0.70
				light.Range = 18
				light.Parent = globe
			end
		end

		-- Cross-boulevard banderitas at every pole pair (high overhead, clear of lot gate medallions)
		local topY = 2.0 + poleH - 0.8
		buildBanderitasString(blvdFolder, Vector3.new(-18.6, topY, pz), Vector3.new(18.6, topY, pz), 14, 1.6)
		if idx % 2 == 0 then
			buildStringLanterns(blvdFolder, Vector3.new(-18.6, topY - 0.9, pz), Vector3.new(18.6, topY - 0.9, pz), 8, 1.4)
		end

		-- Diagonal crisscrossing fiesta banderitas between consecutive pole pairs (high overhead canopy)
		if idx < #blvdPoleZs then
			local nextZ = blvdPoleZs[idx + 1]
			buildBanderitasString(blvdFolder, Vector3.new(-18.6, topY, pz), Vector3.new(18.6, topY, nextZ), 16, 2.0)
			buildBanderitasString(blvdFolder, Vector3.new(18.6, topY, pz), Vector3.new(-18.6, topY, nextZ), 16, 2.0)
		end
	end

	-- Overhead welcome banderitas connecting Boulevard north poles straight into the Covered Court eaves
	buildBanderitasString(blvdFolder, Vector3.new(-18.6, 28.2, 56), Vector3.new(-14, 24.4, 36), 10, 1.4)
	buildBanderitasString(blvdFolder, Vector3.new(18.6, 28.2, 56), Vector3.new(14, 24.4, 36), 10, 1.4)

	-- Warm Barangay Lampposts lining both sidewalks strictly in the open alley/end zones (never clipping lot gates or signs)
	for _, lz in ipairs({ 82, 174, 182, 286, 294, 388 }) do
		buildLampPost(blvdFolder, CFrame.new(-18.2, 2.15, lz) * CFrame.Angles(0, math.rad(-90), 0))
		buildLampPost(blvdFolder, CFrame.new(18.2, 2.15, lz) * CFrame.Angles(0, math.rad(90), 0))
	end

	-- Jeepney & Tricycle Stops tucked cleanly in the 36-stud green alleys between residential lots
	buildWaitingShed(blvdFolder, CFrame.lookAt(Vector3.new(-26, 2.05, 178), Vector3.new(0, 2.05, 178)), C.CourtBlue, "PARADA • NORTH")
	buildWaitingShed(blvdFolder, CFrame.lookAt(Vector3.new(26, 2.05, 290), Vector3.new(0, 2.05, 290)), C.FiestaRed, "PARADA • SOUTH")

	-- Parked Iconic Fiesta Jeepney & Tricycles along the boulevard curb (clear of center lane & lot gates)
	buildMiniJeepney(blvdFolder, CFrame.new(-11.2, 2.15, 178) * CFrame.Angles(0, 0, 0), C.FiestaRed, C.SunYellow)
	buildTricycle(blvdFolder, CFrame.new(11.4, 2.15, 290) * CFrame.Angles(0, math.rad(180), 0), C.SkyBlue)
	buildTricycle(blvdFolder, CFrame.new(-11.4, 2.15, 384) * CFrame.Angles(0, math.rad(14), 0), C.LeafGreen)

	-- Festive South Boulevard Welcome Arch framing the residential promenade
	for _, side in ipairs({ -1, 1 }) do
		makePart({
			name = if side < 0 then "SouthArchPillarW" else "SouthArchPillarE",
			size = Vector3.new(2.4, 17, 2.4),
			cframe = CFrame.new(side * 20.5, 10.5, 404),
			color = C.CourtBlue,
			material = Enum.Material.Concrete,
			parent = blvdFolder,
		})
		makePart({
			name = if side < 0 then "SouthArchLanternW" else "SouthArchLanternE",
			size = Vector3.new(2.5, 2.5, 2.5),
			cframe = CFrame.new(side * 20.5, 20.0, 404),
			color = Color3.fromRGB(255, 224, 168),
			material = Enum.Material.SmoothPlastic,
			shape = Enum.PartType.Ball,
			canCollide = false,
			parent = blvdFolder,
		})
	end
	local archBeam = makePart({
		name = "SouthArchBanner",
		size = Vector3.new(43, 3.4, 1.2),
		cframe = CFrame.new(0, 17.6, 404),
		color = C.FiestaRed,
		material = Enum.Material.SmoothPlastic,
		canCollide = false,
		parent = blvdFolder,
	})
	createFasciaSurfaceGui(archBeam, Enum.NormalId.Front, "FIESTA BOULEVARD", "BARANGAY RESIDENTIAL LOTS", C.FiestaRed)
	createFasciaSurfaceGui(archBeam, Enum.NormalId.Back, "MABUHAY SA BARANGAY!", "WALK NORTH TO COVERED COURT", C.FiestaRed)

	-- Lush Tropical Palms & Banana Trees lining the 36-stud alleys & boulevard ends
	local blvdTrees = {
		{ pos = Vector3.new(-24, 2, 78), banana = false },
		{ pos = Vector3.new(24, 2, 78), banana = false },
		{ pos = Vector3.new(-38, 2, 178), banana = true },
		{ pos = Vector3.new(28, 2, 178), banana = false },
		{ pos = Vector3.new(-28, 2, 290), banana = false },
		{ pos = Vector3.new(38, 2, 290), banana = true },
		{ pos = Vector3.new(-28, 2, 398), banana = false },
		{ pos = Vector3.new(28, 2, 398), banana = false },
	}
	for _, t in ipairs(blvdTrees) do
		buildTropicalTree(blvdFolder, t.pos, t.banana)
	end
end

local function buildLayeredHill(
	parent: Instance,
	name: string,
	centerPos: Vector3,
	baseSize: Vector3,
	color: Color3,
	yawDeg: number
)
	local baseCF = CFrame.new(centerPos) * CFrame.Angles(0, math.rad(yawDeg), 0)
	-- Lower broad mound
	makePart({
		name = name .. "_Base",
		size = Vector3.new(baseSize.X, baseSize.Y * 0.45, baseSize.Z),
		cframe = baseCF * CFrame.new(0, baseSize.Y * 0.225, 0),
		color = color,
		material = Enum.Material.Grass,
		parent = parent,
	})
	-- Mid terraced ridge
	makePart({
		name = name .. "_Mid",
		size = Vector3.new(baseSize.X * 0.72, baseSize.Y * 0.35, baseSize.Z * 0.72),
		cframe = baseCF * CFrame.new(0, baseSize.Y * 0.58, 0),
		color = color,
		material = Enum.Material.Grass,
		parent = parent,
	})
	-- Upper rounded summit
	makePart({
		name = name .. "_Peak",
		size = Vector3.new(baseSize.X * 0.42, baseSize.Y * 0.28, baseSize.Z * 0.44),
		cframe = baseCF * CFrame.new(0, baseSize.Y * 0.84, 0),
		color = Color3.new(
			math.clamp(color.R * 1.08, 0, 1),
			math.clamp(color.G * 1.08, 0, 1),
			math.clamp(color.B * 1.05, 0, 1)
		),
		material = Enum.Material.Grass,
		parent = parent,
	})
end

local function buildPerimeterHorizon(root: Folder)
	local horizonFolder = Instance.new("Folder")
	horizonFolder.Name = "BarangayHorizon"
	horizonFolder.Parent = root

	local hillNear = Color3.fromRGB(78, 168, 72)
	local hillMid = Color3.fromRGB(58, 142, 74)
	local hillFar = Color3.fromRGB(48, 118, 86)

	-- Layered green hills & distant tropical mountains cleanly outside |X| > 260, Z > 430, and Z < -420
	local hillSpecs: { { pos: Vector3, size: Vector3, color: Color3, yaw: number } } = {
		-- West horizon (X = -320..-420)
		{ pos = Vector3.new(-320, 2, -260), size = Vector3.new(110, 56, 150), color = hillNear, yaw = 12 },
		{ pos = Vector3.new(-325, 2, -40), size = Vector3.new(110, 54, 150), color = hillNear, yaw = -8 },
		{ pos = Vector3.new(-325, 2, 160), size = Vector3.new(115, 58, 160), color = hillNear, yaw = 10 },
		{ pos = Vector3.new(-320, 2, 340), size = Vector3.new(115, 54, 150), color = hillNear, yaw = -12 },
		{ pos = Vector3.new(-420, 2, -140), size = Vector3.new(130, 92, 210), color = hillFar, yaw = -14 },
		{ pos = Vector3.new(-420, 2, 210), size = Vector3.new(130, 96, 220), color = hillMid, yaw = 10 },
		-- East horizon (X = +320..+420)
		{ pos = Vector3.new(320, 2, -260), size = Vector3.new(110, 56, 150), color = hillNear, yaw = -12 },
		{ pos = Vector3.new(325, 2, -40), size = Vector3.new(110, 54, 150), color = hillNear, yaw = 8 },
		{ pos = Vector3.new(325, 2, 160), size = Vector3.new(115, 58, 160), color = hillNear, yaw = -10 },
		{ pos = Vector3.new(320, 2, 340), size = Vector3.new(115, 54, 150), color = hillNear, yaw = 12 },
		{ pos = Vector3.new(420, 2, -140), size = Vector3.new(130, 92, 210), color = hillFar, yaw = 14 },
		{ pos = Vector3.new(420, 2, 210), size = Vector3.new(130, 96, 220), color = hillMid, yaw = -10 },
		-- South horizon behind Fiesta Boulevard & 76x84 lots (Z = 450..480)
		{ pos = Vector3.new(-175, 2, 460), size = Vector3.new(150, 62, 75), color = hillNear, yaw = 8 },
		{ pos = Vector3.new(0, 2, 468), size = Vector3.new(185, 74, 78), color = hillMid, yaw = 0 },
		{ pos = Vector3.new(175, 2, 460), size = Vector3.new(150, 62, 75), color = hillNear, yaw = -8 },
		-- North horizon beyond the 500-stud 10-Biome Open Fiesta Range (Z = -735..-745)
		{ pos = Vector3.new(-185, 2, -735), size = Vector3.new(150, 68, 70), color = hillNear, yaw = -10 },
		{ pos = Vector3.new(0, 2, -745), size = Vector3.new(190, 82, 74), color = hillMid, yaw = 4 },
		{ pos = Vector3.new(185, 2, -735), size = Vector3.new(150, 68, 70), color = hillNear, yaw = 10 },
	}
	for i, h in ipairs(hillSpecs) do
		buildLayeredHill(horizonFolder, "HorizonHill_" .. tostring(i), h.pos, h.size, h.color, h.yaw)
	end

	-- Distant colorful Barangay rooftops dotting the outer town ring (completely clear of 76x84 lots & Open Fiesta Range)
	local distantHouses: { { pos: Vector3, lookAt: Vector3, wall: Color3, roof: Color3, bahay: boolean } } = {
		-- West outer neighborhood behind LOT 01..03 (|X| > 140)
		{ pos = Vector3.new(-155, 2, 132), lookAt = Vector3.new(-104, 2, 132), wall = Color3.fromRGB(255, 224, 156), roof = C.FiestaRed, bahay = false },
		{ pos = Vector3.new(-162, 2, 234), lookAt = Vector3.new(-104, 2, 234), wall = Color3.fromRGB(178, 228, 248), roof = C.CourtBlue, bahay = true },
		{ pos = Vector3.new(-158, 2, 346), lookAt = Vector3.new(-104, 2, 346), wall = Color3.fromRGB(255, 202, 182), roof = Color3.fromRGB(172, 64, 52), bahay = false },
		-- East outer neighborhood behind LOT 04..06 (|X| > 140)
		{ pos = Vector3.new(155, 2, 132), lookAt = Vector3.new(104, 2, 132), wall = Color3.fromRGB(186, 236, 196), roof = C.CourtBlue, bahay = false },
		{ pos = Vector3.new(162, 2, 234), lookAt = Vector3.new(104, 2, 234), wall = Color3.fromRGB(255, 214, 168), roof = C.FiestaRed, bahay = true },
		{ pos = Vector3.new(158, 2, 346), lookAt = Vector3.new(104, 2, 346), wall = Color3.fromRGB(174, 222, 250), roof = C.FiestaRed, bahay = false },
		-- South outer village past Fiesta Boulevard arch (Z > 416)
		{ pos = Vector3.new(-74, 2, 422), lookAt = Vector3.new(-40, 2, 380), wall = Color3.fromRGB(255, 224, 174), roof = C.FiestaRed, bahay = false },
		{ pos = Vector3.new(74, 2, 422), lookAt = Vector3.new(40, 2, 380), wall = Color3.fromRGB(182, 232, 248), roof = C.CourtBlue, bahay = false },
		-- North riverside hillside homes cleanly outside Open Fiesta Range (|X| > 175)
		{ pos = Vector3.new(-188, 2, -210), lookAt = Vector3.new(-135, 2, -210), wall = Color3.fromRGB(255, 220, 166), roof = C.FiestaRed, bahay = true },
		{ pos = Vector3.new(188, 2, -210), lookAt = Vector3.new(135, 2, -210), wall = Color3.fromRGB(182, 236, 204), roof = C.CourtBlue, bahay = true },
		{ pos = Vector3.new(-196, 2, -310), lookAt = Vector3.new(-135, 2, -310), wall = Color3.fromRGB(255, 206, 186), roof = C.CourtBlue, bahay = false },
		{ pos = Vector3.new(196, 2, -310), lookAt = Vector3.new(135, 2, -310), wall = Color3.fromRGB(184, 224, 250), roof = C.FiestaRed, bahay = false },
	}
	for _, spec in ipairs(distantHouses) do
		buildFilipinoHouse(horizonFolder, CFrame.lookAt(spec.pos, spec.lookAt), spec.wall, spec.roof, spec.bahay)
	end

	-- Perimeter tropical palms & banana groves framing the residential backyards & outer town
	local perimeterTrees = {
		-- Behind West lots (LOT 01..03, X < -118)
		{ pos = Vector3.new(-122, 2, 108), banana = true },
		{ pos = Vector3.new(-126, 2, 178), banana = false },
		{ pos = Vector3.new(-122, 2, 248), banana = true },
		{ pos = Vector3.new(-126, 2, 318), banana = false },
		{ pos = Vector3.new(-122, 2, 376), banana = true },
		-- Behind East lots (LOT 04..06, X > 118)
		{ pos = Vector3.new(122, 2, 108), banana = true },
		{ pos = Vector3.new(126, 2, 178), banana = false },
		{ pos = Vector3.new(122, 2, 248), banana = true },
		{ pos = Vector3.new(126, 2, 318), banana = false },
		{ pos = Vector3.new(122, 2, 376), banana = true },
		-- Outer East/West hillside fringes
		{ pos = Vector3.new(-215, 2, 128), banana = false },
		{ pos = Vector3.new(-218, 2, 248), banana = true },
		{ pos = Vector3.new(-212, 2, 358), banana = false },
		{ pos = Vector3.new(215, 2, 128), banana = false },
		{ pos = Vector3.new(218, 2, 248), banana = true },
		{ pos = Vector3.new(212, 2, 358), banana = false },
		-- South & North horizon tree clusters (cleanly outside Open Fiesta Range |X| > 150)
		{ pos = Vector3.new(-42, 2, 418), banana = false },
		{ pos = Vector3.new(42, 2, 418), banana = false },
		{ pos = Vector3.new(-155, 2, -195), banana = false },
		{ pos = Vector3.new(155, 2, -195), banana = false },
		{ pos = Vector3.new(-158, 2, -295), banana = true },
		{ pos = Vector3.new(158, 2, -295), banana = true },
		{ pos = Vector3.new(-155, 2, -375), banana = false },
		{ pos = Vector3.new(155, 2, -375), banana = false },
	}
	for _, t in ipairs(perimeterTrees) do
		buildTropicalTree(horizonFolder, t.pos, t.banana)
	end
end

-- Startup Stage 1 Bahay Kubo populated inside every lot's HouseModel so no lot EVER appears empty
local function buildStartupBahayKubo(houseModel: Model, baseCF: CFrame)
	local bambooColor = C.Bamboo
	local wovenWallColor = Color3.fromRGB(204, 182, 122)
	local nipaColor = Color3.fromRGB(156, 118, 66)
	local stiltH = 3.4
	local floorY = stiltH + 0.4

	-- 6 Raised Bamboo Stilts
	for sIdx, sOff in ipairs({
		Vector3.new(-6.2, stiltH * 0.5, -5.2),
		Vector3.new(0, stiltH * 0.5, -5.2),
		Vector3.new(6.2, stiltH * 0.5, -5.2),
		Vector3.new(-6.2, stiltH * 0.5, 5.2),
		Vector3.new(0, stiltH * 0.5, 5.2),
		Vector3.new(6.2, stiltH * 0.5, 5.2),
	}) do
		makePart({
			name = "KuboStilt_" .. tostring(sIdx),
			size = Vector3.new(stiltH, 1.0, 1.0),
			cframe = baseCF * CFrame.new(sOff) * CFrame.Angles(0, 0, math.pi / 2),
			color = bambooColor,
			material = Enum.Material.Wood,
			shape = Enum.PartType.Cylinder,
			parent = houseModel,
		})
	end

	-- Raised Timber Floor Deck & Front Porch
	local floorDeck = makePart({
		name = "KuboFloor",
		size = Vector3.new(15.0, 0.8, 12.6),
		cframe = baseCF * CFrame.new(0, floorY, 0),
		color = C.WarmWood,
		material = Enum.Material.WoodPlanks,
		parent = houseModel,
	})
	houseModel.PrimaryPart = floorDeck

	makePart({
		name = "KuboPorch",
		size = Vector3.new(10.0, 0.65, 3.6),
		cframe = baseCF * CFrame.new(0, floorY - 0.08, -7.8),
		color = C.WarmWood,
		material = Enum.Material.WoodPlanks,
		parent = houseModel,
	})

	-- Woven Bamboo Walls (Back, Left, Right, and Front flanking doorway)
	local wallH = 6.8
	local wallMidY = floorY + 0.4 + wallH * 0.5
	makePart({
		name = "KuboWallBack",
		size = Vector3.new(13.8, wallH, 0.7),
		cframe = baseCF * CFrame.new(0, wallMidY, 5.6),
		color = wovenWallColor,
		material = Enum.Material.WoodPlanks,
		parent = houseModel,
	})
	makePart({
		name = "KuboWallLeft",
		size = Vector3.new(0.7, wallH, 11.4),
		cframe = baseCF * CFrame.new(-6.6, wallMidY, 0),
		color = wovenWallColor,
		material = Enum.Material.WoodPlanks,
		parent = houseModel,
	})
	makePart({
		name = "KuboWallRight",
		size = Vector3.new(0.7, wallH, 11.4),
		cframe = baseCF * CFrame.new(6.6, wallMidY, 0),
		color = wovenWallColor,
		material = Enum.Material.WoodPlanks,
		parent = houseModel,
	})
	makePart({
		name = "KuboWallFrontLeft",
		size = Vector3.new(4.9, wallH, 0.7),
		cframe = baseCF * CFrame.new(-4.45, wallMidY, -5.6),
		color = wovenWallColor,
		material = Enum.Material.WoodPlanks,
		parent = houseModel,
	})
	makePart({
		name = "KuboWallFrontRight",
		size = Vector3.new(4.9, wallH, 0.7),
		cframe = baseCF * CFrame.new(4.45, wallMidY, -5.6),
		color = wovenWallColor,
		material = Enum.Material.WoodPlanks,
		parent = houseModel,
	})
	makePart({
		name = "KuboDoorHeader",
		size = Vector3.new(4.2, 1.8, 0.7),
		cframe = baseCF * CFrame.new(0, floorY + 0.4 + wallH - 0.9, -5.6),
		color = C.WarmWood,
		material = Enum.Material.WoodPlanks,
		parent = houseModel,
	})

	-- Traditional Awning Windows with Bamboo Frames
	for _, wx in ipairs({ -4.5, 4.5 }) do
		makePart({
			name = if wx < 0 then "KuboWindowLeft" else "KuboWindowRight",
			size = Vector3.new(2.8, 2.6, 0.45),
			cframe = baseCF * CFrame.new(wx, wallMidY + 0.3, -6.05),
			color = C.Cream,
			material = Enum.Material.SmoothPlastic,
			parent = houseModel,
		})
	end

	-- 4 Bamboo Corner Posts + 2 Front Porch Posts
	for pIdx, pOff in ipairs({
		Vector3.new(-6.7, wallMidY, -5.7),
		Vector3.new(6.7, wallMidY, -5.7),
		Vector3.new(-6.7, wallMidY, 5.7),
		Vector3.new(6.7, wallMidY, 5.7),
		Vector3.new(-4.6, wallMidY, -9.2),
		Vector3.new(4.6, wallMidY, -9.2),
	}) do
		makePart({
			name = "KuboCornerPost_" .. tostring(pIdx),
			size = Vector3.new(0.85, wallH + 0.6, 0.85),
			cframe = baseCF * CFrame.new(pOff),
			color = bambooColor,
			material = Enum.Material.Wood,
			parent = houseModel,
		})
	end

	-- Steep Pitched Nipa Thatch Roof (Left, Right, Ridge Beam, and Front/Back Gables)
	local roofBaseY = floorY + 0.4 + wallH
	makePart({
		name = "NipaRoofLeft",
		size = Vector3.new(11.4, 0.85, 19.2),
		cframe = baseCF * CFrame.new(-4.4, roofBaseY + 3.4, -1.2) * CFrame.Angles(0, 0, math.rad(38)),
		color = nipaColor,
		material = Enum.Material.WoodPlanks,
		parent = houseModel,
	})
	makePart({
		name = "NipaRoofRight",
		size = Vector3.new(11.4, 0.85, 19.2),
		cframe = baseCF * CFrame.new(4.4, roofBaseY + 3.4, -1.2) * CFrame.Angles(0, 0, math.rad(-38)),
		color = nipaColor,
		material = Enum.Material.WoodPlanks,
		parent = houseModel,
	})
	makePart({
		name = "NipaRoofRidge",
		size = Vector3.new(1.5, 1.3, 19.8),
		cframe = baseCF * CFrame.new(0, roofBaseY + 6.8, -1.2),
		color = C.Bamboo,
		material = Enum.Material.Wood,
		parent = houseModel,
	})

	-- Wooden Front Steps & Bamboo Handrails leading down to the front courtyard
	for step = 1, 3 do
		local stepY = (step - 0.5) * (floorY / 3)
		local stepZ = -9.8 - (3 - step) * 1.1
		makePart({
			name = "KuboStep_" .. tostring(step),
			size = Vector3.new(4.4, 0.55, 1.25),
			cframe = baseCF * CFrame.new(0, stepY, stepZ),
			color = C.WarmWood,
			material = Enum.Material.WoodPlanks,
			parent = houseModel,
		})
	end
	for _, rx in ipairs({ -2.4, 2.4 }) do
		makePart({
			name = if rx < 0 then "KuboStepRailL" else "KuboStepRailR",
			size = Vector3.new(0.45, 0.45, 4.4),
			cframe = baseCF * CFrame.new(rx, floorY * 0.55 + 1.2, -10.8) * CFrame.Angles(math.rad(-34), 0, 0),
			color = bambooColor,
			material = Enum.Material.Wood,
			parent = houseModel,
		})
	end

	-- Warm Amber Porch Lantern (glare-free SmoothPlastic + soft PointLight)
	local lantern = makePart({
		name = "KuboPorchLantern",
		size = Vector3.new(1.35, 1.35, 1.35),
		cframe = baseCF * CFrame.new(0, roofBaseY - 0.5, -8.6),
		color = Color3.fromRGB(255, 224, 168),
		material = Enum.Material.SmoothPlastic,
		shape = Enum.PartType.Ball,
		canCollide = false,
		parent = houseModel,
	})
	local light = Instance.new("PointLight")
	light.Color = Color3.fromRGB(255, 214, 150)
	light.Brightness = 0.75
	light.Range = 16
	light.Parent = lantern
end

local function buildPicketFenceRun(
	parent: Instance,
	runName: string,
	centerCF: CFrame,
	lengthX: number,
	picketColor: Color3,
	railColor: Color3
)
	-- Bamboo horizontal rails (lower + upper)
	for idx, ry in ipairs({ 0.9, 2.35 }) do
		makePart({
			name = runName .. "_Rail" .. tostring(idx),
			size = Vector3.new(lengthX, 0.28, 0.34),
			cframe = centerCF * CFrame.new(0, ry, 0),
			color = railColor,
			material = Enum.Material.Wood,
			parent = parent,
		})
	end

	-- Crisp white picket slats spaced cleanly along the run
	local picketSpacing = 2.6
	local count = math.max(2, math.floor(lengthX / picketSpacing))
	local startX = -lengthX * 0.5 + 0.6
	local step = (lengthX - 1.2) / math.max(1, count - 1)
	for i = 0, count - 1 do
		local px = startX + i * step
		makePart({
			name = runName .. "_Picket_" .. tostring(i + 1),
			size = Vector3.new(0.58, 2.95, 0.24),
			cframe = centerCF * CFrame.new(px, 1.55, 0),
			color = picketColor,
			material = Enum.Material.WoodPlanks,
			canCollide = false,
			parent = parent,
		})
	end

	-- Solid invisible collision barrier for the fence run so players walk through the open gate
	makePart({
		name = runName,
		size = Vector3.new(lengthX, 3.0, 0.65),
		cframe = centerCF * CFrame.new(0, 1.5, 0),
		color = picketColor,
		material = Enum.Material.SmoothPlastic,
		transparency = 1,
		canCollide = true,
		parent = parent,
	})
end

local function buildGateOverheadSign(lotFolder: Folder, lotCF: CFrame, lotD: number, lotLabel: string)
	local gateZ = -lotD * 0.5
	local signY = 13.0 -- FloorTopY (2) + 13.0 = Y 15.0, raised cleanly above gate & boulevard sightlines

	-- Sleek twin wooden arch posts & low crossbar well below the floating medallion (no 3D occlusion)
	for _, side in ipairs({ -1, 1 }) do
		makePart({
			name = if side < 0 then "GateSignPostL" else "GateSignPostR",
			size = Vector3.new(0.65, 4.4, 0.65),
			cframe = lotCF * CFrame.new(side * 8.6, 8.0, gateZ),
			color = C.WarmWood,
			material = Enum.Material.Wood,
			canCollide = false,
			parent = lotFolder,
		})
	end

	makePart({
		name = "GateArchBeam",
		size = Vector3.new(17.6, 0.5, 0.5),
		cframe = lotCF * CFrame.new(0, 9.8, gateZ),
		color = C.WarmWood,
		material = Enum.Material.WoodPlanks,
		canCollide = false,
		parent = lotFolder,
	})

	-- Non-occluded GateOverheadSign model with tiny invisible MedallionAnchor at Y = FloorTopY + 13.0
	local gateSign = Instance.new("Model")
	gateSign.Name = "GateOverheadSign"
	gateSign:SetAttribute("LotLabel", lotLabel)
	gateSign.Parent = lotFolder

	local medallionAnchor = makePart({
		name = "MedallionAnchor",
		size = Vector3.new(0.2, 0.2, 0.2),
		cframe = lotCF * CFrame.new(0, signY, gateZ),
		color = C.SunYellow,
		material = Enum.Material.SmoothPlastic,
		transparency = 1,
		canCollide = false,
		parent = gateSign,
	})
	gateSign.PrimaryPart = medallionAnchor

	local bb = Instance.new("BillboardGui")
	bb.Name = "GateSignGui"
	bb.Size = UDim2.fromOffset(104, 128)
	bb.StudsOffsetWorldSpace = Vector3.new(0, 0, 0)
	bb.AlwaysOnTop = false
	bb.LightInfluence = 0
	bb.MaxDistance = 42
	bb.Parent = medallionAnchor

	local rootFrame = Instance.new("Frame")
	rootFrame.Name = "MedallionRoot"
	rootFrame.Size = UDim2.fromScale(1, 1)
	rootFrame.BackgroundTransparency = 1
	rootFrame.BorderSizePixel = 0
	rootFrame.Parent = bb

	-- Row 1: Top circular portrait badge (82x82, Y = 2..84)
	local circle = Instance.new("Frame")
	circle.Name = "PortraitCircle"
	circle.Size = UDim2.fromOffset(82, 82)
	circle.Position = UDim2.new(0.5, 0, 0, 2)
	circle.AnchorPoint = Vector2.new(0.5, 0)
	circle.BackgroundColor3 = Color3.fromRGB(24, 34, 56)
	circle.BackgroundTransparency = 0.04
	circle.BorderSizePixel = 0
	circle.ZIndex = 1
	circle.Parent = rootFrame

	local circleCorner = Instance.new("UICorner")
	circleCorner.CornerRadius = UDim.new(0.5, 0)
	circleCorner.Parent = circle

	local circleStroke = Instance.new("UIStroke")
	circleStroke.Color = C.SunYellow
	circleStroke.Thickness = 3.5
	circleStroke.Parent = circle

	local avatarImg = Instance.new("ImageLabel")
	avatarImg.Name = "AvatarImage"
	avatarImg.Size = UDim2.fromScale(1, 1)
	avatarImg.Position = UDim2.fromScale(0, 0)
	avatarImg.BackgroundColor3 = Color3.fromRGB(244, 240, 232)
	avatarImg.BorderSizePixel = 0
	avatarImg.Image = ""
	avatarImg.ScaleType = Enum.ScaleType.Crop
	avatarImg.Visible = false
	avatarImg.ZIndex = 3
	avatarImg.Parent = circle

	local avCorner = Instance.new("UICorner")
	avCorner.CornerRadius = UDim.new(0.5, 0)
	avCorner.Parent = avatarImg

	local ownerLbl = Instance.new("TextLabel")
	ownerLbl.Name = "OwnerLabel"
	ownerLbl.BackgroundTransparency = 1
	ownerLbl.Position = UDim2.fromScale(0.08, 0.28)
	ownerLbl.Size = UDim2.fromScale(0.84, 0.44)
	ownerLbl.Font = Enum.Font.FredokaOne
	ownerLbl.Text = lotLabel
	ownerLbl.TextColor3 = C.SunYellow
	ownerLbl.TextXAlignment = Enum.TextXAlignment.Center
	ownerLbl.TextScaled = true
	ownerLbl.ZIndex = 2
	ownerLbl.Parent = circle
	addTextStroke(ownerLbl, 2.5)

	-- Row 2: Bottom RatePill (102x32, Y = 92..124) — zero overlap with portrait circle
	local ratePill = Instance.new("Frame")
	ratePill.Name = "RatePill"
	ratePill.Size = UDim2.fromOffset(102, 32)
	ratePill.Position = UDim2.new(0.5, 0, 0, 92)
	ratePill.AnchorPoint = Vector2.new(0.5, 0)
	ratePill.BackgroundColor3 = Color3.fromRGB(20, 28, 46)
	ratePill.BackgroundTransparency = 0.08
	ratePill.BorderSizePixel = 0
	ratePill.ZIndex = 3
	ratePill.Parent = rootFrame

	local pillCorner = Instance.new("UICorner")
	pillCorner.CornerRadius = UDim.new(0.5, 0)
	pillCorner.Parent = ratePill

	local pillStroke = Instance.new("UIStroke")
	pillStroke.Color = C.SunYellow
	pillStroke.Thickness = 2.5
	pillStroke.Parent = ratePill

	local rateLbl = Instance.new("TextLabel")
	rateLbl.Name = "RateLabel"
	rateLbl.BackgroundTransparency = 1
	rateLbl.Position = UDim2.fromOffset(6, 2)
	rateLbl.Size = UDim2.new(1, -12, 1, -4)
	rateLbl.Font = Enum.Font.FredokaOne
	rateLbl.Text = "Php 0/s"
	rateLbl.TextColor3 = Color3.fromRGB(74, 255, 114)
	rateLbl.TextXAlignment = Enum.TextXAlignment.Center
	rateLbl.TextScaled = true
	rateLbl.ZIndex = 4
	rateLbl.Parent = ratePill
	addTextStroke(rateLbl, 2.5)
end

local function buildWoodenUpgradeBoard(
	lotFolder: Folder,
	boardName: string,
	promptName: string,
	padName: string,
	padType: string,
	lotId: number,
	boardCF: CFrame,
	padCF: CFrame,
	titleText: string,
	costText: string,
	actionText: string,
	objectText: string,
	accentColor: Color3
)
	local boardModel = Instance.new("Model")
	boardModel.Name = boardName
	boardModel:SetAttribute("LotId", lotId)
	boardModel:SetAttribute("BoardType", padType)
	boardModel.Parent = lotFolder

	-- Twin timber support posts
	for _, side in ipairs({ -1, 1 }) do
		makePart({
			name = "BoardPost_" .. (if side < 0 then "L" else "R"),
			size = Vector3.new(0.65, 7.6, 0.65),
			cframe = boardCF * CFrame.new(side * 3.8, 3.8, 0),
			color = Color3.fromRGB(134, 86, 42),
			material = Enum.Material.Wood,
			parent = boardModel,
		})
	end

	-- Sloped little nipa/wood roof eaves over the wooden sign board
	makePart({
		name = "BoardRoof",
		size = Vector3.new(9.2, 0.45, 2.0),
		cframe = boardCF * CFrame.new(0, 7.8, -0.1) * CFrame.Angles(math.rad(-14), 0, 0),
		color = accentColor,
		material = Enum.Material.WoodPlanks,
		canCollide = false,
		parent = boardModel,
	})

	-- Wooden plank sign face
	local boardFace = makePart({
		name = "BoardFace",
		size = Vector3.new(8.2, 4.4, 0.55),
		cframe = boardCF * CFrame.new(0, 5.2, 0),
		color = C.WarmWood,
		material = Enum.Material.WoodPlanks,
		parent = boardModel,
	})
	boardModel.PrimaryPart = boardFace

	local sGui = Instance.new("SurfaceGui")
	sGui.Name = "BoardSurfaceGui"
	sGui.Face = Enum.NormalId.Front
	sGui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	sGui.PixelsPerStud = 44
	sGui.LightInfluence = 0
	sGui.Parent = boardFace

	local bg = Instance.new("Frame")
	bg.Size = UDim2.fromScale(1, 1)
	bg.BackgroundColor3 = Color3.fromRGB(116, 74, 34)
	bg.BorderSizePixel = 0
	bg.Parent = sGui

	local stroke = Instance.new("UIStroke")
	stroke.Color = Color3.fromRGB(64, 38, 16)
	stroke.Thickness = 6
	stroke.Parent = bg

	local titleLbl = Instance.new("TextLabel")
	titleLbl.Name = "TitleLabel"
	titleLbl.BackgroundTransparency = 1
	titleLbl.Position = UDim2.fromScale(0.05, 0.08)
	titleLbl.Size = UDim2.fromScale(0.90, 0.44)
	titleLbl.Font = Enum.Font.FredokaOne
	titleLbl.Text = titleText
	titleLbl.TextColor3 = C.White
	titleLbl.TextScaled = true
	titleLbl.Parent = bg
	addTextStroke(titleLbl, 2.5)

	local costLbl = Instance.new("TextLabel")
	costLbl.Name = "CostLabel"
	costLbl.BackgroundTransparency = 1
	costLbl.Position = UDim2.fromScale(0.08, 0.54)
	costLbl.Size = UDim2.fromScale(0.84, 0.38)
	costLbl.Font = Enum.Font.FredokaOne
	costLbl.Text = costText
	costLbl.TextColor3 = Color3.fromRGB(102, 255, 132)
	costLbl.TextScaled = true
	costLbl.Parent = bg
	addTextStroke(costLbl, 2.5)

	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = promptName
	prompt.ActionText = actionText
	prompt.ObjectText = objectText
	prompt.KeyboardKeyCode = Enum.KeyCode.E
	prompt.MaxActivationDistance = 12
	prompt.HoldDuration = 0
	prompt.RequiresLineOfSight = false
	prompt.Parent = boardFace

	-- Front glowing trigger pad right in front of the wooden board
	local pad = makePart({
		name = padName,
		size = Vector3.new(6.8, 0.42, 4.4),
		cframe = padCF,
		color = accentColor,
		material = Enum.Material.Neon,
		canCollide = false,
		parent = lotFolder,
	})
	pad:SetAttribute("PadType", padType)
	pad:SetAttribute("LotId", lotId)

	makePart({
		name = padName .. "_Inner",
		size = Vector3.new(5.6, 0.16, 3.4),
		cframe = padCF * CFrame.new(0, 0.22, 0),
		color = C.Cream,
		material = Enum.Material.Plastic,
		topStuds = true,
		canCollide = false,
		parent = lotFolder,
	})
end

local function buildLotTrainingStation(lotFolder: Folder, lotCF: CFrame, lotId: number)
	-- Wooden training bench beside the plot's front-right yard
	local benchModel = Instance.new("Model")
	benchModel.Name = "LotDummyBench"
	benchModel:SetAttribute("LotId", lotId)
	benchModel.Parent = lotFolder

	local benchCF = lotCF * CFrame.new(28.5, 0.25, -43.0)
	local benchTop = makePart({
		name = "BenchTop",
		size = Vector3.new(6.4, 0.55, 2.6),
		cframe = benchCF * CFrame.new(0, 2.1, 0),
		color = C.WarmWood,
		material = Enum.Material.WoodPlanks,
		parent = benchModel,
	})
	benchModel.PrimaryPart = benchTop

	for _, lx in ipairs({ -2.6, 2.6 }) do
		for _, lz in ipairs({ -0.9, 0.9 }) do
			makePart({
				name = "BenchLeg",
				size = Vector3.new(0.45, 2.0, 0.45),
				cframe = benchCF * CFrame.new(lx, 1.0, lz),
				color = Color3.fromRGB(132, 84, 40),
				material = Enum.Material.Wood,
				parent = benchModel,
			})
		end
	end
	makePart({
		name = "BenchBrace",
		size = Vector3.new(5.2, 0.35, 0.4),
		cframe = benchCF * CFrame.new(0, 0.85, 0),
		color = Color3.fromRGB(132, 84, 40),
		material = Enum.Material.Wood,
		canCollide = false,
		parent = benchModel,
	})

	-- Upgradeable multi-part training dummy (Stage 1: Bamboo Dummy)
	local dummyModel = Instance.new("Model")
	dummyModel.Name = "LotDummyModel"
	dummyModel:SetAttribute("LotId", lotId)
	dummyModel:SetAttribute("DummyStage", 1)
	dummyModel.Parent = lotFolder

	local dummyCF = lotCF * CFrame.new(28.5, 0.25, -39.6)
	makePart({
		name = "DummyBase",
		size = Vector3.new(2.8, 0.5, 2.8),
		cframe = dummyCF * CFrame.new(0, 0.25, 0),
		color = Color3.fromRGB(136, 94, 48),
		material = Enum.Material.Wood,
		parent = dummyModel,
	})
	makePart({
		name = "DummyPost",
		size = Vector3.new(0.55, 5.2, 0.55),
		cframe = dummyCF * CFrame.new(0, 2.8, 0),
		color = C.Bamboo,
		material = Enum.Material.Wood,
		parent = dummyModel,
	})
	local dummyBody = makePart({
		name = "DummyBody",
		size = Vector3.new(3.0, 2.2, 2.2),
		cframe = dummyCF * CFrame.new(0, 3.6, 0) * CFrame.Angles(0, 0, math.pi / 2),
		color = Color3.fromRGB(186, 206, 88),
		material = Enum.Material.WoodPlanks,
		shape = Enum.PartType.Cylinder,
		parent = dummyModel,
	})
	dummyModel.PrimaryPart = dummyBody

	makePart({
		name = "DummyCrossArms",
		size = Vector3.new(4.2, 0.48, 0.48),
		cframe = dummyCF * CFrame.new(0, 4.1, 0),
		color = C.Bamboo,
		material = Enum.Material.Wood,
		canCollide = false,
		parent = dummyModel,
	})
	makePart({
		name = "DummyHead",
		size = Vector3.new(1.55, 1.55, 1.55),
		cframe = dummyCF * CFrame.new(0, 5.75, 0),
		color = Color3.fromRGB(218, 198, 138),
		material = Enum.Material.Wood,
		shape = Enum.PartType.Ball,
		canCollide = false,
		parent = dummyModel,
	})
	makePart({
		name = "DummyTargetRing",
		size = Vector3.new(0.24, 1.65, 1.65),
		cframe = dummyCF * CFrame.new(0, 3.6, -1.16) * CFrame.Angles(0, math.pi / 2, 0),
		color = C.FiestaRed,
		material = Enum.Material.Neon,
		shape = Enum.PartType.Cylinder,
		canCollide = false,
		parent = dummyModel,
	})

	-- Glowing white neon circle trigger pad right in front of the bench
	local padCF = lotCF * CFrame.new(28.5, 0.42, -48.0)
	local trainPad = makePart({
		name = "LotTrainPad",
		size = Vector3.new(0.38, 6.8, 6.8),
		cframe = padCF * CFrame.Angles(0, 0, math.pi / 2),
		color = C.White,
		material = Enum.Material.Neon,
		shape = Enum.PartType.Cylinder,
		canCollide = false,
		parent = lotFolder,
	})
	trainPad:SetAttribute("IsLotTrainPad", true)
	trainPad:SetAttribute("PadType", "LotTrain")
	trainPad:SetAttribute("LotId", lotId)

	makePart({
		name = "LotTrainPadRing",
		size = Vector3.new(0.22, 7.6, 7.6),
		cframe = padCF * CFrame.new(0, 0.08, 0) * CFrame.Angles(0, 0, math.pi / 2),
		color = Color3.fromRGB(224, 244, 255),
		material = Enum.Material.Neon,
		transparency = 0.3,
		shape = Enum.PartType.Cylinder,
		canCollide = false,
		parent = lotFolder,
	})
	createSignBillboard(trainPad, "TRAIN POWER", "STEP ON PAD", C.SkyBlue, 4.2, 160, 44, 42)
end

local function buildResidentialLots(root: Folder)
	local lotsRoot = Instance.new("Folder")
	lotsRoot.Name = "ResidentialLots"
	lotsRoot.Parent = root

	for _, lot in ipairs(GameConfig.ResidentialLots) do
		local lotFolder = Instance.new("Folder")
		lotFolder.Name = "Lot_" .. tostring(lot.id)
		lotFolder:SetAttribute("LotId", lot.id)
		lotFolder:SetAttribute("LotLabel", lot.label)
		lotFolder:SetAttribute("OwnerUserId", 0)
		lotFolder:SetAttribute("OwnerName", "")
		lotFolder:SetAttribute("HouseStage", 1)
		lotFolder:SetAttribute("StoredPhp", 0)
		lotFolder:SetAttribute("PhpPerMin", 0)
		lotFolder:SetAttribute("PhpPerSec", 0)
		lotFolder.Parent = lotsRoot

		-- lotCF Front (-Z) faces straight toward Fiesta Boulevard (X = 0)
		local lotCF = CFrame.lookAt(lot.originPos, lot.lookAtPos)
		local lotW = lot.lotSize.X -- 76 (along boulevard Z)
		local lotD = lot.lotSize.Z -- 84 (depth away from boulevard X)

		-- Spacious 76x84 yard turf, bright fenced PenArea & front paved walkway
		makePart({
			name = "LotGround",
			size = lot.lotSize,
			cframe = lotCF * CFrame.new(0, 0.05, 0),
			color = Color3.fromRGB(110, 198, 88),
			material = Enum.Material.Plastic,
			topStuds = true,
			parent = lotFolder,
		})
		local penArea = makePart({
			name = "PenArea",
			size = Vector3.new(56, 0.28, 38),
			cframe = lotCF * CFrame.new(0, 0.26, -15),
			color = Color3.fromRGB(122, 214, 96),
			material = Enum.Material.Plastic,
			topStuds = true,
			parent = lotFolder,
		})
		penArea:SetAttribute("IsPenArea", true)
		penArea:SetAttribute("LotId", lot.id)
		penArea:SetAttribute("PenMinLocalX", -24)
		penArea:SetAttribute("PenMaxLocalX", 22)
		penArea:SetAttribute("PenMinLocalZ", -26)
		penArea:SetAttribute("PenMaxLocalZ", 2)
		lotFolder:SetAttribute("PenMinLocalX", -24)
		lotFolder:SetAttribute("PenMaxLocalX", 22)
		lotFolder:SetAttribute("PenMinLocalZ", -26)
		lotFolder:SetAttribute("PenMaxLocalZ", 2)

		makePart({
			name = "LotCourtyard",
			size = Vector3.new(54, 0.16, 36),
			cframe = lotCF * CFrame.new(0, 0.18, -18),
			color = Color3.fromRGB(224, 218, 204),
			material = Enum.Material.Concrete,
			canCollide = false,
			parent = lotFolder,
		})
		-- Paved walkway connecting wide 16-stud front gate directly onto Fiesta Boulevard sidewalk
		makePart({
			name = "LotWalkway",
			size = Vector3.new(14, 0.28, 9.0),
			cframe = lotCF * CFrame.new(0, 0.16, -(lotD * 0.5 + 2.5)),
			color = Color3.fromRGB(214, 210, 200),
			material = Enum.Material.Concrete,
			parent = lotFolder,
		})

		-- White & Bamboo picket perimeter fence with wide open front gate
		local picketColor = Color3.fromRGB(252, 250, 244)
		local bambooRail = C.Bamboo
		buildPicketFenceRun(lotFolder, "FenceBack", lotCF * CFrame.new(0, 0.2, lotD * 0.5), lotW, picketColor, bambooRail)
		for _, side in ipairs({ -1, 1 }) do
			buildPicketFenceRun(
				lotFolder,
				if side < 0 then "FenceLeft" else "FenceRight",
				lotCF * CFrame.new(side * (lotW * 0.5), 0.2, 0) * CFrame.Angles(0, math.pi / 2, 0),
				lotD,
				picketColor,
				bambooRail
			)
			buildPicketFenceRun(
				lotFolder,
				if side < 0 then "FenceFrontLeft" else "FenceFrontRight",
				lotCF * CFrame.new(side * 23.0, 0.2, -lotD * 0.5),
				30.0,
				picketColor,
				bambooRail
			)
			-- Front gate stone pillars + warm glowing gate lanterns
			makePart({
				name = if side < 0 then "GatePillarLeft" else "GatePillarRight",
				size = Vector3.new(2.2, 5.8, 2.2),
				cframe = lotCF * CFrame.new(side * 8.6, 3.1, -lotD * 0.5),
				color = Color3.fromRGB(238, 226, 202),
				material = Enum.Material.Concrete,
				parent = lotFolder,
			})
			makePart({
				name = if side < 0 then "GateLanternLeft" else "GateLanternRight",
				size = Vector3.new(1.45, 1.45, 1.45),
				cframe = lotCF * CFrame.new(side * 8.6, 6.6, -lotD * 0.5),
				color = Color3.fromRGB(255, 224, 168),
				material = Enum.Material.SmoothPlastic,
				shape = Enum.PartType.Ball,
				canCollide = false,
				parent = lotFolder,
			})
		end

		-- Compact Circular Avatar-Portrait Gate Medallion (Y = FloorTopY + 13.0 = 15.0) with AvatarImage & crisp green RateLabel
		buildGateOverheadSign(lotFolder, lotCF, lotD, lot.label)

		-- Twin Wooden Front Boards flanking the open gate (Left: Dummy Upgrade, Right: Pen Slots)
		buildWoodenUpgradeBoard(
			lotFolder,
			"DummyUpgradeBoard",
			"DummyUpgradePrompt",
			"DummyUpgradePad",
			"DummyUpgrade",
			lot.id,
			lotCF * CFrame.new(-17.5, 0.25, -(lotD * 0.5 + 1.0)),
			lotCF * CFrame.new(-17.5, 0.42, -(lotD * 0.5 + 5.2)),
			"DUMMY UPGRADE > CLAY PALAYOK",
			"Php 250",
			"UPGRADE DUMMY",
			"Clay Palayok Dummy",
			Color3.fromRGB(245, 158, 11)
		)
		buildWoodenUpgradeBoard(
			lotFolder,
			"PenSlotsBoard",
			"PenSlotsPrompt",
			"PenSlotsPad",
			"PenSlots",
			lot.id,
			lotCF * CFrame.new(15.5, 0.25, -(lotD * 0.5 + 1.0)),
			lotCF * CFrame.new(15.5, 0.42, -(lotD * 0.5 + 5.2)),
			"4 > 6 SLOTS",
			"Php 500",
			"ADD PEN SLOTS",
			"4 > 6 Slots",
			C.LeafGreen
		)

		-- Personal Training Dummy Bench + Upgradeable Dummy + Glowing White Circle Pad beside front yard
		buildLotTrainingStation(lotFolder, lotCF, lot.id)

		-- Sleek Sculpted Marble & Gold Avatar Portrait Pedestal kept intact beside front-left fence
		local avatarStand = Instance.new("Model")
		avatarStand.Name = "AvatarBustStand"
		avatarStand:SetAttribute("LotId", lot.id)
		avatarStand:SetAttribute("OwnerUserId", 0)
		avatarStand.Parent = lotFolder

		local standCF = lotCF * CFrame.new(-27.0, 0, -(lotD * 0.5 + 1.2))
		local marbleWhite = Color3.fromRGB(248, 245, 238)
		local marbleCream = Color3.fromRGB(238, 233, 222)
		local brushedGold = Color3.fromRGB(234, 186, 62)

		-- Stepped marble plinth & gold base trim
		makePart({
			name = "StandPlinthLower",
			size = Vector3.new(3.8, 0.45, 2.8),
			cframe = standCF * CFrame.new(0, 0.225, 0),
			color = marbleCream,
			material = Enum.Material.Marble,
			parent = avatarStand,
		})
		makePart({
			name = "StandPlinthGoldTrim",
			size = Vector3.new(3.35, 0.18, 2.35),
			cframe = standCF * CFrame.new(0, 0.54, 0),
			color = brushedGold,
			material = Enum.Material.Metal,
			parent = avatarStand,
		})
		makePart({
			name = "StandPlinthUpper",
			size = Vector3.new(2.9, 0.42, 2.0),
			cframe = standCF * CFrame.new(0, 0.84, 0),
			color = marbleWhite,
			material = Enum.Material.Marble,
			parent = avatarStand,
		})
		-- Fluted marble column with lower & upper gold ring collars
		makePart({
			name = "StandCollarLower",
			size = Vector3.new(0.24, 1.9, 1.9),
			cframe = standCF * CFrame.new(0, 1.17, 0) * CFrame.Angles(0, 0, math.pi / 2),
			color = brushedGold,
			material = Enum.Material.Metal,
			shape = Enum.PartType.Cylinder,
			parent = avatarStand,
		})
		makePart({
			name = "StandColumn",
			size = Vector3.new(3.8, 1.48, 1.48),
			cframe = standCF * CFrame.new(0, 3.15, 0) * CFrame.Angles(0, 0, math.pi / 2),
			color = marbleWhite,
			material = Enum.Material.Marble,
			shape = Enum.PartType.Cylinder,
			parent = avatarStand,
		})
		makePart({
			name = "StandCollarUpper",
			size = Vector3.new(0.24, 1.9, 1.9),
			cframe = standCF * CFrame.new(0, 5.14, 0) * CFrame.Angles(0, 0, math.pi / 2),
			color = brushedGold,
			material = Enum.Material.Metal,
			shape = Enum.PartType.Cylinder,
			parent = avatarStand,
		})
		-- Sculpted marble capital & gold saddle cradling the circular medallion
		makePart({
			name = "StandCapital",
			size = Vector3.new(3.2, 0.34, 1.8),
			cframe = standCF * CFrame.new(0, 5.42, 0),
			color = marbleWhite,
			material = Enum.Material.Marble,
			parent = avatarStand,
		})
		makePart({
			name = "StandCapitalGoldLip",
			size = Vector3.new(3.4, 0.14, 1.95),
			cframe = standCF * CFrame.new(0, 5.64, 0),
			color = brushedGold,
			material = Enum.Material.Metal,
			parent = avatarStand,
		})
		-- Circular sculpted gold medallion bezel + delicate crown orb finial
		makePart({
			name = "PortraitMedallionRim",
			size = Vector3.new(0.42, 4.95, 4.95),
			cframe = standCF * CFrame.new(0, 8.1, 0.02) * CFrame.Angles(0, math.pi / 2, 0),
			color = brushedGold,
			material = Enum.Material.Metal,
			shape = Enum.PartType.Cylinder,
			parent = avatarStand,
		})
		makePart({
			name = "PortraitMedallionCore",
			size = Vector3.new(0.46, 4.45, 4.45),
			cframe = standCF * CFrame.new(0, 8.1, 0.02) * CFrame.Angles(0, math.pi / 2, 0),
			color = marbleWhite,
			material = Enum.Material.Marble,
			shape = Enum.PartType.Cylinder,
			canCollide = false,
			parent = avatarStand,
		})
		makePart({
			name = "PortraitFinial",
			size = Vector3.new(0.68, 0.68, 0.68),
			cframe = standCF * CFrame.new(0, 10.85, 0.02),
			color = C.SunYellow,
			material = Enum.Material.Neon,
			shape = Enum.PartType.Ball,
			canCollide = false,
			parent = avatarStand,
		})

		-- Transparent slim display face hosting the crisp circular SurfaceGui headshot + compact lot badge
		local portraitScreen = makePart({
			name = "PortraitScreen",
			size = Vector3.new(4.5, 4.5, 0.14),
			cframe = standCF * CFrame.new(0, 8.1, -0.22),
			color = marbleWhite,
			material = Enum.Material.SmoothPlastic,
			transparency = 1,
			canCollide = false,
			parent = avatarStand,
		})
		avatarStand.PrimaryPart = portraitScreen

		local avatarGui = Instance.new("SurfaceGui")
		avatarGui.Name = "AvatarSurfaceGui"
		avatarGui.Face = Enum.NormalId.Front
		avatarGui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		avatarGui.PixelsPerStud = 48
		avatarGui.LightInfluence = 0
		avatarGui.Parent = portraitScreen

		local medallionBackdrop = Instance.new("Frame")
		medallionBackdrop.Name = "MedallionBackdrop"
		medallionBackdrop.Size = UDim2.fromScale(0.94, 0.94)
		medallionBackdrop.Position = UDim2.fromScale(0.03, 0.03)
		medallionBackdrop.BackgroundColor3 = Color3.fromRGB(24, 32, 52)
		medallionBackdrop.BorderSizePixel = 0
		medallionBackdrop.ZIndex = 1
		medallionBackdrop.Parent = avatarGui

		local backdropCorner = Instance.new("UICorner")
		backdropCorner.CornerRadius = UDim.new(0.5, 0)
		backdropCorner.Parent = medallionBackdrop

		local backdropStroke = Instance.new("UIStroke")
		backdropStroke.Color = Color3.fromRGB(246, 202, 74)
		backdropStroke.Thickness = 6
		backdropStroke.Parent = medallionBackdrop

		local avatarImage = Instance.new("ImageLabel")
		avatarImage.Name = "AvatarImage"
		avatarImage.BackgroundColor3 = Color3.fromRGB(246, 243, 236)
		avatarImage.BackgroundTransparency = 0
		avatarImage.Size = UDim2.fromScale(0.88, 0.88)
		avatarImage.Position = UDim2.fromScale(0.06, 0.06)
		avatarImage.Image = ""
		avatarImage.ScaleType = Enum.ScaleType.Crop
		avatarImage.Visible = false
		avatarImage.ZIndex = 2
		avatarImage.Parent = avatarGui

		local avatarCorner = Instance.new("UICorner")
		avatarCorner.CornerRadius = UDim.new(0.5, 0)
		avatarCorner.Parent = avatarImage

		local avatarStroke = Instance.new("UIStroke")
		avatarStroke.Color = Color3.fromRGB(255, 214, 78)
		avatarStroke.Thickness = 5
		avatarStroke.Parent = avatarImage

		local lotBadge = Instance.new("TextLabel")
		lotBadge.Name = "LotBadgeLabel"
		lotBadge.BackgroundColor3 = Color3.fromRGB(22, 32, 56)
		lotBadge.BackgroundTransparency = 0.08
		lotBadge.BorderSizePixel = 0
		lotBadge.Size = UDim2.fromScale(0.74, 0.28)
		lotBadge.Position = UDim2.fromScale(0.13, 0.36)
		lotBadge.Font = Enum.Font.FredokaOne
		lotBadge.TextScaled = true
		lotBadge.TextColor3 = C.SunYellow
		lotBadge.Text = lot.label
		lotBadge.Visible = true
		lotBadge.ZIndex = 3
		lotBadge.Parent = avatarGui
		addTextStroke(lotBadge, 2)

		local badgeCorner = Instance.new("UICorner")
		badgeCorner.CornerRadius = UDim.new(0.5, 0)
		badgeCorner.Parent = lotBadge

		local badgeStroke = Instance.new("UIStroke")
		badgeStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		badgeStroke.Color = Color3.fromRGB(246, 202, 74)
		badgeStroke.Thickness = 3
		badgeStroke.Parent = lotBadge

		-- HouseModel container pre-populated with a visible Stage 1 Bahay Kubo at startup (deep in 76x84 lot)
		local houseModel = Instance.new("Model")
		houseModel.Name = "HouseModel"
		houseModel.Parent = lotFolder
		buildStartupBahayKubo(houseModel, lotCF * CFrame.new(0, 0.25, 22))

		-- Glowing Front-Left UpgradePad with progress bar (clear of spawn at Z = -37)
		-- Pitched +90 deg around X so Enum.NormalId.Front faces straight UP (+Y),
		-- text "up" points into the lot (+Z toward house), and text reads upright left-to-right
		-- when standing at the front gate / boulevard looking into the lot (avoiding Top-face 90 deg twist).
		local stage2Def = GameConfig.getBahayStage(2)
		local upgradePad = makePart({
			name = "UpgradePad",
			size = Vector3.new(8.2, 5.6, 0.45),
			cframe = lotCF * CFrame.new(-11.5, 0.42, -31.5) * CFrame.Angles(math.pi / 2, 0, 0),
			color = Color3.fromRGB(245, 158, 11),
			material = Enum.Material.Neon,
			canCollide = false,
			parent = lotFolder,
		})
		upgradePad:SetAttribute("PadType", "LotUpgrade")
		upgradePad:SetAttribute("LotId", lot.id)

		local upGui = Instance.new("SurfaceGui")
		upGui.Name = "UpgradePadGui"
		upGui.Face = Enum.NormalId.Front
		upGui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		upGui.PixelsPerStud = 36
		upGui.LightInfluence = 0
		upGui.Parent = upgradePad

		local upFrame = Instance.new("Frame")
		upFrame.Size = UDim2.fromScale(1, 1)
		upFrame.BackgroundColor3 = Color3.fromRGB(46, 30, 12)
		upFrame.BackgroundTransparency = 0.2
		upFrame.BorderSizePixel = 0
		upFrame.Parent = upGui

		local upTitle = Instance.new("TextLabel")
		upTitle.Name = "TitleLabel"
		upTitle.BackgroundTransparency = 1
		upTitle.Size = UDim2.new(1, -12, 0.40, 0)
		upTitle.Position = UDim2.fromOffset(6, 2)
		upTitle.Font = Enum.Font.FredokaOne
		upTitle.TextScaled = true
		upTitle.TextColor3 = C.White
		upTitle.Text = if stage2Def then string.format("UPGRADE BAHAY — Php %d", stage2Def.cost) else "UPGRADE BAHAY — Php 400"
		upTitle.Parent = upFrame
		addTextStroke(upTitle, 2)

		local upPerk = Instance.new("TextLabel")
		upPerk.Name = "PerkLabel"
		upPerk.BackgroundTransparency = 1
		upPerk.Size = UDim2.new(1, -12, 0.24, 0)
		upPerk.Position = UDim2.new(0, 6, 0.44, 0)
		upPerk.Font = Enum.Font.SourceSansBold
		upPerk.TextScaled = true
		upPerk.TextColor3 = C.SunYellow
		upPerk.Text = if stage2Def then stage2Def.perkLabel else "6 Pen Slots · +15% AFK Php & Train"
		upPerk.Parent = upFrame
		addTextStroke(upPerk, 1.5)

		local barBg = Instance.new("Frame")
		barBg.Name = "BarBg"
		barBg.Size = UDim2.new(0.88, 0, 0.22, 0)
		barBg.Position = UDim2.new(0.06, 0, 0.72, 0)
		barBg.BackgroundColor3 = Color3.fromRGB(24, 24, 28)
		barBg.BorderSizePixel = 0
		barBg.Parent = upFrame

		local barFill = Instance.new("Frame")
		barFill.Name = "BarFill"
		barFill.Size = UDim2.fromScale(0, 1)
		barFill.BackgroundColor3 = C.LeafGreen
		barFill.BorderSizePixel = 0
		barFill.Parent = barBg

		-- Decorative woven Filipino Welcome Mat right outside the front gate (zero ProximityPrompt, zero text clutter; Php/s auto-collects!)
		local matCF = lotCF * CFrame.new(0, 0.28, -(lotD * 0.5 + 5.2))
		local welcomeMat = makePart({
			name = "WelcomeMat",
			size = Vector3.new(7.4, 0.14, 4.4),
			cframe = matCF,
			color = Color3.fromRGB(196, 154, 96),
			material = Enum.Material.Fabric,
			canCollide = false,
			parent = lotFolder,
		})
		welcomeMat:SetAttribute("LotId", lot.id)

		makePart({
			name = "WelcomeMatBorder",
			size = Vector3.new(6.6, 0.16, 3.6),
			cframe = matCF * CFrame.new(0, 0.01, 0),
			color = C.FiestaRed,
			material = Enum.Material.Fabric,
			canCollide = false,
			parent = lotFolder,
		})

		makePart({
			name = "WelcomeMatCenter",
			size = Vector3.new(5.8, 0.18, 2.8),
			cframe = matCF * CFrame.new(0, 0.02, 0),
			color = Color3.fromRGB(224, 186, 126),
			material = Enum.Material.Fabric,
			canCollide = false,
			parent = lotFolder,
		})

		-- Dedicated Personal Training Station (PlotTrainer) at lot.trainerPos beside the front-right gate
		local plotTrainer = Instance.new("Model")
		plotTrainer.Name = "PlotTrainer"
		plotTrainer:SetAttribute("LotId", lot.id)
		plotTrainer:SetAttribute("PlotTrainerIndex", lot.id)
		plotTrainer.Parent = lotFolder

		local trainerPadCF = CFrame.new(lot.trainerPos.X, 2.3, lot.trainerPos.Z) * lotCF.Rotation
		local trainerPad = makePart({
			name = "TrainerPad",
			size = Vector3.new(8.4, 0.55, 8.4),
			cframe = trainerPadCF,
			color = C.SkyBlue,
			material = Enum.Material.Neon,
			parent = plotTrainer,
		})
		trainerPad:SetAttribute("PadType", "PlotTrainer")
		trainerPad:SetAttribute("LotId", lot.id)
		plotTrainer.PrimaryPart = trainerPad

		makePart({
			name = "TrainerPadInner",
			size = Vector3.new(6.8, 0.18, 6.8),
			cframe = trainerPadCF * CFrame.new(0, 0.32, 0),
			color = C.Cream,
			material = Enum.Material.Plastic,
			topStuds = true,
			canCollide = false,
			parent = plotTrainer,
		})

		-- Painted Tsinelas Target Dummy behind the TrainerPad
		local dummyCF = lotCF * CFrame.new(22, 0.25, -28)
		for _, dx in ipairs({ -2.4, 2.4 }) do
			makePart({
				name = "DummyPost",
				size = Vector3.new(0.65, 7.2, 0.65),
				cframe = dummyCF * CFrame.new(dx, 3.6, 0),
				color = C.WarmWood,
				material = Enum.Material.Wood,
				parent = plotTrainer,
			})
		end
		makePart({
			name = "TargetDummyBoard",
			size = Vector3.new(4.8, 4.6, 0.55),
			cframe = dummyCF * CFrame.new(0, 3.6, 0),
			color = C.Cream,
			material = Enum.Material.WoodPlanks,
			parent = plotTrainer,
		})
		local ringRot = CFrame.Angles(0, math.pi / 2, 0)
		makePart({
			name = "DummyBullseyeOuter",
			size = Vector3.new(0.22, 3.8, 3.8),
			cframe = dummyCF * CFrame.new(0, 3.6, -0.34) * ringRot,
			color = C.FiestaRed,
			material = Enum.Material.SmoothPlastic,
			shape = Enum.PartType.Cylinder,
			canCollide = false,
			parent = plotTrainer,
		})
		makePart({
			name = "DummyBullseyeMid",
			size = Vector3.new(0.26, 2.4, 2.4),
			cframe = dummyCF * CFrame.new(0, 3.6, -0.38) * ringRot,
			color = C.White,
			material = Enum.Material.SmoothPlastic,
			shape = Enum.PartType.Cylinder,
			canCollide = false,
			parent = plotTrainer,
		})
		makePart({
			name = "DummyBullseyeCore",
			size = Vector3.new(0.3, 1.2, 1.2),
			cframe = dummyCF * CFrame.new(0, 3.6, -0.42) * ringRot,
			color = C.SunYellow,
			material = Enum.Material.Neon,
			shape = Enum.PartType.Cylinder,
			canCollide = false,
			parent = plotTrainer,
		})

		-- Hanging Grip Bag beside the Tsinelas Target Dummy
		local bagCF = lotCF * CFrame.new(29.5, 0.25, -31)
		makePart({
			name = "GripBagPost",
			size = Vector3.new(0.7, 8.2, 0.7),
			cframe = bagCF * CFrame.new(1.8, 4.1, 0),
			color = C.WarmWood,
			material = Enum.Material.Wood,
			parent = plotTrainer,
		})
		makePart({
			name = "GripBagArm",
			size = Vector3.new(2.6, 0.55, 0.55),
			cframe = bagCF * CFrame.new(0.8, 7.9, 0),
			color = C.WarmWood,
			material = Enum.Material.Wood,
			parent = plotTrainer,
		})
		makePart({
			name = "GripBagRope",
			size = Vector3.new(0.22, 1.6, 0.22),
			cframe = bagCF * CFrame.new(0, 6.9, 0),
			color = C.Cream,
			material = Enum.Material.SmoothPlastic,
			canCollide = false,
			parent = plotTrainer,
		})
		makePart({
			name = "GripBag",
			size = Vector3.new(3.6, 1.8, 1.8),
			cframe = bagCF * CFrame.new(0, 4.4, 0) * CFrame.Angles(0, 0, math.pi / 2),
			color = C.FiestaRed,
			material = Enum.Material.SmoothPlastic,
			shape = Enum.PartType.Cylinder,
			parent = plotTrainer,
		})

		-- Compact SurfaceGui "TRAIN POWER!" sign above the Target Dummy
		local trainerSign = makePart({
			name = "TrainerSignBoard",
			size = Vector3.new(6.8, 1.8, 0.35),
			cframe = dummyCF * CFrame.new(0, 7.2, 0),
			color = C.SkyBlue,
			material = Enum.Material.SmoothPlastic,
			canCollide = false,
			parent = plotTrainer,
		})
		createFasciaSurfaceGui(trainerSign, Enum.NormalId.Front, "TRAIN POWER!", "STEP ON PAD", C.SkyBlue)
	end
end

-- ============================================================================
-- 5F. ACROSS THE CREEK BRIDGE -> 10-BIOME OPEN FIESTA RANGE (500-STUD LANE)
-- ============================================================================
local function buildRangeTargetPill(parentPart: BasePart, rarityLabel: string, rarityColor: Color3)
	local bb = Instance.new("BillboardGui")
	bb.Name = "RarityPill"
	bb.Size = UDim2.fromOffset(128, 30)
	bb.StudsOffset = Vector3.new(0, 4.4, 0)
	bb.AlwaysOnTop = false
	bb.MaxDistance = 42
	bb.Parent = parentPart

	local pill = Instance.new("Frame")
	pill.Name = "PillFrame"
	pill.Size = UDim2.fromScale(1, 1)
	pill.BackgroundColor3 = rarityColor
	pill.BorderSizePixel = 0
	pill.Parent = bb

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0.5, 0)
	corner.Parent = pill

	local stroke = Instance.new("UIStroke")
	stroke.Color = C.DarkOutline
	stroke.Thickness = 2.5
	stroke.Parent = pill

	local lbl = Instance.new("TextLabel")
	lbl.Name = "RarityLabel"
	lbl.BackgroundTransparency = 1
	lbl.Size = UDim2.new(1, -10, 1, -4)
	lbl.Position = UDim2.fromOffset(5, 2)
	lbl.Font = Enum.Font.FredokaOne
	lbl.Text = string.upper(rarityLabel)
	lbl.TextColor3 = C.White
	lbl.TextScaled = true
	lbl.Parent = pill
	addTextStroke(lbl, 2)
end

type RangeBiomeSpec = {
	id: string,
	name: string,
	index: number,
	minDist: number,
	maxDist: number,
	color: Color3,
	accentColor: Color3,
	trophyIds: { string },
}

local function getRangeBiomeSpecs(): { RangeBiomeSpec }
	local specs: { RangeBiomeSpec } = {}
	local gcAny = GameConfig :: any
	if type(gcAny.BiomeOrder) == "table" and type(gcAny.Biomes) == "table" then
		for idx, biomeId in ipairs(gcAny.BiomeOrder) do
			local b = gcAny.Biomes[biomeId]
			if type(b) == "table" then
				table.insert(specs, {
					id = b.id or tostring(biomeId),
					name = b.name or tostring(biomeId),
					index = b.index or idx,
					minDist = b.minDist or ((idx - 1) * 50),
					maxDist = b.maxDist or (idx * 50),
					color = b.color or C.LeafGreen,
					accentColor = b.accentColor or b.color or C.SunYellow,
					trophyIds = b.trophyIds or {},
				})
			end
		end
	end
	if #specs > 0 then
		return specs
	end

	-- Fallback 10 Filipino Biomes (50 studs each = 500 studs total)
	local fallbackDefs = {
		{ id = "BarangayYard", name = "Barangay Yard", color = Color3.fromRGB(102, 198, 86), accent = C.LeafGreen },
		{ id = "Palengke", name = "Palengke", color = Color3.fromRGB(238, 178, 72), accent = C.SunYellow },
		{ id = "FiestaPlaza", name = "Fiesta Plaza", color = Color3.fromRGB(238, 102, 86), accent = C.FiestaRed },
		{ id = "RiceTerraces", name = "Rice Terraces", color = Color3.fromRGB(76, 178, 92), accent = Color3.fromRGB(132, 232, 114) },
		{ id = "MayonRidge", name = "Mayon Ridge", color = Color3.fromRGB(186, 98, 62), accent = Color3.fromRGB(255, 134, 48) },
		{ id = "ChocolateHills", name = "Chocolate Hills", color = Color3.fromRGB(168, 126, 78), accent = Color3.fromRGB(224, 174, 98) },
		{ id = "EnchantedForest", name = "Enchanted Forest", color = Color3.fromRGB(58, 148, 124), accent = Color3.fromRGB(98, 242, 194) },
		{ id = "PearlSea", name = "Pearl Sea", color = Color3.fromRGB(48, 154, 224), accent = C.SkyBlue },
		{ id = "MythicDiwata", name = "Mythic Diwata", color = Color3.fromRGB(166, 76, 214), accent = Color3.fromRGB(244, 63, 94) },
		{ id = "BathalaSky", name = "Bathala Sky", color = Color3.fromRGB(64, 218, 224), accent = Color3.fromRGB(45, 245, 216) },
	}
	local allTrophies = GameConfig.TrophyOrder
	for idx, def in ipairs(fallbackDefs) do
		local ids: { string } = {}
		for k = 1, 4 do
			local pickIdx = (((idx - 1) * 4 + (k - 1)) % math.max(1, #allTrophies)) + 1
			table.insert(ids, allTrophies[pickIdx])
		end
		table.insert(specs, {
			id = def.id,
			name = def.name,
			index = idx,
			minDist = (idx - 1) * 50,
			maxDist = idx * 50,
			color = def.color,
			accentColor = def.accent,
			trophyIds = ids,
		})
	end
	return specs
end

local RANGE_BIOME_MATERIALS: { Enum.Material } = {
	Enum.Material.Grass,       -- 1. Barangay Yard
	Enum.Material.Cobblestone, -- 2. Palengke
	Enum.Material.Concrete,    -- 3. Fiesta Plaza
	Enum.Material.Grass,       -- 4. Rice Terraces
	Enum.Material.Slate,       -- 5. Mayon Ridge
	Enum.Material.Pebble,      -- 6. Chocolate Hills
	Enum.Material.Grass,       -- 7. Enchanted Forest
	Enum.Material.Sand,        -- 8. Pearl Sea
	Enum.Material.Marble,      -- 9. Mythic Diwata
	Enum.Material.Ice,         -- 10. Bathala Sky
}

local function buildRangeBiomeTurfAndLanes(
	rangeFolder: Folder,
	biome: RangeBiomeSpec,
	width: number,
	baseY: number,
	zStart: number,
	zEnd: number
)
	local zLen = zStart - zEnd
	local zMid = (zStart + zEnd) * 0.5
	local biomeMat = RANGE_BIOME_MATERIALS[((biome.index - 1) % #RANGE_BIOME_MATERIALS) + 1]

	-- Primary biome turf strip with distinct per-biome material texture
	makePart({
		name = "RangeZoneStrip_" .. tostring(biome.index),
		size = Vector3.new(width - 2, 0.22, zLen - 1.2),
		cframe = CFrame.new(0, baseY + 0.09, zMid),
		color = biome.color,
		material = biomeMat,
		canCollide = false,
		parent = rangeFolder,
	})

	-- Alternating mowed/textured lane turf overlays so the 4 shooting lanes & biome transitions pop from the firing deck
	local lightTint = biome.color:Lerp(Color3.fromRGB(255, 252, 240), 0.16)
	local deepTint = biome.color:Lerp(Color3.fromRGB(26, 32, 38), 0.14)
	local laneCenters = { -88, -30, 30, 88 }
	for lIdx, lx in ipairs(laneCenters) do
		local isBright = ((lIdx + biome.index) % 2 == 0)
		makePart({
			name = string.format("RangeLaneTurf_%d_%d", biome.index, lIdx),
			size = Vector3.new(54, 0.06, zLen - 2.6),
			cframe = CFrame.new(lx, baseY + 0.21, zMid),
			color = if isBright then lightTint else deepTint,
			material = biomeMat,
			canCollide = false,
			parent = rangeFolder,
		})
	end

	-- Crisp outer range sideline stripes + biome-colored inner pinstripes
	for _, side in ipairs({ -1, 1 }) do
		makePart({
			name = string.format("RangeSideline_%d_%s", biome.index, if side < 0 then "W" else "E"),
			size = Vector3.new(1.1, 0.08, zLen - 1.2),
			cframe = CFrame.new(side * (width * 0.5 - 5.5), baseY + 0.24, zMid),
			color = C.White,
			material = Enum.Material.SmoothPlastic,
			canCollide = false,
			parent = rangeFolder,
		})
		makePart({
			name = string.format("RangeAccentPin_%d_%s", biome.index, if side < 0 then "W" else "E"),
			size = Vector3.new(0.45, 0.08, zLen - 1.2),
			cframe = CFrame.new(side * (width * 0.5 - 7.0), baseY + 0.24, zMid),
			color = biome.accentColor,
			material = Enum.Material.SmoothPlastic,
			canCollide = false,
			parent = rangeFolder,
		})
	end

	-- Crisp dashed white lane dividers between the 4 lanes (X = -59, 0, +59)
	local dividerXs = { -59, 0, 59 }
	local dashCount = 3
	local dashLen = 10.5
	for dIdx, dx in ipairs(dividerXs) do
		for k = 1, dashCount do
			local frac = (k - 0.5) / dashCount
			local dz = zStart - zLen * frac
			makePart({
				name = string.format("RangeLaneDash_%d_%d_%d", biome.index, dIdx, k),
				size = Vector3.new(0.75, 0.08, dashLen),
				cframe = CFrame.new(dx, baseY + 0.24, dz),
				color = C.White,
				material = Enum.Material.SmoothPlastic,
				canCollide = false,
				parent = rangeFolder,
			})
		end
	end

	-- High-contrast stone/slate biome transition threshold paired with glowing accent line at zEnd
	makePart({
		name = "RangeZoneThreshold_" .. tostring(biome.index),
		size = Vector3.new(width, 0.14, 2.2),
		cframe = CFrame.new(0, baseY + 0.17, zEnd),
		color = Color3.fromRGB(48, 52, 62),
		material = Enum.Material.Slate,
		canCollide = false,
		parent = rangeFolder,
	})
	makePart({
		name = "RangeZoneLine_" .. tostring(biome.index),
		size = Vector3.new(width, 0.18, 0.95),
		cframe = CFrame.new(0, baseY + 0.23, zEnd),
		color = biome.accentColor,
		material = Enum.Material.Neon,
		canCollide = false,
		parent = rangeFolder,
	})
end

local function buildOpenFiestaRange(root: Folder)
	local rangeFolder = Instance.new("Folder")
	rangeFolder.Name = "OpenFiestaRange"
	rangeFolder.Parent = root

	local cfg = GameConfig.OpenRange
	local firingZ = cfg.FiringLineZ -- -170
	local endZ = -670 -- 10 biomes x 50 studs = 500 studs total
	local width = cfg.Width -- 260 (X = -130..+130)
	local baseY = cfg.BaseY -- 2
	local deckTopY = baseY + 3.2 -- Elevated Shoot-an-Animal firing deck (Y = 5.2)
	local rangeLen = math.abs(endZ - firingZ) -- 500

	-- Prominent Sloped Orange/Gold Entry Ramp (RangeEntryRamp) leading from LookoutPlazaDeck up onto FiringDeck
	local rampH = deckTopY - baseY
	local rampLen = 12
	local rampCenterZ = firingZ + 12 -- spans Z = -152 (south low) to Z = -164 (north high)
	local entryRamp = Instance.new("WedgePart")
	entryRamp.Name = "RangeEntryRamp"
	entryRamp.Size = Vector3.new(36, rampH, rampLen)
	entryRamp.CFrame = CFrame.new(0, baseY + rampH * 0.5, rampCenterZ) * CFrame.Angles(0, math.pi, 0)
	entryRamp.Color = Color3.fromRGB(255, 162, 24)
	entryRamp.Material = Enum.Material.SmoothPlastic
	entryRamp.Anchored = true
	entryRamp.CanCollide = true
	entryRamp:SetAttribute("IsRangeRamp", true)
	entryRamp:SetAttribute("IsRangeDeck", true)
	entryRamp:SetAttribute("FiringLineZ", firingZ)
	entryRamp.Parent = rangeFolder

	-- Glowing gold side trim rails along RangeEntryRamp
	for _, side in ipairs({ -1, 1 }) do
		makePart({
			name = "RangeEntryRampRail_" .. (if side < 0 then "W" else "E"),
			size = Vector3.new(0.85, 0.7, rampLen + 0.6),
			cframe = CFrame.new(side * 18.2, baseY + rampH * 0.5 + 0.35, rampCenterZ) * CFrame.Angles(math.atan2(rampH, rampLen), 0, 0),
			color = C.SunYellow,
			material = Enum.Material.Neon,
			canCollide = false,
			parent = rangeFolder,
		})
	end

	-- Elevated Wide Firing Deck along Z = -164..-174 (IsRangeDeck = true)
	local firingDeck = makePart({
		name = "FiringDeck",
		size = Vector3.new(width, rampH, 11),
		cframe = CFrame.new(0, baseY + rampH * 0.5, firingZ + 0.5),
		color = Color3.fromRGB(232, 224, 206),
		material = Enum.Material.Concrete,
		parent = rangeFolder,
	})
	firingDeck:SetAttribute("IsRangeDeck", true)
	firingDeck:SetAttribute("FiringLineZ", firingZ)

	makePart({
		name = "FiringLineStrip",
		size = Vector3.new(width, 0.16, 1.3),
		cframe = CFrame.new(0, deckTopY + 0.08, firingZ - 4.4),
		color = C.SunYellow,
		material = Enum.Material.Neon,
		canCollide = false,
		parent = rangeFolder,
	})

	-- Grand Welcome Arch ("OPEN FIESTA RANGE — 10 FILIPINO BIOMES") — wide pillars (|X| = 28) & high overhead (Y >= 24) for 100% clear firing-deck sightlines
	for _, side in ipairs({ -1, 1 }) do
		makePart({
			name = if side < 0 then "RangeArchPillarW" else "RangeArchPillarE",
			size = Vector3.new(2.2, 22, 2.2),
			cframe = CFrame.new(side * 28, deckTopY + 11, firingZ + 1),
			color = C.CourtBlue,
			material = Enum.Material.Concrete,
			parent = rangeFolder,
		})
		makePart({
			name = if side < 0 then "RangeArchLanternW" else "RangeArchLanternE",
			size = Vector3.new(2.5, 2.5, 2.5),
			cframe = CFrame.new(side * 28, deckTopY + 23, firingZ + 1),
			color = Color3.fromRGB(255, 224, 168),
			material = Enum.Material.SmoothPlastic,
			shape = Enum.PartType.Ball,
			canCollide = false,
			parent = rangeFolder,
		})
	end
	local archSign = makePart({
		name = "RangeWelcomeArch",
		size = Vector3.new(60, 3.8, 1.2),
		cframe = CFrame.new(0, deckTopY + 20.6, firingZ + 1),
		color = C.FiestaRed,
		material = Enum.Material.SmoothPlastic,
		canCollide = false,
		parent = rangeFolder,
	})
	createFasciaSurfaceGui(
		archSign,
		Enum.NormalId.Back,
		"FIESTA RANGE — 10 BIOMES",
		"AIM • SHOOT TARGETS • ROLL LUCK DICE!",
		C.FiestaRed
	)
	createFasciaSurfaceGui(
		archSign,
		Enum.NormalId.Front,
		"FIESTA RANGE — 10 BIOMES",
		"WALK SOUTH TO BARANGAY PLAZA",
		C.FiestaRed
	)
	-- High overhead fiesta banderitas well above scoped camera sightline (Y = 28.0, lowest flag tip Y >= 25.0)
	buildBanderitasString(rangeFolder, Vector3.new(-28, deckTopY + 22.8, firingZ + 1), Vector3.new(28, deckTopY + 22.8, firingZ + 1), 16, 1.0)

	-- Side guardrails & north backstop wall framing the full 260x500 range
	for _, side in ipairs({ -1, 1 }) do
		makePart({
			name = if side < 0 then "RangeRailWest" else "RangeRailEast",
			size = Vector3.new(1.4, 3.6, rangeLen + 12),
			cframe = CFrame.new(side * (width * 0.5 + 1.2), baseY + 1.8, (firingZ + endZ) * 0.5),
			color = C.WarmWood,
			material = Enum.Material.WoodPlanks,
			parent = rangeFolder,
		})
	end
	makePart({
		name = "RangeBackstop",
		size = Vector3.new(width + 6, 18, 2.4),
		cframe = CFrame.new(0, baseY + 9, endZ - 3),
		color = C.CourtBlue,
		material = Enum.Material.Concrete,
		parent = rangeFolder,
	})

	-- 10 Filipino Biome Strips (50 studs each = 500 studs) + 40 vibrant 3D Filipino targets
	local biomes = getRangeBiomeSpecs()
	local targetIdx = 0
	local laneXs = { -88, -30, 30, 88 }

	for _, biome in ipairs(biomes) do
		local zStart = firingZ - biome.minDist
		local zEnd = firingZ - biome.maxDist
		local zLen = biome.maxDist - biome.minDist

		-- Distinct per-biome textured turf, alternating lane contrast, crisp lane striping & glowing threshold
		buildRangeBiomeTurfAndLanes(rangeFolder, biome, width, baseY, zStart, zEnd)

		-- Bilateral overhead biome distance signs (50m .. 500m)
		local distText = tostring(biome.maxDist) .. "m"
		local subText = string.upper(biome.name)
		for _, side in ipairs({ -1, 1 }) do
			local mx = side * (width * 0.5 + 3.5)
			makePart({
				name = string.format("DistPost_%d_%s", biome.index, if side < 0 then "W" else "E"),
				size = Vector3.new(0.85, 16, 0.85),
				cframe = CFrame.new(mx, baseY + 8, zEnd),
				color = C.WarmWood,
				material = Enum.Material.Wood,
				parent = rangeFolder,
			})
			local markerSign = makePart({
				name = string.format("DistMarker_%dm_%s", biome.maxDist, if side < 0 then "W" else "E"),
				size = Vector3.new(14, 4.4, 0.5),
				cframe = CFrame.new(mx, baseY + 15.2, zEnd),
				color = biome.accentColor,
				material = Enum.Material.SmoothPlastic,
				canCollide = false,
				parent = rangeFolder,
			})
			createFasciaSurfaceGui(markerSign, Enum.NormalId.Back, distText, subText, biome.accentColor)
		end

		-- Spawn 4 vibrant 3D Filipino targets per biome (40 targets total) using GameConfig.buildTrophyModel
		local biomeTrophies = biome.trophyIds
		for i, bx in ipairs(laneXs) do
			targetIdx += 1
			local frac = 0.24 + ((i - 1) % 2) * 0.44 + (if i > 2 then 0.12 else 0)
			local targetDist = math.floor(biome.minDist + zLen * math.clamp(frac, 0.2, 0.84) + 0.5)
			local bz = firingZ - targetDist
			local by = baseY + 3.2
			local bobPhase = targetIdx * 0.72
			local moveSpeed = 0.9 + (biome.index * 0.14) + ((i % 3) * 0.12)
			local moveAmp = 10.0 + biome.index * 1.4
			local spinSpeed = 0.65 + (i % 2) * 0.35

			local trophyId = if #biomeTrophies > 0
				then biomeTrophies[((i - 1) % #biomeTrophies) + 1]
				else GameConfig.TrophyOrder[((targetIdx - 1) % #GameConfig.TrophyOrder) + 1]
			local trophyDef = GameConfig.getTrophy(trophyId)
			local rarityId = if trophyDef then trophyDef.rarity else "Common"
			local rarityDef = GameConfig.getRarity(rarityId)
			local rarityLabel = if rarityDef then rarityDef.label else string.upper(rarityId)
			local rarityColor = if rarityDef then rarityDef.color else biome.accentColor

			local targetModel = GameConfig.buildTrophyModel(trophyId, "Normal", 1.85)
			targetModel.Name = "RangeTarget_" .. tostring(targetIdx)

			-- Enable CanQuery on visual parts so mouse/aim raycasts reliably detect the 3D target
			for _, desc in ipairs(targetModel:GetDescendants()) do
				if desc:IsA("BasePart") then
					desc.Anchored = true
					desc.CanCollide = false
					desc.CanQuery = true
				end
			end

			-- Add a generous invisible Hitbox around the target for effortless clicking/aiming
			local hitbox = Instance.new("Part")
			hitbox.Name = "Hitbox"
			hitbox.Size = Vector3.new(6.2, 6.2, 6.2)
			hitbox.CFrame = CFrame.new(0, 1.4, 0)
			hitbox.Transparency = 1
			hitbox.Anchored = true
			hitbox.CanCollide = false
			hitbox.CanTouch = false
			hitbox.CanQuery = true
			hitbox.Parent = targetModel

			local anchorPart = targetModel.PrimaryPart or hitbox
			buildRangeTargetPill(anchorPart, rarityLabel, rarityColor)

			if biome.index >= 7 then
				local sp = Instance.new("Sparkles")
				sp.SparkleColor = rarityColor
				sp.Parent = anchorPart
			end

			-- Set canonical attributes on both Model and Hitbox/PrimaryPart
			local targetsToTag: { Instance } = { targetModel, hitbox }
			if targetModel.PrimaryPart and targetModel.PrimaryPart ~= hitbox then
				table.insert(targetsToTag, targetModel.PrimaryPart)
			end
			for _, inst in ipairs(targetsToTag) do
				inst:SetAttribute("RangeTarget", true)
				inst:SetAttribute("BiomeId", biome.id)
				inst:SetAttribute("TrophyId", trophyId)
				inst:SetAttribute("Rarity", rarityId)
				inst:SetAttribute("DistStuds", targetDist)
				inst:SetAttribute("TargetDist", targetDist)
				inst:SetAttribute("ZoneIndex", biome.index)
			end

			targetModel:PivotTo(CFrame.new(bx, by, bz))
			targetModel.Parent = rangeFolder

			table.insert(animatedRangeTargets, {
				model = targetModel,
				baseX = bx,
				baseY = by,
				baseZ = bz,
				bobPhase = bobPhase,
				moveSpeed = moveSpeed,
				moveAmp = moveAmp,
				spinSpeed = spinSpeed,
			})
		end
	end
end

-- ============================================================================
-- 5G. FILIPINO CULTURAL CAMEOS (FLANKING COVERED COURT & FIESTA BOULEVARD)
-- ============================================================================
local function buildSorbetesCart(parent: Instance, originCF: CFrame)
	local model = Instance.new("Model")
	model.Name = "SorbetesCart"
	model.Parent = parent

	-- Colorful wooden sorbetes push-cart body with painted fiesta panels & contrasting wood frame trim
	local body = makePart({
		name = "CartBody",
		size = Vector3.new(3.4, 2.5, 4.8),
		cframe = originCF * CFrame.new(0, 2.35, 0),
		color = C.SkyBlue,
		material = Enum.Material.WoodPlanks,
		parent = model,
	})
	model.PrimaryPart = body
	makePart({
		name = "CartBaseSkirt",
		size = Vector3.new(3.64, 0.32, 5.04),
		cframe = originCF * CFrame.new(0, 1.24, 0),
		color = Color3.fromRGB(112, 72, 40),
		material = Enum.Material.Wood,
		canCollide = false,
		parent = model,
	})
	for _, cx in ipairs({ -1.68, 1.68 }) do
		for _, cz in ipairs({ -2.38, 2.38 }) do
			makePart({
				name = "CartCornerTrim",
				size = Vector3.new(0.24, 2.55, 0.24),
				cframe = originCF * CFrame.new(cx, 2.35, cz),
				color = C.Cream,
				material = Enum.Material.SmoothPlastic,
				canCollide = false,
				parent = model,
			})
		end
	end
	makePart({
		name = "CartAxleBar",
		size = Vector3.new(4.1, 0.28, 0.28),
		cframe = originCF * CFrame.new(0, 1.15, -0.35),
		color = Color3.fromRGB(112, 72, 40),
		material = Enum.Material.Wood,
		canCollide = false,
		parent = model,
	})
	makePart({
		name = "CartStripeRed",
		size = Vector3.new(3.52, 0.55, 4.9),
		cframe = originCF * CFrame.new(0, 2.95, 0),
		color = C.FiestaRed,
		material = Enum.Material.SmoothPlastic,
		canCollide = false,
		parent = model,
	})
	makePart({
		name = "CartStripeYellow",
		size = Vector3.new(3.54, 0.45, 4.92),
		cframe = originCF * CFrame.new(0, 2.25, 0),
		color = C.SunYellow,
		material = Enum.Material.SmoothPlastic,
		canCollide = false,
		parent = model,
	})
	-- Stainless steel top counter + 3 round sorbetes flavor canister lids (cheese, ube, chocolate)
	makePart({
		name = "CartMetalTop",
		size = Vector3.new(3.6, 0.25, 5.0),
		cframe = originCF * CFrame.new(0, 3.7, 0),
		color = Color3.fromRGB(218, 224, 230),
		material = Enum.Material.Metal,
		parent = model,
	})
	local canisterColors = { Color3.fromRGB(255, 206, 72), Color3.fromRGB(168, 92, 232), Color3.fromRGB(122, 72, 46) }
	for i, zOff in ipairs({ -1.3, 0, 1.3 }) do
		makePart({
			name = "FlavorLid_" .. tostring(i),
			size = Vector3.new(0.24, 0.95, 0.95),
			cframe = originCF * CFrame.new(0, 3.92, zOff) * CFrame.Angles(0, 0, math.pi / 2),
			color = Color3.fromRGB(228, 234, 240),
			material = Enum.Material.Metal,
			shape = Enum.PartType.Cylinder,
			canCollide = false,
			parent = model,
		})
		makePart({
			name = "FlavorKnob_" .. tostring(i),
			size = Vector3.new(0.32, 0.32, 0.32),
			cframe = originCF * CFrame.new(0, 4.18, zOff),
			color = canisterColors[i],
			material = Enum.Material.SmoothPlastic,
			shape = Enum.PartType.Ball,
			canCollide = false,
			parent = model,
		})
	end
	-- Twin wooden spoked wheels + rear push handles + front kickstand
	for _, side in ipairs({ -1, 1 }) do
		makePart({
			name = if side < 0 then "WoodenWheelL" else "WoodenWheelR",
			size = Vector3.new(0.38, 2.3, 2.3),
			cframe = originCF * CFrame.new(side * 1.95, 1.15, -0.35),
			color = C.WarmWood,
			material = Enum.Material.Wood,
			shape = Enum.PartType.Cylinder,
			parent = model,
		})
		makePart({
			name = if side < 0 then "WheelHubL" else "WheelHubR",
			size = Vector3.new(0.46, 0.72, 0.72),
			cframe = originCF * CFrame.new(side * 1.95, 1.15, -0.35),
			color = C.SunYellow,
			material = Enum.Material.Metal,
			shape = Enum.PartType.Cylinder,
			canCollide = false,
			parent = model,
		})
		makePart({
			name = if side < 0 then "PushHandleL" else "PushHandleR",
			size = Vector3.new(0.24, 0.24, 2.0),
			cframe = originCF * CFrame.new(side * 1.35, 3.3, 3.2),
			color = C.WarmWood,
			material = Enum.Material.Wood,
			parent = model,
		})
	end
	makePart({
		name = "FrontLeg",
		size = Vector3.new(0.32, 1.25, 0.32),
		cframe = originCF * CFrame.new(0, 0.625, 1.85),
		color = C.WarmWood,
		material = Enum.Material.Wood,
		parent = model,
	})
	-- Silver vendor hand-bells hanging on the side rail
	for i, bx in ipairs({ -1.78, 1.78 }) do
		makePart({
			name = "SilverBell_" .. tostring(i),
			size = Vector3.new(0.5, 0.44, 0.44),
			cframe = originCF * CFrame.new(bx, 3.35, -1.6) * CFrame.Angles(0, 0, math.pi / 2),
			color = Color3.fromRGB(232, 238, 245),
			material = Enum.Material.Metal,
			shape = Enum.PartType.Cylinder,
			canCollide = false,
			parent = model,
		})
	end
	-- Colorful striped beach umbrella pole & 8-panel radial canopy
	makePart({
		name = "UmbrellaPole",
		size = Vector3.new(6.8, 0.28, 0.28),
		cframe = originCF * CFrame.new(0, 7.0, 0) * CFrame.Angles(0, 0, math.pi / 2),
		color = Color3.fromRGB(220, 224, 228),
		material = Enum.Material.Metal,
		shape = Enum.PartType.Cylinder,
		canCollide = false,
		parent = model,
	})
	local umbrellaColors = { C.FiestaRed, C.SunYellow, C.SkyBlue, C.LeafGreen }
	for s = 0, 7 do
		local ang = math.rad(s * 45)
		local pColor = umbrellaColors[(s % #umbrellaColors) + 1]
		makePart({
			name = "UmbrellaPanel_" .. tostring(s + 1),
			size = Vector3.new(1.85, 0.22, 3.4),
			cframe = originCF
				* CFrame.new(0, 10.1, 0)
				* CFrame.Angles(0, ang, 0)
				* CFrame.new(0, -0.35, -1.45)
				* CFrame.Angles(math.rad(-20), 0, 0),
			color = pColor,
			material = Enum.Material.Fabric,
			canCollide = false,
			parent = model,
		})
	end
	makePart({
		name = "UmbrellaFinial",
		size = Vector3.new(0.55, 0.55, 0.55),
		cframe = originCF * CFrame.new(0, 10.5, 0),
		color = C.SunYellow,
		material = Enum.Material.SmoothPlastic,
		shape = Enum.PartType.Ball,
		canCollide = false,
		parent = model,
	})
end

local function buildTahoVendorCameo(parent: Instance, originCF: CFrame)
	local model = Instance.new("Model")
	model.Name = "TahoVendor"
	model.Parent = parent

	local skinTone = Color3.fromRGB(228, 178, 134)
	-- Blocky cheerful Taho vendor figure
	local torso = makePart({
		name = "VendorTorso",
		size = Vector3.new(2.0, 2.2, 1.1),
		cframe = originCF * CFrame.new(0, 3.1, 0),
		color = C.White,
		material = Enum.Material.SmoothPlastic,
		parent = model,
	})
	model.PrimaryPart = torso
	-- Red-blue fiesta bandana / towel over shoulder
	makePart({
		name = "VendorTowel",
		size = Vector3.new(0.55, 1.35, 1.24),
		cframe = originCF * CFrame.new(-0.55, 3.65, 0),
		color = C.FiestaRed,
		material = Enum.Material.Fabric,
		canCollide = false,
		parent = model,
	})
	makePart({
		name = "VendorHead",
		size = Vector3.new(1.35, 1.35, 1.35),
		cframe = originCF * CFrame.new(0, 4.9, 0),
		color = skinTone,
		material = Enum.Material.SmoothPlastic,
		parent = model,
	})
	-- Classic woven salakot hat
	makePart({
		name = "VendorSalakotBrim",
		size = Vector3.new(0.28, 2.65, 2.65),
		cframe = originCF * CFrame.new(0, 5.65, 0) * CFrame.Angles(0, 0, math.pi / 2),
		color = Color3.fromRGB(218, 176, 98),
		material = Enum.Material.Wood,
		shape = Enum.PartType.Cylinder,
		canCollide = false,
		parent = model,
	})
	makePart({
		name = "VendorSalakotCrown",
		size = Vector3.new(0.6, 1.25, 1.25),
		cframe = originCF * CFrame.new(0, 6.0, 0) * CFrame.Angles(0, 0, math.pi / 2),
		color = Color3.fromRGB(196, 152, 76),
		material = Enum.Material.Wood,
		shape = Enum.PartType.Cylinder,
		canCollide = false,
		parent = model,
	})
	for _, side in ipairs({ -1, 1 }) do
		makePart({
			name = if side < 0 then "VendorLegL" else "VendorLegR",
			size = Vector3.new(0.85, 2.0, 0.95),
			cframe = originCF * CFrame.new(side * 0.52, 1.0, 0),
			color = C.CourtBlue,
			material = Enum.Material.SmoothPlastic,
			parent = model,
		})
		makePart({
			name = if side < 0 then "VendorArmL" else "VendorArmR",
			size = Vector3.new(0.75, 1.9, 0.75),
			cframe = originCF * CFrame.new(side * 1.4, 3.65, -0.25) * CFrame.Angles(math.rad(-25), 0, math.rad(side * 18)),
			color = skinTone,
			material = Enum.Material.SmoothPlastic,
			parent = model,
		})
	end

	-- Bamboo shoulder pole (pingga)
	makePart({
		name = "BambooShoulderPole",
		size = Vector3.new(7.4, 0.28, 0.28),
		cframe = originCF * CFrame.new(0, 4.35, -0.05),
		color = C.Bamboo,
		material = Enum.Material.Wood,
		shape = Enum.PartType.Cylinder,
		canCollide = false,
		parent = model,
	})
	-- Twin shiny aluminum taho buckets suspended by ropes from both ends of the bamboo pole
	for _, side in ipairs({ -1, 1 }) do
		local bx = side * 3.15
		makePart({
			name = if side < 0 then "BucketRopeL" else "BucketRopeR",
			size = Vector3.new(1.55, 0.1, 0.1),
			cframe = originCF * CFrame.new(bx, 3.55, -0.05) * CFrame.Angles(0, 0, math.pi / 2),
			color = C.Cream,
			material = Enum.Material.SmoothPlastic,
			shape = Enum.PartType.Cylinder,
			canCollide = false,
			parent = model,
		})
		makePart({
			name = if side < 0 then "AluminumBucketL" else "AluminumBucketR",
			size = Vector3.new(2.2, 1.75, 1.75),
			cframe = originCF * CFrame.new(bx, 1.85, -0.05) * CFrame.Angles(0, 0, math.pi / 2),
			color = Color3.fromRGB(220, 226, 234),
			material = Enum.Material.Metal,
			shape = Enum.PartType.Cylinder,
			parent = model,
		})
		makePart({
			name = if side < 0 then "BucketRimL" else "BucketRimR",
			size = Vector3.new(0.22, 1.9, 1.9),
			cframe = originCF * CFrame.new(bx, 2.95, -0.05) * CFrame.Angles(0, 0, math.pi / 2),
			color = Color3.fromRGB(238, 242, 248),
			material = Enum.Material.Metal,
			shape = Enum.PartType.Cylinder,
			canCollide = false,
			parent = model,
		})
		-- Warm silken tofu / arnibal caramel interior glimpse
		makePart({
			name = if side < 0 then "TahoFillL" else "TahoFillR",
			size = Vector3.new(0.14, 1.5, 1.5),
			cframe = originCF * CFrame.new(bx, 2.98, -0.05) * CFrame.Angles(0, 0, math.pi / 2),
			color = if side < 0 then C.Cream else Color3.fromRGB(132, 74, 34),
			material = Enum.Material.SmoothPlastic,
			shape = Enum.PartType.Cylinder,
			canCollide = false,
			parent = model,
		})
	end
end

local function buildHaloHaloKwekKwekStand(parent: Instance, originCF: CFrame)
	local model = Instance.new("Model")
	model.Name = "HaloHaloKwekKwekStand"
	model.Parent = parent

	-- Wooden street-food base & counter
	local counter = makePart({
		name = "FoodStandBase",
		size = Vector3.new(10.5, 3.2, 4.6),
		cframe = originCF * CFrame.new(0, 1.6, 0),
		color = C.WarmWood,
		material = Enum.Material.WoodPlanks,
		parent = model,
	})
	model.PrimaryPart = counter
	makePart({
		name = "FoodCounterTop",
		size = Vector3.new(11.2, 0.35, 5.2),
		cframe = originCF * CFrame.new(0, 3.35, 0),
		color = C.Cream,
		material = Enum.Material.SmoothPlastic,
		parent = model,
	})
	-- Festive front apron stripes
	makePart({
		name = "FoodApronStripe",
		size = Vector3.new(10.65, 0.7, 0.16),
		cframe = originCF * CFrame.new(0, 2.25, -2.35),
		color = Color3.fromRGB(168, 85, 247), -- Ube purple accent
		material = Enum.Material.SmoothPlastic,
		canCollide = false,
		parent = model,
	})
	-- 4 Bamboo canopy posts + striped fiesta awning
	for _, px in ipairs({ -4.8, 4.8 }) do
		for _, pz in ipairs({ -2.0, 2.0 }) do
			makePart({
				name = "StandPost",
				size = Vector3.new(6.8, 0.42, 0.42),
				cframe = originCF * CFrame.new(px, 6.7, pz) * CFrame.Angles(0, 0, math.pi / 2),
				color = C.Bamboo,
				material = Enum.Material.Wood,
				shape = Enum.PartType.Cylinder,
				parent = model,
			})
		end
	end
	local awningColors = { Color3.fromRGB(168, 85, 247), C.SunYellow, C.FiestaRed, C.LeafGreen, C.SkyBlue }
	for i = 1, 5 do
		local xOff = -4.8 + (i - 0.5) * (9.6 / 5)
		makePart({
			name = "AwningStripe_" .. tostring(i),
			size = Vector3.new(2.2, 0.35, 6.6),
			cframe = originCF * CFrame.new(xOff, 10.15, -0.25) * CFrame.Angles(math.rad(-10), 0, 0),
			color = awningColors[i],
			material = Enum.Material.Fabric,
			canCollide = false,
			parent = model,
		})
	end

	-- Left half: Halo-Halo colorful syrup jars (ube, mango, pandan, strawberry, leche flan)
	local jarColors = {
		Color3.fromRGB(154, 72, 232), -- Ube
		Color3.fromRGB(255, 198, 42), -- Mango / Corn
		Color3.fromRGB(48, 204, 112), -- Pandan gulaman
		Color3.fromRGB(242, 74, 96), -- Red sago
		Color3.fromRGB(255, 236, 178), -- Evaporated milk
	}
	for i, jColor in ipairs(jarColors) do
		local jx = -4.2 + (i - 1) * 1.15
		makePart({
			name = "SyrupJarGlass_" .. tostring(i),
			size = Vector3.new(1.15, 0.78, 0.78),
			cframe = originCF * CFrame.new(jx, 4.1, -0.7) * CFrame.Angles(0, 0, math.pi / 2),
			color = jColor,
			material = Enum.Material.Glass,
			transparency = 0.2,
			shape = Enum.PartType.Cylinder,
			canCollide = false,
			parent = model,
		})
		makePart({
			name = "SyrupJarLid_" .. tostring(i),
			size = Vector3.new(0.18, 0.84, 0.84),
			cframe = originCF * CFrame.new(jx, 4.74, -0.7) * CFrame.Angles(0, 0, math.pi / 2),
			color = C.White,
			material = Enum.Material.SmoothPlastic,
			shape = Enum.PartType.Cylinder,
			canCollide = false,
			parent = model,
		})
	end
	-- Tall Halo-Halo shaved-ice glass centerpiece
	makePart({
		name = "HaloHaloCup",
		size = Vector3.new(1.45, 0.9, 0.9),
		cframe = originCF * CFrame.new(-2.0, 4.25, 0.95) * CFrame.Angles(0, 0, math.pi / 2),
		color = Color3.fromRGB(230, 246, 255),
		material = Enum.Material.Glass,
		transparency = 0.25,
		shape = Enum.PartType.Cylinder,
		canCollide = false,
		parent = model,
	})
	makePart({
		name = "HaloHaloUbeScoop",
		size = Vector3.new(0.85, 0.85, 0.85),
		cframe = originCF * CFrame.new(-2.0, 5.15, 0.95),
		color = Color3.fromRGB(168, 85, 247),
		material = Enum.Material.SmoothPlastic,
		shape = Enum.PartType.Ball,
		canCollide = false,
		parent = model,
	})

	-- Right half: Kwek-Kwek orange battered quail-egg skewers inside glass sneeze guard
	makePart({
		name = "KwekGlassBox",
		size = Vector3.new(4.2, 1.9, 2.5),
		cframe = originCF * CFrame.new(2.7, 4.48, -0.35),
		color = Color3.fromRGB(220, 244, 255),
		material = Enum.Material.Glass,
		transparency = 0.55,
		canCollide = false,
		parent = model,
	})
	makePart({
		name = "KwekTray",
		size = Vector3.new(3.7, 0.18, 2.0),
		cframe = originCF * CFrame.new(2.7, 3.64, -0.35),
		color = Color3.fromRGB(216, 222, 228),
		material = Enum.Material.Metal,
		canCollide = false,
		parent = model,
	})
	for s = 1, 5 do
		local sx = 1.25 + (s - 1) * 0.72
		makePart({
			name = "SkewerStick_" .. tostring(s),
			size = Vector3.new(0.08, 1.65, 0.08),
			cframe = originCF * CFrame.new(sx, 4.5, -0.35) * CFrame.Angles(math.rad(-14), 0, 0),
			color = C.Bamboo,
			material = Enum.Material.Wood,
			canCollide = false,
			parent = model,
		})
		for b = 1, 3 do
			makePart({
				name = string.format("KwekBall_%d_%d", s, b),
				size = Vector3.new(0.46, 0.46, 0.46),
				cframe = originCF * CFrame.new(sx, 3.95 + b * 0.42, -0.35 - b * 0.08),
				color = Color3.fromRGB(255, 118, 24),
				material = Enum.Material.SmoothPlastic,
				shape = Enum.PartType.Ball,
				canCollide = false,
				parent = model,
			})
		end
	end
end

local function buildBahayKuboTambayan(parent: Instance, originCF: CFrame)
	local model = Instance.new("Model")
	model.Name = "BahayKuboCarinderiaTambayan"
	model.Parent = parent

	local bambooDark = Color3.fromRGB(132, 92, 46)
	local nipaBrown = Color3.fromRGB(154, 112, 58)
	local wovenWall = Color3.fromRGB(218, 186, 128)

	-- Elevated bamboo stilts & floor deck
	for _, px in ipairs({ -5.4, 0, 5.4 }) do
		for _, pz in ipairs({ -4.2, 4.2 }) do
			makePart({
				name = "KuboStilt",
				size = Vector3.new(2.2, 0.65, 0.65),
				cframe = originCF * CFrame.new(px, 1.1, pz) * CFrame.Angles(0, 0, math.pi / 2),
				color = bambooDark,
				material = Enum.Material.Wood,
				shape = Enum.PartType.Cylinder,
				parent = model,
			})
		end
	end
	local floor = makePart({
		name = "KuboDeck",
		size = Vector3.new(12.2, 0.55, 9.6),
		cframe = originCF * CFrame.new(0, 2.35, 0),
		color = C.WarmWood,
		material = Enum.Material.WoodPlanks,
		parent = model,
	})
	model.PrimaryPart = floor

	-- Woven sawali back & side walls + open carinderia serving window in front
	makePart({
		name = "KuboBackWall",
		size = Vector3.new(11.6, 5.6, 0.45),
		cframe = originCF * CFrame.new(0, 5.4, 4.4),
		color = wovenWall,
		material = Enum.Material.WoodPlanks,
		parent = model,
	})
	for _, side in ipairs({ -1, 1 }) do
		makePart({
			name = if side < 0 then "KuboSideWallL" else "KuboSideWallR",
			size = Vector3.new(0.45, 5.6, 8.8),
			cframe = originCF * CFrame.new(side * 5.7, 5.4, 0),
			color = wovenWall,
			material = Enum.Material.WoodPlanks,
			parent = model,
		})
	end
	-- Front carinderia serving counter with 4 stainless kaldero pots
	makePart({
		name = "CarinderiaCounter",
		size = Vector3.new(11.4, 2.1, 1.6),
		cframe = originCF * CFrame.new(0, 3.65, -3.7),
		color = C.WarmWood,
		material = Enum.Material.Wood,
		parent = model,
	})
	local potColors = { C.FiestaRed, C.SunYellow, C.SkyBlue, C.LeafGreen }
	for i = 1, 4 do
		local px = -3.6 + (i - 1) * 2.4
		makePart({
			name = "KalderoPot_" .. tostring(i),
			size = Vector3.new(1.0, 1.35, 1.35),
			cframe = originCF * CFrame.new(px, 5.15, -3.7) * CFrame.Angles(0, 0, math.pi / 2),
			color = Color3.fromRGB(218, 224, 232),
			material = Enum.Material.Metal,
			shape = Enum.PartType.Cylinder,
			canCollide = false,
			parent = model,
		})
		makePart({
			name = "KalderoLid_" .. tostring(i),
			size = Vector3.new(0.22, 1.44, 1.44),
			cframe = originCF * CFrame.new(px, 5.72, -3.7) * CFrame.Angles(0, 0, math.pi / 2),
			color = potColors[i],
			material = Enum.Material.SmoothPlastic,
			shape = Enum.PartType.Cylinder,
			canCollide = false,
			parent = model,
		})
	end
	-- Pitched multi-tier nipa palm roof
	for tier = 0, 3 do
		local w = 14.8 - tier * 2.6
		local d = 12.2 - tier * 2.1
		makePart({
			name = "NipaRoofTier_" .. tostring(tier + 1),
			size = Vector3.new(w, 1.15, d),
			cframe = originCF * CFrame.new(0, 8.7 + tier * 1.05, 0),
			color = if tier % 2 == 0 then nipaBrown else Color3.fromRGB(168, 124, 68),
			material = Enum.Material.WoodPlanks,
			canCollide = false,
			parent = model,
		})
	end
	makePart({
		name = "NipaRidge",
		size = Vector3.new(5.6, 0.55, 0.7),
		cframe = originCF * CFrame.new(0, 12.85, 0),
		color = bambooDark,
		material = Enum.Material.Wood,
		canCollide = false,
		parent = model,
	})

	-- Traditional wooden slatted Papag tambayan bench beside the Bahay Kubo
	local papagCF = originCF * CFrame.new(9.2, 0, -1.2)
	for _, lx in ipairs({ -2.4, 2.4 }) do
		for _, lz in ipairs({ -1.3, 1.3 }) do
			makePart({
				name = "PapagLeg",
				size = Vector3.new(1.5, 0.36, 0.36),
				cframe = papagCF * CFrame.new(lx, 0.75, lz) * CFrame.Angles(0, 0, math.pi / 2),
				color = bambooDark,
				material = Enum.Material.Wood,
				shape = Enum.PartType.Cylinder,
				parent = model,
			})
		end
	end
	for slat = -2, 2 do
		makePart({
			name = "PapagSlat_" .. tostring(slat + 3),
			size = Vector3.new(5.8, 0.24, 0.48),
			cframe = papagCF * CFrame.new(0, 1.62, slat * 0.62),
			color = C.Bamboo,
			material = Enum.Material.Wood,
			parent = model,
		})
	end
end

local function buildHigantesPair(parent: Instance, originCF: CFrame)
	local model = Instance.new("Model")
	model.Name = "GiantHigantesFigures"
	model.Parent = parent

	local specs = {
		{ xOff = -4.4, robe = C.FiestaRed, sash = C.SunYellow, hat = C.CourtBlue },
		{ xOff = 4.4, robe = C.CourtBlue, sash = C.FiestaRed, hat = C.SunYellow },
	}
	for idx, spec in ipairs(specs) do
		local figCF = originCF * CFrame.new(spec.xOff, 0, 0) * CFrame.Angles(0, math.rad(if idx == 1 then 12 else -12), 0)
		-- Towering fiesta paper-mache robe & bamboo frame base
		local robe = makePart({
			name = "HiganteRobe_" .. tostring(idx),
			size = Vector3.new(4.6, 8.8, 3.8),
			cframe = figCF * CFrame.new(0, 4.4, 0),
			color = spec.robe,
			material = Enum.Material.Fabric,
			parent = model,
		})
		if idx == 1 then
			model.PrimaryPart = robe
		end
		makePart({
			name = "HiganteSash_" .. tostring(idx),
			size = Vector3.new(4.78, 1.4, 3.98),
			cframe = figCF * CFrame.new(0, 5.2, 0),
			color = spec.sash,
			material = Enum.Material.SmoothPlastic,
			canCollide = false,
			parent = model,
		})
		-- Oversized expressive Higante head
		makePart({
			name = "HiganteHead_" .. tostring(idx),
			size = Vector3.new(4.2, 4.2, 4.0),
			cframe = figCF * CFrame.new(0, 11.0, 0),
			color = Color3.fromRGB(246, 202, 162),
			material = Enum.Material.SmoothPlastic,
			parent = model,
		})
		-- Painted rosy cheeks & cheerful eyes
		for _, side in ipairs({ -1, 1 }) do
			makePart({
				name = "HiganteEye",
				size = Vector3.new(0.62, 0.62, 0.25),
				cframe = figCF * CFrame.new(side * 0.95, 11.4, -2.02),
				color = C.DarkOutline,
				material = Enum.Material.SmoothPlastic,
				shape = Enum.PartType.Ball,
				canCollide = false,
				parent = model,
			})
			makePart({
				name = "HiganteCheek",
				size = Vector3.new(0.72, 0.45, 0.2),
				cframe = figCF * CFrame.new(side * 1.25, 10.65, -2.02),
				color = Color3.fromRGB(248, 128, 138),
				material = Enum.Material.SmoothPlastic,
				shape = Enum.PartType.Ball,
				canCollide = false,
				parent = model,
			})
		end
		makePart({
			name = "HiganteSmile",
			size = Vector3.new(1.6, 0.35, 0.24),
			cframe = figCF * CFrame.new(0, 9.95, -2.02),
			color = C.FiestaRed,
			material = Enum.Material.SmoothPlastic,
			canCollide = false,
			parent = model,
		})
		-- Wide festive sombrero/fiesta crown hat
		makePart({
			name = "HiganteHatBrim_" .. tostring(idx),
			size = Vector3.new(0.45, 6.8, 6.8),
			cframe = figCF * CFrame.new(0, 13.3, 0) * CFrame.Angles(0, 0, math.pi / 2),
			color = spec.hat,
			material = Enum.Material.SmoothPlastic,
			shape = Enum.PartType.Cylinder,
			canCollide = false,
			parent = model,
		})
		makePart({
			name = "HiganteHatCrown_" .. tostring(idx),
			size = Vector3.new(1.5, 3.6, 3.6),
			cframe = figCF * CFrame.new(0, 14.2, 0) * CFrame.Angles(0, 0, math.pi / 2),
			color = spec.sash,
			material = Enum.Material.SmoothPlastic,
			shape = Enum.PartType.Cylinder,
			canCollide = false,
			parent = model,
		})
		-- Welcoming raised arms
		for _, side in ipairs({ -1, 1 }) do
			makePart({
				name = "HiganteArm",
				size = Vector3.new(1.25, 4.4, 1.25),
				cframe = figCF * CFrame.new(side * 3.1, 8.2, -0.5) * CFrame.Angles(math.rad(-28), 0, math.rad(side * 32)),
				color = spec.robe,
				material = Enum.Material.Fabric,
				canCollide = false,
				parent = model,
			})
		end
	end
end

local function buildParolLanternArchway(parent: Instance, archName: string, originCF: CFrame, spanWidth: number)
	local model = Instance.new("Model")
	model.Name = archName
	model.Parent = parent

	local halfSpan = spanWidth * 0.5
	local postH = 12.5
	for _, side in ipairs({ -1, 1 }) do
		local post = makePart({
			name = if side < 0 then "ParolPostL" else "ParolPostR",
			size = Vector3.new(postH, 0.9, 0.9),
			cframe = originCF * CFrame.new(side * halfSpan, postH * 0.5, 0) * CFrame.Angles(0, 0, math.pi / 2),
			color = C.Bamboo,
			material = Enum.Material.Wood,
			shape = Enum.PartType.Cylinder,
			parent = model,
		})
		if side < 0 then
			model.PrimaryPart = post
		end
		makePart({
			name = if side < 0 then "PostBaseL" else "PostBaseR",
			size = Vector3.new(1.8, 1.0, 1.8),
			cframe = originCF * CFrame.new(side * halfSpan, 0.5, 0),
			color = Color3.fromRGB(238, 232, 220),
			material = Enum.Material.Concrete,
			parent = model,
		})
		makePart({
			name = if side < 0 then "PostCollarL" else "PostCollarR",
			size = Vector3.new(0.45, 1.25, 1.25),
			cframe = originCF * CFrame.new(side * halfSpan, postH - 1.2, 0) * CFrame.Angles(0, 0, math.pi / 2),
			color = Color3.fromRGB(116, 74, 40),
			material = Enum.Material.Wood,
			shape = Enum.PartType.Cylinder,
			canCollide = false,
			parent = model,
		})
		makePart({
			name = if side < 0 then "ParolKneeBraceL" else "ParolKneeBraceR",
			size = Vector3.new(0.42, 2.6, 0.42),
			cframe = originCF * CFrame.new(side * (halfSpan - 0.95), postH - 0.9, 0) * CFrame.Angles(0, 0, side * math.rad(42)),
			color = Color3.fromRGB(116, 74, 40),
			material = Enum.Material.Wood,
			canCollide = false,
			parent = model,
		})
	end
	-- Layered twin bamboo arch crossbeams
	makePart({
		name = "ArchBeamLower",
		size = Vector3.new(spanWidth + 1.2, 0.45, 0.55),
		cframe = originCF * CFrame.new(0, postH - 0.95, 0),
		color = Color3.fromRGB(116, 74, 40),
		material = Enum.Material.Wood,
		canCollide = false,
		parent = model,
	})
	makePart({
		name = "ArchBeam",
		size = Vector3.new(spanWidth + 2.2, 0.78, 0.78),
		cframe = originCF * CFrame.new(0, postH + 0.2, 0),
		color = C.Bamboo,
		material = Enum.Material.Wood,
		canCollide = false,
		parent = model,
	})
	-- 3 Warm Filipino Parol Star Lanterns with bamboo hoops & rich SmoothPlastic layers (zero white-out glare)
	local parolOffsets = {
		{ x = -halfSpan * 0.65, y = postH + 1.9, size = 2.1, color = C.FiestaRed },
		{ x = 0, y = postH + 2.8, size = 3.0, color = C.SunYellow },
		{ x = halfSpan * 0.65, y = postH + 1.9, size = 2.1, color = C.SkyBlue },
	}
	for i, p in ipairs(parolOffsets) do
		local pCF = originCF * CFrame.new(p.x, p.y, 0)
		makePart({
			name = "ParolBambooRim_" .. tostring(i),
			size = Vector3.new(0.22, p.size * 1.38, p.size * 1.38),
			cframe = pCF * CFrame.Angles(0, math.pi / 2, 0),
			color = C.WarmWood,
			material = Enum.Material.Wood,
			shape = Enum.PartType.Cylinder,
			canCollide = false,
			parent = model,
		})
		makePart({
			name = "ParolHalo_" .. tostring(i),
			size = Vector3.new(0.28, p.size * 1.22, p.size * 1.22),
			cframe = pCF * CFrame.Angles(0, math.pi / 2, 0),
			color = Color3.fromRGB(255, 224, 168),
			material = Enum.Material.SmoothPlastic,
			shape = Enum.PartType.Cylinder,
			canCollide = false,
			parent = model,
		})
		makePart({
			name = "ParolStarA_" .. tostring(i),
			size = Vector3.new(p.size, p.size, 0.42),
			cframe = pCF * CFrame.Angles(0, 0, math.rad(45)),
			color = p.color,
			material = Enum.Material.SmoothPlastic,
			canCollide = false,
			parent = model,
		})
		makePart({
			name = "ParolStarB_" .. tostring(i),
			size = Vector3.new(p.size * 0.84, p.size * 0.84, 0.48),
			cframe = pCF,
			color = Color3.fromRGB(255, 240, 205),
			material = Enum.Material.SmoothPlastic,
			canCollide = false,
			parent = model,
		})
		makePart({
			name = "ParolCenterBoss_" .. tostring(i),
			size = Vector3.new(0.56, p.size * 0.36, p.size * 0.36),
			cframe = pCF * CFrame.Angles(0, math.pi / 2, 0),
			color = C.SunYellow,
			material = Enum.Material.SmoothPlastic,
			shape = Enum.PartType.Cylinder,
			canCollide = false,
			parent = model,
		})
		-- Twin festive hanging tassels beneath each Parol
		for _, tx in ipairs({ -0.45, 0.45 }) do
			makePart({
				name = "ParolTassel",
				size = Vector3.new(0.18, 1.35, 0.18),
				cframe = pCF * CFrame.new(tx, -p.size * 0.85, 0),
				color = p.color,
				material = Enum.Material.SmoothPlastic,
				canCollide = false,
				parent = model,
			})
		end
	end
end

local function buildOrnateJeepneyTerminal(parent: Instance, originCF: CFrame)
	local model = Instance.new("Model")
	model.Name = "OrnateJeepneyTricycleTerminal"
	model.Parent = parent

	-- Concrete terminal apron pad
	local pad = makePart({
		name = "TerminalPad",
		size = Vector3.new(22, 0.32, 16),
		cframe = originCF * CFrame.new(0, 0.16, 0),
		color = Color3.fromRGB(182, 180, 174),
		material = Enum.Material.Concrete,
		parent = model,
	})
	model.PrimaryPart = pad

	-- Ornate Jeepney with multi-color fiesta stripes, chrome hood ornaments & mounted spare tire
	local jeepCF = originCF * CFrame.new(-4.5, 0.3, 0)
	makePart({
		name = "OrnateJeepBody",
		size = Vector3.new(5.8, 3.1, 12.6),
		cframe = jeepCF * CFrame.new(0, 2.35, 0),
		color = C.CourtBlue,
		material = Enum.Material.SmoothPlastic,
		parent = model,
	})
	-- Triple festive rainbow stripes along both sides
	local stripes = {
		{ y = 3.15, color = C.SunYellow },
		{ y = 2.55, color = C.FiestaRed },
		{ y = 1.95, color = C.LeafGreen },
	}
	for i, st in ipairs(stripes) do
		makePart({
			name = "OrnateJeepStripe_" .. tostring(i),
			size = Vector3.new(5.94, 0.42, 11.8),
			cframe = jeepCF * CFrame.new(0, st.y, 0.1),
			color = st.color,
			material = Enum.Material.SmoothPlastic,
			canCollide = false,
			parent = model,
		})
	end
	-- Chrome elongated hood, stainless grille, glowing headlights & miniature chrome horse hood ornaments
	makePart({
		name = "OrnateJeepHood",
		size = Vector3.new(5.0, 2.2, 4.0),
		cframe = jeepCF * CFrame.new(0, 2.05, -7.4),
		color = Color3.fromRGB(224, 230, 238),
		material = Enum.Material.Metal,
		parent = model,
	})
	makePart({
		name = "OrnateJeepGrille",
		size = Vector3.new(4.4, 1.55, 0.42),
		cframe = jeepCF * CFrame.new(0, 1.95, -9.45),
		color = Color3.fromRGB(238, 242, 248),
		material = Enum.Material.Metal,
		parent = model,
	})
	makePart({
		name = "OrnateFrontBumper",
		size = Vector3.new(5.6, 0.55, 0.65),
		cframe = jeepCF * CFrame.new(0, 1.1, -9.65),
		color = Color3.fromRGB(234, 240, 248),
		material = Enum.Material.Metal,
		parent = model,
	})
	for _, hx in ipairs({ -1.75, 1.75 }) do
		makePart({
			name = "OrnateHeadlight",
			size = Vector3.new(0.9, 0.9, 0.45),
			cframe = jeepCF * CFrame.new(hx, 2.25, -9.5),
			color = Color3.fromRGB(255, 228, 160),
			material = Enum.Material.SmoothPlastic,
			canCollide = false,
			parent = model,
		})
	end
	-- Iconic chrome hood ornaments (3 silver horses + whip antennas)
	for _, ox in ipairs({ -1.2, 0, 1.2 }) do
		makePart({
			name = "HoodOrnamentHorse",
			size = Vector3.new(0.32, 0.85, 0.72),
			cframe = jeepCF * CFrame.new(ox, 3.55, -8.3),
			color = Color3.fromRGB(240, 245, 252),
			material = Enum.Material.Metal,
			canCollide = false,
			parent = model,
		})
	end
	for _, ax in ipairs({ -2.25, 2.25 }) do
		makePart({
			name = "ChromeAntenna",
			size = Vector3.new(2.8, 0.1, 0.1),
			cframe = jeepCF * CFrame.new(ax, 4.45, -8.7) * CFrame.Angles(0, 0, math.pi / 2),
			color = Color3.fromRGB(236, 240, 246),
			material = Enum.Material.Metal,
			shape = Enum.PartType.Cylinder,
			canCollide = false,
			parent = model,
		})
	end
	-- Windshield, roof, pillars & chrome roof rack
	makePart({
		name = "OrnateWindshield",
		size = Vector3.new(5.1, 2.0, 0.35),
		cframe = jeepCF * CFrame.new(0, 4.75, -5.6) * CFrame.Angles(math.rad(-10), 0, 0),
		color = C.SkyBlue,
		material = Enum.Material.Glass,
		transparency = 0.3,
		parent = model,
	})
	makePart({
		name = "OrnateRoof",
		size = Vector3.new(6.0, 0.55, 12.9),
		cframe = jeepCF * CFrame.new(0, 5.9, 0.2),
		color = C.SunYellow,
		material = Enum.Material.Metal,
		parent = model,
	})
	makePart({
		name = "OrnateRoofFascia",
		size = Vector3.new(6.2, 0.28, 13.1),
		cframe = jeepCF * CFrame.new(0, 5.66, 0.2),
		color = C.FiestaRed,
		material = Enum.Material.SmoothPlastic,
		canCollide = false,
		parent = model,
	})
	for _, rx in ipairs({ -2.55, 2.55 }) do
		makePart({
			name = "OrnateRoofRail",
			size = Vector3.new(0.2, 0.38, 11.2),
			cframe = jeepCF * CFrame.new(rx, 6.35, 0.5),
			color = Color3.fromRGB(234, 240, 248),
			material = Enum.Material.Metal,
			canCollide = false,
			parent = model,
		})
	end
	for _, px in ipairs({ -2.7, 2.7 }) do
		for _, pz in ipairs({ -5.2, 0.2, 5.8 }) do
			makePart({
				name = "OrnateRoofPillar",
				size = Vector3.new(0.32, 2.3, 0.32),
				cframe = jeepCF * CFrame.new(px, 4.75, pz),
				color = C.Cream,
				material = Enum.Material.Metal,
				parent = model,
			})
		end
	end
	-- 4 main wheels + shiny hubcaps + side-mounted spare tire with shiny hubcap
	for _, wx in ipairs({ -2.95, 2.95 }) do
		for _, wz in ipairs({ -6.2, 4.2 }) do
			makePart({
				name = "OrnateJeepWheel",
				size = Vector3.new(0.95, 2.3, 2.3),
				cframe = jeepCF * CFrame.new(wx, 1.15, wz),
				color = C.DarkOutline,
				material = Enum.Material.SmoothPlastic,
				shape = Enum.PartType.Cylinder,
				parent = model,
			})
			makePart({
				name = "OrnateJeepHub",
				size = Vector3.new(1.04, 1.05, 1.05),
				cframe = jeepCF * CFrame.new(wx, 1.15, wz),
				color = C.SunYellow,
				material = Enum.Material.Metal,
				shape = Enum.PartType.Cylinder,
				canCollide = false,
				parent = model,
			})
		end
	end
	makePart({
		name = "JeepSpareTire",
		size = Vector3.new(0.75, 2.1, 2.1),
		cframe = jeepCF * CFrame.new(3.15, 2.4, -2.8),
		color = C.DarkOutline,
		material = Enum.Material.SmoothPlastic,
		shape = Enum.PartType.Cylinder,
		parent = model,
	})
	makePart({
		name = "JeepSpareHub",
		size = Vector3.new(0.82, 0.95, 0.95),
		cframe = jeepCF * CFrame.new(3.15, 2.4, -2.8),
		color = C.SunYellow,
		material = Enum.Material.Metal,
		shape = Enum.PartType.Cylinder,
		canCollide = false,
		parent = model,
	})

	-- Parked colorful barangay tricycle right beside the jeepney in the terminal bay
	buildTricycle(model, originCF * CFrame.new(5.8, 0.3, 0.8) * CFrame.Angles(0, math.rad(-14), 0), C.FiestaRed)
end

local function buildMiniBanaueTerraces(parent: Instance, originCF: CFrame)
	local model = Instance.new("Model")
	model.Name = "MiniBanaueTerracedGarden"
	model.Parent = parent

	-- Sculpted 5-tier stepped green rice terraces with stone retaining walls & shimmering water strips
	local tierSpecs = {
		{ w = 24, d = 20, h = 1.4, y = 0.7, zOff = 0 },
		{ w = 20, d = 16, h = 1.5, y = 2.15, zOff = 1.2 },
		{ w = 16, d = 12, h = 1.5, y = 3.65, zOff = 2.4 },
		{ w = 12, d = 8.5, h = 1.5, y = 5.15, zOff = 3.4 },
		{ w = 8, d = 5.5, h = 1.4, y = 6.6, zOff = 4.2 },
	}
	for i, t in ipairs(tierSpecs) do
		local stone = makePart({
			name = "TerraceWall_" .. tostring(i),
			size = Vector3.new(t.w, t.h, t.d),
			cframe = originCF * CFrame.new(0, t.y, t.zOff),
			color = Color3.fromRGB(142, 138, 126),
			material = Enum.Material.Cobblestone,
			parent = model,
		})
		if i == 1 then
			model.PrimaryPart = stone
		end
		-- Lush emerald rice paddy top
		makePart({
			name = "TerracePaddy_" .. tostring(i),
			size = Vector3.new(t.w - 0.8, 0.24, t.d - 0.8),
			cframe = originCF * CFrame.new(0, t.y + t.h * 0.5 + 0.12, t.zOff),
			color = if i % 2 == 1 then Color3.fromRGB(76, 184, 72) else Color3.fromRGB(102, 204, 82),
			material = Enum.Material.Plastic,
			topStuds = true,
			parent = model,
		})
		-- Shimmering narrow irrigation water strip along the front edge of each terrace
		makePart({
			name = "TerraceWater_" .. tostring(i),
			size = Vector3.new(t.w - 2.2, 0.1, 0.85),
			cframe = originCF * CFrame.new(0, t.y + t.h * 0.5 + 0.25, t.zOff - t.d * 0.5 + 1.05),
			color = Color3.fromRGB(64, 198, 240),
			material = Enum.Material.Glass,
			transparency = 0.25,
			canCollide = false,
			parent = model,
		})
	end
	-- Miniature Ifugao native hut crowning the top terrace
	makePart({
		name = "IfugaoHutBase",
		size = Vector3.new(3.0, 1.8, 3.0),
		cframe = originCF * CFrame.new(0, 8.2, 4.2),
		color = C.WarmWood,
		material = Enum.Material.Wood,
		parent = model,
	})
	makePart({
		name = "IfugaoHutRoofLow",
		size = Vector3.new(4.4, 1.2, 4.4),
		cframe = originCF * CFrame.new(0, 9.6, 4.2),
		color = Color3.fromRGB(152, 108, 56),
		material = Enum.Material.WoodPlanks,
		parent = model,
	})
	makePart({
		name = "IfugaoHutRoofTop",
		size = Vector3.new(2.4, 1.1, 2.4),
		cframe = originCF * CFrame.new(0, 10.65, 4.2),
		color = Color3.fromRGB(136, 94, 48),
		material = Enum.Material.WoodPlanks,
		parent = model,
	})
end

local function buildMiniMayonFountain(parent: Instance, originCF: CFrame)
	local model = Instance.new("Model")
	model.Name = "MiniMayonConeFountain"
	model.Parent = parent

	-- Circular stone reflecting basin + glowing turquoise fountain pool
	local basin = makePart({
		name = "FountainBasinRim",
		size = Vector3.new(1.3, 21.0, 21.0),
		cframe = originCF * CFrame.new(0, 0.65, 0) * CFrame.Angles(0, 0, math.pi / 2),
		color = Color3.fromRGB(224, 218, 206),
		material = Enum.Material.Concrete,
		shape = Enum.PartType.Cylinder,
		parent = model,
	})
	model.PrimaryPart = basin
	makePart({
		name = "FountainWaterPool",
		size = Vector3.new(1.05, 19.2, 19.2),
		cframe = originCF * CFrame.new(0, 0.85, 0) * CFrame.Angles(0, 0, math.pi / 2),
		color = Color3.fromRGB(48, 196, 238),
		material = Enum.Material.Glass,
		transparency = 0.2,
		shape = Enum.PartType.Cylinder,
		canCollide = false,
		parent = model,
	})
	-- Symmetric layered Mayon Volcano cone rising from the center of the fountain pool
	local coneLayers = {
		{ diam = 13.6, h = 1.6, y = 1.8, color = Color3.fromRGB(76, 152, 74) },
		{ diam = 11.0, h = 1.7, y = 3.4, color = Color3.fromRGB(84, 158, 78) },
		{ diam = 8.4, h = 1.7, y = 5.05, color = Color3.fromRGB(108, 128, 92) },
		{ diam = 6.0, h = 1.7, y = 6.7, color = Color3.fromRGB(122, 118, 114) },
		{ diam = 3.8, h = 1.6, y = 8.3, color = Color3.fromRGB(106, 102, 100) },
		{ diam = 2.0, h = 1.2, y = 9.65, color = Color3.fromRGB(88, 84, 84) },
	}
	for i, layer in ipairs(coneLayers) do
		makePart({
			name = "MayonConeTier_" .. tostring(i),
			size = Vector3.new(layer.h, layer.diam, layer.diam),
			cframe = originCF * CFrame.new(0, layer.y, 0) * CFrame.Angles(0, 0, math.pi / 2),
			color = layer.color,
			material = Enum.Material.Slate,
			shape = Enum.PartType.Cylinder,
			parent = model,
		})
	end
	-- Glowing crater mist / water spout plume crowning Mayon
	makePart({
		name = "MayonWaterPlume",
		size = Vector3.new(2.2, 0.7, 0.7),
		cframe = originCF * CFrame.new(0, 11.2, 0) * CFrame.Angles(0, 0, math.pi / 2),
		color = Color3.fromRGB(178, 242, 255),
		material = Enum.Material.Neon,
		transparency = 0.25,
		shape = Enum.PartType.Cylinder,
		canCollide = false,
		parent = model,
	})
	makePart({
		name = "MayonMistCrown",
		size = Vector3.new(1.85, 1.35, 1.85),
		cframe = originCF * CFrame.new(0, 12.3, 0),
		color = Color3.fromRGB(224, 248, 255),
		material = Enum.Material.Neon,
		transparency = 0.3,
		shape = Enum.PartType.Ball,
		canCollide = false,
		parent = model,
	})
	-- 4 decorative cascading fountain water arcs spraying into the basin
	for i = 0, 3 do
		local ang = math.rad(i * 90 + 45)
		makePart({
			name = "FountainArc_" .. tostring(i + 1),
			size = Vector3.new(0.28, 3.6, 0.28),
			cframe = originCF
				* CFrame.Angles(0, ang, 0)
				* CFrame.new(0, 2.2, -7.8)
				* CFrame.Angles(math.rad(-28), 0, 0),
			color = Color3.fromRGB(160, 238, 255),
			material = Enum.Material.Neon,
			transparency = 0.3,
			canCollide = false,
			parent = model,
		})
	end
end

local function buildFilipinoCulturalCameos(root: Folder)
	local cameoFolder = Instance.new("Folder")
	cameoFolder.Name = "FilipinoCulturalCameos"
	cameoFolder.Parent = root

	-- 1. Dirty Ice Cream (Sorbetes) Cart near SW Court / Boulevard entrance lawn
	buildSorbetesCart(cameoFolder, CFrame.lookAt(Vector3.new(-56, 2, 48), Vector3.new(0, 2, 48)))

	-- 2. Taho Vendor carrying twin aluminum buckets on bamboo pole near SE Court / Boulevard entrance lawn
	buildTahoVendorCameo(cameoFolder, CFrame.lookAt(Vector3.new(54, 2, 46), Vector3.new(0, 2, 48)))

	-- 3. Halo-Halo & Kwek-Kwek Street Food Stand on open East-North lawn flanking the Covered Court
	buildHaloHaloKwekKwekStand(cameoFolder, CFrame.lookAt(Vector3.new(108, 2, -40), Vector3.new(40, 2, -10)))

	-- 4. Traditional Bahay Kubo Carinderia & Sari-Sari Tambayan with wooden papag bench on open West-South lawn
	buildBahayKuboTambayan(cameoFolder, CFrame.lookAt(Vector3.new(-118, 2, 38), Vector3.new(-40, 2, 10)))

	-- 5. Giant Higantes Festival Figures on West-North lawn + Parol Lantern Archways framing Boulevard alleys
	buildHigantesPair(cameoFolder, CFrame.lookAt(Vector3.new(-114, 2, -38), Vector3.new(-30, 2, -10)))
	buildParolLanternArchway(cameoFolder, "ParolArchwayEastAlley", CFrame.lookAt(Vector3.new(44, 2, 178), Vector3.new(0, 2, 178)), 13)
	buildParolLanternArchway(cameoFolder, "ParolArchwayWestAlley", CFrame.lookAt(Vector3.new(-44, 2, 290), Vector3.new(0, 2, 290)), 13)

	-- 6. Parked Ornate Jeepney & Tricycle Terminal on open East-South lawn flanking the Covered Court
	buildOrnateJeepneyTerminal(cameoFolder, CFrame.lookAt(Vector3.new(118, 2, 40), Vector3.new(40, 2, 10)))

	-- 7. Mini Banaue Terraced Garden (SW outer plaza corner) & Mini Mayon Cone Fountain (SE outer plaza corner)
	buildMiniBanaueTerraces(cameoFolder, CFrame.lookAt(Vector3.new(-134, 2, 96), Vector3.new(-60, 2, 40)))
	buildMiniMayonFountain(cameoFolder, CFrame.new(134, 2, 96))
end

-- ============================================================================
-- 6. STARTUP VERIFICATION, REMOTES, LIGHTING, BUILD & ANIMATION LOOP
-- ============================================================================
local function verifyWorldAssets(root: Folder): boolean
	local allCorePresent = true
	local expectedPaths: { { folder: string, children: { string } } } = {
		{ folder = "Plaza", children = { "PlazaSpawn", "CoveredCourtFloor", "BasketballPlaySurface", "HeroPulseRing" } },
		{ folder = "SariSariStore", children = { "StoreBase", "StoreAwningSign", "ShopPad" } },
		{ folder = "PaloSebo", children = { "BambooPole", "SummitFlag", "EntryPad" } },
		{ folder = "TumbangPreso", children = { "TinCan", "ThrowLine", "EntryPad" } },
		{ folder = "LuksongTinik", children = { "JumpBar", "TinikSegment_1", "TinikSegment_2", "EntryPad" } },
		{ folder = "HampasPalayok", children = { "PalayokPot", "PalayokRope", "EntryPad" } },
		{ folder = "FiestaShowcase", children = { "ShowcaseBase", "MythicSipaTrophy", "CelestialParolHalo", "Pedestal_1", "Pedestal_6" } },
		{ folder = "GachaStation", children = { "GachaPalayokPot", "EntryPad", "GachaWarpPad" } },
		{ folder = "TrainingCorner", children = { "TargetBoard", "BullseyeCore", "EntryPad" } },
		{ folder = "FiestaBoulevard", children = { "BoulevardAsphalt", "SidewalkWest", "SidewalkEast", "SouthArchBanner" } },
		{ folder = "BarangayHorizon", children = { "HorizonHill_1_Base", "HorizonHill_12_Base" } },
		{ folder = "ResidentialLots", children = { "Lot_1", "Lot_2", "Lot_3", "Lot_4", "Lot_5", "Lot_6" } },
		{ folder = "OpenFiestaRange", children = { "RangeEntryRamp", "FiringDeck", "RangeWelcomeArch", "RangeTarget_1", "RangeTarget_25", "RangeTarget_40" } },
		{
			folder = "FilipinoCulturalCameos",
			children = {
				"SorbetesCart",
				"TahoVendor",
				"HaloHaloKwekKwekStand",
				"BahayKuboCarinderiaTambayan",
				"GiantHigantesFigures",
				"OrnateJeepneyTricycleTerminal",
				"MiniBanaueTerracedGarden",
				"MiniMayonConeFountain",
			},
		},
		{ folder = "NPCs", children = { "BleacherFan_1", "StoreTindera", "StageHost", "BridgeSightseer_1" } },
	}

	for _, entry in ipairs(expectedPaths) do
		local folder = root:FindFirstChild(entry.folder)
		if not folder then
			allCorePresent = false
			warn("[BarangayBuilder] Startup audit: missing folder Workspace.BarangayWorld." .. entry.folder)
			continue
		end
		for _, childName in ipairs(entry.children) do
			local child = folder:FindFirstChild(childName)
			if not child then
				allCorePresent = false
				warn(string.format("[BarangayBuilder] Startup audit: missing child %s.%s", entry.folder, childName))
			elseif child:IsA("BasePart") then
				if child.Size.Magnitude < 0.05 then
					warn(string.format("[BarangayBuilder] Startup audit: zero-sized part %s.%s", entry.folder, childName))
				end
				if child.Transparency >= 1 and child.Name ~= "PlazaSpawn" then
					warn(string.format("[BarangayBuilder] Startup audit: forcing visibility on %s.%s", entry.folder, childName))
					child.Transparency = 0
				end
			end
		end
	end

	-- Ensure every residential lot has a visible startup Stage 1 Bahay Kubo (>10 visible anchored BaseParts)
	local lotsFolder = root:FindFirstChild("ResidentialLots")
	if lotsFolder then
		for i = 1, #GameConfig.ResidentialLots do
			local lot = lotsFolder:FindFirstChild("Lot_" .. tostring(i))
			local house = if lot then lot:FindFirstChild("HouseModel") else nil
			local visibleParts = 0
			if house then
				for _, desc in ipairs(house:GetDescendants()) do
					if desc:IsA("BasePart") and desc.Anchored and desc.Transparency < 1 then
						visibleParts += 1
					end
				end
			end
			if visibleParts < 10 then
				allCorePresent = false
				warn(string.format("[BarangayBuilder] Startup audit: Lot_%d HouseModel has only %d visible anchored parts", i, visibleParts))
			end
			if lot then
				for _, reqName in ipairs({
					"AvatarBustStand",
					"GateOverheadSign",
					"DummyUpgradeBoard",
					"PenSlotsBoard",
					"PenArea",
					"WelcomeMat",
					"LotDummyBench",
					"LotDummyModel",
					"LotTrainPad",
				}) do
					if not lot:FindFirstChild(reqName) then
						allCorePresent = false
						warn(string.format("[BarangayBuilder] Startup audit: Lot_%d missing %s", i, reqName))
					end
				end
			end
		end
	end

	-- Ensure all NPCs have complete visible classic blocky parts
	local npcFolder = root:FindFirstChild("NPCs")
	if npcFolder then
		for _, npc in ipairs(npcFolder:GetChildren()) do
			if npc:IsA("Model") then
				for _, partName in ipairs({ "Head", "Torso", "LeftArm", "RightArm", "LeftLeg", "RightLeg" }) do
					local limb = npc:FindFirstChild(partName)
					if not limb or not limb:IsA("BasePart") then
						warn(string.format("[BarangayBuilder] Startup audit: NPC %s missing %s", npc.Name, partName))
					else
						limb.Transparency = 0
						limb.Material = Enum.Material.SmoothPlastic
					end
				end
			end
		end
	end

	-- Single concise startup summary with exact child counts & distances from PlazaSpawn
	local spawnPos = GameConfig.Plaza.SpawnPos
	local function countOf(folderName: string): number
		local f = root:FindFirstChild(folderName)
		return if f then #f:GetChildren() else 0
	end
	local function distTag(label: string, targetPos: Vector3): string
		local d = (Vector3.new(targetPos.X, 0, targetPos.Z) - Vector3.new(spawnPos.X, 0, spawnPos.Z)).Magnitude
		return string.format("%s@(%.0f,%.0f)[%.0fst]", label, targetPos.X, targetPos.Z, d)
	end
	root:SetAttribute("WorldReady", allCorePresent)
	print(
		string.format(
			"[BarangayBuilder] World Ready=%s | Spawn=(%.0f,%.0f) | Counts: NPCs=%d, SariSari=%d, Showcase=%d, PaloSebo=%d, Tumbang=%d, Luksong=%d, Palayok=%d | %s, %s, %s, %s, %s, %s",
			tostring(allCorePresent),
			spawnPos.X,
			spawnPos.Z,
			countOf("NPCs"),
			countOf("SariSariStore"),
			countOf("FiestaShowcase"),
			countOf("PaloSebo"),
			countOf("TumbangPreso"),
			countOf("LuksongTinik"),
			countOf("HampasPalayok"),
			distTag("Shop", GameConfig.Plaza.ShopBoothPos),
			distTag("Showcase", GameConfig.Plaza.ShowcasePos),
			distTag("Tumbang", GameConfig.Minigames.TumbangPreso.entryPadPos),
			distTag("PaloSebo", GameConfig.Minigames.PaloSebo.entryPadPos),
			distTag("Luksong", GameConfig.Minigames.LuksongTinik.entryPadPos),
			distTag("Palayok", GameConfig.Minigames.HampasPalayok.entryPadPos)
		)
	)
	return allCorePresent
end

local function ensureAssetsFolders()
	local assets = ReplicatedStorage:FindFirstChild("Assets")
	if not assets then
		assets = Instance.new("Folder")
		assets.Name = "Assets"
		assets.Parent = ReplicatedStorage
	end
	local trophies = assets:FindFirstChild("Trophies")
	if not trophies then
		trophies = Instance.new("Folder")
		trophies.Name = "Trophies"
		trophies.Parent = assets
	end
end

local function ensureRemotes()
	local existing = ReplicatedStorage:FindFirstChild("Remotes")
	if existing then
		existing:Destroy()
	end

	local remotes = Instance.new("Folder")
	remotes.Name = "Remotes"
	remotes.Parent = ReplicatedStorage

	local remoteEventNames = {
		"AwardBarya",
		"SyncData",
		"TrainPower",
		"OpenPalayok",
		"EquipTrophy",
		"PlaceTrophy",
		"MythicAnnouncement",
		"UpgradeBahay",
		"CollectLotIncome",
		"PlaceLotTrophy",
		"EquipBestTrophies",
		"RangeHit",
		"UnlockGame",
		"BuyGear",
		"EquipGear",
		"UpgradeDummy",
		"UpgradePenSlots",
		"SellTrophy",
		"PickUpTrophy",
		"EquipTrail",
	}
	for _, evName in ipairs(remoteEventNames) do
		local ev = Instance.new("RemoteEvent")
		ev.Name = evName
		ev.Parent = remotes
	end

	local buyItem = Instance.new("RemoteFunction")
	buyItem.Name = "BuyItem"
	buyItem.Parent = remotes

	-- [TEMP QA TEST HELPER - REMOVE BEFORE RELEASE]
	local addInfiniteMoney = Instance.new("RemoteEvent")
	addInfiniteMoney.Name = "AddInfiniteMoney"
	addInfiniteMoney.Parent = remotes
end

local function ensureSingleLightingChild(
	className: "Atmosphere" | "BloomEffect" | "SunRaysEffect",
	name: string
): Instance
	local kept: Instance? = nil
	for _, child in ipairs(Lighting:GetChildren()) do
		if child:IsA(className) then
			if not kept then
				kept = child
			else
				child:Destroy()
			end
		end
	end
	if kept then
		kept.Name = name
		return kept
	end
	local created: Instance = if className == "Atmosphere"
		then Instance.new("Atmosphere")
		elseif className == "BloomEffect" then Instance.new("BloomEffect")
		else Instance.new("SunRaysEffect")
	created.Name = name
	created.Parent = Lighting
	return created
end

local function configureFiestaLighting()
	-- Warm golden-hour Philippine fiesta daylight atmosphere
	Lighting.ClockTime = 15.8
	Lighting.Brightness = 2.1
	Lighting.Ambient = Color3.fromRGB(142, 134, 124)
	Lighting.OutdoorAmbient = Color3.fromRGB(168, 158, 144)
	Lighting.ColorShift_Top = Color3.fromRGB(255, 228, 184)
	Lighting.ColorShift_Bottom = Color3.fromRGB(134, 146, 160)
	Lighting.GlobalShadows = true
	Lighting.EnvironmentDiffuseScale = 0.72
	Lighting.EnvironmentSpecularScale = 0.52

	-- Clean warm horizon Atmosphere (reused/deduplicated)
	local atmosphere = ensureSingleLightingChild("Atmosphere", "FiestaAtmosphere") :: Atmosphere
	atmosphere.Density = 0.24
	atmosphere.Offset = 0.22
	atmosphere.Color = Color3.fromRGB(246, 224, 194)
	atmosphere.Decay = Color3.fromRGB(218, 178, 138)
	atmosphere.Glare = 0.18
	atmosphere.Haze = 1.15

	-- Gentle BloomEffect so bright highlights pop without washing out houses
	local bloom = ensureSingleLightingChild("BloomEffect", "FiestaBloom") :: BloomEffect
	bloom.Enabled = true
	bloom.Intensity = 0.28
	bloom.Threshold = 1.35
	bloom.Size = 18

	-- Subtle golden-hour SunRaysEffect
	local sunRays = ensureSingleLightingChild("SunRaysEffect", "FiestaSunRays") :: SunRaysEffect
	sunRays.Enabled = true
	sunRays.Intensity = 0.08
	sunRays.Spread = 0.55
end

configureFiestaLighting()

for _, oldName in ipairs({ "BarangayWorld", "ApexLaunchWorld" }) do
	local old = Workspace:FindFirstChild(oldName)
	if old then
		old:Destroy()
	end
end

ensureRemotes()
ensureAssetsFolders()

local worldRoot = Instance.new("Folder")
worldRoot.Name = "BarangayWorld"
worldRoot:SetAttribute("WorldReady", false)
worldRoot.Parent = Workspace

local function runBuilderStep(stepName: string, fn: () -> ())
	local ok, err = pcall(fn)
	if not ok then
		warn(string.format("[BarangayBuilder] Sub-builder '%s' failed: %s", stepName, tostring(err)))
	end
end

runBuilderStep("CoveredCourtAndGround", function()
	buildCoveredCourtAndGround(worldRoot)
end)
runBuilderStep("RiverDykeAndFootbridge", function()
	buildRiverDykeAndFootbridge(worldRoot)
end)
runBuilderStep("FiestaStage", function()
	buildFiestaStage(worldRoot)
end)
runBuilderStep("NeighborhoodAndStreets", function()
	buildNeighborhoodAndStreets(worldRoot)
end)
runBuilderStep("RichBarangayProps", function()
	buildRichBarangayProps(worldRoot)
end)
runBuilderStep("FiestaShowcase", function()
	buildFiestaShowcase(worldRoot)
end)
runBuilderStep("CelebratingNPCs", function()
	buildCelebratingNPCs(worldRoot)
end)
runBuilderStep("SariSariStore", function()
	buildSariSariStore(worldRoot)
end)
runBuilderStep("PaloSeboBooth", function()
	buildPaloSeboBooth(worldRoot)
end)
runBuilderStep("TumbangPresoBooth", function()
	buildTumbangPresoBooth(worldRoot)
end)
runBuilderStep("LuksongTinikBooth", function()
	buildLuksongTinikBooth(worldRoot)
end)
runBuilderStep("HampasPalayokBooth", function()
	buildHampasPalayokBooth(worldRoot)
end)
runBuilderStep("TrainingCorner", function()
	buildTrainingCorner(worldRoot)
end)
runBuilderStep("GachaStation", function()
	buildGachaStation(worldRoot)
end)
runBuilderStep("FiestaBoulevard", function()
	buildFiestaBoulevard(worldRoot)
end)
runBuilderStep("PerimeterHorizon", function()
	buildPerimeterHorizon(worldRoot)
end)
runBuilderStep("ResidentialLots", function()
	buildResidentialLots(worldRoot)
end)
runBuilderStep("OpenFiestaRange", function()
	buildOpenFiestaRange(worldRoot)
end)
runBuilderStep("FilipinoCulturalCameos", function()
	buildFilipinoCulturalCameos(worldRoot)
end)

verifyWorldAssets(worldRoot)

-- Lightweight ~30Hz server-side celebration & river current animation loop
local animAccum = 0
local animClock = 0
RunService.Heartbeat:Connect(function(dt: number)
	animAccum += dt
	if animAccum < 0.033 then
		return
	end
	local stepDt = animAccum
	animAccum = 0
	animClock += stepDt

	for _, npc in ipairs(animatedNPCs) do
		local t = animClock * npc.waveSpeed + npc.phase
		local hop = math.max(0, math.sin(t)) * npc.hopHeight
		local rootCF = npc.baseCF * CFrame.new(0, hop, 0)
		local leftWave = math.rad(135 + math.sin(t * 1.4) * 28)
		local rightWave = math.rad(135 - math.sin(t * 1.4) * 28)

		npc.torso.CFrame = rootCF * CFrame.new(0, 3.0, 0)
		npc.head.CFrame = rootCF * CFrame.new(0, 4.65, 0) * CFrame.Angles(0, math.sin(t * 0.5) * 0.14, 0)
		npc.leftArm.CFrame = rootCF * CFrame.new(-1.5, 3.6, 0) * CFrame.Angles(leftWave, 0, math.rad(-14)) * CFrame.new(0, -0.7, 0)
		npc.rightArm.CFrame = rootCF * CFrame.new(1.5, 3.6, 0) * CFrame.Angles(rightWave, 0, math.rad(14)) * CFrame.new(0, -0.7, 0)
		npc.leftLeg.CFrame = rootCF * CFrame.new(-0.5, 1.0, 0)
		npc.rightLeg.CFrame = rootCF * CFrame.new(0.5, 1.0, 0)
		if npc.hat then
			npc.hat.CFrame = npc.head.CFrame * CFrame.new(0, 0.8, 0) * CFrame.Angles(0, 0, math.pi / 2)
		end
	end

	for _, foam in ipairs(animatedFoamStrips) do
		local x = ((foam.baseX + animClock * foam.speed + foam.span * 0.5) % foam.span) - foam.span * 0.5
		foam.part.CFrame = CFrame.new(x, foam.y, foam.z)
	end

	-- Pulse hero ground marker gently so fresh spawns immediately notice where to walk
	if heroPulseRing then
		local pulse = 0.5 + 0.5 * math.sin(animClock * 3.6)
		local d = 10.6 + pulse * 2.2
		heroPulseRing.Size = Vector3.new(0.22, d, d)
		heroPulseRing.Transparency = 0.18 + pulse * 0.38
	end

	-- Gently float & spin Mythic Sipa (+ ribbons) and Celestial Parol Halo on the communal showcase
	if showcaseMythicSipa then
		local bob = math.sin(animClock * 2.6) * 0.35
		local sipaCF = showcaseMythicBaseCF * CFrame.new(0, bob, 0) * CFrame.Angles(0, animClock * 1.4, 0)
		showcaseMythicSipa.CFrame = sipaCF
		if showcaseMythicRibbonA then
			showcaseMythicRibbonA.CFrame = sipaCF * CFrame.new(0, 1.0, 0) * CFrame.Angles(0, 0, math.rad(16))
		end
		if showcaseMythicRibbonB then
			showcaseMythicRibbonB.CFrame = sipaCF * CFrame.new(0, 1.0, 0) * CFrame.Angles(0, math.pi / 2, math.rad(-16))
		end
	end
	if showcaseParolStar and showcaseCelestialHalo then
		local bob = math.sin(animClock * 2.0 + 1.2) * 0.4
		showcaseParolStar.CFrame = showcaseCelestialBaseCF * CFrame.new(0, bob, 0) * CFrame.Angles(0, animClock * 1.1, math.rad(45))
		showcaseCelestialHalo.CFrame = showcaseCelestialBaseCF * CFrame.new(0, bob, 0) * CFrame.Angles(math.sin(animClock * 1.2) * 0.25, animClock * 0.9, math.pi / 2)
	end

	-- Gently pulse the Training Corner bullseye ring
	if trainingTargetRing then
		local p = 0.5 + 0.5 * math.sin(animClock * 4.2)
		local d = 5.4 + p * 1.1
		trainingTargetRing.Size = Vector3.new(0.18, d, d)
		trainingTargetRing.Transparency = 0.2 + p * 0.45
	end

	-- Gently flutter the 46-stud Palo Sebo summit ribbons in the fiesta breeze
	for _, rib in ipairs(animatedSummitRibbons) do
		local sway = math.sin(animClock * 3.4 + rib.phase) * math.rad(16)
		rib.part.CFrame = rib.baseCF * CFrame.Angles(sway * 0.5, 0, sway)
	end

	-- Gently sway bamboo planter frond clusters in the golden-hour breeze
	for _, frond in ipairs(animatedPlanterFronds) do
		local sway = math.sin(animClock * 2.1 + frond.phase) * math.rad(5.5)
		frond.part.CFrame = frond.baseCF * CFrame.Angles(sway, 0, sway * 0.6)
	end

	-- Animate Open Fiesta Range roaming & bobbing 3D targets smoothly across all 10 Filipino biomes
	for _, tgt in ipairs(animatedRangeTargets) do
		if tgt.model.Parent then
			local phase = animClock * tgt.moveSpeed + tgt.bobPhase
			local x = tgt.baseX + math.sin(phase) * tgt.moveAmp
			local y = tgt.baseY + math.sin(phase * 1.6) * 0.85
			local yaw = animClock * tgt.spinSpeed + tgt.bobPhase
			tgt.model:PivotTo(CFrame.new(x, y, tgt.baseZ) * CFrame.Angles(0, yaw, 0))
		end
	end
end)
