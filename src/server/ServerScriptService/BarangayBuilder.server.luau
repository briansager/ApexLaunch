--!strict
--[=[
	BarangayBuilder.server.luau
	Procedurally builds the classic, sunny 3D Barangay Fiesta Hub in Workspace.BarangayWorld:
	- Studded grass island & covered court plaza with SpawnLocation
	- Crisscrossing overhead banderitas flags on bamboo poles
	- Colorful Sari-Sari Store booth with glowing Shop Pad
	- 4 physical 3D minigame booths (Palo Sebo, Tumbang Preso, Luksong Tinik, Hampas Palayok)
	  with chunky FredokaOne BillboardGui signs and glowing Entry Pads
	- Creates ReplicatedStorage.Remotes (AwardBarya, BuyItem, SyncData)
]=]

local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local GameConfig = require(ReplicatedStorage:WaitForChild("Config"):WaitForChild("GameConfig"))

local BANDERITAS_COLORS = {
	GameConfig.Colors.FiestaRed,
	GameConfig.Colors.SunYellow,
	GameConfig.Colors.SkyBlue,
	GameConfig.Colors.LeafGreen,
	GameConfig.Colors.White,
}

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

local function createSignBillboard(parent: BasePart, titleText: string, subText: string, accentColor: Color3, offsetY: number)
	local billboard = Instance.new("BillboardGui")
	billboard.Name = "BoothSign"
	billboard.Size = UDim2.fromOffset(250, 76)
	billboard.StudsOffset = Vector3.new(0, offsetY, 0)
	billboard.AlwaysOnTop = false
	billboard.MaxDistance = 140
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
	stroke.Color = GameConfig.Colors.DarkOutline
	stroke.Thickness = 3
	stroke.Parent = card

	local title = Instance.new("TextLabel")
	title.BackgroundTransparency = 1
	title.Position = UDim2.new(0, 8, 0, 6)
	title.Size = UDim2.new(1, -16, 0, 36)
	title.Font = Enum.Font.FredokaOne
	title.Text = titleText
	title.TextColor3 = GameConfig.Colors.White
	title.TextStrokeColor3 = GameConfig.Colors.DarkOutline
	title.TextStrokeTransparency = 0
	title.TextScaled = true
	title.Parent = card

	local sub = Instance.new("TextLabel")
	sub.BackgroundTransparency = 1
	sub.Position = UDim2.new(0, 10, 0, 44)
	sub.Size = UDim2.new(1, -20, 0, 24)
	sub.Font = Enum.Font.Cartoon
	sub.Text = subText
	sub.TextColor3 = GameConfig.Colors.Cream
	sub.TextStrokeColor3 = GameConfig.Colors.DarkOutline
	sub.TextStrokeTransparency = 0.2
	sub.TextScaled = true
	sub.Parent = card
end

