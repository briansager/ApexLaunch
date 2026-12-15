--!strict
--[=[
	WorldBuilder.server.luau
	Procedurally builds the 3D "LIPAD NA!" Filipino fiesta launch plaza and 12,500+ stud flight corridor:
	- Starting island plaza with fiesta banderitas poles & colorful pennants
	- Long angled 3D Launch Ramp extending along +X
	- Glowing physical Upgrade Pads (Ramp, Booster, Glider, Payload) with SurfaceGui + BillboardGui labels
	- 3D Sky Rings, Thermal updraft pillars, breakable Palayok/Crystal target clusters,
	  and large translucent Zone Barrier walls at 1500m, 4000m, and 10000m.
]=]

local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local UpgradeConfig = require(ReplicatedStorage:WaitForChild("Config"):WaitForChild("UpgradeConfig"))

type UpgradeCategory = UpgradeConfig.UpgradeCategory

local FIESTA_COLORS = {
	Color3.fromRGB(225, 29, 72), -- Crimson
	Color3.fromRGB(37, 99, 235), -- Cobalt
	Color3.fromRGB(250, 204, 21), -- Sun yellow
	Color3.fromRGB(244, 246, 250), -- Crisp white
	Color3.fromRGB(16, 185, 129), -- Fiesta emerald
}

local function makePart(props: {
	name: string,
	size: Vector3,
	cframe: CFrame,
	color: Color3,
	material: Enum.Material?,
	transparency: number?,
	canCollide: boolean?,
	shape: Enum.PartType?,
	parent: Instance,
}): Part
	local part = Instance.new("Part")
	part.Name = props.name
	part.Size = props.size
	part.CFrame = props.cframe
	part.Color = props.color
	part.Material = props.material or Enum.Material.SmoothPlastic
	part.Transparency = props.transparency or 0
	part.Anchored = true
	part.CanCollide = if props.canCollide ~= nil then props.canCollide else true
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	if props.shape then
		part.Shape = props.shape
	end
	part.Parent = props.parent
	return part
end

local function addSurfaceLabel(
	parent: BasePart,
	face: Enum.NormalId,
	titleText: string,
	subText: string,
	accentColor: Color3,
	pixelsPerStud: number?
)
	local gui = Instance.new("SurfaceGui")
	gui.Name = "LabelGui"
	gui.Face = face
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = pixelsPerStud or 28
	gui.LightInfluence = 0
	gui.AlwaysOnTop = false
	gui.Parent = parent

	local bg = Instance.new("Frame")
	bg.Size = UDim2.fromScale(1, 1)
	bg.BackgroundColor3 = Color3.fromRGB(12, 16, 24)
	bg.BackgroundTransparency = 0.25
	bg.BorderSizePixel = 0
	bg.Parent = gui

	local title = Instance.new("TextLabel")
	title.Size = UDim2.new(1, -16, 0.52, 0)
	title.Position = UDim2.new(0, 8, 0.08, 0)
	title.BackgroundTransparency = 1
	title.Font = Enum.Font.GothamBold
	title.Text = titleText
	title.TextColor3 = accentColor
	title.TextScaled = true
	title.Parent = bg

	local sub = Instance.new("TextLabel")
	sub.Size = UDim2.new(1, -16, 0.34, 0)
	sub.Position = UDim2.new(0, 8, 0.60, 0)
	sub.BackgroundTransparency = 1
	sub.Font = Enum.Font.RobotoMono
	sub.Text = subText
	sub.TextColor3 = Color3.fromRGB(244, 246, 250)
	sub.TextScaled = true
	sub.Parent = bg
end

