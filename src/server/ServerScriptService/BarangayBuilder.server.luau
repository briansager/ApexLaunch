--!strict
--[=[
	BarangayBuilder.server.luau
	Procedurally builds the Living Barangay Fiesta Hub in Workspace.BarangayWorld:
	- Central Covered Basketball Court (painted concrete, crisp lines, keys, 3pt arcs,
	  twin hoops, steel truss pillars, open-air striped canopy roof, wooden bleachers)
	- Running shallow river with animated current foam, sloped concrete dyke,
	  arched Barangay Footbridge, and opposite-bank scenic lookout plaza
	- Classic Filipino barangay houses & bahay na bato-inspired homes, electric posts
	  with drooping wires & warm streetlamps, parked tricycles, and Fiesta Stage
	- Dense crisscrossing banderitas & animated celebrating classic blocky NPCs
	- Colorful Sari-Sari Store booth + 4 physical 3D minigame booths with glowing pads
	- Creates ReplicatedStorage.Remotes (AwardBarya, BuyItem, SyncData)
]=]

local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local GameConfig = require(ReplicatedStorage:WaitForChild("Config"):WaitForChild("GameConfig"))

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

local animatedNPCs: { AnimatedNPC } = {}
local animatedFoamStrips: { AnimatedFoam } = {}

local function makePart(props: {
	name: string,
	size: Vector3,
	cframe: CFrame,
	color: Color3,
	material: Enum.Material?,
	topStuds: boolean?,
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
	part.Material = props.material or Enum.Material.Plastic
	part.Transparency = props.transparency or 0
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
	heightPx: number?
)
	local billboard = Instance.new("BillboardGui")
	billboard.Name = "BoothSign"
	billboard.Size = UDim2.fromOffset(widthPx or 250, heightPx or 76)
	billboard.StudsOffset = Vector3.new(0, offsetY, 0)
	billboard.AlwaysOnTop = false
	billboard.MaxDistance = 160
	billboard.Parent = parent

	local card = Instance.new("Frame")
	card.Size = UDim2.fromScale(1, 1)
	card.BackgroundColor3 = accentColor
	card.BorderSizePixel = 0
	card.Parent = billboard

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 14)
	corner.Parent = card

	local stroke = Instance.new("UIStroke")
	stroke.Color = C.DarkOutline
	stroke.Thickness = 3
	stroke.Parent = card

	local title = Instance.new("TextLabel")
	title.BackgroundTransparency = 1
	title.Position = UDim2.new(0, 8, 0, 6)
	title.Size = UDim2.new(1, -16, 0, 36)
	title.Font = Enum.Font.FredokaOne
	title.Text = titleText
	title.TextColor3 = C.White
	title.TextStrokeColor3 = C.DarkOutline
	title.TextStrokeTransparency = 0
	title.TextScaled = true
	title.Parent = card

	local sub = Instance.new("TextLabel")
	sub.BackgroundTransparency = 1
	sub.Position = UDim2.new(0, 10, 0, 44)
	sub.Size = UDim2.new(1, -20, 0, 24)
	sub.Font = Enum.Font.Cartoon
	sub.Text = subText
	sub.TextColor3 = C.Cream
	sub.TextStrokeColor3 = C.DarkOutline
	sub.TextStrokeTransparency = 0.2
	sub.TextScaled = true
	sub.Parent = card
end

local function buildBanderitasString(parent: Instance, startPos: Vector3, endPos: Vector3, flagCount: number, sagAmount: number?)
	local dir = endPos - startPos
	local length = dir.Magnitude
	if length < 2 then
		return
	end

	local sagMax = sagAmount or 2.2
	local ropeSegments = math.max(3, math.floor(length / 10))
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
		flag.Size = Vector3.new(0.2, 2.0, 1.8)
		flag.Color = color
		flag.Material = Enum.Material.SmoothPlastic
		flag.Anchored = true
		flag.CanCollide = false
		flag.CFrame = CFrame.lookAt(pos, pos + dir.Unit) * CFrame.Angles(math.pi, 0, 0)
		flag.Parent = parent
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

local function createEntryPad(parent: Instance, name: string, pos: Vector3, color: Color3, labelTitle: string, labelSub: string): Part
	local pad = makePart({
		name = name,
		size = Vector3.new(9, 0.7, 9),
		cframe = CFrame.new(pos),
		color = color,
		material = Enum.Material.Neon,
		parent = parent,
	})

	makePart({
		name = name .. "_Inner",
		size = Vector3.new(7.4, 0.2, 7.4),
		cframe = CFrame.new(pos + Vector3.new(0, 0.36, 0)),
		color = C.Cream,
		material = Enum.Material.Plastic,
		topStuds = true,
		canCollide = false,
		parent = parent,
	})

	createSignBillboard(pad, labelTitle, labelSub, color, 6.2)
	return pad
end