local function buildBanderitasString(parent: Instance, startPos: Vector3, endPos: Vector3, flagCount: number)
	local dir = endPos - startPos
	local length = dir.Magnitude
	if length < 2 then
		return
	end

	makePart({
		name = "Rope",
		size = Vector3.new(0.16, 0.16, length),
		cframe = CFrame.lookAt((startPos + endPos) * 0.5, endPos),
		color = GameConfig.Colors.Cream,
		material = Enum.Material.SmoothPlastic,
		canCollide = false,
		parent = parent,
	})

	for i = 1, flagCount do
		local t = i / (flagCount + 1)
		local sag = math.sin(t * math.pi) * 2.8
		local pos = startPos:Lerp(endPos, t) - Vector3.new(0, sag + 1.0, 0)
		local color = BANDERITAS_COLORS[((i - 1) % #BANDERITAS_COLORS) + 1]

		local flag = Instance.new("WedgePart")
		flag.Name = "Flag_" .. tostring(i)
		flag.Size = Vector3.new(0.22, 2.2, 2.0)
		flag.Color = color
		flag.Material = Enum.Material.SmoothPlastic
		flag.Anchored = true
		flag.CanCollide = false
		flag.CFrame = CFrame.lookAt(pos, pos + dir.Unit) * CFrame.Angles(math.pi, 0, 0)
		flag.Parent = parent
	end
end

local function createEntryPad(parent: Instance, name: string, pos: Vector3, color: Color3, labelTitle: string, labelSub: string): Part
	-- Outer glowing rim
	local pad = makePart({
		name = name,
		size = Vector3.new(9, 0.7, 9),
		cframe = CFrame.new(pos),
		color = color,
		material = Enum.Material.Neon,
		parent = parent,
	})

	-- Inner cream tile
	makePart({
		name = name .. "_Inner",
		size = Vector3.new(7.4, 0.2, 7.4),
		cframe = CFrame.new(pos + Vector3.new(0, 0.36, 0)),
		color = GameConfig.Colors.Cream,
		material = Enum.Material.Plastic,
		topStuds = true,
		canCollide = false,
		parent = parent,
	})

	createSignBillboard(pad, labelTitle, labelSub, color, 6.2)
	return pad
end

local function buildPlazaAndBanderitas(root: Folder)
	local plazaFolder = Instance.new("Folder")
	plazaFolder.Name = "Plaza"
	plazaFolder.Parent = root

	-- Lush studded grass base island
	makePart({
		name = "BarangayGrassBase",
		size = Vector3.new(172, 4, 172),
		cframe = CFrame.new(0, 0, 0),
		color = Color3.fromRGB(91, 189, 76),
		material = Enum.Material.Plastic,
		topStuds = true,
		parent = plazaFolder,
	})

	-- Warm cream covered court plaza floor
	makePart({
		name = "CoveredCourtFloor",
		size = Vector3.new(76, 0.5, 76),
		cframe = CFrame.new(0, 2.0, 0),
		color = GameConfig.Colors.Cream,
		material = Enum.Material.Plastic,
		topStuds = true,
		parent = plazaFolder,
	})

	-- Playful court border stripes
	local borderSize = 76
	makePart({
		name = "CourtBorderN",
		size = Vector3.new(borderSize, 0.55, 2.2),
		cframe = CFrame.new(0, 2.02, -borderSize * 0.5),
		color = GameConfig.Colors.SkyBlue,
		material = Enum.Material.SmoothPlastic,
		parent = plazaFolder,
	})
	makePart({
		name = "CourtBorderS",
		size = Vector3.new(borderSize, 0.55, 2.2),
		cframe = CFrame.new(0, 2.02, borderSize * 0.5),
		color = GameConfig.Colors.SkyBlue,
		material = Enum.Material.SmoothPlastic,
		parent = plazaFolder,
	})
	makePart({
		name = "CourtBorderE",
		size = Vector3.new(2.2, 0.55, borderSize),
		cframe = CFrame.new(borderSize * 0.5, 2.02, 0),
		color = GameConfig.Colors.FiestaRed,
		material = Enum.Material.SmoothPlastic,
		parent = plazaFolder,
	})
	makePart({
		name = "CourtBorderW",
		size = Vector3.new(2.2, 0.55, borderSize),
		cframe = CFrame.new(-borderSize * 0.5, 2.02, 0),
		color = GameConfig.Colors.FiestaRed,
		material = Enum.Material.SmoothPlastic,
		parent = plazaFolder,
	})

	-- Sunny center medallion
	makePart({
		name = "SunMedallion",
		size = Vector3.new(0.6, 18, 18),
		cframe = CFrame.new(0, 2.05, 0) * CFrame.Angles(0, 0, math.pi / 2),
		color = GameConfig.Colors.SunYellow,
		material = Enum.Material.SmoothPlastic,
		shape = Enum.PartType.Cylinder,
		canCollide = false,
		parent = plazaFolder,
	})

	-- Classic SpawnLocation in center
	local spawnLoc = Instance.new("SpawnLocation")
	spawnLoc.Name = "PlazaSpawn"
	spawnLoc.Size = Vector3.new(10, 0.6, 10)
	spawnLoc.CFrame = CFrame.new(0, 2.4, 0)
	spawnLoc.Color = GameConfig.Colors.FiestaRed
	spawnLoc.Material = Enum.Material.Plastic
	spawnLoc.TopSurface = Enum.SurfaceType.Studs
	spawnLoc.Anchored = true
	spawnLoc.Neutral = true
	spawnLoc.Duration = 0
	spawnLoc.Parent = plazaFolder

	-- 4 Corner Bamboo Poles + crisscrossing Fiesta Banderitas
	local poleHeight = 26
	local corners = {
		Vector3.new(-38, 2, -38),
		Vector3.new(38, 2, -38),
		Vector3.new(38, 2, 38),
		Vector3.new(-38, 2, 38),
	}
	for i, basePos in ipairs(corners) do
		makePart({
			name = "CornerBambooPole_" .. tostring(i),
			size = Vector3.new(poleHeight, 1.5, 1.5),
			cframe = CFrame.new(basePos + Vector3.new(0, poleHeight * 0.5, 0)) * CFrame.Angles(0, 0, math.pi / 2),
			color = GameConfig.Colors.WarmWood,
			material = Enum.Material.Wood,
			shape = Enum.PartType.Cylinder,
			parent = plazaFolder,
		})
		makePart({
			name = "PoleLantern_" .. tostring(i),
			size = Vector3.new(3, 3, 3),
			cframe = CFrame.new(basePos + Vector3.new(0, poleHeight + 1.4, 0)),
			color = GameConfig.Colors.SunYellow,
			material = Enum.Material.Neon,
			shape = Enum.PartType.Ball,
			canCollide = false,
			parent = plazaFolder,
		})
	end

	local top = Vector3.new(0, poleHeight - 1, 0)
	buildBanderitasString(plazaFolder, corners[1] + top, corners[3] + top, 16)
	buildBanderitasString(plazaFolder, corners[2] + top, corners[4] + top, 16)
	buildBanderitasString(plazaFolder, corners[1] + top, corners[2] + top, 12)
	buildBanderitasString(plazaFolder, corners[2] + top, corners[3] + top, 12)
	buildBanderitasString(plazaFolder, corners[3] + top, corners[4] + top, 12)
	buildBanderitasString(plazaFolder, corners[4] + top, corners[1] + top, 12)
end

local function buildSariSariStore(root: Folder)
	local shopFolder = Instance.new("Folder")
	shopFolder.Name = "SariSariStore"
	shopFolder.Parent = root

	local basePos = GameConfig.Plaza.ShopBoothPos
	local lookCF = CFrame.lookAt(basePos, Vector3.new(0, basePos.Y, 0))

	-- Booth counter & back wall
	makePart({
		name = "StoreBase",
		size = Vector3.new(14, 4.5, 8),
		cframe = lookCF * CFrame.new(0, 2.25, 0),
		color = GameConfig.Colors.Cream,
		material = Enum.Material.Plastic,
		topStuds = true,
		parent = shopFolder,
	})
	makePart({
		name = "StoreBackWall",
		size = Vector3.new(14, 10, 1.2),
		cframe = lookCF * CFrame.new(0, 5, 3.6),
		color = GameConfig.Colors.WarmWood,
		material = Enum.Material.WoodPlanks,
		parent = shopFolder,
	})
	-- Support posts
	for _, xOff in ipairs({ -6.4, 6.4 }) do
		makePart({
			name = "StorePost",
			size = Vector3.new(1, 10, 1),
			cframe = lookCF * CFrame.new(xOff, 5, -3.4),
			color = GameConfig.Colors.WarmWood,
			material = Enum.Material.Wood,
			parent = shopFolder,
		})
	end
	-- Colorful striped fiesta awning
	for i = 1, 5 do
		local xOff = -5.6 + (i - 1) * 2.8
		local stripeColor = if i % 2 == 1 then GameConfig.Colors.FiestaRed else GameConfig.Colors.SunYellow
		makePart({
			name = "AwningStripe_" .. tostring(i),
			size = Vector3.new(2.8, 0.7, 10.5),
			cframe = lookCF * CFrame.new(xOff, 10.2, -0.4) * CFrame.Angles(math.rad(12), 0, 0),
			color = stripeColor,
			material = Enum.Material.SmoothPlastic,
			parent = shopFolder,
		})
	end
	-- Candy jars (Garapon) on counter
	for i, jarColor in ipairs({ GameConfig.Colors.FiestaRed, GameConfig.Colors.SkyBlue, GameConfig.Colors.LeafGreen, GameConfig.Colors.SunYellow }) do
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

	-- Glowing Shop Pad
	local pad = createEntryPad(
		shopFolder,
		"ShopPad",
		GameConfig.Plaza.ShopPadPos,
		GameConfig.Colors.SunYellow,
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

	-- Soft circular landing mat
	makePart({
		name = "LandingMat",
		size = Vector3.new(1.0, geo.MatRadius * 2, geo.MatRadius * 2),
		cframe = CFrame.new(base + Vector3.new(0, 0.5, 0)) * CFrame.Angles(0, 0, math.pi / 2),
		color = GameConfig.Colors.FiestaRed,
		material = Enum.Material.SmoothPlastic,
		shape = Enum.PartType.Cylinder,
		parent = folder,
	})
	makePart({
		name = "LandingMatInner",
		size = Vector3.new(1.06, geo.MatRadius * 1.4, geo.MatRadius * 1.4),
		cframe = CFrame.new(base + Vector3.new(0, 0.52, 0)) * CFrame.Angles(0, 0, math.pi / 2),
		color = GameConfig.Colors.SunYellow,
		material = Enum.Material.SmoothPlastic,
		shape = Enum.PartType.Cylinder,
		canCollide = false,
		parent = folder,
	})

	-- Tall greased bamboo pole (vertical Cylinder)
	makePart({
		name = "BambooPole",
		size = Vector3.new(geo.PoleHeight, geo.PoleRadius * 2, geo.PoleRadius * 2),
		cframe = CFrame.new(base + Vector3.new(0, geo.PoleHeight * 0.5, 0)) * CFrame.Angles(0, 0, math.pi / 2),
		color = GameConfig.Colors.Bamboo,
		material = Enum.Material.SmoothPlastic,
		shape = Enum.PartType.Cylinder,
		parent = folder,
	})

	-- Bamboo node rings every 5 studs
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

	-- Red prize flag & golden crown at the top
	local topPos = base + Vector3.new(0, geo.PoleHeight, 0)
	makePart({
		name = "PrizeStar",
		size = Vector3.new(2.6, 2.6, 2.6),
		cframe = CFrame.new(topPos + Vector3.new(0, 1.3, 0)),
		color = GameConfig.Colors.SunYellow,
		material = Enum.Material.Neon,
		shape = Enum.PartType.Ball,
		canCollide = false,
		parent = folder,
	})
	makePart({
		name = "PrizeFlag",
		size = Vector3.new(4.8, 2.8, 0.3),
		cframe = CFrame.new(topPos + Vector3.new(2.6, -1.2, 0)),
		color = GameConfig.Colors.FiestaRed,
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

	-- Playing court lane
	makePart({
		name = "LaneDeck",
		size = Vector3.new(38, 0.4, 22),
		cframe = CFrame.new(56, 2.05, 0),
		color = Color3.fromRGB(230, 222, 200),
		material = Enum.Material.Plastic,
		topStuds = true,
		parent = folder,
	})

	-- Chalk throwing line
	makePart({
		name = "ThrowLine",
		size = Vector3.new(0.8, 0.48, 18),
		cframe = CFrame.new(geo.ThrowLineX, 2.08, 0),
		color = GameConfig.Colors.White,
		material = Enum.Material.Neon,
		canCollide = false,
		parent = folder,
	})

	-- Target circle under the tin can
	makePart({
		name = "TargetCircle",
		size = Vector3.new(0.5, 8, 8),
		cframe = CFrame.new(geo.CanBasePos + Vector3.new(0, 0.08, 0)) * CFrame.Angles(0, 0, math.pi / 2),
		color = GameConfig.Colors.SkyBlue,
		material = Enum.Material.Neon,
		shape = Enum.PartType.Cylinder,
		canCollide = false,
		parent = folder,
	})

	-- Silver Tin Can (Lata)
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
	-- Red tin-can wrapper stripe
	local stripe = makePart({
		name = "CanStripe",
		size = Vector3.new(geo.CanHeight * 0.48, geo.CanRadius * 2.06, geo.CanRadius * 2.06),
		cframe = can.CFrame,
		color = GameConfig.Colors.FiestaRed,
		material = Enum.Material.SmoothPlastic,
		shape = Enum.PartType.Cylinder,
		canCollide = false,
		parent = can,
	})
	local weld = Instance.new("WeldConstraint")
	weld.Part0 = can
	weld.Part1 = stripe
	weld.Parent = can

	-- Backstop fence behind the can
	makePart({
		name = "BackstopFence",
		size = Vector3.new(1.5, 8, 22),
		cframe = CFrame.new(75, 6, 0),
		color = GameConfig.Colors.WarmWood,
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

	-- Running lane
	makePart({
		name = "JumpLane",
		size = Vector3.new(38, 0.4, 16),
		cframe = CFrame.new(-56, 2.05, 0),
		color = Color3.fromRGB(220, 245, 224),
		material = Enum.Material.Plastic,
		topStuds = true,
		parent = folder,
	})

	-- Sweet-spot takeoff zone before the bar
	makePart({
		name = "TakeoffZone",
		size = Vector3.new(5.5, 0.48, 12),
		cframe = CFrame.new(geo.BarX + 5.5, 2.08, 0),
		color = GameConfig.Colors.SunYellow,
		material = Enum.Material.Neon,
		canCollide = false,
		parent = folder,
	})

	-- Twin bamboo hurdle posts
	for _, zOff in ipairs({ -6.5, 6.5 }) do
		makePart({
			name = "HurdlePost",
			size = Vector3.new(14, 1.1, 1.1),
			cframe = CFrame.new(geo.BarX, 9, zOff) * CFrame.Angles(0, 0, math.pi / 2),
			color = GameConfig.Colors.WarmWood,
			material = Enum.Material.Wood,
			shape = Enum.PartType.Cylinder,
			parent = folder,
		})
	end

	-- Glowing horizontal jump bar (client animates height per round)
	makePart({
		name = "JumpBar",
		size = Vector3.new(1.0, 1.0, 12.6),
		cframe = CFrame.new(geo.BarX, 2 + geo.BaseBarHeight, 0),
		color = GameConfig.Colors.LeafGreen,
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

	-- Circular fiesta ground mat
	makePart({
		name = "PalayokMat",
		size = Vector3.new(0.5, 24, 24),
		cframe = CFrame.new(center + Vector3.new(0, 0.2, 0)) * CFrame.Angles(0, 0, math.pi / 2),
		color = GameConfig.Colors.Cream,
		material = Enum.Material.Plastic,
		shape = Enum.PartType.Cylinder,
		parent = folder,
	})

	-- Wooden arch frame
	for _, xOff in ipairs({ -9, 9 }) do
		makePart({
			name = "ArchPost",
			size = Vector3.new(geo.ArchHeight, 1.4, 1.4),
			cframe = CFrame.new(center + Vector3.new(xOff, geo.ArchHeight * 0.5, 0)) * CFrame.Angles(0, 0, math.pi / 2),
			color = GameConfig.Colors.WarmWood,
			material = Enum.Material.Wood,
			shape = Enum.PartType.Cylinder,
			parent = folder,
		})
	end
	makePart({
		name = "ArchCrossbar",
		size = Vector3.new(20, 1.5, 1.5),
		cframe = CFrame.new(center + Vector3.new(0, geo.ArchHeight, 0)),
		color = GameConfig.Colors.WarmWood,
		material = Enum.Material.Wood,
		parent = folder,
	})

	-- Sweet-spot target marker star directly under the arch center
	makePart({
		name = "CenterMarker",
		size = Vector3.new(1.4, 1.4, 1.4),
		cframe = CFrame.new(center + Vector3.new(0, geo.ArchHeight - geo.RopeLength, -2.5)),
		color = GameConfig.Colors.SunYellow,
		material = Enum.Material.Neon,
		shape = Enum.PartType.Ball,
		canCollide = false,
		parent = folder,
	})

	-- Rope & hanging Clay Pot (Palayok) animated smoothly by client
	makePart({
		name = "PalayokRope",
		size = Vector3.new(0.3, geo.RopeLength, 0.3),
		cframe = CFrame.new(center + Vector3.new(0, geo.ArchHeight - geo.RopeLength * 0.5, 0)),
		color = GameConfig.Colors.Cream,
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

buildPlazaAndBanderitas(worldRoot)
buildSariSariStore(worldRoot)
buildPaloSeboBooth(worldRoot)
buildTumbangPresoBooth(worldRoot)
buildLuksongTinikBooth(worldRoot)
buildHampasPalayokBooth(worldRoot)