local function buildBanderitasSpan(parent: Instance, startPos: Vector3, endPos: Vector3, flagCount: number)
	local dir = endPos - startPos
	local length = dir.Magnitude
	if length < 1 then
		return
	end

	-- String line
	local mid = (startPos + endPos) * 0.5
	makePart({
		name = "BanderitasLine",
		size = Vector3.new(0.18, 0.18, length),
		cframe = CFrame.lookAt(mid, endPos),
		color = Color3.fromRGB(235, 235, 240),
		material = Enum.Material.SmoothPlastic,
		canCollide = false,
		parent = parent,
	})

	-- Hanging colorful fiesta pennants
	for i = 1, flagCount do
		local t = i / (flagCount + 1)
		local sag = math.sin(t * math.pi) * 2.2
		local pos = startPos:Lerp(endPos, t) - Vector3.new(0, sag + 1.1, 0)
		local color = FIESTA_COLORS[((i - 1) % #FIESTA_COLORS) + 1]

		local flag = Instance.new("WedgePart")
		flag.Name = "Pennant_" .. tostring(i)
		flag.Size = Vector3.new(0.2, 2.0, 1.8)
		flag.Color = color
		flag.Material = Enum.Material.SmoothPlastic
		flag.Anchored = true
		flag.CanCollide = false
		flag.CFrame = CFrame.lookAt(pos, pos + dir.Unit) * CFrame.Angles(math.pi, 0, 0)
		flag.Parent = parent
	end
end

local function buildPlaza(root: Folder)
	local plazaFolder = Instance.new("Folder")
	plazaFolder.Name = "Plaza"
	plazaFolder.Parent = root

	local layout = UpgradeConfig.WorldLayout

	-- Main fiesta island deck
	makePart({
		name = "StartingIslandDeck",
		size = Vector3.new(96, 8, 92),
		cframe = CFrame.new(-58, 0, 0),
		color = Color3.fromRGB(30, 41, 59),
		material = Enum.Material.Concrete,
		parent = plazaFolder,
	})

	-- Warm terracotta fiesta plaza inlay
	makePart({
		name = "PlazaCenterTile",
		size = Vector3.new(66, 0.4, 68),
		cframe = CFrame.new(-58, 4.1, 0),
		color = Color3.fromRGB(180, 83, 9),
		material = Enum.Material.Cobblestone,
		parent = plazaFolder,
	})

	-- Crimson/Cobalt perimeter trim
	makePart({
		name = "PlazaTrimNorth",
		size = Vector3.new(96, 1.2, 2),
		cframe = CFrame.new(-58, 4.6, -45),
		color = Color3.fromRGB(225, 29, 72),
		material = Enum.Material.Neon,
		parent = plazaFolder,
	})
	makePart({
		name = "PlazaTrimSouth",
		size = Vector3.new(96, 1.2, 2),
		cframe = CFrame.new(-58, 4.6, 45),
		color = Color3.fromRGB(37, 99, 235),
		material = Enum.Material.Neon,
		parent = plazaFolder,
	})

	-- SpawnLocation facing +X toward the launch ramp
	local spawnLoc = Instance.new("SpawnLocation")
	spawnLoc.Name = "FiestaSpawn"
	spawnLoc.Size = Vector3.new(12, 1, 12)
	spawnLoc.CFrame = CFrame.new(layout.plazaSpawnPos - Vector3.new(0, 3.5, 0)) * CFrame.Angles(0, -math.pi / 2, 0)
	spawnLoc.Color = Color3.fromRGB(250, 204, 21)
	spawnLoc.Material = Enum.Material.SmoothPlastic
	spawnLoc.Anchored = true
	spawnLoc.CanCollide = true
	spawnLoc.Neutral = true
	spawnLoc.Duration = 0
	spawnLoc.Parent = plazaFolder

	-- Fiesta Banderitas Poles around the plaza
	local polePositions = {
		Vector3.new(-92, 4, -36),
		Vector3.new(-58, 4, -36),
		Vector3.new(-24, 4, -36),
		Vector3.new(-92, 4, 36),
		Vector3.new(-58, 4, 36),
		Vector3.new(-24, 4, 36),
	}
	local poleHeight = 22
	for i, basePos in ipairs(polePositions) do
		makePart({
			name = "BambooPole_" .. tostring(i),
			size = Vector3.new(poleHeight, 1.2, 1.2),
			cframe = CFrame.new(basePos + Vector3.new(0, poleHeight * 0.5, 0)) * CFrame.Angles(0, 0, math.pi / 2),
			color = Color3.fromRGB(161, 124, 67),
			material = Enum.Material.Wood,
			shape = Enum.PartType.Cylinder,
			parent = plazaFolder,
		})
		-- Warm fiesta lantern bulb atop each pole
		makePart({
			name = "FiestaLantern_" .. tostring(i),
			size = Vector3.new(2.6, 2.6, 2.6),
			cframe = CFrame.new(basePos + Vector3.new(0, poleHeight + 1.2, 0)),
			color = Color3.fromRGB(250, 204, 21),
			material = Enum.Material.Neon,
			shape = Enum.PartType.Ball,
			canCollide = false,
			parent = plazaFolder,
		})
	end

	-- String banderitas across the plaza
	local topOffset = Vector3.new(0, poleHeight - 1, 0)
	buildBanderitasSpan(plazaFolder, polePositions[1] + topOffset, polePositions[4] + topOffset, 12)
	buildBanderitasSpan(plazaFolder, polePositions[2] + topOffset, polePositions[5] + topOffset, 12)
	buildBanderitasSpan(plazaFolder, polePositions[3] + topOffset, polePositions[6] + topOffset, 12)
	buildBanderitasSpan(plazaFolder, polePositions[1] + topOffset, polePositions[2] + topOffset, 7)
	buildBanderitasSpan(plazaFolder, polePositions[2] + topOffset, polePositions[3] + topOffset, 7)
	buildBanderitasSpan(plazaFolder, polePositions[4] + topOffset, polePositions[5] + topOffset, 7)
	buildBanderitasSpan(plazaFolder, polePositions[5] + topOffset, polePositions[6] + topOffset, 7)

	-- 3D Angled Launch Ramp extending along +X from rampStartPos to rampLipPos
	local rampStart = layout.rampStartPos
	local rampLip = layout.rampLipPos
	local rampVec = rampLip - rampStart
	local rampLength = rampVec.Magnitude
	local rampMid = (rampStart + rampLip) * 0.5
	local rampAngle = math.atan2(rampVec.Y, rampVec.X)
	local rampCF = CFrame.new(rampMid) * CFrame.Angles(0, 0, rampAngle)

	-- Main ramp deck
	makePart({
		name = "LaunchRampDeck",
		size = Vector3.new(rampLength, 2.4, layout.rampWidth),
		cframe = rampCF * CFrame.new(0, -1.2, 0),
		color = Color3.fromRGB(20, 26, 38),
		material = Enum.Material.Metal,
		parent = plazaFolder,
	})

	-- Neon center booster strip & side rails on the ramp
	makePart({
		name = "RampCenterStrip",
		size = Vector3.new(rampLength - 1, 0.25, 2.2),
		cframe = rampCF * CFrame.new(0, 0.08, 0),
		color = Color3.fromRGB(250, 204, 21),
		material = Enum.Material.Neon,
		canCollide = false,
		parent = plazaFolder,
	})
	for _, zSide in ipairs({ -layout.rampWidth * 0.5 + 0.6, layout.rampWidth * 0.5 - 0.6 }) do
		makePart({
			name = "RampSideRail",
			size = Vector3.new(rampLength, 1.4, 1.0),
			cframe = rampCF * CFrame.new(0, 0.7, zSide),
			color = if zSide < 0 then Color3.fromRGB(225, 29, 72) else Color3.fromRGB(37, 99, 235),
			material = Enum.Material.Neon,
			parent = plazaFolder,
		})
	end

	-- Support pillars beneath the ramp
	for _, t in ipairs({ 0.35, 0.68, 0.96 }) do
		local p = rampStart:Lerp(rampLip, t)
		local pillarH = math.max(p.Y - 1, 2)
		makePart({
			name = "RampSupport",
			size = Vector3.new(3.5, pillarH, layout.rampWidth - 2),
			cframe = CFrame.new(p.X, pillarH * 0.5, 0),
			color = Color3.fromRGB(51, 65, 85),
			material = Enum.Material.Concrete,
			parent = plazaFolder,
		})
	end

	-- Launch Pad trigger in front of ramp entrance
	local launchPad = makePart({
		name = "LaunchPad",
		size = Vector3.new(10, 0.8, 12),
		cframe = CFrame.new(layout.launchPadPos),
		color = Color3.fromRGB(225, 29, 72),
		material = Enum.Material.Neon,
		parent = plazaFolder,
	})
	addSurfaceLabel(launchPad, Enum.NormalId.Top, "LIPAD NA!", "STEP TO LAUNCH", Color3.fromRGB(250, 204, 21), 24)
end

local function buildUpgradePads(root: Folder)
	local padsFolder = Instance.new("Folder")
	padsFolder.Name = "UpgradePads"
	padsFolder.Parent = root

	local categories: { UpgradeCategory } = { "Ramp", "Booster", "Glider", "Payload" }
	for _, category in ipairs(categories) do
		local pos = UpgradeConfig.WorldLayout.upgradePadPositions[category]
		local meta = UpgradeConfig.CategoryMeta[category]

		-- Glowing base pad
		local pad = makePart({
			name = category .. "UpgradePad",
			size = Vector3.new(10, 0.9, 10),
			cframe = CFrame.new(pos),
			color = meta.accentColor,
			material = Enum.Material.Neon,
			parent = padsFolder,
		})
		pad:SetAttribute("UpgradeCategory", category)

		-- Inner dark plate for crisp SurfaceGui contrast
		local plate = makePart({
			name = category .. "Plate",
			size = Vector3.new(8.6, 0.2, 8.6),
			cframe = CFrame.new(pos + Vector3.new(0, 0.48, 0)),
			color = Color3.fromRGB(15, 20, 30),
			material = Enum.Material.SmoothPlastic,
			canCollide = false,
			parent = padsFolder,
		})
		plate:SetAttribute("UpgradeCategory", category)

		addSurfaceLabel(plate, Enum.NormalId.Top, meta.shortName, meta.displayName, meta.accentColor, 26)

		-- Floating BillboardGui above the pad
		local billboard = Instance.new("BillboardGui")
		billboard.Name = "PadSign"
		billboard.Size = UDim2.fromOffset(180, 56)
		billboard.StudsOffset = Vector3.new(0, 5.5, 0)
		billboard.AlwaysOnTop = false
		billboard.MaxDistance = 120
		billboard.Parent = pad

		local frame = Instance.new("Frame")
		frame.Size = UDim2.fromScale(1, 1)
		frame.BackgroundColor3 = Color3.fromRGB(12, 16, 24)
		frame.BackgroundTransparency = 0.15
		frame.BorderSizePixel = 0
		frame.Parent = billboard

		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0, 6)
		corner.Parent = frame

		local stroke = Instance.new("UIStroke")
		stroke.Color = meta.accentColor
		stroke.Thickness = 2
		stroke.Parent = frame

		local lbl = Instance.new("TextLabel")
		lbl.Size = UDim2.new(1, -10, 0.55, 0)
		lbl.Position = UDim2.new(0, 5, 0.05, 0)
		lbl.BackgroundTransparency = 1
		lbl.Font = Enum.Font.GothamBold
		lbl.Text = meta.shortName .. " UPGRADE"
		lbl.TextColor3 = meta.accentColor
		lbl.TextSize = 14
		lbl.Parent = frame

		local sub = Instance.new("TextLabel")
		sub.Size = UDim2.new(1, -10, 0.35, 0)
		sub.Position = UDim2.new(0, 5, 0.58, 0)
		sub.BackgroundTransparency = 1
		sub.Font = Enum.Font.RobotoMono
		sub.Text = "STEP TO BUY"
		sub.TextColor3 = Color3.fromRGB(244, 246, 250)
		sub.TextSize = 11
		sub.Parent = frame
	end
end

local function buildFlightCorridor(root: Folder)
	local corridorFolder = Instance.new("Folder")
	corridorFolder.Name = "Corridor"
	corridorFolder.Parent = root

	-- Segmented ocean/terrain corridor floor up to 13,000 studs (Roblox Part max size = 2048)
	local segmentLen = 1500
	local totalLen = UpgradeConfig.WorldLayout.corridorMaxX
	local xCursor = 0
	local segIndex = 0
	while xCursor < totalLen do
		segIndex += 1
		local len = math.min(segmentLen, totalLen - xCursor)
		local zone = UpgradeConfig.getZoneForDistance(xCursor + 1)
		makePart({
			name = "CorridorFloor_" .. tostring(segIndex),
			size = Vector3.new(len, 2, 320),
			cframe = CFrame.new(xCursor + len * 0.5, -1, 0),
			color = zone.accentColor:Lerp(Color3.fromRGB(14, 22, 36), 0.72),
			material = Enum.Material.SmoothPlastic,
			parent = corridorFolder,
		})
		-- Center flight-line neon guide
		makePart({
			name = "FlightGuide_" .. tostring(segIndex),
			size = Vector3.new(len, 0.2, 2.5),
			cframe = CFrame.new(xCursor + len * 0.5, 0.1, 0),
			color = zone.accentColor,
			material = Enum.Material.Neon,
			canCollide = false,
			parent = corridorFolder,
		})
		xCursor += len
	end

	-- Distance milestone arches every 1000 studs
	for dist = 500, 12000, 500 do
		local zone = UpgradeConfig.getZoneForDistance(dist)
		for _, zOff in ipairs({ -36, 36 }) do
			makePart({
				name = "DistPillar_" .. tostring(dist),
				size = Vector3.new(4, 28, 4),
				cframe = CFrame.new(dist, 14, zOff),
				color = zone.accentColor,
				material = Enum.Material.Neon,
				canCollide = false,
				parent = corridorFolder,
			})
		end
	end
end

local function buildWorldEntities(root: Folder)
	local entities = UpgradeConfig.getWorldEntities()

	-- 1. 3D Sky Rings
	local ringsFolder = Instance.new("Folder")
	ringsFolder.Name = "SkyRings"
	ringsFolder.Parent = root

	for _, ring in ipairs(entities.skyRings) do
		local ringModel = Instance.new("Model")
		ringModel.Name = ring.id
		ringModel.Parent = ringsFolder

		local segments = 12
		local segLength = (2 * math.pi * ring.radius) / segments
		for s = 1, segments do
			local angle = (s / segments) * math.pi * 2
			local py = ring.y + math.cos(angle) * ring.radius
			local pz = math.sin(angle) * ring.radius
			makePart({
				name = "Seg_" .. tostring(s),
				size = Vector3.new(2.2, 2.2, segLength + 0.8),
				cframe = CFrame.new(ring.x, py, pz) * CFrame.Angles(angle, 0, 0),
				color = ring.accentColor,
				material = Enum.Material.Neon,
				canCollide = false,
				parent = ringModel,
			})
		end
	end

	-- 2. Thermal Updraft Pillars
	local thermalsFolder = Instance.new("Folder")
	thermalsFolder.Name = "Thermals"
	thermalsFolder.Parent = root

	for _, thermal in ipairs(entities.thermals) do
		local height = math.max(thermal.yMax - thermal.yMin, 20)
		local centerY = thermal.yMin + height * 0.5
		local column = makePart({
			name = thermal.id,
			size = Vector3.new(height, thermal.radius * 1.1, thermal.radius * 1.1),
			cframe = CFrame.new(thermal.x, centerY, 0) * CFrame.Angles(0, 0, math.pi / 2),
			color = Color3.fromRGB(56, 189, 248),
			material = Enum.Material.ForceField,
			transparency = 0.55,
			canCollide = false,
			shape = Enum.PartType.Cylinder,
			parent = thermalsFolder,
		})

		local emitter = Instance.new("ParticleEmitter")
		emitter.Color = ColorSequence.new(Color3.fromRGB(125, 211, 252), Color3.fromRGB(250, 204, 21))
		emitter.Size = NumberSequence.new(2.5, 0.5)
		emitter.Lifetime = NumberRange.new(1.5, 2.6)
		emitter.Rate = 28
		emitter.Speed = NumberRange.new(35, 65)
		emitter.EmissionDirection = Enum.NormalId.Right -- Cylinder's local +X points up after Z-90 rot
		emitter.Parent = column
	end

	-- 3. Breakable Palayok & Crystal Target Clusters
	local targetsFolder = Instance.new("Folder")
	targetsFolder.Name = "Targets"
	targetsFolder.Parent = root

	for _, target in ipairs(entities.targets) do
		local isCrystal = target.kind == "Crystal"
		local part = makePart({
			name = target.id,
			size = if isCrystal then Vector3.new(11, 14, 11) else Vector3.new(12, 12, 12),
			cframe = CFrame.new(target.x, target.y, 0) * (if isCrystal then CFrame.Angles(0.6, 0.8, 0.4) else CFrame.identity),
			color = if isCrystal then Color3.fromRGB(56, 189, 248) else Color3.fromRGB(217, 119, 6),
			material = if isCrystal then Enum.Material.Neon else Enum.Material.SmoothPlastic,
			shape = if isCrystal then Enum.PartType.Block else Enum.PartType.Ball,
			canCollide = false,
			parent = targetsFolder,
		})
		part:SetAttribute("TargetId", target.id)
		part:SetAttribute("TargetKind", target.kind)

		-- Fiesta gold ring halo around Palayok / Crystal
		local halo = makePart({
			name = "Halo",
			size = Vector3.new(1.2, 15, 15),
			cframe = CFrame.new(target.x, target.y, 0),
			color = if isCrystal then Color3.fromRGB(250, 204, 21) else Color3.fromRGB(225, 29, 72),
			material = Enum.Material.Neon,
			transparency = 0.45,
			shape = Enum.PartType.Cylinder,
			canCollide = false,
			parent = part,
		})
		halo:SetAttribute("TargetId", target.id)
	end

	-- 4. Large Translucent Zone Barrier Walls (1500m, 4000m, 10000m)
	local barriersFolder = Instance.new("Folder")
	barriersFolder.Name = "Barriers"
	barriersFolder.Parent = root

	for _, barrier in ipairs(entities.barriers) do
		local wall = makePart({
			name = barrier.id,
			size = Vector3.new(8, 680, 320),
			cframe = CFrame.new(barrier.x, 340, 0),
			color = barrier.accentColor,
			material = Enum.Material.ForceField,
			transparency = 0.42,
			canCollide = false,
			parent = barriersFolder,
		})
		wall:SetAttribute("BarrierId", barrier.id)

		local reqSpeedApprox = math.floor(math.sqrt((2 * barrier.requiredEnergy) / 150) + 0.5)
		addSurfaceLabel(
			wall,
			Enum.NormalId.Left,
			barrier.zoneName,
			string.format("ZONE BARRIER  •  ~%d+ STUDS/S TO BREAK", reqSpeedApprox),
			barrier.accentColor,
			6
		)
	end
end

-- Configure bright fiesta daylight lighting
Lighting.ClockTime = 14.5
Lighting.Brightness = 2.4
Lighting.Ambient = Color3.fromRGB(70, 82, 104)
Lighting.OutdoorAmbient = Color3.fromRGB(110, 125, 150)

-- Build world cleanly on server startup
local existingWorld = Workspace:FindFirstChild("ApexLaunchWorld")
if existingWorld then
	existingWorld:Destroy()
end

local worldRoot = Instance.new("Folder")
worldRoot.Name = "ApexLaunchWorld"
worldRoot.Parent = Workspace

buildPlaza(worldRoot)
buildUpgradePads(worldRoot)
buildFlightCorridor(worldRoot)
buildWorldEntities(worldRoot)