-- ============================================================================
-- 1. CENTRAL COVERED BASKETBALL COURT (MAIN ARENA) & STREETS
-- ============================================================================
local function buildBasketballHoop(parent: Instance, basePos: Vector3, facingDirX: number)
	-- Steel stanchion post behind baseline
	local postX = basePos.X - facingDirX * 2.2
	makePart({
		name = "HoopPost",
		size = Vector3.new(1.1, 13.5, 1.1),
		cframe = CFrame.new(postX, 8.75, basePos.Z),
		color = C.CourtBlue,
		material = Enum.Material.Metal,
		parent = parent,
	})
	-- Support arm reaching forward to backboard
	makePart({
		name = "HoopArm",
		size = Vector3.new(2.8, 0.85, 0.85),
		cframe = CFrame.new(postX + facingDirX * 1.2, 13.6, basePos.Z),
		color = C.CourtBlue,
		material = Enum.Material.Metal,
		parent = parent,
	})
	-- Backboard (translucent white/glass look with crisp border)
	local boardX = basePos.X + facingDirX * 0.2
	makePart({
		name = "BackboardFrame",
		size = Vector3.new(0.35, 5.2, 7.8),
		cframe = CFrame.new(boardX, 14.0, basePos.Z),
		color = C.White,
		material = Enum.Material.SmoothPlastic,
		transparency = 0.2,
		parent = parent,
	})
	makePart({
		name = "BackboardShooterBox",
		size = Vector3.new(0.42, 2.0, 2.8),
		cframe = CFrame.new(boardX + facingDirX * 0.04, 13.2, basePos.Z),
		color = C.FiestaRed,
		material = Enum.Material.SmoothPlastic,
		canCollide = false,
		parent = parent,
	})
	-- Orange rim + white net collar
	local rimX = boardX + facingDirX * 1.5
	makePart({
		name = "HoopRim",
		size = Vector3.new(0.28, 2.5, 2.5),
		cframe = CFrame.new(rimX, 12.1, basePos.Z) * CFrame.Angles(0, 0, math.pi / 2),
		color = Color3.fromRGB(249, 115, 22),
		material = Enum.Material.Metal,
		shape = Enum.PartType.Cylinder,
		canCollide = false,
		parent = parent,
	})
	makePart({
		name = "HoopNet",
		size = Vector3.new(1.5, 1.9, 1.9),
		cframe = CFrame.new(rimX, 11.2, basePos.Z) * CFrame.Angles(0, 0, math.pi / 2),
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
		local z = centerPos.Z - facingDirZ * ((t - 1) * 2.1)
		-- Wooden plank bench
		makePart({
			name = "BleacherPlank_" .. tostring(t),
			size = Vector3.new(lengthX, 0.55, 1.9),
			cframe = CFrame.new(centerPos.X, y, z),
			color = if t % 2 == 1 then C.WarmWood else Color3.fromRGB(204, 146, 82),
			material = Enum.Material.WoodPlanks,
			parent = parent,
		})
		-- Painted steel riser supports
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

	-- Lush studded barangay ground (main south/central land up to the concrete dyke at Z = -78)
	makePart({
		name = "BarangayGrassBase",
		size = Vector3.new(230, 4, 186),
		cframe = CFrame.new(0, 0, 15),
		color = Color3.fromRGB(91, 189, 76),
		material = Enum.Material.Plastic,
		topStuds = true,
		parent = plazaFolder,
	})

	-- Perimeter barangay concrete roads around the court & leading to the footbridge
	local roadColor = Color3.fromRGB(168, 168, 164)
	-- North road along the dyke & Palo Sebo
	makePart({
		name = "BarangayRoadNorth",
		size = Vector3.new(176, 0.25, 11),
		cframe = CFrame.new(0, 2.02, -70),
		color = roadColor,
		material = Enum.Material.Concrete,
		parent = plazaFolder,
	})
	-- South road behind Hampas Palayok
	makePart({
		name = "BarangayRoadSouth",
		size = Vector3.new(164, 0.25, 10),
		cframe = CFrame.new(0, 2.02, 70),
		color = roadColor,
		material = Enum.Material.Concrete,
		parent = plazaFolder,
	})
	-- East & West side streets
	for _, xRoad in ipairs({ -80, 80 }) do
		makePart({
			name = "BarangayRoadSide",
			size = Vector3.new(10, 0.25, 148),
			cframe = CFrame.new(xRoad, 2.02, 0),
			color = roadColor,
			material = Enum.Material.Concrete,
			parent = plazaFolder,
		})
	end

	-- Outer concrete apron of the Covered Court (76 x 76)
	makePart({
		name = "CoveredCourtFloor",
		size = GameConfig.Environment.CourtOuterSize,
		cframe = CFrame.new(0, 2.0, 0),
		color = Color3.fromRGB(52, 134, 122), -- Classic Filipino barangay teal-green apron
		material = Enum.Material.Concrete,
		parent = plazaFolder,
	})

	-- Inner basketball playing floor (56 x 40 painted concrete)
	local playW = GameConfig.Environment.CourtPlaySize.X -- 56
	local playD = GameConfig.Environment.CourtPlaySize.Z -- 40
	makePart({
		name = "BasketballPlaySurface",
		size = Vector3.new(playW, 0.56, playD),
		cframe = CFrame.new(0, 2.03, 0),
		color = C.CourtConcrete,
		material = Enum.Material.Concrete,
		parent = plazaFolder,
	})

	-- Crisp white court boundary lines & half-court line
	local lineY = 2.32
	local lineThick = 0.45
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

	-- Center circle (blue outer ring, white trim, sunny gold center medallion)
	makePart({
		name = "CenterCircleOuter",
		size = Vector3.new(0.08, 15.2, 15.2),
		cframe = CFrame.new(0, 2.31, 0) * CFrame.Angles(0, 0, math.pi / 2),
		color = C.White,
		material = Enum.Material.SmoothPlastic,
		shape = Enum.PartType.Cylinder,
		canCollide = false,
		parent = plazaFolder,
	})
	makePart({
		name = "CenterCircleBlue",
		size = Vector3.new(0.10, 14.2, 14.2),
		cframe = CFrame.new(0, 2.315, 0) * CFrame.Angles(0, 0, math.pi / 2),
		color = C.CourtBlue,
		material = Enum.Material.SmoothPlastic,
		shape = Enum.PartType.Cylinder,
		canCollide = false,
		parent = plazaFolder,
	})
	makePart({
		name = "SunMedallion",
		size = Vector3.new(0.12, 8.2, 8.2),
		cframe = CFrame.new(0, 2.32, 0) * CFrame.Angles(0, 0, math.pi / 2),
		color = C.SunYellow,
		material = Enum.Material.SmoothPlastic,
		shape = Enum.PartType.Cylinder,
		canCollide = false,
		parent = plazaFolder,
	})

	-- Painted Keys (West = FiestaRed, East = CourtBlue) + Free-throw circles + 3-point arcs
	for _, side in ipairs({ -1, 1 }) do
		local keyColor = if side == -1 then C.FiestaRed else C.CourtBlue
		local keyCenterX = side * (playW * 0.5 - 5.5)
		makePart({
			name = "PaintedKey_" .. tostring(side),
			size = Vector3.new(11, 0.08, 12),
			cframe = CFrame.new(keyCenterX, 2.31, 0),
			color = keyColor,
			material = Enum.Material.SmoothPlastic,
			canCollide = false,
			parent = plazaFolder,
		})
		-- Free-throw circle
		local ftX = side * (playW * 0.5 - 11)
		makePart({
			name = "FreeThrowCircle_" .. tostring(side),
			size = Vector3.new(0.08, 10, 10),
			cframe = CFrame.new(ftX, 2.305, 0) * CFrame.Angles(0, 0, math.pi / 2),
			color = C.White,
			material = Enum.Material.SmoothPlastic,
			shape = Enum.PartType.Cylinder,
			canCollide = false,
			parent = plazaFolder,
		})
		makePart({
			name = "FreeThrowInner_" .. tostring(side),
			size = Vector3.new(0.09, 9.0, 9.0),
			cframe = CFrame.new(ftX, 2.308, 0) * CFrame.Angles(0, 0, math.pi / 2),
			color = C.CourtConcrete,
			material = Enum.Material.Concrete,
			shape = Enum.PartType.Cylinder,
			canCollide = false,
			parent = plazaFolder,
		})

		-- Segmented white 3-point arc
		local arcCenterX = side * (playW * 0.5 - 2.5)
		local arcRadius = 15.5
		local segs = 10
		for i = 0, segs - 1 do
			local a0 = math.rad(-75 + (150 * i / segs))
			local a1 = math.rad(-75 + (150 * (i + 1) / segs))
			local p0 = Vector3.new(arcCenterX - side * math.cos(a0) * arcRadius, lineY, math.sin(a0) * arcRadius)
			local p1 = Vector3.new(arcCenterX - side * math.cos(a1) * arcRadius, lineY, math.sin(a1) * arcRadius)
			local segLen = (p1 - p0).Magnitude
			makePart({
				name = "ThreePtArc",
				size = Vector3.new(0.4, 0.06, segLen + 0.15),
				cframe = CFrame.lookAt((p0 + p1) * 0.5, p1),
				color = C.White,
				material = Enum.Material.SmoothPlastic,
				canCollide = false,
				parent = plazaFolder,
			})
		end
	end

	-- Twin Basketball Hoops at opposite ends of the court
	buildBasketballHoop(plazaFolder, Vector3.new(-25.5, 2, 0), 1)
	buildBasketballHoop(plazaFolder, Vector3.new(25.5, 2, 0), -1)

	-- Wooden Bleachers along the court sidelines (leaving center aisles & Sari-Sari corner open)
	buildWoodenBleachers(plazaFolder, Vector3.new(-18, 2, 23.5), 18, -1)
	buildWoodenBleachers(plazaFolder, Vector3.new(18, 2, 23.5), 18, -1)
	buildWoodenBleachers(plazaFolder, Vector3.new(-18, 2, -23.5), 18, 1)

	-- Classic SpawnLocation safely centered on the court facing the games & fiesta stage
	local spawnLoc = Instance.new("SpawnLocation")
	spawnLoc.Name = "PlazaSpawn"
	spawnLoc.Size = Vector3.new(10, 0.5, 10)
	spawnLoc.CFrame = CFrame.lookAt(Vector3.new(0, 2.55, 0), Vector3.new(-24, 2.55, -24))
	spawnLoc.Color = C.FiestaRed
	spawnLoc.Material = Enum.Material.Plastic
	spawnLoc.TopSurface = Enum.SurfaceType.Studs
	spawnLoc.Anchored = true
	spawnLoc.Neutral = true
	spawnLoc.Duration = 0
	spawnLoc.Parent = plazaFolder

	-- Steel Truss Roof Pillars & High Open-Air Striped Fiesta Canopy Roof
	local pillarXs = { -30, -11, 11, 30 }
	local pillarZs = { -28.5, 28.5 }
	local pillarHeight = 22

	for _, px in ipairs(pillarXs) do
		for _, pz in ipairs(pillarZs) do
			-- Concrete pedestal base
			makePart({
				name = "TrussPedestal",
				size = Vector3.new(2.6, 2.2, 2.6),
				cframe = CFrame.new(px, 3.1, pz),
				color = C.DykeConcrete,
				material = Enum.Material.Concrete,
				parent = plazaFolder,
			})
			-- Steel truss column
			makePart({
				name = "SteelTrussPillar",
				size = Vector3.new(1.4, pillarHeight, 1.4),
				cframe = CFrame.new(px, 2.0 + pillarHeight * 0.5, pz),
				color = C.CourtBlue,
				material = Enum.Material.Metal,
				parent = plazaFolder,
			})
		end
		-- Cross-court overhead steel truss beam (North to South)
		makePart({
			name = "CrossTrussLower",
			size = Vector3.new(1.0, 1.0, 58),
			cframe = CFrame.new(px, 23.2, 0),
			color = C.CourtBlue,
			material = Enum.Material.Metal,
			canCollide = false,
			parent = plazaFolder,
		})
		-- Arched/pitched truss rafters
		makePart({
			name = "TrussRafterN",
			size = Vector3.new(0.85, 0.85, 31),
			cframe = CFrame.new(px, 25.4, -14.5) * CFrame.Angles(math.rad(-14), 0, 0),
			color = C.FiestaRed,
			material = Enum.Material.Metal,
			canCollide = false,
			parent = plazaFolder,
		})
		makePart({
			name = "TrussRafterS",
			size = Vector3.new(0.85, 0.85, 31),
			cframe = CFrame.new(px, 25.4, 14.5) * CFrame.Angles(math.rad(14), 0, 0),
			color = C.FiestaRed,
			material = Enum.Material.Metal,
			canCollide = false,
			parent = plazaFolder,
		})
	end

	-- Longitudinal side eaves & ridge beam
	for _, pz in ipairs(pillarZs) do
		makePart({
			name = "EaveBeam",
			size = Vector3.new(64, 1.1, 1.1),
			cframe = CFrame.new(0, 23.4, pz),
			color = C.CourtBlue,
			material = Enum.Material.Metal,
			canCollide = false,
			parent = plazaFolder,
		})
	end
	makePart({
		name = "RoofRidgeBeam",
		size = Vector3.new(66, 1.2, 1.2),
		cframe = CFrame.new(0, 29.0, 0),
		color = C.SunYellow,
		material = Enum.Material.Metal,
		canCollide = false,
		parent = plazaFolder,
	})

	-- High open-air translucent / striped fiesta canopy roof panels (bright & airy)
	local panelCount = 8
	local panelWidth = 64 / panelCount
	for i = 1, panelCount do
		local x = -32 + (i - 0.5) * panelWidth
		local isTranslucent = (i % 2 == 0)
		local panelColor = if isTranslucent
			then C.White
			elseif i % 4 == 1 then C.SkyBlue
			else C.SunYellow
		local panelTrans = if isTranslucent then 0.52 else 0.14

		makePart({
			name = "CanopyPanelN_" .. tostring(i),
			size = Vector3.new(panelWidth - 0.35, 0.35, 30.5),
			cframe = CFrame.new(x, 26.2, -14.5) * CFrame.Angles(math.rad(-14), 0, 0),
			color = panelColor,
			material = Enum.Material.SmoothPlastic,
			transparency = panelTrans,
			canCollide = false,
			parent = plazaFolder,
		})
		makePart({
			name = "CanopyPanelS_" .. tostring(i),
			size = Vector3.new(panelWidth - 0.35, 0.35, 30.5),
			cframe = CFrame.new(x, 26.2, 14.5) * CFrame.Angles(math.rad(14), 0, 0),
			color = panelColor,
			material = Enum.Material.SmoothPlastic,
			transparency = panelTrans,
			canCollide = false,
			parent = plazaFolder,
		})
	end

	-- Dense crisscrossing fiesta banderitas strung across the covered court roof trusses
	local trussY = 22.4
	buildBanderitasString(plazaFolder, Vector3.new(-30, trussY, -28.5), Vector3.new(30, trussY, 28.5), 18, 2.4)
	buildBanderitasString(plazaFolder, Vector3.new(30, trussY, -28.5), Vector3.new(-30, trussY, 28.5), 18, 2.4)
	buildBanderitasString(plazaFolder, Vector3.new(-30, trussY, -28.5), Vector3.new(30, trussY, -28.5), 14, 1.8)
	buildBanderitasString(plazaFolder, Vector3.new(-30, trussY, 28.5), Vector3.new(30, trussY, 28.5), 14, 1.8)
	buildBanderitasString(plazaFolder, Vector3.new(-11, trussY, -28.5), Vector3.new(-11, trussY, 28.5), 14, 2.0)
	buildBanderitasString(plazaFolder, Vector3.new(11, trussY, -28.5), Vector3.new(11, trussY, 28.5), 14, 2.0)
	buildBanderitasString(plazaFolder, Vector3.new(-30, trussY, 0), Vector3.new(30, trussY, 0), 16, 2.1)
end

-- ============================================================================
-- 2. RIVER, SLOPED CONCRETE DYKE, BARANGAY FOOTBRIDGE & LOOKOUT PLAZA
-- ============================================================================
local function buildRiverDykeAndFootbridge(root: Folder)
	local riverFolder = Instance.new("Folder")
	riverFolder.Name = "RiverAndBridge"
	riverFolder.Parent = root

	local dykeZ = GameConfig.Environment.DykeZ -- -78
	local riverZ = GameConfig.Environment.RiverCenterZ -- -98
	local riverW = GameConfig.Environment.RiverWidth -- 28
	local spanX = 250

	-- Sloped concrete dyke embankment on the barangay side (Z = -78 to -85)
	makePart({
		name = "ConcreteDykeSlope",
		size = Vector3.new(spanX, 1.6, 10.5),
		cframe = CFrame.new(0, -0.3, dykeZ - 3.6) * CFrame.Angles(math.rad(-28), 0, 0),
		color = C.DykeConcrete,
		material = Enum.Material.Concrete,
		parent = riverFolder,
	})
	-- Low concrete parapet ledge along the top of the dyke (with opening for footbridge at X = -7..+7)
	makePart({
		name = "DykeParapetWest",
		size = Vector3.new(112, 2.2, 1.5),
		cframe = CFrame.new(-63, 3.1, dykeZ),
		color = Color3.fromRGB(194, 190, 180),
		material = Enum.Material.Concrete,
		parent = riverFolder,
	})
	makePart({
		name = "DykeParapetEast",
		size = Vector3.new(112, 2.2, 1.5),
		cframe = CFrame.new(63, 3.1, dykeZ),
		color = Color3.fromRGB(194, 190, 180),
		material = Enum.Material.Concrete,
		parent = riverFolder,
	})
	-- Festive red/blue cap stripe along the parapet
	for _, xCenter in ipairs({ -63, 63 }) do
		makePart({
			name = "DykeParapetCap",
			size = Vector3.new(112, 0.35, 1.7),
			cframe = CFrame.new(xCenter, 4.3, dykeZ),
			color = C.SkyBlue,
			material = Enum.Material.SmoothPlastic,
			parent = riverFolder,
		})
	end

	-- Shallow riverbed & translucent running river water
	makePart({
		name = "RiverBed",
		size = Vector3.new(spanX + 10, 1.2, riverW + 10),
		cframe = CFrame.new(0, -4.4, riverZ),
		color = Color3.fromRGB(76, 98, 92),
		material = Enum.Material.Slate,
		parent = riverFolder,
	})
	makePart({
		name = "RiverWaterSurface",
		size = Vector3.new(spanX + 10, 0.9, riverW + 6),
		cframe = CFrame.new(0, -1.9, riverZ),
		color = C.RiverBlue,
		material = Enum.Material.Glass,
		transparency = 0.28,
		canCollide = false,
		parent = riverFolder,
	})
	-- Subtle glowing under-layer for lively tropical sunlight reflection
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

	-- Animated current foam strips drifting smoothly along the river
	for i = 1, 14 do
		local fx = -110 + (i - 1) * 16.5
		local fz = riverZ + ((i % 5) - 2) * 4.8
		local foam = makePart({
			name = "RiverFoam_" .. tostring(i),
			size = Vector3.new(7.5 + (i % 3) * 2.5, 0.12, 0.85),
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
			span = 220,
		})
	end

	-- Rocky banks along both edges of the river
	local rockColor = Color3.fromRGB(132, 130, 124)
	for i = -10, 10 do
		local rx = i * 11
		if math.abs(rx) > 9 then
			makePart({
				name = "BankRockSouth",
				size = Vector3.new(3.8 + (math.abs(i) % 3), 2.4, 3.2),
				cframe = CFrame.new(rx, -1.7, dykeZ - 7.5) * CFrame.Angles(0, i * 0.6, 0),
				color = rockColor,
				material = Enum.Material.Slate,
				parent = riverFolder,
			})
			makePart({
				name = "BankRockNorth",
				size = Vector3.new(4.2 + (math.abs(i) % 2), 2.8, 3.5),
				cframe = CFrame.new(rx + 2, -1.5, riverZ - riverW * 0.5 - 1.5) * CFrame.Angles(0, i * 0.9, 0),
				color = rockColor,
				material = Enum.Material.Slate,
				parent = riverFolder,
			})
		end
	end

	-- Opposite Bank & Scenic Lookout Plaza (Z = -112 to -142)
	makePart({
		name = "OppositeBankSlope",
		size = Vector3.new(spanX, 1.6, 9.5),
		cframe = CFrame.new(0, -0.3, -112.5) * CFrame.Angles(math.rad(28), 0, 0),
		color = Color3.fromRGB(116, 152, 86),
		material = Enum.Material.Plastic,
		topStuds = true,
		parent = riverFolder,
	})
	makePart({
		name = "OppositeBankGrass",
		size = Vector3.new(230, 4, 32),
		cframe = CFrame.new(0, 0, -130),
		color = Color3.fromRGB(91, 189, 76),
		material = Enum.Material.Plastic,
		topStuds = true,
		parent = riverFolder,
	})

	-- Mini Lookout Plaza on opposite bank
	local lookout = GameConfig.Environment.LookoutPos -- (0, 2, -124)
	makePart({
		name = "LookoutPlazaDeck",
		size = Vector3.new(32, 0.5, 18),
		cframe = CFrame.new(lookout.X, 2.05, lookout.Z),
		color = C.Cream,
		material = Enum.Material.Plastic,
		topStuds = true,
		parent = riverFolder,
	})
	-- Lookout fiesta banner arch & lantern posts
	for _, xOff in ipairs({ -11, 11 }) do
		makePart({
			name = "LookoutPost",
			size = Vector3.new(1.1, 13, 1.1),
			cframe = CFrame.new(lookout.X + xOff, 8.5, lookout.Z - 6),
			color = C.WarmWood,
			material = Enum.Material.Wood,
			parent = riverFolder,
		})
		makePart({
			name = "LookoutLantern",
			size = Vector3.new(2.2, 2.2, 2.2),
			cframe = CFrame.new(lookout.X + xOff, 15.6, lookout.Z - 6),
			color = C.SunYellow,
			material = Enum.Material.Neon,
			shape = Enum.PartType.Ball,
			canCollide = false,
			parent = riverFolder,
		})
	end
	local bannerBar = makePart({
		name = "LookoutBannerBar",
		size = Vector3.new(23, 1.0, 1.0),
		cframe = CFrame.new(lookout.X, 14.5, lookout.Z - 6),
		color = C.FiestaRed,
		material = Enum.Material.SmoothPlastic,
		canCollide = false,
		parent = riverFolder,
	})
	createSignBillboard(bannerBar, "BARANGAY LOOKOUT", "MABUHAY SA FIESTA!", C.SkyBlue, 2.6, 260, 74)
	buildBanderitasString(riverFolder, Vector3.new(-11, 14.2, lookout.Z - 6), Vector3.new(11, 14.2, lookout.Z - 6), 10, 1.6)

	-- Lookout park benches
	for _, xOff in ipairs({ -9, 9 }) do
		makePart({
			name = "LookoutBenchSeat",
			size = Vector3.new(7, 0.5, 2.2),
			cframe = CFrame.new(lookout.X + xOff, 3.6, lookout.Z - 2.5),
			color = C.WarmWood,
			material = Enum.Material.WoodPlanks,
			parent = riverFolder,
		})
		makePart({
			name = "LookoutBenchBack",
			size = Vector3.new(7, 1.8, 0.45),
			cframe = CFrame.new(lookout.X + xOff, 4.6, lookout.Z - 3.5),
			color = C.WarmWood,
			material = Enum.Material.WoodPlanks,
			parent = riverFolder,
		})
	end

	-- Arched / Raised Barangay Footbridge (X = 0, Z = -76 to -115)
	local bx = GameConfig.Environment.BridgeCenterX
	local deckWidth = 11
	local deckTopY = 6.0

	-- South & North walkable ramps
	makePart({
		name = "BridgeRampSouth",
		size = Vector3.new(deckWidth, 0.8, 12.6),
		cframe = CFrame.new(bx, 4.0, -82.2) * CFrame.Angles(math.rad(19), 0, 0),
		color = C.DykeConcrete,
		material = Enum.Material.Concrete,
		parent = riverFolder,
	})
	makePart({
		name = "BridgeCenterDeck",
		size = Vector3.new(deckWidth, 0.9, 17.5),
		cframe = CFrame.new(bx, deckTopY, -96.5),
		color = C.DykeConcrete,
		material = Enum.Material.Concrete,
		parent = riverFolder,
	})
	makePart({
		name = "BridgeRampNorth",
		size = Vector3.new(deckWidth, 0.8, 12.6),
		cframe = CFrame.new(bx, 4.0, -110.8) * CFrame.Angles(math.rad(-19), 0, 0),
		color = C.DykeConcrete,
		material = Enum.Material.Concrete,
		parent = riverFolder,
	})

	-- Bridge concrete piers in the river
	for _, pz in ipairs({ -88.5, -104.5 }) do
		for _, px in ipairs({ bx - 4.4, bx + 4.4 }) do
			makePart({
				name = "BridgePier",
				size = Vector3.new(1.8, 11, 1.8),
				cframe = CFrame.new(px, 0.8, pz),
				color = C.DykeConcrete,
				material = Enum.Material.Concrete,
				parent = riverFolder,
			})
		end
	end

	-- Painted steel railings, arch trusses, warm lanterns & overhead banderitas along the footbridge
	for _, side in ipairs({ -1, 1 }) do
		local rx = bx + side * (deckWidth * 0.5 - 0.35)
		-- Center span handrail
		makePart({
			name = "BridgeRailCenter",
			size = Vector3.new(0.4, 0.4, 17.5),
			cframe = CFrame.new(rx, deckTopY + 3.1, -96.5),
			color = C.FiestaRed,
			material = Enum.Material.Metal,
			parent = riverFolder,
		})
		makePart({
			name = "BridgeMidRailCenter",
			size = Vector3.new(0.28, 0.28, 17.5),
			cframe = CFrame.new(rx, deckTopY + 1.6, -96.5),
			color = C.CourtBlue,
			material = Enum.Material.Metal,
			parent = riverFolder,
		})
		-- Ramp handrails
		makePart({
			name = "BridgeRailSouth",
			size = Vector3.new(0.4, 0.4, 12.6),
			cframe = CFrame.new(rx, 7.0, -82.2) * CFrame.Angles(math.rad(19), 0, 0),
			color = C.FiestaRed,
			material = Enum.Material.Metal,
			parent = riverFolder,
		})
		makePart({
			name = "BridgeRailNorth",
			size = Vector3.new(0.4, 0.4, 12.6),
			cframe = CFrame.new(rx, 7.0, -110.8) * CFrame.Angles(math.rad(-19), 0, 0),
			color = C.FiestaRed,
			material = Enum.Material.Metal,
			parent = riverFolder,
		})

		-- Vertical posts + overhead arch lanterns
		for _, pz in ipairs({ -77, -88, -96.5, -105, -116 }) do
			local postBaseY = if math.abs(pz + 96.5) <= 9 then deckTopY else 2.2
			local postH = if math.abs(pz + 96.5) <= 9 then 10.5 else 11.5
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
				size = Vector3.new(1.5, 1.5, 1.5),
				cframe = CFrame.new(rx, postBaseY + postH + 0.8, pz),
				color = C.SunYellow,
				material = Enum.Material.Neon,
				shape = Enum.PartType.Ball,
				canCollide = false,
				parent = riverFolder,
			})
		end
	end

	-- Overhead bridge crossbars & crisscrossing banderitas
	for _, pz in ipairs({ -88, -96.5, -105 }) do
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
	buildBanderitasString(riverFolder, Vector3.new(bx - 5, 13.5, -77), Vector3.new(bx + 5, 16.0, -88), 7, 1.2)
	buildBanderitasString(riverFolder, Vector3.new(bx + 5, 13.5, -77), Vector3.new(bx - 5, 16.0, -88), 7, 1.2)
	buildBanderitasString(riverFolder, Vector3.new(bx - 5, 16.0, -88), Vector3.new(bx + 5, 16.0, -105), 9, 1.4)
	buildBanderitasString(riverFolder, Vector3.new(bx + 5, 16.0, -88), Vector3.new(bx - 5, 16.0, -105), 9, 1.4)
	buildBanderitasString(riverFolder, Vector3.new(bx - 5, 16.0, -105), Vector3.new(bx + 5, 13.5, -116), 7, 1.2)
	buildBanderitasString(riverFolder, Vector3.new(bx + 5, 16.0, -105), Vector3.new(bx - 5, 13.5, -116), 7, 1.2)
end

-- ============================================================================
-- 3. CLASSIC FILIPINO HOUSES, FIESTA STAGE, TRICYCLES & STREET DRESSING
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

	local width = if isBahayNaBato then 18 else 14
	local depth = if isBahayNaBato then 14 else 11
	local groundH = 8.5

	-- Ground floor (stone/concrete base for bahay na bato, painted concrete for barangay house)
	makePart({
		name = "GroundFloor",
		size = Vector3.new(width, groundH, depth),
		cframe = originCF * CFrame.new(0, groundH * 0.5, 0),
		color = if isBahayNaBato then Color3.fromRGB(210, 200, 184) else wallColor,
		material = if isBahayNaBato then Enum.Material.Cobblestone else Enum.Material.Plastic,
		topStuds = not isBahayNaBato,
		parent = houseFolder,
	})

	-- Front wooden door
	makePart({
		name = "FrontDoor",
		size = Vector3.new(3.4, 6.2, 0.5),
		cframe = originCF * CFrame.new(0, 3.1, -depth * 0.5 - 0.15),
		color = C.WarmWood,
		material = Enum.Material.WoodPlanks,
		parent = houseFolder,
	})

	-- Front porch deck + awning + potted plants
	makePart({
		name = "FrontPorch",
		size = Vector3.new(width * 0.72, 0.8, 3.8),
		cframe = originCF * CFrame.new(0, 0.4, -depth * 0.5 - 1.9),
		color = C.DykeConcrete,
		material = Enum.Material.Concrete,
		parent = houseFolder,
	})
	for _, px in ipairs({ -width * 0.3, width * 0.3 }) do
		-- Terracotta pot + leafy shrub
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

	-- Capiz-style window grids on ground floor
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
		-- Overhanging wooden second story (Volada) with capiz window row & balcony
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
		-- Capiz window band along front facade
		for _, wx in ipairs({ -6.0, -2.0, 2.0, 6.0 }) do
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
		-- Front balcony railing
		makePart({
			name = "BalconyRail",
			size = Vector3.new(10, 1.4, 0.4),
			cframe = originCF * CFrame.new(0, groundH + 1.2, -upperD * 0.5 - 1.2),
			color = C.WarmWood,
			material = Enum.Material.Wood,
			parent = houseFolder,
		})
		roofBaseY = groundH + upperH
	end

	-- Pitched corrugated roof (two sloped panels + ridge cap)
	local roofW = (if isBahayNaBato then width + 4.4 else width + 2.8)
	local roofSlopeD = (if isBahayNaBato then depth * 0.68 else depth * 0.66)
	makePart({
		name = "RoofFront",
		size = Vector3.new(roofW, 0.65, roofSlopeD),
		cframe = originCF * CFrame.new(0, roofBaseY + 2.1, -roofSlopeD * 0.42) * CFrame.Angles(math.rad(24), 0, 0),
		color = roofColor,
		material = Enum.Material.CorrugatedMetal,
		parent = houseFolder,
	})
	makePart({
		name = "RoofBack",
		size = Vector3.new(roofW, 0.65, roofSlopeD),
		cframe = originCF * CFrame.new(0, roofBaseY + 2.1, roofSlopeD * 0.42) * CFrame.Angles(math.rad(-24), 0, 0),
		color = roofColor,
		material = Enum.Material.CorrugatedMetal,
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
end

local function buildTricycle(parent: Instance, originCF: CFrame, paintColor: Color3)
	local trike = Instance.new("Folder")
	trike.Name = "BarangayTricycle"
	trike.Parent = parent

	-- Motorcycle body (left side)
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
		color = C.SunYellow,
		material = Enum.Material.Neon,
		canCollide = false,
		parent = trike,
	})

	-- Chunky painted sidecar cab (right side)
	makePart({
		name = "SidecarBase",
		size = Vector3.new(3.4, 2.2, 5.2),
		cframe = originCF * CFrame.new(0.8, 1.9, 0.2),
		color = paintColor,
		material = Enum.Material.Plastic,
		topStuds = true,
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
	-- Sidecar roof canopy & support rods
	makePart({
		name = "SidecarRoof",
		size = Vector3.new(5.6, 0.45, 5.8),
		cframe = originCF * CFrame.new(-0.3, 4.9, 0.1),
		color = C.SunYellow,
		material = Enum.Material.SmoothPlastic,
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

	-- 3 Wheels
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
	end
end

local function buildFiestaStage(root: Folder)
	local stageFolder = Instance.new("Folder")
	stageFolder.Name = "FiestaStage"
	stageFolder.Parent = root

	local pos = GameConfig.Environment.StagePos -- (-46, 2, -46)
	local stageCF = CFrame.lookAt(pos, Vector3.new(0, pos.Y, 0))

	-- Elevated stage platform
	makePart({
		name = "StageDeck",
		size = Vector3.new(24, 3.2, 13),
		cframe = stageCF * CFrame.new(0, 1.6, 0),
		color = C.WarmWood,
		material = Enum.Material.WoodPlanks,
		parent = stageFolder,
	})
	-- Festive front skirt
	makePart({
		name = "StageSkirt",
		size = Vector3.new(24.2, 2.8, 0.4),
		cframe = stageCF * CFrame.new(0, 1.4, -6.55),
		color = C.FiestaRed,
		material = Enum.Material.SmoothPlastic,
		parent = stageFolder,
	})
	-- Front access steps
	makePart({
		name = "StageStep1",
		size = Vector3.new(7, 1.0, 2.2),
		cframe = stageCF * CFrame.new(0, 0.5, -8.5),
		color = C.DykeConcrete,
		material = Enum.Material.Concrete,
		parent = stageFolder,
	})
	makePart({
		name = "StageStep2",
		size = Vector3.new(7, 2.0, 1.8),
		cframe = stageCF * CFrame.new(0, 1.0, -7.2),
		color = C.DykeConcrete,
		material = Enum.Material.Concrete,
		parent = stageFolder,
	})

	-- Colorful stage backdrop wall with "MALIGAYANG FIESTA!" SurfaceGui & BillboardGui
	local backdrop = makePart({
		name = "StageBackdrop",
		size = Vector3.new(22, 11, 1.2),
		cframe = stageCF * CFrame.new(0, 8.7, 5.4),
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

	createSignBillboard(backdrop, "MALIGAYANG FIESTA!", "LIVE BARANGAY STAGE!", C.FiestaRed, 7.6, 280, 78)

	-- Stage canopy posts & roof
	for _, sx in ipairs({ -10.5, 10.5 }) do
		makePart({
			name = "StagePost",
			size = Vector3.new(1.0, 12.5, 1.0),
			cframe = stageCF * CFrame.new(sx, 9.4, -5.2),
			color = C.SunYellow,
			material = Enum.Material.Metal,
			parent = stageFolder,
		})
	end
	makePart({
		name = "StageCanopy",
		size = Vector3.new(24, 0.6, 13.5),
		cframe = stageCF * CFrame.new(0, 15.6, 0.2) * CFrame.Angles(math.rad(-6), 0, 0),
		color = C.SunYellow,
		material = Enum.Material.SmoothPlastic,
		parent = stageFolder,
	})

	-- Twin Fiesta Speaker Stacks on left and right of stage
	for _, sx in ipairs({ -9.2, 9.2 }) do
		makePart({
			name = "SpeakerBox",
			size = Vector3.new(3.4, 5.4, 2.8),
			cframe = stageCF * CFrame.new(sx, 5.9, -2.5),
			color = C.DarkOutline,
			material = Enum.Material.SmoothPlastic,
			parent = stageFolder,
		})
		for _, coneY in ipairs({ 4.7, 7.1 }) do
			makePart({
				name = "SpeakerCone",
				size = Vector3.new(0.4, 2.1, 2.1),
				cframe = stageCF * CFrame.new(sx, coneY, -3.85) * CFrame.Angles(0, math.pi / 2, 0),
				color = C.SunYellow,
				material = Enum.Material.SmoothPlastic,
				shape = Enum.PartType.Cylinder,
				canCollide = false,
				parent = stageFolder,
			})
		end
	end

	-- Warm stage spotlights
	for _, lx in ipairs({ -7, 0, 7 }) do
		makePart({
			name = "StageLight",
			size = Vector3.new(1.4, 1.4, 1.4),
			cframe = stageCF * CFrame.new(lx, 14.8, -5.0),
			color = C.SunYellow,
			material = Enum.Material.Neon,
			shape = Enum.PartType.Ball,
			canCollide = false,
			parent = stageFolder,
		})
	end

	-- Banderitas draped across front of stage
	buildBanderitasString(
		stageFolder,
		(stageCF * CFrame.new(-10.5, 14.8, -5.2)).Position,
		(stageCF * CFrame.new(10.5, 14.8, -5.2)).Position,
		10,
		1.5
	)
end

local function buildNeighborhoodAndStreets(root: Folder)
	local streetFolder = Instance.new("Folder")
	streetFolder.Name = "BarangayStreets"
	streetFolder.Parent = root

	-- Classic Filipino Houses & Bahay na Bato homes lining the streets
	local houseSpecs: { { pos: Vector3, lookAt: Vector3, wall: Color3, roof: Color3, bahay: boolean } } = {
		-- Behind Sari-Sari Store / North-East street
		{ pos = Vector3.new(58, 2, -48), lookAt = Vector3.new(26, 2, -26), wall = Color3.fromRGB(255, 224, 150), roof = C.FiestaRed, bahay = true },
		{ pos = Vector3.new(86, 2, -44), lookAt = Vector3.new(56, 2, -24), wall = Color3.fromRGB(165, 224, 245), roof = C.CourtBlue, bahay = false },
		-- East & West flanks (clear of Tumbang Preso & Luksong Tinik lanes)
		{ pos = Vector3.new(96, 2, -24), lookAt = Vector3.new(60, 2, -24), wall = Color3.fromRGB(255, 192, 174), roof = Color3.fromRGB(160, 62, 52), bahay = false },
		{ pos = Vector3.new(96, 2, 28), lookAt = Vector3.new(60, 2, 28), wall = Color3.fromRGB(186, 236, 186), roof = C.CourtBlue, bahay = true },
		{ pos = Vector3.new(-96, 2, -28), lookAt = Vector3.new(-60, 2, -28), wall = Color3.fromRGB(248, 214, 158), roof = C.FiestaRed, bahay = true },
		{ pos = Vector3.new(-96, 2, 28), lookAt = Vector3.new(-60, 2, 28), wall = Color3.fromRGB(178, 220, 250), roof = Color3.fromRGB(164, 68, 56), bahay = false },
		-- South-West & South-East streets around Hampas Palayok
		{ pos = Vector3.new(-52, 2, 48), lookAt = Vector3.new(-20, 2, 20), wall = Color3.fromRGB(255, 234, 166), roof = C.FiestaRed, bahay = true },
		{ pos = Vector3.new(-74, 2, 54), lookAt = Vector3.new(-50, 2, 34), wall = Color3.fromRGB(184, 234, 200), roof = C.CourtBlue, bahay = false },
		{ pos = Vector3.new(52, 2, 48), lookAt = Vector3.new(20, 2, 20), wall = Color3.fromRGB(255, 202, 186), roof = C.CourtBlue, bahay = true },
		{ pos = Vector3.new(74, 2, 54), lookAt = Vector3.new(50, 2, 34), wall = Color3.fromRGB(172, 222, 248), roof = C.FiestaRed, bahay = false },
	}

	for _, spec in ipairs(houseSpecs) do
		local cf = CFrame.lookAt(spec.pos, spec.lookAt)
		buildFilipinoHouse(streetFolder, cf, spec.wall, spec.roof, spec.bahay)
	end

	-- 3 Parked Stylized Barangay Tricycles
	buildTricycle(streetFolder, CFrame.new(43, 2, -20) * CFrame.Angles(0, math.rad(-25), 0), C.FiestaRed)
	buildTricycle(streetFolder, CFrame.new(-38, 2, 38) * CFrame.Angles(0, math.rad(42), 0), C.SkyBlue)
	buildTricycle(streetFolder, CFrame.new(38, 2, 38) * CFrame.Angles(0, math.rad(-48), 0), C.LeafGreen)

	-- Street Electric Posts with Cross-arms, Warm Lanterns, Drooping Wires & Street Banderitas
	local polePositions = {
		Vector3.new(-74, 2, -64),
		Vector3.new(-32, 2, -64),
		Vector3.new(32, 2, -64),
		Vector3.new(74, 2, -64),
		Vector3.new(74, 2, 64),
		Vector3.new(32, 2, 64),
		Vector3.new(-32, 2, 64),
		Vector3.new(-74, 2, 64),
	}

	local poleHeight = 20
	for i, basePos in ipairs(polePositions) do
		-- Concrete/wood electric post
		makePart({
			name = "ElectricPost_" .. tostring(i),
			size = Vector3.new(poleHeight, 1.2, 1.2),
			cframe = CFrame.new(basePos + Vector3.new(0, poleHeight * 0.5, 0)) * CFrame.Angles(0, 0, math.pi / 2),
			color = C.WarmWood,
			material = Enum.Material.Wood,
			shape = Enum.PartType.Cylinder,
			parent = streetFolder,
		})
		-- Top cross-arm
		makePart({
			name = "PostCrossArm_" .. tostring(i),
			size = Vector3.new(4.2, 0.5, 0.5),
			cframe = CFrame.new(basePos + Vector3.new(0, poleHeight - 1.2, 0)),
			color = C.DarkOutline,
			material = Enum.Material.Metal,
			canCollide = false,
			parent = streetFolder,
		})
		-- Warm glowing streetlamp lantern
		local lamp = makePart({
			name = "StreetLantern_" .. tostring(i),
			size = Vector3.new(2.2, 2.2, 2.2),
			cframe = CFrame.new(basePos + Vector3.new(0, poleHeight + 1.0, 0)),
			color = C.SunYellow,
			material = Enum.Material.Neon,
			shape = Enum.PartType.Ball,
			canCollide = false,
			parent = streetFolder,
		})
		local light = Instance.new("PointLight")
		light.Color = Color3.fromRGB(255, 224, 150)
		light.Brightness = 0.85
		light.Range = 28
		light.Parent = lamp
	end

	-- Drooping power wires & festive banderitas between adjacent street poles
	for i = 1, #polePositions do
		local nextIdx = (i % #polePositions) + 1
		local pA = polePositions[i] + Vector3.new(0, poleHeight - 1.2, 0)
		local pB = polePositions[nextIdx] + Vector3.new(0, poleHeight - 1.2, 0)
		buildDroopingWire(streetFolder, pA, pB, 3.0)
		buildDroopingWire(streetFolder, pA - Vector3.new(0, 0.8, 0), pB - Vector3.new(0, 0.8, 0), 3.6)

		-- String vibrant banderitas along the north & south barangay avenues
		if i == 1 or i == 2 or i == 3 or i == 5 or i == 6 or i == 7 then
			buildBanderitasString(streetFolder, pA - Vector3.new(0, 1.5, 0), pB - Vector3.new(0, 1.5, 0), 12, 2.8)
		end
	end

	-- Extra festive banderitas connecting court corners to the Fiesta Stage & Sari-Sari Store
	buildBanderitasString(streetFolder, Vector3.new(-30, 22, -28.5), Vector3.new(-32, 18.5, -64), 10, 2.0)
	buildBanderitasString(streetFolder, Vector3.new(30, 22, -28.5), Vector3.new(32, 18.5, -64), 10, 2.0)
	buildBanderitasString(streetFolder, Vector3.new(-30, 22, 28.5), Vector3.new(-32, 18.5, 64), 10, 2.0)
	buildBanderitasString(streetFolder, Vector3.new(30, 22, 28.5), Vector3.new(32, 18.5, 64), 10, 2.0)
end

-- ============================================================================
-- 4. ANIMATED CELEBRATING CLASSIC ROBLOX FIESTA NPCs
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
		hopHeight = 0.55 + (phase % 0.45),
		waveSpeed = 5.2 + (phase % 1.8),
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

	local specs = {
		-- 3 cheering on the wooden bleachers
		{ name = "BleacherFan_1", pos = Vector3.new(-22, 3.7, 23.5), look = Vector3.new(0, 3.7, 0), shirt = C.FiestaRed, pants = jeansBlue, skin = skinWarm, hat = C.SunYellow },
		{ name = "BleacherFan_2", pos = Vector3.new(-14, 5.15, 25.6), look = Vector3.new(0, 5.15, 0), shirt = C.SkyBlue, pants = darkShorts, skin = skinTan, hat = nil },
		{ name = "BleacherFan_3", pos = Vector3.new(18, 3.7, 23.5), look = Vector3.new(0, 3.7, 0), shirt = C.SunYellow, pants = jeansBlue, skin = skinWarm, hat = C.FiestaRed },
		-- 2 hanging out near the Sari-Sari Store
		{ name = "StoreTindera", pos = Vector3.new(33.5, 2.0, -33.5), look = Vector3.new(24, 2.0, -24), shirt = C.LeafGreen, pants = darkShorts, skin = skinTan, hat = C.SunYellow },
		{ name = "StoreTambay", pos = Vector3.new(29.5, 2.0, -22.5), look = Vector3.new(34, 2.0, -34), shirt = C.SkyBlue, pants = jeansBlue, skin = skinWarm, hat = nil },
		-- 3 celebrating by the Fiesta Stage
		{ name = "StageHost", pos = Vector3.new(-46, 5.2, -46), look = Vector3.new(0, 5.2, 0), shirt = C.SunYellow, pants = darkShorts, skin = skinWarm, hat = C.FiestaRed },
		{ name = "StageCheer_1", pos = Vector3.new(-35, 2.0, -38), look = Vector3.new(-46, 2.0, -46), shirt = C.FiestaRed, pants = jeansBlue, skin = skinTan, hat = nil },
		{ name = "StageCheer_2", pos = Vector3.new(-39, 2.0, -34), look = Vector3.new(-46, 2.0, -46), shirt = C.LeafGreen, pants = darkShorts, skin = skinWarm, hat = C.SkyBlue },
		-- 2 sightseeing & waving on the Barangay Footbridge and Lookout Plaza
		{ name = "BridgeSightseer", pos = Vector3.new(3.5, 6.45, -96.5), look = Vector3.new(-20, 6.45, -96.5), shirt = C.SkyBlue, pants = jeansBlue, skin = skinTan, hat = C.SunYellow },
		{ name = "LookoutGreeter", pos = Vector3.new(5.5, 2.3, -123), look = Vector3.new(0, 2.3, -110), shirt = C.FiestaRed, pants = darkShorts, skin = skinWarm, hat = C.SunYellow },
	}

	for i, s in ipairs(specs) do
		createCelebratingNPC(npcFolder, s.name, s.pos, s.look, s.shirt, s.pants, s.skin, s.hat, i * 0.9)
	end
end

-- ============================================================================
-- 5. SARI-SARI STORE & 4 MINIGAME BOOTHS (EXACT CONTROLLER ALIGNMENT)
-- ============================================================================
local function buildSariSariStore(root: Folder)
	local shopFolder = Instance.new("Folder")
	shopFolder.Name = "SariSariStore"
	shopFolder.Parent = root

	local basePos = GameConfig.Plaza.ShopBoothPos
	local lookCF = CFrame.lookAt(basePos, Vector3.new(0, basePos.Y, 0))

	makePart({
		name = "StoreBase",
		size = Vector3.new(14, 4.5, 8),
		cframe = lookCF * CFrame.new(0, 2.25, 0),
		color = C.Cream,
		material = Enum.Material.Plastic,
		topStuds = true,
		parent = shopFolder,
	})
	makePart({
		name = "StoreBackWall",
		size = Vector3.new(14, 10, 1.2),
		cframe = lookCF * CFrame.new(0, 5, 3.6),
		color = C.WarmWood,
		material = Enum.Material.WoodPlanks,
		parent = shopFolder,
	})
	for _, xOff in ipairs({ -6.4, 6.4 }) do
		makePart({
			name = "StorePost",
			size = Vector3.new(1, 10, 1),
			cframe = lookCF * CFrame.new(xOff, 5, -3.4),
			color = C.WarmWood,
			material = Enum.Material.Wood,
			parent = shopFolder,
		})
	end
	for i = 1, 5 do
		local xOff = -5.6 + (i - 1) * 2.8
		local stripeColor = if i % 2 == 1 then C.FiestaRed else C.SunYellow
		makePart({
			name = "AwningStripe_" .. tostring(i),
			size = Vector3.new(2.8, 0.7, 10.5),
			cframe = lookCF * CFrame.new(xOff, 10.2, -0.4) * CFrame.Angles(math.rad(12), 0, 0),
			color = stripeColor,
			material = Enum.Material.SmoothPlastic,
			parent = shopFolder,
		})
	end
	for i, jarColor in ipairs({ C.FiestaRed, C.SkyBlue, C.LeafGreen, C.SunYellow }) do
		makePart({
			name = "Garapon_" .. tostring(i),
			size = Vector3.new(1.8, 1.3, 1.3),
			cframe = lookCF * CFrame.new(-3.6 + (i - 1) * 2.4, 5.4, -2.2) * CFrame.Angles(0, 0, math.pi / 2),
			color = jarColor,
			material = Enum.Material.Neon,
			shape = Enum.PartType.Cylinder,
			canCollide = false,
			parent = shopFolder,
		})
	end

	-- Mini banderitas across the Sari-Sari Store awning
	buildBanderitasString(
		shopFolder,
		(lookCF * CFrame.new(-6.8, 9.6, -4.6)).Position,
		(lookCF * CFrame.new(6.8, 9.6, -4.6)).Position,
		7,
		0.9
	)

	local pad = createEntryPad(
		shopFolder,
		"ShopPad",
		GameConfig.Plaza.ShopPadPos,
		C.SunYellow,
		"SARI-SARI STORE",
		"TRAILS, HATS & BOOSTS!"
	)
	pad:SetAttribute("PadType", "Shop")
end

local function buildPaloSeboBooth(root: Folder)
	local folder = Instance.new("Folder")
	folder.Name = "PaloSebo"
	folder.Parent = root

	local def = GameConfig.Minigames.PaloSebo
	local geo = GameConfig.ZoneGeometry.PaloSebo
	local base = geo.PoleBasePos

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

	makePart({
		name = "BambooPole",
		size = Vector3.new(geo.PoleHeight, geo.PoleRadius * 2, geo.PoleRadius * 2),
		cframe = CFrame.new(base + Vector3.new(0, geo.PoleHeight * 0.5, 0)) * CFrame.Angles(0, 0, math.pi / 2),
		color = C.Bamboo,
		material = Enum.Material.SmoothPlastic,
		shape = Enum.PartType.Cylinder,
		parent = folder,
	})

	for h = 5, geo.PoleHeight - 2, 5 do
		makePart({
			name = "BambooRing_" .. tostring(h),
			size = Vector3.new(0.45, geo.PoleRadius * 2.25, geo.PoleRadius * 2.25),
			cframe = CFrame.new(base + Vector3.new(0, h, 0)) * CFrame.Angles(0, 0, math.pi / 2),
			color = Color3.fromRGB(122, 148, 52),
			material = Enum.Material.SmoothPlastic,
			shape = Enum.PartType.Cylinder,
			canCollide = false,
			parent = folder,
		})
	end

	local topPos = base + Vector3.new(0, geo.PoleHeight, 0)
	makePart({
		name = "PrizeStar",
		size = Vector3.new(2.6, 2.6, 2.6),
		cframe = CFrame.new(topPos + Vector3.new(0, 1.3, 0)),
		color = C.SunYellow,
		material = Enum.Material.Neon,
		shape = Enum.PartType.Ball,
		canCollide = false,
		parent = folder,
	})
	makePart({
		name = "PrizeFlag",
		size = Vector3.new(4.8, 2.8, 0.3),
		cframe = CFrame.new(topPos + Vector3.new(2.6, -1.2, 0)),
		color = C.FiestaRed,
		material = Enum.Material.Neon,
		canCollide = false,
		parent = folder,
	})

	local pad = createEntryPad(folder, "EntryPad", def.entryPadPos, def.accentColor, def.title, "STEP TO CLIMB!")
	pad:SetAttribute("MinigameId", def.id)
end

local function buildTumbangPresoBooth(root: Folder)
	local folder = Instance.new("Folder")
	folder.Name = "TumbangPreso"
	folder.Parent = root

	local def = GameConfig.Minigames.TumbangPreso
	local geo = GameConfig.ZoneGeometry.TumbangPreso

	makePart({
		name = "LaneDeck",
		size = Vector3.new(38, 0.4, 22),
		cframe = CFrame.new(56, 2.05, 0),
		color = Color3.fromRGB(230, 222, 200),
		material = Enum.Material.Plastic,
		topStuds = true,
		parent = folder,
	})

	makePart({
		name = "ThrowLine",
		size = Vector3.new(0.8, 0.48, 18),
		cframe = CFrame.new(geo.ThrowLineX, 2.08, 0),
		color = C.White,
		material = Enum.Material.Neon,
		canCollide = false,
		parent = folder,
	})

	makePart({
		name = "TargetCircle",
		size = Vector3.new(0.5, 8, 8),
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
		size = Vector3.new(1.5, 8, 22),
		cframe = CFrame.new(75, 6, 0),
		color = C.WarmWood,
		material = Enum.Material.WoodPlanks,
		parent = folder,
	})

	local pad = createEntryPad(folder, "EntryPad", def.entryPadPos, def.accentColor, def.title, "STEP TO THROW!")
	pad:SetAttribute("MinigameId", def.id)
end

local function buildLuksongTinikBooth(root: Folder)
	local folder = Instance.new("Folder")
	folder.Name = "LuksongTinik"
	folder.Parent = root

	local def = GameConfig.Minigames.LuksongTinik
	local geo = GameConfig.ZoneGeometry.LuksongTinik

	makePart({
		name = "JumpLane",
		size = Vector3.new(38, 0.4, 16),
		cframe = CFrame.new(-56, 2.05, 0),
		color = Color3.fromRGB(220, 245, 224),
		material = Enum.Material.Plastic,
		topStuds = true,
		parent = folder,
	})

	makePart({
		name = "TakeoffZone",
		size = Vector3.new(5.5, 0.48, 12),
		cframe = CFrame.new(geo.BarX + 5.5, 2.08, 0),
		color = C.SunYellow,
		material = Enum.Material.Neon,
		canCollide = false,
		parent = folder,
	})

	for _, zOff in ipairs({ -6.5, 6.5 }) do
		makePart({
			name = "HurdlePost",
			size = Vector3.new(14, 1.1, 1.1),
			cframe = CFrame.new(geo.BarX, 9, zOff) * CFrame.Angles(0, 0, math.pi / 2),
			color = C.WarmWood,
			material = Enum.Material.Wood,
			shape = Enum.PartType.Cylinder,
			parent = folder,
		})
	end

	makePart({
		name = "JumpBar",
		size = Vector3.new(1.0, 1.0, 12.6),
		cframe = CFrame.new(geo.BarX, 2 + geo.BaseBarHeight, 0),
		color = C.LeafGreen,
		material = Enum.Material.Neon,
		canCollide = false,
		parent = folder,
	})

	local pad = createEntryPad(folder, "EntryPad", def.entryPadPos, def.accentColor, def.title, "STEP TO JUMP!")
	pad:SetAttribute("MinigameId", def.id)
end

local function buildHampasPalayokBooth(root: Folder)
	local folder = Instance.new("Folder")
	folder.Name = "HampasPalayok"
	folder.Parent = root

	local def = GameConfig.Minigames.HampasPalayok
	local geo = GameConfig.ZoneGeometry.HampasPalayok
	local center = geo.ArchCenterPos

	makePart({
		name = "PalayokMat",
		size = Vector3.new(0.5, 24, 24),
		cframe = CFrame.new(center + Vector3.new(0, 0.2, 0)) * CFrame.Angles(0, 0, math.pi / 2),
		color = C.Cream,
		material = Enum.Material.Plastic,
		shape = Enum.PartType.Cylinder,
		parent = folder,
	})

	for _, xOff in ipairs({ -9, 9 }) do
		makePart({
			name = "ArchPost",
			size = Vector3.new(geo.ArchHeight, 1.4, 1.4),
			cframe = CFrame.new(center + Vector3.new(xOff, geo.ArchHeight * 0.5, 0)) * CFrame.Angles(0, 0, math.pi / 2),
			color = C.WarmWood,
			material = Enum.Material.Wood,
			shape = Enum.PartType.Cylinder,
			parent = folder,
		})
	end
	makePart({
		name = "ArchCrossbar",
		size = Vector3.new(20, 1.5, 1.5),
		cframe = CFrame.new(center + Vector3.new(0, geo.ArchHeight, 0)),
		color = C.WarmWood,
		material = Enum.Material.Wood,
		parent = folder,
	})

	makePart({
		name = "CenterMarker",
		size = Vector3.new(1.4, 1.4, 1.4),
		cframe = CFrame.new(center + Vector3.new(0, geo.ArchHeight - geo.RopeLength, -2.5)),
		color = C.SunYellow,
		material = Enum.Material.Neon,
		shape = Enum.PartType.Ball,
		canCollide = false,
		parent = folder,
	})

	makePart({
		name = "PalayokRope",
		size = Vector3.new(0.3, geo.RopeLength, 0.3),
		cframe = CFrame.new(center + Vector3.new(0, geo.ArchHeight - geo.RopeLength * 0.5, 0)),
		color = C.Cream,
		material = Enum.Material.SmoothPlastic,
		canCollide = false,
		parent = folder,
	})
	makePart({
		name = "PalayokPot",
		size = Vector3.new(geo.PotRadius * 2, geo.PotRadius * 2, geo.PotRadius * 2),
		cframe = CFrame.new(center + Vector3.new(0, geo.ArchHeight - geo.RopeLength, 0)),
		color = Color3.fromRGB(194, 96, 46),
		material = Enum.Material.SmoothPlastic,
		shape = Enum.PartType.Ball,
		canCollide = false,
		parent = folder,
	})

	local pad = createEntryPad(folder, "EntryPad", def.entryPadPos, def.accentColor, def.title, "STEP TO SWING!")
	pad:SetAttribute("MinigameId", def.id)
end

-- ============================================================================
-- 6. REMOTES, LIGHTING, BUILD & LIGHTWEIGHT AMBIENT ANIMATION LOOP
-- ============================================================================
local function ensureRemotes()
	local existing = ReplicatedStorage:FindFirstChild("Remotes")
	if existing then
		existing:Destroy()
	end

	local remotes = Instance.new("Folder")
	remotes.Name = "Remotes"
	remotes.Parent = ReplicatedStorage

	local awardBarya = Instance.new("RemoteEvent")
	awardBarya.Name = "AwardBarya"
	awardBarya.Parent = remotes

	local buyItem = Instance.new("RemoteFunction")
	buyItem.Name = "BuyItem"
	buyItem.Parent = remotes

	local syncData = Instance.new("RemoteEvent")
	syncData.Name = "SyncData"
	syncData.Parent = remotes
end

-- Classic bright sunny Roblox lighting
Lighting.ClockTime = 13.5
Lighting.Brightness = 2.6
Lighting.Ambient = Color3.fromRGB(120, 128, 138)
Lighting.OutdoorAmbient = Color3.fromRGB(150, 160, 172)

-- Remove any previous worlds cleanly
for _, oldName in ipairs({ "BarangayWorld", "ApexLaunchWorld" }) do
	local old = Workspace:FindFirstChild(oldName)
	if old then
		old:Destroy()
	end
end

ensureRemotes()

local worldRoot = Instance.new("Folder")
worldRoot.Name = "BarangayWorld"
worldRoot.Parent = Workspace

buildCoveredCourtAndGround(worldRoot)
buildRiverDykeAndFootbridge(worldRoot)
buildFiestaStage(worldRoot)
buildNeighborhoodAndStreets(worldRoot)
buildCelebratingNPCs(worldRoot)
buildSariSariStore(worldRoot)
buildPaloSeboBooth(worldRoot)
buildTumbangPresoBooth(worldRoot)
buildLuksongTinikBooth(worldRoot)
buildHampasPalayokBooth(worldRoot)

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

	-- Animate cheering fiesta NPCs (hopping + waving arms)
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

	-- Gently drift river current foam strips
	for _, foam in ipairs(animatedFoamStrips) do
		local x = ((foam.baseX + animClock * foam.speed + foam.span * 0.5) % foam.span) - foam.span * 0.5
		foam.part.CFrame = CFrame.new(x, foam.y, foam.z)
	end
end)
